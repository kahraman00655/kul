extends SceneTree
## Tepki testi: fıskiye fırlatması ve alevin yüz ifadeleri.
##  - fışkıran fıskiyeye değen alev güçlü biçimde yukarı fırlar, az ısı kaybeder, aynı fışkırmada bir kez
##  - fırlatmanın tepe noktası tavan payının altında kalır; kısa kontrol kilidi dokunuşu yutar
##  - sessiz / uyarı evresindeki fıskiye ağzı zararsız
##  - yüz: kum fırtınası/sıcak dalga = kısık göz, zehirli sis = sersem; öncelik korku > sis > kum > diğerleri
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/tepki_test.gd  → "TEPKI PASS" / "TEPKI FAIL"

const OB := preload("res://scripts/obstacle.gd")

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("TEPKI FAIL: ", msg)


func _reset() -> void:
	m._clear_fields()
	m.segments.pillars.clear()
	for h in m.hazards:
		h.queue_free()
	m.hazards.clear()
	for w in m.woods:
		w.queue_free()
	m.woods.clear()
	for ob in m.obstacles:
		ob.queue_free()
	m.obstacles.clear()
	m.vel = Vector2.ZERO
	m.dash_t = 0.0
	m.boost_t = 0.0
	m.gate_iframe = 0.0
	m.pw_time["shield"] = 0.0
	m.shield_hits = 0
	m.temp = 80.0
	m.last_hit = ""
	m.geyser_lock_t = 0.0
	m.geyser_rise = 0.0
	m.pressing = false


func _geyser(x: float):
	m.seg_kind = "geyser"
	m._spawn_obstacle("geyser", maxf(m.speed, 1.0), 0.5)
	var ob = m.obstacles[-1]
	ob.set_process(false)
	ob.position.x = x
	ob.erupt_at = 5.0
	return ob


func _touch(p: Vector2) -> float:
	m.fire.position = p
	var t0: float = m.temp
	m._update_obstacles()
	return t0 - m.temp


func _geyser_cases() -> void:
	_reset()
	var ob = _geyser(m.fire_home_x)
	# Sessiz evre: ağız zararsız, itmez
	ob._t = 0.0
	if _touch(Vector2(ob.position.x, m.ground_y - 60.0)) > 0.0 or m.vel.y != 0.0 or ob.used:
		_fail("sessiz fıskiye ağzı etkiledi")
	# Uyarı evresi de zararsız
	ob._t = 5.0 - 0.3
	if _touch(Vector2(ob.position.x, m.ground_y - 60.0)) > 0.0 or m.vel.y != 0.0:
		_fail("uyarı evresinde fıskiye etkiledi")
	# Fışkırma: alev sütunun içinde
	ob._t = 5.0 + OB.GEYSER_RISE + 0.2
	var lost := _touch(Vector2(ob.position.x, m.ground_y - 200.0))
	print("TEPKI geyser lost=%.1f vel.y=%.0f lock=%.2f" % [lost, m.vel.y, m.geyser_lock_t])
	if m.vel.y > -900.0:
		_fail("fıskiye alevi güçlü fırlatmadı: vel.y=%.0f" % m.vel.y)
	if lost <= 0.0 or lost > 8.0:
		_fail("fıskiye ısı bedeli küçük değil: %.1f" % lost)
	if m.last_hit != "geyser":
		_fail("darbe nedeni fıskiye değil")
	if m.geyser_lock_t <= 0.0 or m.geyser_lock_t > 0.2:
		_fail("kontrol kilidi yok: %.2f" % m.geyser_lock_t)
	# Kilit sırasında dokunuş hızı değiştirmez
	m.vel.y = -100.0
	m._tap()
	m.pressing = false
	if m.vel.y != -100.0:
		_fail("kilit sırasında dokunuş hızı değiştirdi: %.0f" % m.vel.y)
	# Aynı fışkırmada ikinci kez fırlatmaz / vurmaz
	m.vel = Vector2.ZERO
	if _touch(Vector2(ob.position.x, m.ground_y - 250.0)) > 0.0 or m.vel.y != 0.0:
		_fail("aynı fışkırmada ikinci kez etkiledi")
	# Tepe noktası: fizik adımlarıyla yükselişi izle, tavan payının altında kalmalı
	for hi in 2:
		_reset()
		ob = _geyser(m.fire_home_x)
		ob._t = 5.0 + OB.GEYSER_RISE + 0.2
		# Yüksek durum: sütun tavana yakın uzansa bile (en kötü durum) tepe payı korunur
		if hi == 1:
			ob.top_y = 200.0
		var y0: float = m.ground_y - 200.0 if hi == 0 else 300.0
		m.temp = m.temp_max
		_touch(Vector2(ob.position.x, y0))
		if m.vel.y >= 0.0:
			_fail("fırlatma olmadı (y0=%.0f)" % y0)
		var v0: float = m.vel.y
		ob.queue_free()
		m.obstacles.clear()
		var min_y: float = m.fire.position.y
		for i in 120:
			m._process(1.0 / 60.0)
			min_y = minf(min_y, m.fire.position.y)
			if m.vel.y > 0.0:
				break
		var lim: float = 170.0 + m.GEYSER_CEIL_PAD - 12.0
		print("TEPKI apex y0=%.0f v0=%.0f apex=%.0f lim=%.0f" % [y0, v0, min_y, lim])
		if min_y < lim:
			_fail("fırlatma tavana fazla yaklaştı: %.0f < %.0f" % [min_y, lim])
		if y0 > 800.0 and y0 - min_y < 300.0:
			_fail("fırlatma yeterince yükseltmedi: %.0f px" % (y0 - min_y))
	# Kıl payı (KINDLING) mantığı: kullanılmış fıskiye artık kıl payı/temiz geçiş vermez
	if m.KINDLING:
		_reset()
		ob = _geyser(m.fire_home_x)
		ob._t = 5.0 + OB.GEYSER_RISE + 0.2
		_touch(Vector2(ob.position.x, m.ground_y - 200.0))
		var sk0: int = int(m.stats.get("skim", 0))
		m.fire.position = Vector2(ob.position.x - OB.GEYSER_W * 0.5 - 14.0, m.ground_y - 200.0)
		m._update_obstacles()
		if int(m.stats.get("skim", 0)) != sk0:
			_fail("fırlatan fıskiye kıl payı verdi")


func _settle(n := 40) -> void:
	for i in n:
		m.fire._process(1.0 / 60.0)


func _face_cases() -> void:
	_reset()
	var f = m.fire
	f.heat = 1.0
	f.fear = 0.0
	f._hurt = 0.0
	f.wet = false
	f.tier = 0
	f.boost = 0.0
	m.bev_name = ""
	m.night_event = ""
	m.boss_t = 0.0
	m.gust.strength = 0.0
	m.biome_rules.theme_name = "Orman"
	m._update_face_moods()
	_settle()
	if f.expr != "normal":
		_fail("sakin yüz normal değil: " + f.expr)
	# Çöl sıcak dalgası: kısık göz
	m.biome_rules.theme_name = "Çöl"
	m.biome_rules.heatwave_t = 2.0
	m._update_face_moods()
	f._process(1.0 / 60.0)
	if f.expr != "squint":
		_fail("sıcak dalgada gözler kısılmadı: " + f.expr)
	if f.expr_w("squint") > 0.5:
		_fail("ifade geçişi yumuşak değil (ilk karede %.2f)" % f.expr_w("squint"))
	_settle()
	if f.expr_w("squint") < 0.9:
		_fail("kısık göz ağırlığı oturmadı: %.2f" % f.expr_w("squint"))
	# Kum fırtınası olayı da kısık göz
	m.biome_rules.heatwave_t = 0.0
	m.biome_rules.theme_name = "Orman"
	m.bev_name = "sand"
	m.bev_t = m.BEV_LEN["sand"] * 0.5
	m._update_face_moods()
	_settle()
	if f.expr != "squint" or f.face_dust < 0.9:
		_fail("kum fırtınasında gözler kısılmadı: %s %.2f" % [f.expr, f.face_dust])
	# Zehirli sis: sersem (kumdan önce gelir)
	m.seg_kind = "fog"
	m._spawn_obstacle("fog", maxf(m.speed, 1.0), 0.5)
	var fog = m.obstacles[-1]
	fog.set_process(false)
	fog.inside_k = 1.0
	m._update_face_moods()
	_settle()
	if f.expr != "dizzy":
		_fail("sis içinde sersem değil: " + f.expr)
	var tot := 0.0
	for k: String in f.EXPRS:
		tot += f.expr_w(k)
	if f.expr_w("dizzy") < 0.9 or tot > 1.2:
		_fail("tek baskın ifade yok: dizzy=%.2f toplam=%.2f" % [f.expr_w("dizzy"), tot])
	# Darbe / korku hepsinden önce
	f.hurt()
	f._process(1.0 / 60.0)
	if f.expr != "fear":
		_fail("darbe anında korku baskın değil: " + f.expr)
	f._hurt = 0.0
	f.fear = 1.0
	_settle(5)
	if f.expr != "fear":
		_fail("yakın tehlikede korku baskın değil: " + f.expr)
	f.fear = 0.0
	_settle(5)
	if f.expr != "dizzy":
		_fail("korku geçince sise dönmedi: " + f.expr)
	fog.inside_k = 0.0
	m.bev_name = ""
	m.bev_t = 0.0
	m._update_face_moods()
	# Diğerleri: atılım > yağmur > soğuk > ALEV
	f.tier = 3
	_settle()
	if f.expr != "fierce":
		_fail("ALEV kademesinde kararlı yüz yok: " + f.expr)
	m.biome_rules.theme_name = "Karlı Dağ"
	m._update_face_moods()
	_settle()
	if f.expr != "cold":
		_fail("karda titreme yok: " + f.expr)
	f.wet = true
	_settle()
	if f.expr != "wet":
		_fail("yağmurda kırpma yok: " + f.expr)
	f.boost = 1.0
	_settle()
	if f.expr != "boost":
		_fail("atılımda iri gözler yok: " + f.expr)
	f.boost = 0.0
	f.wet = false
	f.tier = 0
	m.biome_rules.theme_name = "Orman"
	fog.queue_free()
	m.obstacles.clear()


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
			_geyser_cases()
			_face_cases()
			print("TEPKI PASS" if ok else "TEPKI FAIL")
			quit(0 if ok else 1)
			phase = 2
	return false
