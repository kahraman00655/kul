extends SceneTree
## 1.97 "Kıvılcım" testi:
##  - Kıvılcım: engeli yakın bantta sıyırmak en yüksek ısının %4'ü, jilet bantta %8'i; engel başına bir kez;
##    uzaktan geçmek ve atılımla içinden geçmek ödül vermez; kaya geçidi ve patron mermisi de sayılır;
##    atılımla parçalamak %6 geri verir
##  - Kalp girişte: haritadan girmek 1 kalp, sönmek almaz, 3 dk içinde Tekrar bedava, süre geçince ya da
##    haritadan dönünce yine kalp; yarıda çıkmak kalbi geri vermez
##  - Alev Koşusu: bitişe ~6 sn kala başlar, puan x2, yeni katı engel doğmaz, kapıda biter; patron yenilince başlar
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/kivilcim_test.gd  → "KIVILCIM PASS" / "KIVILCIM FAIL"

const HZ := preload("res://scripts/hazard.gd")
var m
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	_run.call_deferred()


func _fail(msg: String) -> void:
	ok = false
	print("KIVILCIM FAIL: ", msg)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait_state(st: int, limit := 6.0) -> void:
	var t := 0.0
	while m.state != st and t < limit:
		await process_frame
		t += 1.0 / 60.0


func _setup_progress() -> void:
	var p = m.progress
	p.life["runs"] = 10
	p.tutorial_done = true
	p.paid = true
	for i in 49:
		if int(p.level_stars[i]) == 0:
			p.level_stars[i] = 1
	p.hearts = 5
	p.hearts_t = int(Time.get_unix_time_from_system())


func _start(g: int) -> void:
	m._enter_ready()
	m._start_level(g)
	await _wait_state(m.State.PLAYING)
	await _frames(5)
	if m.world_card != null:
		m.world_card.hide()


## Buz kristali: alevin dy altında (merkezden), alevle aynı x'te
func _cold_at(dy: float) -> Node2D:
	var h = HZ.new()
	m.hazard_layer.add_child(h)
	h.setup_cold(m.fire.position.y + dy)
	h.position.x = m.fire.position.x
	m.hazards.append(h)
	return h


## Engeli yokla, sonra alevin arkasına taşı ve geçişi işle; ısı farkını döndür
func _skim_cold(dy: float) -> float:
	var h = _cold_at(dy)
	m._check_near_miss(h)
	h.position.x = m.fire.position.x - 300.0
	var t0: float = m.temp
	m._check_near_miss(h)
	var d: float = m.temp - t0
	# ikinci geçiş ödül vermez
	var t1: float = m.temp
	m._check_near_miss(h)
	if m.temp != t1:
		_fail("aynı engel iki kez ödül verdi")
	m.hazards.erase(h)
	h.queue_free()
	return d


func _test_kindling() -> void:
	await _start(2)
	m._set_paused(true)   # dünya donar; fonksiyonları elle çağırırız
	var tm: float = m.temp_max
	var r: float = 62.0 + 8.0
	var b: Vector2 = m.skim_bands(r)
	print("KIVILCIM bantlar buz r=%d yakın=%.1f jilet=%.1f" % [int(r), b.x, b.y])
	m.temp = tm * 0.5
	var c0: int = m.combo
	var near := _skim_cold(r + (b.x + b.y) * 0.5)
	if absf(near - tm * m.SKIM_NEAR) > 0.01:
		_fail("yakın bant ısısı %.2f (beklenen %.2f)" % [near, tm * m.SKIM_NEAR])
	if m.combo != c0 + 1 or m.skim_surge_t <= 0.0:
		_fail("sıyırma seri/hız atağı vermedi")
	if get_nodes_in_group("skim_streak").is_empty():
		_fail("kıvılcım izi yok")
	m.temp = tm * 0.5
	var razor := _skim_cold(-(r + b.y * 0.5))
	if absf(razor - tm * m.SKIM_RAZOR) > 0.01:
		_fail("jilet bant ısısı %.2f (beklenen %.2f)" % [razor, tm * m.SKIM_RAZOR])
	m.temp = tm * 0.5
	var far := _skim_cold(r + b.x + 25.0)
	if far != 0.0:
		_fail("uzaktan geçiş ödül verdi: %.2f" % far)
	# Atılımla içinden geçmek: sonra yakına gelse de ödül yok
	m.temp = tm * 0.5
	var h = _cold_at(0.0)
	m.dash_t = 0.3
	m._check_near_miss(h)
	m.dash_t = 0.0
	h.position.y = m.fire.position.y + r + b.y * 0.5
	m._check_near_miss(h)
	h.position.x = m.fire.position.x - 300.0
	var tv: float = m.temp
	m._check_near_miss(h)
	if m.temp != tv:
		_fail("atılımla içinden geçilen engel kıl payı verdi")
	m.hazards.erase(h)
	h.queue_free()
	# Kaya geçidi: kayaya 34 px kala geçmek yakın bant (geçiş ısısı + %4)
	m.temp = tm * 0.5
	var fx: float = m.fire.position.x
	var fy: float = m.fire.position.y
	m.segments.pillars.clear()
	m.segments.add_pillar(fx, fy, 80.0)
	m._check_segment_hits()
	var pl: Dictionary = m.segments.pillars[0]
	pl["x"] = fx - 200.0
	var tp: float = m.temp
	m._check_segment_hits()
	var want: float = m.GATE_HEAT + tm * m.SKIM_NEAR
	if absf((m.temp - tp) - want) > 0.01:
		_fail("kaya geçidi kıl payı %.2f (beklenen %.2f)" % [m.temp - tp, want])
	m.segments.pillars.clear()
	# Patron mermisi: yakından geçip uzaklaşınca bir kez
	var bf = m.boss_fx
	bf.skims.clear()
	var s := {"type": "orb", "r": 15.0, "p": Vector2.ZERO, "v": Vector2.ZERO, "t": 0.0}
	var fp: Vector2 = m.fire.position
	bf._skim_shot(s, fp + Vector2(0, 15.0 + 24.0 + 5.0), fp, 24.0)
	bf._skim_shot(s, fp + Vector2(0, 200.0), fp, 24.0)
	bf._skim_shot(s, fp + Vector2(0, 300.0), fp, 24.0)
	if bf.skims.size() != 1 or not bool(bf.skims[0][1]):
		_fail("patron mermisi jilet sıyırma: %s" % str(bf.skims))
	bf.skims.clear()
	# Atılımla parçalama %6 geri verir
	m.temp = tm * 0.5
	var ts: float = m.temp
	m._smash_fx(m.fire.position, Color.WHITE)
	if absf((m.temp - ts) - tm * m.SMASH_REFUND) > 0.01:
		_fail("parçalama geri ödemesi %.2f" % (m.temp - ts))
	print("KIVILCIM ısı: yakın +%.1f jilet +%.1f uzak +%.1f (en yüksek %d)" % [near, razor, far, int(tm)])
	m._set_paused(false)


func _die_now() -> void:
	m.death_cause = "cold"
	m.revived = true
	m.temp = 0.0
	await _wait_state(m.State.DEAD)
	await _frames(30)
	if m.awaiting_revive:
		m._finalize_run()


func _test_hearts() -> void:
	var p = m.progress
	const G := 16
	p.hearts = 3
	p.hearts_t = int(Time.get_unix_time_from_system())
	if p.enter_level(5, false) or p.hearts != 3:
		_fail("ilk iki dünya kalp aldı")
	await _start(G)
	if p.hearts != 2:
		_fail("haritadan girişte kalp gitmedi: %d" % p.hearts)
	await _die_now()
	if p.hearts != 2:
		_fail("sönünce kalp gitti: %d" % p.hearts)
	if not p.free_retry(G):
		_fail("sönünce bedava deneme hakkı açılmadı")
	m._retry()
	await _wait_state(m.State.PLAYING)
	if p.hearts != 2:
		_fail("3 dk içinde Tekrar kalp aldı: %d" % p.hearts)
	await _die_now()
	p.retry_until = int(Time.get_unix_time_from_system()) - 1   # 3 dk geçti
	m._retry()
	await _wait_state(m.State.PLAYING)
	if p.hearts != 1:
		_fail("3 dk sonra Tekrar kalp almadı: %d" % p.hearts)
	# Yarıda çıkmak kalbi geri vermez
	m._quit_run()
	await _frames(30)
	if m.awaiting_revive:
		m._finalize_run()
	if p.hearts != 1:
		_fail("yarıda çıkınca kalp değişti: %d" % p.hearts)
	# Haritaya dönünce hak biter; yeniden giriş kalp alır
	m._go_menu()
	if p.free_retry(G):
		_fail("menüye dönünce bedava hak sürüyor")
	await _start(G)
	if p.hearts != 0:
		_fail("menüden sonra giriş kalp almadı: %d" % p.hearts)
	# Kalp yokken haritadan giriş: kutu açılır
	await _die_now()
	m._go_menu()
	m._enter_ready()
	m._start_level(G)
	if not m.hearts_box.visible or m.state != m.State.READY:
		_fail("0 kalpte girişte kutu açılmadı")
	m._hide_hearts_box()
	print("KIVILCIM kalp: giriş 3->2, sönüş 2, bedava Tekrar 2, süre geçince 1, menüden giriş 0")


func _test_blaze() -> void:
	var p = m.progress
	p.hearts = 5
	await _start(3)
	m.run_intro_t = 0.0
	if m.blaze_on:
		_fail("Alev Koşusu baştan açık")
	var base_mult: float = m.score_mult()
	# Bitişe ~5 sn kalacak yere atla
	var left_m: float = m.speed * 5.0 / m.PX_PER_METER
	m.meters = m.start_m + m.level_len - left_m
	m.level_final = true
	var t := 0.0
	while not m.blaze_on and t < 1.0:
		await process_frame
		t += 1.0 / 60.0
		m.temp = m.temp_max * 0.6
	if not m.blaze_on:
		_fail("bitişe 5 sn kala Alev Koşusu başlamadı (kalan %.1f sn)" % m._blaze_left())
		return
	if not m.fire.blaze or not m.trail.gold or m.sfx.blaze <= 0.0:
		_fail("Alev Koşusu görselleri/müziği açılmadı")
	if absf(m.score_mult() - base_mult * 2.0) > 0.01 and m.power_tier() == 0:
		_fail("puan x2 değil: %.2f -> %.2f" % [base_mult, m.score_mult()])
	var tier_mult: float = float(maxi(1, m.power_tier())) * (m.BOOST_SCORE if m.boost_t > 0.0 else 1.0)
	if absf(m.score_mult() - tier_mult * 2.0) > 0.01:
		_fail("Alev Koşusunda puan çarpanı %.2f (beklenen %.2f)" % [m.score_mult(), tier_mult * 2.0])
	var ids := {}
	for h in m.hazards:
		ids[h.get_instance_id()] = true
	for o in m.obstacles:
		ids[o.get_instance_id()] = true
	var pillars0: int = m.segments.pillars.size()
	var spawned := 0
	var score0: int = m._score()
	t = 0.0
	while m.state == m.State.PLAYING and t < 9.0:
		m.hazard_timer = 0.0   # zorla engel doğurmaya çalış
		m.temp = m.temp_max * 0.6
		await process_frame
		t += 1.0 / 60.0
		for h in m.hazards:
			if not ids.has(h.get_instance_id()) and h.kind != HZ.Kind.GAS and h.kind != HZ.Kind.THERMAL:
				ids[h.get_instance_id()] = true
				spawned += 1
		for o in m.obstacles:
			if not ids.has(o.get_instance_id()):
				ids[o.get_instance_id()] = true
				spawned += 1
	if spawned > 0 or m.segments.pillars.size() > pillars0:
		_fail("Alev Koşusunda yeni engel doğdu: %d" % spawned)
	if m.blaze_on:
		_fail("kapıdan sonra Alev Koşusu sürüyor")
	if m.level_adv_t <= 0.0 and m.state == m.State.PLAYING:
		_fail("bölüm bitmedi")
	if int(m.stats.get("blaze", 0)) != 1:
		_fail("Alev Koşusu sayısı %d" % int(m.stats.get("blaze", 0)))
	print("KIVILCIM Alev Koşusu: %.1f sn önce başladı, puan +%d, yeni engel %d" % [5.0, m._score() - score0, spawned])
	# Patron bölümü: patron yenilince başlar
	await _frames(20)
	m._close_level_end()
	await _start(6)
	m.run_intro_t = 0.0
	m._boss_defeated()
	if not m.blaze_on:
		_fail("patron yenilince Alev Koşusu başlamadı")
	m.temp = 0.0
	await _wait_state(m.State.DEAD)
	if m.blaze_on or m.fire.blaze:
		_fail("sönünce Alev Koşusu kapanmadı")


func _run() -> void:
	await _frames(40)
	_setup_progress()
	m.autoplay = false
	await _test_kindling()
	await _test_hearts()
	await _test_blaze()
	m._enter_ready()
	print("KIVILCIM PASS" if ok else "KIVILCIM FAIL")
	quit(0 if ok else 1)
