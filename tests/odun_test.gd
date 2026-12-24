extends SceneTree
## Odun takılması testi (2.02): mıknatıs, alev seli, ALEV kademesi, Kıvılcım getirmesi, atılım/hızlanma,
## Alev Koşusu ve düşük FPS (time_scale ile 24-30 FPS benzetimi) altında çekilen her yakıt 0,6 sn içinde
## alınmalı; hiçbir yakıt alevin ~260 px yakınında kayma hızıyla uzaklaşmadan 1 sn'den fazla asılı kalmamalı.
## Bütün 7 dünyadan bir bölüm otomatik oynatılır ve takılma dedektörü çalışır.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/odun_test.gd  → "ODUN PASS" / "ODUN FAIL"

const P := preload("res://scripts/progress.gd")
const WD := preload("res://scripts/wood.gd")

## [ad, durum, x farkı, y farkı, yakıt, time_scale]
const CASES := [
	["mıknatıs arkada", "magnet", -150.0, 0.0, WD.Fuel.NORMAL, 1.0],
	["mıknatıs arkada 24fps", "magnet", -220.0, 40.0, WD.Fuel.DRY, 2.5],
	["alev seli arkada 24fps", "fever", -200.0, -60.0, WD.Fuel.NORMAL, 2.5],
	["kıvılcım getirir 24fps", "buddy", -140.0, 50.0, WD.Fuel.DRY, 2.5],
	["kıvılcım önde", "buddy", 260.0, -80.0, WD.Fuel.NORMAL, 1.0],
	["ALEV kademesi", "alev", 110.0, 30.0, WD.Fuel.NORMAL, 2.0],
	["mıknatıs + atılım", "boost", -180.0, 0.0, WD.Fuel.DRY, 2.0],
	["Alev Koşusu", "blaze", -160.0, 30.0, WD.Fuel.NORMAL, 2.0],
	["ateşböceği", "magnet", -120.0, -40.0, WD.Fuel.FIREFLY, 2.5],
	["kozalak", "magnet", -100.0, 60.0, WD.Fuel.CONE, 2.5],
	["yaprak", "fever", 160.0, -90.0, WD.Fuel.LEAF, 2.5],
	["çakmaktaşı", "magnet", 140.0, 0.0, WD.Fuel.FLINT, 1.0],
	["yağ", "magnet", -150.0, 0.0, WD.Fuel.OIL, 2.5],
]
const MODES := ["none", "magnet", "fever", "alev", "boost", "buddy", "blaze"]
const PLAY_LEVELS := [2, 10, 18, 25, 33, 41, 47]
const LEVEL_T := 14.0

var m
var t := 0.0
var step := 0
var ok := true
var backup := PackedByteArray()
var had_save := false
var ci := 0
var cw: Node2D = null
var ct := 0.0
var worst := 0.0
var li := 0
var lt := 0.0
var mode_i := 0
var trk := {}
var last_m := -1.0
var stuck := 0
var fake: Node2D = null
var fake_t := 0.0
var fake_found := false


func _initialize() -> void:
	had_save = FileAccess.file_exists(P.SAVE_PATH)
	if had_save:
		backup = FileAccess.get_file_as_bytes(P.SAVE_PATH)
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _restore() -> void:
	Engine.time_scale = 1.0
	if had_save:
		var f := FileAccess.open(P.SAVE_PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()


func _fail(msg: String) -> void:
	ok = false
	print("ODUN FAIL: ", msg)


func _finish() -> void:
	_restore()
	print("odun: en uzun çekim %.2f sn, takılı=%d" % [worst, stuck])
	print("ODUN PASS" if ok else "ODUN FAIL")
	quit()


func _calm() -> void:
	m.run_intro_t = 0.0
	m.paused = false
	for h in m.hazards:
		h.queue_free()
	m.hazards.clear()
	for o in m.obstacles:
		o.queue_free()
	m.obstacles.clear()
	m.boss_t = 0.0
	m.temp = maxf(m.temp, m.temp_max * 0.6)


func _clear_state() -> void:
	m.pw_time["magnet"] = 0.0
	m.fever_t = 0.0
	m.boost_t = 0.0
	m.lb_t = 0.0
	m.blaze_on = false
	m.temp = m.temp_max * 0.6


func _apply(mode: String, w: Node2D) -> void:
	match mode:
		"magnet":
			m.pw_time["magnet"] = maxf(float(m.pw_time["magnet"]), 0.5)
		"fever":
			m.fever_t = maxf(m.fever_t, 0.5)
		"alev":
			m.temp = m.temp_max
		"boost":
			m.boost_t = maxf(m.boost_t, 0.4)
			m.pw_time["magnet"] = maxf(float(m.pw_time["magnet"]), 0.5)
		"buddy":
			if w != null and is_instance_valid(w) and w.position.x > m.fire.position.x - 300.0:
				w.set_meta("buddy", true)
		"blaze":
			m.lb_t = maxf(m.lb_t, 0.5)
			m.pw_time["magnet"] = maxf(float(m.pw_time["magnet"]), 0.5)


## Takılma dedektörü: alevin 260 px yakınında 1 sn'den uzun kalıp kayma hızının yarısıyla bile
## uzaklaşmayan yakıt "takılı" sayılır (çakmaktaşının bilerek sıçradığı an hariç)
func _detect(d: float) -> void:
	var sc: float = (m.meters - last_m) * m.PX_PER_METER if last_m >= 0.0 and m.meters >= last_m else 0.0
	last_m = m.meters
	var seen := {}
	for w in m.woods:
		if not is_instance_valid(w):
			continue
		var id: int = w.get_instance_id()
		seen[id] = true
		worst = maxf(worst, w.pull_t)
		if w.pull_t > 0.6:
			_fail("çekilen yakıt %.2f sn'dir alınmadı (yakıt %d)" % [w.pull_t, w.fuel])
		var dist: float = w.position.distance_to(m.fire.position)
		if dist > 260.0 or w.kick != Vector2.ZERO or w.hit_cd > 0.0:
			trk.erase(id)
			continue
		if not trk.has(id):
			trk[id] = {"t": 0.0, "x": w.position.x, "s": 0.0, "rep": false}
		var r: Dictionary = trk[id]
		r["t"] += d
		r["s"] += sc
		if r["t"] > 1.0 and w.position.x - float(r["x"]) > -0.5 * float(r["s"]) and not r["rep"]:
			r["rep"] = true
			if w == fake:
				fake_found = true
				continue
			stuck += 1
			_fail("takılı yakıt: bölüm %d durum %s yakıt %d mesafe %d" % [m.level_g, MODES[mode_i], w.fuel, int(dist)])
	for id in trk.keys():
		if not seen.has(id):
			trk.erase(id)


func _process(delta: float) -> bool:
	t += delta
	if t < 1.5:
		return false
	var p = m.progress
	match step:
		0:
			for i in p.level_stars.size():
				p.level_stars[i] = maxi(int(p.level_stars[i]), 1)
			m._enter_ready()
			m._start_level(3)
			m.autoplay = true
			step = 1
		1:
			# Tek tek çekim durumları: yakıt 0,6 sn içinde alınmalı
			if m.state != 1:
				return false
			m.autoplay = true
			_calm()
			if cw == null:
				if ci >= CASES.size():
					Engine.time_scale = 1.0
					_clear_state()
					step = 2
					return false
				var c: Array = CASES[ci]
				_clear_state()
				for w in m.woods:
					w.queue_free()
				m.woods.clear()
				Engine.time_scale = float(c[5])
				var pos: Vector2 = m.fire.position + Vector2(float(c[2]), float(c[3]))
				pos.y = clampf(pos.y, 240.0, m.ground_y - 120.0)
				m._add_wood(pos.x, pos.y, int(c[4]))
				cw = m.woods[m.woods.size() - 1]
				cw.position = pos
				_apply(str(c[1]), cw)
				ct = 0.0
				return false
			var c2: Array = CASES[ci]
			_apply(str(c2[1]), cw)
			ct += delta
			_detect(delta)
			if not m.woods.has(cw):
				worst = maxf(worst, ct)
				if ct > 0.6:
					_fail("%s: %.2f sn'de alındı (>0,6)" % [c2[0], ct])
				cw = null
				ci += 1
			elif ct > 0.6:
				_fail("%s: 0,6 sn'de alınmadı (mesafe %d)" % [c2[0], int(cw.position.distance_to(m.fire.position))])
				cw = null
				ci += 1
		2:
			# Bırakma: mıknatıs biterse çekim durur, yakıt geride kayar (asılı kalmaz)
			if m.state != 1:
				return false
			_calm()
			for w in m.woods:
				w.queue_free()
			m.woods.clear()
			var pos: Vector2 = m.fire.position + Vector2(-260.0, 0.0)
			m._add_wood(pos.x, pos.y, WD.Fuel.NORMAL)
			cw = m.woods[m.woods.size() - 1]
			cw.position = pos
			m.pw_time["magnet"] = 0.05
			ct = 0.0
			step = 3
		3:
			ct += delta
			_calm()
			if is_instance_valid(cw) and m.woods.has(cw) and ct > 0.2:
				if cw.pull_t > 0.0 or cw.pulled:
					_fail("mıknatıs bitince çekim sürüyor")
			if ct > 0.5:
				cw = null
				# Dedektörün kendisi: alevin yanında zorla tutulan sahte odun yakalanmalı
				m._add_wood(m.fire.position.x - 120.0, m.fire.position.y, WD.Fuel.WET)
				fake = m.woods[m.woods.size() - 1]
				fake_t = 0.0
				trk.clear()
				last_m = -1.0
				step = 4
		4:
			fake_t += delta
			_calm()
			if is_instance_valid(fake) and m.woods.has(fake):
				fake.position = m.fire.position + Vector2(-120.0, 0.0)
			_detect(delta)
			if fake_t > 1.4:
				if not fake_found:
					_fail("dedektör sahte takılmayı bulamadı")
				if is_instance_valid(fake):
					m.woods.erase(fake)
					fake.queue_free()
				fake = null
				trk.clear()
				last_m = -1.0
				li = 0
				step = 5
		5:
			# 7 dünyada otomatik oyun, dönen güç durumları, düşük FPS benzetimi
			var g: int = PLAY_LEVELS[li]
			m._enter_ready()
			m.pending_level = g
			m._start()
			m.autoplay = true
			Engine.time_scale = 2.0 if li % 2 == 0 else 1.0
			lt = 0.0
			trk.clear()
			last_m = -1.0
			step = 6
		6:
			if m.state != 1:
				if m.state == 2 and m.dead_time > 0.5:
					lt = LEVEL_T + 1.0
				elif m.state == 3:
					m.finale._finish()
			else:
				m.autoplay = true
				m.temp = maxf(m.temp, 60.0)
				lt += delta
				mode_i = int(lt / 2.0) % MODES.size()
				var near: Node2D = null
				for w in m.woods:
					if w.position.x > m.fire.position.x and w.position.x < m.fire.position.x + 300.0:
						near = w
				_apply(MODES[mode_i], near)
				_detect(delta)
			if lt > LEVEL_T:
				li += 1
				if li >= PLAY_LEVELS.size():
					_finish()
					return false
				step = 5
	if t > 140.0:
		_fail("zaman aşımı step=%d ci=%d li=%d" % [step, ci, li])
		_finish()
	return false
