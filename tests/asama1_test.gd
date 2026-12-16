extends SceneTree
## Aşama 1 otomatik testi (CI): zemin toleransı, kare hızından bağımsız zıplama, sonuç ekranı.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/asama1_test.gd
## Çıktıda "ASAMA1 PASS" ya da "ASAMA1 FAIL" yazar.

var m
var phase := 0
var t := 0.0
var temp_before := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("ASAMA1 FAIL: ", msg)


## Bir dokunuşun tepe yüksekliği, verilen kare süresiyle (aynı karede, ana döngü araya girmeden)
func _jump_peak(dt: float) -> float:
	m.hazards.clear()
	m.woods.clear()
	m.wind_now = Vector2.ZERO
	m.gust_time = 0.0
	m.temp = 80.0
	m.fire.position = Vector2(m.fire_home_x, m.view.y * 0.6)
	m.vel = Vector2.ZERO
	var start_y: float = m.fire.position.y
	m._tap()
	m._on_release()
	var min_y := start_y
	for i in int(2.0 / dt):
		m._update_play(dt)
		min_y = minf(min_y, m.fire.position.y)
		if m.vel.y > 0.0 and i > 2:
			break
	return start_y - min_y


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				m.progress.life["runs"] = 10
				m.progress.runs_since_ad = 0
				m._start()
				m.newbie_bounce = 0
				m.hazards.clear()
				m.gust_timer = 999.0
				phase = 1
				t = 0.0
		1:
			# Kare hızından bağımsız zıplama: 30 FPS ile 120 FPS tepe farkı %3'ten az olmalı
			var h30 := _jump_peak(1.0 / 30.0)
			var h120 := _jump_peak(1.0 / 120.0)
			print("ASAMA1 jump peak 30fps=%.1f 120fps=%.1f" % [h30, h120])
			if h120 <= 0.0 or absf(h30 - h120) / h120 > 0.03:
				_fail("zıplama yüksekliği kare hızına bağlı")
			phase = 2
			t = 0.0
		2:
			# Zemine değ (1.35 kuralı): alev sekmeli, ısı kaybetmeli, sönmemeli
			m.temp = 80.0
			m.ground_iframe = 0.0
			m.newbie_bounce = 0
			m.fire.position.y = m.ground_y - 31.0
			m.vel = Vector2(0, 300)
			m.pressing = false
			temp_before = 80.0
			phase = 3
			t = 0.0
		3:
			if t > 0.3:
				print("ASAMA1 ground bounce state=%d temp %.1f -> %.1f" % [m.state, temp_before, m.temp])
				if m.state != m.State.PLAYING:
					_fail("zemine değince hemen söndü")
				elif m.temp > temp_before - 10.0:
					_fail("zemine değmenin ısı bedeli yok")
				elif m.fire.position.y > m.ground_y - 60.0:
					_fail("alev zeminden sekmedi")
				phase = 4
				t = 0.0
		4:
			# Isı azken zemine değ: sönmeli ve sebep "ground" olmalı
			m.temp = 5.0
			m.ground_iframe = 0.0
			m.fire.position.y = m.ground_y - 31.0
			m.vel = Vector2(0, 300)
			m.pressing = false
			phase = 5
			t = 0.0
		5:
			# Rastgele bir yakıt ya da kor tozu ısıyı yükseltmesin (test yalnızca zemini sınar)
			if m.state == m.State.PLAYING:
				m.temp = minf(m.temp, 5.0)
			if m.state == m.State.DEAD:
				print("ASAMA1 ground death after %.2f s cause=%s" % [t, m.death_cause])
				if m.death_cause != "ground":
					_fail("ölüm sebebi zemin değil: " + m.death_cause)
				phase = 6
				t = 0.0
			elif t > 2.0:
				_fail("ısı bitince zeminde sönmedi")
				phase = 7
		6:
			if m.awaiting_revive:
				m._finalize_run()
			if t > 1.0:
				var panel_h: float = m.result_panel.size.y
				print("ASAMA1 result visible=%s h=%d dist=%s" % [m.result_panel.visible, int(panel_h), m.res_dist.text])
				if not m.result_panel.visible:
					_fail("sonuç ekranı açılmadı")
				if panel_h > m.view.y * 0.7:
					_fail("sonuç paneli fazla uzun")
				if not m.retry_btn.visible:
					_fail("Tekrar butonu görünmüyor")
				m.progress.runs_since_ad = 0
				m._retry()
				if m.result_panel.visible or m.state != m.State.PLAYING:
					_fail("Tekrar sonrası panel kapanmadı")
				phase = 7
		7:
			print("ASAMA1 ", "PASS" if ok else "FAIL")
			quit(0 if ok else 1)
	return false
