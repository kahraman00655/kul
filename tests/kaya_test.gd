extends SceneTree
## Kaya geçidi testi: alev kayanın içinden geçememeli (önden çarpınca geri itilir, geçitte kenarda kayar).
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/kaya_test.gd  → "KAYA PASS" / "KAYA FAIL"

var m
var phase := 0
var t := 0.0
var ok := true
var worst := 0.0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("KAYA FAIL: ", msg)


## Alev kaya gövdesine ne kadar girdi (px cinsinden, 0 = girmedi)
func _depth(p: Dictionary) -> float:
	var fx: float = m.fire.position.x
	var fy: float = m.fire.position.y
	var top: float = p["gap_y"] - p["gap"] * 0.5
	var bot: float = p["gap_y"] + p["gap"] * 0.5
	var half: float = m.SegmentsScript.PILLAR_W * 0.5
	var dx := half - absf(fx - float(p["x"]))
	if dx <= 0.0:
		return 0.0
	var dy := maxf(top - fy, fy - bot)
	if dy <= 0.0:
		return 0.0
	return minf(dx, dy)


func _run_case(gap_off: float) -> void:
	m.segments.pillars.clear()
	m.hazards.clear()
	m.woods.clear()
	m.fire.position = Vector2(m.fire_home_x, m.view.y * 0.55)
	m.vel = Vector2.ZERO
	m.gate_iframe = 0.0
	m.segments.add_pillar(m.fire_home_x + 220.0, m.fire.position.y + gap_off, 230.0)
	var p: Dictionary = m.segments.pillars[0]
	for i in 240:
		m.temp = 90.0
		# Oyuncu dokunmadan aynı yükseklikte kalmaya çalışıyor (en kötü durum: kayaya doğru)
		m.vel.y = 0.0
		m._update_play(1.0 / 60.0)
		worst = maxf(worst, _depth(p))
		if m.segments.pillars.is_empty():
			break


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				m.progress.life["runs"] = 10
				m._start()
				m.newbie_bounce = 0
				m.gust_timer = 999.0
				phase = 1
		1:
			_run_case(-320.0)   # boşluk çok yukarıda: önden çarpar
			var front := worst
			worst = 0.0
			_run_case(-90.0)    # boşluk biraz yukarıda: geçitte tavana sürtünür
			var inside := worst
			print("KAYA front=%.1f inside=%.1f" % [front, inside])
			if front > 6.0:
				_fail("alev kayanın önünden içine girdi (%.1f px)" % front)
			if inside > 6.0:
				_fail("alev geçitte kayanın içine girdi (%.1f px)" % inside)
			print("KAYA PASS" if ok else "KAYA FAIL")
			quit(0 if ok else 1)
			phase = 2
	return false
