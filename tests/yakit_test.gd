extends SceneTree
## Yeni yakıtlar testi (1.88): yağ testisi, saman dizisi, çakmaktaşı.
## Dünya kapısı (2./3./4. dünya), serbest odun akışında doğma, geçit odunlarında doğmama,
## yağın +%50 etkisi ve bitişi, saman dizisinin sıralı bonusu (kopunca bonus yok),
## çakmaktaşının iki vuruşu, ilk görüş yazısı ve bütün dillerde çeviriler.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/yakit_test.gd  → "YAKIT PASS" / "YAKIT FAIL"

const L := preload("res://scripts/levels.gd")
const W := preload("res://scripts/wood.gd")

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	_static_checks()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("YAKIT FAIL: ", msg)


func _static_checks() -> void:
	for k in [W.Fuel.OIL, W.Fuel.STRAW, W.Fuel.FLINT]:
		if not W.INFO.has(k):
			_fail("INFO yok: %d" % k)
	var M: Script = load("res://scripts/main.gd")
	var keys: Array = ["Yağ %d", "Çatladı! Bir daha vur", "Yağ! Yakıtlar +%50", "Saman dizisi! +%d°", "Yağ testisi", "Saman demeti", "Çakmaktaşı"]
	for k in M.NEW_FUEL_HINT:
		keys.append(M.NEW_FUEL_HINT[k][1])
	var en: Dictionary = load("res://scripts/lang.gd").EN
	for key in keys:
		if not en.has(key):
			_fail("EN çevirisi yok: " + str(key))
	for code in ["de", "es", "pt", "ru", "id"]:
		var dict: Dictionary = load("res://scripts/lang_%s.gd" % code).DICT
		for key in keys:
			if not dict.has(key):
				_fail("%s çevirisi yok: %s" % [code, str(key)])


func _clear() -> void:
	for w in m.woods:
		w.queue_free()
	m.woods.clear()
	for h in m.hazards:
		h.queue_free()
	m.hazards.clear()
	for p in m.powerups:
		p.queue_free()
	m.powerups.clear()
	m.embers.orbs.clear()
	m.boss_t = 0.0
	m.fever_t = 0.0
	m.oil_t = 0.0
	m.pw_time["magnet"] = 0.0


## Yakıtı alevin üstüne koyup toplat; kazanılan ısıyı döndür
func _take(kind: int, at_fire := true) -> float:
	m._add_wood(m.fire.position.x, m.fire.position.y, kind)
	var w = m.woods[m.woods.size() - 1]
	if at_fire:
		w.position = m.fire.position
	m.temp = 20.0
	m._collide()
	return m.temp - 20.0


func _count_rolls(world: int, n: int) -> Dictionary:
	m.cur_world = world
	var c := {}
	for i in n:
		_clear()
		var k: int = m._roll_new_fuel()
		c[k] = int(c.get(k, 0)) + 1
	return c


func _checks() -> void:
	# Görülmemiş yakıt ilk kez daha sık gelir (tanıtım)
	var fresh := _count_rolls(1, 4000)
	if int(fresh.get(W.Fuel.OIL, 0)) < 400:
		_fail("görülmemiş yağ testisi sık gelmiyor: %s" % str(fresh))
	for k in ["seen_oil", "seen_straw", "seen_flint"]:
		m.progress.settings[k] = true
	# --- Dünya kapısı
	var c0 := _count_rolls(0, 2000)
	if c0.size() != 1 or not c0.has(-1):
		_fail("1. dünyada yeni yakıt çıktı: %s" % str(c0))
	var c1 := _count_rolls(1, 4000)
	if c1.has(W.Fuel.STRAW) or c1.has(W.Fuel.FLINT) or int(c1.get(W.Fuel.OIL, 0)) < 80:
		_fail("2. dünya: yalnızca yağ testisi beklenir: %s" % str(c1))
	var c2 := _count_rolls(2, 4000)
	if c2.has(W.Fuel.FLINT) or int(c2.get(W.Fuel.STRAW, 0)) < 70 or int(c2.get(W.Fuel.OIL, 0)) < 80:
		_fail("3. dünya: yağ + saman beklenir: %s" % str(c2))
	var c3 := _count_rolls(3, 4000)
	var tot := 4000 - int(c3.get(-1, 0))
	if int(c3.get(W.Fuel.FLINT, 0)) < 70 or tot < 4000 * 0.07 or tot > 4000 * 0.15:
		_fail("4. dünya: üçü de, toplam ~%%12 beklenir: %s" % str(c3))
	print("YAKIT rolls w1=%s w2=%s w3=%s" % [str(c1), str(c2), str(c3)])
	# Kalabalık ekranda ve patronda gelmez
	m.cur_world = 3
	_clear()
	for i in 3:
		m._add_wood(m.view.x - 100.0 - i * 50.0, 500.0, W.Fuel.NORMAL)
	for i in 500:
		if m._roll_new_fuel() != -1:
			_fail("kalabalık ekranda yeni yakıt")
			break
	_clear()
	m.boss_t = 5.0
	for i in 500:
		if m._roll_new_fuel() != -1:
			_fail("Bekçi varken yeni yakıt")
			break
	m.boss_t = 0.0
	# Geçit/bölüm odunları (_pick_fuel special=false) yeni yakıt vermez; serbest akış verir
	var plain := 0
	var special := 0
	for i in 2000:
		_clear()
		if m.NEW_FUEL_WORLD.has(m._pick_fuel(500.0)):
			plain += 1
		if m.NEW_FUEL_WORLD.has(m._pick_fuel(500.0, true)):
			special += 1
	if plain > 0 or special < 100:
		_fail("_pick_fuel: düz %d (0 olmalı), özel %d" % [plain, special])
	# _spawn yolu gerçekten doğuruyor mu
	var seen := {}
	var seg0: String = m.seg_kind
	m.seg_kind = ""
	for i in 1500:
		_clear()
		m.spawn_timer = 0.0
		m._spawn(0.016)
		for w in m.woods:
			if m.NEW_FUEL_WORLD.has(w.fuel):
				seen[w.fuel] = true
	m.seg_kind = seg0
	if seen.size() != 3:
		_fail("_spawn üç yeni yakıtı da doğurmadı: %s" % str(seen.keys()))

	# --- Saman dizisi: bir çağrı 5 demet, aynı dizi numarası, sıralı
	_clear()
	m._add_wood(m.view.x + 60.0, 600.0, W.Fuel.STRAW)
	if m.woods.size() != m.STRAW_N:
		_fail("saman dizisi %d demet (5 bekleniyor)" % m.woods.size())
	var ids := {}
	for i in m.woods.size():
		ids[m.woods[i].get_meta("chain")] = true
		if int(m.woods[i].get_meta("chain_i")) != i:
			_fail("saman sırası bozuk")
	if ids.size() != 1:
		_fail("saman dizisi tek numaralı değil")
	if not bool(m.progress.settings.get("seen_straw", false)):
		_fail("saman ilk görüş yazısı kaydedilmedi")
	# İlk görüş yazısı: kayıt silinince yağ testisi yeniden tanıtılır (yazı bir kez)
	m.progress.settings["seen_oil"] = false
	m._add_wood(m.view.x + 300.0, 500.0, W.Fuel.OIL)
	if not bool(m.progress.settings.get("seen_oil", false)):
		_fail("yağ ilk görüş kaydı yok")

	# --- Taban ısı (yağsız odun)
	_clear()
	var base_g := _take(W.Fuel.NORMAL)
	if base_g < 10.0:
		_fail("odun ısısı tuhaf: %.1f" % base_g)

	# --- Yağ testisi
	_clear()
	var oil_g := _take(W.Fuel.OIL)
	if absf(oil_g - base_g * 8.0 / 17.0) > 2.5:
		_fail("yağ ısısı %.1f (beklenen ~%.1f)" % [oil_g, base_g * 8.0 / 17.0])
	if absf(m.oil_t - m.OIL_BOOST_T) > 0.01:
		_fail("yağ etkisi başlamadı: %.2f" % m.oil_t)
	var boosted := _take(W.Fuel.NORMAL)
	if absf(boosted - base_g * m.OIL_BOOST) > 1.0:
		_fail("yağ etkisinde odun %.1f (beklenen %.1f)" % [boosted, base_g * m.OIL_BOOST])
	m._update_new_fuels(1.0)
	if m.fire.modulate.r <= 1.05 and m.fever_t <= 0.0:
		_fail("yağ etkisinde alev parlamıyor")
	m._update_new_fuels(m.OIL_BOOST_T)
	if m.oil_t != 0.0 or m.fire.modulate != Color.WHITE:
		_fail("yağ etkisi bitmedi (%.2f, %s)" % [m.oil_t, str(m.fire.modulate)])
	var after := _take(W.Fuel.NORMAL)
	if absf(after - base_g) > 0.5:
		_fail("yağ bitince odun hâlâ güçlü: %.1f" % after)
	print("YAKIT heat odun=%.1f yag=%.1f yagli_odun=%.1f" % [base_g, oil_g, boosted])

	# --- Saman: sırayla hepsi -> bonus
	_clear()
	m._add_wood(m.view.x + 60.0, 600.0, W.Fuel.STRAW)
	var straws: Array = m.woods.duplicate()
	var b0: int = m.bonus
	m.temp = 20.0
	for s in straws:
		s.position = m.fire.position
		m._collide()
	var straw_gain: float = m.temp - 20.0
	var straw_base: float = 5.0 * 5.0 * base_g / 17.0
	if straw_gain < straw_base + m.STRAW_BONUS_HEAT - 3.0:
		_fail("saman dizisi bonusu gelmedi: +%.1f" % straw_gain)
	if m.bonus - b0 < m.STRAW_BONUS_SCORE:
		_fail("saman dizisi puan bonusu yok")
	# Kopuk dizi: ilk demet kaçarsa bonus yok
	_clear()
	m._add_wood(m.view.x + 60.0, 600.0, W.Fuel.STRAW)
	straws = m.woods.duplicate()
	straws[0].position.x = -500.0
	m.temp = 20.0
	for i in range(1, straws.size()):
		straws[i].position = m.fire.position
		m._collide()
	var broken_gain: float = m.temp - 20.0
	if broken_gain > straw_base:
		_fail("kopuk saman dizisi bonus verdi: +%.1f" % broken_gain)
	print("YAKIT straw tam=+%.1f kopuk=+%.1f" % [straw_gain, broken_gain])

	# --- Çakmaktaşı: ilk vuruş çatlatır, hemen tekrar sayılmaz, ikinci vuruş büyük ısı
	_clear()
	var g1 := _take(W.Fuel.FLINT)
	var f = m.woods[m.woods.size() - 1] if m.woods.size() > 0 else null
	if f == null or f.fuel != W.Fuel.FLINT or f.hits != 1:
		_fail("çakmaktaşı ilk vuruşta çatlamadı")
		return
	if absf(g1 - m.FLINT_SPARK_HEAT) > 0.5:
		_fail("çakmaktaşı ilk vuruş ısısı %.1f" % g1)
	if f.kick.x <= 0.0:
		_fail("çakmaktaşı ileri sıçramadı")
	m.temp = 20.0
	m._collide()
	if not m.woods.has(f):
		_fail("çakmaktaşı bekleme süresinde alındı")
	var x0: float = f.position.x
	f._process(0.2)
	if f.position.x <= x0 + 50.0:
		_fail("çakmaktaşı sıçrayışı ilerlemiyor (%.1f -> %.1f)" % [x0, f.position.x])
	f.hit_cd = 0.0
	f.kick = Vector2.ZERO
	f.position = m.fire.position
	m.temp = 20.0
	m._collide()
	var g2: float = m.temp - 20.0
	if m.woods.has(f):
		_fail("çakmaktaşı ikinci vuruşta alınmadı")
	if absf(g2 - base_g * 30.0 / 17.0) > 3.0:
		_fail("çakmaktaşı ikinci vuruş ısısı %.1f" % g2)
	print("YAKIT flint 1=+%.1f 2=+%.1f" % [g1, g2])


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				var p = m.progress
				p.life["runs"] = 10
				p.tutorial_done = true
				for k in ["seen_oil", "seen_straw", "seen_flint"]:
					p.settings[k] = false
				p.hearts = p.HEART_MAX
				for i in L.COUNT:
					if int(p.level_stars[i]) == 0:
						p.level_stars[i] = 1
				m._enter_ready()
				m.autoplay = false
				m._start_level(3 * L.PER_WORLD + 1)
				print("YAKIT level started")
				phase = 1
				t = 0.0
		1:
			if m.state == m.State.READY and t > 0.6:
				m._on_press()
				m._on_release()
			if t > 30.0:
				_fail("bölüm başlamadı (durum %d)" % m.state)
				quit(1)
			if m.state == m.State.PLAYING and t > 1.5:
				if m.cur_world != 3 or not m.level_mode:
					_fail("4. dünya bölümünde cur_world %d (macera %s)" % [m.cur_world, str(m.level_mode)])
				if not m.new_fuel_open(W.Fuel.FLINT):
					_fail("4. dünyada çakmaktaşı kapalı")
				print("YAKIT checks start")
				_checks()
				# Görsel: üç yakıtın çizimi hatasız çalışsın (birkaç kare)
				_clear()
				m._add_wood(m.view.x - 300.0, 500.0, W.Fuel.OIL)
				m._add_wood(m.view.x - 200.0, 700.0, W.Fuel.FLINT)
				m.woods[m.woods.size() - 1].crack()
				phase = 2
				t = 0.0
		2:
			m.temp = m.temp_max
			if t > 1.0:
				print("YAKIT PASS" if ok else "YAKIT FAIL")
				quit(0 if ok else 1)
				phase = 3
	return false
