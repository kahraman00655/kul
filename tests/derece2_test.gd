extends SceneTree
## Beş kademeli derece testi: İYİ/HARİKA/MÜKEMMEL/KUSURSUZ/EFSANEVİ eşikleri (grade_tier), Kor
## (0/8/15/22/35), art arda mükemmel serisi ("Seri x2/x3" yazısı, sessiz sıfırlama), bölüm sonu
## beceri ödülleri (bir kez verilir, kaydedilir, boss ustası Kusursuz patron ile birleşik) ve
## bildirimlerin (duyuru, derece, nadir kor kartı, görev kartı, bölüm şeridi) çakışmaması.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/derece2_test.gd → "DERECE2 PASS" / "DERECE2 FAIL"

const ProgressScript := preload("res://scripts/progress.gd")
const Rewards := preload("res://scripts/rewards.gd")

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("DERECE2 FAIL: ", msg)


## Bölümü verilen sonuçla bitirir; kazanılan Kor'u döndürür
func _end(seen: int, good: int, hits: int, combo_peak: int) -> int:
	var k0: int = m.progress.kor
	m.seg_kind = "rings"
	m.seg_seen = seen
	m.seg_good = good
	m.seg_hits = hits
	m.seg_combo = combo_peak
	m._end_segment()
	if m.grade_wait >= 0.0:
		m._update_grade_wait(10.0)   # önünde engel kaldıysa bekleme süresini bitir
	return int(m.progress.kor) - k0


func _overlap(a: Rect2, b: Rect2) -> bool:
	return a.position.y < b.end.y and a.end.y > b.position.y


func _check_no_overlap(tag: String) -> void:
	var rs: Array = m._note_rects()
	for i in rs.size():
		for j in range(i + 1, rs.size()):
			if _overlap(rs[i], rs[j]):
				_fail("%s: bildirimler çakışıyor %s / %s" % [tag, str(rs[i]), str(rs[j])])


func _clear_notes() -> void:
	m.banner_label.text = ""
	m.banner_label.modulate.a = 0.0
	m._banner_until = 0.0
	m._banner_next = ""
	if m.world_card != null:
		m.world_card.hide()   # dünya kartı açıkken duyuru sıraya girer
	if m.grade_box != null:
		m.grade_box.hide()
	for grp in ["reward_card", "goal_toast"]:
		for c in m.get_tree().get_nodes_in_group(grp):
			c.remove_from_group(grp)
			c.queue_free()


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				# Eşikler: temel derece, bölümdeki en yüksek seri, art arda mükemmel (bu bölüm dahil)
				var cases := [
					[0, 9, 0, 0], [1, 9, 0, 1], [1, 9, 3, 1], [2, 0, 1, 2], [2, 4, 1, 2], [2, 5, 1, 3],
					[2, 9, 2, 3], [2, 0, 3, 4], [2, 9, 3, 4], [2, 5, 4, 3], [2, 0, 5, 2], [2, 0, 6, 4],
				]
				for c in cases:
					var g: int = m.grade_tier(c[0], c[1], c[2])
					if g != int(c[3]):
						_fail("grade_tier(%d, %d, %d) = %d, beklenen %d" % [c[0], c[1], c[2], g, c[3]])
				if m.GRADE_KOR != [0, 8, 15, 22, 35]:
					_fail("Kor ölçeği yanlış: " + str(m.GRADE_KOR))
				var cols := {}
				for c in m.GRADE_COLS:
					cols[str(c)] = true
				if cols.size() != 5:
					_fail("kademe renkleri ayrı değil")
				if m.GRADE_PITCH[2] == m.GRADE_PITCH[3] or m.GRADE_PITCH[3] == m.GRADE_PITCH[4]:
					_fail("kademe sesleri aynı perdede")
				# Beceri listesi: Boss ustası = Kusursuz patron ödülü, ikinci kez Kor eklemez
				var l0: Array = m.level_skill_list(0, false, false, 0)
				var l1: Array = m.level_skill_list(2, true, true, 1)
				var l2: Array = m.level_skill_list(1, true, false, 0)
				if l0.size() != 1 or str(l0[0][0]) != "Hasarsız bölüm +%d Kor" or int(l0[0][1]) != m.SKILL_NOHIT_KOR:
					_fail("hasarsız bölüm satırı yanlış: " + str(l0))
				if l1.size() != 2 or str(l1[0][0]) != "Boss ustası +%d Kor" or bool(l1[0][2]) or int(l1[0][1]) != m.BOSS_CLEAN_KOR:
					_fail("boss ustası birleşik değil: " + str(l1))
				if l1.size() == 2 and str(l1[1][0]) != "Seri ustası +%d Kor":
					_fail("seri ustası satırı yok: " + str(l1))
				if not l2.is_empty():
					_fail("hak edilmemiş beceri satırı: " + str(l2))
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
				if m.state != m.State.PLAYING or not m.level_mode:
					_fail("bölüm başlamadı")
				m.grade_streak = 0
				m.level_legend = 0
				var k := _end(6, 6, 0, 0)
				if k != 15 or m.grade_label.text != tr("MÜKEMMEL") or m.grade_sub.text.find("Seri") >= 0:
					_fail("1. mükemmel: +%d '%s' '%s'" % [k, m.grade_label.text, m.grade_sub.text])
				k = _end(6, 6, 0, 5)
				if k != 22 or m.grade_label.text != tr("KUSURSUZ"):
					_fail("KUSURSUZ: +%d '%s'" % [k, m.grade_label.text])
				if m.grade_sub.text.find(tr("Seri x%d!") % 2) < 0:
					_fail("Seri x2 yazısı yok: " + m.grade_sub.text)
				k = _end(6, 6, 0, 5)
				if k != 35 or m.grade_label.text != tr("EFSANEVİ"):
					_fail("EFSANEVİ: +%d '%s'" % [k, m.grade_label.text])
				if m.grade_sub.text.find(tr("Seri x%d!") % 3) < 0:
					_fail("Seri x3 yazısı yok: " + m.grade_sub.text)
				if m.level_legend != 1 or int(m.stats.get("legend_segs", 0)) != 1:
					_fail("efsanevi sayılmadı")
				# Seri kopar: HARİKA sessizce sıfırlar, sonraki mükemmel yine x1
				k = _end(10, 8, 1, 9)
				if k != 8 or m.grade_streak != 0 or m.grade_sub.text.find("Seri") >= 0:
					_fail("seri sessizce sıfırlanmadı: +%d art arda %d '%s'" % [k, m.grade_streak, m.grade_sub.text])
				k = _end(0, 0, 0, 0)
				if k != 15 or m.grade_streak != 1:
					_fail("kopuştan sonra mükemmel: +%d art arda %d" % [k, m.grade_streak])
				# Bildirim çakışması: duyuru → derece → nadir kor kartı → görev kartı
				_clear_notes()
				m.fire.position.y = m.ground_y - 140.0
				m._show_banner(tr("Fırtına!\nEngeller sıklaşıyor, dayan"), true)
				_end(6, 6, 0, 0)
				m._rare_collect(Rewards.RARE, m.fire.position)
				m._goal_toast(tr("Görev tamamlandı!"), "x")
				_check_no_overlap("sıra 1")
				if m._note_rects().size() < 4:
					_fail("bildirimler sayılmadı: %d" % m._note_rects().size())
				# Duyuru sonradan gelir: derece ve kart altından kayar
				_clear_notes()
				m.fire.position.y = 900.0
				_end(6, 6, 0, 0)
				m._rare_collect(Rewards.RARE, m.fire.position)
				m.grade_box.position.y = m.banner_label.position.y   # en kötü durum: tam duyurunun yerinde
				m.grade_box.set_meta("slot_y", m.banner_label.position.y)
				m._show_banner(tr("Dar geçit!\nParlayan boşluktan geç"), true)
				_check_no_overlap("sıra 2")
				phase = 2
				t = 0.0
		2:
			m.temp = maxf(m.temp, 70.0)
			if t > 0.4:
				# Bölüm sonu: hasarsız + efsanevi → iki satır, Kor bir kez, kayıtlı
				_clear_notes()
				m._goal_toast(tr("Görev tamamlandı!"), "x")
				m.level_hits = 0
				m.level_legend = 1
				m.level_skill_done = false
				var sk: Array = m._grant_level_skill()
				var want: int = m.SKILL_NOHIT_KOR + m.SKILL_STREAK_KOR
				if int(sk[1]) != want or (sk[0] as PackedStringArray).size() != 2:
					_fail("beceri ödülü yanlış: " + str(sk))
				var k1: int = m.progress.kor
				var sk2: Array = m._grant_level_skill()
				if int(sk2[1]) != 0 or int(m.progress.kor) != k1:
					_fail("beceri ödülü iki kez verildi")
				# _complete_level ödülü yeniden vermez ama şeritte satırları gösterir ve kaydeder
				m.level_skill_done = false
				var k2: int = m.progress.kor
				m._complete_level()
				if m.level_end_ui == null or (m.level_end_ui.skills as PackedStringArray).size() != 2:
					_fail("şeritte beceri satırları yok")
				var got: int = int(m.stats.get("skill_kor", 0))
				if got != want:
					_fail("bölüm sonunda beceri Kor'u %d, beklenen %d" % [got, want])
				if int(m.progress.kor) - k2 < want:
					_fail("bölüm sonu Kor'u eklenmedi (%d)" % (int(m.progress.kor) - k2))
				var pr := ProgressScript.new()
				pr.load_data()
				if pr.kor != m.progress.kor:
					_fail("Kor kaydedilmedi: diskte %d, oyunda %d" % [pr.kor, m.progress.kor])
				var k3: int = m.progress.kor
				m._grant_level_skill()
				if int(m.progress.kor) != k3:
					_fail("bölüm sonu ödülü ikinci kez eklendi")
				if m.grade_box.visible or not m.get_tree().get_nodes_in_group("reward_card").all(func(c): return c.is_queued_for_deletion()):
					_fail("şerit açılınca derece/kart kapanmadı")
				_check_no_overlap("şerit")
				print("DERECE2 kor=%d legend=%d skill=%d" % [m.progress.kor, m.level_legend, got])
				print("DERECE2 PASS" if ok else "DERECE2 FAIL")
				quit(0 if ok else 1)
				phase = 3
	return false
