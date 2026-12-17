extends SceneTree
## Kalp testi: ilk dünya ücretsiz, 2. dünyada sönünce kalp gider, kalp yoksa bölüm başlamaz,
## kutu açılır; reklamla kalp gelince bölüm başlar; zamanla kalp dolar.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/kalp_test.gd  → "KALP PASS" / "KALP FAIL"

var m
var t := 0.0
var step := 0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("KALP FAIL: ", msg)


func _process(delta: float) -> bool:
	t += delta
	if t < 1.5:
		return false
	var p = m.progress
	match step:
		0:
			for i in 35:
				p.level_stars[i] = 1
			p.hearts = 1
			p.hearts_t = int(Time.get_unix_time_from_system())
			# İlk dünya kalp harcamaz
			m._start_level(2)
			if m.state != 1 and not m.launching:
				_fail("1-3 başlamadı")
			step = 1
			t = 1.0
		1:
			if m.state == 1:
				m.death_cause = "cold"
				m.revived = true
				m.temp = 0.0
				step = 2
				t = 1.0
		2:
			if m.state == 2 and m.dead_time > 0.3:
				if m.awaiting_revive:
					m._finalize_run()
				if p.hearts != 1:
					_fail("1. dünyada kalp gitti: %d" % p.hearts)
				m._enter_ready()
				m._start_level(7)
				step = 3
				t = 1.0
		3:
			if m.state == 1:
				m.death_cause = "cold"
				m.revived = true
				m.temp = 0.0
				step = 4
				t = 1.0
		4:
			if m.state == 2 and m.dead_time > 0.3:
				if m.awaiting_revive:
					m._finalize_run()
				if p.hearts != 0:
					_fail("2-3'te sönünce kalp gitmedi: %d" % p.hearts)
				m._enter_ready()
				m._start_level(7)
				if m.state != 0 or not m.hearts_box.visible:
					_fail("kalp yokken bölüm başladı ya da kutu açılmadı")
				# Reklam ödülü: +1 kalp, bölüm başlar
				m._on_ad_finished("heart", true)
				step = 5
				t = 1.0
		5:
			if m.hearts_box.visible:
				_fail("reklamdan sonra kutu kapanmadı")
			if m.state != 1 and not m.launching:
				_fail("reklamdan sonra bölüm başlamadı")
			# Zamanla dolum: 2 kalp süresi geçmiş gibi
			p.hearts = 0
			p.hearts_t = int(Time.get_unix_time_from_system()) - p.HEART_SEC * 2 - 5
			if p.hearts_now() != 2:
				_fail("zamanla dolum yanlış: %d" % p.hearts)
			p.hearts_t = int(Time.get_unix_time_from_system()) - p.HEART_SEC * 50
			if p.hearts_now() != p.HEART_MAX:
				_fail("dolum en fazlayı aştı: %d" % p.hearts)
			print("KALP PASS" if ok else "KALP FAIL")
			quit()
	if t > 60.0:
		_fail("zaman aşımı step=%d" % step)
		print("KALP FAIL")
		quit()
	return false
