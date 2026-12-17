extends SceneTree
## Kontrol testi (Aşama 1): dokunuş yüksekliği, basılı tutma, bırakınca kırpma,
## hızlı yükselişte dokunuşun frenlememesi, ikinci parmakla dokunuş, düğme üstü dokunuş.
## Farklı kare hızlarında çalıştırılıp APEX değerleri karşılaştırılır.
## godot --headless --fixed-fps 60 -s res://tests/kontrol_test.gd → "KONTROL PASS" / "KONTROL FAIL"

var m
var t := 0.0
var step := 0
var ok := true
var y0 := 0.0
var apex := 0.0
var mark := 0.0
var tap_h := 0.0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("KONTROL FAIL: ", msg)


func _calm() -> void:
	m.wind_now = Vector2.ZERO
	m.temp = m.temp_max
	m.run_intro_t = 0.0
	for w in m.woods:
		w.queue_free()
	m.woods.clear()


func _place(y: float) -> void:
	m.fire.position = Vector2(m.fire_home_x, y)
	m.vel = Vector2.ZERO
	m.pressing = false
	m.ground_iframe = 1.0


func _process(delta: float) -> bool:
	t += delta
	if t < 1.0:
		return false
	if step > 0:
		_calm()
	match step:
		0:
			m._launch()
			step = 1
		1:
			if m.state == 1:
				_calm()
				_place(800.0)
				y0 = 800.0
				apex = y0
				m._tap()
				m._on_release()
				mark = t
				step = 2
		2:
			# Tek dokunuş: tepe yüksekliği
			apex = minf(apex, m.fire.position.y)
			if t - mark > 1.0:
				tap_h = y0 - apex
				print("APEX_TAP ", snappedf(y0 - apex, 0.1))
				if y0 - apex < 80.0 or y0 - apex > 260.0:
					_fail("dokunuş yüksekliği beklenmedik: %.1f" % (y0 - apex))
				_place(1000.0)
				y0 = 1000.0
				apex = y0
				m._tap()
				mark = t
				step = 3
		3:
			# Basılı tutma 0.6 sn: güçlü yükseliş
			apex = minf(apex, m.fire.position.y)
			if t - mark >= 0.95 and m.pressing:
				var vy: float = m.vel.y
				m._on_release()
				print("HOLD_VY ", int(vy), " -> ", int(m.vel.y))
				if vy < -m.HOLD_RELEASE_VY and m.vel.y < vy + 1.0:
					_fail("bırakınca kırpma çalışmadı")
			if t - mark > 1.4:
				print("APEX_HOLD ", snappedf(y0 - apex, 0.1))
				if y0 - apex <= tap_h * 1.5:
					_fail("basılı tutma dokunuştan güçlü değil")
				# Hızlı yükselişte dokunuş frenlemez
				_place(900.0)
				m.vel.y = -800.0
				m._tap()
				m._on_release()
				if m.vel.y > -799.0:
					_fail("dokunuş hızlı yükselişi frenledi: %d" % int(m.vel.y))
				# İkinci parmak dokunuşu sıçratır
				_place(900.0)
				var ev := InputEventScreenTouch.new()
				ev.index = 1
				ev.pressed = true
				ev.position = Vector2(360, 700)
				m._unhandled_input(ev)
				if m.vel.y > -m.TAP_IMPULSE + 1.0:
					_fail("ikinci parmak dokunuşu sıçratmadı")
				# Duraklat düğmesinin üstündeki ikinci parmak sıçratmaz
				_place(900.0)
				var ev2 := InputEventScreenTouch.new()
				ev2.index = 1
				ev2.pressed = true
				ev2.position = m.pause_btn.get_global_rect().get_center()
				m._unhandled_input(ev2)
				if m.vel.y < -1.0:
					_fail("düğme üstündeki dokunuş sıçrattı")
				print("KONTROL PASS" if ok else "KONTROL FAIL")
				quit()
	if t > 30.0:
		_fail("zaman aşımı step=%d" % step)
		print("KONTROL FAIL")
		quit()
	return false
