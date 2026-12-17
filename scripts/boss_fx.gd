extends Node2D
## Dünya patronları: patron anında (12 sn) sağ üstte o dünyanın yaratığı belirir ve saldırır.
## Her saldırı önce uyarı çizgisiyle gösterilir (adil olsun), sonra gelir. Çarparsa alev soğur.
## Hiç vurulmadan dayanırsan "Kusursuz patron" ödülü (main.gd verir).
## Saldırı türleri: dart (yatay mermi), column (yukarıdan ya da yerden dikey sütun), spread (yelpaze).

const Cine := preload("res://scripts/cine.gd")
const HIT := 12.0        # bir isabetin ısı kaybı
const WARN := 0.75       # uyarı süresi (sn)
const GAP := 125.0       # buz dalgasındaki güvenli boşluğun yarı yüksekliği
const BOSSES := [
	{"name": "Kara Baykuş", "col": Color(0.6, 1.0, 0.5), "attacks": ["dart", "dart", "spread"], "every": 1.6},
	{"name": "Toz Hortumu", "col": Color(1.0, 0.7, 0.4), "attacks": ["sweep", "dart"], "every": 1.9},
	{"name": "Kum Solucanı", "col": Color(1.0, 0.82, 0.45), "attacks": ["ground", "ground", "dart"], "every": 1.6},
	{"name": "Güve Kraliçesi", "col": Color(0.6, 1.0, 0.75), "attacks": ["spread", "dart"], "every": 1.5},
	{"name": "Buz Devi", "col": Color(0.6, 0.85, 1.0), "attacks": ["fall", "fall", "spread"], "every": 1.4},
	{"name": "Taş Bekçi", "col": Color(1.0, 0.5, 0.35), "attacks": ["fall", "dart", "spread"], "every": 1.3},
	{"name": "Ayaz", "col": Color(0.55, 0.85, 1.0), "attacks": ["wave", "dart", "spread", "fall"], "every": 1.5},
]

var view := Vector2(720, 1280)
var ground_y := 1170.0
var active := false
var kind := 0
var hits := 0
var _t := 0.0
var _fade := 0.0
var _next := 1.0
var _turn := 0
var _warns: Array = []   # {type, p: Vector2, t, ...}
var _shots: Array = []   # {type, p: Vector2, v: Vector2, r, t}
var _flee := 0.0
## Ayaz: can sistemi. Güneş parçasına dokununca Ayaz'a ışık fırlatılır (zayıf noktası güneş ışığı)
var max_hp := 0
var hp := 0
var defeated := false
var _weak: Array = []      # {p: Vector2}
var _weak_next := 0.0
var _hurt := 0.0
var _beam := 0.0
var _beam_from := Vector2.ZERO
var _follow_y := 300.0


func start(w: int) -> String:
	kind = clampi(w, 0, BOSSES.size() - 1)
	active = true
	hits = 0
	_t = 0.0
	_next = 1.2
	_turn = 0
	_warns.clear()
	_shots.clear()
	_flee = 0.0
	defeated = false
	_weak.clear()
	_hurt = 0.0
	_beam = 0.0
	max_hp = 3 if kind == 6 else 0
	hp = max_hp
	_weak_next = 2.0
	return BOSSES[kind]["name"]


func finish() -> void:
	active = false
	_warns.clear()
	_weak.clear()
	_flee = 1.0


func reset() -> void:
	active = false
	_weak.clear()
	max_hp = 0
	defeated = false
	_fade = 0.0
	_flee = 0.0
	_warns.clear()
	_shots.clear()
	queue_redraw()


func boss_pos() -> Vector2:
	var p := Vector2(view.x - 140.0, 300.0 + sin(_t * 1.3) * 18.0)
	if max_hp > 0:
		# Ayaz alevi izler: yüksekliğini yavaşça oyuncuya uydurur
		p.y = _follow_y + sin(_t * 1.3) * 14.0
		if _hurt > 0.0:
			p.x += _hurt * 40.0 + sin(_t * 60.0) * 6.0 * _hurt
	if _flee > 0.0:
		p += Vector2((1.0 - _flee) * 320.0, -(1.0 - _flee) * 200.0)
	return p


## Her kare: saldırıları yürütür. Dönüş: bu karede alınan ısı kaybı (0 = isabet yok)
func update(delta: float, fire_pos: Vector2, fire_r: float) -> float:
	_t += delta
	_fade = clampf(_fade + (delta if active else -delta) * 2.0, 0.0, 1.0)
	_flee = maxf(0.0, _flee - delta * 1.2)
	_hurt = maxf(0.0, _hurt - delta * 1.6)
	_beam = maxf(0.0, _beam - delta * 2.0)
	_follow_y = lerpf(_follow_y, clampf(fire_pos.y - 120.0, 230.0, ground_y - 520.0), minf(1.0, delta * 1.2))
	var dmg := 0.0
	if active and max_hp > 0 and not defeated:
		_update_weak(delta, fire_pos, fire_r)
	if active:
		_next -= delta
		if _next <= 0.0:
			var b: Dictionary = BOSSES[kind]
			var atk: String = b["attacks"][_turn % b["attacks"].size()]
			_turn += 1
			_next = float(b["every"])
			_warn(atk, fire_pos)
	# uyarılar dolunca saldırı çıkar
	for i in range(_warns.size() - 1, -1, -1):
		var w: Dictionary = _warns[i]
		w["t"] = float(w["t"]) - delta
		if float(w["t"]) <= 0.0:
			_fire_attack(w)
			_warns.remove_at(i)
	# mermiler
	for i in range(_shots.size() - 1, -1, -1):
		var s: Dictionary = _shots[i]
		s["t"] = float(s["t"]) + delta
		s["p"] = Vector2(s["p"]) + Vector2(s["v"]) * delta
		var p: Vector2 = s["p"]
		var hit := false
		if s["type"] == "column":
			var half: float = s["w"] * 0.5
			hit = absf(fire_pos.x - p.x) < half + fire_r * 0.5 and fire_pos.y > float(s["y0"]) and fire_pos.y < float(s["y1"]) and float(s["t"]) < float(s["life"])
		elif s["type"] == "wave":
			hit = absf(fire_pos.x - p.x) < float(s["w"]) * 0.5 + fire_r * 0.5 and absf(fire_pos.y - p.y) > float(s["gap"]) - fire_r * 0.6
		else:
			hit = p.distance_to(fire_pos) < float(s["r"]) + fire_r
		if hit and not s.get("spent", false):
			s["spent"] = true
			dmg += HIT
			hits += 1
			if s["type"] != "column":
				_shots.remove_at(i)
				continue
		if p.x < -120.0 or p.x > view.x + 160.0 or p.y < -120.0 or p.y > view.y + 120.0 or float(s["t"]) > float(s.get("life", 9.0)):
			_shots.remove_at(i)
	queue_redraw()
	return dmg


## Ayaz'ın zayıf noktası: sağdan süzülen güneş parçası. Alev dokununca Ayaz'a ışık huzmesi gider
func _update_weak(delta: float, fire_pos: Vector2, fire_r: float) -> void:
	_weak_next -= delta
	if _weak_next <= 0.0 and _weak.is_empty():
		var wy := clampf(fire_pos.y + randf_range(-140.0, 140.0), 280.0, ground_y - 220.0)
		_weak.append({"p": Vector2(view.x + 30.0, wy)})
	for i in range(_weak.size() - 1, -1, -1):
		var w: Dictionary = _weak[i]
		var p: Vector2 = Vector2(w["p"]) + Vector2(-240.0, sin(_t * 3.0) * 30.0 * delta) * delta
		w["p"] = p
		if p.distance_to(fire_pos) < fire_r + 34.0:
			_weak.remove_at(i)
			hp -= 1
			_hurt = 1.0
			_beam = 1.0
			_beam_from = fire_pos
			_weak_next = 2.4
			if hp <= 0:
				defeated = true
		elif p.x < -40.0:
			_weak.remove_at(i)
			_weak_next = 0.8


func _warn(atk: String, fire_pos: Vector2) -> void:
	match atk:
		"dart":
			_warns.append({"type": "dart", "p": Vector2(view.x, clampf(fire_pos.y, 220.0, ground_y - 90.0)), "t": WARN})
		"spread":
			_warns.append({"type": "spread", "p": boss_pos(), "t": WARN * 0.8})
		"fall":
			_warns.append({"type": "fall", "p": Vector2(clampf(fire_pos.x + randf_range(-30.0, 30.0), 60.0, view.x - 60.0), 0.0), "t": WARN})
		"ground":
			_warns.append({"type": "ground", "p": Vector2(clampf(fire_pos.x + randf_range(-20.0, 20.0), 60.0, view.x - 60.0), ground_y), "t": WARN})
		"sweep":
			_warns.append({"type": "sweep", "p": Vector2(view.x + 40.0, 0.0), "t": WARN})
		"wave":
			# Buz dalgası: tüm ekranı kaplar, yalnızca parlayan boşluk güvenli
			var gy := clampf(fire_pos.y + randf_range(-160.0, 160.0), 300.0, ground_y - 260.0)
			_warns.append({"type": "wave", "p": Vector2(view.x + 40.0, gy), "t": WARN * 1.4})


func _fire_attack(w: Dictionary) -> void:
	var p: Vector2 = w["p"]
	match str(w["type"]):
		"dart":
			_shots.append({"type": "dart", "p": Vector2(view.x + 40.0, p.y), "v": Vector2(-900.0, 0.0), "r": 18.0, "t": 0.0})
		"spread":
			var bp := boss_pos()
			for k in 5:
				var ang := PI + (k - 2) * 0.22 + 0.15
				_shots.append({"type": "orb", "p": bp, "v": Vector2.from_angle(ang) * 430.0, "r": 15.0, "t": 0.0})
		"fall":
			_shots.append({"type": "column", "p": Vector2(p.x, 0.0), "v": Vector2.ZERO, "w": 70.0, "y0": 0.0, "y1": ground_y, "t": 0.0, "life": 0.35})
		"ground":
			_shots.append({"type": "column", "p": Vector2(p.x, ground_y), "v": Vector2.ZERO, "w": 90.0, "y0": ground_y - 420.0, "y1": ground_y + 40.0, "t": 0.0, "life": 0.45})
		"sweep":
			_shots.append({"type": "column", "p": Vector2(view.x + 40.0, 0.0), "v": Vector2(-520.0, 0.0), "w": 60.0, "y0": ground_y - 520.0, "y1": ground_y, "t": 0.0, "life": 3.0})
		"wave":
			_shots.append({"type": "wave", "p": Vector2(view.x + 40.0, p.y), "v": Vector2(-430.0, 0.0), "w": 46.0, "gap": GAP, "t": 0.0, "life": 3.0})


func _draw() -> void:
	if _fade <= 0.0:
		return
	var b: Dictionary = BOSSES[kind]
	var c: Color = b["col"]
	var a := _fade
	# uyarılar: yanıp sönen çizgiler ve alanlar
	for w: Dictionary in _warns:
		var p: Vector2 = w["p"]
		var k := 1.0 - float(w["t"]) / WARN
		var blink := 0.5 + 0.5 * sin(_t * 30.0)
		var wc := Color(1.0, 0.3, 0.25, (0.25 + 0.45 * k) * blink)
		match str(w["type"]):
			"dart":
				draw_line(Vector2(0, p.y), Vector2(view.x, p.y), Color(wc, wc.a * 0.6), 3.0)
				_draw_bang(Vector2(view.x - 40.0, p.y), wc)
			"spread":
				var bp := boss_pos()
				draw_circle(bp, 70.0 + k * 30.0, Color(1.0, 0.35, 0.25, 0.15 * blink))
			"fall":
				draw_rect(Rect2(p.x - 35.0, 0.0, 70.0, ground_y), Color(1.0, 0.3, 0.25, 0.08 + 0.12 * k * blink))
				_draw_bang(Vector2(p.x, 160.0), wc)
			"ground":
				draw_rect(Rect2(p.x - 45.0, ground_y - 420.0, 90.0, 420.0), Color(1.0, 0.3, 0.25, 0.08 + 0.12 * k * blink))
				for j in 5:
					var gx := p.x + randf_range(-40.0, 40.0)
					draw_circle(Vector2(gx, ground_y - 4.0), 4.0 + k * 4.0, Color(c, 0.7))
			"sweep":
				draw_rect(Rect2(view.x - 50.0, ground_y - 520.0, 50.0, 520.0), Color(1.0, 0.3, 0.25, 0.15 + 0.2 * k * blink))
				_draw_bang(Vector2(view.x - 40.0, ground_y - 560.0), wc)
			"wave":
				# Kırmızı: gelecek buz duvarı. Yeşil: güvenli boşluk
				draw_rect(Rect2(view.x - 46.0, 0.0, 46.0, p.y - GAP), Color(0.6, 0.85, 1.0, 0.18 + 0.25 * k * blink))
				draw_rect(Rect2(view.x - 46.0, p.y + GAP, 46.0, ground_y - p.y - GAP), Color(0.6, 0.85, 1.0, 0.18 + 0.25 * k * blink))
				draw_rect(Rect2(0.0, p.y - GAP, view.x, GAP * 2.0), Color(1.0, 0.85, 0.4, 0.05 + 0.07 * k))
				draw_line(Vector2(0, p.y - GAP), Vector2(view.x, p.y - GAP), Color(1.0, 0.85, 0.4, 0.4 * blink), 2.0)
				draw_line(Vector2(0, p.y + GAP), Vector2(view.x, p.y + GAP), Color(1.0, 0.85, 0.4, 0.4 * blink), 2.0)
	# mermiler
	for s: Dictionary in _shots:
		var p: Vector2 = s["p"]
		match str(s["type"]):
			"dart":
				for j in 4:
					draw_circle(p + Vector2(j * 16.0, 0), 16.0 - j * 3.5, Color(c, 0.85 - j * 0.2))
				draw_circle(p, 7.0, Color(1, 1, 1, 0.9))
			"orb":
				draw_circle(p, 22.0, Color(c, 0.25))
				draw_circle(p, 14.0, Color(c, 0.9))
				draw_circle(p, 6.0, Color(1, 1, 1, 0.9))
			"wave":
				var gy: float = p.y
				var gap: float = s["gap"]
				var wd: float = s["w"]
				for seg: Array in [[0.0, gy - gap], [gy + gap, ground_y]]:
					var y0: float = seg[0]
					var y1: float = seg[1]
					draw_rect(Rect2(p.x - wd * 0.5, y0, wd, y1 - y0), Color(0.55, 0.8, 1.0, 0.55))
					draw_rect(Rect2(p.x - wd * 0.2, y0, wd * 0.4, y1 - y0), Color(0.9, 0.97, 1.0, 0.7))
					var yy := y0
					while yy < y1:
						draw_colored_polygon(PackedVector2Array([Vector2(p.x - wd * 0.5, yy), Vector2(p.x - wd * 0.5 - 18.0, yy + 14.0), Vector2(p.x - wd * 0.5, yy + 28.0)]), Color(0.8, 0.93, 1.0, 0.8))
						yy += 34.0
			"column":
				var life: float = s["life"]
				var k := clampf(float(s["t"]) / life, 0.0, 1.0)
				var alpha := 1.0 - k if life < 1.0 else 1.0
				var y0: float = s["y0"]
				var y1: float = s["y1"]
				var wd: float = s["w"]
				draw_rect(Rect2(p.x - wd * 0.5, y0, wd, y1 - y0), Color(c, 0.35 * alpha))
				draw_rect(Rect2(p.x - wd * 0.25, y0, wd * 0.5, y1 - y0), Color(c.lightened(0.4), 0.6 * alpha))
				for j in 6:
					var yy := y0 + fposmod(_t * 900.0 + j * 120.0, y1 - y0)
					draw_circle(Vector2(p.x + sin(_t * 20.0 + j) * wd * 0.3, yy), 5.0, Color(1, 1, 1, 0.5 * alpha))
	_draw_boss(boss_pos(), c, a)
	if max_hp > 0:
		_draw_ayaz_ui(a)


func _draw_ayaz_ui(a: float) -> void:
	# Zayıf nokta: parlayan güneş parçası ve çevresinde atan halka
	for w: Dictionary in _weak:
		var p: Vector2 = w["p"]
		var pulse := 0.5 + 0.5 * sin(_t * 8.0)
		Cine.glow(self, p, 80.0, Color(1.0, 0.8, 0.35, 0.7 * a), 10)
		draw_arc(p, 32.0 + pulse * 8.0, 0.0, TAU, 28, Color(1.0, 0.95, 0.7, 0.85 * a), 4.0, true)
		Cine.shard(self, p, 2.6, a, _t)
	# Işık huzmesi: alevden Ayaz'a
	if _beam > 0.0:
		var to := boss_pos() + Vector2(-60, -60)
		draw_line(_beam_from, to, Color(1.0, 0.85, 0.4, 0.35 * _beam), 26.0 * _beam, true)
		draw_line(_beam_from, to, Color(1.0, 0.98, 0.85, 0.9 * _beam), 7.0 * _beam, true)
		Cine.glow(self, to, 120.0 * _beam, Color(1.0, 0.8, 0.4, 0.7 * _beam), 10)
	# Can çubuğu: Ayaz'ın üstünde 3 parça
	var bp := boss_pos() + Vector2(-60, -230)
	var sw := 46.0
	for i in max_hp:
		var r := Rect2(bp + Vector2((i - max_hp * 0.5) * (sw + 8.0), 0), Vector2(sw, 12))
		draw_rect(r.grow(2.0), Color(0, 0, 0, 0.5 * a))
		draw_rect(r, Color(0.6, 0.88, 1.0, a) if i < hp else Color(0.2, 0.25, 0.35, 0.6 * a))


func _draw_bang(p: Vector2, col: Color) -> void:
	draw_circle(p, 20.0, Color(col, col.a * 0.4))
	draw_rect(Rect2(p + Vector2(-3, -12), Vector2(6, 15)), col)
	draw_rect(Rect2(p + Vector2(-3, 6), Vector2(6, 5)), col)


## Yaratık çizimleri: koyu siluet, dünyanın renginde parlayan gözler
func _draw_boss(gp: Vector2, c: Color, a: float) -> void:
	var dark := Color(0.04, 0.03, 0.04, 0.92 * a)
	for k in 4:
		draw_circle(gp + Vector2(0, 20), 110.0 + k * 28.0, Color(c, 0.03 * a))
	var eye_y := -30.0
	var eye_dx := 24.0
	match kind:
		0:  # Kara Baykuş: yuvarlak gövde, kulak tüyleri, açılıp kapanan kanatlar
			var flap := sin(_t * 6.0) * 0.4
			for side in [-1.0, 1.0]:
				var wing := PackedVector2Array([gp + Vector2(side * 50, -10), gp + Vector2(side * (130 + 20 * flap), -60 - 40 * flap), gp + Vector2(side * 150, 10), gp + Vector2(side * 60, 60)])
				draw_colored_polygon(wing, dark)
			draw_circle(gp, 70.0, dark)
			draw_colored_polygon(PackedVector2Array([gp + Vector2(-50, -40), gp + Vector2(-40, -100), gp + Vector2(-15, -55)]), dark)
			draw_colored_polygon(PackedVector2Array([gp + Vector2(50, -40), gp + Vector2(40, -100), gp + Vector2(15, -55)]), dark)
			eye_dx = 26.0
		1:  # Toz Hortumu: dönen huni
			for k in 9:
				var y := -110.0 + k * 26.0
				var w := 110.0 - k * 10.0
				var off := sin(_t * 4.0 + k * 0.7) * 14.0
				draw_rect(Rect2(gp.x - w * 0.5 + off, gp.y + y, w, 22.0), dark)
			eye_y = -80.0
		2:  # Kum Solucanı: halkalı gövde, açık ağız
			for k in 5:
				var p := gp + Vector2(k * 26.0, 30.0 + k * 22.0 + sin(_t * 3.0 + k) * 6.0)
				draw_circle(p, 52.0 - k * 6.0, dark)
			draw_circle(gp, 62.0, dark)
			draw_circle(gp + Vector2(-40, 18), 26.0, Color(c, 0.25 * a))
			for k in 5:
				var tp := gp + Vector2(-40, 18) + Vector2.from_angle(k * TAU / 5.0) * 22.0
				draw_circle(tp, 4.0, Color(1, 0.95, 0.85, 0.8 * a))
		3:  # Güve Kraliçesi: dört büyük kanat, anten
			var flap := 0.75 + 0.25 * sin(_t * 9.0)
			for side in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([gp, gp + Vector2(side * 140 * flap, -100), gp + Vector2(side * 120 * flap, 10)]), dark)
				draw_colored_polygon(PackedVector2Array([gp, gp + Vector2(side * 110 * flap, 30), gp + Vector2(side * 70 * flap, 110)]), dark)
				draw_circle(gp + Vector2(side * 90 * flap, -40), 14.0, Color(c, 0.5 * a))
				draw_line(gp + Vector2(side * 10, -50), gp + Vector2(side * 40, -110), dark, 4.0)
			draw_circle(gp + Vector2(0, -20), 38.0, dark)
			draw_rect(Rect2(gp + Vector2(-16, 0), Vector2(32, 90)), dark)
		4:  # Buz Devi: geniş omuzlar, buz sivrileri
			draw_colored_polygon(PackedVector2Array([gp + Vector2(-130, 150), gp + Vector2(-120, -20), gp + Vector2(-60, -60), gp + Vector2(60, -60), gp + Vector2(120, -20), gp + Vector2(130, 150)]), dark)
			draw_circle(gp + Vector2(0, -70), 52.0, dark)
			for k in 5:
				var x := -80.0 + k * 40.0
				draw_colored_polygon(PackedVector2Array([gp + Vector2(x - 12, -90), gp + Vector2(x, -150 - (k % 2) * 25.0), gp + Vector2(x + 12, -90)]), Color(c.lerp(dark, 0.4), 0.85 * a))
			eye_y = -76.0
		5:  # Taş Bekçi: blok kafa, çatlaklar
			draw_rect(Rect2(gp + Vector2(-110, -20), Vector2(220, 180)), dark)
			draw_rect(Rect2(gp + Vector2(-70, -110), Vector2(140, 100)), dark)
			draw_line(gp + Vector2(-30, -110), gp + Vector2(-10, -60), Color(c, 0.6 * a), 3.0)
			draw_line(gp + Vector2(-10, -60), gp + Vector2(-25, -20), Color(c, 0.6 * a), 3.0)
			eye_y = -66.0
		_:  # Ayaz: buzdan dev kurt (hikâyedeki kötü). Saldırmadan önce ağzını açar
			var jaw := 1.0 if not _warns.is_empty() else 0.25 + 0.25 * sin(_t * 2.0)
			Cine.wolf(self, gp + Vector2(30, 40), 230.0, -1.0, jaw, a, _t)
			return
	var blink := 1.0 if fmod(_t, 3.0) > 0.12 else 0.1
	var angry := 1.0 + (0.4 if not _warns.is_empty() else 0.0)
	for side in [-1.0, 1.0]:
		var e := gp + Vector2(side * eye_dx, eye_y)
		draw_circle(e, 16.0 * angry, Color(c, 0.2 * a * blink))
		draw_circle(e, 7.0, Color(c.lightened(0.5), 0.95 * a * blink))


## Güneş Patlaması: uçuştaki saldırıları ve uyarıları siler (patronun kendisine dokunmaz)
func clear_shots() -> int:
	var n := _shots.size() + _warns.size()
	_shots.clear()
	_warns.clear()
	queue_redraw()
	return n
