extends SceneTree
## Aşama 5 otomatik testi (CI): kor kartları, arkadaş hayaleti, Kor Yolu şeridi, haftanın olayı,
## alevin tur içinde büyümesi, ön plan katmanı.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/asama5_test.gd
## Çıktıda "ASAMA5 PASS" ya da "ASAMA5 FAIL" yazar.

var m
var phase := 0
var t := 0.0
var ok := true
var kor0 := 0
var m0 := 0.0
var bar
var ups := 0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		ok = false
		print("ASAMA5 FAIL: ", msg)


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t < 0.5:
				return false
			var RC = load("res://scripts/run_cards.gd")
			_check(RC.mult({}, "heat") == 1.0 and RC.mult({}, "combo") == 0.0, "kartsız etki nötr değil")
			_check(RC.mult({"kuru": true}, "heat") > 1.0, "Kuru dal ısıyı artırmadı")
			var all := {}
			for c: Dictionary in RC.CARDS:
				_check(m.LangScript.EN.has(c["name"]) and m.LangScript.EN.has(c["desc"]), "çeviri eksik: " + str(c["name"]))
				all[c["id"]] = true
			_check(RC.roll(all).is_empty(), "alınmış kart yine sunuldu")
			var r: Array = RC.roll({"kuru": true})
			_check(r.size() == 3 and not r.has(1), "sunulan kartlar hatalı")
			# Oyunda: kart ekranı zamanı durdurur, seçim kaydedilir
			m.progress.life["runs"] = 10
			m._start()
			m.newbie_bounce = 0
			m.temp = 80.0
			m.cards = {}  # "Kart haftası" haftalık etkinliği tura bir kartla başlatabilir
			m._offer_cards()
			_check(m.card_ui != null, "kart ekranı açılmadı")
			m0 = m.meters
			phase = 1
			t = 0.0
		1:
			if t < 0.6:
				return false
			_check(absf(m.meters - m0) < 0.01, "kart seçerken oyun akmaya devam etti")
			m.card_ui.pick(0)
			_check(m.cards.size() == 1 and m.card_ui == null, "kart seçimi kaydedilmedi")
			# Buz zırhı soğuk hasarını azaltır
			m.cards = {}  # rastgele seçilen kart Buz zırhı olabilir: temiz başla
			var base: float = m._cold_mult()
			m.cards = {"buz": true}
			_check(m._cold_mult() < base, "Buz zırhı etki etmedi")
			# İkinci nefes: sönünce bir kez kurtarır
			m.cards = {"nefes": true}
			m.breath_used = false
			m.temp = 0.0
			phase = 2
			t = 0.0
		2:
			if t < 0.1:
				return false
			_check(m.state == m.State.PLAYING and m.temp >= 40.0, "İkinci nefes kurtarmadı")
			_check(m.breath_used, "İkinci nefes işaretlenmedi")
			# Rekor yolu kaydediliyor (arkadaşa kod için)
			_check(m.ghost_rec and m.ghost.rec.size() > 0, "rekor yolu kaydedilmiyor")
			# Arkadaş kodu: gidiş dönüş ve bozuk kod
			var F = load("res://scripts/friend_code.gd")
			var p := PackedVector2Array()
			var mm: float = m.meters
			for i in 300:
				mm += 0.5
				p.append(Vector2(mm, 500.0 + sin(i * 0.1) * 150.0))
			var code: String = F.encode(p)
			_check(code.begins_with(F.PREFIX) and code.length() < 2000, "kod üretilmedi ya da çok uzun")
			var q: PackedVector2Array = F.decode("Bak bunu geç: " + code)
			_check(absi(F.distance(q) - F.distance(p)) <= 1, "kod açılınca mesafe değişti")
			_check(F.decode("ASHBOUND1:bozuk").is_empty() and F.decode("merhaba").is_empty(), "bozuk kod kabul edildi")
			# Arkadaşı geçince ödül
			var fp := PackedVector2Array()
			for i in 30:
				fp.append(Vector2(m.meters + i * 0.2, 600.0))
			m.fghost.best = fp
			m.fghost.begin()
			m.fghost.visible = true
			m.friend_beaten = false
			kor0 = m.progress.kor
			m.temp = 80.0
			phase = 3
			t = 0.0
		3:
			m.temp = 80.0
			m.fire.position.y = 600.0  # yere değip sönmesin
			m.vel.y = 0.0
			if not m.friend_beaten and t < 3.0:
				return false
			_check(m.friend_beaten and m.progress.kor >= kor0 + m.FRIEND_KOR, "arkadaşı geçince ödül gelmedi")
			# Alevin büyümesi: her 300 m bir kademe, en çok 4
			m.aura.reset()
			_check(m.aura.update_stage(650.0) and m.aura.stage == 2, "alev kademesi yanlış")
			_check(not m.aura.update_stage(700.0), "aynı kademe yine duyuruldu")
			m.aura.update_stage(5000.0)
			_check(m.aura.stage == 4, "alev kademesi sınırı aşıldı")
			_check(m.fg != null and m.fg.is_inside_tree(), "ön plan katmanı yok")
			# Haftanın olayı: yeni kurallar ve geri sayım
			var P = m.ProgressScript
			var d: int = P.week_days_left()
			_check(d >= 1 and d <= 7, "hafta geri sayımı hatalı")
			var keys := []
			for e: Dictionary in P.WEEK_EVENTS:
				keys.append_array(e.keys())
				_check(m.LangScript.EN.has(e["name"]) and m.LangScript.EN.has(e["desc"]), "çeviri eksik: " + str(e["name"]))
			_check(keys.has("start_card") and keys.has("speed") and keys.has("perfect"), "yeni hafta kuralları yok")
			# Kor Yolu şeridi: dolar ve kademe atlayınca sinyal verir
			bar = m.PassBar.new()
			root.add_child(bar)
			bar.tier_up.connect(func(_x: int) -> void: ups += 1)
			bar.show_progress(250, 950, 300, 25, true)
			phase = 4
			t = 0.0
		4:
			if t < 2.2:
				return false
			_check(absf(bar.current_xp() - 950.0) < 1.0, "Kor Yolu şeridi dolmadı")
			_check(ups == 3, "kademe atlama sayısı yanlış: %d" % ups)
			phase = 5
		5:
			print("ASAMA5 ", "PASS" if ok else "FAIL")
			quit(0 if ok else 1)
	return false
