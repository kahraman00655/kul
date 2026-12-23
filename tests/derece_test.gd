extends SceneTree
## Bölüm derecesi testi: seg_grade() (görülen, temiz, darbe) için doğru dereceyi verir;
## bölüm bitince MÜKEMMEL +15 Kor, HARİKA +8 Kor, İYİ +0 verir, tek derece yazısı görünür,
## mükemmel bölümler stats["perfect_segs"] içinde sayılır ve kısa bir nefes (kuru odun) gelir.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/derece_test.gd  → "DERECE PASS" / "DERECE FAIL"

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("DERECE FAIL: ", msg)


## Bir bölümü verilen sonuçla bitirir, kazanılan Kor'u döndürür
func _end(kind: String, seen: int, good: int, hits: int) -> int:
	var k0: int = m.progress.kor
	m.seg_kind = kind
	m.seg_seen = seen
	m.seg_good = good
	m.seg_hits = hits
	m.seg_combo = 0   # KUSURSUZ/EFSANEVİ kademeleri derece2_test'te
	m._end_segment()
	if m.seg_kind != "":
		_fail("bölüm kapanmadı: " + kind)
	return int(m.progress.kor) - k0


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				var cases := [
					[5, 5, 0, 2], [5, 5, 1, 1], [10, 7, 0, 1], [10, 7, 1, 1], [10, 7, 2, 0],
					[10, 6, 0, 0], [3, 2, 0, 0], [0, 0, 0, 2], [0, 0, 1, 1], [0, 0, 3, 0],
				]
				for c in cases:
					var g: int = m.seg_grade(c[0], c[1], c[2])
					if g != int(c[3]):
						_fail("seg_grade(%d, %d, %d) = %d, beklenen %d" % [c[0], c[1], c[2], g, c[3]])
				m.progress.life["runs"] = 10
				m.progress.tutorial_done = true
				m.progress.hearts = m.progress.HEART_MAX
				m.autoplay = true
				m._start_level(0)
				phase = 1
				t = 0.0
		1:
			m.temp = maxf(m.temp, 70.0)
			if t > 1.5:
				if m.state != m.State.PLAYING:
					_fail("oyun başlamadı")
				# Darbe sayacı: _hurt bölüm darbesini sayar, yeni bölüm sıfırlar
				m.seg_hits = 0
				m._hurt("rock")
				if m.seg_hits != 1:
					_fail("_hurt bölüm darbesini saymadı")
				m.grade_streak = 0
				var ps0 := int(m.stats.get("perfect_segs", 0))
				var w0: int = m.woods.size()
				var kp := _end("rings", 6, 6, 0)
				if kp != 15:
					_fail("MÜKEMMEL +15 Kor vermedi (%d)" % kp)
				if int(m.stats.get("perfect_segs", 0)) != ps0 + 1:
					_fail("mükemmel bölüm sayılmadı")
				if m.woods.size() <= w0:
					_fail("mükemmel sonrası nefes odunu gelmedi")
				if m.grade_box == null or not m.grade_box.visible:
					_fail("derece yazısı görünmedi")
				elif m.grade_label.text.find(tr("MÜKEMMEL")) < 0:
					_fail("derece yazısı yanlış: " + m.grade_label.text)
				if m.grade_sub.text.find("15") < 0:
					_fail("Kor alt yazısı yok: " + m.grade_sub.text)
				var kh := _end("gates", 10, 8, 1)
				if kh != 8:
					_fail("HARİKA +8 Kor vermedi (%d)" % kh)
				var ki := _end("storm", 0, 0, 4)
				if ki != 0:
					_fail("İYİ Kor verdi (%d)" % ki)
				if int(m.stats.get("perfect_segs", 0)) != ps0 + 1:
					_fail("mükemmel olmayan bölüm sayıldı")
				# Tek yazı: aynı etiket yeniden kullanılır
				var labels := 0
				for ch in m.ui_layer.get_children():
					if ch == m.grade_box:
						labels += 1
				if labels != 1:
					_fail("derece yazısı tek değil")
				# Kovalamaca kendi sonucunu verir: derece yok
				var kc := _end("chase", 0, 0, 0)
				if kc != 0:
					_fail("kovalamaca derece Kor'u verdi")
				# Boş bölüm kapatma güvenli
				m.seg_kind = ""
				m._end_segment()
				m._begin_segment()
				if m.seg_hits != 0:
					_fail("yeni bölüm darbe sayacını sıfırlamadı")
				phase = 2
				t = 0.0
		2:
			m.temp = maxf(m.temp, 70.0)
			if t > 1.6:
				if m.grade_box.visible:
					_fail("derece yazısı ~1.1 sn sonra kaybolmadı")
				print("DERECE perfect_segs=%d" % int(m.stats.get("perfect_segs", 0)))
				print("DERECE PASS" if ok else "DERECE FAIL")
				quit(0 if ok else 1)
				phase = 3
	return false
