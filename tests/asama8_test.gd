extends SceneTree
## Aşama 8 otomatik testi (CI): Kül Köyü. Bina kurma ve Kor ödeme, ocağın zamanla birikimi ve sınırı,
## günlük armağan, fener eki, panelin hatasız açılması, kaydın ana kayda dokunmaması.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/asama8_test.gd
## Çıktıda "ASAMA8 PASS" ya da "ASAMA8 FAIL" yazar.

var m
var phase := 0
var frames := 0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		ok = false
		print("ASAMA8 FAIL: ", msg)


func _process(_delta: float) -> bool:
	frames += 1
	match phase:
		0:
			if frames < 30:
				return false
			var V = load("res://scripts/village.gd")
			for b: Dictionary in V.BUILDINGS:
				_check(m.LangScript.EN.has(b["name"]) and m.LangScript.EN.has(b["desc"]), "çeviri eksik: " + str(b["name"]))
			var v = V.new()
			v.levels = {}
			v.last_collect = 1000
			_check(v.pending(1000 + 3600 * 5) == 0, "ocak yokken Kor birikti")
			_check(not v.can_build("ocak", 100), "Kor yetmeden bina kuruldu")
			_check(v.build("ocak", 5000) == 200, "ocak bedeli yanlış")
			v.last_collect = 1000
			_check(v.pending(1000 + 3600 * 2) == 30, "2 saatte 30 Kor birikmedi")
			_check(v.pending(1000 + 3600 * 100) == 15 * 8, "ocak sınırı (8 saat) çalışmadı")
			v.build("ambar", 5000)
			_check(v.pending(1000 + 3600 * 100) == 15 * 12, "ambar sınırı büyütmedi")
			_check(v.collect(1000 + 3600 * 3) == 45 and v.pending(1000 + 3600 * 3) == 0, "toplama sıfırlamadı")
			v.build("kulube", 5000)
			_check(v.gift_ready(), "kulübe armağanı hazır değil")
			var g: int = v.collect(1000 + 3600 * 3)
			_check(g == 30 and not v.gift_ready(), "günlük armağan bir kez verilmedi")
			v.build("fener", 5000)
			_check(v.kor_bonus_pct() == 3, "fener eki yanlış")
			for i in 3:
				for b: Dictionary in V.BUILDINGS:
					v.build(b["id"], 99999)
			_check(v.complete() and v.total_level() == 15, "köy tamamlanmadı")
			_check(v.cost("ocak") == 0 and not v.can_build("ocak", 99999), "tam bina yine yükseltildi")
			# Panel: Kor öde, kur, topla
			var mv = m.menu.village
			mv.levels = {}
			mv.save_state()
			m.progress.kor = 1000
			m.menu.open_panel("village")
			m.menu._build_house("ocak")
			_check(mv.level("ocak") == 1 and m.progress.kor == 800, "panelden kurunca Kor düşmedi")
			mv.last_collect -= 3600
			m.menu._collect_village()
			_check(m.progress.kor == 815, "panelden toplama Kor vermedi: %d" % m.progress.kor)
			m.menu._build_house("anit")
			_check(m.progress.kor == 815 - 500 + 100, "anıt ödülü verilmedi")
			m.menu.open_panel("more")
			phase = 1
			frames = 0
		1:
			if frames < 20:
				return false
			# Kayıt dosyası ayrı ve geri yüklenebilir
			var V = load("res://scripts/village.gd")
			var v2 = V.new()
			v2.load_state()
			_check(v2.level("ocak") == 1 and v2.level("anit") == 1, "köy kaydı geri yüklenmedi")
			m.menu.close()
			print("ASAMA8 ", "PASS" if ok else "FAIL")
			quit(0 if ok else 1)
	return false
