extends SceneTree
## 1.86-1.88 denetim düzeltmelerinin regresyon testi:
##  1. bölüm sürprizi yazısı dünya kartı ekrandayken söndürülmez, kart kapanınca çıkmak üzere sıradadır
##  2. yarıdan devamda "Yarı yoldan devam!" yazısı "Dokun ve uç!" yazısıyla sıradan atılmaz
##  3. önceki turdan sıraya girmiş yazı yeni tura taşınmaz (_enter_ready temizler)
##  4. bölüm biterken önünde geçilmemiş engel varsa derece o engel geçilince verilir (ve ona sayılır)
##  5. yağ etkisi ve alev parıltısı ana ekrana taşınmaz
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/denetim_test.gd  → "DENETIM PASS" / "DENETIM FAIL"

const G_TWIST := 26   # 4-6: gece sürprizi (dünya değişimi olan bir bölüm)
const G_CP := 10      # 2-4: sürprizsiz, kalp harcanan bölüm (dünya değişimi var)

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("DENETIM FAIL: ", msg)


func _begin(g: int) -> void:
	m._enter_ready()
	m.pending_level = g
	m._start()


func _twist_case() -> void:
	m.autoplay = false
	# Önceki turdan kalmış bir sıradaki yazı yeni tura taşınmamalı
	m._banner_next = "eski tur yazısı"
	m._enter_ready()
	if m._banner_next != "":
		_fail("_enter_ready sıradaki yazıyı temizlemedi")
	_begin(G_TWIST)
	if m.level_twist != "night":
		_fail("4-6 gece bölümü değil: " + m.level_twist)
	var want: String = tr(m.TWIST_BANNERS["night"])
	if not m.world_card.visible:
		_fail("bölüm kartı görünmüyor")
	# Kart ekrandayken yazı sırada beklemeli (önceden kart açılınca söndürülüp kayboluyordu)
	if m._banner_next != want:
		_fail("sürpriz yazısı sırada değil: next='%s' label='%s' a=%.2f" % [m._banner_next, m.banner_label.text, m.banner_label.modulate.a])
	# Aynı bölüm yeniden denenince de (etikette eski metin varken) sıraya girmeli
	m.banner_label.text = want
	_begin(G_TWIST)
	if m._banner_next != want:
		_fail("yeniden denemede sürpriz yazısı sırada değil: next='%s'" % m._banner_next)


func _resume_case() -> void:
	m.autoplay = false
	var p = m.progress
	p.hearts = p.HEART_MAX
	_begin(G_CP)
	m.meters = m.start_m + m.level_len * 0.52
	m._check_halfway(m.meters - m.start_m)
	if not m.level_cp_hit:
		_fail("yarı yol kaydı alınmadı")
	m.temp = 0.0
	m.revived = true
	m._die()
	if m.cp_ready_g != G_CP:
		_fail("yarıdan devam sunulmadı")
	m.dead_time = 1.0
	m._retry()
	if not m.level_cp_used:
		_fail("yarıdan başlamadı")
	var want := tr("Yarı yoldan devam! Bu şans bir kez")
	if m._banner_next != want and not (m.banner_label.text == want and m.banner_label.modulate.a > 0.0):
		_fail("yarıdan devam yazısı kayboldu: next='%s' label='%s'" % [m._banner_next, m.banner_label.text])


func _grade_case() -> void:
	m.autoplay = true
	_begin(0)
	m.world_card.hide()
	m.state = m.State.PLAYING
	m._clear_fields()
	m.segments.pillars.clear()
	m.segments.rings.clear()
	m.fire.position = Vector2(m.fire_home_x, 300.0)
	m.seg_kind = "mill"
	var ob = m._spawn_obstacle("mill", maxf(m.speed, 1.0), 0.5)
	ob = m.obstacles[-1]
	ob.set_process(false)
	m.seg_seen = 2
	m.seg_good = 2
	m.seg_hits = 0
	var k0: int = m.progress.kor
	if m.grade_box != null:
		m.grade_box.hide()
	m._end_segment()
	if m.seg_kind != "":
		_fail("bölüm kapanmadı")
	if m.grade_wait < 0.0:
		_fail("önünde değirmen varken derece beklemedi")
	if int(m.progress.kor) != k0 or (m.grade_box != null and m.grade_box.visible):
		_fail("derece son engel geçilmeden verildi")
	# Son değirmen alevi vurur: derece artık MÜKEMMEL olamaz
	m.fire.position = ob.position
	m.dash_t = 0.0
	m.pw_time["shield"] = 0.0
	m.shield_hits = 0
	m.temp = m.temp_max
	m._update_obstacles()
	if m.seg_hits != 1:
		_fail("son engelin darbesi sayılmadı: %d" % m.seg_hits)
	# Alev değirmeni geçti: derece şimdi verilir, engel görülenlere sayılır
	ob.position.x = -600.0
	m.fire.position = Vector2(m.fire_home_x, 300.0)
	m._update_obstacles()
	m._update_grade_wait(1.0 / 60.0)
	if m.grade_wait >= 0.0:
		_fail("engel geçildikten sonra derece hâlâ bekliyor")
	if m.seg_seen != 3:
		_fail("son engel dereceye sayılmadı: görülen %d" % m.seg_seen)
	if m.grade_box == null or not m.grade_box.visible:
		_fail("derece yazısı çıkmadı")
	elif m.grade_label.text == tr("MÜKEMMEL"):
		_fail("darbe alınan bölüm MÜKEMMEL sayıldı")
	# Ortadaki duyuru ekrandayken derece yazısı onun üstüne binmez
	m.banner_label.text = tr("Yarı yol! Kıvılcım kaydedildi")
	m.banner_label.modulate.a = 1.0
	m._banner_until = Time.get_ticks_msec() / 1000.0 + 2.0
	m.fire.position = Vector2(m.fire_home_x, m.ground_y - 120.0)
	m._grade_segment(1)
	var b0: float = m.banner_label.position.y
	var b1: float = b0 + m.banner_label.size.y
	var g0: float = m.grade_box.position.y
	var g1: float = g0 + m.grade_box.size.y
	if g0 < b1 and g1 > b0:
		_fail("derece yazısı duyuruyla üst üste: derece %d-%d, duyuru %d-%d" % [int(g0), int(g1), int(b0), int(b1)])
	m.banner_label.modulate.a = 0.0
	m._banner_until = 0.0
	# Önünde bir şey yokken derece hemen verilir (eski davranış)
	m._clear_fields()
	m.seg_kind = "rings"
	m.seg_seen = 4
	m.seg_good = 4
	m.seg_hits = 0
	var k1: int = m.progress.kor
	m._end_segment()
	if int(m.progress.kor) - k1 != 15 or m.grade_wait >= 0.0:
		_fail("boş ekranda MÜKEMMEL hemen verilmedi")
	# Bekleyen derece yeni bölüm başlarken sayaçlar sıfırlanmadan önce verilir
	m.seg_kind = "pendulum"
	m._spawn_obstacle("pendulum", maxf(m.speed, 1.0), 0.5)
	m.obstacles[-1].set_process(false)
	m.seg_seen = 1
	m.seg_good = 1
	m.seg_hits = 0
	m._end_segment()
	var k2: int = m.progress.kor
	m._begin_segment()
	if m.grade_wait >= 0.0 or int(m.progress.kor) - k2 != 15:
		_fail("bekleyen derece yeni bölümde verilmedi")
	# Sönünce bekleyen derece düşer
	m._end_segment()
	m.seg_kind = "mill"
	m._spawn_obstacle("mill", maxf(m.speed, 1.0), 0.5)
	m._end_segment()
	m.revived = true
	m.temp = 0.0
	m._die()
	if m.grade_wait >= 0.0:
		_fail("sönünce bekleyen derece kalmadı")


func _oil_case() -> void:
	m.autoplay = true
	_begin(14)
	m.oil_t = 3.0
	m._update_new_fuels(1.0 / 60.0)
	if m.fire.modulate == Color.WHITE:
		_fail("yağ etkisi alevi parlatmadı")
	m.temp = 0.0
	m.revived = true
	m._die()
	m._enter_ready()
	if m.oil_t != 0.0:
		_fail("ana ekranda yağ süresi sürüyor")
	if m.fire.modulate != Color.WHITE:
		_fail("ana ekranda alev yağ renginde kaldı")


func _process(delta: float) -> bool:
	t += delta
	if phase == 0 and t > 0.5:
		var p = m.progress
		p.life["runs"] = 10
		p.tutorial_done = true
		for i in p.level_stars.size():
			p.level_stars[i] = maxi(int(p.level_stars[i]), 1)
		p.hearts = p.HEART_MAX
		_twist_case()
		_resume_case()
		_grade_case()
		_oil_case()
		m.autoplay = true
		m._enter_ready()
		print("DENETIM PASS" if ok else "DENETIM FAIL")
		quit(0 if ok else 1)
		phase = 1
	return false
