extends SceneTree
## Bildirim testi (sahte eklenti ile): günde tek hatırlatma, öncekini iptal, 2. bölüm şartı,
## ayar kapalıyken / izin yokken hiçbir şey, izin akışı (3. bölümden sonra bir kez sor), masaüstünde no-op.
## Çalıştırma: godot --headless -s res://tests/bildirim_test.gd  → "BILDIRIM PASS" / "BILDIRIM FAIL"

const NotifyScript := preload("res://scripts/notify.gd")

var ok := true


class FakePlugin extends Object:
	signal post_notifications_permission_granted(permission_name: String)
	signal post_notifications_permission_denied(permission_name: String)
	var perm := true
	var inited := 0
	var channels: Array = []
	var pending := {}          # id -> veri (gerçek AlarmManager gibi: aynı id üzerine yazar)
	var scheduled: Array = []  # schedule çağrıları
	var cancels := 0
	var requests := 0
	var app_settings := 0
	var deny_next := false

	func initialize() -> void:
		inited += 1

	func create_notification_channel(d: Dictionary) -> int:
		channels.append(d)
		return OK

	func schedule(d: Dictionary) -> int:
		if not perm:
			return ERR_UNAUTHORIZED
		scheduled.append(d)
		pending[int(d["notification_id"])] = d
		return OK

	func cancel(id: int) -> int:
		cancels += 1
		pending.erase(id)
		return OK

	func has_post_notifications_permission() -> bool:
		return perm

	func request_post_notifications_permission() -> int:
		requests += 1
		if deny_next:
			post_notifications_permission_denied.emit("android.permission.POST_NOTIFICATIONS")
		else:
			perm = true
			post_notifications_permission_granted.emit("android.permission.POST_NOTIFICATIONS")
		return OK

	func open_app_info_settings() -> int:
		app_settings += 1
		return OK


func _fail(msg: String) -> void:
	ok = false
	print("BILDIRIM FAIL: ", msg)


func _make(p, fake: FakePlugin):
	var n = NotifyScript.new()
	n.progress = p
	n.plugin = fake
	n.now_override = 1767268800   # 2026-01-01 12:00 UTC
	n.bias_override = 0
	n.setup()
	return n


## Test, kayıt dosyasını değiştirir (ayar/izin durumu kaydedilir): başta yedekle, sonda geri koy
func _snapshot(paths: Array) -> Dictionary:
	var snap := {}
	for path: String in paths:
		snap[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	return snap


func _restore(snap: Dictionary) -> void:
	for path: String in snap.keys():
		if snap[path] == null:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
		else:
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_buffer(snap[path])
			f.close()


func _initialize() -> void:
	var P: Script = load("res://scripts/progress.gd")
	var snap := _snapshot([P.SAVE_PATH, P.BACKUP_PATH])
	var p = P.new()
	p.load_data()
	for i in p.level_stars.size():
		p.level_stars[i] = 0
	p.settings["notify"] = true
	p.notif_ask = 0

	# 1) Masaüstü: eklenti yok -> hiçbir şey yapmaz, hata vermez
	var desk = NotifyScript.new()
	desk.progress = p
	desk.setup()
	if Engine.has_singleton(NotifyScript.SINGLETON):
		_fail("masaüstünde eklenti tekil nesnesi beklenmezdi")
	if desk.available() or desk.on_background() or desk.should_ask():
		_fail("eklenti yokken bir şey yapıldı")
	desk.on_foreground()
	desk.toggle()
	desk.free()

	var fake := FakePlugin.new()
	var n = _make(p, fake)
	if fake.inited != 1 or fake.channels.size() != 1:
		_fail("başlatma/kanal kurulmadı: %d %d" % [fake.inited, fake.channels.size()])
	elif str(fake.channels[0].get("channel_id", "")) != NotifyScript.CHANNEL_ID:
		_fail("kanal kimliği yanlış")

	# 2) 2. bölüm bitmeden hiçbir şey kurulmaz
	if n.on_background() or fake.scheduled.size() != 0:
		_fail("2. bölümden önce bildirim kuruldu")
	p.level_stars[0] = 1
	if n.on_background():
		_fail("yalnızca 1. bölüm bitince kuruldu")
	p.level_stars[1] = 1

	# 3) Kurulur; tekrar arka plana gidince öncekini siler, hep TEK bekleyen
	if not n.on_background():
		_fail("2. bölümden sonra kurulmadı")
	n.on_background()
	n.on_background()
	if fake.scheduled.size() != 3 or fake.cancels < 3:
		_fail("her zamanlamadan önce iptal yok: %d kurulum %d iptal" % [fake.scheduled.size(), fake.cancels])
	if fake.pending.size() != 1:
		_fail("birden çok bekleyen bildirim: %d" % fake.pending.size())
	var d: Dictionary = fake.scheduled[-1]
	for k in ["notification_id", "channel_id", "title", "content", "small_icon_name", "delay"]:
		if not d.has(k):
			_fail("bildirim verisinde %s yok" % k)
	if str(d.get("small_icon_name", "")) != NotifyScript.ICON:
		_fail("küçük simge adı yanlış")
	if str(d.get("content", "")) != "Kıvılcımın seni bekliyor! Sıradaki bölüm hazır 🔥":
		_fail("kalpsiz oyuncuya yanlış metin: %s" % str(d.get("content", "")))
	p.level_stars[P.HEART_FREE_LEVELS - 1] = 1
	if n.reminder_text() != "Kıvılcımın seni bekliyor! Kalplerin doldu 🔥":
		_fail("kalpli oyuncuya kalp metni yok")
	p.level_stars[P.HEART_FREE_LEVELS - 1] = 0
	# 12:00 + 22 sa = ertesi gün 10:00 -> sessiz saat dışı, 22 sa
	if int(d["delay"]) != 22 * 3600:
		_fail("öğlen gecikmesi 22 sa değil: %d" % int(d["delay"]))
	# Oyuncu geri gelince bekleyen silinir
	n.on_foreground()
	if fake.pending.size() != 0:
		_fail("ön plana dönünce bekleyen silinmedi")

	# 4) Zaman kuralları: her saat ve saat dilimi için 17..32 sa, yerel saat 10:00-21:00 arası
	for bias in [0, 180, -300, 330]:
		for h in 24:
			var now := 1767225600 + h * 3600 + 17 * 60   # 2026-01-01 hh:17 UTC
			var dl: int = NotifyScript.delay_for(now, bias * 60)
			var fire_local := posmod(now + bias * 60 + dl, 86400)
			if dl < 17 * 3600 or dl > 32 * 3600:
				_fail("gecikme aralık dışı: saat %d fark %d -> %.1f sa" % [h, bias, dl / 3600.0])
			if fire_local < NotifyScript.QUIET_TO_H * 3600 or fire_local > NotifyScript.QUIET_FROM_H * 3600:
				_fail("gece saatine düştü: saat %d fark %d -> %02d:%02d" % [h, bias, fire_local / 3600, (fire_local % 3600) / 60])
	# Takvim günü başına en fazla bir: art arda açılışlarda iki ateşleme aynı yerel güne düşmez
	var t := 1767225600
	var last_day := -1
	for i in 60:
		var dl2: int = NotifyScript.delay_for(t, 0)
		var fire := t + dl2
		var day := int(fire / 86400)
		if day == last_day:
			_fail("aynı gün iki hatırlatma (%d)" % i)
		last_day = day
		# oyuncu bildirimden 5 dk .. 7 sa sonra açıp kapatır
		t = fire + 300 + (i * 2531) % 25000

	# 5) Ayar kapalı -> hiçbir şey; Ayarlar düğmesi kapatınca bekleyeni de siler
	n.on_background()
	n.toggle()
	if bool(p.settings["notify"]) or n.is_on():
		_fail("düğme kapatmadı")
	if fake.pending.size() != 0:
		_fail("kapatınca bekleyen silinmedi")
	var c0 := fake.scheduled.size()
	if n.on_background() or fake.scheduled.size() != c0:
		_fail("ayar kapalıyken kuruldu")
	n.toggle()
	if not n.is_on():
		_fail("düğme yeniden açmadı")

	# 6) İzin yok -> hiçbir şey kurulmaz
	fake.perm = false
	c0 = fake.scheduled.size()
	if n.on_background() or fake.scheduled.size() != c0:
		_fail("izin yokken kuruldu")
	if n.is_on():
		_fail("izin yokken düğme açık görünüyor")

	# 7) İzin sorma: 3. bölümden önce asla, sonra bir kez; "Şimdi değil" saygı görür
	p.notif_ask = 0
	if n.should_ask():
		_fail("3. bölümden önce izin soruldu")
	p.level_stars[2] = 1
	if not n.should_ask():
		_fail("3. bölümden sonra izin sorulmadı")
	var root_ctl := Control.new()
	get_root().add_child(root_ctl)
	n.show_ask(root_ctl, null, Vector2(720, 1280))
	if not n.is_asking():
		_fail("açıklama kutusu açılmadı")
	var no_btn: Button = root_ctl.find_child("notify_no", true, false)
	if no_btn == null:
		_fail("Şimdi değil düğmesi yok")
	else:
		no_btn.pressed.emit()
	if n.is_asking() or int(p.notif_ask) != NotifyScript.Ask.LATER or fake.requests != 0:
		_fail("Şimdi değil: kutu kapanmadı ya da izin istendi")
	if n.should_ask():
		_fail("Şimdi değil sonrası yine soruldu")

	# 8) Evet -> sistem izni istenir; reddedilirse bir daha sorulmaz, hiçbir şey kurulmaz
	p.notif_ask = 0
	fake.deny_next = true
	n.show_ask(root_ctl, null, Vector2(720, 1280))
	var yes_btn: Button = root_ctl.find_child("notify_yes", true, false)
	if yes_btn == null:
		_fail("Evet düğmesi yok")
	else:
		yes_btn.pressed.emit()
	if fake.requests != 1:
		_fail("Evet sonrası izin istenmedi: %d" % fake.requests)
	if int(p.notif_ask) != NotifyScript.Ask.DENIED or bool(p.settings["notify"]):
		_fail("ret kaydedilmedi")
	if n.should_ask():
		_fail("ret sonrası yine soruldu")
	c0 = fake.scheduled.size()
	if n.on_background() or fake.scheduled.size() != c0:
		_fail("ret sonrası kuruldu")
	# Ret sonrası Ayarlar düğmesi: sistem penceresi yerine uygulama ayarlarını açar
	n.toggle()
	if fake.app_settings != 1 or fake.requests != 1:
		_fail("ret sonrası düğme uygulama ayarlarını açmadı (%d, %d)" % [fake.app_settings, fake.requests])

	# 9) İzin verilirse açık başlar ve kurulur
	p.notif_ask = 0
	p.settings["notify"] = false
	fake.deny_next = false
	n.request_permission()
	if not fake.perm or not n.is_on() or int(p.notif_ask) != NotifyScript.Ask.ASKED:
		_fail("izin sonrası açık değil")
	if not n.on_background():
		_fail("izin sonrası kurulmadı")
	# Zaten izinli (Android 12 ve öncesi): açıklama gösterilmez
	p.notif_ask = 0
	if n.should_ask():
		_fail("zaten izinliyken soruldu")

	# 10) Kayıt: ayar ve izin durumu yeniden açılışta korunur
	p.settings["notify"] = false
	p.notif_ask = NotifyScript.Ask.DENIED
	p.save()
	var p2 = P.new()
	p2.load_data()
	if bool(p2.settings.get("notify", true)) or int(p2.notif_ask) != NotifyScript.Ask.DENIED:
		_fail("bildirim ayarı kayıttan geri gelmedi")

	# 11) Çeviriler: yeni metinler 7 dilde
	var L: Script = load("res://scripts/lang.gd")
	var dicts := [L.EN]
	for code in ["de", "es", "pt", "ru", "id"]:
		dicts.append(load("res://scripts/lang_%s.gd" % code).DICT)
	for key in ["Hatırlatmalar", "Günde en fazla bir hatırlatma", "Kıvılcımın seni bekliyor! Kalplerin doldu 🔥", "Bildirimler", "Ara verince kıvılcımın seni bekler: haber verelim mi? Günde en fazla bir bildirim; Ayarlar'dan istediğin zaman kapatabilirsin.", "Evet, haber ver", "Şimdi değil", "Kıvılcımın seni bekliyor! Sıradaki bölüm hazır 🔥"]:
		for di in dicts.size():
			if not (dicts[di] as Dictionary).has(key):
				_fail("çeviri eksik (%d): %s" % [di, key])

	n.free()
	fake.free()
	_restore(snap)
	root_ctl.queue_free()
	print("BILDIRIM PASS" if ok else "BILDIRIM FAIL")
	quit(0 if ok else 1)
