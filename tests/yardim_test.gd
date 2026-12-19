extends SceneTree
## Yardım eli ve yakın kayıp testi: aynı bölümde art arda sönünce yardım seviyesi artar (ısı kaybı ve
## geçit boşluğu yumuşar), sonuç ekranında bölüm yüzdesi görünür, ısı kritikken bir kez "son kıvılcım"
## odunu gelir, bölüm bitince sayaç sıfırlanır; değerler kayıttan geri gelir.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/yardim_test.gd  → "YARDIM PASS" / "YARDIM FAIL"

var m
var phase := 0
var t := 0.0
var ok := true
var woods0 := 0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("YARDIM FAIL: ", msg)


func _begin(g: int) -> void:
	m.progress.hearts = m.progress.HEART_MAX
	m._enter_ready()
	m.autoplay = false
	m._start_level(g)


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				var p = m.progress
				p.life["runs"] = 10
				p.tutorial_done = true
				p.level_fails[0] = 0
				p.level_pct[0] = 0
				if p.assist_level(0) != 0:
					_fail("sönmeden yardım var")
				p.record_level_fail(0, 40)
				p.record_level_fail(0, 62)
				if p.assist_level(0) != 1 or int(p.level_pct[0]) != 62:
					_fail("2 sönmede hafif yardım/yüzde yok")
				p.record_level_fail(0, 30)
				p.record_level_fail(0, 10)
				if p.assist_level(0) != 2 or int(p.level_pct[0]) != 62:
					_fail("4 sönmede güçlü yardım yok ya da en iyi yüzde düştü")
				p.save()
				p.level_fails[0] = 0
				p.load_data()
				if p.assist_level(0) != 2:
					_fail("yardım sayacı kayıttan geri gelmedi")
				_begin(0)
				phase = 1
				t = 0.0
		1:
			if m.state == m.State.PLAYING and t > 1.5:
				if m.level_assist != 2:
					_fail("bölüm güçlü yardımla başlamadı")
				if absf(m._assist_decay() - 0.8) > 0.001 or absf(m._assist_gap() - 1.16) > 0.001:
					_fail("yardım çarpanları yanlış")
				# Isı kritik: son kıvılcım odunu gelmeli (bir kez)
				m.meters = m.start_m + 40.0
				woods0 = m.woods.size()
				m.temp = m.temp_max * 0.1
				phase = 2
				t = 0.0
		2:
			if t > 0.1:
				if not m.rescue_used or m.woods.size() <= woods0:
					_fail("son kıvılcım odunu gelmedi")
				var n: int = m.woods.size()
				m.temp = m.temp_max * 0.1
				m._update_rescue()
				if m.woods.size() != n:
					_fail("son kıvılcım ikinci kez geldi")
				# Bölümün ortasında sön
				m.meters = m.start_m + m.level_len * 0.8
				m.temp = 0.0
				phase = 3
				t = 0.0
		3:
			if m.awaiting_revive:
				m._finalize_run()
			if t > 3.0:
				if m.last_pct < 75 or m.last_pct > 85:
					_fail("son yüzde yanlış: %d" % m.last_pct)
				if not str(m.res_extra.text).contains("80"):
					_fail("sonuç ekranında yüzde yok: " + str(m.res_extra.text))
				if int(m.progress.level_fails[0]) != 5:
					_fail("sönme sayılmadı: %d" % int(m.progress.level_fails[0]))
				# Bölümü bitir: sayaç sıfırlanmalı
				_begin(0)
				phase = 4
				t = 0.0
		4:
			if m.state == m.State.PLAYING and t > 1.0:
				m.temp = m.temp_max
				m.boss_t = 0.0
				m.meters = m.start_m + m.level_len + 1.0
				phase = 5
				t = 0.0
		5:
			m.temp = m.temp_max
			if m.state != m.State.PLAYING or t > 5.0:
				if int(m.progress.level_fails[0]) != 0 or m.progress.assist_level(0) != 0:
					_fail("bölüm bitince yardım sayacı sıfırlanmadı")
				print("YARDIM PASS" if ok else "YARDIM FAIL")
				quit(0 if ok else 1)
				phase = 6
	return false
