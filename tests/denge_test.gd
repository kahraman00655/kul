extends SceneTree
## Denge testi (1.92):
##  - bölüm başında odun güvencesi: W5 bölümünde (5-4) doğal odun çıkışı kapalıyken bile alev ilk
##    4 sn içinde kendi hizasında bir kuru odun alır
##  - ilk çeyrekte ısı %45'in altındayken ekranda odun yoksa 2,5 sn içinde ulaşılabilir odun gelir;
##    ısı yüksekken, bölümün ilk çeyreğinden sonra ve ekran kalabalıkken gelmez
##  - 2.03 (W5-W7): bölümün her yerinde ısı %40'ın altındayken önde odun yoksa ~1,4 sn içinde odun gelir;
##    %40'ın üstünde (ilk çeyrek dışında) gelmez
##  - düşük kare hızı (20 fps) ve 0,25 sn'lik kare sıçraması: alev kayanın içinden geçmez, zeminin
##    altına düşmez, fıskiye ve sarkıt alevin içinden "atlamaz" (çarpışma kaçmaz)
## Çalıştırma: godot --headless --fixed-fps 20 -s res://tests/denge_test.gd  → "DENGE PASS" / "DENGE FAIL"
##             (60 fps ile de geçer)

const G := 31   # 5-4: Karlı Dağ (5-3 artık sınırlı ısı bölümü: odun yok)
const HZ := preload("res://scripts/hazard.gd")
const OB := preload("res://scripts/obstacle.gd")
const SEG := preload("res://scripts/segments.gd")

var m
var phase := 0
var t := 0.0
var ok := true
var play_t := 0.0
var fuel0 := 0
var got_dry_at := -1.0
var seen_at := -1.0
var hold_y := 640.0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("DENGE FAIL: ", msg)


func _clear_woods() -> void:
	for w in m.woods:
		w.queue_free()
	m.woods.clear()


func _clear_all() -> void:
	_clear_woods()
	for h in m.hazards:
		h.queue_free()
	m.hazards.clear()
	for ob in m.obstacles:
		ob.queue_free()
	m.obstacles.clear()
	m.segments.pillars.clear()
	m._clear_fields()


## Alevi sabit yükseklikte tut: yalnızca odun ulaşılabilirliğini ölçeriz
func _hold() -> void:
	m.fire.position.y = hold_y
	m.vel = Vector2.ZERO
	m.ground_iframe = 1.0
	m.spawn_timer = 99.0     # doğal odun çıkışı kapalı: gelen odun güvenceden gelir


func _dry_ahead() -> bool:
	for w in m.woods:
		if w.position.x > m.fire.position.x and w.fuel == m.WoodScript.Fuel.DRY and absf(w.position.y - hold_y) < 200.0:
			return true
	return false


func _guard_wood_ahead() -> bool:
	for w in m.woods:
		if w.position.x > m.fire.position.x + 30.0 and w.position.x < m.view.x + 90.0:
			return true
	return false


func _inside_rock(p: Dictionary) -> bool:
	var fx: float = m.fire.position.x
	var fy: float = m.fire.position.y
	var top: float = p["gap_y"] - p["gap"] * 0.5
	var bot: float = p["gap_y"] + p["gap"] * 0.5
	# Bir karelik kaydırma kadar sürtünme olur; alevin merkezi kayanın derinine girmemeli
	return absf(fx - float(p["x"])) < SEG.PILLAR_W * 0.25 and (fy < top - 1.0 or fy > bot + 1.0)


func _in_gap(p: Dictionary) -> bool:
	var fy: float = m.fire.position.y
	return fy >= float(p["gap_y"]) - float(p["gap"]) * 0.5 - 1.0 and fy <= float(p["gap_y"]) + float(p["gap"]) * 0.5 + 1.0


## Kayan dünyayı bir kez 0,25 sn'lik kareyle ilerlet (ana döngü kendi sınırını uygular)
func _spike() -> void:
	m._process(0.25)


func _tunnel_checks() -> void:
	print("DENGE kare süresi=%.3f" % root.get_process_delta_time())
	# --- Kaya: alevin önünde, alevin hizası kaya (boşluk yukarıda). Sıçrama kareleriyle ilerlet.
	_clear_all()
	m.run_intro_t = 0.0
	m.fire.position = Vector2(m.fire_home_x, 700.0)
	m.vel = Vector2(0.0, 0.0)
	m.segments.add_pillar(m.fire_home_x + 90.0, 330.0, 220.0)
	var p: Dictionary = m.segments.pillars[0]
	var inside := 0
	var hit := false
	var was_left := true
	for i in 40:
		m.temp = m.temp_max
		m.ground_iframe = 1.0
		if i % 2 == 0:
			_spike()
		else:
			m._process(1.0 / 20.0)
		if _inside_rock(p):
			inside += 1
		# Kayanın bir yanından öbürüne geçiş yalnızca boşluktan olur
		var left_now: bool = m.fire.position.x < float(p["x"])
		if was_left and not left_now and not _in_gap(p):
			_fail("alev kayanın içinden öbür yana geçti: y=%.0f" % m.fire.position.y)
		was_left = left_now
		hit = hit or bool(p["hit"])
		if m.fire.position.y > m.ground_y - 30.0 + 0.5:
			_fail("alev zeminin altına geçti: y=%.0f" % m.fire.position.y)
			break
	print("DENGE kaya içi kare=%d çarptı=%s alev=(%.0f,%.0f) kaya x=%.0f" % [inside, hit, m.fire.position.x, m.fire.position.y, float(p["x"])])
	if inside > 0:
		_fail("alev kayanın içinden geçti (%d kare)" % inside)
	if not hit:
		_fail("kaya çarpışması kaçtı")
	# --- Zemin: tam hızla düşerken 0,25 sn'lik kare
	_clear_all()
	m.fire.position = Vector2(m.fire_home_x, m.ground_y - 60.0)
	m.vel = Vector2(0.0, m.MAX_FALL)
	m.temp = m.temp_max
	_spike()
	if m.fire.position.y > m.ground_y - 30.0 + 0.5:
		_fail("sıçramalı karede alev zemine gömüldü: y=%.0f" % m.fire.position.y)
	# --- Fıskiye: su sütunu tepede, alev sütunun yüksekliğinde. Sıçrama kareleriyle yaklaşır.
	_clear_all()
	m.seg_kind = "geyser"
	m._spawn_obstacle("geyser", maxf(m.speed, 1.0), 0.5)
	var ob = m.obstacles[-1]
	ob.position.x = m.fire_home_x + 160.0
	var fy: float = m.ground_y - 160.0
	var geyser_hit := false
	for i in 30:
		ob._t = ob.erupt_at + OB.GEYSER_RISE + 0.1   # tepede kalsın
		m.fire.position = Vector2(m.fire_home_x, fy)
		m.vel = Vector2.ZERO
		m.temp = m.temp_max
		m.ground_iframe = 1.0
		_spike()
		if ob.used:
			geyser_hit = true
			break
		if ob.behind(m.fire.position.x):
			break
	if not geyser_hit:
		_fail("fıskiye alevin içinden atladı (çarpışma yok)")
	# Engelin kendi saati de sıçramada sınırlı: uyarı süresi düşük fps'te kısalmaz
	var t0: float = ob._t
	ob._process(0.25)
	if ob._t - t0 > m.MAX_FRAME_DT + 0.001:
		_fail("engel saati sıçramada %.3f sn ilerledi" % (ob._t - t0))
	# --- Sarkıt: alevin üstünden düşerken 0,25 sn'lik karelerle de çarpar
	_clear_all()
	var h = HZ.new()
	m.hazard_layer.add_child(h)
	h.position.x = m.fire_home_x
	h.setup_icicle(150.0, m.ground_y)
	m.hazards.append(h)
	h._t = HZ.ICICLE_WARN + 0.01
	m.fire.position = Vector2(m.fire_home_x, 520.0)
	var ice_hit := false
	for i in 40:
		h._process(0.25)
		if h.contains(m.fire.position):
			ice_hit = true
			break
		if h.position.y > m.ground_y:
			break
	if not ice_hit:
		_fail("düşen sarkıt alevin içinden geçti")
	_clear_all()


## Adil çarpışma: yeni engellerin ve Bekçi imza saldırılarının çarpışma alanı çizimden en çok
## yarım alev (12 px) büyük. Her durum: çizimin hemen dışı vurmaz, çizimin içi vurur.
func _fair_shot(s: Dictionary, fp: Vector2) -> bool:
	var bf = m.boss_fx
	bf._shots = [s]
	return bf.update(0.0, fp, 24.0) > 0.0


func _fair_checks() -> void:
	var gy: float = m.boss_fx.ground_y
	var c := Vector2(400.0, 600.0)
	# Buz kıymığı: 6 px yarı genişlikte ince elmas
	var sh := {"type": "shard", "p": c, "v": Vector2(-520.0, 0.0), "r": 12.0, "t": 0.0}
	if _fair_shot(sh.duplicate(), c + Vector2(0.0, 22.0)):
		_fail("kıymığın 22 px yanı vurdu (çizim 6 px)")
	if not _fair_shot(sh.duplicate(), c + Vector2(-10.0, 10.0)):
		_fail("kıymığa değen alev vurulmadı")
	# Zehir kabarcığı (r 26) ve kum solucanı (r 38)
	if _fair_shot({"type": "bubble", "p": c, "v": Vector2.ZERO, "r": 26.0, "t": 0.0}, c + Vector2(44.0, 0.0)):
		_fail("kabarcığın 18 px dışı vurdu")
	if not _fair_shot({"type": "bubble", "p": c, "v": Vector2.ZERO, "r": 26.0, "t": 0.0}, c + Vector2(34.0, 0.0)):
		_fail("kabarcığa değen alev vurulmadı")
	# Kökler: çıkış anında henüz alçak; tam boyda tabanı vurur
	var rt := {"type": "column", "style": "roots", "p": Vector2(c.x, gy), "v": Vector2.ZERO, "w": 300.0, "y0": gy - 380.0, "y1": gy + 40.0, "t": 0.01, "life": 0.9}
	if _fair_shot(rt.duplicate(), Vector2(c.x, gy - 200.0)):
		_fail("kökler daha büyümeden 200 px yukarıda vurdu")
	rt["t"] = 0.3
	if not _fair_shot(rt.duplicate(), Vector2(c.x, gy - 150.0)):
		_fail("büyümüş kökler vurmadı")
	# Taş blok (s 150: çizim 60 px yarı genişlik)
	if _fair_shot({"type": "stone", "p": c, "v": Vector2.ZERO, "s": 150.0, "r": 75.0, "t": 0.0, "landed": true}, c + Vector2(73.0, 0.0)):
		_fail("taşın 13 px dışı vurdu")
	m.boss_fx._shots = []
	# Değirmen: yelken göbeğe yakın daralır (çizimde ~19 px yarı genişlik)
	_clear_all()
	m.seg_kind = "mill"
	m._spawn_obstacle("mill", maxf(m.speed, 1.0), 0.5)
	var ob = m.obstacles[-1]
	ob._t = 0.0
	ob.phase = 0.0
	var up: Vector2 = ob.position + Vector2(0.0, -ob.length * 0.25)   # 3. kanat yukarı bakar
	if ob.hits(up + Vector2(31.0, 0.0)):
		_fail("değirmen yelkeninin dibinde 12 px dışı vurdu")
	if not ob.hits(up + Vector2(12.0, 0.0)):
		_fail("değirmen yelkenine değen alev vurulmadı")
	if not ob.hits(ob.position + Vector2(0.0, -ob.length * 0.9) + Vector2(30.0, 0.0)):
		_fail("değirmen yelkeninin ucu vurmadı")
	_clear_all()


func _process(delta: float) -> bool:
	t += delta
	if t > 40.0:
		_fail("zaman aşımı phase=%d" % phase)
		print("DENGE FAIL")
		quit()
		return false
	match phase:
		0:
			if t > 0.5:
				var p = m.progress
				p.life["runs"] = 10
				p.tutorial_done = true
				for i in G:
					p.level_stars[i] = maxi(int(p.level_stars[i]), 1)
				p.hearts = p.HEART_MAX
				m._enter_ready()
				m.autoplay = false
				m._start_level(G)
				phase = 1
				t = 0.0
		1:
			if m.state == m.State.READY and t > 3.0:
				m._enter_ready()
				m.pending_level = G
				m._start()
			if m.state == m.State.PLAYING:
				# Nefes anı atlandı: ilk dokunuş yapılmış gibi
				m.run_intro_t = 0.0
				m.world_card.hide()
				_clear_woods()
				_hold()
				fuel0 = int(m.stats.get("fuel", 0))
				play_t = 0.0
				phase = 2
				t = 0.0
		2:
			# Açılış odunu: ilk 4 sn içinde alevin hizasında kuru odun gelir ve alınır
			_hold()
			m.temp = minf(m.temp, m.temp_max * 0.9)
			play_t += minf(delta, m.MAX_FRAME_DT)   # oyun saati (ana döngü kareyi MAX_FRAME_DT ile sınırlar)
			if seen_at < 0.0 and _dry_ahead():
				seen_at = play_t
			if int(m.stats.get("fuel", 0)) > fuel0 and got_dry_at < 0.0:
				got_dry_at = play_t
			if got_dry_at >= 0.0 or play_t > 4.0:
				print("DENGE açılış odunu göründü=%.2f sn alındı=%.2f sn (lvl_play_t=%s)" % [seen_at, got_dry_at, str(m.get("lvl_play_t"))])
				if seen_at < 0.0 or seen_at > 3.0:
					_fail("açılışta kuru odun 3 sn içinde ekrana girmedi")
				if got_dry_at < 0.0 or got_dry_at > 4.0:
					_fail("açılış odunu ilk 4 sn içinde alınamadı")
				# İlk çeyrek, soğuk, ekranda odun yok
				_clear_woods()
				m.meters = m.start_m + m.level_len * 0.12
				play_t = 0.0
				seen_at = -1.0
				phase = 3
				t = 0.0
		3:
			_hold()
			m.temp = m.temp_max * 0.3
			play_t += minf(delta, m.MAX_FRAME_DT)   # oyun saati (ana döngü kareyi MAX_FRAME_DT ile sınırlar)
			if seen_at < 0.0 and _guard_wood_ahead():
				seen_at = play_t
			if seen_at >= 0.0 or play_t > 3.0:
				print("DENGE soğuk başlangıç odunu %.2f sn (seg=%s)" % [seen_at, m.seg_kind])
				if seen_at < 0.0 or seen_at > 2.5:
					_fail("ilk çeyrekte soğukken 2,5 sn içinde odun gelmedi")
				_clear_woods()
				play_t = 0.0
				phase = 4
				t = 0.0
		4:
			# Isı yüksekken güvence çalışmaz (doğal akış bozulmaz)
			_hold()
			m.temp = m.temp_max * 0.8
			play_t += minf(delta, m.MAX_FRAME_DT)   # oyun saati (ana döngü kareyi MAX_FRAME_DT ile sınırlar)
			if _guard_wood_ahead():
				_fail("ısı yüksekken güvence odunu geldi")
				play_t = 99.0
			if play_t > 3.0:
				_clear_woods()
				m.meters = m.start_m + m.level_len * 0.4
				play_t = 0.0
				phase = 5
		5:
			# Bölümün ilk çeyreğinden sonra güvence yok (2.03: W5-W7'de ısı %40'ın üstündeyken)
			_hold()
			m.temp = m.temp_max * (m.LATE_WOOD_HEAT + 0.03)
			play_t += minf(delta, m.MAX_FRAME_DT)   # oyun saati (ana döngü kareyi MAX_FRAME_DT ile sınırlar)
			if _guard_wood_ahead():
				_fail("ilk çeyrekten sonra güvence odunu geldi")
				play_t = 99.0
			if play_t > 3.0:
				_clear_woods()
				m.meters = m.start_m + m.level_len * 0.1
				# Ekran kalabalık: alevin arkasında 3 odun (ekranda) -> yeni odun beklemeli
				for i in 3:
					m._add_wood(60.0 + i * 50.0, 300.0 + i * 120.0, m.WoodScript.Fuel.NORMAL)
				play_t = 0.0
				phase = 6
		6:
			_hold()
			m.temp = m.temp_max * (m.LATE_WOOD_HEAT + 0.03)   # yalnız ilk çeyrek güvencesi (W5-W7 güvencesi ayrı sınanır)
			for w in m.woods:
				if w.position.x < 200.0:
					w.position.x = 60.0 + float(m.woods.find(w)) * 50.0   # yerinde kalsın
			play_t += minf(delta, m.MAX_FRAME_DT)   # oyun saati (ana döngü kareyi MAX_FRAME_DT ile sınırlar)
			if _guard_wood_ahead():
				_fail("ekran kalabalıkken güvence odunu geldi (_screen_busy=%d)" % m._screen_busy(true))
				play_t = 99.0
			if play_t > 3.0:
				_clear_woods()
				m.meters = m.start_m + m.level_len * 0.5
				m.early_dry_t = 0.0
				seen_at = -1.0
				play_t = 0.0
				phase = 8
		8:
			# 2.03: W5-W7'de bölümün ortasında da ısı düşükken odun kısa sürede gelir
			_hold()
			m.temp = m.temp_max * 0.3
			play_t += minf(delta, m.MAX_FRAME_DT)
			if seen_at < 0.0 and _guard_wood_ahead():
				seen_at = play_t
			if seen_at >= 0.0 or play_t > 4.0:
				print("DENGE W5-W7 düşük ısı odunu %.2f sn" % seen_at)
				if seen_at < 0.0 or seen_at > m.LATE_WOOD_WAIT + 0.6:
					_fail("W5-W7'de ısı düşükken odun gelmedi")
				_clear_woods()
				phase = 7
		7:
			_tunnel_checks()
			_fair_checks()
			print("DENGE PASS" if ok else "DENGE FAIL")
			quit()
	return false
