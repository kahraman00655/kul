extends SceneTree
## Aşama 7 otomatik testi (CI): dünya patronları. Her yaratık saldırır, uyarısız vurmaz,
## isabet ısı düşürür, kalkanla savuşturulur, hiç vurulmadan bitince "Kusursuz patron" ödülü.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/asama7_test.gd
## Çıktıda "ASAMA7 PASS" ya da "ASAMA7 FAIL" yazar.

var m
var phase := 0
var frames := 0
var ok := true
var kor0 := 0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		ok = false
		print("ASAMA7 FAIL: ", msg)


func _process(_delta: float) -> bool:
	frames += 1
	match phase:
		0:
			if frames < 30:
				return false
			var B = load("res://scripts/boss_fx.gd")
			for k in B.BOSSES.size():
				_check(m.LangScript.EN.has(B.BOSSES[k]["name"]), "çeviri eksik: " + str(B.BOSSES[k]["name"]))
				var b = B.new()
				root.add_child(b)
				b.start(k)
				var dt := 1.0 / 60.0
				# İlk uyarı dolmadan hiçbir şey vurmaz
				var early := 0.0
				for i in 60:
					early += b.update(dt, Vector2(300, 600), 24.0)
				_check(early == 0.0, "patron %d uyarısız vurdu" % k)
				# Alev yerinde durursa saldırılar ona ulaşır
				var dmg := early
				for i in 60 * 10:
					dmg += b.update(dt, Vector2(300, 600), 24.0)
				_check(dmg > 0.0 and b.hits > 0, "patron %d hiç isabet ettiremedi" % k)
				b.finish()
				for i in 120:
					b.update(dt, Vector2(300, 600), 24.0)
				_check(not b.active and b._warns.is_empty(), "patron %d bitince saldırı sürdü" % k)
				b.queue_free()
			# Oyunda: patron anı yaratıkla başlar, kalkanla savuşturulunca kusursuz ödül
			m.progress.life["runs"] = 10
			m._start()
			m.newbie_bounce = 0
			m.spirit_at = -1.0
			m.meters = 1440.0
			phase = 1
			frames = 0
		1:
			m.temp = 80.0
			m.fire.position.y = 600.0
			m.vel.y = 0.0
			m.pw_time["shield"] = 99.0
			m.bev_t = 0.0
			m.chase_t = 0.0
			m.chase_warn = 0.0
			if m.card_ui != null:
				m.card_ui.pick(0)
			if not m.boss_fx.active:
				if frames > 300:
					_check(false, "patron yaratığı gelmedi")
					phase = 3
				return false
			_check(m.boss_fx.kind == 4, "Karlı Dağ'da Buz Devi gelmedi")
			_check(not m.trial.show_guardian, "genel bekçi yaratıkla birlikte çizildi")
			kor0 = m.progress.kor
			phase = 2
			frames = 0
		2:
			m.temp = 80.0
			m.fire.position.y = 600.0
			m.vel.y = 0.0
			m.pw_time["shield"] = 99.0
			if m.card_ui != null:
				m.card_ui.pick(0)
			if m.boss_t > 0.0 and frames < int(60.0 * (m.BOSS_LEN + 4.0)):
				return false
			_check(m.boss_t <= 0.0, "patron anı bitmedi")
			_check(not m.boss_fx.active, "yaratık gitmedi")
			_check(m.progress.kor >= kor0 + m.BOSS_KOR + m.BOSS_CLEAN_KOR, "kusursuz patron ödülü verilmedi")
			phase = 3
		3:
			print("ASAMA7 ", "PASS" if ok else "FAIL")
			quit(0 if ok else 1)
	return false
