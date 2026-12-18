extends SceneTree
## Şerit koşusu testi: şerit değiştirme, buz çarpması (can gider), kütüğü atılarak yakma,
## her engel sırasında geçilebilir boş şerit olması, üç çarpmada sönme.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/serit_test.gd  → "SERIT PASS" / "SERIT FAIL"

const LS := preload("res://scripts/lane_obj.gd")

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("SERIT FAIL: ", msg)


func _steps(n: int) -> void:
	for i in n:
		m._update_play(1.0 / 60.0)


func _clear() -> void:
	for o in m.lane_objs:
		o.free()
	m.lane_objs.clear()
	m.lane_dist = 1.0e9
	m.gate_iframe = 0.0
	m.dash_t = 0.0


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				m.progress.life["runs"] = 10
				m.progress.tutorial_done = true
				m.autoplay = true
				m._start_level(0)
				m.autoplay = false
				phase = 1
		1:
			if not m.LANE_RUN:
				# Şerit koşusu kapalı (1.77'de eski oynanışa dönüldü): test atlanır
				print("SERIT PASS (şerit koşusu kapalı)")
				quit(0)
				phase = 2
				return false
			if not m.lane_mode:
				_fail("macera bölümü şerit koşusunda başlamadı")
			m.run_intro_t = 0.0
			_clear()
			_steps(2)
			if absf(m.temp - m.temp_max) > 0.01:
				_fail("can dolu başlamadı (%.1f/%.1f)" % [m.temp, m.temp_max])
			# Şerit değiştirme
			m._lane_move(-1)
			_steps(12)
			if m.lane != 0 or absf(m.fire.position.y - m.lane_y[0]) > 1.0:
				_fail("yukarı şeride geçmedi (y=%.0f)" % m.fire.position.y)
			m._lane_move(-1)
			if m.lane != 0:
				_fail("en üstten daha yukarı çıktı")
			m._lane_move(1)
			_steps(12)
			# Buz: aynı şeritte çarpar, can gider; zaman geçince ısı düşmez
			_clear()
			var t0: float = m.temp
			m._add_lane_obj(LS.Kind.ICE, m.lane, m.fire.position.x + 120.0)
			_steps(30)
			print("SERIT buz: %.1f -> %.1f neden=%s" % [t0, m.temp, m.last_hit])
			if t0 - m.temp < m.LANE_HIT - 1.0:
				_fail("buza çarpınca can gitmedi")
			# Başka şeritteki buz dokunmaz
			_clear()
			t0 = m.temp
			m._add_lane_obj(LS.Kind.ICE, (m.lane + 1) % 3, m.fire.position.x + 120.0)
			_steps(40)
			if m.temp < t0 - 0.5:
				_fail("başka şeritteki engel vurdu / ısı kendiliğinden düştü")
			# Kütük: atılınca yanar, puan verir
			_clear()
			var b0: int = m.bonus
			t0 = m.temp
			m._add_lane_obj(LS.Kind.LOG, m.lane, m.fire.position.x + 70.0)
			var lg = m.lane_objs[0]
			m.dash_cd = 0.0
			m._dash()
			_steps(10)
			print("SERIT kütük yandı=%s bonus+%d" % [lg.burnt, m.bonus - b0])
			if not lg.burnt or m.bonus - b0 < 20 or m.temp < t0 - 0.5:
				_fail("atılınca kütük yanmadı ya da can gitti")
			# Sıra üretimi: her sırada boş şerit var ve bir öncekine komşu
			_clear()
			var prev: int = m.lane_free
			var bad := 0
			for i in 300:
				for o in m.lane_objs:
					o.free()
				m.lane_objs.clear()
				m._lane_spawn_row()
				var blocked := [false, false, false]
				var logs := 0
				for o in m.lane_objs:
					blocked[o.lane] = true
					if o.kind == LS.Kind.LOG:
						logs += 1
				if logs < 3:
					if blocked[m.lane_free] or absi(m.lane_free - prev) > 1:
						bad += 1
				prev = m.lane_free
			print("SERIT 300 sıra, geçilemeyen=%d" % bad)
			if bad > 0:
				_fail("geçilemeyen engel sırası üretildi (%d)" % bad)
			_clear()
			# Üç çarpma = sönme
			m.temp = m.temp_max
			for i in 3:
				m.gate_iframe = 0.0
				m._add_lane_obj(LS.Kind.ICE, m.lane, m.fire.position.x + 60.0)
				_steps(20)
				if m.state != m.State.PLAYING:
					break
			print("SERIT üç çarpma sonrası durum=%d neden=%s" % [m.state, m.death_cause])
			if m.state == m.State.PLAYING or m.death_cause != "lane":
				_fail("üç çarpmada sönmedi")
			print("SERIT PASS" if ok else "SERIT FAIL")
			quit(0 if ok else 1)
			phase = 2
	return false
