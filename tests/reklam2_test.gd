extends SceneTree
## Reklam 2 testi (2.01 ödüllü reklam düğmeleri): reklamla bedava kalp günde 5 (gün değişince sıfırlanır),
## bölüm sonu 2x Kor bir bölüm bitişinde en çok bir kez ve ilk bölümlerde yok, günlük sandık günde bir kez +
## reklamla bir kez 2 kat, "revive" dışındaki yerleşimler AdMob "kor" birimine gider ve adı geri gelir,
## rewarded=false ödül vermez, masaüstü test modunda sahte reklam ödüllü biter.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/reklam2_test.gd  → "REKLAM2 PASS" / "REKLAM2 FAIL"

const P := preload("res://scripts/progress.gd")
const S := preload("res://scripts/services.gd")

var ok := true
var m
var t := 0.0
var step := 0
var keep := PackedByteArray()
var sim_got: Array = []


func _fail(msg: String) -> void:
	ok = false
	print("REKLAM2 FAIL: ", msg)


func _initialize() -> void:
	keep = FileAccess.get_file_as_bytes(P.SAVE_PATH) if FileAccess.file_exists(P.SAVE_PATH) else PackedByteArray()
	_placements()
	_progress_rules()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


## Yerleşim eşlemesi: yalnız "revive" kendi birimini kullanır
func _placements() -> void:
	for pl in ["kor", "world", "heart", "double", "dchest", "yeni_bir_sey"]:
		if S.admob_unit_for(pl) != "kor":
			_fail("%s 'kor' birimine gitmiyor" % pl)
		if S.restore_placement("kor", pl) != pl:
			_fail("%s adı geri gelmedi" % pl)
	if S.admob_unit_for("revive") != "revive" or S.restore_placement("revive", "revive") != "revive":
		_fail("revive eşlemesi bozuldu")
	if S.restore_placement("kor", "") != "kor" or S.restore_placement("inter", "heart") != "inter":
		_fail("bekleyen yoksa ya da ara reklamsa ad değişmemeli")
	# Servis örneği: AdMob dönüşü asıl yerleşimle yayınlanır
	var s = S.new()
	var got: Array = []
	s.ad_finished.connect(func(pl: String, rw: bool) -> void: got.append([pl, rw]))
	s._pending_placement = "double"
	s._on_admob_finished("kor", true)
	s._pending_placement = "dchest"
	s._on_admob_finished("kor", false)
	if got != [["double", true], ["dchest", false]] or s._pending_placement != "":
		_fail("servis yerleşim adını geri vermedi: %s" % str(got))
	s.free()


func _progress_rules() -> void:
	var p = P.new()
	p.load_data()
	for i in p.level_stars.size():
		p.level_stars[i] = 0
	# --- bedava kalp: günde 5, kalpler doluysa yok
	p.hearts = 0
	p.hearts_t = int(Time.get_unix_time_from_system())
	p.heart_ad_day = ""
	p.heart_ads = 0
	var n := 0
	for i in 8:
		if p.reward_heart_ad():
			n += 1
	if n != P.HEART_ADS_PER_DAY or p.can_heart_ad():
		_fail("günlük kalp sınırı: %d" % n)
	p.heart_ad_day = "2000-01-01"   # dün: sayaç sıfırlanır
	if p.heart_ads_left() != P.HEART_ADS_PER_DAY:
		_fail("kalp sayacı gün değişince sıfırlanmadı")
	p.hearts = P.HEART_MAX
	if p.can_heart_ad():
		_fail("kalpler doluyken reklam kalbi teklif edildi")
	# --- 2x: ilk bölümlerde yok, Kor yoksa yok, günlük sınır
	if p.can_double(6, 30):
		_fail("yeni oyuncuya (4 bölüm bitirmeden) 2x teklif edildi")
	for i in 8:
		p.level_stars[i] = 1
	if p.can_double(2, 30) or p.can_double(3, 30):
		_fail("ilk bölümlerde 2x teklif edildi")
	if not p.can_double(6, 30) or p.can_double(6, 0):
		_fail("2x uygunluk hatalı")
	var k0: int = p.kor
	if p.reward_double(30) != 30 or p.kor != k0 + 30:
		_fail("2x Kor verilmedi")
	p.double_n = P.DOUBLE_PER_DAY
	if p.can_double(6, 30) or p.reward_double(30) != 0:
		_fail("2x günlük sınırı yok")
	# --- günlük sandık: kilit, günde bir, 2 kat bir kez
	for i in p.level_stars.size():
		p.level_stars[i] = 0
	p.dchest_day = ""
	if p.dchest_claimable() or p.open_dchest() != "":
		_fail("sandık kilitliyken açıldı")
	for i in 8:
		p.level_stars[i] = 1
	if not p.dchest_claimable() or p.dchest_can_double():
		_fail("sandık açılabilir değil")
	k0 = p.kor
	var inv0: Dictionary = p.inventory.duplicate()
	var l1: String = p.open_dchest()
	if l1 == "" or p.dchest_claimable() or p.open_dchest() != "":
		_fail("sandık günde bir kez açılmalı")
	var gained: int = p.kor - k0
	var items := 0
	for id in p.inventory.keys():
		items += int(p.inventory[id]) - int(inv0.get(id, 0))
	if not ((gained >= P.DCHEST_KOR_MIN and gained <= P.DCHEST_KOR_MAX and items == 0) or (gained == 0 and items == 1)):
		_fail("sandık ödülü hatalı: kor=%d eşya=%d" % [gained, items])
	if not p.dchest_can_double():
		_fail("2 kat teklifi yok")
	k0 = p.kor
	if p.double_dchest() == "" or p.double_dchest() != "" or p.dchest_can_double():
		_fail("sandık 2 katı bir kez olmalı")
	if gained > 0 and p.kor != k0 + gained:
		_fail("2 kat aynı ödülü vermedi")
	p.dchest_day = "2000-01-01"
	if not p.dchest_claimable() or p.dchest_can_double():
		_fail("ertesi gün sandık yenilenmedi")
	# Sandık ödül dağılımı: Kor aralıkta ya da güçlendirici
	for r in [0.0, 0.2, 0.3, 0.99]:
		var rw: Dictionary = P.roll_dchest(r, 33)
		if not (rw.has("item") or int(rw.get("kor", 0)) == 33):
			_fail("roll_dchest: %s" % str(rw))
	# Kayıt: yeni alanlar korunur
	p.dchest_day = "2026-01-02"
	p.dchest_x2 = true
	p.dchest_last = {"kor": 31}
	p.heart_ads = 2
	p.double_n = 4
	p.save()
	var q = P.new()
	q.load_data()
	if q.dchest_day != "2026-01-02" or not q.dchest_x2 or int(q.dchest_last.get("kor", 0)) != 31 or q.heart_ads != 2 or q.double_n != 4:
		_fail("yeni alanlar kaydedilmedi")


func _process(delta: float) -> bool:
	t += delta
	if t < 1.5:
		return false
	var p = m.progress
	match step:
		0:
			for i in 10:
				p.level_stars[i] = 1
			p.dchest_day = ""
			p.dchest_last = {}
			p.dchest_x2 = false
			p.hearts = P.HEART_MAX
			p.double_day = ""
			p.double_n = 0
			m._enter_ready()
			# Bedava kalp: rewarded=false kalp vermez, true verir
			p.hearts = 0
			p.hearts_t = int(Time.get_unix_time_from_system())
			p.heart_ads = 0
			p.heart_ad_day = p._day_key()
			m._on_ad_finished("heart", false)
			if p.hearts_now() != 0:
				_fail("rewarded=false kalp verdi")
			m._on_ad_finished("heart", true)
			if p.hearts_now() != 1 or p.heart_ads != 1:
				_fail("reklam kalbi verilmedi")
			p.hearts = P.HEART_MAX
			# Günlük sandık menüden: rewarded=false 2 kat vermez
			m.menu.show_buttons(true)
			if not m.menu._dchest_btn.visible:
				_fail("sandık düğmesi görünmüyor")
			m.menu.open_dchest()
			m.menu._dchest_open_free()
			var k0: int = p.kor
			m._on_ad_finished("dchest", false)
			if p.dchest_x2 or p.kor != k0:
				_fail("rewarded=false sandığı 2 kat açtı")
			m._on_ad_finished("dchest", true)
			if not p.dchest_x2:
				_fail("sandık 2 kat açılmadı")
			m.menu.close()
			m.menu.show_buttons(true)
			# 2.13: alındıktan sonra düğme geri sayım gösterir ("N sa sonra")
			if m.menu._dchest_btn.visible and m.menu._dchest_btn.text == m.tr("Günlük sandık"):
				_fail("sandık alındıktan sonra düğme geri sayım göstermeli")
			# 2x: bölüm 1-7 (g=6)
			m._start_level(6)
			step = 1
			t = 1.0
		1:
			if m.state == 1:
				m._complete_level()
				if m.double_btn == null or not m.double_btn.visible:
					_fail("2x düğmesi çıkmadı")
				var k0: int = p.kor
				var dk: int = m._double_kor
				# Dokunmadan: akış devam eder (düğme süreyi en az DOUBLE_OFFER_T yapar)
				if m.level_adv_t < m.DOUBLE_OFFER_T - 0.01:
					_fail("şerit süresi kısa")
				m._on_double_pressed()
				if not m._double_wait:
					_fail("düğme reklamı başlatmadı")
				# Gerçek sahte reklamı bekleme: sonucu doğrudan ver
				m._on_ad_finished("double", true)
				if p.kor != k0 + dk or dk <= 0:
					_fail("2x Kor verilmedi: %d -> %d (+%d)" % [k0, p.kor, dk])
				m._on_ad_finished("double", true)
				m._on_double_pressed()
				m._on_ad_finished("double", true)
				if p.kor != k0 + dk:
					_fail("2x aynı bölümde iki kez verildi")
				step = 2
				t = 0.0
		2:
			# rewarded=false: Kor yok, akış sürer
			m._enter_ready()
			m._start_level(7)
			step = 3
			t = 1.0
		3:
			if m.state == 1:
				m._complete_level()
				var k0: int = p.kor
				m._on_double_pressed()
				m._on_ad_finished("double", false)
				if p.kor != k0 or m._double_wait:
					_fail("rewarded=false 2x verdi ya da akış durdu")
				step = 4
				t = 0.0
		4:
			# Yeni oyuncu: 2x düğmesi yok
			for i in p.level_stars.size():
				p.level_stars[i] = 0
			m._enter_ready()
			m._start_level(0)
			step = 5
			t = 1.0
		5:
			if m.state == 1:
				m._complete_level()
				if m.double_btn != null:
					_fail("ilk bölümlerde 2x düğmesi çıktı")
				step = 6
				t = 0.0
		6:
			# Masaüstü test modunda sahte reklam ödüllü biter (yerleşim adıyla)
			m.services.ad_finished.connect(func(pl: String, rw: bool) -> void: sim_got.append([pl, rw]))
			m._enter_ready()
			m.services.show_rewarded_ad("dchest")
			step = 7
			t = 0.0
		7:
			if t > 4.5:
				if m.services.test_mode and sim_got != [["dchest", true]]:
					_fail("test modu sahte reklamı: %s" % str(sim_got))
				_done()
				return true
	if t > 30.0:
		_fail("zaman aşımı adım %d" % step)
		_done()
		return true
	return false


func _done() -> void:
	if keep.size() > 0:
		var w := FileAccess.open(P.SAVE_PATH, FileAccess.WRITE)
		w.store_buffer(keep)
		w.close()
	print("REKLAM2 PASS" if ok else "REKLAM2 FAIL")
	quit(0 if ok else 1)
