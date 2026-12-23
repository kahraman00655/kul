extends SceneTree
## Arayüz testi (1.93): ayarlar kaydedilir (müzik/efekt düzeyi, grafik kalitesi, dokunma hassasiyeti),
## düzey ses otobüsüne uygulanır, hassasiyet dokunuş sıçramasını değiştirir, "Rehberi tekrar göster"
## yalnız ipucu bayraklarını sıfırlar, first_open bir kez gider, devam reklamı ilk sönüşte çıkmaz,
## onay formu ilk turdan önce açılmaz, bölüm sonu şeridinde istatistik satırı yalnız 0'dan büyükse.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/arayuz_test.gd  → "ARAYUZ PASS" / "ARAYUZ FAIL"

const P := preload("res://scripts/progress.gd")
const A := preload("res://scripts/analytics.gd")

var m
var phase := 0
var t := 0.0
var ok := true
var keep := PackedByteArray()


func _initialize() -> void:
	keep = FileAccess.get_file_as_bytes(P.SAVE_PATH) if FileAccess.file_exists(P.SAVE_PATH) else PackedByteArray()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("ARAYUZ FAIL: ", msg)


func _find(n: Node, nm: String) -> Node:
	if n.name == nm:
		return n
	for c in n.get_children():
		var r := _find(c, nm)
		if r != null:
			return r
	return null


func _test_save() -> void:
	var p = m.progress
	# Eski kayıt: yeni anahtarlar yok → Yüksek kalite, normal hassasiyet; "Az efekt" açıksa Düşük
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "values", {"sound": true, "music": true, "lowfx": false})
	cfg.set_value("stats", "life", {"runs": 12, "fuel": 1, "coal": 0, "powers": 0})
	cfg.save(P.SAVE_PATH)
	var o = P.new()
	o.load_data()
	if o.gfx_quality != 2 or o.tap_sens != 1 or not is_equal_approx(o.tap_mult(), 1.0):
		_fail("eski kayıt varsayılanları yanlış: gfx=%d sens=%d" % [o.gfx_quality, o.tap_sens])
	if int(o.life["deaths"]) != 12:
		_fail("eski kayıtta ölüm sayacı tur sayısından başlamadı")
	if not o.an_once.has("first_open") or A.once(o, A.FIRST_OPEN):
		_fail("eski oyuncuya first_open gidecekti")
	cfg.set_value("settings", "values", {"sound": true, "music": true, "lowfx": true})
	cfg.save(P.SAVE_PATH)
	o = P.new()
	o.load_data()
	if o.gfx_quality != 0:
		_fail("eski 'Az efekt' Düşük kaliteye dönmedi")
	# Yeni değerler kaydedilip geri gelir
	p.set_gfx_quality(1)
	p.tap_sens = 2
	p.vol_music = 0.35
	p.vol_sfx = 0.6
	p.save()
	var b = P.new()
	b.load_data()
	if b.gfx_quality != 1 or b.tap_sens != 2 or not is_equal_approx(b.vol_music, 0.35) or not is_equal_approx(b.vol_sfx, 0.6):
		_fail("ayarlar kayıttan geri gelmedi: gfx=%d sens=%d m=%.2f s=%.2f" % [b.gfx_quality, b.tap_sens, b.vol_music, b.vol_sfx])
	if bool(b.settings["lowfx"]):
		_fail("Orta kalitede 'Az efekt' açık kaldı")


func _test_first_open() -> void:
	var q = P.new()
	q.an_once = []
	var n0 := A.count(A.FIRST_OPEN)
	var a1 := A.once(q, A.FIRST_OPEN)
	var a2 := A.once(q, A.FIRST_OPEN)
	if not a1 or a2 or A.count(A.FIRST_OPEN) != n0 + 1:
		_fail("first_open bir kez gitmedi (%s %s %d)" % [a1, a2, A.count(A.FIRST_OPEN) - n0])
	# Kayda yazılır: yeniden açılışta tekrar gitmez
	q.save()
	var r = P.new()
	r.load_data()
	if A.once(r, A.FIRST_OPEN):
		_fail("first_open yeniden açılışta tekrar gitti")
	# Olay adları Firebase kuralına uygun
	for e in [A.FIRST_OPEN, A.TUTORIAL_COMPLETE, A.FIRST_LEVEL_COMPLETE, A.FIRST_FAIL, A.FIRST_UPGRADE, A.SPIRIT_UNLOCK, A.WORLD_COMPLETE]:
		if e.length() > 40 or e != e.to_lower():
			_fail("olay adı uygun değil: " + e)


func _test_panel() -> void:
	var p = m.progress
	p.set_gfx_quality(2)
	p.tap_sens = 1
	m.menu.open_panel("settings")
	var sl := _find(m.menu, "vol_music") as HSlider
	var plus := _find(m.menu, "plus_sound") as Button
	if sl == null or plus == null or _find(m.menu, "vol_sound") == null:
		_fail("ayar panelinde müzik/efekt düzeyi yok")
		return
	sl.value = 50
	var mi := AudioServer.get_bus_index("Music")
	if not is_equal_approx(p.vol_music, 0.5) or absf(AudioServer.get_bus_volume_db(mi) - linear_to_db(0.5)) > 0.05:
		_fail("müzik düzeyi otobüse uygulanmadı: %.2f dB" % AudioServer.get_bus_volume_db(mi))
	p.vol_sfx = 0.6
	m.menu._rebuild()
	await process_frame
	plus = _find(m.menu, "plus_sound") as Button
	plus.pressed.emit()
	var si := AudioServer.get_bus_index("SFX")
	if not is_equal_approx(p.vol_sfx, 0.65) or absf(AudioServer.get_bus_volume_db(si) - linear_to_db(0.65)) > 0.05:
		_fail("efekt + düğmesi %%5 artırmadı: %.2f" % p.vol_sfx)
	var g := _find(m.menu, "choice_gfx")
	var s := _find(m.menu, "choice_sens")
	if g == null or s == null or g.get_child_count() != 3 or s.get_child_count() != 3:
		_fail("grafik kalitesi / hassasiyet satırı yok")
		return
	(g.get_child(0) as Button).pressed.emit()
	if p.gfx_quality != 0 or not m.low_fx or not is_equal_approx(m.fx_scale, 0.5):
		_fail("Düşük kalite uygulanmadı (gfx=%d low=%s)" % [p.gfx_quality, m.low_fx])
	await process_frame
	(_find(m.menu, "choice_gfx").get_child(2) as Button).pressed.emit()
	if p.gfx_quality != 2 or m.low_fx or not is_equal_approx(m.fx_scale, 1.0):
		_fail("Yüksek kalite uygulanmadı")
	# Hassasiyet dokunuş sıçramasını değiştirir
	var imp := []
	for i in 3:
		await process_frame
		(_find(m.menu, "choice_sens").get_child(i) as Button).pressed.emit()
		m.lane_mode = false
		m.vel = Vector2.ZERO
		m._tap()
		imp.append(-m.vel.y)
		m.pressing = false
	if p.tap_sens != 2 or absf(imp[0] - m.TAP_IMPULSE * 0.9) > 0.5 or absf(imp[1] - m.TAP_IMPULSE) > 0.5 or absf(imp[2] - m.TAP_IMPULSE * 1.1) > 0.5:
		_fail("hassasiyet sıçramayı değiştirmedi: %s" % str(imp))
	# Rehberi tekrar göster: ipuçları sıfırlanır, ilerleme kalır
	p.tutorial_done = true
	p.settings["seen_oil"] = true
	var kor0: int = p.kor
	var st0: int = int(p.level_stars[0])
	m.menu._replay_tutorial()
	if p.tutorial_done or bool(p.settings["seen_oil"]) or p.kor != kor0 or int(p.level_stars[0]) != st0:
		_fail("rehber sıfırlama yanlış")
	var b = P.new()
	b.load_data()
	if b.tutorial_done:
		_fail("rehber sıfırlama kaydedilmedi")
	p.tutorial_done = true
	p.tap_sens = 1
	m.menu.close()


func _test_revive_and_consent() -> void:
	var p = m.progress
	p.life["runs"] = 0
	p.life["deaths"] = 0
	if p.can_offer_revive_ad():
		_fail("ilk sönüşte devam reklamı")
	p.life["runs"] = 10
	p.life["deaths"] = 3
	if p.can_offer_revive_ad():
		_fail("4. sönüşte devam reklamı (bölüm bitirmek ölüm sayıldı)")
	p.life["deaths"] = 4
	if not p.can_offer_revive_ad():
		_fail("5. sönüşte devam reklamı yok")
	# Onay formu: ilk tur bitmeden izin yok, satın alan oyuncuya yok
	m.services.consent_form_allowed = false
	p.life["runs"] = 0
	m._consent_gate()
	if m.services.consent_form_allowed:
		_fail("onay formu ilk turdan önce açılabilir")
	p.life["runs"] = 1
	p.paid = true
	m._consent_gate()
	if m.services.consent_form_allowed:
		_fail("satın alan oyuncuya onay formu")
	p.paid = false
	m._consent_gate()
	if not m.services.consent_form_allowed:
		_fail("ilk turdan sonra menüde onay formuna izin yok")
	# Bölüm sonu şeridi istatistik satırı
	if m.level_stat_line(0, 0) != "":
		_fail("boş istatistik satırı çizilecek")
	# Duyuru yazısı alevin hizasındaysa alevin altına iner; değilse yeri değişmez (720x1280 ve 720x1600)
	for vh in [1280.0, 1600.0]:
		if not is_equal_approx(m.banner_y_for(900.0, vh), vh * 0.3):
			_fail("duyuru yazısı gereksiz yer değiştirdi")
		var fy: float = vh * 0.3 + 20.0
		var by: float = m.banner_y_for(fy, vh)
		if by < fy + 80.0 or by > vh - 300.0:
			_fail("duyuru yazısı alevin üstünde kaldı: %.0f / %.0f" % [by, fy])
	var l: String = m.level_stat_line(2, 14)
	if not l.contains("2") or not l.contains("14"):
		_fail("istatistik satırı eksik: " + l)


func _start_free(runs: int, deaths: int) -> void:
	var p = m.progress
	p.life["runs"] = runs
	p.life["deaths"] = deaths
	p.inventory["revive"] = 0
	m.awaiting_revive = false
	m._enter_ready()
	m.autoplay = false
	m.pending_level = -1
	m._start()


func _phase0() -> void:
	_test_first_open()
	_test_save()
	await _test_panel()
	_test_revive_and_consent()
	_start_free(0, 0)
	phase = 2
	t = 0.0


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				m.autoplay = false
				m.progress.tutorial_done = true
				phase = 1
				_phase0()
		2:
			if t > 0.4:
				m._die()
				if m.awaiting_revive and m.revive_btn_ad.visible:
					_fail("ilk sönüşte devam reklamı teklif edildi")
				if int(m.progress.life["deaths"]) != 1:
					_fail("sönüş sayılmadı: %d" % int(m.progress.life["deaths"]))
				_start_free(10, 4)
				phase = 3
				t = 0.0
		3:
			if t > 0.4:
				m._die()
				if m.services.ad_ready("revive") and not (m.awaiting_revive and m.revive_btn_ad.visible):
					_fail("5. sönüşte devam reklamı yok")
				m.awaiting_revive = false
				m.revive_box.hide()
				phase = 4
		4:
			# Gerçek kaydı geri koy
			if keep.size() > 0:
				var f := FileAccess.open(P.SAVE_PATH, FileAccess.WRITE)
				f.store_buffer(keep)
				f.close()
			print("ARAYUZ PASS" if ok else "ARAYUZ FAIL")
			quit(0 if ok else 1)
			phase = 5
	return false
