extends SceneTree
## Bölüm hedefleri ve son nefes testi:
##  - 49 bölümün her birinde 3 hedef satırı var (yazılar boş değil, biçim kalıntısı yok); hedef türleri bilinen türler
##  - ilerleme yazıları: güneş parçası, kor tozu, kıl payı, Alev Koşusu, ALEV kademesi
##  - sönüş ekranında hedef satırları ve en yakın tutmamış hedef ("1 parça daha!" vb.)
##  - bölüm başında hedefler yalnız ilk denemede ~2 sn görünür
##  - son nefes: soğuyarak sönünce pencere açılır, yakıt kurtarır (%12 ısı), denemede yalnız bir kez;
##    dışarıdan sıfırlanan ısı ve ölümcül darbe pencere açmaz; pencere bitince söner
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/hedef_test.gd  → "HEDEF PASS" / "HEDEF FAIL"

const G := 16   # 3-3: üçüncü hedef "kıl payı"
const KINDS := ["hits", "nohit", "collect", "flow", "perfect", "skim", "tier", "blaze"]

var m
var L: Script
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	_run.call_deferred()


func _fail(msg: String) -> void:
	ok = false
	print("HEDEF FAIL: ", msg)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _static_checks() -> void:
	L = load("res://scripts/levels.gd")
	var kinds := {}
	for g in L.COUNT:
		var g3: Dictionary = L.goal3(g)
		var k := str(g3.get("kind", ""))
		kinds[k] = int(kinds.get(k, 0)) + 1
		if not KINDS.has(k):
			_fail("%s bilinmeyen hedef türü %s" % [L.title(g), k])
		# Ana sahnede hedef satırları (bölüm başı ve canlı)
		m.level_mode = true
		m.level_g = g
		m.level_tinfo = L.type_of(g)
		m.level_type = str(m.level_tinfo.get("kind", ""))
		m.level_goal3 = g3 if m.level_type != "perfect" else {"kind": "perfect", "n": int(m.level_tinfo.get("n", 8))}
		m.level_len = float(L.data(g)["len"])
		for live in [false, true]:
			var gl: Array = m.level_goals(live)
			if gl.size() != 3:
				_fail("%s hedef sayısı %d" % [L.title(g), gl.size()])
				continue
			for gd: Dictionary in gl:
				var t := str(gd["text"])
				if t.strip_edges() == "" or t.find("%d") >= 0 or t.find("%s") >= 0:
					_fail("%s hedef yazısı bozuk: '%s'" % [L.title(g), t])
	for k in ["skim", "tier", "blaze"]:
		if int(kinds.get(k, 0)) < 3:
			_fail("beceri hedefi az: %s x%d" % [k, int(kinds.get(k, 0))])
	if str(L.goal3(G)["kind"]) != "skim":
		_fail("3-3 hedefi kıl payı değil")
	print("HEDEF türler ", kinds)


func _progress_checks() -> void:
	m.level_g = G
	m.level_tinfo = {}
	m.level_type = ""
	m.level_len = float(L.data(G)["len"])
	m.level_shards = 2
	m.level_skims = 2
	m.level_goal3 = {"kind": "skim", "n": 5}
	var gl: Array = m.level_goals(true)
	if str(gl[1]["text"]) != m.tr("Güneş parçası %d/%d") % [2, 3]:
		_fail("parça ilerlemesi: " + str(gl[1]["text"]))
	if str(gl[2]["text"]) != m.tr("Kıl payı %d/%d") % [2, 5]:
		_fail("kıl payı ilerlemesi: " + str(gl[2]["text"]))
	if m.goal_next_line(gl) != m.tr("1 parça daha!"):
		_fail("sıradaki hedef parça değil: " + m.goal_next_line(gl))
	m.level_shards = 0
	m.level_skims = 4
	gl = m.level_goals(true)
	if m.goal_next_line(gl) != m.tr("%d kıl payı daha") % 1:
		_fail("sıradaki hedef kıl payı değil: " + m.goal_next_line(gl))
	m.level_skims = 5
	gl = m.level_goals(true)
	if not bool(gl[2]["on"]) or not m._goal3_done():
		_fail("5/5 kıl payı tutmadı")
	m.level_goal3 = {"kind": "collect", "n": 30}
	m.level_embers = 21
	gl = m.level_goals(true)
	if str(gl[2]["text"]) != m.tr("Kor tozu %d/%d") % [21, 30] or m.goal_next_line(gl) != m.tr("%d kor tozu daha") % 9:
		_fail("kor tozu ilerlemesi: %s / %s" % [gl[2]["text"], m.goal_next_line(gl)])
	m.level_goal3 = {"kind": "blaze", "n": 20}
	m.level_blaze_kor = 7
	gl = m.level_goals(true)
	if str(gl[2]["text"]) != m.tr("Alev Koşusu koru %d/%d") % [7, 20]:
		_fail("Alev Koşusu ilerlemesi: " + str(gl[2]["text"]))
	m.level_goal3 = {"kind": "tier", "n": 16}
	m.level_tier_t = 12.6
	gl = m.level_goals(true)
	if str(gl[2]["text"]) != m.tr("ALEV kademesi %d/%d sn") % [12, 16] or m.goal_next_line(gl) != m.tr("ALEV kademesinde %d sn daha") % 4:
		_fail("ALEV kademesi ilerlemesi: %s / %s" % [gl[2]["text"], m.goal_next_line(gl)])
	# Bölüm sonu şeridi: hangi yıldız hangi hedeften
	var items: Array = m.level_end_goal_items(1 | 4)
	if items.size() != 3 or not bool(items[0]["on"]) or bool(items[1]["on"]) or not bool(items[2]["on"]):
		_fail("şerit hedefleri yanlış: " + str(items))


func _begin(_first: bool) -> void:
	var p = m.progress
	p.hearts = 5
	p.hearts_t = int(Time.get_unix_time_from_system())
	m._retry()
	await _wait_playing()


func _wait_playing() -> void:
	for i in 200:
		if m.state == m.State.PLAYING:
			break
		await process_frame
	for i in 300:
		if m.run_intro_t <= 0.0:
			break
		await process_frame
	await _frames(5)


func _wait_dead(max_frames: int) -> int:
	for i in max_frames:
		if m.state == m.State.DEAD:
			return i
		await process_frame
	return -1


func _run() -> void:
	await _frames(40)
	_static_checks()
	var p = m.progress
	p.life["runs"] = 10
	p.tutorial_done = true
	p.paid = true
	for i in L.COUNT:
		if int(p.level_stars[i]) == 0:
			p.level_stars[i] = 1
	p.level_stars[G] = 1
	p.inventory["revive"] = 0
	m.autoplay = false
	_progress_checks()

	# --- Bölüm başı hedefler: ilk denemede kart kapanınca ~2 sn
	m._enter_ready()
	m._start_level(G)
	await _wait_playing()
	if m.state != m.State.PLAYING:
		_fail("bölüm başlamadı")
	m.world_card.hide()
	var seen := false
	var gone_after := -1
	for i in 200:
		await process_frame
		if m.goals_hud.visible:
			seen = true
		elif seen and gone_after < 0:
			gone_after = i
	if not seen:
		_fail("bölüm başında hedef satırları görünmedi")
	elif gone_after < 0 or gone_after > 150:
		_fail("bölüm başı hedefler 2 sn sonra kapanmadı (%d kare)" % gone_after)
	if seen and (m.goals_hud.rows as Array).size() != 3:
		_fail("bölüm başında %d satır" % (m.goals_hud.rows as Array).size())

	# --- Normal sönüş: dışarıdan sıfırlanan ısı son nefes açmaz, hemen söner
	m.level_shards = 2
	var f := -1
	for i in 10:
		m.temp = 0.0
		await process_frame
		if m.state == m.State.DEAD:
			f = i
			break
	if f < 0:
		_fail("ısı sıfırken sönmedi (state=%d temp=%.2f lb=%.2f paused=%s)" % [m.state, m.temp, m.lb_t, m.paused])
	if m.lb_used:
		_fail("dışarıdan sıfırlanan ısı son nefes açtı")
	# Sönüş ekranı: hedef satırları + sıradaki hedef
	await _frames(int(m.DEATH_BEAT * 60.0) + 30)
	if not m.res_goals.visible:
		_fail("sönüş ekranında hedefler yok")
	else:
		var rows: Array = m.res_goals.rows
		var last: Dictionary = rows[rows.size() - 1] if rows.size() > 0 else {}
		if rows.size() != 4 or not bool(last.get("hi", false)) or str(last.get("text", "")) != m.tr("1 parça daha!"):
			_fail("sönüş ekranı sıradaki hedef yanlış: " + str(rows))
		print("HEDEF sönüş satırları ", rows)

	# --- Yeniden dene: hedefler bölüm başında görünmez; son nefes kurtarır (bir kez)
	await _begin(false)
	if m.state != m.State.PLAYING:
		_fail("yeniden deneme başlamadı (state=%d)" % m.state)
	if m.lb_used:
		_fail("yeni denemede son nefes sıfırlanmadı")
	var hud_seen := false
	for i in 30:
		await process_frame
		hud_seen = hud_seen or m.goals_hud.visible
	if hud_seen:
		_fail("yeniden denemede bölüm başı hedefler çıktı")
	m.last_hit = ""
	m.temp = 0.001
	await _frames(2)
	if not m.lb_used or m.lb_t <= 0.0 or m.state != m.State.PLAYING:
		_fail("son nefes açılmadı (used=%s t=%.2f state=%d)" % [m.lb_used, m.lb_t, m.state])
	if absf(Engine.time_scale - m.LAST_BREATH_SCALE) > 0.01:
		_fail("son nefeste ağır çekim yok: %.2f" % Engine.time_scale)
	# Pencerede yakıt: ısı geri gelir
	m.temp = 5.0
	await _frames(2)
	if m.state != m.State.PLAYING:
		_fail("son nefes kurtarmadı")
	if m.lb_t > 0.0 or absf(Engine.time_scale - 1.0) > 0.01:
		_fail("kurtuluşta pencere/ağır çekim kapanmadı")
	if m.temp < m.temp_max * m.LAST_BREATH_HEAT * 0.8:
		_fail("kurtuluş ısısı düşük: %.2f" % m.temp)
	if int(m.stats.get("last_breath_save", 0)) != 1:
		_fail("kurtuluş sayılmadı")
	# İkinci kez yok: soğuyarak sönünce doğrudan söner
	m.temp = 0.001
	f = await _wait_dead(6)
	if f < 0:
		_fail("ikinci son nefes açıldı / sönmedi")
	if int(m.stats.get("last_breath", 0)) != 1:
		_fail("son nefes birden çok açıldı: %d" % int(m.stats.get("last_breath", 0)))
	await _frames(int(m.DEATH_BEAT * 60.0) + 30)

	# --- Yeni deneme: pencere biterse söner (sonlu)
	await _begin(false)
	m.last_hit = ""
	m.temp = 0.001
	await _frames(2)
	if not m.lb_used:
		_fail("yeni denemede son nefes açılmadı")
	f = await _wait_dead(120)
	if f < 0 and int(m.stats.get("last_breath_save", 0)) == 0:
		_fail("son nefes penceresi bitmedi")
	elif f >= 0 and (f < 20 or f > 60):
		_fail("son nefes penceresi %d kare (beklenen ~36)" % f)
	await _frames(int(m.DEATH_BEAT * 60.0) + 30)

	# --- Ölümcül darbe: pencere yok
	await _begin(false)
	m.last_hit = "ice"
	m.last_hit_t = 0.0
	m.temp = 0.001
	f = await _wait_dead(4)
	if f < 0 or m.lb_used:
		_fail("ölümcül darbede son nefes açıldı")
	Engine.time_scale = 1.0
	print("HEDEF PASS" if ok else "HEDEF FAIL")
	quit(0 if ok else 1)
