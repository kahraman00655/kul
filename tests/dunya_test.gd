extends SceneTree
## 1.93 dünyaya özgü engeller testi: zehirli sis (Bataklık), çığ (Karlı Dağ), taş kapılar (Harabe),
## kül yarasası (4. dünyadan sonra). Her biri bölüm türünden üretilir; uyarı (telegraph) sırasında zarar
## vermez, sonra değince ısı düşer ve ölüm nedeni kaydedilir; güvenli yol (safe_y) hiç değmez.
## Ayrıca: yel değirmeni kısa ekranda (ground_y < 1046) geçerli göbek yüksekliği, NEW_AT / çeviri verisi.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/dunya_test.gd  → "DUNYA PASS" / "DUNYA FAIL"

const Levels := preload("res://scripts/levels.gd")
const OB := preload("res://scripts/obstacle.gd")
const KINDS := ["fog", "avalanche", "doors", "bat"]

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("DUNYA FAIL: ", msg)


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
	m.pw_time["shield"] = 0.0
	m.shield_hits = 0
	m.temp = 80.0
	m.last_hit = ""
	m.seg_hits = 0


func _make(kind: String):
	m.seg_kind = kind
	var n0: int = m.obstacles.size()
	var nxt: float = m._spawn_obstacle(kind, maxf(m.speed, 1.0), 0.5)
	if m.obstacles.size() != n0 + 1:
		_fail("%s üretilmedi" % kind)
		return null
	if nxt <= 0.5 or nxt > 6.5:
		_fail("%s sonraki üretim süresi garip: %.2f" % [kind, nxt])
	var ob = m.obstacles[-1]
	ob.set_process(false)
	return ob


func _touch(p: Vector2) -> float:
	m.fire.position = p
	var t0: float = m.temp
	m._update_obstacles()
	return t0 - m.temp


func _fog_case() -> void:
	_reset()
	var ob = _make("fog")
	if ob == null:
		return
	ob.position.x = m.fire_home_x
	var safe: float = ob.safe_y(170.0)
	if ob.fog_depth(Vector2(m.fire_home_x, safe)) > 0.0:
		_fail("sis güvenli şeridi sisin içinde")
	if ob.band_bot - ob.band_top < 300.0:
		_fail("sis çok ince")
	# Açık şerit en az 300 px
	var clear: float = (m.ground_y - ob.band_bot) if ob.band_top <= 151.0 else (ob.band_top - 170.0)
	if clear < 300.0:
		_fail("sis açık şeridi dar: %d" % int(clear))
	var lost := 0.0
	for i in 30:
		lost += _touch(Vector2(m.fire_home_x, safe))
	if lost > 0.0:
		_fail("sisin dışında ısı düştü")
	var mid: float = (ob.band_top + ob.band_bot) * 0.5
	lost = 0.0
	for i in 60:
		lost += _touch(Vector2(m.fire_home_x, mid))
	print("DUNYA fog 1 sn içeride kayıp ", snappedf(lost, 0.1), " karartma ", snappedf(ob.inside_k, 0.01))
	if lost < 4.0 or lost > 12.0:
		_fail("sis ısı kaybı garip: %.1f" % lost)
	if ob.inside_k < 0.5:
		_fail("sis görüşü karartmadı")
	if m.last_hit != "fog" or m.seg_hits != 1:
		_fail("sis darbesi/ölüm nedeni yanlış: %s %d" % [m.last_hit, m.seg_hits])


func _avalanche_case() -> void:
	_reset()
	var ob = _make("avalanche")
	if ob == null:
		return
	var fx: float = m.fire_home_x
	var safe: float = ob.safe_y(170.0)
	var bad: float = ob.band_top - 120.0 if ob.band_top - 120.0 > 200.0 else ob.band_bot + 120.0
	if ob.band_bot - ob.band_top < 220.0:
		_fail("çığ sığınağı dar")
	# Uyarı: hiçbir yerde zarar yok, uyarı oranı artıyor
	for i in 10:
		ob._t = OB.AV_WARN * i / 10.0
		ob.step(0.0)
		for y in [200.0, safe, bad, m.ground_y - 40.0]:
			if ob.hits(Vector2(ob.position.x + 40.0, y)) or ob.hits(Vector2(fx, y)):
				_fail("çığ uyarıda vurdu")
	ob._t = OB.AV_WARN * 0.5
	if absf(ob.av_warn_k() - 0.5) > 0.01:
		_fail("çığ uyarı oranı yanlış")
	# Dalga alevin hizasında
	ob._t = OB.AV_WARN + (m.view.x + 40.0 - (fx - 60.0)) / OB.AV_SPEED
	ob.step(0.0)
	if ob.hits(Vector2(fx, safe)):
		_fail("çığ sığınakta vurdu")
	if not ob.hits(Vector2(fx, bad)):
		_fail("çığ sığınak dışında vurmadı")
	var d := _touch(Vector2(fx, bad))
	if d < 10.0 or m.last_hit != "avalanche":
		_fail("çığ ısı almadı: %.1f %s" % [d, m.last_hit])
	if _touch(Vector2(fx, bad)) > 0.0:
		_fail("çığ iki kez vurdu")
	ob._t = 10.0
	ob.step(0.0)
	if not ob.finished():
		_fail("çığ bitmedi")


func _doors_case() -> void:
	_reset()
	var ob = _make("doors")
	if ob == null:
		return
	var fx: float = m.fire_home_x
	ob.position.x = fx
	# Her an en az bir açıklık açık; açıklık değişmeden önce rünler yüklenir
	var last_next: int = -1
	var never_open := 0
	for i in 600:
		ob._t = i * 0.01
		var open_any := false
		for k in 2:
			if ob.door_half_h(k) > 60.0:
				open_any = true
		if not open_any:
			never_open += 1
		var nx: int = ob.door_next()
		if last_next >= 0 and nx != last_next and ob.door_charge() > 0.05:
			_fail("kapı açıklığı yüklenme olmadan değişti")
		last_next = nx
		# Güvenli yol (safe_y): o an açık olan ya da açılacak açıklık; açılacaksa en geç geçişte açık
		var sy: float = ob.safe_y(170.0)
		if ob.door_charge() <= 0.0 and ob.hits(Vector2(fx, sy)):
			_fail("kapı güvenli yolda vurdu (t=%.2f)" % ob._t)
			break
	if never_open > 0:
		_fail("kapı tamamen kapandı (%d kare)" % never_open)
	# Kapalı açıklık ve orta taş vurur; açık açıklık vurmaz
	ob._t = 0.1
	ob.phase = 0.0
	var cur: int = ob.door_next()
	var closed := 1 - cur
	if ob.hits(Vector2(fx, ob.door_center(cur))):
		_fail("açık kapıdan geçen vuruldu")
	if not ob.hits(Vector2(fx, ob.door_center(closed))) or not ob.beam_on(closed):
		_fail("kapalı açıklık (ışın) vurmadı")
	if not ob.hits(Vector2(fx, ob.gap_y)):
		_fail("orta taş vurmadı")
	if ob.hits(Vector2(fx + 120.0, ob.door_center(closed))):
		_fail("kapının yanından geçen vuruldu")
	# Yüklenme: değişimden önce görünür (0..1 dolar)
	ob._t = OB.DOOR_HOLD + OB.DOOR_CHARGE * 0.5
	if absf(ob.door_charge() - 0.5) > 0.02 or ob.door_next() == cur:
		_fail("kapı yüklenmesi görünmüyor")
	ob._t = 0.1
	var d := _touch(Vector2(fx, ob.door_center(closed)))
	if d < 10.0 or m.last_hit != "doors":
		_fail("kapı ısı almadı: %.1f %s" % [d, m.last_hit])
	if m.vel.y * (ob.door_center(cur) - ob.door_center(closed)) <= 0.0:
		_fail("kapı alevi açık açıklığa itmedi")


func _bat_case() -> void:
	_reset()
	var ob = _make("bat")
	if ob == null:
		return
	ob.position.y = 400.0
	ob.bat_y = 400.0
	var target := Vector2(m.fire_home_x, 800.0)
	ob.target = target
	# Çığlık: kıpırdamaz ve vurmaz
	var x0: float = ob.position.x
	for i in int(OB.BAT_SCREECH * 60.0) - 2:
		ob._t += 1.0 / 60.0
		ob.step(1.0 / 60.0)
		if ob.hits(ob.position):
			_fail("yarasa çığlıkta vurdu")
			break
	if absf(ob.position.x - x0) > 0.5 or ob.bat_screech_k() < 0.9:
		_fail("yarasa çığlıkta hareket etti / uyarı dolmadı")
	# Takip: gecikmeli (0,5 sn sonra hedefe varmamış ama yaklaşmış)
	for i in 36:
		ob._t += 1.0 / 60.0
		ob.step(1.0 / 60.0)
	if not ob.bat_chasing():
		_fail("yarasa takibe başlamadı")
	if ob.bat_y <= 450.0 or ob.bat_y >= 780.0:
		_fail("yarasa gecikmeli izlemiyor: y=%d" % int(ob.bat_y))
	if not ob.hits(ob.position):
		_fail("yarasa takipte vurmadı")
	# Hedef çok uzakta (vazgeçme süresi): 4 sn sonra vazgeçer
	ob.target = Vector2(-9999.0, 800.0)
	for i in int(OB.BAT_CHASE * 60.0) + 5:
		ob._t += 1.0 / 60.0
		ob.step(1.0 / 60.0)
	if not ob.gave_up:
		_fail("yarasa 4 sn sonra vazgeçmedi")
	if ob.hits(ob.position):
		_fail("vazgeçen yarasa vurdu")
	for i in 240:
		ob.step(1.0 / 60.0)
	if not ob.finished():
		_fail("yarasa gitmedi")
	# main üzerinden darbe
	_reset()
	ob = _make("bat")
	ob._t = OB.BAT_SCREECH + 0.1
	var d := _touch(ob.position)
	if d < 8.0 or m.last_hit != "bat" or not ob.gave_up:
		_fail("yarasa darbesi yanlış: %.1f %s" % [d, m.last_hit])


func _mill_short_screen() -> void:
	_reset()
	var g0: float = m.ground_y
	for gy in [900.0, 1000.0, 1046.0, 1180.0]:
		m.ground_y = gy
		for i in 6:
			var ob = _make("mill")
			if ob == null:
				continue
			var hi: float = gy - ob.length - 120.0
			if ob.position.y > hi + 0.5 or ob.mill_top() < 150.0:
				_fail("değirmen kısa ekranda taşıyor: ground=%d hub=%d top=%d" % [int(gy), int(ob.position.y), int(ob.mill_top())])
				break
		m._clear_fields()
	m.ground_y = g0


func _data_case() -> void:
	var used := {}
	for g in Levels.NEW_AT:
		used[str(Levels.NEW_AT[g])] = int(g)
	var worlds := {"fog": 3, "avalanche": 4, "doors": 5}
	for k in KINDS:
		if not used.has(k):
			_fail("%s NEW_AT'ta yok" % k)
			continue
		var g: int = used[k]
		if worlds.has(k) and (Levels.world_of(g) != worlds[k] or Levels.index_in_world(g) > 2):
			_fail("%s yanlış dünyada tanıtılıyor" % k)
		if Levels.world_of(g) < 3:
			_fail("%s 4. dünyadan önce" % k)
		if Levels.twist(g) != "":
			_fail("%s sürprizli bölümde tanıtılıyor" % k)
		if str((Levels.data(g)["segs"] as Array)[0]) != k:
			_fail("%s tanıtım bölümünde ilk değil" % k)
		var count := 0
		for gg in Levels.COUNT:
			if (Levels.data(gg)["segs"] as Array).has(k):
				count += 1
				if gg < g:
					_fail("%s tanıtılmadan önce geliyor" % k)
				if Levels.data(gg)["boss"]:
					_fail("%s Bekçi bölümünde" % k)
		if count < 2 or count > 4:
			_fail("%s bölüm sayısı %d" % [k, count])
	m.set_message_translation(false)
	for c in KINDS:
		m.death_cause = c
		var tip: String = m._cause_text()
		if tip == "" or not m.SEG_BANNERS.has(c):
			_fail("%s ipucu/yazı yok" % c)
			continue
		for f in ["lang_de", "lang_es", "lang_pt", "lang_ru", "lang_id", "lang"]:
			var src := FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
			for s in [tip, str(m.SEG_BANNERS[c])]:
				if not src.contains("\"" + s.replace("\n", "\\n") + "\":"):
					_fail("%s çevirisi eksik (%s)" % [c, f])
	m.death_cause = ""
	m.set_message_translation(true)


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
			_fog_case()
			_avalanche_case()
			_doors_case()
			_bat_case()
			_mill_short_screen()
			_data_case()
			print("DUNYA PASS" if ok else "DUNYA FAIL")
			quit(0 if ok else 1)
			phase = 2
	return false
