extends SceneTree
## Sade testi: aşamalı açılım (kilitli sistemler gizli, eşikte açılır, "YENİ!" rozeti bir kez),
## eski kayıtta rozet yağmuru yok, yumuşak kalpler (ilk iki dünya bedava, ilk 10 sn bedava, 20 dk dolum).
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/sade_test.gd  → "SADE PASS" / "SADE FAIL"

const P := preload("res://scripts/progress.gd")
var m
var t := 0.0
var step := 0
var ok := true
var backup := PackedByteArray()
var had_save := false


func _initialize() -> void:
	had_save = FileAccess.file_exists(P.SAVE_PATH)
	if had_save:
		backup = FileAccess.get_file_as_bytes(P.SAVE_PATH)
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("SADE FAIL: ", msg)


func _clear_to(p, n: int) -> void:
	for i in p.level_stars.size():
		p.level_stars[i] = 1 if i < n else 0


func _badge_on(b: Button) -> bool:
	var nb := b.get_node_or_null("New") as Control
	return nb != null and nb.visible


func _more_texts() -> String:
	m.menu.open_panel("more")
	var out := ""
	for c in m.menu._box.get_children():
		if c is Button and not c.is_queued_for_deletion():
			out += (c as Button).text + "|"
	m.menu.close()
	return out


func _test_unlocks() -> void:
	var p = m.progress
	var mn = m.menu
	p.feat_seen = []
	p.finale_done = false
	p.life["runs"] = 10
	_clear_to(p, 0)
	mn.show_buttons(true, false)
	for b: Button in [mn._upg_btn, mn._task_btn, mn._shop_btn, mn._col_btn]:
		if b.visible:
			_fail("taze oyuncuda kilitli düğme görünüyor: " + b.text)
	if not mn._worlds_btn.visible or not mn._more_btn.visible or not mn._play_btn.visible:
		_fail("taze oyuncuda temel düğmeler yok")
	# 2 düğme ortalanmış olmalı (boşluk yok)
	var l: float = mn._worlds_btn.position.x
	var r: float = 640.0 - (mn._more_btn.position.x + 200.0)
	if absf(l - r) > 1.0 or mn._worlds_btn.position.y != mn._more_btn.position.y:
		_fail("düğmeler ortalı değil: %.0f / %.0f" % [l, r])
	if (mn._more_btn.get_node("Dot") as Control).visible:
		_fail("kilitli sistem için kırmızı nokta")
	var mt := _more_texts()
	for k in ["Kül Köyü", "Kor Yolu", "Ateş serisi", "Serbest uçuş  ·  Güneş Ocağı'na tek seferde", "Günün turu", "Sonsuz gece", "Dünyalar (serbest uçuş)", "Arkadaşla yarış"]:
		if mt.contains(m.tr(k)):
			_fail("taze oyuncuda Daha fazla içinde kilitli: " + k)
	if not mt.contains(m.tr("Ayarlar")):
		_fail("Ayarlar yok")
	for id in ["upgrades", "tasks", "spirits", "streak", "village", "pass", "collection", "free", "daily", "endless", "worlds", "chest"]:
		if p.feature_open(id):
			_fail("taze oyuncuda açık: " + id)
	if p.should_ask_rate(true):
		_fail("taze oyuncuya puan isteği")
	# Eşikler: açılır, rozet çıkar, panel açılınca söner
	var steps := [[2, ["upgrades"], mn._upg_btn, "upgrades"], [4, ["tasks"], mn._task_btn, "tasks"],
		[7, ["spirits", "streak", "shop"], mn._col_btn, "spirits"], [10, ["village", "pass", "collection"], mn._col_btn, "collection"],
		[14, ["free", "daily", "endless", "worlds", "chest", "friend"], mn._more_btn, ""]]
	for s: Array in steps:
		var n: int = s[0]
		_clear_to(p, n - 1)
		for id: String in s[1]:
			if p.feature_open(id):
				_fail("%s %d bölümden önce açık" % [id, n])
		_clear_to(p, n)
		mn.show_buttons(true, false)
		for id: String in s[1]:
			if not p.feature_open(id):
				_fail("%s %d bölümde açılmadı" % [id, n])
			if id != "chest" and id != "endless" and not p.feature_new(id):
				_fail("%s yeni işaretli değil" % id)
		var b: Button = s[2]
		if not b.visible or not _badge_on(b):
			_fail("%d bölümde düğme/rozet yok: %s" % [n, b.text])
		if s[3] != "":
			mn.open_panel(s[3])
			mn.close()
			mn.show_buttons(true, false)
			if _badge_on(b):
				_fail("panel açıldı ama rozet sönmedi: " + b.text)
		if n == 7:
			mn.open_panel("shop")
			mn.open_panel("more")
			mn.open_panel("streak")
			mn.close()
		if n == 10:
			mn.open_panel("village")
			mn.open_panel("pass")
			mn.close()
		print("SADE %d bölüm: %s" % [n, str(p.feat_seen)])
	mn.show_buttons(true, false)
	if not mn._upg_btn.visible or not mn._task_btn.visible or not mn._shop_btn.visible or not mn._col_btn.visible:
		_fail("14 bölümde tüm düğmeler görünmüyor")
	if mn._col_btn.text != m.tr("Koleksiyon"):
		_fail("koleksiyon düğmesi adı: " + mn._col_btn.text)
	if not _badge_on(mn._more_btn):
		_fail("serbest uçuş vb. yeni ama Daha fazla rozeti yok")
	var mt2 := _more_texts()
	print("SADE more: ", mt2)
	for k in ["Kül Köyü", "Kor Yolu", "Ateş serisi", "Serbest uçuş  ·  Güneş Ocağı'na tek seferde", "Günün turu", "Sonsuz gece", "Dünyalar (serbest uçuş)"]:
		if not mt2.contains(m.tr(k)):
			_fail("14 bölümde Daha fazla içinde yok: " + k)
	if p.feature_new("endless"):
		_fail("final görülmeden sonsuz gece yeni sayıldı")
	for id in ["free", "daily", "worlds", "friend"]:
		mn._seen([id])
	mn.show_buttons(true, false)
	if _badge_on(mn._more_btn):
		_fail("hepsi görüldü ama Daha fazla rozeti duruyor")
	# Kalıcılık
	p.save()
	var q = P.new()
	q.load_data()
	if not q.feat_seen.has("upgrades") or not q.feat_seen.has("free"):
		_fail("görüldü bayrakları kaydedilmedi: " + str(q.feat_seen))


func _test_old_save() -> void:
	# Aşamalı açılımdan önceki kayıt: 10 bölüm bitmiş, feat_seen anahtarı yok
	var p = m.progress
	_clear_to(p, 10)
	p.feat_seen = []
	p.save()
	var cfg := ConfigFile.new()
	cfg.load(P.SAVE_PATH)
	cfg.erase_section_key("stats", "feat_seen")
	cfg.save(P.SAVE_PATH)
	var q = P.new()
	q.load_data()
	for id in ["upgrades", "tasks", "spirits", "streak", "village", "pass", "collection"]:
		if not q.feature_open(id):
			_fail("eski kayıtta kapalı: " + id)
		if q.feature_new(id):
			_fail("eski kayıtta rozet yağmuru: " + id)
	if q.feature_open("free"):
		_fail("eski kayıt 10 bölümde serbest uçuş açık")
	for g in range(10, 14):
		q.level_stars[g] = 1
	if not q.feature_new("free"):
		_fail("eski kayıtta sonradan açılan sistem yeni değil")
	# Bu sürümün kaydı, 0 bölüm: sonra açılan sistem rozet alır
	_clear_to(p, 0)
	p.feat_seen = []
	p.save()
	var r = P.new()
	r.load_data()
	r.level_stars[0] = 1
	r.level_stars[1] = 1
	if not r.feature_new("upgrades"):
		_fail("yeni kayıtta 2 bölümde Geliştir yeni değil")


func _test_heart_consts() -> void:
	if P.heart_costs(13) or not P.heart_costs(14):
		_fail("ilk iki dünya bedava değil")
	if P.HEART_SEC != 1200 or P.HEART_FREE_LEVELS != 14:
		_fail("kalp sabitleri")
	var p = m.progress
	var now := int(Time.get_unix_time_from_system())
	p.hearts = 0
	p.hearts_t = now - 1195
	if p.hearts_now() != 0:
		_fail("20 dk dolmadan kalp geldi")
	p.hearts_t = now - 1205
	if p.hearts_now() != 1:
		_fail("20 dk sonra kalp gelmedi")
	p.hearts_t = now - 3 * 1200 - 5
	p.hearts = 0
	if p.hearts_now() != 3:
		_fail("60 dk sonra 3 kalp değil: %d" % p.hearts)


func _restore() -> void:
	if had_save:
		var f := FileAccess.open(P.SAVE_PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()


func _process(delta: float) -> bool:
	t += delta
	if t < 1.5:
		return false
	var p = m.progress
	match step:
		0:
			_test_unlocks()
			_test_old_save()
			_test_heart_consts()
			_clear_to(p, 35)
			p.hearts = 2
			p.hearts_t = int(Time.get_unix_time_from_system())
			m._enter_ready()
			m._start_level(14)
			step = 1
			t = 1.0
		1:
			# 1.97 kalp girişte: bölüme girmek 1 kalp, sönmek kalp almaz
			if m.state == 1:
				if p.hearts != 1:
					_fail("girişte kalp gitmedi: %d" % p.hearts)
				m.death_cause = "cold"
				m.revived = true
				m.temp = 0.0
				step = 2
				t = 1.0
		2:
			if m.state == 2 and m.dead_time > 0.3:
				if m.awaiting_revive:
					m._finalize_run()
				if p.hearts != 1:
					_fail("sönünce kalp gitti: %d" % p.hearts)
				m._retry()
				step = 3
				t = 1.0
		3:
			if m.state == 1:
				if p.hearts != 1:
					_fail("3 dk içinde yeniden deneme kalp aldı: %d" % p.hearts)
				m.death_cause = "cold"
				m.revived = true
				m.temp = 0.0
				step = 4
				t = 1.0
		4:
			if m.state == 2 and m.dead_time > 0.3:
				if m.awaiting_revive:
					m._finalize_run()
				# Haritaya dönüp yeniden girmek kalp alır
				m._go_menu()
				m._enter_ready()
				m._start_level(14)
				step = 5
				t = 1.0
		5:
			if m.state == 1:
				if p.hearts != 0:
					_fail("haritadan yeniden girmek kalp almadı: %d" % p.hearts)
				m._enter_ready()
				_restore()
				print("SADE PASS" if ok else "SADE FAIL")
				quit()
	if t > 60.0:
		_fail("zaman aşımı step=%d" % step)
		_restore()
		print("SADE FAIL")
		quit()
	return false
