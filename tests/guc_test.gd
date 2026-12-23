extends SceneTree
## Isı = güç testi: kademe çarpanları, alev atılımı (bedel/süre/hız, %25 altı yok), yumuşak engeli parçalama,
## taşan ısı, bayrak kapalıyken eski atılma (5°).
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/guc_test.gd  → "GUC PASS" / "GUC FAIL"

const P := preload("res://scripts/progress.gd")
const HZ := preload("res://scripts/hazard.gd")
const WD := preload("res://scripts/wood.gd")
var m
var t := 0.0
var step := 0
var ok := true
var backup := PackedByteArray()
var had_save := false
var moth: Node2D
var wait := 0
var temp0 := 0.0


func _initialize() -> void:
	had_save = FileAccess.file_exists(P.SAVE_PATH)
	if had_save:
		backup = FileAccess.get_file_as_bytes(P.SAVE_PATH)
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("GUC FAIL: ", msg)


func _near(a: float, b: float, eps := 0.01) -> bool:
	return absf(a - b) <= eps


func _no_mods() -> bool:
	return m.CompanionScript.val_if(m.companion.kind, m.comp_lv, "dash") <= 0.0 and m.skin != 3


func _restore() -> void:
	if had_save:
		var f := FileAccess.open(P.SAVE_PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()


func _calm() -> void:
	# Testi bozacak her şeyi uzaklaştır
	m.autoplay = false
	m.run_intro_t = 0.0
	m.paused = false
	for h in m.hazards:
		h.queue_free()
	m.hazards.clear()
	for o in m.obstacles:
		o.queue_free()
	m.obstacles.clear()
	for w in m.woods:
		w.queue_free()
	m.woods.clear()
	m.segments.pillars.clear()
	m.fire.position = Vector2(m.fire_home_x, m.view.y * 0.45)
	m.vel = Vector2.ZERO


func _test_tiers() -> void:
	var mx: float = m.temp_max
	if not m.HEAT_POWER or not m.heat_power:
		_fail("HEAT_POWER kapalı")
	m.temp = mx * 0.85
	if m.power_tier() != 3 or not _near(m.score_mult(), 3.0):
		_fail("%%85 ısıda kademe 3/x3 değil: %d x%.1f" % [m.power_tier(), m.score_mult()])
	m.temp = mx * 0.55
	if m.power_tier() != 2 or not _near(m.score_mult(), 2.0):
		_fail("%%55 ısıda kademe 2/x2 değil: %d" % m.power_tier())
	m.temp = mx * 0.3
	if m.power_tier() != 1 or not _near(m.score_mult(), 1.0):
		_fail("%%30 ısıda kademe 1/x1 değil: %d" % m.power_tier())
	if not _near(m.POWER_DECAY, 0.6, 0.11):
		_fail("soğuma çarpanı beklenmedik: %.2f" % m.POWER_DECAY)
	# Mesafe puanı çarpanı: x3 kademede 10 m = 30 puan
	m.temp = mx * 0.85
	var s0: int = m._score()
	var pp0: float = m.power_pts
	var met0: float = m.meters
	m._scroll(1.0, 10.0 * m.PX_PER_METER)
	var dm: float = m.meters - met0
	if not _near(m.power_pts - pp0, dm * 2.0, 0.05):
		_fail("x3 kademe mesafe eki yanlış: %.2f / %.2f m" % [m.power_pts - pp0, dm])
	if m._score() - s0 < 29:
		_fail("10 m x3 skoru 30 etmedi: %d" % (m._score() - s0))


func _test_boost() -> void:
	var mx: float = m.temp_max
	# %25 altında atılım yok
	m.dash_cd = 0.0
	m.boost_t = 0.0
	m.temp = mx * 0.24
	if m._boost() or m.boost_t > 0.0 or not _near(m.temp, mx * 0.24):
		_fail("%25 altında atılım yapıldı")
	m.temp = mx * 0.9
	var before: float = m.temp
	var cost: float = m.boost_cost()
	if _no_mods() and not _near(cost, mx * 0.18, 0.05):
		_fail("atılım bedeli %%18 değil: %.2f" % cost)
	m._dash()   # sağa kaydırma aynı yola gider
	if not _near(m.boost_t, 1.3):
		_fail("atılım süresi 1,3 değil: %.2f" % m.boost_t)
	if not _near(before - m.temp, cost, 0.05):
		_fail("atılım bedeli düşülmedi: %.2f" % (before - m.temp))
	if not _near(m._boost_k(), 1.6):
		_fail("atılım hızı x1,6 değil: %.2f" % m._boost_k())
	if m.dash_t <= 0.0:
		_fail("atılımda kısa koruma yok")
	if not _near(m.score_mult(), float(m.power_tier()) * 2.0):
		_fail("atılımda puan x2 değil: %.1f" % m.score_mult())
	if m._boost():
		_fail("atılım sürerken ikinci atılım yapıldı")


func _process(_delta: float) -> bool:
	t += _delta
	if t < 1.5:
		return false
	var p = m.progress
	match step:
		0:
			for i in p.level_stars.size():
				p.level_stars[i] = 1 if i < 7 else 0
			m._enter_ready()
			m._start_level(3)
			step = 1
		1:
			if m.state == 1:
				_calm()
				_test_tiers()
				_calm()
				_test_boost()
				# Yumuşak engel: güve alevin üstünde, atılım sürüyor
				moth = HZ.new()
				m.hazard_layer.add_child(moth)
				moth.setup_moth(m.fire.position.y)
				moth.position = m.fire.position
				m.hazards.append(moth)
				temp0 = m.temp
				m.dash_t = 0.0   # koruma değil, parçalama denensin
				wait = 0
				step = 2
		2:
			wait += 1
			if is_instance_valid(moth) and m.hazards.has(moth):
				moth.position = m.fire.position
			if wait >= 4:
				if is_instance_valid(moth) and m.hazards.has(moth):
					_fail("atılımda güve parçalanmadı")
				if int(m.stats.get("smash", 0)) < 1:
					_fail("parçalama sayılmadı")
				if m.temp < temp0 - 3.0:
					_fail("parçalarken ısı kaybedildi: %.1f -> %.1f" % [temp0, m.temp])
				# Taşan ısı: dolu ısıda odun ısı vermez
				_calm()
				m.boost_t = 0.0
				m.dash_t = 0.0
				m.temp = m.temp_max
				m.combo_timer = 0.0
				m._add_wood(m.fire.position.x, m.fire.position.y, WD.Fuel.NORMAL)
				temp0 = m.temp
				wait = 0
				step = 3
		3:
			wait += 1
			if wait >= 3:
				if int(m.stats.get("overflow", 0)) < 1:
					_fail("taşan ısı sayılmadı")
				if m.temp > temp0 + 0.01:
					_fail("taşan ısıda odun ısı verdi")
				# Bayrak kapalı: eski atılma (5° bedel, hız atılımı yok)
				_calm()
				m.heat_power = false
				m.boost_t = 0.0
				m.dash_cd = 0.0
				m.dash_t = 0.0
				m.temp = 80.0
				var dc: float = m._dash_cost()
				m._dash()
				if _no_mods() and not _near(dc, 5.0):
					_fail("eski atılma bedeli 5 değil: %.1f" % dc)
				if not _near(80.0 - m.temp, dc, 0.01):
					_fail("eski atılma bedeli düşülmedi: %.2f" % (80.0 - m.temp))
				if m.boost_t > 0.0 or m.power_tier() != 0 or not _near(m.score_mult(), 1.0):
					_fail("bayrak kapalıyken atılım/kademe çalıştı")
				if not _near(m.dash_t, 0.3, 0.2):
					_fail("eski atılma koruması yok: %.2f" % m.dash_t)
				m.heat_power = true
				m._enter_ready()
				_restore()
				print("GUC PASS" if ok else "GUC FAIL")
				quit()
	if t > 60.0:
		_fail("zaman aşımı step=%d" % step)
		_restore()
		print("GUC FAIL")
		quit()
	return false
