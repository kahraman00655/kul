extends SceneTree
## Aşama 6 otomatik testi (CI): oyun hissi. Vuruş donması ve rekor ağır çekimi kendiliğinden biter,
## parlama ve kamera yakınlaşması söner, hız çizgileri atılımda açılır.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/asama6_test.gd
## Çıktıda "ASAMA6 PASS" ya da "ASAMA6 FAIL" yazar.

var m
var phase := 0
var frames := 0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		ok = false
		print("ASAMA6 FAIL: ", msg)


func _keep_alive() -> void:
	m.temp = 80.0
	m.fire.position.y = 600.0
	m.vel.y = 0.0


func _process(_delta: float) -> bool:
	frames += 1
	match phase:
		0:
			if frames < 30:
				return false
			m.progress.life["runs"] = 10
			m._start()
			m.newbie_bounce = 0
			m.spirit_at = -1.0
			_keep_alive()
			m._hitstop(0.07)
			_check(is_equal_approx(Engine.time_scale, 0.05), "vuruş donması başlamadı")
			phase = 1
			frames = 0
		1:
			_keep_alive()
			if frames < 30:
				return false
			_check(is_equal_approx(Engine.time_scale, 1.0), "vuruş donması bitmedi")
			m._record_moment()
			_check(is_equal_approx(Engine.time_scale, 0.35), "rekor ağır çekimi başlamadı")
			_check(m.zoom_kick > 0.0 and m.juice._flash > 0.0 and m.juice._gold > 0.0, "rekor parlaması ya da yakınlaşma yok")
			phase = 2
			frames = 0
		2:
			_keep_alive()
			if frames < 70:
				return false
			_check(is_equal_approx(Engine.time_scale, 1.0), "rekor ağır çekimi bitmedi")
			# Atılımda hız çizgileri
			m.dash_cd = 0.0
			m._dash()
			phase = 3
			frames = 0
		3:
			_keep_alive()
			if frames < 12:
				return false
			_check(m.juice.speed_k > 0.3, "atılımda hız çizgileri açılmadı")
			phase = 4
			frames = 0
		4:
			_keep_alive()
			if frames < 600:
				return false
			_check(m.zoom_kick == 0.0 and m.juice._flash == 0.0, "parlama ya da yakınlaşma sönmedi")
			_check(m.world.scale.is_equal_approx(Vector2.ONE), "kamera ölçeği geri dönmedi")
			print("ASAMA6 ", "PASS" if ok else "FAIL")
			quit(0 if ok else 1)
	return false
