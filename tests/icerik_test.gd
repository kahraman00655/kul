extends SceneTree
## Yeni içerik testi: kor çiçeği (ısı + fırlatma + bonus + seri), kül girdabı (çekim, merkez hasarı,
## atılınca bağışıklık, Güneş Patlaması temizler), bölüm tanıtımı ve kaydırma/temizlik.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/icerik_test.gd  → "ICERIK PASS" / "ICERIK FAIL"

const Levels := preload("res://scripts/levels.gd")
const FS := preload("res://scripts/field_obj.gd")

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("ICERIK FAIL: ", msg)


func _reset_scene() -> void:
	m._clear_fields()
	m.segments.pillars.clear()
	m.hazards.clear()
	m.woods.clear()
	m.vel = Vector2.ZERO
	m.dash_t = 0.0
	m.gate_iframe = 0.0


func _step(n: int) -> void:
	for i in n:
		m._update_play(1.0 / 60.0)


func _bloom_case() -> void:
	_reset_scene()
	m.temp = 40.0
	var b0: int = m.bonus
	m.fire.position = Vector2(m.fire_home_x, m.ground_y - 60.0)
	m._add_field(FS.Kind.BLOOM, m.fire.position + Vector2(140.0, 20.0))
	var f = m.fields[0]
	var launched := false
	for i in 60:
		m.vel.y = maxf(m.vel.y, 0.0) if not f.used else m.vel.y
		m._update_play(1.0 / 60.0)
		if f.used and m.vel.y < -400.0:
			launched = true
		if f.used:
			break
	print("ICERIK bloom used=%s temp=%.1f bonus+%d vel.y=%.0f combo=%d" % [f.used, m.temp, m.bonus - b0, m.vel.y, m.combo])
	if not f.used:
		_fail("kor çiçeğine değince patlamadı")
	if m.temp < 40.0 + 6.0:
		_fail("kor çiçeği ısıtmadı")
	if m.bonus - b0 < 20:
		_fail("kor çiçeği puan vermedi")
	if not launched:
		_fail("kor çiçeği alevi yukarı fırlatmadı")
	if m.combo < 1:
		_fail("kor çiçeği seriye sayılmadı")
	# İkinci kez değmek ödül vermez
	var t1: float = m.temp
	m.fire.position = f.position
	m._update_fields(1.0 / 60.0)
	if m.temp > t1 + 0.01:
		_fail("patlamış çiçek tekrar ısıttı")


func _vortex_case(dash: bool) -> Dictionary:
	_reset_scene()
	m.temp = 80.0
	var c: Vector2 = Vector2(m.fire_home_x + 150.0, m.view.y * 0.5)
	m._add_field(FS.Kind.VORTEX, c)
	var f = m.fields[0]
	f.set_process(false)   # girdabı sabit tut, sadece etkisini ölç
	m.fire.position = c + Vector2(-150.0, 0.0)
	var pulled := 0.0
	m.vel = Vector2.ZERO
	m.dash_t = 1.0 if dash else 0.0
	m._update_fields(0.1)
	pulled = m.vel.x
	# Merkeze koy: hasar
	m.vel = Vector2.ZERO
	m.last_hit = ""
	var t0: float = m.temp
	m.fire.position = c
	m._update_fields(1.0 / 60.0)
	var hit: float = t0 - m.temp
	var pushed: float = m.vel.length()
	# Bekleme süresinde ikinci hasar yok
	m.fire.position = c
	var t2: float = m.temp
	m._update_fields(1.0 / 60.0)
	var again: float = t2 - m.temp
	return {"pulled": pulled, "hit": hit, "pushed": pushed, "again": again, "cause": m.last_hit}


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				m.progress.life["runs"] = 10
				m._start()
				m.newbie_bounce = 0
				m.gust_timer = 999.0
				phase = 1
		1:
			# Bölüm verisi: yeni türler bir bölümde YENİ olarak tanıtılıyor ve banner'ları var
			var seen := {}
			for g in Levels.COUNT:
				for k in Levels.data(g)["segs"]:
					seen[k] = true
			for k in ["blooms", "vortex"]:
				if not seen.has(k):
					_fail("%s hiçbir bölümde yok" % k)
				if not m.SEG_BANNERS.has(k):
					_fail("%s açılış yazısı yok" % k)
				if not Levels.NEW_AT.values().has(k):
					_fail("%s YENİ olarak tanıtılmıyor" % k)
			_bloom_case()
			var v := _vortex_case(false)
			print("ICERIK vortex ", v)
			if v["pulled"] <= 10.0:
				_fail("girdap alevi çekmedi")
			if v["hit"] < 10.0:
				_fail("girdap merkezi ısı almadı")
			if v["cause"] != "vortex":
				_fail("ölüm nedeni girdap olarak kaydedilmedi")
			if v["pushed"] < 300.0:
				_fail("girdap merkezinden dışarı itmedi")
			if v["again"] > 0.01:
				_fail("girdap bekleme süresi çalışmıyor")
			m.death_cause = "vortex"
			if m._cause_text() == "":
				_fail("girdap ölüm metni yok")
			var vd := _vortex_case(true)
			print("ICERIK vortex+dash ", vd)
			if absf(vd["pulled"]) > 0.01 or vd["hit"] > 0.01:
				_fail("atılırken girdap etkiledi")
			# Güneş Patlaması girdabı temizler
			_reset_scene()
			m._add_field(FS.Kind.VORTEX, Vector2(m.fire_home_x + 200.0, 600.0))
			m.sun_charge = m.SUN_CHARGE_NEED
			m._sun_blast()
			if not m.fields.is_empty():
				_fail("Güneş Patlaması girdabı temizlemedi")
			# Kaydırma: ekrandan çıkan nesne silinir
			_reset_scene()
			m._add_field(FS.Kind.BLOOM, Vector2(10.0, 900.0))
			m._scroll(1.0, 600.0)
			if not m.fields.is_empty():
				_fail("ekrandan çıkan çiçek silinmedi")
			# Bölüm türü gerçekten nesne üretiyor
			m.seg_kind = "vortex"
			m._spawn_new_segment()
			m.seg_kind = "blooms"
			m._spawn_new_segment()
			if m.fields.size() != 2:
				_fail("bölüm türleri nesne üretmedi (%d)" % m.fields.size())
			m.seg_kind = ""
			print("ICERIK PASS" if ok else "ICERIK FAIL")
			quit(0 if ok else 1)
			phase = 2
	return false
