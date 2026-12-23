extends SceneTree
## Uzun bölümler ve yarı yol kaydı testi (1.88):
##  - her bölümün uzunluğu hedef aralıkta, akışta yeterli olay var, yeni türler NEW_AT'ten önce gelmiyor
##  - toplama hedefleri uzunlukla ölçekli, her bölümde olay dilimleri çok kısa değil, Bekçi %72'de
##  - bölümün yarısında kayıt alınır; sonra sönünce kalp gitmez, sonuç düğmesi yarıdan sürdürür (bir kez)
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/uzun_test.gd  → "UZUN PASS" / "UZUN FAIL"

const G := 16   # 3-3: kalp harcanan (ilk iki dünya bedava), sürprizli (arka rüzgâr) bir bölüm

var m
var phase := 0
var t := 0.0
var ok := true
var hearts0 := 0
var banner_seen := false


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("UZUN FAIL: ", msg)


func _static_checks() -> void:
	var L: Script = load("res://scripts/levels.gd")
	var first_at := {}
	for g in L.COUNT:
		var d: Dictionary = L.data(g)
		var w := int(d["world"])
		var ln := float(d["len"])
		# 1.96: bölümler LEN_SCALE (%80) oranında kısaldı
		var lo := (280.0 if w == 0 else 500.0) * float(L.LEN_SCALE)
		var hi := (560.0 if w == 0 else 950.0) * float(L.LEN_SCALE)
		if ln < lo or ln > hi:
			_fail("%s uzunluğu aralık dışında: %d" % [L.title(g), int(ln)])
		var segs: Array = d["segs"]
		var need := 3
		if g == 0 or (bool(d["boss"]) and w == 0):
			need = 2   # 1-1 sakin öğretici, 1-7'de Bekçi ayrıca bir olay
		if segs.size() < need:
			_fail("%s akışı kısa: %d olay" % [L.title(g), segs.size()])
		for k in segs:
			if not first_at.has(k):
				first_at[k] = g
		var gl: Dictionary = L.goal3(g)
		if str(gl.get("kind", "")) == "collect" and int(gl.get("n", 0)) < int(ln * 0.07):
			_fail("%s toplama hedefi uzunlukla ölçeklenmemiş: %d" % [L.title(g), int(gl["n"])])
	for g in L.NEW_AT:
		var k := str(L.NEW_AT[g])
		if int(first_at.get(k, -1)) != int(g):
			_fail("%s ilk kez %s yerine %s bölümünde geliyor" % [k, L.title(int(g)), L.title(int(first_at.get(k, 0)))])
		var segs: Array = L.data(int(g))["segs"]
		if str(segs[0]) != k:
			_fail("%s tanıtım bölümünde ilk olay değil" % k)
	print("UZUN uzunluklar ", [L.data(0)["len"], L.data(13)["len"], L.data(48)["len"]])


## Her bölümün kurulumu: olay dilimleri yeterince uzun, Bekçi'den önce bitiyor
func _setup_checks() -> void:
	var a0: float = m.HAZARD_START_M + 6.0
	var min_slice := 1.0e9
	for g in m.Levels.COUNT:
		m._setup_level(g)
		var n: int = (m.level_info["segs"] as Array).size()
		var slice: float = (m.level_seg_a1 - a0) / float(n)
		min_slice = minf(min_slice, slice)
		if slice < 70.0 * float(m.Levels.LEN_SCALE):
			_fail("%s olay dilimi çok kısa: %d m" % [m.Levels.title(g), int(slice)])
		if bool(m.level_info["boss"]):
			var bf: float = (m.boss_next - m.start_m) / m.level_len
			if bf < 0.719 or bf > 0.851 or m.level_seg_a1 >= m.level_len * bf - 60.0 or m.level_len * (1.0 - bf) > 240.0:
				_fail("%s Bekçi yeri yanlış: %.2f" % [m.Levels.title(g), bf])
		elif m.level_len * (1.0 - m._final_at()) > m.FINAL_STRAIGHT_M + 0.5:
			_fail("%s son düzlük çok uzun" % m.Levels.title(g))
	print("UZUN en kısa dilim ", int(min_slice), " m")
	m.world_card.hide()


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				_static_checks()
				var p = m.progress
				p.life["runs"] = 10
				p.tutorial_done = true
				for i in G:
					p.level_stars[i] = maxi(int(p.level_stars[i]), 1)
				p.hearts = p.HEART_MAX
				m._enter_ready()
				m.autoplay = false
				m._start_level(G)
				phase = 1
				t = 0.0
		1:
			# Açılış canlandırması ya da bir kayıt penceresi araya girdiyse bölümü doğrudan başlat
			if m.state == m.State.READY and t > 3.0:
				m._enter_ready()
				m.pending_level = G
				m._start()
			# Dokunuşsuz beklerken alev sönmesin (yere çarpma/engel), ölçüm yarıda yapılır
			if m.state == m.State.PLAYING:
				m.temp = m.temp_max
			if m.state == m.State.PLAYING and t > 7.0:
				m.temp = m.temp_max
				m.meters = m.start_m + m.level_len * 0.45
				phase = 2
				t = 0.0
		2:
			m.temp = m.temp_max
			if t > 0.3:
				if m.level_cp_hit:
					_fail("kayıt yarıdan önce alındı")
				m.level_shards = 1
				m.level_embers = 7
				m.level_hits = 1
				m.meters = m.start_m + m.level_len * 0.505
				phase = 3
				t = 0.0
		3:
			m.temp = m.temp_max
			if str(m.banner_label.text).contains(tr("Yarı yol! Kıvılcım kaydedildi")) or m.level_cp_msg == "popup":
				banner_seen = true
			if t > 0.3 and m.level_cp_hit and not banner_seen and t < 6.0:
				return false
			if t > 0.3:
				if not m.level_cp_hit or m.level_cp_snap.is_empty():
					_fail("yarı yolda kayıt alınmadı")
				elif float(m.level_cp_snap["m"]) < m.level_len * 0.5:
					_fail("kayıt mesafesi yanlış")
				print("UZUN kayıt duyurusu: ", m.level_cp_msg)
				if not banner_seen:
					_fail("yarı yol yazısı görünmedi: " + str(m.banner_label.text) + " / " + str(m._banner_next))
				hearts0 = m.progress.hearts_now()
				m.run_seconds = 0.0
				m.temp = 0.0
				phase = 4
				t = 0.0
		4:
			if m.awaiting_revive:
				m._finalize_run()
			if m.state == m.State.DEAD and t > 2.0 and not m.awaiting_revive:
				if m.progress.hearts_now() != hearts0:
					_fail("yarıdan sonra ilk sönüş kalp aldı")
				if m.cp_ready_g != G:
					_fail("sonuç ekranı yarıdan devam sunmuyor")
				if m.retry_btn.text != tr("Yarıdan devam"):
					_fail("düğme yazısı: " + m.retry_btn.text)
				m.dead_time = 1.0
				m.run_seconds = 0.0
				m._retry()
				phase = 5
				t = 0.0
		5:
			if m.state == m.State.PLAYING and t > 0.5:
				var done: float = m.meters - m.start_m
				if done < m.level_len * 0.5 or done > m.level_len * 0.56:
					_fail("yarıdan başlamadı: %d / %d" % [int(done), int(m.level_len)])
				if m.level_shards != 1 or m.level_embers < 7 or m.level_hits != 1 or m.level_shard_next != 1:
					_fail("kayıttaki sayaçlar geri gelmedi %s" % [[m.level_shards, m.level_embers, m.level_hits, m.level_shard_next]])
				if m.temp > m.temp_max * 0.62:
					_fail("yarıdan dönüşte ısı %60 değil: %d" % int(m.temp))
				if not m.level_cp_used:
					_fail("kayıt kullanıldı işaretlenmedi")
				# Akış sürüyor: bir sonraki olay kendiliğinden gelmeli
				phase = 6
				t = 0.0
		6:
			m.temp = m.temp_max
			m.meters += 400.0 * delta / m.PX_PER_METER * 6.0
			if m.pace_phase == 1 or t > 12.0:
				if m.pace_phase != 1:
					_fail("yarıdan sonra bölüm olayı gelmedi")
				print("UZUN devam olayı ", m.seg_kind, " @", int(m.meters - m.start_m))
				m.run_seconds = 0.0
				m.temp = 0.0
				phase = 7
				t = 0.0
		7:
			if m.awaiting_revive:
				m._finalize_run()
			if m.state == m.State.DEAD and t > 2.0 and not m.awaiting_revive:
				# 1.97 kalp girişte: sönmek kalp almaz (eski kuralda ikinci sönüş 1 kalp)
				if m.progress.hearts_now() != hearts0 - (0 if m.progress.HEART_ENTRY else 1):
					_fail("ikinci sönüşte kalp yanlış: %d -> %d" % [hearts0, m.progress.hearts_now()])
				if m.cp_ready_g != -1 or m.retry_btn.text != tr("Tekrar"):
					_fail("kayıt ikinci kez sunuldu")
				m.dead_time = 1.0
				m.run_seconds = 0.0
				m._retry()
				phase = 8
				t = 0.0
		8:
			if m.state == m.State.PLAYING and t > 0.5:
				if m.meters - m.start_m > 20.0 or m.level_cp_hit or m.level_shards != 0:
					_fail("kayıttan sonra yeniden deneme baştan başlamadı")
				m._enter_ready()
				_setup_checks()
				m._enter_ready()
				print("UZUN PASS" if ok else "UZUN FAIL")
				quit(0 if ok else 1)
				phase = 9
	if t > 30.0 and phase < 9:
		_fail("zaman aşımı, faz %d durum %d hazır=%s kalp=%d" % [phase, m.state, str(m.launching), m.progress.hearts_now()])
		print("UZUN FAIL")
		quit(1)
		phase = 9
	return false
