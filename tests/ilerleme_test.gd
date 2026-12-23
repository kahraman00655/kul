extends SceneTree
## İlerleme testi (aşama 7): yeni yükseltmeler (Kor bereketi, Güneş ateşi, Küllerden doğuş) oyunu gerçekten
## etkiler; macera görevleri bölüm bitince ilerler ve ödül verir; yeni alanlar kaydedilip yeniden yüklenir;
## eski (save_ver'siz) kayıt sorunsuz açılır.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/ilerleme_test.gd  → "ILERLEME PASS" / "ILERLEME FAIL"

const P := preload("res://scripts/progress.gd")

var m
var ok := true
var keep := PackedByteArray()
var phase := 0
var t := 0.0
var cleared := 0
var kor_before := 0


func _fail(msg: String) -> void:
	ok = false
	print("ILERLEME FAIL: ", msg)


func _initialize() -> void:
	keep = FileAccess.get_file_as_bytes(P.SAVE_PATH) if FileAccess.file_exists(P.SAVE_PATH) else PackedByteArray()
	_static_checks()
	_collection_check()
	_migration_check()
	# Temiz oyuncu: ilk dünya kalp harcamaz, öğretici bitmiş
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P.SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P.BACKUP_PATH))
	var a = P.new()
	a.load_data()
	a.tutorial_done = true
	a.intro_seen = true
	a.welcome_done = true
	a.save()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


## Yükseltmeler: satın al, etki değeri değişsin
func _static_checks() -> void:
	var a = P.new()
	a.load_data()
	a.kor = 100000
	for k in a.levels.keys():
		a.levels[k] = 0
	var ids := []
	for u: Dictionary in P.UPGRADES:
		ids.append(u["id"])
		if not ["isi", "toplama", "ucus", "destek"].has(u["cat"]):
			_fail("kategori yok: " + str(u["id"]))
		if int(u["base"]) < 40 or int(u["base"]) > 70:
			_fail("taban fiyat 40-70 dışında: " + str(u["id"]))
	for id in ["kor", "ability", "revive"]:
		if not ids.has(id):
			_fail("yeni yükseltme yok: " + id)
	var km0: float = a.kor_mult()
	var kr0: int = a.kor_for_run(800)
	var am0: float = a.ability_mult()
	var fr0: int = a.free_revives()
	if not a.buy("kor") or not a.buy("ability") or not a.buy("revive"):
		_fail("yeni yükseltme alınamadı")
	print("ILERLEME kor_mult %.2f -> %.2f, kor_for_run(800) %d -> %d, ability %.2f -> %.2f, free_revives %d -> %d" % [km0, a.kor_mult(), kr0, a.kor_for_run(800), am0, a.ability_mult(), fr0, a.free_revives()])
	if not is_equal_approx(a.kor_mult(), km0 + 0.08) or a.kor_for_run(800) <= kr0:
		_fail("Kor bereketi Kor'u artırmadı")
	if not is_equal_approx(a.ability_mult(), am0 + 0.1):
		_fail("Güneş ateşi dolum hızını artırmadı")
	if fr0 != 0 or a.free_revives() != 1 or a.free_revive_heat() != 75.0:
		_fail("Küllerden doğuş ücretsiz devam vermedi")
	if a.kor_bonus(100) != 8:
		_fail("kor_bonus(100) != 8: %d" % a.kor_bonus(100))
	# Küllerden doğuş en çok 1 seviye; diğerleri 5
	if a.buy("revive") or a.level("revive") != 1 or a.can_buy("revive"):
		_fail("Küllerden doğuş tavanı 1 değil (lv=%d)" % a.level("revive"))
	for i in 6:
		a.buy("kor")
	if a.level("kor") != 5 or not is_equal_approx(a.kor_mult(), 1.4):
		_fail("Kor bereketi tavanı 5 değil")
	var costs := []
	for lv in 5:
		costs.append(int(65 * pow(lv + 1, 1.6)))
	print("ILERLEME Kor bereketi fiyatları: ", costs, "  Güneş ateşi ilk: ", int(55), "  Küllerden doğuş: ", 70)
	# Alev seviyesi: yeni yükseltmeler eski 40'lık tavanı küçültmez
	var b = P.new()
	for k in b.levels.keys():
		b.levels[k] = 0
	for k in ["start", "decay", "wood", "wind", "reach", "sight", "power", "buddy"]:
		b.levels[k] = 5
	if b._upgrade_level() != P.FIRE_LEVEL_MAX:
		_fail("eski 8 yükseltme tam iken alev seviyesi tavanda değil")
	# Görev seçimi: macera ve serbest uçuş sırayla, yapılamayanlar elenir
	var c = P.new()   # kayıtsız yeni oyuncu: yalnız ilk bölüm açık
	for i in 20:
		var d: Dictionary = c.roll_challenge(i, true)
		if str(d.get("mode", "")) != "level":
			_fail("macera seçimi serbest uçuş görevi verdi")
		if ["lv_boss", "lv_risky", "lv_special"].has(str(d["id"])):
			_fail("yeni oyuncuya yapılamaz görev: " + str(d["id"]))
		if str(c.roll_challenge(i, false).get("mode", "")) == "level":
			_fail("serbest seçim macera görevi verdi")
	# Her macera görevi: bölüm istatistiği finish_run'a gelince tamamlanır ve Kor verir
	var e = P.new()
	e.load_data()
	for d: Dictionary in P.CHALLENGES:
		if str(d.get("mode", "")) != "level":
			continue
		e.daily = {"key": e._day_key(), "id": d["id"], "progress": 0, "done": false}
		var k0: int = e.kor
		var st := {"meters": 50, "score": 0}
		st[d["stat"]] = int(d["day"])
		e.finish_run(0, st)
		if not bool(e.daily["done"]) or e.kor - k0 < P.DAILY_REWARD:
			_fail("macera görevi tamamlanmadı: %s %s" % [d["id"], str(e.daily)])
	print("ILERLEME macera görevleri tamam, lv_life=", e.lv_life)
	var level_n := 0
	for d: Dictionary in P.CHALLENGES:
		if str(d.get("mode", "")) == "level":
			level_n += 1
	if level_n < 7:
		_fail("macera görev şablonu az: %d" % level_n)


## Koleksiyon: her alevin, ruhun ve Bekçi kupasının bir açılma yolu var
func _collection_check() -> void:
	var FireS = load("res://scripts/fire.gd")
	var Comp = load("res://scripts/companion.gd")
	var Trophy = load("res://scripts/trophy_row.gd")
	var mem := []
	for mm: Dictionary in P.MEMORIES:
		mem.append(int(mm["skin"]))
	for i in FireS.SKINS.size():
		var how: bool = i == 0 or mem.has(i) or [P.PREMIUM_SKIN, P.STREAK_SKIN, P.STAR_SKIN, P.XMAS_SKIN].has(i)
		if not how:
			_fail("alevin açılma yolu yok: %d" % i)
	for i in Comp.SPIRITS.size():
		var need: Array = Comp.SPIRITS[i]["need"]
		if not ["", "best_m", "runs", "fuel", "coal", "finale"].has(str(need[0])):
			_fail("ruhun koşulu sayılmıyor: %d %s" % [i, str(need)])
	if Trophy.COUNT != P.LevelsScript.COUNT / P.LevelsScript.PER_WORLD:
		_fail("kupa sayısı dünya sayısına eşit değil")
	print("ILERLEME koleksiyon: %d alev, %d ruh, %d kupa açılabilir" % [FireS.SKINS.size(), Comp.SPIRITS.size(), Trophy.COUNT])


## Eski kayıt: save_ver yok, yükseltmelerde yeni anahtarlar yok, görevde id yok
func _migration_check() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("kor", "total", 777)
	cfg.set_value("kor", "levels", {"start": 3, "decay": 2, "wood": 1, "wind": 0, "reach": 4, "sight": 0, "power": 1, "buddy": 2})
	cfg.set_value("tasks", "daily", {"key": P.new()._day_key(), "progress": 99, "done": false})
	cfg.set_value("boss", "beaten", [0, 2])
	cfg.save(P.SAVE_PATH)
	var a = P.new()
	a.load_data()
	if a.kor != 777 or a.level("start") != 3 or a.level("reach") != 4 or a.level("kor") != 0 or a.level("revive") != 0:
		_fail("eski kayıt yükseltmeleri bozuldu: %s" % str(a.levels))
	if a.save_ver != P.SAVE_VER or not a.daily.has("id") or int(a.daily["progress"]) != 0:
		_fail("göç çalışmadı: ver=%d daily=%s" % [a.save_ver, str(a.daily)])
	if int(a.lv_life["clears"]) != 0 or a.bosses_beaten != [0, 2]:
		_fail("eski kayıtta yeni sayaçlar varsayılana dönmedi")
	a.save()
	var cfg2 := ConfigFile.new()
	cfg2.load(P.SAVE_PATH)
	if int(cfg2.get_value("meta", "save_ver", 0)) != P.SAVE_VER:
		_fail("save_ver yazılmadı")
	print("ILERLEME göç: save_ver %d, daily %s" % [a.save_ver, str(a.daily)])


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				var pr = m.progress
				pr.kor = 5000
				pr.buy("revive")
				pr.buy("ability")
				pr.buy("ability")
				# Bugünün görevlerini macera görevlerine sabitle
				pr.daily = {"key": pr._day_key(), "id": "lv_clear", "progress": 0, "done": false}
				pr.weekly = {"key": pr._week_key(), "id": "lv_embers", "progress": 0, "done": false}
				pr.save()
				kor_before = pr.kor
				m._start_level(0)
				phase = 1
				t = 0.0
		1:
			if m.state == m.State.PLAYING and t > 1.0:
				# Güneş ateşi: 1 birimlik dolum 1.2 olmalı
				m.sun_charge = 0.0
				m._add_sun_charge(1.0)
				print("ILERLEME güneş dolumu (ability 2): %.2f" % m.sun_charge)
				if not is_equal_approx(m.sun_charge, 1.2):
					_fail("Güneş ateşi oyunda dolumu hızlandırmadı: %.2f" % m.sun_charge)
				m.sun_charge = 0.0
				if m.free_revive_left != 1:
					_fail("bölüm başında ücretsiz devam yok")
				var inv := int(m.progress.inventory["revive"])
				m.temp = 0.0
				m._die()
				if not m.awaiting_revive or not m.revive_btn_item.visible:
					_fail("ücretsiz devam teklifi çıkmadı")
				m._use_revive_item()
				print("ILERLEME ücretsiz devam: durum=%d ısı=%.0f kalan=%d" % [m.state, m.temp, m.free_revive_left])
				if m.state != m.State.PLAYING or m.free_revive_left != 0 or m.temp < 74.0 or int(m.progress.inventory["revive"]) != inv:
					_fail("ücretsiz devam çalışmadı")
				phase = 2
				t = 0.0
		2:
			if m.state == m.State.PLAYING and t > 0.5:
				m.level_embers = 25
				m.level_hits = 0
				var k0: int = m.progress.kor
				m._complete_level()
				cleared += 1
				print("ILERLEME bölüm bitti %d: günlük %s  haftalık %s  Kor +%d" % [cleared, str(m.progress.daily), str(m.progress.weekly), m.progress.kor - k0])
				phase = 3
				t = 0.0
		3:
			if t > 0.3:
				if cleared < 3:
					m._advance_level()
					phase = 2
					t = 0.0
				else:
					_finish()
					return true
	if t > 30.0:
		_fail("zaman aşımı (faz %d, durum %d)" % [phase, m.state])
		_finish()
		return true
	return false


func _finish() -> void:
	var pr = m.progress
	if not bool(pr.daily["done"]) or int(pr.daily["progress"]) != 3:
		_fail("'3 bölüm bitir' görevi tamamlanmadı: %s" % str(pr.daily))
	if int(pr.weekly["progress"]) != 75:
		_fail("kor tozu görevi ilerlemedi: %s" % str(pr.weekly))
	if int(pr.lv_life["clears"]) != 3 or int(pr.lv_life["nohit"]) != 3 or int(pr.lv_life["embers"]) != 75:
		_fail("bölüm sayaçları yanlış: %s" % str(pr.lv_life))
	if pr.kor - kor_before < P.DAILY_REWARD:
		_fail("görev ödülü verilmedi")
	# Kayıt ve yeniden yükleme
	var b = P.new()
	b.load_data()
	if b.lv_life != pr.lv_life or b.daily != pr.daily or b.weekly != pr.weekly or b.level("revive") != 1 or b.level("ability") != 2 or b.kor != pr.kor or b.save_ver != P.SAVE_VER:
		_fail("yeniden yüklemede kayboldu: %s / %s" % [str(b.lv_life), str(b.daily)])
	print("ILERLEME lv_life=%s kor=%d" % [str(b.lv_life), b.kor])
	if keep.size() > 0:
		var w := FileAccess.open(P.SAVE_PATH, FileAccess.WRITE)
		w.store_buffer(keep)
		w.close()
	print("ILERLEME PASS" if ok else "ILERLEME FAIL")
	quit(0 if ok else 1)
