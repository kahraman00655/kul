extends SceneTree
## Kalp testi (1.97 kalp girişte): ilk iki dünya ücretsiz, 3. dünyada bölüme girmek 1 kalp (sönmek almaz), kalp yoksa bölüm başlamaz,
## kutu açılır; reklamla kalp gelince bölüm başlar; zamanla kalp dolar.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/kalp_test.gd  → "KALP PASS" / "KALP FAIL"

var m
var t := 0.0
var step := 0
var ok := true
var trial := 0
const TRIALS := [[2, 20.0, 1], [9, 20.0, 1], [13, 20.0, 1], [14, 20.0, 0]]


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
			p.heart_ads = 0   # 2.01: reklamla kalp günde 5; testin tekrarları sınırı doldurmasın
			p.heart_ad_day = p._day_key()
			trial = 0
			step = 10
		10:
			# Denemeler: [bölüm, deneme süresi, beklenen kalp]: ilk iki dünya bedava, 3. dünyada
			# haritadan girmek 1 kalp; sönmek ayrıca kalp almaz
			if trial >= TRIALS.size():
				m._enter_ready()
				m._start_level(14)
				if m.state != 0 or not m.hearts_box.visible:
					_fail("kalp yokken bölüm başladı ya da kutu açılmadı")
				# Reklam ödülü: +1 kalp, bölüm başlar
				m._on_ad_finished("heart", true)
				step = 5
				t = 1.0
			else:
				m._enter_ready()
				m._start_level(int(TRIALS[trial][0]))
				if m.state != 1 and not m.launching:
					_fail("bölüm %d başlamadı" % int(TRIALS[trial][0]))
				step = 11
				t = 1.0
		11:
			if m.state == 1:
				m.level_try_t = float(TRIALS[trial][1])
				m.death_cause = "cold"
				m.revived = true
				m.temp = 0.0
				step = 12
				t = 1.0
		12:
			if m.state == 2 and m.dead_time > 0.3:
				if m.awaiting_revive:
					m._finalize_run()
				if p.hearts != int(TRIALS[trial][2]):
					_fail("deneme %s sonrası kalp %d" % [str(TRIALS[trial]), p.hearts])
				trial += 1
				step = 10
		5:
			if m.hearts_box.visible:
				_fail("reklamdan sonra kutu kapanmadı")
			if m.state != 1 and not m.launching:
				_fail("reklamdan sonra bölüm başlamadı")
			if p.hearts != 0:
				_fail("reklam kalbiyle girilen bölüm kalbi harcamadı: %d" % p.hearts)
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
