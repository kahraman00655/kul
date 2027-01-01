extends SceneTree
## 2.13 eklemeleri: saat hilesi koruması (günlük sandık / seri / günün turu / köy armağanı),
## sandık geri sayım yazısı, bölümde nadir Kor bölüm bitince verilir, kalkan kaya ve girdapta korur,
## analitik izni onaya bağlı, paylaşım masaüstünde sessizce panoya düşer, final bölümü sandık verir.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/yeni213_test.gd  → "YENI213 PASS" / "YENI213 FAIL"

const Rewards := preload("res://scripts/rewards.gd")
const P := preload("res://scripts/progress.gd")

var m
var t := 0.0
var done := false
var ok := true


class FakeAnalytics:
	var consent := {}
	var enabled := true
	func set_consent(d: Dictionary) -> void:
		consent = d
	func set_analytics_collection_enabled(on: bool) -> void:
		enabled = on


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("YENI213 FAIL: ", msg)


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _checks() -> void:
	var p = m.progress
	# 1) Saat hilesi: görülen en geç zaman şimdiden 3 saat ilerideyse günlük ödüller beklenir
	var now := int(Time.get_unix_time_from_system())
	P.max_seen_unix = now + 3 * 3600
	p.dchest_day = ""
	p.streak_last = ""
	p.daily_date = ""
	if P.clock_ok():
		_fail("geri alınmış saat fark edilmedi")
	if p.dchest_claimable():
		_fail("saat geri alınınca günlük sandık açıldı")
	if p.streak_pending() != 0:
		_fail("saat geri alınınca seri ödülü verildi")
	var k0: int = p.kor
	p.finish_daily(10)
	if p.kor != k0:
		_fail("saat geri alınınca günün turu Kor verdi")
	P.max_seen_unix = now
	if not P.clock_ok():
		_fail("normal saat reddedildi")
	if p.streak_pending() == 0:
		_fail("normal saatte seri ödülü beklenmedi")
	# kayıt: görülen en geç zaman dosyaya yazılır
	p.save()
	var cfg := ConfigFile.new()
	cfg.load(P.SAVE_PATH)
	if int(cfg.get_value("stats", "max_seen", 0)) < now:
		_fail("max_seen kaydedilmedi")
	# köy armağanı: eski gün sırası ileride kalırsa verilmez
	var V: Script = load("res://scripts/village.gd")
	var v = V.new()
	v.levels["kulube"] = 1
	v.gift_day = V._today() + 2
	if v.gift_ready():
		_fail("saat geri alınınca köy armağanı hazır")
	v.gift_day = V._today() - 1
	if not v.gift_ready():
		_fail("yeni günde köy armağanı hazır değil")
	# 6) geri sayım yazısı
	var Menu: Script = load("res://scripts/menu.gd")
	var s1: String = Menu.dchest_wait_text({"hour": 18, "minute": 30, "second": 0})
	var s2: String = Menu.dchest_wait_text({"hour": 23, "minute": 20, "second": 0})
	if s1.find("6") < 0 or s2.find("40") < 0:
		_fail("geri sayım yanlış: %s / %s" % [s1, s2])
	# 4) bölüm modunda nadir Kor bekler, bölüm bitince verilir
	m._odul_reset()
	m.level_mode = true
	var k1: int = p.kor
	m._rare_collect(Rewards.RARE, m.fire.position)
	if p.kor != k1 or m.rare_pending != Rewards.value(Rewards.RARE):
		_fail("bölümde nadir Kor hemen verildi (kor %d, bekleyen %d)" % [p.kor - k1, m.rare_pending])
	m._odul_reset()
	if m.rare_pending != 0:
		_fail("yeni turda bekleyen nadir Kor sıfırlanmadı")
	m.level_mode = false
	m._rare_collect(Rewards.RARE, m.fire.position)
	if p.kor - k1 != Rewards.value(Rewards.RARE):
		_fail("serbest uçuşta nadir Kor verilmedi")
	var mn := _src("res://scripts/main.gd")
	if mn.find("kor_total := int(res[1]) + int(ch[\"kor\"]) + int(skill[1]) + rare_got") < 0:
		_fail("bölüm sonu nadir Kor'u eklemiyor")
	# 9) final bölümü sandık ve alev puanı
	var fin := mn.find("if level_info[\"final\"]:")
	var fin_end := mn.find("_start_finale()", fin)
	var seg := mn.substr(fin, fin_end - fin)
	if seg.find("level_chest(") < 0 or seg.find("add_flame_xp(") < 0:
		_fail("final bölümü sandık/alev puanı vermiyor")
	# 3) kalkan: kaya ve girdap hasarından önce _shield_blocks
	var gi := mn.find("var gh := GATE_HIT")
	if gi < 0 or mn.rfind("_shield_blocks(fire.position)", gi) < gi - 600:
		_fail("kaya darbesinde kalkan bakılmıyor")
	var vi := mn.find("temp -= VORTEX_HIT")
	if vi < 0 or mn.rfind("_shield_blocks(fp)", vi) < vi - 300:
		_fail("girdapta kalkan bakılmıyor")
	# kalkan gerçekten korur (eşya kalkanı)
	m.shield_hits = 1
	if not m._shield_blocks(m.fire.position) or m.shield_hits != 0:
		_fail("kalkan darbeyi tutmadı")
	# 2) analitik izni
	var fa := FakeAnalytics.new()
	var cl = m.crashlog
	cl._an_consent = -1   # masaüstünde services "izin gerekmiyor" der; burada bilinmiyor durumundan başla
	cl._on_analytics_ready(true, fa)
	if fa.enabled:
		_fail("onay belli olmadan analitik açık")
	cl.set_analytics_consent(false)
	if fa.enabled or bool(fa.consent.get("analytics_storage", true)):
		_fail("onay yokken analitik açık")
	cl.set_analytics_consent(true)
	if not fa.enabled or not bool(fa.consent.get("analytics_storage", false)) or bool(fa.consent.get("ad_storage", true)):
		_fail("onay varken analitik kapalı ya da reklam izni verildi")
	cl._an = null
	# 5) paylaşım: masaüstünde false, lambda yok
	var ST: Script = load("res://scripts/share_text.gd")
	if ST.share("x"):
		_fail("masaüstünde paylaşım açıldı sanıldı")
	if _src("res://scripts/share_text.gd").find("func(") >= 0:
		_fail("share_text.gd lambda içeriyor (4.7.2 kapanış çökmesi)")
	# 8) ön plan tek çizim tamponu
	if _src("res://scripts/foreground.gd").find("draw_") >= 0 and _src("res://scripts/foreground.gd").find("_tr.emit(self)") < 0:
		_fail("ön plan toplu çizilmiyor")


func _process(delta: float) -> bool:
	t += delta
	if t > 0.6 and not done:
		done = true
		_checks()
		print("YENI213 PASS" if ok else "YENI213 FAIL")
		quit(0 if ok else 1)
	return false
