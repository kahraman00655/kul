extends SceneTree
## "Bir daha dene" testi (1.96):
##  - bölümler %80 uzunlukta, olay sayısı aynı; süre hedefleri x0.8, kor toplama hedefleri x0.85
##  - sönünce kısa an (DEATH_BEAT), sonra sade ekran; dokununca aynı bölüm <= 1,2 sn içinde yeniden uçar
##  - yeniden denemede HAZIR durumu, dünya kartı, açılış yazısı ve görülmüş yazılar yok
##  - devam teklifi geri sayım değil ikincil düğme (beklerken kendiliğinden kapanmaz)
##  - 1.97 kalp girişte gider: sönmek kalp almaz, 3 dk içinde yeniden deneme bedava, süre geçince kalp yoksa kutu
##  - her sönüş ara reklam sayacını tam bir kez ilerletir (hızlı denemeler reklamı sıklaştırmaz)
##  - serbest uçuşta da aynı hızlı deneme
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/tekrar_test.gd  → "TEKRAR PASS" / "TEKRAR FAIL"

const G := 16   # 3-3: kalp harcanan bölüm
const SEG_TEXT := "Fırtına!\nEngeller sıklaşıyor, dayan"

var m
var L: Script
var ok := true
var gt := 0.0   # oyun zamanı (ölçek uygulanmış)


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	_run.call_deferred()


func _fail(msg: String) -> void:
	ok = false
	print("TEKRAR FAIL: ", msg)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _static_checks() -> void:
	L = load("res://scripts/levels.gd")
	for g in [0, 6, 16, 27, 48]:
		var raw := float(L.WORLDS[L.world_of(g)]["len"][L.index_in_world(g)])
		var d: Dictionary = L.data(g)
		if absf(float(d["len"]) - roundf(raw * 0.8)) > 0.5:
			_fail("%s uzunluğu x0.8 değil: %d (eski %d)" % [L.title(g), int(d["len"]), int(raw)])
		var raw_segs: Array = L.WORLDS[L.world_of(g)]["segs"][L.index_in_world(g)]
		if (d["segs"] as Array).size() < raw_segs.size():
			_fail("%s olay sayısı azaldı" % L.title(g))
	for g in L.TYPES:
		var raw: Dictionary = L.TYPES[g]
		var t: Dictionary = L.type_of(int(g))
		if raw.has("t") and absf(float(t["t"]) - roundf(float(raw["t"]) * 0.8)) > 0.5:
			_fail("%s süre hedefi x0.8 değil: %s" % [L.title(int(g)), str(t["t"])])
		if str(raw["kind"]) == "collect" and int(t["n"]) != int(roundf(float(raw["n"]) * 0.85)):
			_fail("%s kor hedefi x0.85 değil: %s" % [L.title(int(g)), str(t["n"])])
	print("TEKRAR uzunluk 1-1=%d 3-3=%d 7-7=%d" % [int(L.data(0)["len"]), int(L.data(16)["len"]), int(L.data(48)["len"])])


## Sön, ilk izin verilen anda dokun; dokunuştan uçuşa kadar geçen oyun zamanını döndür.
## Bu sürede HAZIR durumu görülürse hata
func _die_and_tap(expect_offer: bool, wait_extra := 0.0, check_panel := false) -> float:
	m.temp = 0.0
	var t := 0.0
	var waited := 0.0
	var saw_ready := false
	var offer_seen := false
	while t < 12.0:
		await process_frame
		var dt: float = m.get_process_delta_time()
		t += dt
		if m.state == m.State.READY:
			saw_ready = true
		if m.state == m.State.DEAD:
			if m.awaiting_revive and m.revive_box.visible and m.retry_btn.visible:
				offer_seen = true
			if m.dead_time > m.DEATH_BEAT + 0.02:
				if waited < wait_extra:
					waited += dt
					continue
				if check_panel:
					check_panel = false
					_check_panel()
				m._on_press()
		if m.state == m.State.PLAYING and t > 0.05:
			break
	if saw_ready:
		_fail("yeniden denemede hazır ekranı göründü")
	if expect_offer and not offer_seen:
		_fail("devam teklifi sade ekranda ikincil düğme olarak görünmedi")
	if m.state != m.State.PLAYING:
		_fail("dokununca yeniden başlamadı (state=%d)" % m.state)
	return t - waited


func _check_panel() -> void:
	if not m.result_panel.visible or not m.retry_btn.visible or not m.qd_tap.visible:
		_fail("sade sonuç ekranı yok")
	if m.res_stats.visible or m.res_pass.visible or m.res_goal.visible:
		_fail("sonuç ekranı sade değil")
	if m.res_extra.text.find("%") < 0:
		_fail("ilerleme yüzdesi yok: " + m.res_extra.text)


func _run() -> void:
	await _frames(40)
	_static_checks()
	var p = m.progress
	p.life["runs"] = 10
	p.tutorial_done = true
	p.paid = true
	for i in L.COUNT:
		if int(p.level_stars[i]) == 0:
			p.level_stars[i] = 1
	p.hearts = 3
	p.hearts_t = int(Time.get_unix_time_from_system())
	m.autoplay = false
	# İlk giriş: kart ve açılış yazısı normal
	m._enter_ready()
	m._start_level(G)
	await _frames(45)
	if m.state != m.State.PLAYING:
		_fail("bölüm başlamadı")
	if not m.world_card.visible:
		_fail("ilk girişte bölüm kartı yok")
	if absf(m.level_len - roundf(float(L.WORLDS[2]["len"][2]) * 0.8)) > 0.5:
		_fail("level_len x0.8 değil: %d" % int(m.level_len))
	m.world_card.hide()
	m._banner_until = 0.0
	m._show_banner(m.tr(SEG_TEXT), true)
	if p.hearts_now() != 2:
		_fail("bölüme girişte kalp gitmedi: %d" % p.hearts_now())
	# 1) Devam teklifiyle sönüş (koruma var): dokun -> teklifi geç, yeniden deneme bedava
	p.inventory["revive"] = 1
	m.revived = false
	m.level_try_t = 20.0
	var h0: int = p.hearts_now()
	var ads0: int = p.runs_since_ad
	var dt1 := await _die_and_tap(true)
	print("TEKRAR teklifli deneme: %.2f sn" % dt1)
	if dt1 > 1.2:
		_fail("sönüşten uçuşa %.2f sn" % dt1)
	if p.hearts_now() != h0:
		_fail("yeniden deneme kalp aldı: %d -> %d" % [h0, p.hearts_now()])
	if int(p.inventory["revive"]) != 1:
		_fail("teklif geçilince koruma harcandı")
	if p.runs_since_ad != ads0 + 1:
		_fail("ara reklam sayacı %d -> %d (tam 1 olmalı)" % [ads0, p.runs_since_ad])
	if m.world_card.visible:
		_fail("yeniden denemede bölüm kartı çıktı")
	if m.level_msg != "":
		_fail("yeniden denemede açılış yazısı: " + m.level_msg)
	if m.level_g != G or not m.lvl_retry:
		_fail("aynı bölüm yeniden denenmedi")
	if m.run_intro_t > m.RETRY_INTRO + 0.01:
		_fail("yeniden denemede uzun giriş: %.2f" % m.run_intro_t)
	if m.result_panel.visible or m.retry_btn.visible or m.revive_box.visible:
		_fail("yeniden denemede sönüş ekranı kapanmadı")
	await _frames(3)
	if not m.obj_label.visible and m.level_type != "":
		_fail("hedef satırı görünmüyor")
	# Görülmüş yazı tekrar çıkmaz; ödül yazısı ve yarı yol yazısı çıkar
	m._banner_until = 0.0
	m.banner_label.text = ""
	m._show_banner(m.tr(SEG_TEXT), true)
	if m.banner_label.text == m.tr(SEG_TEXT) or m._banner_next == m.tr(SEG_TEXT):
		_fail("görülmüş bölüm yazısı yeniden denemede tekrarlandı")
	m._banner_until = 0.0
	m._show_banner(m.tr("+%d Kor") % 5, true)
	if m.banner_label.text != m.tr("+%d Kor") % 5:
		_fail("ödül yazısı süzgece takıldı")
	# Devam teklifi beklerken kendiliğinden kapanmaz (geri sayım yok)
	m.revived = false
	m.level_try_t = 20.0
	m.temp = 0.0
	await _frames(30)
	var tw := 0.0
	while tw < 8.0:
		await process_frame
		tw += m.get_process_delta_time()
	if m.state != m.State.DEAD or not m.awaiting_revive:
		_fail("devam teklifi kendiliğinden kapandı (geri sayım var)")
	if m.revive_bar.visible:
		_fail("geri sayım çubuğu görünüyor")
	# Menü düğmesi: tur sonucu işlenir, menüye döner
	var h1: int = p.hearts_now()
	m._go_menu()
	if m.state != m.State.READY or p.hearts_now() != h1:
		_fail("teklifteyken Menü: state=%d kalp %d -> %d" % [m.state, h1, p.hearts_now()])
	# 2) Teklifsiz sönüş: sade sonuç ekranı, dokununca hemen (girişte 3 -> 2, sönüş ve deneme bedava)
	p.hearts = 3
	p.hearts_t = int(Time.get_unix_time_from_system())
	m._start_level(G)
	await _frames(45)
	m.world_card.hide()
	m.revived = true
	m.level_try_t = 20.0
	var dt2 := await _die_and_tap(false, 0.0, true)
	print("TEKRAR teklifsiz deneme: %.2f sn" % dt2)
	if dt2 > 1.2:
		_fail("teklifsiz: sönüşten uçuşa %.2f sn" % dt2)
	if p.hearts_now() != 2:
		_fail("sönüş sonrası kalp %d (2 olmalı)" % p.hearts_now())
	# 3) İlk 10 sn içinde sönmek kalp almaz
	m.revived = true
	m.level_try_t = 3.0
	await _die_and_tap(false)
	if p.hearts_now() != 2:
		_fail("ilk 10 sn sönüşü kalp aldı: %d" % p.hearts_now())
	# 4) Kalp hiç yokken bile 3 dk içinde yeniden deneme bedava; süre geçince kutu açılır
	p.hearts = 0
	p.hearts_t = int(Time.get_unix_time_from_system())
	m.revived = true
	m.level_try_t = 20.0
	m.temp = 0.0
	var tt := 0.0
	while tt < 3.0 and not (m.state == m.State.DEAD and m.dead_time > m.DEATH_BEAT + 0.02):
		await process_frame
		tt += m.get_process_delta_time()
	m._on_press()
	if p.hearts_now() != 0 or m.hearts_box.visible or m.state == m.State.READY:
		_fail("bedava yeniden deneme engellendi (kalp=%d state=%d)" % [p.hearts_now(), m.state])
	await _frames(20)
	m.revived = true
	m.temp = 0.0
	tt = 0.0
	while tt < 3.0 and not (m.state == m.State.DEAD and m.dead_time > m.DEATH_BEAT + 0.02):
		await process_frame
		tt += m.get_process_delta_time()
	p.retry_until = int(Time.get_unix_time_from_system()) - 1   # 3 dk geçti
	m._on_press()
	if p.hearts_now() != 0 or not m.hearts_box.visible or m.state != m.State.READY:
		_fail("kalp yokken süre geçince kutu açılmadı (kalp=%d state=%d)" % [p.hearts_now(), m.state])
	m.hearts_box.hide()
	# 5) Serbest uçuş: aynı hızlı deneme
	m._enter_ready()
	m.pending_level = -1
	m._start()
	await _frames(20)
	m.revived = true
	var dt3 := await _die_and_tap(false)
	print("TEKRAR serbest uçuş deneme: %.2f sn" % dt3)
	if dt3 > 1.2 or m.level_mode:
		_fail("serbest uçuş hızlı deneme: %.2f sn" % dt3)
	print("TEKRAR PASS" if ok else "TEKRAR FAIL")
	quit(0 if ok else 1)
