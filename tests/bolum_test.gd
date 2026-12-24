extends SceneTree
## Bölüm yapısı testi (1.85: dünya başına 7 bölüm): her bölümün verisi tam, Bekçi her dünyanın sonunda,
## bilinmeyen bölüm türü yok; 1.84 ve öncesi kayıtlar (dünya başına 5) doğru yerlere taşınır,
## yeni eklenen bölümler açılabilir durumda.
## Çalıştırma: godot --headless -s res://tests/bolum_test.gd  → "BOLUM PASS" / "BOLUM FAIL"

const KINDS := ["rings", "gates", "storm", "chase", "lanterns", "fireflies", "wind", "updraft", "moving",
	"zigzag", "rainband", "moths", "icefall", "orbs", "vortex", "blooms", "geyser", "pendulum", "mill",
	"fog", "avalanche", "doors", "bat", "vines", "tumble", "mirror", "gas", "crystal", "saw", "magma"]

var ok := true


func _fail(msg: String) -> void:
	ok = false
	print("BOLUM FAIL: ", msg)


func _initialize() -> void:
	var L: Script = load("res://scripts/levels.gd")
	if L.COUNT != L.PER_WORLD * 7:
		_fail("bölüm sayısı tutmuyor")
	for g in L.COUNT:
		var d: Dictionary = L.data(g)
		if str(d["intro"]) == "" or (d["segs"] as Array).is_empty() or float(d["len"]) < 150.0:
			_fail("eksik bölüm verisi: %s" % L.title(g))
		for k in d["segs"]:
			if not KINDS.has(k):
				_fail("bilinmeyen tür %s (%s)" % [k, L.title(g)])
		if bool(d["boss"]) != (int(d["index"]) == L.PER_WORLD - 1):
			_fail("Bekçi yanlış yerde: %s" % L.title(g))
		L.goal3(g)
	if L.remap_old(0) != 0 or L.remap_old(3) != 3 or L.remap_old(4) != 6 or L.remap_old(5) != 7 or L.remap_old(34) != 48:
		_fail("eski dizin eşlemesi yanlış")
	# Eski kayıt: ilk dünya bitmiş (5 bölüm), 2-1 yarım
	var P: Script = load("res://scripts/progress.gd")
	var cfg := ConfigFile.new()
	var old: Array = []
	for i in 35:
		old.append(0)
	for i in 5:
		old[i] = 7
	cfg.set_value("stats", "levels", old)
	cfg.set_value("stats", "level_best", old.duplicate())
	cfg.save(P.SAVE_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P.BACKUP_PATH))
	var p = P.new()
	p.load_data()
	if p.level_stars.size() != L.COUNT:
		_fail("dizi boyu %d" % p.level_stars.size())
	if int(p.level_stars[6]) != 7 or int(p.level_stars[3]) != 7 or int(p.level_stars[4]) != 0 or int(p.level_stars[5]) != 0:
		_fail("eski yıldızlar yanlış taşındı: " + str(p.level_stars.slice(0, 8)))
	if not p.level_unlocked(4) or not p.level_unlocked(7):
		_fail("yeni bölüm ya da 2-1 kilitli")
	if p.level_next() != 4:
		_fail("sıradaki bölüm yeni 1-5 olmalı: %d" % p.level_next())
	# Yeni kayıt ikinci kez taşınmamalı
	p.save()
	var q = P.new()
	q.load_data()
	if int(q.level_stars[6]) != 7 or int(q.level_stars[4]) != 0:
		_fail("yeni düzendeki kayıt yeniden taşındı")
	print("BOLUM PASS" if ok else "BOLUM FAIL")
	quit(0 if ok else 1)
