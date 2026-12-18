extends SceneTree
## Reklam köprüsü testi (masaüstünde, gerçek AdMob olmadan): betik derlenir; başlatılmadan
## gösterim denemesi güvenle false döner; yükleme hatalarında yeniden deneme süresi ikiye katlanır
## ve 300 sn ile sınırlanır; bayat reklam kontrolü; release (testmode yok) gerçek birimleri seçer.
## Çalıştırma: godot --headless -s res://tests/reklam_test.gd  → "REKLAM PASS" / "REKLAM FAIL"

var ok := true


func _fail(msg: String) -> void:
	ok = false
	print("REKLAM FAIL: ", msg)


func _initialize() -> void:
	var sc: Script = load("res://scripts/admob_bridge.gd")
	if sc == null or not sc.can_instantiate():
		_fail("admob_bridge.gd derlenmedi")
		print("REKLAM FAIL")
		quit(1)
		return
	var b: Node = sc.new()
	# _ready çağrılmasın (gerçek UMP yok): ağaca eklemeden dene
	if b.show_rewarded("revive") or b.show_inter() or b.is_ready("kor"):
		_fail("başlatılmamışken reklam gösterilmeye çalışıldı")
	var waits: Array = []
	for i in 6:
		var before := Time.get_ticks_msec()
		b._schedule_retry("kor")
		waits.append(int(round((int(b._retry["kor"]) - before) / 1000.0)))
	if waits != [30, 60, 120, 240, 300, 300]:
		_fail("geri çekilme hatalı: " + str(waits))
	b._loaded_at["kor"] = Time.get_ticks_msec() - b.AD_MAX_AGE_MS - 1000
	if b._fresh("kor"):
		_fail("bayat reklam taze sayıldı")
	b._loaded_at["kor"] = Time.get_ticks_msec()
	if not b._fresh("kor"):
		_fail("yeni reklam bayat sayıldı")
	b.use_test_ids = false
	if not b.unit("revive").begins_with("ca-app-pub-5211518223864057/"):
		_fail("release gerçek reklam birimini seçmiyor")
	b.use_test_ids = true
	if not b.unit("revive").begins_with("ca-app-pub-3940256099942544/"):
		_fail("test derlemesi test birimini seçmiyor")
	b.free()
	print("REKLAM PASS" if ok else "REKLAM FAIL")
	quit(0 if ok else 1)
