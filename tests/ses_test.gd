extends SceneTree
## Ses testi: audio/sfx kayıtları (CC0) yüklenir ve çalar; kaydı olmayan adlar sentez sese düşer;
## art arda çalma sınırlanır; ses kapalıyken çalmaz; vol_sfx SFX otobüsüne uygulanır.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/ses_test.gd  → "SES PASS" / "SES FAIL"

const SfxScript := preload("res://scripts/sfx.gd")

var m
var s
var ok := true
var frames := 0
var done := -1


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("SES FAIL: ", msg)


func _process(_delta: float) -> bool:
	frames += 1
	if done >= 0:
		if frames - done > 3:
			quit(0 if ok else 1)
			return true
		return false
	if frames < 20:
		return false
	s = m.sfx
	# 1) Her eşlenmiş kayıt bir AudioStream olarak yüklenir ve kendi oynatıcısında durur
	for id: String in SfxScript.SAMPLES.keys():
		var path: String = SfxScript.SAMPLE_DIR + str(SfxScript.SAMPLES[id][0]) + ".ogg"
		var st := load(path) as AudioStream
		if st == null:
			_fail("yüklenemedi: " + path)
			continue
		if st.get_length() <= 0.02 or st.get_length() > 2.0:
			_fail("süre tuhaf: %s %.2f" % [path, st.get_length()])
		if not s.has_sample(id):
			_fail("oynatıcı yok: " + id)
			continue
		var p: AudioStreamPlayer = s._splayers[id]
		if p.bus != SfxScript.BUS_SFX:
			_fail("SFX otobüsünde değil: " + id)
		# Her yeni ad için sentez yedeği de olmalı (dosya silinirse ses kesilmesin)
		if not s._players.has(s._synth_id(id)):
			_fail("sentez yedeği yok: " + id)
	# 2) play() başsız çalışır; perde 0.95..1.05
	s.apply_settings(true, true)
	for id: String in SfxScript.SAMPLES.keys():
		if not s.has_sample(id):
			continue
		s._last_ms.erase(id)
		s.play(id, -6.0)
		var p: AudioStreamPlayer = s._splayers[id]
		if not p.playing:
			_fail("çalmadı: " + id)
		if p.pitch_scale < 0.949 or p.pitch_scale > 1.051:
			_fail("perde aralık dışı: %s %.3f" % [id, p.pitch_scale])
	# Seri sesi kor kaydını kullanır, perde seriyle artar
	s._last_ms.erase("ember")
	s.play_combo(3)
	var pe: AudioStreamPlayer = s._splayers.get("ember")
	if pe == null or not pe.playing or absf(pe.pitch_scale - SfxScript.PENTA[2]) > 0.001:
		_fail("seri sesi kor kaydıyla çalmadı")
	# 3) Ses sınırı: hemen ardından gelen aynı ses atlanır
	var pw: AudioStreamPlayer = s._splayers.get("wood")
	if pw != null:
		pw.stop()
		s._last_ms["wood"] = Time.get_ticks_msec()
		s.play("wood")
		if pw.playing:
			_fail("art arda ses sınırlanmadı")
	# 4) Kaydı olmayan ad sentez sese düşer
	var syn: AudioStreamPlayer = s._players["hiss"]
	syn.stop()
	s.play("sizzle", -10.0)
	if not syn.playing:
		_fail("sizzle sentez hiss'e düşmedi")
	var fl: AudioStreamPlayer = s._players["flare"]
	fl.stop()
	var keep: AudioStreamPlayer = s._splayers.get("tap")
	s._splayers.erase("tap")
	s.play("tap", -8.0)
	if not fl.playing:
		_fail("kaydı olmayan tap sentez flare'e düşmedi")
	if keep != null:
		s._splayers["tap"] = keep
	# Eski adlar (kaydı yok) eskisi gibi
	s._players["pickup"].stop()
	s.play("pickup")
	if not s._players["pickup"].playing:
		_fail("pickup sentez çalmadı")
	s.play("yok_boyle_ses")   # hata vermeden sessiz geçmeli
	# 5) Ses kapalıyken kayıt da çalmaz
	s.apply_settings(false, false)
	var pg: AudioStreamPlayer = s._splayers.get("gate")
	if pg != null:
		pg.stop()
		s._last_ms.erase("gate")
		s.play("gate")
		if pg.playing:
			_fail("ses kapalıyken kayıt çaldı")
	s.apply_settings(true, true)
	# 6) vol_sfx SFX otobüsüne uygulanır
	SfxScript.apply_volumes(1.0, 0.25)
	var si := AudioServer.get_bus_index(SfxScript.BUS_SFX)
	if si < 0 or absf(AudioServer.get_bus_volume_db(si) - linear_to_db(0.25)) > 0.05 or AudioServer.is_bus_mute(si):
		_fail("vol_sfx otobüse uygulanmadı")
	SfxScript.apply_volumes(1.0, 0.0)
	if not AudioServer.is_bus_mute(si):
		_fail("vol_sfx 0 iken SFX susmadı")
	SfxScript.apply_volumes(1.0, 1.0)
	print("SES PASS" if ok else "SES FAIL")
	s = null
	m.queue_free()
	done = frames
	return false
