extends SceneTree
## Aşama 2 otomatik testi (CI): ara reklam kapalı, ses düzeyleri, biyom kuralları, Eski ruh.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/asama2_test.gd
## Çıktıda "ASAMA2 PASS" ya da "ASAMA2 FAIL" yazar.

var m
var phase := 0
var t := 0.0
var ok := true
var kor_before := 0
var y0 := 0.0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		ok = false
		print("ASAMA2 FAIL: ", msg)


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t < 0.5:
				return false
			# Ara reklam: ilk 4 turda yok, sonra aralık dolunca var, 30 sn kuralı
			var p = m.progress
			p.paid = false
			p.life["runs"] = 3
			p.runs_since_ad = 10
			p.last_ad_unix = 0
			_check(not p.should_show_interstitial(120.0), "ilk turlarda ara reklam çıktı")
			p.life["runs"] = 50
			_check(p.should_show_interstitial(120.0), "ara reklam açılmadı")
			p.runs_since_ad = 1
			_check(not p.should_show_interstitial(120.0), "ara reklam aralığı çalışmıyor")
			p.runs_since_ad = 10
			p.last_ad_unix = int(Time.get_unix_time_from_system())
			_check(not p.should_show_interstitial(120.0), "30 sn kuralı çalışmıyor")
			p.last_ad_unix = 0
			# Ses düzeyleri: ayrı otobüsler
			m.SfxScript.apply_volumes(0.5, 0.0)
			var mi := AudioServer.get_bus_index("Music")
			var si := AudioServer.get_bus_index("SFX")
			_check(mi >= 0 and si >= 0, "ses otobüsleri yok")
			_check(absf(AudioServer.get_bus_volume_db(mi) - linear_to_db(0.5)) < 0.1, "müzik düzeyi uygulanmadı")
			_check(AudioServer.is_bus_mute(si), "efekt 0'da sessiz değil")
			_check(not AudioServer.is_bus_mute(mi), "müzik yanlışlıkla sessiz")
			m.SfxScript.apply_volumes(0.8, 1.0)
			# Biyom kuralları
			var r = m.biome_rules
			r.set_theme("Karlı Dağ")
			_check(is_equal_approx(r.decay_mult(), r.SNOW_DECAY), "Karlı Dağ hızlı soğumuyor")
			r.set_theme("Güneş Ocağı")
			_check(r.rare_mult() > 1.0, "Kaynak nadir yakıt çarpanı yok")
			r.set_theme("Bozkır")
			_check(r.gust_interval_mult() < 1.0, "Bozkır esinti çarpanı yok")
			r.set_theme("Harabe")
			_check(r.is_stone_world(), "Harabe taş dünyası değil")
			r.set_theme("Çöl")
			var started := ""
			for i in 1500:
				var e: String = r.update(1.0 / 60.0, Vector2(720, 1280))
				if e != "":
					started = e
					break
			_check(started == "heatwave", "Çöl sıcak hava dalgası başlamadı")
			_check(r.decay_mult() < 0.5, "sıcak hava dalgası soğumayı azaltmıyor")
			r.set_theme("Bataklık")
			started = ""
			for i in 1500:
				var e2: String = r.update(1.0 / 60.0, Vector2(720, 1280))
				if e2 != "":
					started = e2
					break
			_check(started == "gas", "Bataklık gaz kabarcığı çıkmadı")
			for k: String in r.RULES.keys():
				if r.RULES[k] != "":
					_check(m.LangScript.EN.has(r.RULES[k]), "çeviri eksik: " + r.RULES[k])
			# Ateş seviyesi 1..10 ve alev görünümüne aktarılıyor
			var lv: int = m.progress.fire_level()
			_check(lv >= 1 and lv <= 10, "ateş seviyesi aralık dışı")
			m.fire.level = 10
			_check(m.fire.level == 10 and m.fire._level_boost() > 1.1 and m.fire._level_boost() <= 1.15, "seviye 10 alev büyümüyor (ya da %15 sınırını aşıyor)")
			m.fire.level = lv
			# Ana menü: Koleksiyon paneli açılıyor, OYNA turu başlatıyor
			m.menu.open_panel("collection")
			_check(m.menu._picker != null, "Koleksiyon panelinde alev seçici yok")
			m.menu.close()
			m._on_play_pressed()
			# OYNA önce kısa bir geçiş animasyonu oynatır (launching), sonra turu başlatır
			_check(m.state == m.State.PLAYING or m.launching, "OYNA düğmesi turu başlatmadı")
			if m.state != m.State.PLAYING:
				m._start()
			_check(m.state == m.State.PLAYING, "tur başlamadı")
			# Eski ruh: ruhu çağır
			m.newbie_bounce = 0
			m.spirit_at = m.meters
			m._update_spirit()
			_check(m.spirit != null, "Eski ruh belirmedi")
			kor_before = m.progress.kor
			y0 = m.fire.position.y
			phase = 1
			t = 0.0
		1:
			if t > 0.4:
				# Ruh açıkken oyun durur: alev 0,4 sn boyunca yerinden oynamamalı
				_check(m.spirit != null, "ruh erken kapandı")
				_check(absf(m.fire.position.y - y0) < 0.01, "ruh açıkken oyun durmadı")
				m.spirit.pick("kor")
				_check(m.progress.kor == kor_before + m.SPIRIT_KOR, "Kor armağanı verilmedi")
				_check(m.spirit == null, "seçimden sonra ruh kapanmadı")
				# İkinci ruh: süre dolunca armağansız kapanır
				m.spirit_at = m.meters
				m._update_spirit()
				phase = 2
				t = 0.0
		2:
			if m.spirit == null:
				_check(t > 6.0, "ruh çok erken kayboldu")
				phase = 3
			elif t > 10.0:
				_check(false, "ruh süresi dolunca kapanmadı")
				phase = 3
		3:
			# Rekor kartı: açılıyor, açıkken dokunuş oyuna gitmiyor, kart kaydediliyor (ekran varsa)
			m._open_share_card()
			_check(m.share_card != null, "Rekor kartı açılmadı")
			phase = 4
			t = 0.0
		4:
			if t > 1.0:
				if DisplayServer.get_name() != "headless":
					_check(FileAccess.file_exists(m.share_card.last_path), "Rekor kartı kaydedilmedi")
				_check(m.share_card.last_text.find("ASHBOUND") >= 0, "paylaşım metni boş")
				m.share_card.close()
				# Analitik hazırlığı: olaylar kaydediliyor, eklenti yokken bağlı görünmüyor
				var an = load("res://scripts/analytics.gd")
				_check(an.count(an.GAME_START) >= 1, "game_start olayı kaydedilmedi")
				_check(not an.is_connected_backend(), "analitik eklentisi yokken bağlı görünüyor")
				phase = 5
		5:
			print("ASAMA2 ", "PASS" if ok else "FAIL")
			quit(0 if ok else 1)
	return false
