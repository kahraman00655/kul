extends SceneTree
## 1.88 yeni engeller testi: su fıskiyesi, sallanan gülle, yel değirmeni.
##  - her biri kendi bölüm türünden üretilir, sahneye eklenir, kayar ve ekrandan çıkınca silinir
##  - değince ısı düşer ve ölüm nedeni kaydedilir; güvenli yoldan (boşluktan) geçince hasar yok
##  - koruma (güçlendirici), kalkan ve atılma hasarı engeller
##  - geçilen engel bölüm derecesine sayılır (görülen/temiz), değirmenin içinden geçmek kıl payı
##  - Levels.NEW_AT / EXTRA_SEGS geçerli; açılış yazısı, ölüm ipucu ve çeviriler var
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/engel_test.gd  → "ENGEL PASS" / "ENGEL FAIL"

const Levels := preload("res://scripts/levels.gd")
const OB := preload("res://scripts/obstacle.gd")
const KINDS := ["geyser", "pendulum", "mill"]

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("ENGEL FAIL: ", msg)


func _reset() -> void:
	m._clear_fields()
	m.segments.pillars.clear()
	for h in m.hazards:
		h.queue_free()
	m.hazards.clear()
	for w in m.woods:
		w.queue_free()
	m.woods.clear()
	m.vel = Vector2.ZERO
	m.dash_t = 0.0
	m.gate_iframe = 0.0
	m.pw_time["shield"] = 0.0
	m.shield_hits = 0
	m.temp = 80.0
	m.last_hit = ""
	m.seg_seen = 0
	m.seg_good = 0
	m.seg_hits = 0
	m.seg_chain = 0


## Bölüm türünden bir engel üretir, zamanını dondurur
func _make(kind: String):
	m.seg_kind = kind
	var n0: int = m.obstacles.size()
	var nxt: float = m._spawn_obstacle(kind, maxf(m.speed, 1.0), 0.5)
	if m.obstacles.size() != n0 + 1:
		_fail("%s üretilmedi" % kind)
		return null
	if nxt <= 0.5 or nxt > 6.0:
		_fail("%s sonraki üretim süresi garip: %.2f" % [kind, nxt])
	var ob = m.obstacles[-1]
	ob.set_process(false)
	if ob.get_parent() == null:
		_fail("%s sahneye eklenmedi" % kind)
	if ob.position.x < m.view.x - 60.0:
		_fail("%s ekranın içinde doğdu (x=%d)" % [kind, int(ob.position.x)])
	return ob


## Alevi p'ye koyup bir kare etkileşim çalıştırır; düşen ısıyı döndürür
func _touch(p: Vector2) -> float:
	m.fire.position = p
	var t0: float = m.temp
	m._update_obstacles()
	return t0 - m.temp


func _geyser_cases() -> void:
	_reset()
	var ob = _make("geyser")
	if ob == null:
		return
	ob.position.x = m.fire_home_x
	if ob.top_y < 170.0 + 200.0:
		_fail("fıskiyenin üstünde güvenli yol dar: top=%d" % int(ob.top_y))
	# Sessiz evre: alçakta bile hasar yok
	ob._t = 0.0
	ob.erupt_at = 5.0
	if int(ob.geyser_state()[0]) != 0:
		_fail("fıskiye başta sessiz değil")
	if _touch(Vector2(ob.position.x, m.ground_y - 80.0)) > 0.0:
		_fail("sessiz fıskiye ısı aldı")
	# Uyarı evresi (0,8 sn): hâlâ hasar yok, ama uyarı görünür
	ob._t = 5.0 - 0.4
	if int(ob.geyser_state()[0]) != 1 or ob.warn_k() <= 0.0:
		_fail("fıskiye uyarı evresinde değil")
	if _touch(Vector2(ob.position.x, m.ground_y - 80.0)) > 0.0:
		_fail("uyarı evresinde hasar verdi (adil değil)")
	# Fışkırma: sütunun tepesine çıktı
	ob._t = 5.0 + OB.GEYSER_RISE + 0.2
	if absf(ob.water_top() - ob.top_y) > 1.0:
		_fail("su tepeye çıkmadı: %.0f / %.0f" % [ob.water_top(), ob.top_y])
	# Güvenli yol: işaretli çizginin üstü
	if _touch(Vector2(ob.position.x, ob.top_y - 60.0)) > 0.0:
		_fail("fıskiyenin üstünden geçerken hasar")
	# Sütunun yanı (dışarısı) güvenli
	if _touch(Vector2(ob.position.x - OB.GEYSER_W, m.ground_y - 200.0)) > 0.0:
		_fail("sütunun yanında hasar")
	var lost := _touch(Vector2(ob.position.x, m.ground_y - 200.0))
	print("ENGEL geyser lost=%.1f cause=%s vel.y=%.0f" % [lost, m.last_hit, m.vel.y])
	if lost < m.GEYSER_HIT * 0.5:
		_fail("fıskiye ısı almadı")
	if m.last_hit != "geyser":
		_fail("ölüm nedeni fıskiye değil: " + m.last_hit)
	if m.vel.y > -300.0:
		_fail("su alevi yukarı itmedi")
	if m.seg_hits != 1:
		_fail("darbe sayılmadı")
	# Aynı fıskiye ikinci kez vurmaz
	if _touch(Vector2(ob.position.x, m.ground_y - 200.0)) > 0.0:
		_fail("fıskiye ikinci kez vurdu")
	# Çekilme evresi hâlâ ıslatır (görünen su = tehlike)
	_reset()
	ob = _make("geyser")
	ob.position.x = m.fire_home_x
	ob.erupt_at = 5.0
	ob._t = 5.0 + OB.GEYSER_RISE + OB.GEYSER_UP + OB.GEYSER_FALL * 0.3
	var wt: float = ob.water_top()
	if wt >= m.ground_y - 10.0 or wt <= ob.top_y:
		_fail("çekilen su yüksekliği yanlış: %.0f" % wt)
	if _touch(Vector2(ob.position.x, wt + 60.0)) <= 0.0:
		_fail("çekilen su hasar vermedi")


func _pendulum_cases() -> void:
	_reset()
	var ob = _make("pendulum")
	if ob == null:
		return
	ob.position.x = m.fire_home_x
	if m.ground_y - ob.lowest_y() < 250.0:
		_fail("güllenin altında güvenli yol dar: %d" % int(m.ground_y - ob.lowest_y()))
	if ob.lowest_y() < m.view.y * 0.4:
		_fail("gülle çok kısa, tehdit yok")
	ob._t = 0.0
	ob.phase = 0.0   # en alçak noktada, en hızlı
	# Güvenli yol: en alçak noktanın altı, her açıda
	for ph in [0.0, 1.0, 2.0, PI * 0.5, PI * 1.5]:
		ob.phase = ph
		if _touch(Vector2(ob.position.x, ob.lowest_y() + 40.0)) > 0.0:
			_fail("güllenin altından geçerken hasar (faz %.1f)" % ph)
	ob.phase = 0.0
	var lost := _touch(ob.ball_pos())
	print("ENGEL pendulum lost=%.1f cause=%s vel=%s stone=%s" % [lost, m.last_hit, m.vel, ob.stone])
	if lost < m.PENDULUM_HIT * 0.5:
		_fail("gülle ısı almadı")
	if m.last_hit != "pendulum":
		_fail("ölüm nedeni gülle değil: " + m.last_hit)
	if m.vel.length() < 200.0:
		_fail("gülle alevi savurmadı")
	# Gülle uç noktadayken onun ters tarafı açık
	_reset()
	ob = _make("pendulum")
	ob.position.x = m.fire_home_x
	ob._t = 0.0
	ob.phase = PI * 0.5  # sağ uçta
	var bp: Vector2 = ob.ball_pos()
	if bp.x <= ob.position.x + 100.0:
		_fail("gülle uçta değil")
	if _touch(Vector2(ob.position.x - 200.0, bp.y)) > 0.0:
		_fail("güllenin uzak tarafında hasar")


func _mill_cases() -> void:
	_reset()
	var ob = _make("mill")
	if ob == null:
		return
	ob.position.x = m.fire_home_x
	if ob.mill_top() - 170.0 < 220.0:
		_fail("değirmenin üstünde güvenli yol dar: %d" % int(ob.mill_top() - 170.0))
	ob._t = 0.0
	ob.phase = 0.0     # kanatlar 0, 90, 180, 270 derecede (+ yatay ve dikey)
	# Üstten geçiş güvenli
	if _touch(Vector2(ob.position.x, ob.mill_top() - 40.0)) > 0.0:
		_fail("değirmenin üstünden geçerken hasar")
	# İki kanadın arası (45 derece) güvenli
	var gap_p: Vector2 = ob.position + Vector2(cos(-PI * 0.25), sin(-PI * 0.25)) * ob.length * 0.7
	if _touch(gap_p) > 0.0:
		_fail("kanatların arasındaki boşlukta hasar")
	# Kanat ucu: hasar
	var lost := _touch(ob.position + Vector2(ob.length * 0.75, 0.0))
	print("ENGEL mill lost=%.1f cause=%s vel=%s" % [lost, m.last_hit, m.vel])
	if lost < m.MILL_HIT * 0.5:
		_fail("değirmen kanadı ısı almadı")
	if m.last_hit != "mill":
		_fail("ölüm nedeni değirmen değil: " + m.last_hit)
	if m.vel.y > -200.0:
		_fail("kanat alevi yukarı (güvenli yola) itmedi")
	# Kule de katı
	_reset()
	ob = _make("mill")
	ob.position.x = m.fire_home_x
	ob.set_process(false)
	ob._t = 0.0
	ob.phase = PI * 0.25
	if _touch(Vector2(ob.position.x, m.ground_y - 40.0)) <= 0.0:
		_fail("değirmen kulesine değince hasar yok")
	# Dönüş: zaman ilerleyince kanat yer değiştirir
	var a0: float = ob.blade_angle(0)
	ob._t = 0.5
	if absf(ob.blade_angle(0) - a0) < 0.3:
		_fail("değirmen dönmüyor")


## Koruma güçlendiricisi, kalkan ve atılma: hasar yok
func _immunity_cases() -> void:
	for mode in ["shield", "hits", "dash"]:
		for kind in KINDS:
			_reset()
			var ob = _make(kind)
			ob.position.x = m.fire_home_x
			ob._t = 0.0
			var p := Vector2.ZERO
			match kind:
				"geyser":
					ob.erupt_at = 1.0
					ob._t = 1.0 + OB.GEYSER_RISE + 0.2
					p = Vector2(ob.position.x, m.ground_y - 200.0)
				"pendulum":
					ob.phase = 0.0
					p = ob.ball_pos()
				"mill":
					ob.phase = 0.0
					p = ob.position + Vector2(ob.length * 0.75, 0.0)
			match mode:
				"shield":
					m.pw_time["shield"] = 5.0
				"hits":
					m.shield_hits = 1
				"dash":
					m.dash_t = 0.3
			var hits0: int = m.seg_hits
			var lost := _touch(p)
			if lost > 0.0 or m.seg_hits != hits0:
				_fail("%s %s ile hasar verdi (%.1f)" % [kind, mode, lost])
			if mode == "hits" and m.shield_hits != 0:
				_fail("%s kalkanı harcamadı" % kind)


## Geçilen engel bölüm derecesine sayılır; darbe alınan sayılmaz
func _grade_cases() -> void:
	for kind in KINDS:
		_reset()
		m.seg_kind = kind
		var clean = _make(kind)
		clean.position.x = -200.0 if kind == "geyser" else -400.0
		m.fire.position = Vector2(m.fire_home_x, 170.0 + 40.0)
		var b0: int = m.bonus
		m._update_obstacles()
		if m.seg_seen != 1 or m.seg_good != 1 or not clean.passed:
			_fail("%s temiz geçiş sayılmadı (%d/%d)" % [kind, m.seg_good, m.seg_seen])
		if m.bonus <= b0:
			_fail("%s geçişi puan vermedi" % kind)
		m._update_obstacles()
		if m.seg_seen != 1:
			_fail("%s iki kez sayıldı" % kind)
		var hurt = _make(kind)
		hurt.used = true
		hurt.set_meta("hurt", true)
		hurt.position.x = clean.position.x
		m._update_obstacles()
		if m.seg_seen != 2 or m.seg_good != 1:
			_fail("%s darbe alınan geçiş temiz sayıldı (%d/%d)" % [kind, m.seg_good, m.seg_seen])
		if m.seg_grade(m.seg_seen, m.seg_good, 1) != 0:
			_fail("%s derece hesabı" % kind)
		if m.seg_grade(1, 1, 0) != 2:
			_fail("mükemmel derece hesabı")
	# Kıl payı: değirmenin kanat çemberinden temiz geçmek ödüllü
	_reset()
	var ob = _make("mill")
	ob.position.x = m.fire_home_x + 1.0
	ob._t = 0.0
	ob.phase = PI * 0.25
	m.fire.position = ob.position + Vector2(-ob.length * 0.6, 0.0)
	if m.KINDLING:
		# 1.97 Kıvılcım: kıl payı kanada yakınlıkla ölçülür: alev bir kanadın 25 px yanından geçsin
		var dir := Vector2.from_angle(ob.blade_angle(0))
		m.fire.position = ob.position + dir * ob.length * 0.6 + dir.orthogonal() * (ob.BLADE_HW + 8.0 + 25.0)
		if ob.hits(m.fire.position):
			_fail("değirmen sıyırma noktası kanada değiyor")
	m._update_obstacles()
	if not ob.near:
		_fail("değirmen içinden geçiş fark edilmedi")
	var n0: int = int(m.stats["near"])
	ob.position.x = -400.0
	m._update_obstacles()
	if int(m.stats["near"]) != n0 + 1:
		_fail("değirmen kıl payı sayılmadı")
	# Bölüm bitince derece verilir ve Kor gelir
	_reset()
	m.seg_kind = "mill"
	m.seg_seen = 3
	m.seg_good = 3
	var k0: int = m.progress.kor
	m._end_segment()
	if int(m.progress.kor) - k0 < 15:
		_fail("mükemmel değirmen bölümü Kor vermedi")


## Kaydırma, temizlik, Güneş Patlaması
func _life_cases() -> void:
	_reset()
	for kind in KINDS:
		var ob = _make(kind)
		ob.set_process(true)
	var x0: float = m.obstacles[0].position.x
	m._update_play(1.0 / 60.0)
	if m.obstacles.size() > 0 and m.obstacles[0].position.x >= x0:
		_fail("engel kaymıyor")
	for ob in m.obstacles:
		ob.position.x = -2000.0
	m._update_play(1.0 / 60.0)
	if not m.obstacles.is_empty():
		_fail("ekrandan çıkan engel silinmedi")
	for kind in KINDS:
		var ob = _make(kind)
		ob.position.x = m.view.x * 0.6
	if m._screen_busy() < 3:
		_fail("engeller ekran yoğunluğuna sayılmıyor")
	m.sun_charge = m.SUN_CHARGE_NEED
	m._sun_blast()
	if not m.obstacles.is_empty():
		_fail("Güneş Patlaması engelleri temizlemedi")
	var ob2 = _make("mill")
	m._clear_fields()
	if not m.obstacles.is_empty() or is_instance_valid(ob2) and not ob2.is_queued_for_deletion():
		_fail("_clear_fields engelleri temizlemedi")


## Test oyuncusu güvenli yüksekliği seçer
func _bot_cases() -> void:
	for kind in KINDS:
		_reset()
		var ob = _make(kind)
		ob.position.x = m.fire_home_x + 300.0
		var y: float = m._obstacle_target_y()
		if y < 170.0 or y > m.ground_y - 100.0:
			_fail("%s bot hedefi ekran dışı: %d" % [kind, int(y)])
		# Hedef yükseklikte engelin ekseninden geçen alev hiç değmez
		ob._t = 0.0
		var bad := 0
		for i in 40:
			ob._t = i * 0.1
			ob.position.x = m.fire_home_x
			if ob.hits(Vector2(m.fire_home_x, y)):
				bad += 1
			if kind == "mill" or kind == "pendulum":
				for dx in [-150.0, 150.0]:
					if ob.hits(Vector2(m.fire_home_x + dx, y)):
						bad += 1
		if bad > 0:
			_fail("%s bot hedefi güvenli değil (%d)" % [kind, bad])


func _level_cases() -> void:
	var used := {}
	for g in Levels.NEW_AT:
		var k: String = Levels.NEW_AT[g]
		if used.has(k):
			_fail("%s iki kez YENİ" % k)
		used[k] = g
	for k in KINDS:
		if not used.has(k):
			_fail("%s NEW_AT'ta yok" % k)
			continue
		var g: int = used[k]
		if Levels.index_in_world(g) == Levels.PER_WORLD - 1:
			_fail("%s Bekçi bölümünde tanıtılıyor" % k)
		if Levels.world_of(g) < 1 or Levels.world_of(g) > 4:
			_fail("%s 2-5. dünya dışında tanıtılıyor" % k)
		if Levels.twist(g) != "":
			_fail("%s sürprizli bölümde tanıtılıyor" % k)
		if not (Levels.data(g)["segs"] as Array).has(k):
			_fail("%s tanıtıldığı bölümde yok" % k)
		if str(Levels.data(g)["new"]) != k:
			_fail("%s YENİ bilgisi yok" % k)
		# İlk görünüş tanıtım bölümünde; sonra 2-4 bölümde daha
		var count := 0
		for gg in Levels.COUNT:
			if (Levels.data(gg)["segs"] as Array).has(k):
				count += 1
				if gg < g:
					_fail("%s tanıtılmadan önce geliyor (%s)" % [k, Levels.title(gg)])
		if count < 3 or count > 5:
			_fail("%s bölüm sayısı %d" % [k, count])
		if not m.SEG_BANNERS.has(k):
			_fail("%s açılış yazısı yok" % k)
		var lines: PackedStringArray = str(m.SEG_BANNERS[k]).split("\n")
		if lines.size() != 2:
			_fail("%s açılış yazısı 2 satır değil" % k)
	for g in Levels.EXTRA_SEGS:
		if Levels.index_in_world(g) == Levels.PER_WORLD - 1:
			_fail("EXTRA_SEGS Bekçi bölümünde: %s" % Levels.title(g))
		for k in Levels.EXTRA_SEGS[g]:
			if not KINDS.has(k):
				_fail("EXTRA_SEGS bilinmeyen tür %s" % k)
	# Akış verisi değişmedi: segs_of yeni dizi döner, dünya listesine dokunmaz
	var before: int = (Levels.WORLDS[1]["segs"][4] as Array).size()
	Levels.data(11)
	Levels.data(11)
	if (Levels.WORLDS[1]["segs"][4] as Array).size() != before:
		_fail("data() dünya listesini değiştirdi")
	# Ölüm ipucu ve çeviriler
	m.set_message_translation(false)
	for c in KINDS:
		m.death_cause = c
		var tip: String = m._cause_text()
		if tip == "":
			_fail("%s ölüm ipucu yok" % c)
		for f in ["lang_de", "lang_es", "lang_pt", "lang_ru", "lang_id", "lang"]:
			var src := FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
			if not src.contains(_esc(tip)) or not src.contains(_esc(str(m.SEG_BANNERS[c]))):
				_fail("%s çevirisi eksik (%s)" % [c, f])
	m.death_cause = ""
	m.set_message_translation(true)


func _esc(s: String) -> String:
	return "\"" + s.replace("\n", "\\n") + "\":"


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				m.progress.life["runs"] = 10
				m.progress.tutorial_done = true
				m._start()
				m.newbie_bounce = 0
				m.gust_timer = 999.0
				m.run_intro_t = 0.0
				phase = 1
		1:
			if m.state != m.State.PLAYING:
				_fail("oyun başlamadı")
			_geyser_cases()
			_pendulum_cases()
			_mill_cases()
			_immunity_cases()
			_grade_cases()
			_bot_cases()
			_life_cases()
			_level_cases()
			print("ENGEL PASS" if ok else "ENGEL FAIL")
			quit(0 if ok else 1)
			phase = 2
	return false
