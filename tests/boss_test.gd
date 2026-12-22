extends SceneTree
## Patron testi (CI): giriş hasarsız, imza saldırısı uyarıdan sonra gelir (>= 0.7 sn),
## yarı sürede 2. evre (daha sık saldırı), yenilgi animasyonu, ilk zafer ödülü bir kez ve kayıtlı,
## Ayaz'ın can sistemi çalışıyor. Bot patronlardan makul kaçıyor.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/boss_test.gd
## Çıktıda "BOSS PASS" ya da "BOSS FAIL" yazar.

const SIG_TYPES := {"roots": "roots", "gust": "wave", "burrow": "burrow", "bubbles": "bubbles", "shards": "shards", "stones": "stones"}
const SIG_SHOT := {"roots": "column", "gust": "wave", "burrow": "worm", "bubbles": "bubble", "shards": "shard", "stones": "stone"}

var m
var phase := 0
var frames := 0
var ok := true
var kor0 := 0
var kind0 := -1
var saw_bar := false


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		ok = false
		print("BOSS FAIL: ", msg)


func _is_sig(w: Dictionary, sig: String) -> bool:
	if sig == "gust":
		return str(w["type"]) == "wave" and w.get("gust", false)
	return str(w["type"]) == SIG_TYPES[sig]


func _unit() -> void:
	var B = load("res://scripts/boss_fx.gd")
	var dt := 1.0 / 60.0
	for k in B.BOSSES.size():
		var b = B.new()
		root.add_child(b)
		b.view = Vector2(720, 1280)
		b.ground_y = 1130.0
		var sig: String = B.BOSSES[k]["sig"]
		var dur := 20.0 if k == 6 else 16.0
		b.start(k, dur)
		_check(m.LangScript.EN.has(B.BOSSES[k]["story"]), "hikâye çevirisi yok: %d" % k)
		# Giriş: hasar ve saldırı yok
		_check(b.in_intro(), "patron %d girişsiz başladı" % k)
		var early := 0.0
		var t := 0.0
		while t < B.INTRO - 0.02:
			early += b.update(dt, Vector2(300, 600), 24.0)
			_check(b._warns.is_empty() and b._shots.is_empty(), "patron %d girişte saldırdı" % k)
			t += dt
		_check(early == 0.0, "patron %d girişte vurdu" % k)
		for i in 3:
			b.update(dt, Vector2(300, 600), 24.0)
			t += dt
		_check(not b.in_intro(), "patron %d girişi bitmedi" % k)
		# Saldırılar: imza uyarısı >= 0.7 sn, imza mermisi ancak uyarı dolunca çıkar
		var sig_warns := 0
		var sig_early_shot := false
		var atk1 := 0
		var atk2 := 0
		var phase_ok := true
		var n_warn := 0
		var fy := 600.0
		var bot_hits := 0
		while t < dur:
			var pending_sig := false
			for w: Dictionary in b._warns:
				if not w.has("t0"):
					w["t0"] = float(w["t"])
					_check(float(w["t"]) >= 0.7 or not (sig != "" and _is_sig(w, sig)), "patron %d imza uyarısı kısa" % k)
					if sig != "" and _is_sig(w, sig):
						sig_warns += 1
					if t < dur * 0.5:
						atk1 += 1
					else:
						atk2 += 1
				if sig != "" and _is_sig(w, sig):
					pending_sig = true
			if sig != "" and sig_warns > 0 and pending_sig and sig_warns == 1:
				for s: Dictionary in b._shots:
					if str(s["type"]) == SIG_SHOT[sig] and (sig != "roots" or s.get("style", "") == "roots") and (sig != "gust" or s.get("gust", false)):
						sig_early_shot = true
			# Basit bot: güvenli yüksekliğe sınırlı hızla gider
			var ty: float = b.bot_target_y(Vector2(300, fy))
			if ty > 0.0:
				fy = move_toward(fy, ty, 520.0 * dt)
			var hits0: int = b.hits
			b.update(dt, Vector2(300, fy), 24.0)
			bot_hits += b.hits - hits0
			if (t < dur * 0.5 - 0.05 and b.phase != 1) or (t > dur * 0.5 + 0.05 and b.phase != 2):
				phase_ok = false
			t += dt
		_check(phase_ok, "patron %d 2. evre yarı sürede başlamadı" % k)
		_check(b.phase == 2, "patron %d 2. evreye geçmedi" % k)
		_check(atk2 > atk1, "patron %d 2. evrede saldırı sıklaşmadı (%d -> %d)" % [k, atk1, atk2])
		if sig != "":
			_check(sig_warns >= 2, "patron %d imza saldırısı yapmadı (%d)" % [k, sig_warns])
			_check(not sig_early_shot, "patron %d imza saldırısı uyarı bitmeden geldi" % k)
		print("BOSS info: kind=%d sig=%s attacks %d/%d sig=%d bot_hits=%d" % [k, sig, atk1, atk2, sig_warns, bot_hits])
		_check(bot_hits <= 5, "patron %d botu çok vurdu (%d)" % [k, bot_hits])
		if k == 6:
			_check(b.max_hp == 3, "Ayaz'ın canı yok")
		# Yenilgi animasyonu
		b.defeat()
		_check(b.dying() and not b.active and b._shots.is_empty(), "patron %d yenilgi başlamadı" % k)
		var d := 0.0
		var dt_sum := 0.0
		while b.dying() and dt_sum < 3.0:
			d += b.update(dt, Vector2(300, 600), 24.0)
			dt_sum += dt
		_check(d == 0.0, "patron %d yenilirken vurdu" % k)
		_check(absf(dt_sum - B.DIE) < 0.1, "patron %d yenilgi süresi %.2f" % [k, dt_sum])
		b.queue_free()


func _process(_delta: float) -> bool:
	frames += 1
	match phase:
		0:
			if frames < 30:
				return false
			_unit()
			# Oyunda: Orman patronu, ilk zafer +100 Kor ve hikâye, bir kez
			m.progress.life["runs"] = 10
			m.progress.bosses_beaten = []
			m._start()
			m.newbie_bounce = 0
			m.spirit_at = -1.0
			m.meters = 260.0
			phase = 1
			frames = 0
		1, 2:
			m.temp = 80.0
			m.fire.position.y = 600.0
			m.vel.y = 0.0
			m.pw_time["shield"] = 99.0
			m.bev_t = 0.0
			m.chase_t = 0.0
			m.chase_warn = 0.0
			if m.card_ui != null:
				m.card_ui.pick(0)
			if phase == 1:
				if not m.boss_fx.active:
					if frames > 400:
						_check(false, "patron gelmedi")
						phase = 3
					return false
				kind0 = m.boss_fx.kind
				_check(kind0 == 0, "Orman'da Kara Baykuş gelmedi (%d)" % kind0)
				kor0 = m.progress.kor
				phase = 2
				frames = 0
				return false
			if m.hud.boss_frac >= 0.0 and m.hud.boss_name != "":
				saw_bar = true
			if m.boss_t > 0.0 and frames < int(60.0 * (m.BOSS_LEN + 4.0)):
				return false
			_check(saw_bar, "HUD patron çubuğu görünmedi")
			_check(m.boss_t <= 0.0, "patron anı bitmedi")
			_check(m.boss_fx.dying(), "yenilgi animasyonu başlamadı")
			_check(m.progress.bosses_beaten.has(kind0), "ilk zafer kaydedilmedi")
			_check(m.progress.kor >= kor0 + m.BOSS_FIRST_KOR + m.BOSS_KOR, "ilk zafer ödülü verilmedi")
			# Kayıttan geri gelir
			var P = load("res://scripts/progress.gd")
			var p2 = P.new()
			p2.load_data()
			_check(p2.bosses_beaten.has(kind0), "ilk zafer kayda yazılmadı")
			# İkinci kez: ödül yok
			var k1: int = m.progress.kor
			m.boss_fx.start(kind0, 16.0)
			m._boss_defeated()
			_check(m.progress.kor == k1, "ilk zafer ödülü iki kez verildi")
			m.progress.bosses_beaten.erase(kind0)
			m.progress.save()
			phase = 3
		3:
			print("BOSS ", "PASS" if ok else "FAIL")
			quit(0 if ok else 1)
	return false
