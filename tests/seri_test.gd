extends SceneTree
## Ateş serisi testi: 7. gün ödülü önceki 6 günün toplamından büyük, kalkan + sönmeme koruması verir,
## bir gün kaçırınca seri 1. güne döner, aynı gün ikinci kez alınamaz.
## Çalıştırma: godot --headless -s res://tests/seri_test.gd  → "SERI PASS" / "SERI FAIL"

var ok := true


func _fail(msg: String) -> void:
	ok = false
	print("SERI FAIL: ", msg)


func _initialize() -> void:
	var P: Script = load("res://scripts/progress.gd")
	var k: Array = P.STREAK_KOR
	var six := 0
	for i in 6:
		six += int(k[i])
	if int(k[6]) <= six:
		_fail("7. gün (%d) ilk 6 günden (%d) büyük değil" % [int(k[6]), six])
	var p = P.new()
	p.load_data()
	var yday := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400)
	p.streak_day = 6
	p.streak_last = yday
	var kor0: int = p.kor
	var sh0 := int(p.inventory.get("shield", 0))
	var rv0 := int(p.inventory.get("revive", 0))
	if p.streak_pending() != 7:
		_fail("dünden sonra 7. gün beklenirdi: %d" % p.streak_pending())
	var line: String = p.claim_streak()
	if p.kor - kor0 != int(k[6]):
		_fail("7. gün Kor yanlış: %d" % (p.kor - kor0))
	if int(p.inventory.get("shield", 0)) != sh0 + 1 or int(p.inventory.get("revive", 0)) != rv0 + 1:
		_fail("7. gün güçleri verilmedi")
	if not p.skins_owned.has(P.STREAK_SKIN):
		_fail("Şafak alevi açılmadı")
	if p.claim_streak() != "":
		_fail("aynı gün ikinci kez alındı")
	# Kaçırılan gün: seri baştan
	p.streak_day = 3
	p.streak_last = Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 3 * 86400)
	if p.streak_pending() != 1:
		_fail("gün kaçırınca seri sıfırlanmadı")
	print("SERI ", line)
	print("SERI PASS" if ok else "SERI FAIL")
	quit(0 if ok else 1)
