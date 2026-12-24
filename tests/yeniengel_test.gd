extends SceneTree
## 2.02 dünya imzaları testi: sarmaşık, ot yumağı, güneş aynası, bataklık gazı, buz kristali, döner bıçak, cüruf topu.
##  - her biri kendi bölüm türünden üretilir, sahneye eklenir
##  - uyarı evresi var ve uyarıda vurmaz; tehlikeli evrede vurur (ısı düşer, ölüm nedeni), güvenli yerde vurmaz
##  - ot yumağı yakıttır: değince ısıtır
##  - test oyuncusunun hedefi işe yarar (benzetimde çoğu geçiş temiz)
##  - bölüm tablosu: her imza bir kez YENİ, 3-5 bölümde; art arda iki bölüm aynı birleşimi taşımaz
##  - açılış yazıları, ölüm ipuçları ve tanıtım satırları 6 dil dosyasında
##  - iki grafik kalitesinde birkaç saniye çizilir (Invalid polygon / hata yok)
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/yeniengel_test.gd  → "YENIENGEL PASS" / "YENIENGEL FAIL"

const Levels := preload("res://scripts/levels.gd")
const OB := preload("res://scripts/obstacle.gd")
const KINDS := ["vines", "tumble", "mirror", "gas", "crystal", "saw", "magma"]
const WORLD_OF := {"vines": 0, "tumble": 1, "mirror": 2, "gas": 3, "crystal": 4, "saw": 5, "magma": 6}

var m
var phase := 0
var t := 0.0
var ok := true
var draw_i := 0
var draw_t := 0.0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("YENIENGEL FAIL: ", msg)


func _reset() -> void:
	m._clear_fields()
	m.segments.pillars.clear()
	for h in m.hazards:
		h.queue_free()
	m.hazards.clear()
	for w in m.woods:
		w.queue_free()
	m.woods.clear()
	m.vel = Vector2.ZERO
	m.dash_t = 0.0
	m.boost_t = 0.0
	m.gate_iframe = 0.0
	m.pw_time["shield"] = 0.0
	m.shield_hits = 0
	m.temp = 70.0
	m.last_hit = ""
	m.seg_seen = 0
	m.seg_good = 0
	m.seg_hits = 0
	m.seg_chain = 0


func _make(kind: String):
	m.seg_kind = kind
	var n0: int = m.obstacles.size()
	var nxt: float = m._spawn_obstacle(kind, maxf(m.speed, 1.0), 0.5)
	if m.obstacles.size() != n0 + 1:
		_fail("%s üretilmedi" % kind)
		return null
	if nxt <= 0.5 or nxt > 6.0:
		_fail("%s sonraki üretim süresi garip: %.2f" % [kind, nxt])
	var ob = m.obstacles[-1]
	ob.set_process(false)
	if ob.get_parent() == null:
		_fail("%s sahneye eklenmedi" % kind)
	if ob.kind < OB.Kind.VINES:
		_fail("%s yeni tür değil" % kind)
	return ob


func _touch(p: Vector2) -> float:
	m.fire.position = p
	var t0: float = m.temp
	m._update_obstacles()
	return t0 - m.temp


## Tehlikeli noktada vurur, ölüm nedeni doğru, ikinci kez vurmaz
func _expect_hit(kind: String, p: Vector2) -> void:
	var lost := _touch(p)
	if lost <= 0.0:
		_fail("%s tehlikeli evrede vurmadı" % kind)
	elif m.last_hit != kind:
		_fail("%s ölüm nedeni yanlış: %s" % [kind, m.last_hit])
	if _touch(p) > 0.0:
		_fail("%s ikinci kez vurdu" % kind)
	print("YENIENGEL %s lost=%.1f" % [kind, lost])


func _expect_safe(kind: String, p: Vector2, why: String) -> void:
	if _touch(p) > 0.0:
		_fail("%s vurmamalıydı: %s" % [kind, why])


func _cases() -> void:
	var fx: float = m.fire_home_x
	# --- Sarmaşık
	_reset()
	var ob = _make("vines")
	if ob != null:
		ob.position.x = fx
		ob._t = 0.0
		if ob.new_warn_k() >= 1.0:
			_fail("sarmaşık açılış uyarısı yok")
		if ob.band_bot - ob.band_top < 360.0:
			_fail("sarmaşık boşluğu dar: %d" % int(ob.band_bot - ob.band_top))
		# Açılmadan önce perdenin alt ucu henüz inmemiş: adil
		_expect_safe("vines", Vector2(fx, ob.band_top - 30.0), "perde açılırken alt uca")
		ob._t = 1.2
		_expect_safe("vines", Vector2(fx, (ob.band_top + ob.band_bot) * 0.5), "boşlukta")
		_expect_safe("vines", Vector2(fx - OB.VINE_W, ob.band_top - 40.0), "perdenin yanında")
		var lost := _touch(Vector2(fx, ob.band_top - 40.0))
		if lost <= 0.0 or lost > m.VINE_HIT * 1.6:
			_fail("sarmaşık darbesi hafif değil: %.1f" % lost)
		if m.last_hit != "vines":
			_fail("sarmaşık ölüm nedeni yanlış")
	# Atılımla yakarak geçer: ısı kazanır
	_reset()
	ob = _make("vines")
	if ob != null:
		ob.position.x = fx
		ob._t = 1.2
		m.dash_t = 0.3
		if _touch(Vector2(fx, ob.band_top - 40.0)) >= 0.0:
			_fail("atılım sarmaşığı yakıp ısı vermedi")
		m.dash_t = 0.0
	# --- Ot yumağı (yakıt)
	_reset()
	ob = _make("tumble")
	if ob != null:
		ob._t = 0.2
		var p0: Vector2 = ob.position
		ob.step(0.1)
		if ob.position != p0:
			_fail("ot yumağı uyarıda yuvarlanıyor")
		ob._t = OB.TUMBLE_WARN + 0.01
		ob.step(0.2)
		if ob.position.y >= p0.y - 1.0 or ob.position.x >= p0.x:
			_fail("ot yumağı sekmedi")
		ob.position.x = fx + 10.0
		var gain := -_touch(ob.position + Vector2(0, 10))
		if gain < m.TUMBLE_HEAT * 0.5:
			_fail("ot yumağı ısıtmadı: %.1f" % gain)
		if m.seg_good != 1:
			_fail("ot yumağı temiz geçiş sayılmadı")
		if -_touch(ob.position) > 0.0:
			_fail("ot yumağı iki kez ısıttı")
	# --- Güneş aynası
	_reset()
	ob = _make("mirror")
	if ob != null:
		if not ob.screen_space():
			_fail("ayna ekran uzayında değil")
		ob._t = 0.4
		if ob.new_active() or ob.new_warn_k() <= 0.0:
			_fail("ayna uyarısı yanlış")
		_expect_safe("mirror", Vector2(fx, ob.gap_y), "uyarı evresinde")
		ob._t = OB.MIRROR_WARN + 0.2
		_expect_safe("mirror", Vector2(fx, ob.gap_y + OB.MIRROR_H * 0.5 + 25.0), "şeridin dışında")
		_expect_hit("mirror", Vector2(fx, ob.gap_y))
		ob._t = OB.MIRROR_WARN + OB.MIRROR_ON + 0.6
		if not ob.finished():
			_fail("ayna bitmedi")
	# --- Bataklık gazı
	_reset()
	ob = _make("gas")
	if ob != null:
		ob.position.x = fx + 40.0
		var c: Vector2 = ob.position
		ob.armed_t = -1.0
		m.fire.position = c + Vector2(0, 600)
		ob.target = m.fire.position
		ob.step(0.05)
		if ob.armed_t >= 0.0:
			_fail("gaz uzaktayken kabardı")
		ob.target = c + Vector2(0, 200)
		ob.step(0.05)
		if ob.armed_t < 0.0:
			_fail("gaz yaklaşınca kabarmadı")
		ob.armed_t = 0.3
		c = ob.position
		_expect_safe("gas", c + Vector2(0, 80), "fitil yanarken (uyarı)")
		ob.armed_t = OB.GAS_FUSE + 0.2
		_expect_safe("gas", c + Vector2(0, OB.GAS_BLAST + 40.0), "patlama alanının dışında")
		_expect_hit("gas", c + Vector2(0, 80))
	# --- Buz kristali
	_reset()
	ob = _make("crystal")
	if ob != null:
		ob.position.x = fx + 30.0
		var c: Vector2 = ob.position
		ob.erupt_at = 5.0
		ob._t = 1.0
		_expect_safe("crystal", c + Vector2(0, 120), "sakinken")
		ob._t = 5.0 - 0.4
		if int(ob.crystal_state()[0]) != 1:
			_fail("kristal uyarı evresinde değil")
		_expect_safe("crystal", c + Vector2(0, 120), "uyarıda")
		# Dalga 120 px'e ulaştığı an
		var hit_t := -1.0
		for i in 40:
			ob._t = 5.0 + i * OB.CRY_PULSE / 40.0
			if ob.crystal_ring() >= 120.0:
				hit_t = ob._t
				break
		if hit_t < 0.0:
			_fail("kristal dalgası büyümedi")
		for i in 20:
			ob._t = 5.0 + i * OB.CRY_PULSE / 20.0
			if _touch(c + Vector2(0, OB.CRY_R + 40.0)) > 0.0:
				_fail("kristal çemberin dışını vurdu")
				break
		ob._t = hit_t
		_expect_hit("crystal", c + Vector2(0, 120))
	# --- Döner bıçak
	_reset()
	ob = _make("saw")
	if ob != null:
		ob.position.x = fx + 20.0
		ob._t = 0.3
		if ob.new_active():
			_fail("bıçak uyarıda tehlikeli")
		_expect_safe("saw", ob.saw_pos(), "kılıftan çıkarken")
		ob._t = 2.0
		var bp: Vector2 = ob.saw_pos()
		var far := bp + Vector2(0, -240.0 if bp.y > (ob.band_top + ob.band_bot) * 0.5 else 240.0)
		_expect_safe("saw", far, "bıçaktan uzakta")
		_expect_hit("saw", bp)
		if (ob.band_bot - ob.band_top) > (m.ground_y - 170.0) * 0.55:
			_fail("bıçak rayı çok uzun")
	# --- Cüruf topu
	_reset()
	ob = _make("magma")
	if ob != null:
		ob.position.x = fx + 20.0
		ob.erupt_at = 2.0
		ob._t = 1.5
		if ob.new_warn_k() <= 0.0 or ob.new_active():
			_fail("cüruf uyarısı yanlış")
		_expect_safe("magma", Vector2(ob.position.x, ob.top_y), "fırlamadan önce yayın tepesinde")
		ob._t = 2.0 + ob.magma_flight() * 0.5
		var mp: Vector2 = ob.magma_pos()
		if absf(mp.y - ob.top_y) > 20.0:
			_fail("cüruf tepeye çıkmadı: %d / %d" % [int(mp.y), int(ob.top_y)])
		_expect_safe("magma", mp + Vector2(0, 200), "yayın altında")
		_expect_hit("magma", mp)


## Test oyuncusunun hedefiyle benzetim: alev hedefe sınırlı hızla gider; vurulma oranı
func _bot_sim(kind: String, trials: int) -> float:
	var bad := 0
	var spd := maxf(m.speed, 1.0)
	for k in trials:
		_reset()
		m.fire.position = Vector2(m.fire_home_x, randf_range(320.0, m.ground_y - 260.0))
		m.seg_gap_y = m.fire.position.y
		var ob = _make(kind)
		if ob == null:
			return 1.0
		var hit := false
		var caught := false
		var dt := 1.0 / 60.0
		for f in 360:
			ob._t += dt
			ob.step(dt)
			if not ob.screen_space():
				ob.position.x -= spd * dt
			if ob.kind == OB.Kind.GAS:
				ob.target = m.fire.position
			var y: float = ob.bot_y(m.fire.position, spd)
			if y > 0.0:
				m.fire.position.y = move_toward(m.fire.position.y, y, 650.0 * dt)
			if ob.hits(m.fire.position):
				if kind == "tumble":
					caught = true
				else:
					hit = true
				break
			if ob.behind(m.fire.position.x) or (ob.screen_space() and ob.finished()):
				break
		if (kind == "tumble" and not caught) or hit:
			bad += 1
		m._clear_fields()
	return float(bad) / float(trials)


func _bot_cases() -> void:
	for kind in KINDS:
		var r := _bot_sim(kind, 24)
		print("YENIENGEL bot %s %s=%.2f" % [kind, "kaçırma" if kind == "tumble" else "darbe", r])
		if r > 0.25:
			_fail("%s test oyuncusu baş edemiyor (%.2f)" % [kind, r])


func _data_cases() -> void:
	var used := {}
	for g in Levels.NEW_AT:
		var k: String = Levels.NEW_AT[g]
		if used.has(k):
			_fail("%s iki kez YENİ" % k)
		used[k] = int(g)
	for k in KINDS:
		if not used.has(k):
			_fail("%s NEW_AT'ta yok" % k)
			continue
		var g: int = used[k]
		if Levels.world_of(g) != int(WORLD_OF[k]):
			_fail("%s kendi dünyasında tanıtılmıyor" % k)
		if bool(Levels.data(g)["boss"]) or Levels.twist(g) != "":
			_fail("%s Bekçi/sürpriz bölümünde tanıtılıyor" % k)
		if str((Levels.data(g)["segs"] as Array)[0]) != k or str(Levels.data(g)["new"]) != k:
			_fail("%s tanıtım bölümünde ilk olay / YENİ değil" % k)
		var count := 0
		for gg in Levels.COUNT:
			if (Levels.data(gg)["segs"] as Array).has(k):
				count += 1
				if gg < g:
					_fail("%s tanıtılmadan önce geliyor" % k)
				if bool(Levels.data(gg)["boss"]):
					_fail("%s Bekçi bölümünde" % k)
		if count < 3 or count > 5:
			_fail("%s bölüm sayısı %d" % [k, count])
		if not m.SEG_BANNERS.has(k) or str(m.SEG_BANNERS[k]).split("\n").size() != 2:
			_fail("%s açılış yazısı yok / 2 satır değil" % k)
	# Bölüm tablosu: birleşimler ayrı, art arda aynı yok
	var seen := {}
	var prev := ""
	for g in Levels.COUNT:
		var key := ",".join(PackedStringArray(Levels.featured(g)))
		if key == prev:
			_fail("art arda aynı birleşim: %s" % Levels.title(g))
		if seen.has(key):
			_fail("aynı birleşim iki bölümde: %s ve %s" % [Levels.title(int(seen[key])), Levels.title(g)])
		seen[key] = g
		prev = key
	print("YENIENGEL ayrı birleşim %d/%d" % [seen.size(), Levels.COUNT])
	# 1. dünya kolay kalır: sarmaşık dışında yeni bir şey yok, darbe hafif
	for g in 7:
		for k in Levels.data(g)["segs"]:
			if KINDS.has(k) and k != "vines":
				_fail("1. dünyada %s" % k)
	# Çeviriler
	m.set_message_translation(false)
	var texts: Array = []
	for k in KINDS:
		texts.append(str(m.SEG_BANNERS[k]))
		if k != "tumble":
			m.death_cause = k
			var tip: String = m._cause_text()
			if tip == "":
				_fail("%s ölüm ipucu yok" % k)
			texts.append(tip)
		texts.append(str(Levels.data(int(used.get(k, 0)))["intro"]))
	texts.append("Tutuştu! +ısı")
	texts.append("Yaktın! +ısı")
	m.death_cause = ""
	m.set_message_translation(true)
	for f in ["lang", "lang_de", "lang_es", "lang_pt", "lang_ru", "lang_id"]:
		var src := FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
		for s: String in texts:
			var key := "\"" + s.replace("\n", "\\n") + "\":"
			var n := src.count(key)
			if n != 1:
				_fail("%s: çeviri %d kez (%s)" % [f, n, s.left(30)])


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				m.progress.life["runs"] = 10
				m.progress.tutorial_done = true
				m._start()
				m.newbie_bounce = 0
				m.gust_timer = 999.0
				m.run_intro_t = 0.0
				phase = 1
		1:
			if m.state != m.State.PLAYING:
				_fail("oyun başlamadı")
			_cases()
			_bot_cases()
			_data_cases()
			_reset()
			phase = 2
			draw_t = 0.0
		2:
			# Çizim: her tür iki kalitede ~1,6 sn canlı (uyarı + tehlike evreleri)
			m.temp = 70.0
			draw_t -= delta
			if draw_t <= 0.0:
				m._clear_fields()
				if draw_i >= KINDS.size() * 2:
					print("YENIENGEL PASS" if ok else "YENIENGEL FAIL")
					quit(0 if ok else 1)
					phase = 3
					return false
				var k: String = KINDS[draw_i % KINDS.size()]
				m.seg_kind = k
				m._spawn_obstacle(k, maxf(m.speed, 1.0), 0.5)
				var ob = m.obstacles[-1]
				ob._q = 0 if draw_i >= KINDS.size() else 2
				if ob.kind == OB.Kind.GAS:
					ob.armed_t = 0.0
				if ob.kind == OB.Kind.CRYSTAL:
					ob.erupt_at = OB.CRY_WARN + 0.1
				if ob.kind == OB.Kind.MAGMA:
					ob.erupt_at = OB.MAG_WARN + 0.1
				draw_i += 1
				draw_t = 1.6
	return false
