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
	_quality()
	_fx.clear()
	_flinch = 0.0
	_recoil = 0.0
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


## 2.09: Ayaz dışındaki patronlar: alev odun yuttukça patrona ateş topu gider (görsel isabet)
func wood_hit(from: Vector2) -> void:
	if not active or _intro > 0.0 or max_hp > 0:
		return
	_beam = 1.0
	_beam_from = from
	_hit_fx(12)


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
	_vis_update(delta, fire_pos)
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
			_hit_fx(10)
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
			_hit_fx(16)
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
	_recoil = 1.0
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
				_draw_dart(p, Vector2(s["v"]), c, float(s["t"]))
			"orb":
				_draw_orb(p, c, float(s["t"]))
			"shard":
				_draw_shard(p, Vector2(s["v"]).normalized(), float(s["t"]))
			"bubble":
				_draw_bubble(p, float(s["r"]), float(s["t"]))
			"worm":
				_draw_worm_shot(s, c)
			"stone":
				_draw_stone(p, float(s["s"]), c, s.get("landed", false), float(s["t"]))
			"wave":
				var gy: float = p.y
				var gap: float = s["gap"]
				var wd: float = s["w"]
				var wcol: Color = s.get("col", Color(0.6, 0.85, 1.0))
				for seg: Array in [[0.0, gy - gap], [gy + gap, ground_y]]:
					var y0: float = seg[0]
					var y1: float = seg[1]
					if y1 - y0 < 4.0:
						continue
					if s.get("gust", false):
						_draw_dust_wall(p, y0, y1, wd, wcol)
					else:
						_draw_ice_wall(p, y0, y1, wd, wcol, y0 > 1.0)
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
				# 2.09: düz dikdörtgen yerine türüne göre çizim (çarpışma kutusu aynı)
				if life >= 1.0:
					_draw_dust_wall(p, y0, y1, wd, c)
				elif y0 <= 1.0:
					_draw_fall(p, y0, y1, wd, c, k, alpha)
				else:
					_draw_burst_up(p, y0, y1, wd, c, k, alpha)
	# 2. evre: renk öfkeye kayar, gözler parlar
	var ce := c.lerp(Color(1.0, 0.3, 0.2), 0.55) if phase == 2 else c
	if _dying > 0.0:
		_draw_defeat(c, a)
	else:
		_draw_boss(boss_pos(), ce, a)
	if max_hp > 0 and active:
		_draw_ayaz_ui(a)
	elif _beam > 0.0 and (active or _dying > 0.0):
		_draw_fireball(a)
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


## Yenilgi: yaratık sarsılır, çatlaklardan ışık sızar, beyaza kesilir ve kendi malzemesine (tüy, toz, kum,
## kanat pulu, buz, taş) ayrılarak dağılır; parçalar kora döner, sonunda parlama
func _draw_defeat(c: Color, a: float) -> void:
	var k := clampf(1.0 - _dying / DIE, 0.0, 1.0)
	var gp := boss_pos()
	var body_a := a * (1.0 - smoothstep(0.32, 0.6, k))
	if body_a > 0.0:
		_fl = clampf(k * 2.2, 0.0, 1.0) * 0.55
		_draw_boss(gp, c.lerp(Color(1.0, 0.7, 0.3), k), body_a, 1.0 + k * 0.12)
		_fl = 0.0
	# Çatlaklar
	var hot := Color(1.0, 0.85, 0.45, a * minf(1.0, k * 3.0) * (1.0 - smoothstep(0.45, 0.65, k)))
	for i in 6:
		var dir := Vector2.from_angle(i * 1.05 + 0.4)
		var mid := gp + dir * (20.0 + 50.0 * k) + dir.orthogonal() * 14.0
		draw_line(gp, mid, Color(hot, hot.a * 0.35), 10.0)
		draw_line(gp, mid, hot, 4.0)
		draw_line(mid, gp + dir * (40.0 + 120.0 * k), hot, 3.0)
	# Şok halkası (parçalanma anı)
	if k > 0.3 and k < 0.75:
		var sk := (k - 0.3) / 0.45
		draw_arc(gp, 60.0 + sk * 240.0, 0.0, TAU, 40, Color(c.lightened(0.4), 0.55 * (1.0 - sk) * a), 8.0 * (1.0 - sk) + 1.0)
	# Temalı parçalar: gövdenin malzemesi saçılır
	if k > 0.3:
		var kf := (k - 0.3) / 0.7
		var n := 14 if _q == 0 else 28
		var pal: Array = PAL[kind]
		for i in n:
			var h1 := _hash(i * 3 + 1)
			var h2 := _hash(i * 3 + 2)
			var ang := float(i) * 2.399 + h1
			var st := gp + Vector2(cos(ang), sin(ang)) * (14.0 + 70.0 * h2)
			var sp := 160.0 + 300.0 * h1
			var grav := -140.0 if (kind == 1 or kind == 3) else 520.0
			var q := st + Vector2(cos(ang), sin(ang) - 0.35) * sp * kf + Vector2(0.0, grav * kf * kf)
			var fa := a * (1.0 - smoothstep(0.55, 1.0, kf))
			var col: Color = (pal[2] as Color).lerp(Color(1.0, 0.55, 0.2), smoothstep(0.2, 0.8, kf))
			_frag(q, (6.0 + 9.0 * h2) * (1.0 - kf * 0.4), float(i) + kf * (5.0 + 8.0 * h1) * (1.0 if i % 2 == 0 else -1.0), Color(col, fa), c)
	# Kor parçacıkları yükselir
	var ne := 8 if _q == 0 else 16
	for i in ne:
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


## Alevden patrona giden ateş topu: yolun üstünde uçan top + isabette patlama halkası
## Kayan toz/kum duvarı: dönen toz yumakları, kıvrılan rüzgâr çizgileri, yumuşak kenar
func _draw_dust_wall(p: Vector2, y0: float, y1: float, wd: float, c: Color) -> void:
	var base := c.darkened(0.25)
	var yy := y0
	var i := 0
	while yy < y1:
		var sw := sin(_t * 6.0 + yy * 0.02) * wd * 0.25
		var r := wd * (0.55 + 0.15 * sin(i * 1.7 + _t * 4.0))
		draw_circle(Vector2(p.x + sw, yy), r * 1.25, Color(base, 0.22))
		draw_circle(Vector2(p.x + sw * 0.6, yy), r, Color(base.lightened(0.15), 0.45))
		draw_circle(Vector2(p.x + sw * 0.3 - r * 0.25, yy - r * 0.2), r * 0.55, Color(c.lightened(0.45), 0.4))
		yy += wd * 0.55
		i += 1
	var ly := y0 + 20.0
	while ly < y1 - 20.0:
		var ph := _t * 9.0 + ly * 0.04
		var pts := PackedVector2Array()
		for j in 7:
			var u := j / 6.0
			pts.append(Vector2(p.x - wd * 0.7 + u * wd * 1.4, ly + sin(ph + u * 3.0) * 10.0 - u * 14.0))
		draw_polyline(pts, Color(c.lightened(0.6), 0.55), 3.0, true)
		ly += 64.0
	for j in 8:
		var k := fposmod(_t * (0.9 + j * 0.13) + j * 0.37, 1.0)
		draw_circle(Vector2(p.x + wd * 0.9 - k * wd * 2.4, lerpf(y1, y0, fposmod(j * 0.29, 1.0))), 3.0 + (j % 3), Color(c.darkened(0.4), 0.8 * (1.0 - k)))


## Yukarıdan düşen buz/taş: üstten aşağı solan iz, düşen sivri parçalar, yerde çarpma tozu
func _draw_fall(p: Vector2, y0: float, y1: float, wd: float, c: Color, k: float, alpha: float) -> void:
	var e := PackedVector2Array()
	var hw := wd * 0.32
	draw_primitive(PackedVector2Array([Vector2(p.x - hw, y0), Vector2(p.x + hw, y0), Vector2(p.x + hw * 0.6, y1), Vector2(p.x - hw * 0.6, y1)]),
		PackedColorArray([Color(c, 0.0), Color(c, 0.0), Color(c.lightened(0.5), 0.75 * alpha), Color(c.lightened(0.5), 0.75 * alpha)]), e)
	for j in 4:
		var u := clampf(k * 1.6 - j * 0.12, 0.0, 1.0)
		var cy := lerpf(y0 + 40.0, y1 - 20.0, pow(u, 0.7))
		var cx := p.x + (j - 1.5) * wd * 0.22
		var ln := 46.0 - j * 6.0
		var pw := 11.0 - j
		var pts := PackedVector2Array([Vector2(cx, cy - ln), Vector2(cx + pw, cy - ln * 0.35), Vector2(cx, cy + ln * 0.25), Vector2(cx - pw, cy - ln * 0.35)])
		draw_colored_polygon(pts, Color(c.lightened(0.25), alpha))
		draw_colored_polygon(PackedVector2Array([pts[0], pts[1], pts[2]]), Color(c.darkened(0.3), 0.8 * alpha))
		draw_line(pts[0], pts[2], Color(1, 1, 1, 0.6 * alpha), 1.5, true)
	if k > 0.4:
		var bk := (k - 0.4) / 0.6
		for j in 6:
			var ang := PI + j / 5.0 * PI
			draw_circle(Vector2(p.x, y1) + Vector2.from_angle(ang) * (20.0 + 50.0 * bk), 10.0 * (1.0 - bk) + 3.0, Color(c.lightened(0.5), 0.7 * alpha))
		Cine.glow(self, Vector2(p.x, y1 - 10.0), 70.0, Color(c.lightened(0.4), 0.6 * alpha), 8)


## Yerden fışkıran sivri kaya/kum: yükselen dikenler ve savrulan taşlar
func _draw_burst_up(p: Vector2, y0: float, y1: float, wd: float, c: Color, k: float, alpha: float) -> void:
	var gy := minf(y1, ground_y)
	var grow := clampf(k * 4.0, 0.0, 1.0)
	var top := lerpf(gy, y0, grow)
	var e := PackedVector2Array()
	draw_primitive(PackedVector2Array([Vector2(p.x - wd * 0.5, top), Vector2(p.x + wd * 0.5, top), Vector2(p.x + wd * 0.5, gy), Vector2(p.x - wd * 0.5, gy)]),
		PackedColorArray([Color(c, 0.0), Color(c, 0.0), Color(c, 0.45 * alpha), Color(c, 0.45 * alpha)]), e)
	for j in 5:
		var bx := p.x - wd * 0.5 + (j + 0.5) * wd / 5.0
		var hh := (gy - top) * (0.55 + 0.45 * absf(sin(j * 2.1)))
		var tip := Vector2(bx + sin(j * 1.3) * 6.0, gy - hh)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 13.0, gy), tip, Vector2(bx + 13.0, gy)]), Color(c.darkened(0.35), 0.95 * alpha))
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 13.0, gy), tip, Vector2(bx - 2.0, gy)]), Color(c.lightened(0.2), 0.9 * alpha))
	for j in 7:
		var u := fposmod(k * 1.5 + j * 0.15, 1.0)
		draw_circle(Vector2(p.x + (j - 3) * 14.0 * (1.0 + u), lerpf(gy, y0, u)), 6.0 - u * 3.0, Color(c.darkened(0.2), alpha * (1.0 - u)))


## Ayaz'ın buz duvarı: sivri ön yüz, açık/koyu kristal yüzeyler, boşluğa bakan uçta sarkıt
func _draw_ice_wall(p: Vector2, y0: float, y1: float, wd: float, col: Color, tip_up: bool) -> void:
	var hw := wd * 0.5
	var lf := PackedVector2Array()
	var n := maxi(2, int((y1 - y0) / 34.0))
	for i in n + 1:
		var y := lerpf(y0, y1, float(i) / n)
		lf.append(Vector2(p.x - hw - (14.0 if i % 2 == 1 else 0.0), y))
	var poly := PackedVector2Array(lf)
	poly.append(Vector2(p.x + hw, y1))
	poly.append(Vector2(p.x + hw, y0))
	draw_colored_polygon(poly, Color(col.darkened(0.15), 0.9))
	for i in n:
		var a := lf[i]
		var b := lf[i + 1]
		var m := Vector2(p.x + hw * 0.2, (a.y + b.y) * 0.5)
		draw_colored_polygon(PackedVector2Array([a, m, b]), Color(col.lightened(0.45), 0.85))
		draw_colored_polygon(PackedVector2Array([a, Vector2(p.x + hw, a.y), m]), Color(col.darkened(0.35), 0.55))
		draw_line(a, m, Color(1, 1, 1, 0.55), 1.5, true)
	draw_polyline(lf, Color(1, 1, 1, 0.9), 2.5, true)
	# Boşluğa bakan uç: kısa sarkıtlar
	var ey := y0 if tip_up else y1
	var dy := -1.0 if tip_up else 1.0
	for i in 3:
		var x := p.x - hw + (i + 0.5) * wd / 3.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7.0, ey), Vector2(x + 7.0, ey), Vector2(x, ey + dy * (10.0 + 6.0 * (i % 2)))]), Color(0.9, 0.97, 1.0, 0.95))
	Cine.glow(self, Vector2(p.x, (y0 + y1) * 0.5), minf(120.0, (y1 - y0) * 0.5), Color(col, 0.18), 6)


func _draw_fireball(a: float) -> void:
	var to := boss_pos() + Vector2(-50, -40)
	var u := clampf((1.0 - _beam) * 3.0, 0.0, 1.0)   # ilk ~0.17 sn uçuş, sonra isabet
	if u < 1.0:
		var p := _beam_from.lerp(to, u) + Vector2(0, -sin(u * PI) * 60.0)
		for k in 5:
			var q := _beam_from.lerp(to, maxf(0.0, u - k * 0.05)) + Vector2(0, -sin(maxf(0.0, u - k * 0.05) * PI) * 60.0)
			draw_circle(q, 16.0 - k * 2.5, Color(1.0, 0.55 + k * 0.06, 0.2, (0.7 - k * 0.12) * a))
		Cine.glow(self, p, 70.0, Color(1.0, 0.7, 0.3, 0.8 * a), 8)
		draw_circle(p, 13.0, Color(1.0, 0.95, 0.75, a))
	else:
		var h := clampf(_beam * 1.5, 0.0, 1.0)
		Cine.glow(self, to, 150.0 * h, Color(1.0, 0.6, 0.25, 0.75 * h * a), 10)
		draw_arc(to, 40.0 + (1.0 - h) * 90.0, 0.0, TAU, 32, Color(1.0, 0.9, 0.6, 0.9 * h * a), 6.0 * h + 1.0, true)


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


## ---------------------------------------------------------------------------------------------
## Yaratık çizimleri (yalnız görsel; çarpışma ve süreler değişmez)
## Her patron: katmanlı gölgeleme (taban / gölge / ışık), alevden gelen sıcak kenar ışığı (alev solda),
## temaya göre doku (tüy, toz, kum pulu, kanat deseni, buz yüzeyi, taş), kırpan parlayan gözler,
## nefes/süzülme, saldırı öncesi hazırlık duruşu, isabette parlama + ezilme + parçacık,
## 2. evrede parlayan çatlaklar ve renk kayması. Sabit şekiller bir kez hesaplanıp saklanır.
const RIM := Color(1.0, 0.62, 0.3)
const WHITE := Color(1, 1, 1)
## [taban, gölge, ışık] her dünya için
const PAL := [
	[Color(0.2, 0.19, 0.25), Color(0.05, 0.04, 0.08), Color(0.46, 0.44, 0.52)],
	[Color(0.55, 0.4, 0.26), Color(0.24, 0.15, 0.09), Color(0.9, 0.76, 0.55)],
	[Color(0.5, 0.36, 0.22), Color(0.17, 0.1, 0.06), Color(0.88, 0.7, 0.45)],
	[Color(0.17, 0.25, 0.23), Color(0.04, 0.07, 0.08), Color(0.5, 0.72, 0.62)],
	[Color(0.45, 0.64, 0.84), Color(0.12, 0.2, 0.38), Color(0.88, 0.97, 1.0)],
	[Color(0.4, 0.36, 0.33), Color(0.13, 0.11, 0.11), Color(0.68, 0.62, 0.55)],
	[Color(0.5, 0.68, 0.95), Color(0.1, 0.14, 0.3), Color(0.9, 0.97, 1.0)],
]
var _q := 2                  # grafik kalitesi 0..2 (0 = düşük: daha az parçacık ve katman)
var _fl := 0.0               # beyaz parlama (isabet / yenilgi)
var _flinch := 0.0           # isabet tepkisi 1 -> 0
var _recoil := 0.0           # saldırı anı ileri atılma 1 -> 0
var _aim := Vector2(200, 600)
var _fx: Array = []          # isabet parçacıkları {p, v, t, life, r, rot}
var _a := 1.0
var _gp := Vector2.ZERO
var _xf := Transform2D.IDENTITY
var _sh := {}                # saklanan sabit şekiller
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_build_shapes()


func _quality() -> void:
	_q = 2
	if is_inside_tree():
		var m = get_tree().current_scene
		if m != null and "progress" in m and m.progress != null:
			_q = clampi(int(m.progress.gfx_quality), 0, 2)


func _hash(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(kind) * 78.233) * 43758.5453, 1.0)


func _ell(cx: float, cy: float, rx: float, ry: float, n: int, a0 := 0.0, a1 := TAU) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var full := absf(a1 - a0 - TAU) < 0.001
	var cnt := n if full else n + 1
	for i in cnt:
		var an := a0 + (a1 - a0) * float(i) / float(n)
		pts.append(Vector2(cx + cos(an) * rx, cy + sin(an) * ry))
	return pts


func _build_shapes() -> void:
	if not _sh.is_empty():
		return
	# Baykuş
	_sh["owl_body"] = _ell(0, 12, 64, 78, 28)
	_sh["owl_rim"] = _ell(0, 12, 62, 76, 10, PI * 0.62, PI * 1.32)
	_sh["owl_belly"] = _ell(0, 34, 40, 50, 20)
	_sh["owl_wing"] = PackedVector2Array([Vector2(0, -14), Vector2(50, -46), Vector2(104, -48), Vector2(150, -18), Vector2(158, 4),
		Vector2(140, 6), Vector2(150, 22), Vector2(126, 20), Vector2(130, 38), Vector2(104, 32), Vector2(102, 50), Vector2(78, 40),
		Vector2(66, 58), Vector2(46, 44), Vector2(0, 26)])
	_sh["owl_tuft"] = PackedVector2Array([Vector2(-50, -42), Vector2(-62, -112), Vector2(-40, -78), Vector2(-20, -60)])
	# Güve
	_sh["moth_up"] = PackedVector2Array([Vector2(4, -16), Vector2(44, -88), Vector2(100, -124), Vector2(150, -112), Vector2(160, -78),
		Vector2(140, -40), Vector2(96, -6), Vector2(20, 8)])
	_sh["moth_lo"] = PackedVector2Array([Vector2(4, 4), Vector2(84, 6), Vector2(124, 42), Vector2(116, 88), Vector2(84, 116),
		Vector2(52, 108), Vector2(22, 64)])
	_sh["moth_thorax"] = _ell(0, -18, 28, 34, 20)
	# Buz Devi
	_sh["ice_torso"] = PackedVector2Array([Vector2(-128, 150), Vector2(-138, 22), Vector2(-110, -40), Vector2(-58, -64),
		Vector2(58, -64), Vector2(110, -40), Vector2(138, 22), Vector2(128, 150)])
	# yüzey: [üçgen, aydınlık (-1 koyu .. 1 açık)]
	_sh["ice_facets"] = [
		[PackedVector2Array([Vector2(-58, -64), Vector2(0, -16), Vector2(-110, -40)]), 0.7],
		[PackedVector2Array([Vector2(58, -64), Vector2(0, -16), Vector2(110, -40)]), 0.2],
		[PackedVector2Array([Vector2(-110, -40), Vector2(0, -16), Vector2(-64, 62)]), 0.3],
		[PackedVector2Array([Vector2(110, -40), Vector2(0, -16), Vector2(64, 62)]), -0.4],
		[PackedVector2Array([Vector2(-64, 62), Vector2(0, -16), Vector2(64, 62)]), 0.1],
		[PackedVector2Array([Vector2(-138, 22), Vector2(-110, -40), Vector2(-64, 62)]), 0.45],
		[PackedVector2Array([Vector2(138, 22), Vector2(110, -40), Vector2(64, 62)]), -0.6],
		[PackedVector2Array([Vector2(-128, 150), Vector2(-138, 22), Vector2(-64, 62)]), 0.0],
		[PackedVector2Array([Vector2(128, 150), Vector2(138, 22), Vector2(64, 62)]), -0.7],
		[PackedVector2Array([Vector2(-128, 150), Vector2(-64, 62), Vector2(0, 150)]), -0.2],
		[PackedVector2Array([Vector2(128, 150), Vector2(64, 62), Vector2(0, 150)]), -0.5],
		[PackedVector2Array([Vector2(-64, 62), Vector2(64, 62), Vector2(0, 150)]), -0.3],
	]
	_sh["ice_arm"] = PackedVector2Array([Vector2(-8, -16), Vector2(18, -8), Vector2(10, 70), Vector2(-4, 118), Vector2(-34, 120), Vector2(-40, 60)])
	_sh["ice_head"] = PackedVector2Array([Vector2(-44, -100), Vector2(-14, -128), Vector2(22, -126), Vector2(48, -98), Vector2(46, -58),
		Vector2(20, -38), Vector2(-20, -38), Vector2(-46, -60)])
	# Taş Bekçi: kayalar
	_sh["rock"] = PackedVector2Array([Vector2(-1.0, -0.3), Vector2(-0.55, -0.9), Vector2(0.35, -0.95), Vector2(1.0, -0.35),
		Vector2(0.85, 0.55), Vector2(0.1, 0.95), Vector2(-0.75, 0.7)])
	_sh["hex"] = _ell(0, 0, 1, 1, 6, -PI / 6.0, TAU - PI / 6.0)
	# 2. evre çatlakları (yerel koordinat)
	_sh["cracks"] = [
		[[Vector2(-30, -10), Vector2(-14, 18), Vector2(-24, 44), Vector2(-8, 70)], [Vector2(26, 0), Vector2(14, 30), Vector2(30, 56)]],
		[[Vector2(-40, -110), Vector2(-20, -60), Vector2(-30, -10), Vector2(-10, 40)], [Vector2(30, -100), Vector2(14, -40), Vector2(22, 10)]],
		[[Vector2(10, -50), Vector2(30, -20), Vector2(20, 12), Vector2(44, 30)], [Vector2(60, 50), Vector2(80, 80), Vector2(110, 96)]],
		[[Vector2(-100, -90), Vector2(-80, -60), Vector2(-90, -30)], [Vector2(100, -90), Vector2(80, -60), Vector2(90, -30)], [Vector2(0, 20), Vector2(-6, 50), Vector2(4, 80)]],
		[[Vector2(-80, -30), Vector2(-50, 10), Vector2(-70, 60), Vector2(-40, 110)], [Vector2(60, -40), Vector2(40, 20), Vector2(70, 80)], [Vector2(-20, -110), Vector2(-4, -80), Vector2(-16, -56)]],
		[[Vector2(-80, -10), Vector2(-50, 30), Vector2(-66, 80), Vector2(-30, 130)], [Vector2(70, 0), Vector2(40, 60), Vector2(76, 110)], [Vector2(-30, -110), Vector2(-10, -70), Vector2(-26, -24)]],
		[[Vector2(-80, -60), Vector2(-40, -40), Vector2(-20, -70)], [Vector2(20, -80), Vector2(50, -50), Vector2(90, -60)]],
	]


## Renk: isabet parlaması ve saydamlık uygulanır
func _k(col: Color, al := 1.0) -> Color:
	var r := col.lerp(WHITE, _fl)
	r.a = col.a * _a * al
	return r


func _loc(t: Transform2D) -> void:
	draw_set_transform_matrix(_xf * t)


func _base() -> void:
	draw_set_transform_matrix(_xf)


## Dikey geçişli çokgen (köşe renkleri): üst ışık, alt gölge; sol kenara alev ışığı düşer
func _gpoly(pts: PackedVector2Array, top: Color, bot: Color, y0: float, y1: float, warm := 0.0) -> void:
	var cols := PackedColorArray()
	cols.resize(pts.size())
	var minx := INF
	var maxx := -INF
	if warm > 0.0:
		for q in pts:
			minx = minf(minx, q.x)
			maxx = maxf(maxx, q.x)
	for i in pts.size():
		var q := pts[i]
		var cc := top.lerp(bot, clampf((q.y - y0) / maxf(y1 - y0, 1.0), 0.0, 1.0))
		if warm > 0.0:
			cc = cc.lerp(RIM, warm * clampf(1.0 - (q.x - minx) / maxf(maxx - minx, 1.0) * 2.5, 0.0, 1.0))
		cols[i] = _k(cc)
	draw_polygon(pts, cols)


## Katmanlı top: gölge, taban, ışık, alev kenar ışığı
func _ball(p: Vector2, r: float, pal: Array, rim := 0.6) -> void:
	draw_circle(p, r, _k(pal[1]))
	draw_circle(p + Vector2(-r * 0.1, -r * 0.12), r * 0.84, _k(pal[0]))
	if _q > 0:
		draw_circle(p + Vector2(-r * 0.28, -r * 0.32), r * 0.42, _k(Color(pal[2], 0.35)))
	draw_circle(p + Vector2(-r * 0.38, -r * 0.42), r * 0.16, _k(Color(pal[2], 0.6)))
	if rim > 0.0:
		draw_arc(p, r - 1.5, PI * 0.62, PI * 1.3, 10, _k(Color(RIM, rim)), maxf(2.0, r * 0.08), true)


func _blink() -> float:
	var bt := fmod(_t + float(kind) * 0.77, 3.3)
	return 1.0 if bt > 0.16 else absf(bt - 0.08) / 0.08


## Parlayan, kırpan göz; bebek alevi izler
func _eye(p: Vector2, r: float, col: Color, slit := false, lid := 0.0) -> void:
	var open := clampf(1.0 - lid, 0.05, 1.0) * _blink()
	draw_circle(p, r * 2.3, _k(Color(col, 0.1)))
	draw_circle(p, r * 1.55, _k(Color(col, 0.22)))
	if open < 0.18:
		draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), _k(col.lightened(0.3)), maxf(2.0, r * 0.25), true)
		return
	_loc(Transform2D(0.0, Vector2(1.0, open), 0.0, p))
	draw_circle(Vector2.ZERO, r, _k(col.darkened(0.35)))
	draw_circle(Vector2(-r * 0.06, -r * 0.08), r * 0.82, _k(col.lightened(0.3)))
	var lk := (_aim - _gp).normalized() * r * 0.28
	var pc := Color(0.03, 0.02, 0.04)
	if slit:
		draw_colored_polygon(PackedVector2Array([lk + Vector2(0, -r * 0.8), lk + Vector2(r * 0.2, 0), lk + Vector2(0, r * 0.8), lk + Vector2(-r * 0.2, 0)]), _k(pc))
	else:
		draw_circle(lk, r * 0.42, _k(pc))
	draw_circle(lk + Vector2(-r * 0.32, -r * 0.34), r * 0.2, _k(Color(1, 1, 1, 0.95)))
	_base()


func _glow(p: Vector2, r: float, col: Color) -> void:
	Cine.glow(self, p, r, _k(col), 5 if _q == 0 else 9)


func _windup() -> float:
	var w := 0.0
	for x: Dictionary in _warns:
		w = maxf(w, clampf(1.0 - float(x["t"]) / WARN, 0.0, 1.0))
	return w


func _cracks(ce: Color) -> void:
	var pulse := 0.65 + 0.35 * sin(_t * 7.0)
	for path: Array in _sh["cracks"][kind]:
		var pts := PackedVector2Array(path)
		draw_polyline(pts, _k(Color(ce, 0.3 * pulse)), 9.0, true)
		draw_polyline(pts, _k(Color(ce.lightened(0.5), 0.95 * pulse)), 3.0, true)


func _draw_boss(gp: Vector2, c: Color, a: float, grow := 1.0) -> void:
	_a = a
	_gp = gp
	var w := _windup()
	var ph2 := phase == 2
	var fl := _flinch
	var pal: Array = PAL[kind].duplicate()
	if ph2:
		pal[0] = (pal[0] as Color).lerp(Color(0.42, 0.1, 0.08), 0.22)
		pal[1] = (pal[1] as Color).lerp(Color(0.2, 0.02, 0.02), 0.25)
	var save_fl := _fl
	_fl = maxf(_fl, fl * 0.7)
	# Arka ışık halesi
	var aura := 0.04 + (0.03 * (0.5 + 0.5 * sin(_t * 5.0)) if ph2 else 0.0) + w * 0.03
	for k in (2 if _q == 0 else 4):
		draw_circle(gp + Vector2(0, 20), 110.0 + k * 28.0, Color(c, aura * a))
	# Duruş: nefes, hazırlık (geri yaslanıp çömelir), saldırı anı (ileri atılır), isabet (ezilir)
	var br := sin(_t * 2.2 + kind) * 0.025
	var sc := Vector2(1.0 + w * 0.05 - _recoil * 0.05 + fl * 0.14, 1.0 + br - w * 0.07 + _recoil * 0.06 - fl * 0.12) * grow
	var rot := w * 0.09 - _recoil * 0.07 + sin(_t * 40.0) * 0.03 * fl
	var off := Vector2(w * 10.0 - _recoil * 22.0 + fl * 14.0, w * 6.0)
	_xf = Transform2D(rot, sc, 0.0, gp + off)
	_base()
	match kind:
		0:
			_owl(c, pal, w, ph2)
		1:
			_dust(c, pal, w, ph2)
		2:
			_worm(c, pal, w, ph2)
		3:
			_moth(c, pal, w, ph2)
		4:
			_giant(c, pal, w, ph2)
		5:
			_golem(c, pal, w, ph2)
		_:
			# Ayaz: buzdan dev kurt (hikâyedeki kötü). Saldırmadan önce ağzını açar
			var jaw := (0.25 + 0.25 * sin(_t * 2.0)) if _warns.is_empty() else maxf(0.6, w)
			if ph2:
				for i in (4 if _q == 0 else 8):
					var an := _t * 1.4 + i * TAU / 8.0
					var q := Vector2(cos(an) * 150.0, sin(an) * 70.0 - 20.0)
					_shard_poly(q, Vector2.from_angle(an + PI * 0.5), 1.3, 0.8)
			Cine.wolf(self, Vector2(30, 40), 230.0, -1.0, jaw, a, _t)
			if fl > 0.0 or _fl > 0.0:
				draw_circle(Vector2(30, -20), 120.0, Color(1, 1, 1, maxf(fl * 0.35, _fl * 0.5) * a))
			if ph2:
				_glow(Vector2(-116, -58), 40.0, Color(1.0, 0.4, 0.3, 0.6))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_fl = save_fl
	# İsabet parçacıkları
	for f: Dictionary in _fx:
		var fk := float(f["t"]) / float(f["life"])
		_frag(f["p"], float(f["r"]) * (1.0 - fk * 0.5), float(f["rot"]) + fk * 6.0, Color((PAL[kind][2] as Color).lerp(c, 0.4), a * (1.0 - fk)), c)


## Tema parçası: tüy, toz, kum pulu, kanat pulu, buz kıymığı, taş yongası
func _frag(p: Vector2, r: float, rot: float, col: Color, c: Color) -> void:
	draw_set_transform_matrix(Transform2D(rot, Vector2.ONE, 0.0, p))
	match kind:
		0:
			draw_colored_polygon(PackedVector2Array([Vector2(-r * 1.6, 0), Vector2(0, -r * 0.45), Vector2(r * 1.6, 0), Vector2(0, r * 0.45)]), col)
			draw_line(Vector2(-r * 1.8, 0), Vector2(r * 1.6, 0), Color(col.lightened(0.4), col.a), 1.5)
		1:
			draw_circle(Vector2.ZERO, r * 1.3, Color(col, col.a * 0.35))
			draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.5, -r * 0.3), Vector2(r * 0.2, -r * 0.5), Vector2(r * 0.5, r * 0.2), Vector2(-r * 0.2, r * 0.45)]), Color(col.darkened(0.3), col.a))
		2:
			draw_colored_polygon(PackedVector2Array([Vector2(-r, -r * 0.3), Vector2(r, -r * 0.5), Vector2(r * 0.8, r * 0.4), Vector2(-r * 0.8, r * 0.5)]), col)
			draw_line(Vector2(-r, -r * 0.3), Vector2(r, -r * 0.5), Color(col.lightened(0.4), col.a), 2.0)
		3:
			draw_circle(Vector2.ZERO, r * 1.4, Color(c, col.a * 0.25))
			draw_colored_polygon(PackedVector2Array([Vector2(0, -r), Vector2(r * 0.6, 0), Vector2(0, r), Vector2(-r * 0.6, 0)]), Color(col.lerp(c, 0.5), col.a))
		5:
			draw_colored_polygon(PackedVector2Array([Vector2(-r, -r * 0.6), Vector2(r * 0.4, -r), Vector2(r, r * 0.3), Vector2(-r * 0.2, r)]), Color(col.darkened(0.25), col.a))
			draw_colored_polygon(PackedVector2Array([Vector2(-r, -r * 0.6), Vector2(r * 0.4, -r), Vector2(0, -r * 0.1)]), Color(col.lightened(0.25), col.a))
		_:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -r * 1.5), Vector2(r * 0.5, 0), Vector2(0, r)]), Color(col.lightened(0.3), col.a))
			draw_colored_polygon(PackedVector2Array([Vector2(0, -r * 1.5), Vector2(0, r), Vector2(-r * 0.5, 0)]), Color(col.darkened(0.15), col.a))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _hit_fx(n: int) -> void:
	_flinch = 1.0
	if _q == 0:
		n = int(n * 0.5)
	var gp := boss_pos()
	for i in n:
		var ang := _rng.randf() * TAU
		_fx.append({"p": gp + Vector2.from_angle(ang) * 40.0, "v": Vector2.from_angle(ang) * _rng.randf_range(140.0, 340.0) + Vector2(0, -80),
			"t": 0.0, "life": _rng.randf_range(0.45, 0.85), "r": _rng.randf_range(4.0, 8.0), "rot": _rng.randf() * TAU})
	while _fx.size() > 40:
		_fx.pop_front()


func _vis_update(delta: float, fire_pos: Vector2) -> void:
	_flinch = maxf(0.0, _flinch - delta * 3.0)
	_recoil = maxf(0.0, _recoil - delta * 4.0)
	_aim = fire_pos
	for i in range(_fx.size() - 1, -1, -1):
		var f: Dictionary = _fx[i]
		f["t"] = float(f["t"]) + delta
		f["v"] = Vector2(f["v"]) + Vector2(0, (-60.0 if (kind == 1 or kind == 3) else 520.0) * delta)
		f["p"] = Vector2(f["p"]) + Vector2(f["v"]) * delta
		if float(f["t"]) >= float(f["life"]):
			_fx.remove_at(i)


# ---------------------------------------------------------------- 0: Kara Baykuş
func _owl(c: Color, pal: Array, w: float, ph2: bool) -> void:
	var flap := sin(_t * (9.0 if ph2 else 5.5)) * 0.3 + w * 0.55
	# Kanatlar (arka katman)
	for side in [1.0, -1.0]:
		_loc(Transform2D(-flap * side, Vector2(side, 1.0), 0.0, Vector2(side * 40.0, -4.0)))
		_gpoly(_sh["owl_wing"], (pal[0] as Color).lightened(0.08), pal[1], -50.0, 55.0)
		# Tüy sıraları: ana tüyler ve örtü tüyleri
		for j in 5:
			var x := 60.0 + j * 20.0
			draw_line(Vector2(x - 26.0, -20.0 + j * 2.0), Vector2(x + 6.0, 40.0 - j * 6.0), _k(Color(pal[1], 0.9)), 2.5, true)
		if _q > 0:
			for j in 4:
				draw_arc(Vector2(26.0 + j * 22.0, -18.0 + j * 2.0), 14.0, 0.2, PI - 0.2, 6, _k(Color(pal[2], 0.35)), 2.0, true)
		draw_polyline(PackedVector2Array([Vector2(0, -14), Vector2(50, -46), Vector2(104, -48), Vector2(150, -18)]), _k(Color(pal[2], 0.55) if side > 0.0 else Color(RIM, 0.7)), 2.5, true)
	_base()
	# Kulak tüyleri
	for side in [1.0, -1.0]:
		_loc(Transform2D(0.0, Vector2(side, 1.0 + (0.12 if ph2 else 0.0) + w * 0.08), 0.0, Vector2.ZERO))
		_gpoly(_sh["owl_tuft"], pal[0], pal[1], -112.0, -40.0)
		draw_line(Vector2(-48, -52), Vector2(-58, -100), _k(Color(pal[2], 0.5)), 2.0, true)
	_base()
	# Gövde
	_gpoly(_sh["owl_body"], (pal[0] as Color).lightened(0.12), pal[1], -66.0, 90.0, 0.25)
	draw_colored_polygon(_sh["owl_belly"], _k(Color(pal[2], 0.22)))
	# Göğüs tüy desenleri (v şeklinde)
	for row in (2 if _q == 0 else 4):
		for col in 3 - row % 2:
			var q := Vector2(-22.0 + col * 22.0 + (11.0 if row % 2 == 1 else 0.0), 10.0 + row * 18.0)
			draw_polyline(PackedVector2Array([q + Vector2(-7, -4), q, q + Vector2(7, -4)]), _k(Color(pal[1], 0.75)), 2.0, true)
	# Yüz diski
	for side in [-1.0, 1.0]:
		draw_circle(Vector2(side * 24.0, -28.0), 30.0, _k(Color((pal[0] as Color).lightened(0.18), 0.95)))
		draw_arc(Vector2(side * 24.0, -28.0), 30.0, 0.0, TAU, 20, _k(Color(pal[1], 0.8)), 2.5, true)
	draw_polyline(_sh["owl_rim"], _k(Color(RIM, 0.75)), 3.0, true)
	# Pençeler
	for side in [-1.0, 1.0]:
		for j in 3:
			var b := Vector2(side * 22.0 + (j - 1) * 8.0, 86.0)
			draw_line(b, b + Vector2((j - 1) * 4.0, 12.0), _k(Color(0.85, 0.7, 0.3)), 3.0, true)
	# Gaga
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -16), Vector2(8, -16), Vector2(0, 6)]), _k(Color(0.9, 0.66, 0.22)))
	draw_line(Vector2(-8, -16), Vector2(0, 6), _k(Color(1.0, 0.9, 0.6)), 1.5, true)
	# Gözler; öfkede çatık kaş
	for side in [-1.0, 1.0]:
		_eye(Vector2(side * 24.0, -30.0), 14.0, c.lightened(0.15), false, 0.25 if (ph2 or w > 0.3) else 0.0)
	if ph2 or w > 0.3:
		for side in [-1.0, 1.0]:
			draw_line(Vector2(side * 6.0, -40.0), Vector2(side * 42.0, -52.0), _k(pal[1]), 5.0, true)
	if ph2:
		_cracks(c)


# ---------------------------------------------------------------- 1: Toz Hortumu
func _dust_w(y: float) -> float:
	return 16.0 + 104.0 * pow(clampf((130.0 - y) / 255.0, 0.0, 1.0), 1.3)


func _dust(c: Color, pal: Array, w: float, ph2: bool) -> void:
	var spin := _t * (8.0 if ph2 else 5.0) * (1.0 + w)
	var sq := 1.0 - w * 0.12
	var sway := func(y: float) -> float: return sin(_t * 3.0 + y * 0.018) * 14.0 * (130.0 - y) / 255.0
	# Arkadaki uçan taşlar
	var nd := 4 if _q == 0 else 7
	for i in nd:
		var an := spin * 0.6 + i * TAU / nd
		if sin(an) < 0.0:
			var y := -90.0 + i * 30.0
			_rock(Vector2(cos(an) * _dust_w(y) * 1.15 * sq + sway.call(y), y), 7.0 + (i % 3) * 2.0, Color(pal[1], 0.8), an)
	# Huni gövdesi
	var pts := PackedVector2Array()
	var n := 9
	for j in n:
		var y := -125.0 + j * 255.0 / (n - 1)
		pts.append(Vector2(-_dust_w(y) * sq + sway.call(y), y))
	for j in range(n - 1, -1, -1):
		var y := -125.0 + j * 255.0 / (n - 1)
		pts.append(Vector2(_dust_w(y) * sq + sway.call(y), y))
	_gpoly(pts, (pal[0] as Color).lightened(0.05), Color((pal[1] as Color).lerp(pal[0], 0.4), 0.55), -125.0, 130.0, 0.35)
	# İç karanlık çekirdek
	var core := PackedVector2Array()
	for j in n:
		var y := -110.0 + j * 230.0 / (n - 1)
		core.append(Vector2(-_dust_w(y) * 0.45 * sq + sway.call(y), y))
	for j in range(n - 1, -1, -1):
		var y := -110.0 + j * 230.0 / (n - 1)
		core.append(Vector2(_dust_w(y) * 0.45 * sq + sway.call(y), y))
	draw_colored_polygon(core, _k(Color(pal[1], 0.45)))
	# Dönen toz bantları (yalnız ön yarı)
	for k in (5 if _q == 0 else 8):
		var y := -112.0 + k * 31.0
		var wr := _dust_w(y) * sq
		var cx: float = sway.call(y)
		for i in 3:
			var a0 := fposmod(spin + k * 0.9 + i * 2.1, TAU)
			if a0 > 0.2 and a0 < PI - 0.9:
				var st := PackedVector2Array()
				for m in 5:
					var an := a0 + m * 0.18
					st.append(Vector2(cx + cos(an) * wr, y + sin(an) * wr * 0.22))
				draw_polyline(st, _k(Color(pal[2], 0.55)), 3.0, true)
	# Katman bantları: huninin önünde koyu kıvrımlar (dönüş hissi)
	for k in 6:
		var y := -100.0 + k * 40.0 + fposmod(_t * 30.0, 40.0)
		if y < 120.0:
			var wr := _dust_w(y) * sq
			draw_polyline(_ell(sway.call(y), y, wr * 0.98, wr * 0.2, 8, 0.15, PI - 0.15), _k(Color(pal[1], 0.35)), 4.0, true)
	# Üstteki bulut başlığı: yassı, koyu fırtına bulutu
	var cx0: float = sway.call(-125.0)
	_gpoly(_ell(cx0, -126.0, 132.0, 30.0, 18), (pal[0] as Color).lightened(0.1), pal[1], -156.0, -96.0, 0.4)
	for i in 3:
		var an := spin * 0.5 + i * 2.1
		draw_polyline(_ell(cx0, -128.0, 110.0 - i * 28.0, 22.0 - i * 5.0, 6, an, an + 1.6), _k(Color(pal[2], 0.5)), 2.5, true)
	# Kenarlardan savrulan toz kıvrımları
	for k in (3 if _q == 0 else 6):
		var y := -96.0 + k * 38.0
		var side := 1.0 if k % 2 == 0 else -1.0
		var ex: float = _dust_w(y) * sq * side + float(sway.call(y))
		var ph := fposmod(_t * 1.6 + k * 0.3, 1.0)
		var wisp := PackedVector2Array()
		for m in 5:
			var u := m / 4.0
			wisp.append(Vector2(ex + side * (u * 30.0 + ph * 18.0), y - u * 10.0 + sin(u * 3.0 + _t * 4.0) * 5.0))
		draw_polyline(wisp, _k(Color(pal[2], 0.55 * (1.0 - ph))), 3.0, true)
	draw_polyline(_ell(cx0, -126.0, 130.0, 28.0, 8, PI * 0.55, PI * 1.25), _k(Color(RIM, 0.6)), 3.0, true)
	# Göz: fırtınanın içinden bakan iki ışık
	for side in [-1.0, 1.0]:
		_eye(Vector2(side * 26.0 + sway.call(-80.0), -82.0), 12.0, c.lightened(0.2), true, 0.3 if ph2 else 0.0)
	# 2. evre: içte çakan şimşek
	if ph2 and fmod(_t * 3.0, 1.0) < 0.45:
		var bolt := PackedVector2Array()
		for j in 7:
			var y := -100.0 + j * 34.0
			bolt.append(Vector2(sway.call(y) + (14.0 if j % 2 == 0 else -14.0) * (1.0 - j / 8.0), y))
		draw_polyline(bolt, _k(Color(c, 0.4)), 9.0, true)
		draw_polyline(bolt, _k(Color(1.0, 0.95, 0.8, 0.95)), 3.0, true)
	# Öndeki taşlar
	for i in nd:
		var an := spin * 0.6 + i * TAU / nd
		if sin(an) >= 0.0:
			var y := -90.0 + i * 30.0
			_rock(Vector2(cos(an) * _dust_w(y) * 1.15 * sq + sway.call(y), y), 8.0 + (i % 3) * 2.0, pal[0], an)
	# Yerde toz eteği
	for i in (3 if _q == 0 else 6):
		var ph := fposmod(_t * 1.5 + i * 0.17, 1.0)
		draw_circle(Vector2(sway.call(130.0) + (i - 2.5) * 22.0 * (1.0 + ph), 132.0 - ph * 20.0), 10.0 + ph * 14.0, _k(Color(pal[2], 0.3 * (1.0 - ph))))


func _rock(p: Vector2, r: float, col: Color, rot: float) -> void:
	_loc(Transform2D(rot, Vector2(r, r), 0.0, p))
	draw_colored_polygon(_sh["rock"], _k(col))
	_base()
	draw_circle(p + Vector2(-r * 0.3, -r * 0.3), r * 0.3, _k(Color(1, 1, 1, 0.18)))


# ---------------------------------------------------------------- 2: Kum Solucanı
func _worm(c: Color, pal: Array, w: float, ph2: bool) -> void:
	# Gövde halkaları: sağ alttan kıvrılarak başa çıkar
	var segs := 6
	for k in range(segs, 0, -1):
		var u := float(k) / segs
		var q := Vector2(30.0 + u * 120.0, 30.0 + u * 150.0 + sin(_t * 3.0 + k) * 7.0 - sin(u * PI) * 20.0)
		var r := 58.0 - u * 26.0
		_ball(q, r, pal, 0.5)
		# Zırh plakası çizgisi ve sırt dikenleri
		draw_arc(q, r * 0.92, -PI * 0.95, -PI * 0.1, 10, _k(Color(pal[2], 0.55)), 3.0, true)
		draw_arc(q + Vector2(r * 0.25, 0), r * 0.75, PI * 0.6, PI * 1.35, 8, _k(Color(pal[1], 0.7)), 2.5, true)
		draw_colored_polygon(PackedVector2Array([q + Vector2(-8, -r + 4), q + Vector2(0, -r - 14), q + Vector2(8, -r + 4)]), _k(pal[1]))
	# Baş
	_ball(Vector2.ZERO, 64.0, pal, 0.7)
	# Baş zırhı: üstte üç plaka
	for i in 3:
		var an := -PI * 0.78 + i * 0.36
		var q := Vector2.from_angle(an) * 54.0
		draw_colored_polygon(PackedVector2Array([q + Vector2.from_angle(an - 1.4) * 16.0, q + Vector2.from_angle(an) * 24.0, q + Vector2.from_angle(an + 1.4) * 16.0, q - Vector2.from_angle(an) * 8.0]), _k((pal[0] as Color).lightened(0.15)))
		draw_line(q - Vector2.from_angle(an) * 6.0, q + Vector2.from_angle(an) * 22.0, _k(Color(pal[2], 0.7)), 2.0, true)
	# Ağız: halka dudak, diş halkası, derin boğaz
	var mo := Vector2(-36.0, 18.0)
	var mr := 28.0 * (1.0 + w * 0.35 + (0.1 * sin(_t * 6.0) if ph2 else 0.0))
	draw_circle(mo, mr + 7.0, _k((pal[1] as Color).lerp(Color(0.5, 0.2, 0.15), 0.5)))
	draw_circle(mo, mr, _k(Color(0.22, 0.04, 0.05)))
	draw_circle(mo + Vector2(-3, 2), mr * 0.6, _k(Color(c, 0.35 + (0.4 if ph2 else 0.0) + w * 0.3) if ph2 or w > 0.0 else Color(0.08, 0.01, 0.02)))
	draw_circle(mo + Vector2(-4, 3), mr * 0.3, _k(Color(0.03, 0.0, 0.0)))
	var nt := 6 if _q == 0 else 10
	for i in nt:
		var an := i * TAU / nt + _t * 0.4
		var b := mo + Vector2.from_angle(an) * mr
		draw_colored_polygon(PackedVector2Array([b + Vector2.from_angle(an + 1.57) * 5.0, mo + Vector2.from_angle(an) * mr * 0.55, b - Vector2.from_angle(an + 1.57) * 5.0]), _k(Color(1.0, 0.95, 0.85)))
	# Gözler: ağzın üstünde dört küçük göz
	_eye(Vector2(-14, -30), 10.0, c.lightened(0.2), true, 0.2 if ph2 else 0.0)
	_eye(Vector2(16, -34), 10.0, c.lightened(0.2), true, 0.2 if ph2 else 0.0)
	draw_circle(Vector2(-34, -14), 4.5, _k(c.lightened(0.4)))
	draw_circle(Vector2(36, -18), 4.5, _k(c.lightened(0.4)))
	# Dökülen kum
	for i in (3 if _q == 0 else 6):
		var ph := fposmod(_t * 0.9 + i * 0.19, 1.0)
		draw_circle(Vector2(-40.0 + i * 34.0, 40.0 + ph * 160.0), 3.0 - ph * 1.5, _k(Color(pal[2], 0.8 * (1.0 - ph))))
	if ph2:
		_cracks(c)


# ---------------------------------------------------------------- 3: Güve Kraliçesi
func _moth(c: Color, pal: Array, w: float, ph2: bool) -> void:
	var flap := 0.72 + 0.28 * sin(_t * (13.0 if ph2 else 9.0)) + w * 0.25
	var spot := c.lerp(Color(1.0, 0.3, 0.2), 0.6) if ph2 else c
	var pul := 0.75 + 0.25 * sin(_t * 6.0)
	for side in [1.0, -1.0]:
		_loc(Transform2D(-0.08 * side * w, Vector2(side * flap, 1.0), 0.0, Vector2(side * 6.0, -8.0)))
		# Alt kanat
		_gpoly(_sh["moth_lo"], pal[0], pal[1], 0.0, 116.0)
		draw_polyline(_sh["moth_lo"], _k(Color(spot, 0.45)), 3.0, true)
		_spot(Vector2(78, 66), 14.0, spot, pal, pul)
		# Üst kanat
		_gpoly(_sh["moth_up"], (pal[0] as Color).lightened(0.1), pal[1], -124.0, 8.0)
		var up: PackedVector2Array = _sh["moth_up"]
		draw_polyline(PackedVector2Array([up[2], up[3], up[4], up[5]]), _k(Color(spot, 0.7)), 4.0, true)
		# Damarlar
		for j in 4:
			draw_line(Vector2(10, -6), up[2 + j].lerp(Vector2(10, -6), 0.15), _k(Color(pal[2], 0.3)), 1.5, true)
		_spot(Vector2(102, -72), 22.0, spot, pal, pul)
		# Kanat tozu benekleri
		if _q > 0:
			for j in 5:
				draw_circle(Vector2(50.0 + j * 18.0, -34.0 - (j % 2) * 18.0), 3.0, _k(Color(pal[2], 0.45)))
	_base()
	# Kraliçe tacı ve tüylü antenler
	for side in [-1.0, 1.0]:
		var ant := PackedVector2Array()
		for j in 6:
			var u := j / 5.0
			ant.append(Vector2(side * (6.0 + 40.0 * u), -62.0 - 64.0 * u + sin(u * PI) * 8.0 + sin(_t * 3.0 + side) * 4.0 * u))
		draw_polyline(ant, _k(pal[1]), 3.0, true)
		for j in range(1, 6):
			var q := ant[j]
			draw_line(q, q + Vector2(side * 9.0, 4.0), _k(Color(pal[2], 0.6)), 1.5, true)
			draw_line(q, q + Vector2(-side * 5.0, -6.0), _k(Color(pal[2], 0.6)), 1.5, true)
	# Karın: halkalı
	for j in 5:
		var y := 24.0 + j * 20.0
		_ball(Vector2(0, y), 24.0 - j * 3.5, pal, 0.4)
		draw_arc(Vector2(0, y), 22.0 - j * 3.5, 0.3, PI - 0.3, 8, _k(Color(spot, 0.45)), 2.0, true)
	# Göğüs: tüylü
	_gpoly(_sh["moth_thorax"], (pal[0] as Color).lightened(0.15), pal[1], -52.0, 16.0, 0.3)
	if _q > 0:
		for j in 12:
			var an := j * TAU / 12.0
			var q := Vector2(0, -18) + Vector2(cos(an) * 26.0, sin(an) * 32.0)
			draw_line(q, q + Vector2(cos(an), sin(an)) * 8.0, _k(Color(pal[2], 0.5)), 2.0, true)
	# Baş ve iri bileşik gözler
	_ball(Vector2(0, -54), 20.0, pal, 0.5)
	for i in 3:
		var q := Vector2(-12.0 + i * 12.0, -76.0)
		draw_colored_polygon(PackedVector2Array([q + Vector2(-5, 2), q + Vector2(0, -12), q + Vector2(5, 2)]), _k(Color(0.95, 0.8, 0.35)))
	for side in [-1.0, 1.0]:
		_eye(Vector2(side * 12.0, -56.0), 9.0, spot.lightened(0.2), false, 0.0)
	if ph2:
		_cracks(spot)
	# Düşen ışıltılı toz
	for i in (3 if _q == 0 else 7):
		var ph := fposmod(_t * 0.5 + i * 0.143, 1.0)
		var q := Vector2(-120.0 + i * 40.0 + sin(_t * 2.0 + i) * 10.0, 20.0 + ph * 170.0)
		draw_circle(q, 5.0, _k(Color(c, 0.18 * (1.0 - ph))))
		draw_circle(q, 2.0, _k(Color(c.lightened(0.5), 0.8 * (1.0 - ph))))


func _spot(p: Vector2, r: float, col: Color, pal: Array, pul: float) -> void:
	draw_circle(p, r * 1.3, _k(Color(col, 0.12 * pul)))
	draw_circle(p, r, _k(pal[1]))
	draw_circle(p, r * 0.78, _k(Color(col, 0.85 * pul)))
	draw_circle(p, r * 0.42, _k(Color(0.03, 0.03, 0.04)))
	draw_circle(p + Vector2(-r * 0.15, -r * 0.18), r * 0.14, _k(Color(1, 1, 1, 0.9)))


# ---------------------------------------------------------------- 4: Buz Devi
func _giant(c: Color, pal: Array, w: float, ph2: bool) -> void:
	var lift := w * 0.45 - _recoil * 0.25
	# Kollar (arkada omuzdan sallanır; hazırlıkta yukarı kalkar)
	for side in [-1.0, 1.0]:
		var sw := sin(_t * 1.8 + side) * 0.05
		_loc(Transform2D(side * (0.15 + lift) * -1.0 + sw, Vector2(-side, 1.0), 0.0, Vector2(side * 122.0, -30.0)))
		_gpoly(_sh["ice_arm"], (pal[0] as Color).lightened(0.05 if side < 0.0 else -0.1), pal[1], -16.0, 120.0, 0.0)
		draw_line(Vector2(4, -8), Vector2(-4, 110), _k(Color(pal[2], 0.45)), 2.0, true)
		_loc(Transform2D(side * (0.15 + lift) * -1.0 + sw, Vector2(-side, 1.0), 0.0, Vector2(side * 122.0, -30.0)) * Transform2D(0.3, Vector2(30, 30), 0.0, Vector2(-18, 128)))
		draw_colored_polygon(_sh["hex"], _k((pal[0] as Color).lightened(0.12)))
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(0.87, 0.5), Vector2(0, 1), Vector2(-0.87, 0.5)]), _k(Color(pal[1], 0.7)))
	_base()
	# Gövde ve buz yüzeyleri
	draw_colored_polygon(_sh["ice_torso"], _k(pal[0]))
	for f: Array in _sh["ice_facets"]:
		var lv: float = f[1]
		var col: Color = (pal[0] as Color).lerp(pal[2], lv) if lv > 0.0 else (pal[0] as Color).lerp(pal[1], -lv)
		draw_colored_polygon(f[0], _k(col))
	var tor: PackedVector2Array = _sh["ice_torso"]
	draw_polyline(PackedVector2Array([tor[0], tor[1], tor[2], tor[3]]), _k(Color(RIM, 0.6)), 3.0, true)
	draw_polyline(PackedVector2Array([tor[3], tor[4], tor[5]]), _k(Color(pal[2], 0.8)), 2.5, true)
	# Göğüste donmuş kalp: içte atan ışık
	var hb := 0.6 + 0.4 * absf(sin(_t * (5.0 if ph2 else 3.0)))
	_glow(Vector2(0, 20), 46.0 * hb, Color(c, 0.5))
	_loc(Transform2D(0.0, Vector2(16, 22) * (0.9 + 0.1 * hb), 0.0, Vector2(0, 20)))
	draw_colored_polygon(_sh["hex"], _k(c.lightened(0.4)))
	_base()
	# Omuz ve baş buz sivrileri: iki tonlu
	var spikes := [[-118.0, -38.0, 46.0, -0.5], [-90.0, -50.0, 34.0, -0.3], [118.0, -38.0, 46.0, 0.5], [90.0, -50.0, 34.0, 0.3]]
	for sp: Array in spikes:
		_spike(Vector2(sp[0], sp[1]), float(sp[2]) * (1.15 if ph2 else 1.0), float(sp[3]), pal)
	# Baş
	_gpoly(_sh["ice_head"], (pal[0] as Color).lightened(0.15), pal[1], -128.0, -38.0, 0.35)
	draw_colored_polygon(PackedVector2Array([Vector2(-44, -100), Vector2(-14, -128), Vector2(0, -96), Vector2(-46, -80)]), _k(Color(pal[2], 0.35)))
	for i in 5:
		var x := -32.0 + i * 16.0
		_spike(Vector2(x, -120.0 + absf(i - 2.0) * 4.0), (34.0 - absf(i - 2.0) * 7.0) * (1.2 if ph2 else 1.0), (i - 2.0) * 0.12, pal)
	# Kaş çıkıntısı ve derin gözler
	draw_colored_polygon(PackedVector2Array([Vector2(-42, -88), Vector2(42, -88), Vector2(34, -74), Vector2(-34, -74)]), _k(pal[1]))
	for side in [-1.0, 1.0]:
		_eye(Vector2(side * 19.0, -70.0), 10.0, c.lightened(0.3), true, 0.35)
	# Ağız: kırık buz çizgisi, hazırlıkta aralanır
	var mo := 3.0 + w * 10.0
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -52), Vector2(-8, -50 - mo * 0.3), Vector2(8, -50 - mo * 0.3), Vector2(22, -52), Vector2(8, -50 + mo), Vector2(-8, -50 + mo)]), _k(Color(0.04, 0.08, 0.18)))
	# Soğuk nefes
	for i in (2 if _q == 0 else 4):
		var ph := fposmod(_t * 0.8 + i * 0.25, 1.0)
		draw_circle(Vector2(-30.0 - ph * 70.0, -46.0 + sin(i * 2.0) * 6.0 - ph * 10.0), 6.0 + ph * 14.0, _k(Color(0.9, 0.97, 1.0, 0.3 * (1.0 - ph))))
	# Parıltılar
	for i in (3 if _q == 0 else 6):
		var gl := 0.5 + 0.5 * sin(_t * 3.0 + i * 1.9)
		var q := Vector2(-100.0 + i * 38.0, -20.0 + 50.0 * sin(i * 2.7))
		draw_line(q + Vector2(-5 * gl, 0), q + Vector2(5 * gl, 0), _k(Color(1, 1, 1, 0.8 * gl)), 2.0)
		draw_line(q + Vector2(0, -5 * gl), q + Vector2(0, 5 * gl), _k(Color(1, 1, 1, 0.8 * gl)), 2.0)
	if ph2:
		_cracks(c)


func _spike(base: Vector2, h: float, lean: float, pal: Array) -> void:
	var tip := base + Vector2(lean * h, -h)
	var l := base + Vector2(-h * 0.24, 4.0)
	var r := base + Vector2(h * 0.24, 4.0)
	var m := base + Vector2(lean * h * 0.3, -h * 0.25)
	draw_colored_polygon(PackedVector2Array([l, tip, m]), _k(pal[2]))
	draw_colored_polygon(PackedVector2Array([m, tip, r]), _k((pal[0] as Color).darkened(0.1)))
	draw_colored_polygon(PackedVector2Array([l, m, r]), _k(pal[1]))


# ---------------------------------------------------------------- 5: Taş Bekçi
func _block(r: Rect2, pal: Array, bev: float) -> void:
	draw_rect(r, _k(pal[0]))
	var p0 := r.position
	var p1 := r.end
	# Pah: üst-sol açık, alt-sağ koyu
	draw_colored_polygon(PackedVector2Array([p0, Vector2(p1.x, p0.y), Vector2(p1.x - bev, p0.y + bev), p0 + Vector2(bev, bev)]), _k(pal[2]))
	draw_colored_polygon(PackedVector2Array([p0, p0 + Vector2(bev, bev), Vector2(p0.x + bev, p1.y - bev), Vector2(p0.x, p1.y)]), _k((pal[0] as Color).lerp(RIM, 0.45)))
	draw_colored_polygon(PackedVector2Array([Vector2(p1.x, p0.y), Vector2(p1.x, p1.y), Vector2(p1.x - bev, p1.y - bev), Vector2(p1.x - bev, p0.y + bev)]), _k(pal[1]))
	draw_colored_polygon(PackedVector2Array([Vector2(p0.x, p1.y), Vector2(p0.x + bev, p1.y - bev), Vector2(p1.x - bev, p1.y - bev), p1]), _k((pal[1] as Color).lerp(pal[0], 0.3)))


func _golem(c: Color, pal: Array, w: float, ph2: bool) -> void:
	var hov := sin(_t * 2.0) * 6.0
	var sep := 6.0 if ph2 else 0.0
	var rune := c.lerp(Color(1.0, 0.55, 0.2), 0.3)
	var rp := (0.55 + 0.45 * sin(_t * 4.0)) * (1.4 if ph2 else 1.0)
	# Yüzen yumruklar (arkada, hazırlıkta geri çekilir)
	for side in [-1.0, 1.0]:
		var fp := Vector2(side * (158.0 + w * 10.0), 80.0 + hov * side - w * 50.0)
		_loc(Transform2D(0.2 * side + _t * 0.2 * side * 0.1, Vector2(34, 30), 0.0, fp))
		draw_colored_polygon(_sh["rock"], _k(pal[1]))
		_loc(Transform2D(0.2 * side, Vector2(30, 26), 0.0, fp + Vector2(-3, -3)))
		draw_colored_polygon(_sh["rock"], _k((pal[0] as Color).lerp(RIM, 0.2 if side < 0.0 else 0.0)))
		_base()
		draw_line(fp + Vector2(-12, -6), fp + Vector2(10, -10), _k(Color(rune, 0.6 * rp)), 2.5, true)
	# Gövde: taş bloklar ve harç çizgileri
	var body := Rect2(Vector2(-110, -20 + sep), Vector2(220, 180))
	_block(body, pal, 12.0)
	for row in 3:
		var y := body.position.y + 58.0 + row * 46.0
		draw_line(Vector2(-98, y), Vector2(98, y), _k(Color(pal[1], 0.8)), 3.0)
		for j in 3:
			var x := -60.0 + j * 60.0 + (30.0 if row % 2 == 1 else 0.0)
			draw_line(Vector2(x, y - 46.0), Vector2(x, y), _k(Color(pal[1], 0.6)), 2.5)
	# Yosun
	if _q > 0:
		for i in 5:
			draw_circle(Vector2(-90.0 + i * 12.0, body.position.y + 4.0 + (i % 2) * 4.0), 7.0 - i * 0.8, _k(Color(0.3, 0.45, 0.22, 0.85)))
	# Göğüs runesi
	var rc := Vector2(0, 50 + sep)
	_glow(rc, 50.0 * rp, Color(rune, 0.45))
	draw_arc(rc, 28.0, 0.0, TAU, 20, _k(Color(rune, 0.9 * minf(rp, 1.0))), 4.0, true)
	draw_polyline(PackedVector2Array([rc + Vector2(0, -36), rc + Vector2(0, 36)]), _k(Color(rune.lightened(0.3), minf(rp, 1.0))), 4.0, true)
	draw_polyline(PackedVector2Array([rc + Vector2(-18, -10), rc + Vector2(0, 8), rc + Vector2(18, -10)]), _k(Color(rune.lightened(0.3), minf(rp, 1.0))), 4.0, true)
	# Omuz kayaları (yüzer)
	for side in [-1.0, 1.0]:
		var sp := Vector2(side * 122.0, -30.0 + hov * 0.5 - sep)
		_loc(Transform2D(side * 0.4, Vector2(40, 32), 0.0, sp))
		draw_colored_polygon(_sh["rock"], _k(pal[1]))
		_loc(Transform2D(side * 0.4, Vector2(35, 27), 0.0, sp + Vector2(-3, -4)))
		draw_colored_polygon(_sh["rock"], _k((pal[0] as Color).lightened(0.05)))
		_base()
		draw_circle(sp + Vector2(-12, -12), 6.0, _k(Color(pal[2], 0.5)))
	# Baş
	var head := Rect2(Vector2(-70, -112 - sep * 2.0 + hov * 0.3), Vector2(140, 94))
	_block(head, pal, 10.0)
	# Kaş gölgesi ve yarık gözler
	draw_rect(Rect2(head.position + Vector2(10, 30), Vector2(120, 18)), _k(Color(0.04, 0.03, 0.03, 0.9)))
	for side in [-1.0, 1.0]:
		var e := head.position + Vector2(70.0 + side * 30.0, 39.0)
		var op := _blink() * (1.0 - w * 0.3)
		_glow(e, 26.0, Color(c, 0.55))
		draw_rect(Rect2(e - Vector2(16, 5.0 * op), Vector2(32, 10.0 * op + 0.5)), _k(c.lightened(0.45)))
	# Ağız çizgisi
	draw_line(head.position + Vector2(40, 74), head.position + Vector2(100, 74), _k(Color(pal[1], 0.9)), 4.0)
	draw_line(head.position + Vector2(40, 74), head.position + Vector2(36, 66), _k(Color(pal[1], 0.9)), 3.0)
	# Etrafta dönen çakıllar
	for i in (3 if _q == 0 else 6):
		var an := _t * 1.2 + i * TAU / 6.0
		var q := Vector2(cos(an) * 170.0, sin(an) * 40.0 + 20.0)
		_rock(q, 5.0 + (i % 3) * 2.0, (pal[0] as Color).lightened(0.1) if sin(an) > 0.0 else Color(pal[1], 0.8), an * 2.0)
	if ph2:
		# Çatlaklardan sızan magma
		_cracks(Color(1.0, 0.5, 0.2))
		draw_rect(Rect2(Vector2(-60, -18 - sep), Vector2(120, sep + 2.0)), _k(Color(1.0, 0.5, 0.2, 0.8)))


## ---------------------------------------------------------------------------------------------
## Mermi görünüşleri (çarpışma değerleri aynı; yalnız çizim)
func _shard_poly(p: Vector2, d: Vector2, s: float, al: float) -> void:
	var n := d.orthogonal()
	var f := p + d * 20.0 * s
	var b := p - d * 16.0 * s
	draw_colored_polygon(PackedVector2Array([f, p + n * 6.0 * s, b]), _k(Color(0.92, 0.98, 1.0, 0.95 * al)))
	draw_colored_polygon(PackedVector2Array([f, b, p - n * 6.0 * s]), _k(Color(0.5, 0.72, 0.95, 0.95 * al)))
	draw_line(f, b, _k(Color(1, 1, 1, 0.8 * al)), 1.5)


func _draw_shard(p: Vector2, d: Vector2, t: float) -> void:
	_a = _fade
	for j in 3:
		draw_circle(p - d * (24.0 + j * 12.0), 5.0 - j * 1.2, Color(0.7, 0.9, 1.0, (0.35 - j * 0.1) * _fade))
	draw_circle(p, 16.0, Color(0.6, 0.85, 1.0, 0.16 * _fade))
	_shard_poly(p, d, 1.0, 1.0)
	var gl := 0.5 + 0.5 * sin(t * 20.0)
	draw_circle(p + d * 6.0, 2.5 * gl, Color(1, 1, 1, 0.9 * _fade))


func _draw_dart(p: Vector2, v: Vector2, c: Color, t: float) -> void:
	_a = _fade
	var d := v.normalized()
	var n := d.orthogonal()
	var fa := _fade
	# Iz
	for j in 5:
		draw_circle(p - d * (18.0 + j * 15.0) + n * sin(t * 30.0 + j) * 2.0, 12.0 - j * 2.2, Color(c, (0.4 - j * 0.07) * fa))
	draw_circle(p, 26.0, Color(c, 0.22 * fa))
	match kind:
		0:  # tüy ok
			draw_colored_polygon(PackedVector2Array([p + d * 26.0, p + n * 9.0 - d * 6.0, p - d * 30.0, p - n * 9.0 - d * 6.0]), Color(0.12, 0.11, 0.16, fa))
			draw_colored_polygon(PackedVector2Array([p + d * 26.0, p + n * 9.0 - d * 6.0, p - d * 30.0]), Color(0.32, 0.3, 0.38, fa))
			for j in 4:
				var q := p - d * (j * 12.0 - 12.0)
				draw_line(q, q - d * 8.0 + n * 8.0, Color(c, 0.7 * fa), 1.5)
				draw_line(q, q - d * 8.0 - n * 8.0, Color(c, 0.7 * fa), 1.5)
			draw_line(p + d * 26.0, p - d * 34.0, Color(c.lightened(0.5), fa), 2.0)
		1:  # toz girdabı + taş
			for j in 3:
				var an := t * 18.0 + j * TAU / 3.0
				draw_arc(p, 16.0 - j * 3.0, an, an + 2.2, 8, Color(1.0, 0.85, 0.6, 0.75 * fa), 3.0, true)
			draw_circle(p, 9.0, Color(0.45, 0.32, 0.2, fa))
			draw_circle(p + Vector2(-3, -3), 4.0, Color(0.85, 0.7, 0.5, fa))
		2:  # kum tükürüğü
			for j in 3:
				draw_circle(p - d * (10.0 + j * 9.0) + n * (j - 1) * 5.0, 7.0 - j * 1.5, Color(0.82, 0.62, 0.35, 0.9 * fa))
			draw_circle(p, 15.0, Color(0.42, 0.28, 0.14, fa))
			draw_circle(p + Vector2(-2, -2), 12.0, Color(0.76, 0.56, 0.3, fa))
			draw_circle(p + Vector2(-5, -5), 4.0, Color(1.0, 0.92, 0.7, fa))
		3:  # parlayan iğne
			draw_colored_polygon(PackedVector2Array([p + d * 28.0, p + n * 6.0, p - d * 22.0, p - n * 6.0]), Color(c, fa))
			draw_colored_polygon(PackedVector2Array([p + d * 28.0, p + n * 3.0, p - d * 10.0, p - n * 3.0]), Color(1.0, 1.0, 0.9, fa))
			for j in 2:
				var side := 1.0 if j == 0 else -1.0
				draw_colored_polygon(PackedVector2Array([p - d * 8.0, p - d * 26.0 + n * side * 14.0, p - d * 22.0]), Color(c, 0.45 * fa))
		5:  # dönen taş
			var rot := t * 12.0
			draw_set_transform(p, rot, Vector2(16, 14))
			draw_colored_polygon(_sh["rock"], Color(0.3, 0.26, 0.24, fa))
			draw_set_transform(p + Vector2(-2, -2), rot, Vector2(13, 11))
			draw_colored_polygon(_sh["rock"], Color(0.55, 0.5, 0.45, fa))
			draw_set_transform_matrix(Transform2D.IDENTITY)
			draw_line(p + Vector2(-6, 2), p + Vector2(6, -3), Color(1.0, 0.6, 0.3, fa), 2.0)
		_:  # buz saçağı
			var f := p + d * 30.0
			var b := p - d * 26.0
			draw_colored_polygon(PackedVector2Array([f, p + n * 10.0, b]), Color(0.92, 0.98, 1.0, fa))
			draw_colored_polygon(PackedVector2Array([f, b, p - n * 10.0]), Color(0.45, 0.68, 0.95, fa))
			draw_line(f, b, Color(1, 1, 1, 0.8 * fa), 1.5)
	draw_circle(p + d * 6.0, 4.0, Color(1, 1, 1, 0.85 * fa))


func _draw_orb(p: Vector2, c: Color, t: float) -> void:
	_a = _fade
	var fa := _fade
	var pul := 0.85 + 0.15 * sin(t * 18.0)
	draw_circle(p, 24.0 * pul, Color(c, 0.2 * fa))
	match kind:
		4, 6:  # buz kristali
			draw_set_transform(p, t * 3.0, Vector2(16, 16))
			draw_colored_polygon(_sh["hex"], Color(0.45, 0.68, 0.95, fa))
			draw_colored_polygon(PackedVector2Array([Vector2(0, 0), _sh["hex"][3], _sh["hex"][4], _sh["hex"][5]]), Color(0.92, 0.98, 1.0, fa))
			draw_set_transform_matrix(Transform2D.IDENTITY)
		5:  # erimiş kaya
			draw_circle(p, 15.0, Color(0.25, 0.12, 0.08, fa))
			for j in 3:
				var an := t * 4.0 + j * 2.1
				draw_line(p, p + Vector2.from_angle(an) * 13.0, Color(1.0, 0.6, 0.25, fa), 2.5)
		_:
			draw_circle(p, 15.0, Color(c.darkened(0.35), fa))
			draw_circle(p + Vector2(-2, -2), 12.0, Color(c, fa))
			draw_circle(p + Vector2(-5, -5), 5.0, Color(c.lightened(0.5), fa))
	# Parlak çekirdek ve çevresinde dönen kıvılcım
	draw_circle(p, 5.5 * pul, Color(1, 1, 1, 0.9 * fa))
	for j in 2:
		var an := t * 9.0 + j * PI
		draw_circle(p + Vector2.from_angle(an) * 19.0, 2.5, Color(c.lightened(0.5), 0.8 * fa))


func _draw_bubble(p: Vector2, r: float, t: float) -> void:
	var fa := _fade
	var wob := Vector2(1.0 + 0.05 * sin(t * 7.0), 1.0 - 0.05 * sin(t * 7.0))
	draw_circle(p, r + 8.0, Color(0.45, 1.0, 0.4, 0.15 * fa))
	draw_set_transform(p, 0.0, wob)
	draw_circle(Vector2.ZERO, r, Color(0.22, 0.5, 0.2, 0.55 * fa))
	draw_circle(Vector2(2, 3), r * 0.7, Color(0.15, 0.36, 0.14, 0.5 * fa))
	# İçte dönen zehir girdabı
	draw_arc(Vector2.ZERO, r * 0.5, t * 3.0, t * 3.0 + 3.5, 10, Color(0.7, 1.0, 0.45, 0.6 * fa), 2.5, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, Color(0.7, 1.0, 0.55, 0.9 * fa), 3.0)
	draw_arc(Vector2.ZERO, r - 3.0, PI * 0.1, PI * 0.7, 8, Color(0.85, 0.6, 1.0, 0.5 * fa), 2.0, true)
	draw_circle(Vector2(-r * 0.35, -r * 0.35), r * 0.22, Color(1, 1, 1, 0.75 * fa))
	draw_circle(Vector2(r * 0.3, r * 0.4), r * 0.08, Color(1, 1, 1, 0.5 * fa))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_worm_shot(s: Dictionary, c: Color) -> void:
	_a = _fade
	var pal: Array = PAL[2]
	var u := clampf(float(s["t"]) / float(s["life"]), 0.0, 1.0)
	for j in range(5, -1, -1):
		var q := _arc(s, maxf(0.0, u - j * 0.045))
		if q.y < ground_y + 10.0:
			var r := 38.0 - j * 4.0
			_ball(q, r, pal, 0.4)
			draw_arc(q, r * 0.9, -PI * 0.9, -PI * 0.15, 8, _k(Color(c, 0.6)), 3.0, true)
	var hq := _arc(s, u)
	if hq.y < ground_y + 10.0:
		var d := (hq - _arc(s, maxf(0.0, u - 0.02))).normalized()
		var mo := hq + d * 16.0
		draw_circle(mo, 16.0, Color(0.22, 0.04, 0.05, _fade))
		for i in 6:
			var an := i * TAU / 6.0
			var b := mo + Vector2.from_angle(an) * 16.0
			draw_colored_polygon(PackedVector2Array([b + Vector2.from_angle(an + 1.57) * 4.0, mo + Vector2.from_angle(an) * 8.0, b - Vector2.from_angle(an + 1.57) * 4.0]), Color(1.0, 0.95, 0.85, _fade))
		draw_circle(hq - d.orthogonal() * 18.0 - d * 4.0, 6.0, Color(1.0, 0.9, 0.6, _fade))
	# Kum serpintisi
	for j in 4:
		var q := _arc(s, maxf(0.0, u - 0.3 - j * 0.03))
		if q.y < ground_y:
			draw_circle(q + Vector2(sin(j * 3.0) * 20.0, j * 8.0), 3.0, Color(0.9, 0.75, 0.5, 0.6 * _fade))


func _draw_stone(p: Vector2, sz: float, c: Color, landed: bool, t: float) -> void:
	_a = _fade
	var rr := Rect2(p - Vector2(sz * 0.4, sz * 0.5), Vector2(sz * 0.8, sz))
	_block(rr, PAL[5], minf(12.0, sz * 0.08))
	draw_rect(rr, Color(c, 0.55 * _fade), false, 3.0)
	draw_polyline(PackedVector2Array([rr.position + Vector2(sz * 0.2, 0.0), rr.position + Vector2(sz * 0.35, sz * 0.3), rr.position + Vector2(sz * 0.26, sz * 0.48)]), Color(1.0, 0.55, 0.3, 0.8 * _fade), 2.5)
	draw_line(rr.position + Vector2(sz * 0.08, sz * 0.62), rr.position + Vector2(sz * 0.72, sz * 0.62), Color(0.1, 0.08, 0.08, 0.6 * _fade), 2.0)
	# Rune
	draw_arc(rr.get_center() + Vector2(0, sz * 0.1), sz * 0.12, 0.0, TAU, 12, Color(c, 0.6 * _fade), 2.0)
	if landed:
		for j in 3:
			var ph := fposmod(t * 3.0 + j * 0.33, 1.0)
			draw_circle(Vector2(rr.end.x + ph * 30.0, rr.end.y - 4.0 - ph * 14.0), 6.0 + ph * 8.0, Color(0.7, 0.6, 0.5, 0.35 * (1.0 - ph) * _fade))


## Güneş Patlaması: uçuştaki saldırıları ve uyarıları siler (patronun kendisine dokunmaz)
func clear_shots() -> int:
	var n := _shots.size() + _warns.size()
	if active and n > 0:
		_hit_fx(12)
	_shots.clear()
	_warns.clear()
	queue_redraw()
	return n
