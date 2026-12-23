extends SceneTree
## Ateş ruhları testi (1.90): her ruhun yeteneği sayısal etkisiyle, seviye 1-3 fiyatı, kayıt/yükleme,
## ruh seviyesi olmayan eski kaydın sorunsuz açılması, yetenek belirişinin 3 sn sınırı, sesler ve çeviriler.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/ruhlar_test.gd  → "RUHLAR PASS" / "RUHLAR FAIL"

const C := preload("res://scripts/companion.gd")
const P := preload("res://scripts/progress.gd")
const W := preload("res://scripts/wood.gd")

var m
var t := 0.0
var done := false
var ok := true


func _fail(msg: String) -> void:
	ok = false
	print("RUHLAR FAIL: ", msg)


func _near(a: float, b: float, msg: String, eps := 0.01) -> void:
	if absf(a - b) > eps:
		_fail("%s: %s != %s" % [msg, str(a), str(b)])


func _initialize() -> void:
	_static_checks()
	_save_checks()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _static_checks() -> void:
	# Her ruhun ayrı bir yeteneği ve nadirliği var
	var abs := {}
	for i in C.SPIRITS.size():
		abs[C.ability(i)] = true
		if not C.VALS.has(C.ability(i)):
			_fail("değer tablosu yok: " + C.ability(i))
		if C.desc(i, 1) == "" or C.desc(i, 3) == "":
			_fail("açıklama boş: %d" % i)
	if abs.size() != C.SPIRITS.size():
		_fail("iki ruh aynı yeteneği taşıyor")
	# Seviye 2/3 daha güçlü (fetch: aralık kısalır)
	for i in C.SPIRITS.size():
		var v1 := C.power(i, 1)
		var v3 := C.power(i, 3)
		if C.ability(i) == "fetch":
			if not (v3 < C.power(i, 2) and C.power(i, 2) < v1):
				_fail("Kıvılcım seviyeyle hızlanmıyor")
		elif C.ability(i) != "shield" and not (v3 > C.power(i, 2) and C.power(i, 2) > v1):
			_fail("seviye etkisi artmıyor: %s" % C.ability(i))
	_near(C.power(1, 1), 25.0, "Köz sv1")
	_near(C.power(1, 3), 45.0, "Köz sv3")
	_near(C.power(3, 1), 25.0, "Çıra sv1")
	_near(C.power(5, 1), 35.0, "Buzkıran sv1")
	_near(C.power(2, 1), 1.5, "Fener sv1")
	_near(C.val_if(0, 1, "kor"), -1.0, "Kıvılcım Kor yeteneği taşımamalı")
	# Fiyatlar: Yaygın 150/400, Nadir 190/500, Efsanevi 230/600; en üstte -1
	if C.upgrade_cost(0, 1) != 150 or C.upgrade_cost(0, 2) != 400 or C.upgrade_cost(0, 3) != -1:
		_fail("Yaygın fiyat yanlış: %d %d" % [C.upgrade_cost(0, 1), C.upgrade_cost(0, 2)])
	if C.upgrade_cost(3, 1) != 190 or C.upgrade_cost(3, 2) != 500:
		_fail("Nadir fiyat yanlış: %d %d" % [C.upgrade_cost(3, 1), C.upgrade_cost(3, 2)])
	if C.upgrade_cost(7, 1) != 230 or C.upgrade_cost(7, 2) != 600:
		_fail("Efsanevi fiyat yanlış: %d %d" % [C.upgrade_cost(7, 1), C.upgrade_cost(7, 2)])
	# Eski tur sonu Kor eki korunur (asama4 ile uyumlu)
	if C.kor_bonus(0) != 3 or C.kor_bonus(7) != 10:
		_fail("tur sonu Kor eki değişti")
	# Çeviriler: bütün yeni dizgeler 6 dilde
	var keys := ["Yaygın", "Nadir", "Efsanevi", "Sv %d", "Yakındaki odunu her %d sn'de sana getirir",
		"Turda kazandığın Kor'a +%%%d ekler", "Sıradaki engelin güvenli yolunu %s sn gösterir",
		"Güneş Patlaması %%%d daha hızlı dolar", "Isı %%15'in altına inince bölümde bir kez +%d°",
		"Soğuk ve buz hasarını %%%d azaltır", "Atılma ısı harcamaz, %%%d daha uzun korur",
		"Her bölümde ilk darbeyi emer", "Her bölümde ilk darbeyi emer, %d sn sonra yeniden dolar",
		"En üst seviye", "Ruhu yükselt: Sv %d · %d Kor", "Ruh kalkanı"]
	var en: Dictionary = load("res://scripts/lang.gd").EN
	for k in keys:
		if not en.has(k):
			_fail("EN çevirisi yok: " + k)
		elif (en[k] as String).count("%") != k.count("%") and not k.contains("%%"):
			_fail("EN biçim sayısı farklı: " + k)
	for code in ["de", "es", "pt", "ru", "id"]:
		var d: Dictionary = load("res://scripts/lang_%s.gd" % code).DICT
		for k in keys:
			if not d.has(k):
				_fail("%s çevirisi yok: %s" % [code, k])
	# Biçimlenen çeviriler hatasız dolmalı
	for k in keys:
		var s: String = en.get(k, k)
		if s.contains("%s"):
			s = s % "1.5"
		elif s.contains("%d · %d") or s.count("%d") == 2:
			s = s % [2, 150]
		elif s.contains("%d"):
			s = s % 25
		if s.contains("%d"):
			_fail("biçim dolmadı: " + k)


func _save_checks() -> void:
	var keep := FileAccess.get_file_as_bytes(P.SAVE_PATH) if FileAccess.file_exists(P.SAVE_PATH) else PackedByteArray()
	var keep_bak := FileAccess.get_file_as_bytes(P.BACKUP_PATH) if FileAccess.file_exists(P.BACKUP_PATH) else PackedByteArray()
	# Eski kayıt: ruh seviyeleri alanı yok → hepsi seviye 1, diğer alanlar okunur
	var cfg := ConfigFile.new()
	cfg.set_value("score", "best_m", 2000)
	cfg.set_value("look", "companion", 5)
	cfg.set_value("kor", "total", 1234)
	cfg.save(P.SAVE_PATH)
	var a = P.new()
	a.load_data()
	if a.companion != 5 or a.kor != 1234:
		_fail("eski kayıt okunamadı: ruh %d Kor %d" % [a.companion, a.kor])
	for i in C.SPIRITS.size():
		if a.spirit_level(i) != 1:
			_fail("eski kayıtta ruh %d seviyesi 1 değil" % i)
	# Yükselt: Kor düşer, seviye artar, kaydedilir; kilitli ruh yükselmez; en üstte durur
	a.kor = 1000
	if not a.buy_spirit(5):
		_fail("Buzkıran yükseltilemedi")
	if a.kor != 1000 - 190 or a.spirit_level(5) != 2:
		_fail("yükseltme sonrası Kor/seviye yanlış: %d %d" % [a.kor, a.spirit_level(5)])
	if a.buy_spirit(7):
		_fail("kilitli İlk Alev yükseltildi")
	if not a.buy_spirit(5) or a.spirit_level(5) != 3 or a.kor != 1000 - 190 - 500:
		_fail("seviye 3 alınamadı")
	if a.buy_spirit(5):
		_fail("seviye 3'ün üstüne çıktı")
	a.kor = 100
	if a.buy_spirit(0):
		_fail("Kor yetmezken yükseltildi")
	var b = P.new()
	b.load_data()
	if b.spirit_level(5) != 3 or b.spirit_level(0) != 1 or b.kor != 1000 - 190 - 500:
		_fail("ruh seviyesi kayıttan dönmedi: %d %d" % [b.spirit_level(5), b.kor])
	# Bozuk değer: aralığa çekilir
	cfg = ConfigFile.new()
	cfg.set_value("look", "spirit_lv", {0: 9, 1: -2})
	cfg.save(P.SAVE_PATH)
	var c = P.new()
	c.load_data()
	if c.spirit_level(0) != 3 or c.spirit_level(1) != 1:
		_fail("bozuk ruh seviyesi düzeltilmedi")
	# Gerçek kaydı geri koy
	_restore(P.SAVE_PATH, keep)
	_restore(P.BACKUP_PATH, keep_bak)


func _restore(path: String, bytes: PackedByteArray) -> void:
	if bytes.is_empty():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _clear() -> void:
	for w in m.woods:
		w.queue_free()
	m.woods.clear()
	for h in m.hazards:
		h.queue_free()
	m.hazards.clear()
	for o in m.obstacles:
		o.queue_free()
	m.obstacles.clear()
	m.segments.pillars.clear()
	m.boss_t = 0.0


## Ruhu seç ve bölüm/tur başı durumunu kur
func _use(kind: int, lv: int) -> void:
	m.companion.kind = kind
	m.progress.spirit_lv[kind] = lv
	m._comp_reset_level()
	m.companion.cue_cd = 0.0
	m.run_intro_t = 0.0


func _game_checks() -> void:
	m.progress.life["runs"] = 10
	m.progress.tutorial_done = true
	m._start()
	m.newbie_bounce = 0
	m.skin = 0
	m.run_intro_t = 0.0
	_clear()
	var fp: Vector2 = m.fire.position
	# --- Kıvılcım: yakındaki odunu getirir, sonraki 9 sn (sv3: 5 sn) sonra
	_use(0, 1)
	m.comp_fetch_cd = 0.0
	m._add_wood(fp.x + 150.0, fp.y, W.Fuel.DRY)
	var w = m.woods[m.woods.size() - 1]
	m._update_comp(0.016)
	if not w.has_meta("buddy"):
		_fail("Kıvılcım odunu getirmedi")
	_near(m.comp_fetch_cd, 9.0, "Kıvılcım bekleme")
	if not m.companion.run_visible():
		_fail("yetenek tetiklenince ruh belirmedi")
	_use(0, 3)
	m.comp_fetch_cd = 0.0
	m._add_wood(fp.x + 120.0, fp.y + 30.0, W.Fuel.DRY)
	m._update_comp(0.016)
	_near(m.comp_fetch_cd, 5.0, "Kıvılcım sv3 bekleme")
	_clear()
	# --- Beliriş sınırı: 3 sn içinde ikinci kez belirmez
	_use(0, 1)
	if not m.companion.cue() or m.companion.cue():
		_fail("beliriş 3 sn sınırı çalışmıyor")
	m.companion.cue_cd = 0.0
	# --- Köz: tur sonu ek Kor %25 (yalnızca Köz)
	_near(C.val_if(1, 1, "kor"), 25.0, "Köz ek Kor")
	_near(C.val_if(1, 2, "kor"), 35.0, "Köz sv2 ek Kor")
	# --- Çıra: Güneş Patlaması %25 daha hızlı dolar
	_use(0, 1)
	m.sun_charge = 0.0
	m._add_sun_charge(1.0)
	var base_charge: float = m.sun_charge
	_use(3, 1)
	m.sun_charge = 0.0
	m._add_sun_charge(1.0)
	_near(m.sun_charge, base_charge * 1.25, "Çıra dolma hızı")
	_use(3, 3)
	m.sun_charge = 0.0
	m._add_sun_charge(1.0)
	_near(m.sun_charge, base_charge * 1.45, "Çıra sv3 dolma hızı")
	m.sun_charge = 0.0
	# --- Buzkıran: soğuk/buz hasarı %35 az, diğer ruhlarda tam
	_use(0, 1)
	_near(m._ice_mult(), 1.0, "buz çarpanı (Kıvılcım)")
	_use(5, 1)
	_near(m._ice_mult(), 0.65, "Buzkıran sv1 buz çarpanı")
	_use(5, 3)
	_near(m._ice_mult(), 0.45, "Buzkıran sv3 buz çarpanı")
	# --- Gölge: atılma ısı harcamaz, koruma 0,3 → 0,4 sn (eski atılma: Isı = güç kapalı)
	m.heat_power = false
	_use(0, 1)
	m.temp = 50.0
	m.dash_cd = 0.0
	m._dash()
	_near(m.temp, 50.0 - m.DASH_COST, "normal atılma ısı bedeli")
	_near(m.dash_t, 0.3, "normal atılma süresi")
	_use(6, 1)
	m.temp = 50.0
	m.dash_cd = 0.0
	m._dash()
	_near(m.temp, 50.0, "Gölge atılması ısı harcadı")
	_near(m.dash_t, 0.399, "Gölge atılma süresi")
	m.dash_t = 0.0
	# Isı = güç açık: Gölge alev atılımının bedelini yarıya indirir
	m.heat_power = true
	_use(0, 1)
	m.boost_t = 0.0
	m.dash_cd = 0.0
	m.temp = m.temp_max * 0.9
	var full_cost: float = m.boost_cost()
	_use(6, 1)
	_near(m.boost_cost(), full_cost * 0.5, "Gölge alev atılımı yarı bedel")
	m.dash_t = 0.0
	m.boost_t = 0.0
	# --- İlk Alev: bölüm başında bir kalkan; ilk darbeyi emer, ikinciyi değil
	_use(7, 1)
	m.shield_hits = 0
	m.pw_time["shield"] = 0.0
	if m.comp_shield != 1:
		_fail("İlk Alev kalkanı kurulmadı")
	if not m._shield_blocks(fp):
		_fail("İlk Alev ilk darbeyi emmedi")
	if m._shield_blocks(fp):
		_fail("İlk Alev ikinci darbeyi de emdi")
	m._update_comp(100.0)
	if m.comp_shield != 0:
		_fail("İlk Alev sv1 kalkanı yeniden doldu")
	_use(7, 2)
	m._shield_blocks(fp)
	_near(m.comp_shield_cd, 60.0, "İlk Alev sv2 dolma süresi")
	m._update_comp(61.0)
	if m.comp_shield != 1:
		_fail("İlk Alev sv2 kalkanı dolmadı")
	_use(0, 1)
	if m.comp_shield != 0:
		_fail("başka ruhta ruh kalkanı var")
	# --- Kömürcük: ısı %15'in altında bir kez +25°; Son kıvılcımın hemen ardından gelmez
	_use(4, 1)
	m.start_m = m.meters - 50.0
	m.temp = m.temp_max * 0.10
	m.rescue_at = m.run_seconds   # Son kıvılcım az önce geldi
	m._update_comp(0.016)
	_near(m.temp, m.temp_max * 0.10, "Kömürcük Son kıvılcımla üst üste bindi")
	m.rescue_at = m.run_seconds - 5.0
	m._update_comp(0.016)
	_near(m.temp, m.temp_max * 0.10 + 25.0, "Kömürcük kurtarması")
	m.temp = m.temp_max * 0.10
	m._update_comp(0.016)
	_near(m.temp, m.temp_max * 0.10, "Kömürcük ikinci kez kurtardı")
	_use(4, 3)
	m.temp = m.temp_max * 0.10
	m.rescue_at = -99.0
	m._update_comp(0.016)
	_near(m.temp, m.temp_max * 0.10 + 45.0, "Kömürcük sv3 kurtarması")
	m.temp = 80.0
	# --- Fener: sıradaki geçidin boşluk hizasına 1,5 sn çizgi
	_clear()
	_use(2, 1)
	m.companion.guide_t = 0.0
	m.segments.add_pillar(m.view.x + 80.0, 520.0, 300.0)
	m._update_comp(0.016)
	_near(m.companion.guide_t, 1.5, "Fener çizgi süresi")
	_near(m.companion.guide_b.y, 520.0, "Fener çizgisi boşluk hizasında değil")
	if not m.companion.run_visible():
		_fail("Fener çizgisi görünmüyor")
	_use(2, 3)
	m.companion.guide_t = 0.0
	m.segments.add_pillar(m.view.x + 200.0, 600.0, 300.0)
	m._update_comp(0.016)
	_near(m.companion.guide_t, 2.7, "Fener sv3 çizgi süresi")
	_use(0, 1)
	m.companion.guide_t = 0.0
	m.segments.add_pillar(m.view.x + 300.0, 600.0, 300.0)
	m._update_comp(0.016)
	if m.companion.guide_t > 0.0:
		_fail("Fener olmayan ruh çizgi çizdi")
	_clear()
	# --- Sesler
	for id in ["spirit", "spirit_guard"]:
		if not m.sfx._streams.has(id):
			_fail("ses yok: " + id)
	for i in C.SPIRITS.size():
		if not m.sfx._streams.has(str(C.SPIRITS[i]["snd"][0])):
			_fail("ruh sesi tanımsız: %d" % i)
	# --- Menü: ruh bilgi satırı nadirlik ve seviyeyi gösterir
	var info: String = C.info_text(m.progress, 5)
	if not info.contains(C.rarity_name(5)) or not info.contains(C.desc(5, m.progress.spirit_level(5))):
		_fail("ruh bilgi satırı eksik: " + info)


func _process(delta: float) -> bool:
	t += delta
	if t < 0.5:
		return false
	if not done:
		done = true
		_game_checks()
		# Turu birkaç kare çalıştır: yeni kodda betik hatası olmamalı
		_use(2, 1)
		return false
	if t < 2.5:
		return false
	print("RUHLAR PASS" if ok else "RUHLAR FAIL")
	quit()
	return true
