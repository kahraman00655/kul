extends SceneTree
## Oynanış testi: düşük fps'te (20) oyun yavaşlamaz, alev durum bayrakları (dalış, Güneş biçimi)
## açılıp kapanır, "Son anda!" kurtarması bir kez ödül verir.
## godot --headless --fixed-fps 60 -s res://tests/oynanis_test.gd → "OYNANIS PASS" / "OYNANIS FAIL"

var m
var t := 0.0
var step := 0
var ok := true
var mark := 0.0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("OYNANIS FAIL: ", msg)


func _calm() -> void:
	m.wind_now = Vector2.ZERO
	m.temp = m.temp_max
	m.run_intro_t = 0.0
	m.ground_iframe = 5.0
	m.gate_iframe = 5.0
	m.pressing = false


## Elle sabit karelerle ilerlet: 1 saniyede alınan yol (metre) ve serbest düşüş
func _sim(fps: float) -> Array:
	var dt := 1.0 / fps
	_calm()
	m.fire.position = Vector2(m.fire_home_x, 600.0)
	m.vel = Vector2.ZERO
	var m0: float = m.meters
	var fall := 0.0
	var n := int(roundf(fps))
	for i in n:
		_calm()
		var y0: float = m.fire.position.y
		m._process(dt)
		if float(i) < fps * 0.3:
			fall += m.fire.position.y - y0
		else:
			m.fire.position.y = 600.0
			m.vel = Vector2.ZERO
	return [m.meters - m0, fall]


func _process(delta: float) -> bool:
	t += delta
	if t < 1.0:
		return false
	match step:
		0:
			m._launch()
			step = 1
		1:
			if m.state == 1:
				_calm()
				step = 2
				mark = t
		2:
			if t - mark < 0.5:
				return false
			# --- 1) 20 fps gerçek hızda akar
			m.set_process(false)
			var a: Array = _sim(60.0)
			var b: Array = _sim(20.0)
			var c: Array = _sim(60.0)
			var ref := (float(a[0]) + float(c[0])) * 0.5
			print("DIST60 ", snappedf(ref, 0.01), "  DIST20 ", snappedf(float(b[0]), 0.01), "  FALL60 ", int(a[1]), "  FALL20 ", int(b[1]))
			if ref <= 0.1 or absf(float(b[0]) - ref) / ref > 0.10:
				_fail("20 fps'te yol farklı: %.2f / %.2f" % [b[0], ref])
			if absf(float(b[1]) - float(a[1])) > maxf(12.0, absf(float(a[1])) * 0.10):
				_fail("20 fps'te düşüş farklı: %d / %d" % [int(b[1]), int(a[1])])
			m.set_process(true)
			_calm()
			m.fire.position = Vector2(m.fire_home_x, 500.0)
			# --- 2) dalış bayrağı
			m.dive_cd = 0.0
			m._dive()
			mark = t
			step = 3
		3:
			_calm()
			if t - mark < 0.1:
				if not m.fire.dive and t - mark > 0.05:
					_fail("dalışta fire.dive açılmadı")
					step = 4
				return false
			if t - mark > 0.5:
				if m.fire.dive:
					_fail("dalış bitince fire.dive kapanmadı")
				m.fire.position = Vector2(m.fire_home_x, 500.0)
				m.vel = Vector2.ZERO
				m.sun_charge = m.SUN_CHARGE_NEED
				m._sun_blast()
				if m.fire.power_t <= 0.0:
					_fail("Güneş Patlaması büyük biçimi açmadı")
				mark = t
				step = 5
		4:
			step = 5
			mark = t
		5:
			_calm()
			m.fire.position.y = 500.0
			if t - mark > 0.6 and t - mark < 0.7 and m.fire._w_power < 0.5:
				_fail("büyük biçim ağırlığı artmadı: %.2f" % m.fire._w_power)
				mark = -99.0
			if t - mark > 1.45:
				if m.fire.power_t > 0.0:
					_fail("büyük biçim 1.2 sn sonra kapanmadı")
				step = 6
		6:
			# --- 3) Son anda! kurtarması
			_calm()
			for w in m.woods:
				w.queue_free()
			m.woods.clear()
			m.last_save_cd = 0.0
			m.temp = m.temp_max * 0.05
			var kor0: int = m.progress.kor
			var saves0 := int(m.stats.get("last_save", 0))
			m._add_wood(m.fire.position.x, m.fire.position.y, m.WoodScript.Fuel.NORMAL)
			var combo_before: int = m.combo
			m._collide()
			var got := int(m.stats.get("last_save", 0)) - saves0
			print("LAST_SAVE ", got, " kor+", m.progress.kor - kor0, " combo ", combo_before, "->", m.combo)
			if got != 1 or m.progress.kor - kor0 < m.LAST_SAVE_KOR:
				_fail("Son anda! tetiklenmedi")
			if m.combo < combo_before + 2:
				_fail("Son anda! seriye sayılmadı")
			# Bekleme süresi içinde ikinci kez vermez
			m.temp = m.temp_max * 0.05
			m._add_wood(m.fire.position.x, m.fire.position.y, m.WoodScript.Fuel.NORMAL)
			m._collide()
			if int(m.stats.get("last_save", 0)) - saves0 != 1:
				_fail("Son anda! 10 sn içinde tekrar verdi")
			# Isı yüksekken vermez
			m.last_save_cd = 0.0
			m.temp = m.temp_max * 0.5
			m._add_wood(m.fire.position.x, m.fire.position.y, m.WoodScript.Fuel.NORMAL)
			m._collide()
			if int(m.stats.get("last_save", 0)) - saves0 != 1:
				_fail("Son anda! yüksek ısıda verdi")
			print("OYNANIS PASS" if ok else "OYNANIS FAIL")
			quit()
	if t > 40.0:
		_fail("zaman aşımı step=%d" % step)
		print("OYNANIS FAIL")
		quit()
	return false
