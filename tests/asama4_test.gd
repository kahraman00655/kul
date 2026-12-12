extends SceneTree
## Aşama 4 otomatik testi (CI): kusursuz zıplama, rastgele olaylar, eşlikçi ruhlar, dünya sonu sınavı.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/asama4_test.gd
## Çıktıda "ASAMA4 PASS" ya da "ASAMA4 FAIL" yazar.

var m
var phase := 0
var t := 0.0
var ok := true
var kor0 := 0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		ok = false
		print("ASAMA4 FAIL: ", msg)


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t < 0.5:
				return false
			# Kusursuz zıplama: yalnızca düşerken, yere yakın ve değmeden
			var P = load("res://scripts/perfect_tap.gd")
			var pt = P.new()
			_check(pt.check(1100.0, 1140.0, 500.0, false) == P.KOR, "kusursuz zıplama ödül vermedi")
			_check(pt.check(1100.0, 1140.0, 500.0, false) == 0, "bekleme süresi çalışmıyor")
			pt.tick(2.0)
			_check(pt.check(800.0, 1140.0, 500.0, false) == 0, "yüksekteyken ödül verdi")
			_check(pt.check(1100.0, 1140.0, -300.0, false) == 0, "yükselirken ödül verdi")
			_check(pt.check(1100.0, 1140.0, 500.0, true) == 0, "yere değdikten sonra ödül verdi")
			for i in 40:
				pt.tick(2.0)
				pt.check(1100.0, 1140.0, 500.0, false)
			_check(pt.count == P.MAX_PER_RUN, "tur başı sınır aşıldı")
			# Rastgele olaylar: 150 m'den önce yok, sonra gelir, art arda aynısı gelmez
			var R = load("res://scripts/random_events.gd")
			var re = R.new()
			re.reset()
			_check(re.update(100.0, 100.0, false) == "", "150 m'den önce olay geldi")
			var seen := {}
			var prev := ""
			for i in 40:
				re.timer = 0.0
				var e: String = re.update(0.016, 500.0, false)
				_check(e != "" and e != prev, "olay gelmedi ya da art arda aynısı geldi")
				prev = e
				seen[e] = true
			_check(seen.size() == R.EVENTS.size(), "bazı olaylar hiç gelmedi")
			re.timer = 0.0
			_check(re.update(0.016, 500.0, true) == "", "başka olay sürerken yenisi geldi")
			# Oyunda: tur başlat, meteor yağmuru ve sandık
			m.progress.life["runs"] = 10
			m._start()
			m.newbie_bounce = 0
			var n0: int = m.woods.size()
			m._start_random_event("meteor")
			_check(m.woods.size() == n0 + 5, "meteor yağmuru 5 yakıt üretmedi")
			kor0 = m.progress.kor
			var met = m.woods[m.woods.size() - 1]
			m._random_event_pickup(met)
			_check(m.progress.kor == kor0 + 1, "meteor yakıtı Kor vermedi")
			m._start_random_event("swarm")
			_check(float(m.pw_time["magnet"]) >= 5.9, "ateş böceği sürüsü mıknatıs vermedi")
			# Eşlikçi ruhlar: koşullar, Kor eki, kayıt
			var C = load("res://scripts/companion.gd")
			var p = m.progress
			p.best_m = 0
			p.finale_done = false
			_check(C.is_unlocked(p, 0), "ilk ruh açık değil")
			_check(not C.is_unlocked(p, 1), "Köz 500 m'den önce açıldı")
			p.best_m = 600
			_check(C.is_unlocked(p, 1), "Köz 500 m'de açılmadı")
			_check(not C.is_unlocked(p, C.SPIRITS.size() - 1), "İlk Alev Kaynak'tan önce açıldı")
			_check(C.kor_bonus(0) > 0 and C.kor_bonus(C.SPIRITS.size() - 1) <= 10, "ruh Kor eki aralık dışı")
			for i in C.SPIRITS.size():
				_check(m.LangScript.EN.has(C.SPIRITS[i]["name"]), "çeviri eksik: " + C.SPIRITS[i]["name"])
			_check(m.companion != null and m.companion.is_inside_tree(), "eşlikçi ruh sahnede yok")
			# Dünya sonu sınavı: patron anıyla birlikte başlar, üç halkadan geçince Kor
			m.meters = 1440.0
			phase = 1
			t = 0.0
		1:
			m.temp = 80.0
			if m.card_ui != null:
				m.card_ui.pick(0)  # yeni dünyada kor kartı ekranı (Aşama 5) açılır
			m.bev_t = 0.0
			m.chase_t = 0.0
			m.chase_warn = 0.0
			if not m.trial.active and t < 4.0:
				return false
			_check(m.trial.active and m.trial.world == 4, "Karlı Dağ sınavı başlamadı")
			_check(m.boss_t > 0.0, "sınav patron anı dışında başladı")
			kor0 = m.progress.kor
			# Alevi halkaların üstüne taşı: her karede sıradaki halkaya ışınla
			phase = 2
			t = 0.0
		2:
			m.temp = 80.0
			for r: Dictionary in m.trial._rings:
				if not r["hit"]:
					m.fire.position = r["p"]
					m.vel = Vector2.ZERO
					break
			if not m.trial.active:
				_check(m.trial.passed == m.trial.RINGS, "üç halkadan geçilmedi")
				_check(m.progress.kor >= kor0 + m.trial.KOR, "sınav Kor ödülü verilmedi")
				_check(m.trial.should_start(1440.0, 300.0, 5) == -1, "aynı dünyada sınav tekrarlandı")
				phase = 3
			elif t > 8.0:
				_check(false, "sınav bitmedi")
				phase = 3
		3:
			print("ASAMA4 ", "PASS" if ok else "FAIL")
			quit(0 if ok else 1)
	return false
