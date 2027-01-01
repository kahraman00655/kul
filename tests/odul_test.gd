extends SceneTree
## Ödül hissi testi: seri kademesi adları eşiklerde çıkar, seri yalnızca gerçek darbede kopar
## (yağmur koparmaz), nadir/efsanevi kor Kor ekler ve kaydeder, özel kor ve riskli rota oranları
## beklenen aralıkta, riskli rota yalnızca 2. dünyadan itibaren ve bölümde en çok bir kez kurulur,
## riskli rota tozu iki kat değerlidir.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/odul_test.gd  → "ODUL PASS" / "ODUL FAIL"

const Rewards := preload("res://scripts/rewards.gd")

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("ODUL FAIL: ", msg)


func _static_checks() -> void:
	var want := {0: -1, 1: -1, 2: 0, 3: 1, 4: 1, 5: 2, 9: 2, 10: 3, 30: 3}
	for c: int in want:
		if Rewards.tier_of(c) != int(want[c]):
			_fail("tier_of(%d) = %d, beklenen %d" % [c, Rewards.tier_of(c), want[c]])
	var ups := [[1, 2, 0], [2, 3, 1], [3, 4, -1], [4, 5, 2], [9, 10, 3], [10, 11, -1], [0, 1, -1], [7, 0, -1]]
	for u in ups:
		if Rewards.tier_up(u[0], u[1]) != int(u[2]):
			_fail("tier_up(%d, %d) = %d" % [u[0], u[1], Rewards.tier_up(u[0], u[1])])
	var names := ["Alev zinciri", "Kor ustası", "Ateş fırtınası", "Güneş öfkesi"]
	for i in 4:
		if Rewards.tier_name(i) != names[i]:
			_fail("kademe adı %d: %s" % [i, Rewards.tier_name(i)])
	# Oranlar: çok sayıda zar
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var n := 40000
	var cnt := [0, 0, 0]
	for i in n:
		cnt[Rewards.roll_special(rng.randf())] += 1
	var leg := float(cnt[Rewards.LEGEND]) / n
	var rar := float(cnt[Rewards.RARE]) / n
	var any := leg + rar
	print("ODUL oranlar: efsanevi %.3f, nadir %.3f, bölüm başına özel kor %.3f" % [leg, rar, any])
	if leg < 0.11 or leg > 0.14:
		_fail("efsanevi oranı ~1/8 değil: %.3f" % leg)
	if rar < 0.77 or rar > 0.83:
		_fail("nadir oranı ~0.8 değil: %.3f" % rar)
	if Rewards.value(Rewards.RARE) != 25 or Rewards.value(Rewards.LEGEND) != 100 or Rewards.value(Rewards.NONE) != 0:
		_fail("değerler yanlış")
	# Riskli rota kararı: dünya 1 (0 tabanlı 0) hiç, boss hiç, 2. dünyadan ~%50
	var rr := [0, 0, 0]
	for i in 4000:
		if Rewards.risky_roll(true, 0, false, rng.randf()):
			rr[0] += 1
		if Rewards.risky_roll(true, 3, true, rng.randf()):
			rr[1] += 1
		if Rewards.risky_roll(true, 1 + i % 6, false, rng.randf()):
			rr[2] += 1
	if rr[0] != 0 or rr[1] != 0:
		_fail("riskli rota 1. dünyada ya da boss bölümünde kuruldu: %s" % str(rr))
	if float(rr[2]) / 4000.0 < 0.44 or float(rr[2]) / 4000.0 > 0.56:
		_fail("riskli rota oranı beklenen aralıkta değil: %d/4000" % rr[2])
	if Rewards.risky_roll(false, 4, false, 0.0):
		_fail("serbest uçuşta riskli rota")


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				_static_checks()
				m.progress.life["runs"] = 10
				m.progress.tutorial_done = true
				m.progress.hearts = m.progress.HEART_MAX
				m.autoplay = true
				m._start_level(0)
				phase = 1
				t = 0.0
		1:
			m.temp = maxf(m.temp, 70.0)
			if t > 1.5:
				if m.state != m.State.PLAYING:
					_fail("oyun başlamadı")
				_play_checks()
				print("ODUL PASS" if ok else "ODUL FAIL")
				quit(0 if ok else 1)
				return true
	return false


func _play_checks() -> void:
	m.fever_t = 0.0
	# 1) Kademe etiketi eşiklerde
	m.combo = 1
	m._tier_prev = 0
	m._odul_update(0.0)
	if m.tier_label.text != "":
		_fail("seri 1'de etiket çıktı: " + m.tier_label.text)
	var steps := [[2, "Alev zinciri"], [3, "Kor ustası"], [4, "Kor ustası"], [5, "Ateş fırtınası"], [10, "Güneş öfkesi"]]
	for s in steps:
		m.combo = int(s[0])
		m.combo_timer = 2.0
		m._odul_update(0.0)
		if m.tier_label.text != m.tr(s[1]):
			_fail("seri %d etiketi '%s', beklenen '%s'" % [s[0], m.tier_label.text, m.tr(s[1])])
	# Alev seli aynı anda başlarsa ikinci yazı yok (banner duyurur)
	m.combo = 0
	m._odul_update(0.0)
	m.tier_label.text = ""
	m.combo = 10
	m.fever_t = m.FEVER_TIME
	m._odul_update(0.0)
	if m.tier_label.text != "":
		_fail("alev seliyle birlikte kademe etiketi de çıktı")
	m.fever_t = 0.0
	# 2) Seri yalnızca gerçek darbede kopar
	m.combo = 6
	m.combo_timer = 2.0
	m._odul_update(0.0)
	m._hurt("rain", false)
	if m.combo != 6:
		_fail("yağmur seriyi kopardı")
	m._hurt("rock")
	if m.combo != 0:
		_fail("darbe seriyi koparmadı")
	if m.tier_label.text != m.tr("Zincir koptu"):
		_fail("kopma etiketi yok: " + m.tier_label.text)
	m.temp = maxf(m.temp, 70.0)
	# 3) Nadir ve efsanevi kor: Kor eklenir ve kaydedilir (serbest uçuşta hemen; 2.13'ten beri
	# bölümde bölüm bitince verilir, bkz. yeni213_test)
	var lm0: bool = m.level_mode
	m.level_mode = false
	m.rare.clear()
	var k0: int = m.progress.kor
	m.rare.add(m.fire.position, Rewards.RARE)
	m._odul_update(0.0)
	if m.progress.kor - k0 != 25:
		_fail("nadir kor +25 vermedi: %d" % (m.progress.kor - k0))
	m.rare.add(m.fire.position, Rewards.LEGEND)
	m._odul_update(0.0)
	if m.progress.kor - k0 != 125:
		_fail("efsanevi kor +100 vermedi: %d" % (m.progress.kor - k0))
	m.level_mode = lm0
	var P: Script = load("res://scripts/progress.gd")
	var p2 = P.new()
	p2.load_data()
	if p2.kor != m.progress.kor:
		_fail("Kor kaydedilmedi: dosyada %d, oyunda %d" % [p2.kor, m.progress.kor])
	if int(m.stats.get("rare", 0)) != 1 or int(m.stats.get("legend", 0)) != 1 or int(m.stats.get("rare_kor", 0)) != 125:
		_fail("istatistik yanlış: %s" % str(m.stats))
	var line: String = m._odul_result_line()
	if line.find("125") < 0:
		_fail("sonuç satırı: " + line)
	print("ODUL sonuç satırı: ", line)
	if m.get_tree().get_nodes_in_group("reward_card").is_empty():
		_fail("ödül kartı çıkmadı")
	# 4) Riskli rota: 1. dünyada kurulmaz, 2. dünyadan kurulur, bölümde en çok bir kez
	m.level_mode = true
	m.level_w = 0
	m._odul_plan_level()
	if m.risky_want:
		_fail("1. dünyada riskli rota planlandı")
	var made := 0
	for trial in 40:
		m.level_w = 1 + trial % 6
		m.level_info = {"boss": false}
		m._odul_plan_level()
		if not m.risky_want:
			continue
		m.rare.clear()
		m.embers.dots.clear()
		m.segments.pillars.clear()
		m.hazards.clear()
		m.boss_t = 0.0
		m.meters = m.start_m + m.level_len * 0.5
		var routes0 := int(m.stats.get("risky_routes", 0))
		for j in 4:
			m.segments.add_pillar(m.view.x + 80.0 + j * 10.0, 640.0, 360.0)
			m._odul_risky()
		var routes := int(m.stats.get("risky_routes", 0)) - routes0
		if routes != 1:
			_fail("riskli rota bölümde %d kez kuruldu" % routes)
		var rd := 0
		for d in m.embers.dots:
			if d.size() > 3:
				rd += 1
		if rd < 5 or rd > 7:
			_fail("riskli rota toz sayısı %d" % rd)
		if m.rare.items.size() != 1 or int(m.rare.items[0]["kind"]) != Rewards.RARE:
			_fail("riskli rotanın sonunda nadir kor yok")
		made += 1
	if made < 8:
		_fail("2. dünyadan sonra riskli rota çok seyrek: %d/40" % made)
	print("ODUL riskli rota: %d/40 bölümde" % made)
	# 5) Riskli rota tozu iki kat değerli
	m.embers.dots.clear()
	m.combo = 0
	m.pw_time["magnet"] = 0.0
	m.fever_t = 0.0
	var fp: Vector2 = m.fire.position
	var b0: int = m.bonus
	m.embers.dots.append([fp, 0.0, true])
	m._update_embers(0.0)
	var plain: int = m.bonus - b0
	b0 = m.bonus
	m.embers.dots.append([fp, 0.0, true, true])
	m._update_embers(0.0)
	var risky: int = m.bonus - b0
	if plain <= 0 or risky != plain * 2:
		_fail("riskli toz iki kat değil: düz %d, riskli %d" % [plain, risky])
	# 6) Planlanan özel kor yer bulamazsa birkaç saniye sonra yüksek tavana konur
	m.level_mode = false
	m.rare.clear()
	m.segments.pillars.clear()
	m.rare_kind = Rewards.LEGEND
	m.rare_next_d = 0.0
	m.rare_wait = 5.5
	m.run_intro_t = 0.0
	m._odul_spawn_rare(0.1)
	if m.rare.items.size() != 1:
		_fail("özel kor yerleşmedi")
