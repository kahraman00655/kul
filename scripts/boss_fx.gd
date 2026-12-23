extends Node2D
## Dünya patronları: patron anında (16 sn) sağ üstte o dünyanın yaratığı belirir ve saldırır.
## Akış: giriş (1.2 sn, hasar yok, ad kartı) -> 1. evre -> yarı sürede 2. evre (öfke: daha sık saldırı)
## -> süre bitince yenilgi animasyonu (sarsılır, çatlar, kora dönüşür) -> ödül (main.gd verir).
## Her saldırı önce uyarıyla gösterilir (adil olsun), sonra gelir. Çarparsa alev soğur.
## Hiç vurulmadan dayanırsan "Kusursuz patron" ödülü (main.gd verir).
## Saldırı türleri: dart (yatay mermi), column (yukarıdan ya da yerden dikey sütun), spread (yelpaze).
## Her patronun bir de imza saldırısı var (sig): kökler, rüzgâr duvarı, kum yayı, zehir kabarcıkları,
## buz yelpazesi, taş blokları. Hepsinde güvenli bir yol vardır.

const Cine := preload("res://scripts/cine.gd")
const FONT := preload("res://fonts/Outfit_800ExtraBold.ttf")
const HIT := 12.0        # bir isabetin ısı kaybı
const WARN := 0.75       # uyarı süresi (sn)
const SIG_WARN := 0.9    # imza saldırısının uyarı süresi (sn)
const GAP := 125.0       # buz dalgasındaki güvenli boşluğun yarı yüksekliği
const GUST_GAP := 150.0  # rüzgâr duvarındaki boşluğun yarı yüksekliği
const ROOT_H := 380.0    # köklerin yerden yükseldiği boy
const FALL_LOW := 470.0  # yukarıdan inen sütun yerin bu kadar üstünde biter (altından geçilir)
const INTRO := 1.2       # giriş süresi: saldırı ve hasar yok
const DIE := 1.2         # yenilgi animasyonu
const RAGE_K := 0.75     # 2. evrede saldırı aralığı çarpanı (~%25 daha sık)
const BOSSES := [
	{"name": "Kara Baykuş", "col": Color(0.6, 1.0, 0.5), "attacks": ["dart", "dart", "spread"], "every": 1.6, "sig": "roots",
		"story": "Kara Baykuş kaçtı. Ormanın ışığı geri döndü."},
	{"name": "Toz Hortumu", "col": Color(1.0, 0.7, 0.4), "attacks": ["sweep", "dart"], "every": 1.9, "sig": "gust",
		"story": "Toz Hortumu dağıldı. Bozkırda rüzgâr yine serin esiyor."},
	{"name": "Kum Solucanı", "col": Color(1.0, 0.82, 0.45), "attacks": ["ground", "ground", "dart"], "every": 1.6, "sig": "burrow",
		"story": "Kum Solucanı kuma gömüldü. Çölün yolları yeniden açıldı."},
	{"name": "Güve Kraliçesi", "col": Color(0.6, 1.0, 0.75), "attacks": ["spread", "dart"], "every": 1.5, "sig": "bubbles",
		"story": "Güve Kraliçesi karanlığa kaçtı. Bataklıkta ateşböcekleri yeniden parlıyor."},
	{"name": "Buz Devi", "col": Color(0.6, 0.85, 1.0), "attacks": ["fall", "fall", "spread"], "every": 1.4, "sig": "shards",
		"story": "Buz Devi eridi. Dağın yolları artık açık."},
	{"name": "Taş Bekçi", "col": Color(1.0, 0.5, 0.35), "attacks": ["fall", "dart", "spread"], "every": 1.3, "sig": "stones",
		"story": "Taş Bekçi yıkıldı. Harabenin eski ateşi yeniden yanıyor."},
	{"name": "Ayaz", "col": Color(0.55, 0.85, 1.0), "attacks": ["wave", "dart", "spread", "fall"], "every": 1.5, "sig": "",
		"story": "Ayaz yenildi. Güneş yeniden doğuyor."},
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
var _atk_i := 0
var _warns: Array = []   # {type, p: Vector2, t, ...}
var _shots: Array = []   # {type, p: Vector2, v: Vector2, r, t}
## 1.97 Kıvılcım: alevi yakından ıskalayan mermiler [konum, jilet mi]; main okur ve boşaltır
var skim_on := false
var skims: Array = []
var _flee := 0.0
## Akış: giriş, evre, yenilgi
var dur := 16.0          # patron anının toplam süresi (2. evre yarısında başlar)
var phase := 1
var _intro := 0.0
var _rage := 0.0         # "ÖFKELENDİ!" parlaması
var _dying := 0.0
var _die_pos := Vector2.ZERO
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


func start(w: int, length := 16.0) -> String:
	kind = clampi(w, 0, BOSSES.size() - 1)
	active = true
	hits = 0
	_t = 0.0
	dur = length
	phase = 1
	_intro = INTRO
	_rage = 0.0
	_dying = 0.0
	_next = 0.25
	_turn = 0
	_atk_i = 0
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


func in_intro() -> bool:
	return active and _intro > 0.0


func dying() -> bool:
	return _dying > 0.0


func story() -> String:
	return str(BOSSES[kind]["story"])


func finish() -> void:
	active = false
	_warns.clear()
	_weak.clear()
	_flee = 1.0


## Süre doldu: saldırılar silinir, yaratık sarsılıp kora dönüşür (DIE sn)
func defeat() -> void:
	_die_pos = boss_pos()
	active = false
	_warns.clear()
	_shots.clear()
	_weak.clear()
	_rage = 0.0
	_flee = 0.0
	_dying = DIE
	queue_redraw()


func reset() -> void:
	active = false
	skims.clear()
	_weak.clear()
	max_hp = 0
	defeated = false
	_fade = 0.0
	_flee = 0.0
	_dying = 0.0
	_intro = 0.0
	_rage = 0.0
	phase = 1
	_warns.clear()
	_shots.clear()
	queue_redraw()


func boss_pos() -> Vector2:
	if _dying > 0.0:
		var dk := 1.0 - _dying / DIE
		return _die_pos + Vector2(sin(_t * 70.0), cos(_t * 55.0)) * 9.0 * (1.0 - dk * 0.5)
	var p := Vector2(view.x - 140.0, 300.0 + sin(_t * 1.3) * 18.0)
	if max_hp > 0:
		# Ayaz alevi izler: yüksekliğini yavaşça oyuncuya uydurur
		p.y = _follow_y + sin(_t * 1.3) * 14.0
		if _hurt > 0.0:
			p.x += _hurt * 40.0 + sin(_t * 60.0) * 6.0 * _hurt
	if active and _intro > 0.0:
		# Giriş: sağdan ve aşağıdan kayarak yerine oturur
		var e := 1.0 - pow(_intro / INTRO, 3.0)
		p += Vector2((1.0 - e) * 380.0, (1.0 - e) * 120.0)
	if _flee > 0.0:
		p += Vector2((1.0 - _flee) * 320.0, -(1.0 - _flee) * 200.0)
	return p


## Her kare: saldırıları yürütür. Dönüş: bu karede alınan ısı kaybı (0 = isabet yok)
func update(delta: float, fire_pos: Vector2, fire_r: float) -> float:
	_t += delta
	_fade = clampf(_fade + (delta if (active or _dying > 0.0) else -delta) * 2.0, 0.0, 1.0)
	if _dying > 0.0:
		_dying = maxf(0.0, _dying - delta)
		if _dying <= 0.0:
			_fade = 0.0
	_flee = maxf(0.0, _flee - delta * 1.2)
	_hurt = maxf(0.0, _hurt - delta * 1.6)
	_beam = maxf(0.0, _beam - delta * 2.0)
	_rage = maxf(0.0, _rage - delta)
	_follow_y = lerpf(_follow_y, clampf(fire_pos.y - 120.0, 230.0, ground_y - 520.0), minf(1.0, delta * 1.2))
	var dmg := 0.0
	if active and _intro > 0.0:
		# Giriş: saldırı yok, hasar yok
		_intro = maxf(0.0, _intro - delta)
	elif active:
		if max_hp > 0 and not defeated:
			_update_weak(delta, fire_pos, fire_r)
		if phase == 1 and _t >= dur * 0.5:
			phase = 2
			_rage = 0.9
		_next -= delta
		if _next <= 0.0:
			var b: Dictionary = BOSSES[kind]
			var atk := _pick_attack()
			_next = float(b["every"]) * (RAGE_K if phase == 2 else 1.0)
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
		match str(s["type"]):
			"worm":
				s["p"] = _arc(s, clampf(float(s["t"]) / float(s["life"]), 0.0, 1.0))
			"stone":
				s["p"] = Vector2(s["p"]) + Vector2(s["v"]) * delta
				var half: float = float(s["s"]) * 0.5
				if not s.get("landed", false) and Vector2(s["p"]).y >= ground_y - half:
					s["landed"] = true
					s["p"] = Vector2(Vector2(s["p"]).x, ground_y - half)
					s["v"] = Vector2(-340.0, 0.0)
			_:
				s["p"] = Vector2(s["p"]) + Vector2(s["v"]) * delta
		var p: Vector2 = s["p"]
		var hit := false
		match str(s["type"]):
			"column":
				var half: float = s["w"] * 0.5
				var y0: float = s["y0"]
				var alive := float(s["t"]) < float(s["life"])
				if s.get("style", "") == "roots":
					# 1.92 adil çarpışma: kökler çizildiği kadar: büyürken alçak, uçları ince sivri,
					# solarken zarar vermez (önceden ilk karede tam boy ve son ana kadar etkindi)
					var grow := clampf(float(s["t"]) / 0.12, 0.0, 1.0)
					y0 = ground_y - (ground_y - y0) * grow * 0.6
					alive = float(s["t"]) < float(s["life"]) * 0.8
				hit = absf(fire_pos.x - p.x) < half + fire_r * 0.5 and fire_pos.y > y0 and fire_pos.y < float(s["y1"]) and alive
			"wave":
				hit = absf(fire_pos.x - p.x) < float(s["w"]) * 0.5 + fire_r * 0.5 and absf(fire_pos.y - p.y) > float(s["gap"]) - fire_r * 0.5
			"stone":
				var half: float = float(s["s"]) * 0.5
				hit = absf(fire_pos.x - p.x) < half * 0.8 + fire_r * 0.5 and absf(fire_pos.y - p.y) < half + fire_r * 0.5
			"shard":
				# 1.92: ince kıymık çizildiği gibi (uzun, dar); daire alanı yanlardan 30 px büyüktü
				var d: Vector2 = Vector2(s["v"]).normalized()
				var q := Geometry2D.get_closest_point_to_segment(fire_pos, p - d * 16.0, p + d * 20.0)
				hit = q.distance_to(fire_pos) < 6.0 + fire_r * 0.5
			"bubble", "worm":
				# 1.92: imza saldırıları da öteki engeller gibi çizimden en çok yarım alev büyük
				hit = p.distance_to(fire_pos) < float(s["r"]) + fire_r * 0.5
			_:
				hit = p.distance_to(fire_pos) < float(s["r"]) + fire_r
		if skim_on and not hit and not s.get("spent", false) and s.has("r") and s["type"] != "column" and s["type"] != "wave" and s["type"] != "stone":
			_skim_shot(s, p, fire_pos, fire_r)
		if hit and not s.get("spent", false):
			s["spent"] = true
			dmg += HIT
			hits += 1
			if s["type"] != "column" and s["type"] != "stone" and s["type"] != "worm":
				_shots.remove_at(i)
				continue
		if p.x < -160.0 or p.x > view.x + 200.0 or p.y < -160.0 or p.y > view.y + 120.0 or float(s["t"]) > float(s.get("life", 9.0)):
			_shots.remove_at(i)
	queue_redraw()
	return dmg


## Mermi alevin yanından geçiyor mu: bantlar main.skim_bands ile aynı (yakın 30+r/2, jilet 8+r/4)
func _skim_shot(s: Dictionary, p: Vector2, fire_pos: Vector2, fire_r: float) -> void:
	var hr: float = float(s["r"]) + fire_r * (0.5 if (s["type"] == "bubble" or s["type"] == "worm" or s["type"] == "shard") else 1.0)
	if s["type"] == "shard":
		hr = 6.0 + fire_r * 0.5
	var gap := p.distance_to(fire_pos) - hr
	if gap < 30.0 + 0.5 * hr:
		s["sk"] = maxi(int(s.get("sk", 0)), 2 if gap < 8.0 + 0.25 * hr else 1)
	elif int(s.get("sk", 0)) > 0 and not s.get("sk_done", false):
		s["sk_done"] = true
		skims.append([p, int(s["sk"]) == 2])


## Sıradaki saldırı: 1. evrede her 3. saldırı, 2. evrede her 2. saldırı imza saldırısıdır
func _pick_attack() -> String:
	var b: Dictionary = BOSSES[kind]
	var sig: String = b.get("sig", "")
	var n := 2 if phase == 2 else 3
	var atk := ""
	if sig != "" and _turn % n == n - 1:
		atk = sig
	else:
		var list: Array = b["attacks"]
		atk = list[_atk_i % list.size()]
		_atk_i += 1
	_turn += 1
	return atk


## Kum yayı: yerden çıkıp yerin altına dalan parabol (u: 0..1)
func _arc(s: Dictionary, u: float) -> Vector2:
	var a: Vector2 = s["a"]
	var b: Vector2 = s["b"]
	var h: float = s["h"]
	return Vector2(lerpf(a.x, b.x, u), a.y - (a.y - h) * 4.0 * u * (1.0 - u))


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
			_warns.append({"type": "wave", "p": Vector2(view.x + 40.0, gy), "t": WARN * 1.4, "gap": GAP, "col": Color(0.6, 0.85, 1.0), "spd": -430.0})
		# --- imza saldırıları (uyarı >= 0.9 sn) ---
		"roots":
			# Orman: yerden kökler fırlar; yerde parlayan çizgi ve erişebilecekleri boy gösterilir. Üstü güvenli
			_warns.append({"type": "roots", "p": Vector2(clampf(fire_pos.x, 160.0, view.x - 160.0), ground_y), "t": SIG_WARN, "w": 300.0})
		"gust":
			# Bozkır: rüzgâr duvarı, tek bir boşluk güvenli
			var gy := clampf(fire_pos.y + randf_range(-170.0, 170.0), 320.0, ground_y - 280.0)
			_warns.append({"type": "wave", "p": Vector2(view.x + 40.0, gy), "t": SIG_WARN, "gap": GUST_GAP, "col": Color(1.0, 0.75, 0.45), "spd": -620.0, "gust": true})
		"burrow":
			# Çöl: solucan sağdan yerden fırlar, alevin üstünden yay çizip solda kuma dalar. Yayın üstü ya da altı güvenli
			var peak := clampf(fire_pos.y + randf_range(-30.0, 30.0), 420.0, ground_y - 330.0)
			var a := Vector2(fire_pos.x + 330.0, ground_y + 30.0)
			var b := Vector2(fire_pos.x - 300.0, ground_y + 30.0)
			_warns.append({"type": "burrow", "p": a, "a": a, "b": b, "h": peak, "t": SIG_WARN})
		"bubbles":
			# Bataklık: yerden üç zehir kabarcığı çapraz yükselir; aralarında boşluk var
			var base := randf_range(100.0, 150.0)
			var xs: Array = [fire_pos.x + base, fire_pos.x + base + 150.0, fire_pos.x + base + 300.0]
			var vy := clampf((ground_y - fire_pos.y) / ((base + 150.0) / 150.0), 180.0, 420.0)
			_warns.append({"type": "bubbles", "p": Vector2(xs[0], ground_y), "xs": xs, "vy": vy, "t": SIG_WARN})
		"shards":
			# Karlı Dağ: buz kıymıkları yelpazesi; ortası (alevin olduğu yer) boş, kıpırdamazsan güvendesin
			var bp := boss_pos()
			var base_a := (fire_pos - bp).angle()
			var angs: Array = []
			for k in range(-4, 5):
				if absi(k) <= 1:
					continue
				angs.append(base_a + k * 0.15)
			_warns.append({"type": "shards", "p": bp, "angs": angs, "t": SIG_WARN})
		"stones":
			# Harabe: taş bloklar alevin önüne düşer (yerde gölge), sonra yuvarlanarak gelir. Üstü güvenli
			var xs: Array = []
			var hs: Array = []
			for k in 3:
				xs.append(minf(fire_pos.x + 150.0 + k * 130.0, view.x - 50.0))
				hs.append(randf_range(130.0, 210.0))
			_warns.append({"type": "stones", "p": Vector2(xs[0], ground_y), "xs": xs, "hs": hs, "t": SIG_WARN})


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
			_shots.append({"type": "column", "p": Vector2(p.x, 0.0), "v": Vector2.ZERO, "w": 70.0, "y0": 0.0, "y1": ground_y - FALL_LOW, "t": 0.0, "life": 0.35})
		"ground":
			_shots.append({"type": "column", "p": Vector2(p.x, ground_y), "v": Vector2.ZERO, "w": 90.0, "y0": ground_y - 420.0, "y1": ground_y + 40.0, "t": 0.0, "life": 0.45})
		"sweep":
			_shots.append({"type": "column", "p": Vector2(view.x + 40.0, 0.0), "v": Vector2(-520.0, 0.0), "w": 60.0, "y0": ground_y - 520.0, "y1": ground_y, "t": 0.0, "life": 3.0})
		"wave":
			_shots.append({"type": "wave", "p": Vector2(view.x + 40.0, p.y), "v": Vector2(float(w.get("spd", -430.0)), 0.0), "w": 60.0 if w.get("gust", false) else 46.0,
				"gap": float(w.get("gap", GAP)), "col": w.get("col", Color(0.6, 0.85, 1.0)), "gust": w.get("gust", false), "t": 0.0, "life": 3.0})
		"roots":
			_shots.append({"type": "column", "style": "roots", "p": Vector2(p.x, ground_y), "v": Vector2.ZERO, "w": float(w["w"]), "y0": ground_y - ROOT_H, "y1": ground_y + 40.0, "t": 0.0, "life": 0.9})
		"burrow":
			_shots.append({"type": "worm", "p": w["a"], "a": w["a"], "b": w["b"], "h": w["h"], "v": Vector2.ZERO, "r": 38.0, "t": 0.0, "life": 1.3})
		"bubbles":
			for x: float in w["xs"]:
				_shots.append({"type": "bubble", "p": Vector2(x, ground_y - 10.0), "v": Vector2(-150.0, -float(w["vy"])), "r": 26.0, "t": 0.0, "life": 6.0})
		"shards":
			var bp: Vector2 = w["p"]
			for ang: float in w["angs"]:
				_shots.append({"type": "shard", "p": bp, "v": Vector2.from_angle(ang) * 520.0, "r": 12.0, "t": 0.0})
		"stones":
			for k in (w["xs"] as Array).size():
				var sz: float = w["hs"][k]
				_shots.append({"type": "stone", "p": Vector2(float(w["xs"][k]), -sz - k * 90.0), "v": Vector2(0.0, 1500.0), "s": sz, "r": sz * 0.5, "t": 0.0, "life": 5.0})


## Otomatik oyuncu için: yaklaşan uyarı ve mermilere göre en güvenli yükseklik (-1: tehdit yok)
func bot_target_y(fire_pos: Vector2) -> float:
	if _warns.is_empty() and _shots.is_empty():
		return -1.0
	var best_y := -1.0
	var best := INF
	var y := 250.0
	while y <= ground_y - 140.0:
		var d := _danger(y, fire_pos.x) + absf(y - fire_pos.y) * 0.004
		if d < best:
			best = d
			best_y = y
		y += 30.0
	return best_y


func _danger(y: float, fx: float) -> float:
	var d := 0.0
	for w: Dictionary in _warns:
		var p: Vector2 = w["p"]
		match str(w["type"]):
			"dart":
				d += 3.0 if absf(y - p.y) < 70.0 else 0.0
			"fall":
				d += 3.0 if y < ground_y - FALL_LOW + 40.0 else 0.0
			"ground":
				d += 3.0 if y > ground_y - 470.0 else 0.0
			"roots":
				d += 3.0 if y > ground_y - ROOT_H - 50.0 else 0.0
			"sweep":
				d += 2.0 if y > ground_y - 560.0 else 0.0
			"wave":
				d += 3.0 if absf(y - p.y) > float(w["gap"]) - 50.0 else 0.0
			"burrow":
				var u := clampf((float(w["a"].x) - fx) / maxf(float(w["a"].x) - float(w["b"].x), 1.0), 0.0, 1.0)
				d += 3.0 if absf(y - _arc(w, u).y) < 90.0 else 0.0
			"stones":
				d += 2.0 if y > ground_y - 260.0 else 0.0
			"spread":
				for k in 5:
					d += _ray_danger(y, fx, boss_pos(), Vector2.from_angle(PI + (k - 2) * 0.22 + 0.15), 55.0)
			"shards":
				for ang: float in w["angs"]:
					d += _ray_danger(y, fx, p, Vector2.from_angle(ang), 50.0)
			"bubbles":
				for x: float in w["xs"]:
					var tt := (x - fx) / 150.0
					d += 2.0 if absf(y - (ground_y - float(w["vy"]) * tt)) < 75.0 else 0.0
	for s: Dictionary in _shots:
		var p: Vector2 = s["p"]
		var v: Vector2 = s["v"]
		match str(s["type"]):
			"dart":
				d += 3.0 if p.x > fx - 40.0 and absf(y - p.y) < 60.0 else 0.0
			"column":
				if absf(p.x - fx) < float(s["w"]) + 60.0 and float(s["t"]) < float(s["life"]):
					d += 3.0 if y > float(s["y0"]) - 40.0 and y < float(s["y1"]) + 40.0 else 0.0
			"wave":
				if p.x > fx - 40.0:
					d += 3.0 if absf(y - p.y) > float(s["gap"]) - 45.0 else 0.0
			"stone":
				if p.x > fx - 80.0:
					d += 2.0 if y > p.y - float(s["s"]) * 0.5 - 50.0 else 0.0
			"worm":
				var u := clampf((float(s["a"].x) - fx) / maxf(float(s["a"].x) - float(s["b"].x), 1.0), 0.0, 1.0)
				if float(s["t"]) / float(s["life"]) < u + 0.1:
					d += 3.0 if absf(y - _arc(s, u).y) < 90.0 else 0.0
			_:
				if v.x < -1.0 and p.x > fx - 30.0:
					d += _ray_danger(y, fx, p, v.normalized(), float(s["r"]) + 40.0)
				elif absf(v.x) <= 1.0 and absf(p.x - fx) < 60.0:
					d += 2.0 if absf(y - p.y) < 80.0 else 0.0
	return d


func _ray_danger(y: float, fx: float, from: Vector2, dir: Vector2, r: float) -> float:
	if dir.x > -0.05:
		return 0.0
	var k := (fx - from.x) / dir.x
	if k < 0.0:
		return 0.0
	return 2.0 if absf(y - (from.y + dir.y * k)) < r else 0.0


func _draw() -> void:
	if _fade <= 0.0:
		return
	var b: Dictionary = BOSSES[kind]
	var c: Color = b["col"]
	var a := _fade
	# Giriş: ekran hafifçe kararır
	if active and _intro > 0.0:
		var dim := clampf(minf((INTRO - _intro) * 5.0, _intro * 4.0), 0.0, 1.0) * 0.26
		draw_rect(Rect2(-60.0, -60.0, view.x + 120.0, view.y + 120.0), Color(0.0, 0.0, 0.03, dim))
	# uyarılar: yanıp sönen çizgiler ve alanlar
	for w: Dictionary in _warns:
		var p: Vector2 = w["p"]
		var k := clampf(1.0 - float(w["t"]) / WARN, 0.0, 1.0)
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
				draw_rect(Rect2(p.x - 35.0, 0.0, 70.0, ground_y - FALL_LOW), Color(1.0, 0.3, 0.25, 0.08 + 0.12 * k * blink))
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
				# Duvar rengi: gelecek duvar. Sarı: güvenli boşluk
				var gap: float = w.get("gap", GAP)
				var wcol: Color = w.get("col", Color(0.6, 0.85, 1.0))
				draw_rect(Rect2(view.x - 46.0, 0.0, 46.0, p.y - gap), Color(wcol, 0.18 + 0.25 * k * blink))
				draw_rect(Rect2(view.x - 46.0, p.y + gap, 46.0, ground_y - p.y - gap), Color(wcol, 0.18 + 0.25 * k * blink))
				draw_rect(Rect2(0.0, p.y - gap, view.x, gap * 2.0), Color(1.0, 0.85, 0.4, 0.05 + 0.07 * k))
				draw_line(Vector2(0, p.y - gap), Vector2(view.x, p.y - gap), Color(1.0, 0.85, 0.4, 0.4 * blink), 2.0)
				draw_line(Vector2(0, p.y + gap), Vector2(view.x, p.y + gap), Color(1.0, 0.85, 0.4, 0.4 * blink), 2.0)
				if w.get("gust", false):
					_draw_bang(Vector2(view.x - 70.0, p.y - gap - 40.0), wc)
			"roots":
				# Yerde parlayan çizgi + köklerin erişeceği boy (kesik çizgi). Üstünde kal
				var hw: float = float(w["w"]) * 0.5
				var top := ground_y - ROOT_H
				draw_rect(Rect2(p.x - hw, top, hw * 2.0, ROOT_H), Color(1.0, 0.3, 0.25, 0.05 + 0.1 * k * blink))
				draw_line(Vector2(p.x - hw, ground_y - 3.0), Vector2(p.x + hw, ground_y - 3.0), Color(c, 0.5 + 0.5 * blink), 6.0)
				draw_dashed_line(Vector2(p.x - hw, top), Vector2(p.x + hw, top), wc, 3.0, 16.0)
				for j in 5:
					var rx := p.x - hw + (j + 0.5) * hw * 0.4
					var th := 8.0 + 22.0 * k
					draw_colored_polygon(PackedVector2Array([Vector2(rx - 9.0, ground_y), Vector2(rx, ground_y - th), Vector2(rx + 9.0, ground_y)]), Color(0.22, 0.16, 0.08, 0.9 * a))
				_draw_bang(Vector2(p.x, top - 34.0), wc)
			"burrow":
				# Yayın izi: kesik noktalar; yerde kum kabarır
				for j in 15:
					var u := float(j) / 14.0
					draw_circle(_arc(w, u), 6.0 + 3.0 * k, Color(1.0, 0.45, 0.25, (0.45 + 0.5 * k) * (0.7 + 0.3 * blink)))
				var a0: Vector2 = w["a"]
				for j in 4:
					draw_circle(Vector2(a0.x - 30.0 + j * 20.0, ground_y - 4.0 - k * 10.0 * float(j % 2)), 7.0 + k * 5.0, Color(c, 0.75))
				_draw_bang(Vector2(minf(a0.x, view.x - 40.0), ground_y - 90.0), wc)
			"bubbles":
				# Yerde fokurdayan noktalar ve kabarcığın gideceği yol
				var vy: float = w["vy"]
				for x: float in w["xs"]:
					for j in 3:
						draw_circle(Vector2(x - 14.0 + j * 14.0, ground_y - 6.0 - absf(sin(_t * 9.0 + j)) * 8.0 * k), 4.0 + 3.0 * k, Color(0.55, 1.0, 0.5, 0.75))
					for j in range(1, 7):
						var tt := j * 0.35
						draw_circle(Vector2(x - 150.0 * tt, ground_y - vy * tt), 3.0, Color(0.6, 1.0, 0.55, (0.15 + 0.3 * k) * blink))
			"shards":
				# Yelpazenin çizgileri; boşluk (alevin yeri) çizilmez
				for ang: float in w["angs"]:
					draw_line(p, p + Vector2.from_angle(ang) * 760.0, Color(0.75, 0.9, 1.0, (0.12 + 0.35 * k) * blink), 2.0)
				draw_circle(p, 60.0 + k * 30.0, Color(0.7, 0.9, 1.0, 0.14 * blink))
			"stones":
				# Yerde büyüyen gölgeler ve düşüş çizgisi
				for j in (w["xs"] as Array).size():
					var x: float = w["xs"][j]
					var sw: float = float(w["hs"][j]) * 0.8 * (0.4 + 0.6 * k)
					draw_dashed_line(Vector2(x, 0.0), Vector2(x, ground_y - 12.0), Color(1.0, 0.4, 0.3, 0.35 * blink), 3.0, 18.0)
					draw_rect(Rect2(x - sw * 0.5, ground_y - 9.0, sw, 10.0), Color(0.0, 0.0, 0.0, 0.35 + 0.3 * k))
					draw_rect(Rect2(x - sw * 0.5, ground_y - 9.0, sw, 10.0), Color(wc, wc.a * 0.8), false, 2.0)
				_draw_bang(Vector2(float(w["xs"][0]), 170.0), wc)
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
			"shard":
				var d: Vector2 = Vector2(s["v"]).normalized()
				var n := d.orthogonal()
				draw_colored_polygon(PackedVector2Array([p + d * 20.0, p + n * 6.0, p - d * 16.0, p - n * 6.0]), Color(0.8, 0.95, 1.0, 0.95))
				draw_line(p - d * 16.0, p - d * 40.0, Color(0.6, 0.85, 1.0, 0.35), 4.0)
			"bubble":
				var r: float = s["r"]
				draw_circle(p, r + 8.0, Color(0.45, 1.0, 0.4, 0.15))
				draw_circle(p, r, Color(0.35, 0.75, 0.3, 0.6))
				draw_arc(p, r, 0.0, TAU, 20, Color(0.7, 1.0, 0.55, 0.9), 3.0)
				draw_circle(p + Vector2(-r * 0.35, -r * 0.35), r * 0.22, Color(1, 1, 1, 0.75))
			"worm":
				var u := clampf(float(s["t"]) / float(s["life"]), 0.0, 1.0)
				var dark := Color(0.12, 0.08, 0.04, 0.95)
				for j in range(5, -1, -1):
					var q := _arc(s, maxf(0.0, u - j * 0.045))
					if q.y < ground_y + 10.0:
						draw_circle(q, 38.0 - j * 4.0, Color(c, 0.6) if j % 2 == 0 else dark)
						draw_circle(q, 30.0 - j * 4.0, dark)
				var hq := _arc(s, u)
				if hq.y < ground_y + 10.0:
					draw_circle(hq + Vector2(-14.0, -10.0), 6.0, Color(1.0, 0.9, 0.6))
			"stone":
				var sz: float = s["s"]
				var rr := Rect2(p - Vector2(sz * 0.4, sz * 0.5), Vector2(sz * 0.8, sz))
				draw_rect(rr, Color(0.2, 0.16, 0.15, 0.97))
				draw_rect(rr, Color(c, 0.7), false, 3.0)
				draw_line(rr.position + Vector2(sz * 0.2, 0.0), rr.position + Vector2(sz * 0.35, sz * 0.45), Color(c, 0.6), 2.0)
			"wave":
				var gy: float = p.y
				var gap: float = s["gap"]
				var wd: float = s["w"]
				var wcol: Color = s.get("col", Color(0.6, 0.85, 1.0))
				for seg: Array in [[0.0, gy - gap], [gy + gap, ground_y]]:
					var y0: float = seg[0]
					var y1: float = seg[1]
					draw_rect(Rect2(p.x - wd * 0.5, y0, wd, y1 - y0), Color(wcol, 0.55))
					draw_rect(Rect2(p.x - wd * 0.2, y0, wd * 0.4, y1 - y0), Color(wcol.lightened(0.6), 0.7))
					var yy := y0
					if s.get("gust", false):
						# Rüzgâr: kıvrılan çizgiler
						while yy < y1 - 10.0:
							var off := sin(_t * 14.0 + yy * 0.05) * 10.0
							draw_line(Vector2(p.x - wd * 0.5 + off, yy), Vector2(p.x + wd * 0.9 + off, yy + 8.0), Color(1.0, 0.92, 0.75, 0.6), 3.0)
							yy += 30.0
					else:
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
				if s.get("style", "") == "roots":
					# Kökler: hızla büyür, sonra solar
					var grow := clampf(float(s["t"]) / 0.12, 0.0, 1.0)
					var ra := clampf((1.0 - k) * 2.0, 0.0, 1.0)
					for j in 5:
						var rx := p.x - wd * 0.5 + (j + 0.5) * wd / 5.0
						var hh := maxf((ground_y - y0) * grow * (0.8 + 0.2 * sin(j * 1.7)), 8.0)
						var tip := Vector2(rx + sin(j * 2.3) * 16.0, ground_y - hh)
						draw_colored_polygon(PackedVector2Array([Vector2(rx - 24.0, ground_y), tip, Vector2(rx + 24.0, ground_y)]), Color(0.2, 0.14, 0.07, 0.95 * ra))
						draw_line(Vector2(rx, ground_y), tip, Color(c, 0.7 * ra), 3.0)
					continue
				draw_rect(Rect2(p.x - wd * 0.5, y0, wd, y1 - y0), Color(c, 0.35 * alpha))
				draw_rect(Rect2(p.x - wd * 0.25, y0, wd * 0.5, y1 - y0), Color(c.lightened(0.4), 0.6 * alpha))
				for j in 6:
					var yy := y0 + fposmod(_t * 900.0 + j * 120.0, y1 - y0)
					draw_circle(Vector2(p.x + sin(_t * 20.0 + j) * wd * 0.3, yy), 5.0, Color(1, 1, 1, 0.5 * alpha))
	# 2. evre: renk öfkeye kayar, gözler parlar
	var ce := c.lerp(Color(1.0, 0.3, 0.2), 0.55) if phase == 2 else c
	if _dying > 0.0:
		_draw_defeat(c, a)
	else:
		_draw_boss(boss_pos(), ce, a)
	if max_hp > 0 and active:
		_draw_ayaz_ui(a)
	# Ad kartı (giriş) ve öfke parlaması
	if active and _intro > 0.0:
		var na := clampf(minf((INTRO - _intro) * 6.0, _intro * 4.0), 0.0, 1.0)
		var cy := view.y * 0.21
		draw_rect(Rect2(0.0, cy - 58.0, view.x, 104.0), Color(0.0, 0.0, 0.0, 0.5 * na))
		draw_line(Vector2(0.0, cy - 58.0), Vector2(view.x, cy - 58.0), Color(c, 0.7 * na), 3.0)
		draw_line(Vector2(0.0, cy + 46.0), Vector2(view.x, cy + 46.0), Color(c, 0.7 * na), 3.0)
		_text_c(tr(str(b["name"])).to_upper(), cy + 18.0, 56, Color(c.lightened(0.35), na))
	if _rage > 0.0 and active:
		var ra := clampf(_rage * 3.0, 0.0, 1.0)
		var pop := 1.0 + maxf(0.0, _rage - 0.7) * 2.0
		var cy2 := view.y * 0.21
		draw_rect(Rect2(0.0, cy2 - 36.0, view.x, 64.0), Color(0.35, 0.0, 0.0, 0.45 * ra))
		_text_c(tr("ÖFKELENDİ!"), cy2 + 12.0, int(40.0 * pop), Color(1.0, 0.45, 0.3, ra))
		draw_arc(boss_pos(), 120.0 + (0.9 - _rage) * 120.0, 0.0, TAU, 32, Color(1.0, 0.35, 0.2, 0.6 * ra), 6.0)


func _text_c(txt: String, y: float, fs: int, col: Color) -> void:
	draw_string_outline(FONT, Vector2(0.0, y), txt, HORIZONTAL_ALIGNMENT_CENTER, view.x, fs, 8, Color(0, 0, 0, 0.7 * col.a))
	draw_string(FONT, Vector2(0.0, y), txt, HORIZONTAL_ALIGNMENT_CENTER, view.x, fs, col)


## Yenilgi: yaratık sarsılır, çatlaklardan ışık sızar, kora dönüşüp dağılır, sonunda parlama
func _draw_defeat(c: Color, a: float) -> void:
	var k := clampf(1.0 - _dying / DIE, 0.0, 1.0)
	var gp := boss_pos()
	var body_a := a * (1.0 - smoothstep(0.45, 1.0, k))
	if body_a > 0.0:
		_draw_boss(gp, c.lerp(Color(1.0, 0.7, 0.3), k), body_a)
	# Çatlaklar
	var hot := Color(1.0, 0.85, 0.45, a * minf(1.0, k * 3.0) * (1.0 - smoothstep(0.7, 1.0, k)))
	for i in 6:
		var dir := Vector2.from_angle(i * 1.05 + 0.4)
		var mid := gp + dir * (20.0 + 50.0 * k) + dir.orthogonal() * 14.0
		draw_line(gp, mid, hot, 4.0)
		draw_line(mid, gp + dir * (40.0 + 120.0 * k), hot, 3.0)
	# Kor parçacıkları yükselir
	for i in 16:
		var ang := i * 2.39
		var st := gp + Vector2(cos(ang), sin(ang)) * (20.0 + float(i % 5) * 18.0)
		var q := st + Vector2(sin(i * 1.3 + _t * 3.0) * 30.0 * k, -k * k * (160.0 + (i % 4) * 50.0))
		var er := (5.0 + float(i % 3) * 2.0) * (1.0 - k * 0.6)
		draw_circle(q, er * 2.2, Color(1.0, 0.5, 0.15, 0.25 * a * smoothstep(0.1, 0.4, k)))
		draw_circle(q, er, Color(1.0, 0.8, 0.35, a * smoothstep(0.1, 0.4, k) * (1.0 - smoothstep(0.85, 1.0, k))))
	# Son parlama
	if k > 0.7:
		var fk := (k - 0.7) / 0.3
		draw_circle(gp, 60.0 + fk * 260.0, Color(1.0, 0.95, 0.8, 0.5 * (1.0 - fk) * a))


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
