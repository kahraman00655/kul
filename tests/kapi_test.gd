extends SceneTree
## Kapı ve güneş parçası testi: parça toplanınca sayılır, patlama efekti bitince silinir;
## bitiş kapısı ekrana girer, alev yaklaşınca parlar, içinden geçince completed bir kez yayılır,
## bölüm biter ve kapı efekt sonunda kendini siler. Yeni sesler (shard, gate) üretilmiş olmalı.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/kapi_test.gd  → "KAPI PASS" / "KAPI FAIL"

var m
var phase := 0
var t := 0.0
var ok := true
var gate: Node2D = null
var completed_n := 0
var near_max := 0.0
var seen := false
var shards0 := 0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("KAPI FAIL: ", msg)


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				for id in ["shard", "gate"]:
					if not m.sfx._streams.has(id):
						_fail("ses yok: " + id)
				# Tek başına kapı: enter() yalnızca ilk çağrıda true döner
				var g: Node2D = m.FinishScript.new()
				var cnt := [0]
				g.completed.connect(func() -> void: cnt[0] += 1)
				root.add_child(g)
				if not g.enter() or g.enter() or cnt[0] != 1:
					_fail("enter() tek seferlik değil")
				g.queue_free()
				m.progress.life["runs"] = 10
				m.progress.tutorial_done = true
				m.progress.hearts = m.progress.HEART_MAX
				m.autoplay = true
				m._start_level(0)
				phase = 1
				t = 0.0
		1:
			m.temp = maxf(m.temp, 70.0)
			if t > 2.0:
				# Alevin önüne bir güneş parçası koy
				shards0 = m.level_shards
				m.segments.add_shard(m.fire.position + Vector2(10, 0))
				phase = 2
				t = 0.0
		2:
			m.temp = maxf(m.temp, 70.0)
			if t > 0.1 and phase == 2:
				if m.level_shards != shards0 + 1:
					_fail("güneş parçası sayılmadı")
				phase = 3
				t = 0.0
		3:
			m.temp = maxf(m.temp, 70.0)
			if t > 0.9:
				for sh in m.segments.shards:
					if sh["got"]:
						_fail("toplanan parça efekt sonunda silinmedi")
				# Bölüm sonuna yaklaştır: kapı ekrana girsin
				m.boss_t = 0.0
				m.meters = m.start_m + m.level_len - 16.0
				phase = 4
				t = 0.0
		4:
			m.temp = maxf(m.temp, 70.0)
			m.boss_t = 0.0
			if m.finish_gate != null:
				if not seen:
					seen = true
					gate = m.finish_gate
					gate.completed.connect(func() -> void: completed_n += 1)
				near_max = maxf(near_max, gate.near)
			if m.state != m.State.PLAYING and m.level_adv_t > 0.0:
				phase = 5
				t = 0.0
			elif t > 20.0:
				_fail("bölüm bitmedi")
				phase = 5
		5:
			if t > 1.4:
				if not seen:
					_fail("kapı hiç görünmedi")
				else:
					if completed_n != 1:
						_fail("completed %d kez yayıldı" % completed_n)
					if near_max < 0.9:
						_fail("yaklaşınca parlama yok (near %.2f)" % near_max)
					if is_instance_valid(gate):
						_fail("kapı giriş efektinden sonra silinmedi")
				if int(m.progress.level_stars[0]) & 1 == 0:
					_fail("bölüm tamamlanmış sayılmadı")
				print("KAPI near=%.2f completed=%d" % [near_max, completed_n])
				print("KAPI PASS" if ok else "KAPI FAIL")
				quit(0 if ok else 1)
				phase = 6
	return false
