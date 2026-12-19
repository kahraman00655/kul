extends SceneTree
## Bölüm sürprizleri testi (1.87): sürprizli bölümler var, Bekçi/ilk dünya/dünyanın ilk bölümü/yeni biçim
## bölümlerinde yok, her dünyada en fazla bir tane; dört sürprizin hepsi kullanılıyor ve yazıları
## bütün dillerde çevrili. Sürprizli bir bölüm başlayınca durum kurulur (gece: karanlık + parlak tozlar,
## arka rüzgâr: hız x1.15, kor tozu yağmuru: toz dizileri gelir, altın: odun altın renkli) ve
## sürprizsiz bölümde sıfırlanır; altın bölüm bitince Kor ödülü artar.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/surpriz_test.gd  → "SURPRIZ PASS" / "SURPRIZ FAIL"

const KINDS := ["night", "tailwind", "emberrain", "golden"]
const L := preload("res://scripts/levels.gd")

var m
var phase := 0
var t := 0.0
var ok := true
var order: Array = []   # sırayla denenecek bölümler
var cur := -1
var dots0 := 0
var kor0 := 0


func _initialize() -> void:
	_static_checks()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("SURPRIZ FAIL: ", msg)


func _first(kind: String) -> int:
	for g in L.TWISTS:
		if L.TWISTS[g] == kind:
			return int(g)
	return -1


func _static_checks() -> void:
	if L.TWISTS.is_empty():
		_fail("hiç sürprizli bölüm yok")
	var per_world := {}
	var used := {}
	for g in L.TWISTS:
		var d: Dictionary = L.data(g)
		var k := str(L.TWISTS[g])
		if not KINDS.has(k):
			_fail("bilinmeyen sürpriz %s" % k)
		if bool(d["boss"]):
			_fail("Bekçi bölümünde sürpriz: %s" % L.title(g))
		if int(d["world"]) == 0 or int(d["index"]) == 0:
			_fail("ilk dünyada ya da dünyanın ilk bölümünde sürpriz: %s" % L.title(g))
		if L.NEW_AT.has(g):
			_fail("yeni biçim tanıtan bölümde sürpriz: %s" % L.title(g))
		if str(d["twist"]) != k:
			_fail("data() sürprizi vermiyor: %s" % L.title(g))
		per_world[d["world"]] = int(per_world.get(d["world"], 0)) + 1
		used[k] = true
	for w in per_world:
		if int(per_world[w]) > 1:
			_fail("dünya %d içinde birden çok sürpriz" % (int(w) + 1))
	for k in KINDS:
		if not used.has(k):
			_fail("sürpriz hiç kullanılmıyor: %s" % k)
		if not L.TWIST_KOR.has(k):
			_fail("Kor çarpanı yok: %s" % k)
	if str(L.data(0)["twist"]) != "" or str(L.data(6)["twist"]) != "":
		_fail("1. dünyada sürpriz var")
	# Yazılar bütün dillerde çevrili
	var M: Script = load("res://scripts/main.gd")
	var keys: Array = []
	for k in KINDS:
		if not M.TWIST_BANNERS.has(k):
			_fail("sürpriz yazısı yok: %s" % k)
		else:
			keys.append(M.TWIST_BANNERS[k])
	keys.append("Bölüm sürprizi: +%d Kor")
	var en: Dictionary = load("res://scripts/lang.gd").EN
	for key in keys:
		if not en.has(key):
			_fail("EN çevirisi yok: " + str(key))
	for code in ["de", "es", "pt", "ru", "id"]:
		var dict: Dictionary = load("res://scripts/lang_%s.gd" % code).DICT
		for key in keys:
			if not dict.has(key):
				_fail("%s çevirisi yok: %s" % [code, str(key)])


func _begin(g: int) -> void:
	cur = g
	m.progress.hearts = m.progress.HEART_MAX
	m._enter_ready()
	m.autoplay = false
	m._start_level(g)


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				var p = m.progress
				p.life["runs"] = 10
				p.tutorial_done = true
				for i in L.COUNT:
					if int(p.level_stars[i]) == 0:
						p.level_stars[i] = 1
				p.level_stars[_first("golden")] = 0  # ilk bitiriş: Kor ödülü kesin gelir
				order = [_first("night"), _first("tailwind"), _first("emberrain"), 1, _first("golden")]
				_begin(order[0])
				phase = 1
				t = 0.0
		1:
			# Her bölüm başlayınca durumu denetle
			if m.state == m.State.PLAYING and t > 1.2:
				m.temp = m.temp_max
				var want := str(L.TWISTS.get(cur, ""))
				if m.level_twist != want:
					_fail("bölüm %s sürprizi '%s' değil '%s'" % [L.title(cur), want, m.level_twist])
				match want:
					"night":
						if m.embers.glow <= 1.0:
							_fail("gece: kor tozları parlamıyor")
						m.level_twist = ""
						var d0: float = m.vignette.modulate.a
						m._update_atmosphere(10.0)
						var plain: float = m.vignette.modulate.a
						m.level_twist = "night"
						m._update_atmosphere(10.0)
						if m.vignette.modulate.a <= plain and plain < 1.0:
							_fail("gece: ekran kararmıyor (%.2f / %.2f, önce %.2f)" % [m.vignette.modulate.a, plain, d0])
					"tailwind":
						var base: float = m.speed
						m.level_twist = ""
						m._update_play(0.0)
						var plain: float = m.speed
						m.level_twist = "tailwind"
						m._update_play(0.0)
						if absf(m.speed / maxf(plain, 1.0) - 1.15) > 0.01:
							_fail("arka rüzgâr hızı x1.15 değil: %.1f / %.1f (%.1f)" % [m.speed, plain, base])
					"emberrain":
						dots0 = m.embers.dots.size()
						m.twist_timer = 0.0
						m.ember_timer = 99.0
						m.meters = maxf(m.meters, m.start_m + 60.0)
						m.pace_phase = 0
						m.run_intro_t = 0.0
						m.boss_t = 0.0
						m._update_embers(0.016)
						if m.embers.dots.size() < dots0 + 5 or m.twist_timer < 2.5:
							_fail("kor tozu yağmuru gelmedi (%d -> %d)" % [dots0, m.embers.dots.size()])
					"golden":
						m._add_wood(m.view.x + 60.0, 500.0, m.WoodScript.Fuel.NORMAL)
						var w = m.woods[m.woods.size() - 1]
						if w.modulate.b > 0.9:
							_fail("altın odun renklenmedi")
						# Bölümü bitir: Kor ödülü sürprizle artmalı
						kor0 = m.progress.kor
						m.boss_t = 0.0
						m.meters = m.start_m + m.level_len + 1.0
						phase = 2
						t = 0.0
						return false
					"":
						if m.embers.glow != 1.0:
							_fail("sürprizsiz bölümde tozlar hâlâ parlak")
				var i := order.find(cur)
				_begin(order[i + 1])
				t = 0.0
		2:
			m.temp = m.temp_max
			if m.state != m.State.PLAYING or t > 6.0:
				if m.state == m.State.PLAYING:
					_fail("altın bölüm bitmedi")
				elif m.progress.kor <= kor0:
					_fail("altın bölümde Kor gelmedi")
				print("SURPRIZ PASS" if ok else "SURPRIZ FAIL")
				quit(0 if ok else 1)
				phase = 3
	return false
