extends SceneTree
## Bölüm hedef türleri testi (1.92): Levels.TYPES yalnızca izin verilen bölümlerde (1-1/1-2 ve Bekçi
## bölümlerinde yok, kaçış bölümünde ayrıca "chase" olayı yok), altı türün hepsi kullanılıyor, yazılar
## bütün dillerde çevrili. Sonra her tür kendi ilk bölümünde denenir: HUD satırı görünür ve güncellenir,
## kazanma ve kaybetme koşulları doğru tetiklenir (hayatta kal: süre bitince biter, bitiş kapısı yok;
## zamana karşı: süre biterse "timeup", devam teklifi yok; kor topla: eksikse bitişte "collect";
## kusursuz geçiş: 3. yıldız hedefe bağlı; kaçış: karanlık hep arkada, değince ısı gider, darbe yaklaştırır;
## sınırlı ısı: tam ısı, odun yok, yalnız kömür ve kor tozu). Son olarak iki tür bölüm botla baştan sona oynanır.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/tur_test.gd  → "TUR PASS" / "TUR FAIL"

const L := preload("res://scripts/levels.gd")
const KINDS := ["survive", "race", "perfect", "collect", "escape", "coldrun"]
const KEYS := [
	"Bölüm geçilemedi", "Hedef: %s · 3 güneş parçası · %s", "%d kusursuz geçiş yap", "Kusursuz geçiş %d/%d",
	"Son saniyeler! Dayan", "%d sn hayatta kal", "%d sn içinde sona ulaş", "%d kor tozu toplayıp sona ulaş",
	"karanlıktan kaçıp sona ulaş", "odunsuz sona ulaş", "sona ulaş", "karanlığa değme", "odun yok",
	"Karanlık seni yakaladı. İpucu: ortada kal, sola savrulunca hızlı sağa kaydırıp atıl.",
	"Süre doldu! Bitişe %d m kaldı. İpucu: temiz geçişler ve kor zinciri seni hızlandırır.",
	"Yeterli kor toplanmadı: %d/%d, %d eksik. İpucu: kor tozu dizilerini kaçırma, yumaklar çok sayar.",
	"Yeni hedef: Hayatta kal! %d saniye dayan, bitiş kapısı yok",
	"Yeni hedef: Zamana karşı! Bitişe %d saniyede ulaş, temiz geçişler hızlandırır",
	"Yeni hedef: Kusursuz geçiş! %d geçişi hiç değmeden geç", "Yeni hedef: Kor topla! Bitişten önce %d kor tozu topla",
	"Yeni hedef: Kaçış! Karanlık bölüm boyunca arkanda, ona değme",
	"Yeni hedef: Sınırlı ısı! Odun yok, kömür ve kor tozuyla idare et",
	"Hayatta kaldın %d sn", "Zamanında vardın: %d sn kala", "Kor toplandı %d/%d", "Karanlıktan kaçtın", "Odunsuz geçtin",
	"Hayatta kal: %d sn daha dayanman gerekiyordu", "Zamana karşı: süre doldu, bitişe %d m kaldı",
	"Zamana karşı: %d sn kalmıştı, bitişe %d m", "Kor topla: %d/%d, %d eksik", "Kaçış: bitişe %d m kaldı",
	"Sınırlı ısı: bitişe %d m kaldı",
]

var m
var ok := true
var start_temp := 0.0


func _initialize() -> void:
	_static_checks()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	_run.call_deferred()


func _fail(msg: String) -> void:
	ok = false
	print("TUR FAIL: ", msg)


func _static_checks() -> void:
	var used := {}
	var firsts := {}
	for g in L.TYPES:
		var d: Dictionary = L.data(g)
		var k := L.type_kind(g)
		if not KINDS.has(k):
			_fail("bilinmeyen tür %s (%s)" % [k, L.title(g)])
		if bool(d["boss"]):
			_fail("Bekçi bölümünde tür: %s" % L.title(g))
		if int(g) < 2:
			_fail("1. dünyanın ilk iki bölümünde tür: %s" % L.title(g))
		if str((d["type"] as Dictionary).get("kind", "")) != k:
			_fail("data() türü vermiyor: %s" % L.title(g))
		if k == "escape" and (d["segs"] as Array).has("chase"):
			_fail("kaçış bölümünde ayrıca kovalamaca var: %s" % L.title(g))
		var ti: Dictionary = L.type_of(g)
		if k in ["survive", "race"] and float(ti.get("t", 0.0)) < 20.0:
			_fail("süre hedefi yok: %s" % L.title(g))
		if k in ["perfect", "collect"] and int(ti.get("n", 0)) < 3:
			_fail("sayı hedefi yok: %s" % L.title(g))
		used[k] = true
	for k in KINDS:
		if not used.has(k):
			_fail("tür hiç kullanılmıyor: %s" % k)
		var f := L.type_first(k)
		if firsts.has(f):
			_fail("bir bölümde iki yeni tür: %s" % L.title(f))
		firsts[f] = true
		if not L.TYPE_NAMES.has(k):
			_fail("tür adı yok: %s" % k)
	# Aşağı yukarı yarısı: 1-3'ten sonraki Bekçi olmayan 40 bölümün en az %40'ı
	if L.TYPES.size() < 16:
		_fail("çok az tür bölümü: %d" % L.TYPES.size())
	for g in [0, 1]:
		if not L.type_of(g).is_empty():
			_fail("1-%d düz değil" % (g + 1))
	var keys: Array = KEYS.duplicate()
	for k in KINDS:
		keys.append(L.TYPE_NAMES[k])
	var en: Dictionary = load("res://scripts/lang.gd").EN
	for key in keys:
		if not en.has(key):
			_fail("EN çevirisi yok: " + str(key))
	for code in ["de", "es", "pt", "ru", "id"]:
		var dict: Dictionary = load("res://scripts/lang_%s.gd" % code).DICT
		for key in keys:
			if not dict.has(key):
				_fail("%s çevirisi yok: %s" % [code, str(key)])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _begin(g: int) -> void:
	m.progress.hearts = m.progress.HEART_MAX
	m._close_level_end()
	m.level_adv_t = 0.0
	m._enter_ready()
	m.autoplay = false
	m._start_level(g)
	for i in 120:
		await process_frame
		if _playing() and m.level_g == g:
			break
	if not _playing() or m.level_g != g:
		_fail("bölüm %s başlamadı" % L.title(g))
	start_temp = m.temp
	m.run_intro_t = 0.0
	m.world_card.hide()   # açılış kartı kapanınca hedef satırı görünür
	m.temp = m.temp_max


func _playing() -> bool:
	return m.state == m.State.PLAYING


func _completed() -> bool:
	return m.state == m.State.DEAD and m.level_adv_t > 0.0


## Bölümü bitişe taşı (Bekçi yok), birkaç kare oynat
func _to_end() -> void:
	m.boss_t = 0.0
	m.meters = m.start_m + m.level_len + 1.0
	for i in 20:
		m.temp = m.temp_max
		await process_frame
		if not _playing():
			return


func _run() -> void:
	await _frames(30)
	var p = m.progress
	p.life["runs"] = 10
	p.tutorial_done = true
	for i in L.COUNT:
		if int(p.level_stars[i]) == 0:
			p.level_stars[i] = 1
	m.revived = true   # dirilme teklifi araya girmesin (zaman/kor kaybında zaten yok)
	# Düz bölüm: tür yok, HUD satırı gizli
	await _begin(2)
	await _frames(5)
	if m.level_type != "" or m.obj_label.visible:
		_fail("düz bölümde hedef satırı görünüyor")
	await _survive()
	await _race()
	await _collect()
	await _perfect()
	await _escape()
	await _coldrun()
	await _bot_levels()
	print("TUR PASS" if ok else "TUR FAIL")
	quit(0 if ok else 1)


func _survive() -> void:
	var g := L.type_first("survive")
	await _begin(g)
	var T := float(L.type_of(g)["t"])
	if m.level_type != "survive":
		_fail("hayatta kal kurulmadı")
	if m.level_msg == "" or m.level_msg.find(str(int(T))) < 0:
		_fail("hayatta kal tanıtım yazısı yok: '%s'" % m.level_msg)
	await _frames(10)
	var h0: String = m.obj_label.text
	if not m.obj_label.visible or h0.find(tr("Hayatta kal")) < 0:
		_fail("hayatta kal HUD satırı yok: '%s'" % h0)
	m.level_time = T * 0.5
	await _frames(2)
	if m.obj_label.text == h0:
		_fail("geri sayım güncellenmiyor: '%s'" % h0)
	if absf(m._lvl_done() - m.level_len * 0.5) > m.level_len * 0.05:
		_fail("hayatta kal ilerlemesi süreden gelmiyor: %.0f" % m._lvl_done())
	# Mesafe bitse bile süre dolmadan bitmez, kapı yok
	m.meters = m.start_m + m.level_len + 50.0
	await _frames(5)
	if not _playing() or m.finish_gate != null:
		_fail("hayatta kal mesafeyle bitti ya da bitiş kapısı çıktı")
	# Kaybetme: sönünce sonuç satırı kalan süreyi söyler
	var fl: String = m._obj_fail_line()
	if fl.find(tr("Hayatta kal")) < 0:
		_fail("hayatta kal başarısızlık satırı yok: '%s'" % fl)
	# Kazanma: süre dolunca biter
	m.level_time = T - 0.02
	for i in 10:
		m.temp = m.temp_max
		await process_frame
	if not _completed():
		_fail("hayatta kal süre dolunca bitmedi (state=%d)" % m.state)
	elif m.level_end_ui == null or not m.level_end_ui.obj_ok or m.level_end_ui.obj_line.find(str(int(T))) < 0:
		_fail("bitiş şeridinde hedef satırı yok")
	# Hayatta kal bölümünde sönünce sonuç ekranı kalan süreyi söyler
	await _begin(g)
	m.revived = true
	m.level_time = T - 12.0
	m.temp = 0.0
	await _frames(80)
	if _playing() or m.res_extra.text.find(tr("Hayatta kal")) < 0 or m.res_extra.text.find("12") < 0:
		_fail("sönünce hayatta kal hedef satırı yok: '%s'" % m.res_extra.text)


func _race() -> void:
	var g := L.type_first("race")
	await _begin(g)
	var T := float(L.type_of(g)["t"])
	await _frames(5)
	if m.level_type != "race" or m.obj_label.text.find(tr("Zamana karşı")) < 0:
		_fail("zamana karşı HUD satırı yok: '%s'" % m.obj_label.text)
	# Hız: temiz geçiş hızlandırır, darbe yavaşlatır
	m.race_boost = 0.0
	m._obj_clean_pass()
	if m.race_boost <= 0.0:
		_fail("temiz geçiş hızlandırmadı")
	m._hurt("ice")
	if m.race_boost >= 0.0:
		_fail("darbe yavaşlatmadı")
	# Kaybetme: süre dolar
	m.meters = m.start_m + 100.0
	m.level_time = T + 0.1
	await _frames(3)
	if _playing() or m.death_cause != "timeup":
		_fail("süre dolunca bölüm bitmedi (cause=%s)" % m.death_cause)
	if m.awaiting_revive:
		_fail("süre dolunca devam teklifi çıktı")
	await _frames(70)
	if m.res_title.text != tr("Bölüm geçilemedi"):
		_fail("sonuç başlığı '%s'" % m.res_title.text)
	if m.res_cause.text.find(tr("Süre doldu! Bitişe %d m kaldı. İpucu: temiz geçişler ve kor zinciri seni hızlandırır.").split("%")[0]) < 0:
		_fail("sonuç ekranı süre dolduğunu söylemiyor: '%s'" % m.res_cause.text)
	if m.res_cause.text.find(str(int(m.level_len - m._lvl_done()))) < 0:
		_fail("kalan mesafe yazmıyor: '%s'" % m.res_cause.text)
	# Kazanma: süre içinde bitiş
	await _begin(g)
	m.level_time = T * 0.5
	await _to_end()
	if not _completed():
		_fail("zamana karşı bitişte bitmedi")
	elif m.level_end_ui.obj_line == "":
		_fail("zamana karşı şerit satırı yok")


func _collect() -> void:
	var g := L.type_first("collect")
	await _begin(g)
	var n := int(L.type_of(g)["n"])
	await _frames(5)
	if m.obj_label.text.find("0/%d" % n) < 0:
		_fail("kor topla sayacı yok: '%s'" % m.obj_label.text)
	m.level_embers = 3
	await _frames(2)
	if m.obj_label.text.find("3/%d" % n) < 0:
		_fail("kor topla sayacı güncellenmedi: '%s'" % m.obj_label.text)
	# Kaybetme: eksikle bitiş
	await _to_end()
	if _playing() or m.death_cause != "collect":
		_fail("eksik korla bölüm geçildi (cause=%s)" % m.death_cause)
	await _frames(70)
	if m.res_cause.text.find(str(n - 3)) < 0:
		_fail("kaç kor eksik yazmıyor: '%s'" % m.res_cause.text)
	# Kazanma
	await _begin(g)
	m.level_embers = n
	await _to_end()
	if not _completed():
		_fail("yeterli korla bölüm bitmedi")


func _perfect() -> void:
	var g := L.type_first("perfect")
	await _begin(g)
	var n := int(L.type_of(g)["n"])
	if str(m.level_goal3.get("kind", "")) != "perfect":
		_fail("kusursuz geçiş 3. yıldız hedefi değil")
	await _frames(3)
	var h0: String = m.obj_label.text
	m._obj_clean_pass()
	await _frames(2)
	if m.obj_label.text == h0 or m.obj_label.text.find("1/%d" % n) < 0:
		_fail("kusursuz geçiş sayacı güncellenmedi: '%s' -> '%s'" % [h0, m.obj_label.text])
	# Hedef tutmasa da bölüm biter, 3. yıldız gelmez
	await _to_end()
	if not _completed():
		_fail("kusursuz geçiş: bölüm bitmedi")
	elif (int(m.level_end_ui._run_mask) & 4) != 0 or m.level_end_ui.obj_ok:
		_fail("kusursuz geçiş: hedef tutmadan yıldız geldi")
	await _begin(g)
	m.level_pgood = n
	await _to_end()
	if not _completed() or (int(m.level_end_ui._run_mask) & 4) == 0 or not m.level_end_ui.obj_ok:
		_fail("kusursuz geçiş: hedef tuttu ama yıldız yok")


func _escape() -> void:
	var g := L.type_first("escape")
	await _begin(g)
	m.meters = m.start_m + 30.0
	for i in 240:
		m.temp = m.temp_max
		await process_frame
	if m.chase.edge_x < m.fire_home_x - 200.0:
		_fail("kaçış: karanlık arkada değil (%.0f)" % m.chase.edge_x)
	if m.chase_t <= 0.0:
		_fail("kaçış: kovalamaca işareti yok")
	var e0: float = m.chase.edge_x
	m._hurt("ice")
	if m.esc_gain < 30.0:
		_fail("kaçış: darbe karanlığı yaklaştırmadı")
	# Karanlığa değince ısı hızla gider
	m.temp = 80.0
	for i in 30:
		m.fire.position.x = m.chase.edge_x
		await process_frame
	if m.temp > 80.0 - 4.0 or m.esc_touch <= 0.0:
		_fail("kaçış: karanlık ısı almadı (%.1f)" % m.temp)
	if m.chase.edge_x <= e0:
		_fail("kaçış: karanlık yaklaşmadı")
	# Sönerse sebep karanlık
	m.temp = 0.5
	for i in 30:
		m.fire.position.x = m.chase.edge_x
		await process_frame
		if not _playing():
			break
	if _playing() or m.death_cause != "dark":
		_fail("kaçış: karanlıkta sönünce sebep '%s'" % m.death_cause)
	# Kazanma
	await _begin(g)
	await _to_end()
	if not _completed() or m.level_end_ui.obj_line == "":
		_fail("kaçış: bölüm bitmedi")
	elif m.chase.edge_x > -150.0:
		_fail("kaçış: bitişte karanlık kalktı mı? %.0f" % m.chase.edge_x)


func _coldrun() -> void:
	var g := L.type_first("coldrun")
	await _begin(g)
	m.temp = 0.0
	await _begin(g)
	if m.level_type != "coldrun":
		_fail("sınırlı ısı kurulmadı")
	if start_temp < m.temp_max - 0.5:
		_fail("sınırlı ısı tam ısıyla başlamadı (%.0f)" % start_temp)
	for w in m.woods:
		w.queue_free()
	m.woods.clear()
	m._add_wood(m.view.x + 60.0, 500.0, m.WoodScript.Fuel.NORMAL)
	if m.woods.size() != 0:
		_fail("sınırlı ısı: odun geldi")
	var spawned0: int = m.embers.spawned
	for i in 40:
		m.spawn_timer = 0.0
		m._spawn(0.016)
		for w in m.woods:
			w.position.x = -500.0   # ekran meşgul sayılmasın
	var coal := 0
	for w in m.woods:
		if w.fuel != m.WoodScript.Fuel.COAL and w.fuel != m.WoodScript.Fuel.FIREFLY:
			_fail("sınırlı ısı: kömür dışı yakıt %d" % w.fuel)
		coal += 1
	if coal == 0 and m.embers.spawned <= spawned0:   # rastgele: kömür ya da kor tozu dizisi yeter
		_fail("sınırlı ısı: yolda kömür/kor tozu yok (%d kömür)" % coal)
	await _to_end()
	if not _completed():
		_fail("sınırlı ısı: bölüm bitmedi")


## Botla baştan sona: hayatta kal ve kaçış bölümleri (ısı hilesiyle, tamamlanabilirlik)
func _bot_levels() -> void:
	for g in [L.type_first("survive"), L.type_first("escape")]:
		await _begin(g)
		m.autoplay = true
		var done := false
		for i in 60 * 110:
			m.temp = maxf(m.temp, 60.0)
			await process_frame
			if _completed():
				done = true
				break
			if not _playing():
				break
		print("TUR bot %s %s t=%.1f" % [L.title(g), "bitti" if done else "BİTMEDİ", m.level_time])
		if not done:
			_fail("bot %s bölümünü bitiremedi (cause=%s)" % [L.title(g), m.death_cause])
		m.autoplay = false
