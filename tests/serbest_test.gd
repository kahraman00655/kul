extends SceneTree
## 2.03 serbest uçuş engelleri testi:
##  - serbest uçuşta bölüm seçimi dünyanın kendi engellerini de seçer (yalnız o dünyanınkileri)
##  - ilk 300 m'de ve ilk turda dünya engeli gelmez; macera akışı değişmez
##  - her dünyada canlı oynanışta engel üretilir, ekran kalabalıkken yeni engel beklenir (tek olay)
##  - birkaç saniye canlı çizim hatasız
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/serbest_test.gd  → "SERBEST PASS" / "SERBEST FAIL"

const BASE := ["rings", "gates", "storm", "chase", "lanterns"]

var m
var phase := 0
var t := 0.0
var ok := true
var wi := 1
var live_t := 0.0
var seen := {}


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("SERBEST FAIL: ", msg)


func _theme(i: int) -> String:
	m.backdrop.update_meters(i * m.backdrop.THEME_LENGTH + 150.0)
	return m.backdrop.current_name()


func _pick_many(n: int) -> Dictionary:
	var got := {}
	for i in n:
		m.seg_last = "rings" if i % 2 == 0 else "storm"
		m._begin_segment()
		got[m.seg_kind] = int(got.get(m.seg_kind, 0)) + 1
	m.seg_kind = ""
	return got


func _choice_cases() -> void:
	m.first_run = false
	m.start_m = 0.0
	for i in 7:
		var th := _theme(i)
		var own: Array = m.FREE_OBS.get(th, [])
		if own.is_empty():
			_fail("%s dünyasının engeli yok" % th)
			continue
		# İlk 300 m: yalnız eski bölümler
		m.meters = 150.0
		for k in _pick_many(60):
			if not BASE.has(k):
				_fail("ilk 300 m'de dünya engeli geldi: %s" % k)
		m.meters = 650.0
		var got := _pick_many(300)
		var w_n := 0
		for k in got:
			if BASE.has(k):
				continue
			if not own.has(k):
				_fail("%s dünyasında başka dünyanın engeli: %s" % [th, k])
			w_n += int(got[k])
		for k in own:
			if not got.has(k):
				_fail("%s dünyasında %s hiç seçilmedi" % [th, k])
		# Dünya engeli payı makul: eski bölümler de gelmeye devam eder
		if w_n < 60 or w_n > 220:
			_fail("%s dünya engeli payı garip: %d/300" % [th, w_n])
		print("SERBEST %s %s" % [th, str(got)])
	# İlk tur: dünya engeli yok
	m.first_run = true
	for k in _pick_many(60):
		if not BASE.has(k):
			_fail("ilk turda dünya engeli geldi: %s" % k)
	m.first_run = false


func _clear() -> void:
	m._clear_fields()
	for h in m.hazards:
		h.queue_free()
	m.hazards.clear()
	for w in m.woods:
		w.queue_free()
	m.woods.clear()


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
			if m.state != m.State.PLAYING or m.level_mode:
				_fail("serbest uçuş başlamadı")
			_choice_cases()
			phase = 2
			live_t = 0.0
		2:
			# Her dünyada (Orman hariç: ilk 300 m) canlı bölüm: engeller gelir, ekran sade
			m.temp = 70.0
			m.pw_time["shield"] = 5.0
			m._close_cards()   # dünya değişiminin kart seçimi oyunu bekletmesin
			if live_t <= 0.0:
				if wi >= 7:
					for i in range(1, 7):
						if int(seen.get(i, 0)) == 0:
							_fail("dünya %d'de canlı engel üretilmedi" % (i + 1))
					print("SERBEST PASS" if ok else "SERBEST FAIL")
					quit(0 if ok else 1)
					phase = 3
					return false
				_clear()
				m.meters = wi * 300.0 + 120.0
				m.start_m = 0.0
				m.backdrop.update_meters(m.meters)
				var own: Array = m.FREE_OBS[m.backdrop.current_name()]
				m.seg_kind = str(own[wi % own.size()])
				m.pace_phase = 1
				m.pace_t = 0.0
				m.seg_spawn = 0.0
				live_t = 6.0
			live_t -= delta
			m.pace_t = minf(m.pace_t, 3.0)   # bölüm açık kalsın
			if m.obstacles.size() > 0:
				seen[wi] = 1
			# Ekran kalabalıkken yeni engel gelmesin
			var on := 0
			for ob in m.obstacles:
				if ob.position.x < m.view.x + 40.0 and not ob.passed:
					on += 1
			if on > 3:
				_fail("ekranda %d engel: %s" % [on, m.seg_kind])
			if m.state != m.State.PLAYING:
				_fail("canlı test sırasında söndü (%s)" % m.seg_kind)
				m.temp = 70.0
			if live_t <= 0.0:
				wi += 1
	if t > 120.0:
		_fail("zaman aşımı")
		quit(1)
	return false
