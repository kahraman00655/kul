extends SceneTree
## İlk 10 dakika (yeni oyuncu) testi:
## - ilk açılışta hiçbir panel açık değil, ana ekran yazısı kısa ve etkinlik satırı ilk hedefi örtmüyor
## - ilk turlarda ekrana dokunmak OYNA ile aynı: 1-1 başlar (serbest uçuş değil)
## - alttaki dokun/basılı tut ipucu varken aynı ipucu ortada ikinci kez yazılmaz
## - 1-1'i ilk denemede geçen oyuncu hoş geldin hediyesini alır (bir kez), şerit biraz uzun kalır
## - ilk turların sonuç ekranında Kor Yolu ve paylaş düğmesi yok, hediye ikinci kez verilmez
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/ilk10_test.gd  → "ILK10 PASS" / "ILK10 FAIL"

var m
var t := 0.0
var step := 0
var ok := true
var saved := {}
var kor0 := 0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("ILK10 FAIL: ", msg)


func _finish() -> void:
	var p = m.progress
	p.life["runs"] = saved["runs"]
	p.welcome_done = saved["welcome"]
	p.tutorial_done = saved["tut"]
	p.kor = saved["kor"]
	p.level_stars = saved["stars"]
	p.save()
	print("ILK10 PASS" if ok else "ILK10 FAIL")
	quit(0 if ok else 1)


func _process(delta: float) -> bool:
	t += delta
	if t < 1.5:
		return false
	var p = m.progress
	var P = p.get_script()
	match step:
		0:
			saved = {"runs": p.life["runs"], "welcome": p.welcome_done, "tut": p.tutorial_done, "kor": p.kor, "stars": p.level_stars.duplicate()}
			# Yeni oyuncu
			p.life["runs"] = 0
			p.welcome_done = false
			p.tutorial_done = false
			for i in p.level_stars.size():
				p.level_stars[i] = 0
			m._enter_ready()
			if m.menu.is_open():
				_fail("ilk açılışta panel açık")
			if m.hearts_box.visible:
				_fail("ilk açılışta kalp kutusu açık")
			# Etkinlik (yılbaşı) satırı yeni oyuncunun hedefini örtmez
			P.force_xmas = true
			m._refresh_ready_text()
			var etk: String = m.tr("Yılbaşı etkinliği: hediyeleri topla!")
			if m.hint_label.text.contains(etk):
				_fail("ilk turda etkinlik satırı gösterildi")
			if not m.hint_label.text.contains(m.tr("Dokun: sıçra · Basılı tut: yüksel\nOdun topla, sıcak kal!")):
				_fail("ilk tur kontrol yazısı yok: " + m.hint_label.text)
			p.life["runs"] = 5
			m._refresh_ready_text()
			if not m.hint_label.text.contains(etk):
				_fail("deneyimli oyuncuda etkinlik satırı yok")
			P.force_xmas = false
			p.life["runs"] = 0
			m._refresh_ready_text()
			# Ekrana dokun → 1-1 (macera), serbest uçuş değil
			m._on_press()
			m._on_release()
			if m.pending_level != 0:
				_fail("dokununca 1-1 başlamadı (pending=%d)" % m.pending_level)
			step = 1
			t = 0.5
		1:
			if m.state == 1 and not m.launching:
				if not m.level_mode or m.level_g != 0:
					_fail("dokunuş bölüm modu açmadı (level_mode=%s g=%d)" % [m.level_mode, m.level_g])
				if not m.first_run:
					_fail("ilk tur first_run değil")
				# Alttaki ipucu varken aynı şey ortada yazılmaz
				m.tut_time = 1.0
				m.tut_seen.erase("tap")
				m.banner_label.text = ""
				m._banner_until = 0.0
				m._tutorial("tap", "ILK10_TAP")
				if not m.tut_seen.has("tap") or m.banner_label.text == "ILK10_TAP":
					_fail("dokun ipucu ikinci kez yazıldı")
				# İpucu süresi bittiyse yazı yine gösterilir (bölüm kartı yazıyı bekletmesin)
				m.world_card.hide()
				m.tut_time = 20.0
				m.tut_seen.erase("hold")
				m._banner_until = -100.0
				m._tutorial("hold", "ILK10_HOLD")
				if m.banner_label.text != "ILK10_HOLD":
					_fail("ipucu süresi bitince yazı gösterilmedi")
				# Birkaç odun toplayana "odun topla" denmez
				m.stats["fuel"] = 3
				m.tut_seen.erase("dry")
				m._banner_until = -100.0
				m._tutorial("dry", "ILK10_DRY")
				if m.banner_label.text == "ILK10_DRY" or not m.tut_seen.has("dry"):
					_fail("odun toplayana odun ipucu yazıldı")
				# İlk bölüm zaferi: hoş geldin hediyesi
				kor0 = p.kor
				m._complete_level()
				if not p.welcome_done:
					_fail("bölüm bitince welcome_done açılmadı")
				if p.kor - kor0 < m.WELCOME_KOR:
					_fail("hoş geldin hediyesi verilmedi (+%d)" % (p.kor - kor0))
				if absf(m.level_adv_t - (m.LEVEL_ADV_T + m.FIRST_CLEAR_EXTRA_T)) > 0.05:
					_fail("ilk zaferde şerit uzun kalmadı: %.2f" % m.level_adv_t)
				# İkinci kez verilmez
				if m._grant_first_clear_gift() != 0:
					_fail("hediye ikinci kez verildi")
				step = 2
				t = 0.0
		2:
			# 1-2 kendiliğinden başlar
			if m.state == 1 and m.level_g == 1:
				if m.first_run:
					_fail("ikinci turda first_run açık")
				m.revived = true
				m.death_cause = "cold"
				m.temp = 0.0
				step = 3
				t = 0.0
			elif t > 12.0:
				_fail("1-2 başlamadı (state=%d g=%d)" % [m.state, m.level_g])
				_finish()
		3:
			if m.state == 2 and m.dead_time > 0.3:
				if m.awaiting_revive:
					m._finalize_run()
				if m.result_panel.visible:
					if m.res_share.visible:
						_fail("ilk turların sonucunda paylaş düğmesi görünüyor")
					if m.res_pass.visible:
						_fail("ilk turların sonucunda Kor Yolu görünüyor")
					var w: String = m.tr("Hoş geldin hediyesi: +%d Kor") % m.WELCOME_KOR
					if m.res_rewards.text.contains(w):
						_fail("hediye sonuç ekranında ikinci kez verildi")
					_finish()
					return true
			if t > 8.0:
				_fail("sonuç ekranı gelmedi")
				_finish()
				return true
	return false
