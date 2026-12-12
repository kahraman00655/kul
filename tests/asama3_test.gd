extends SceneTree
## Aşama 3 otomatik testi (CI): dünya gök olayları, zemin süsleri, geçiş efekti, yeni sesler.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/asama3_test.gd
## Çıktıda "ASAMA3 PASS" ya da "ASAMA3 FAIL" yazar.

var b
var phase := 0
var frames := 0
var draws := 0
var ok := true


func _initialize() -> void:
	b = load("res://scripts/backdrop.gd").new()
	b.view = Vector2(720, 1280)
	b.ground_y = 1170.0
	b.light_pos = Vector2(220, 900)
	root.add_child(b)
	b.draw.connect(func() -> void: draws += 1)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		ok = false
		print("ASAMA3 FAIL: ", msg)


func _process(_delta: float) -> bool:
	frames += 1
	var n: int = b.THEMES.size()
	# Her dünyayı geçişiyle birlikte 40 kare çiz: eski dünyadan yenisine (çizimde hata çıkmamalı)
	if phase < n:
		if frames == 1:
			b.update_meters(float(phase) * b.THEME_LENGTH + 1.0)
			_check(b.theme_index == phase, "dünya %d'e geçilmedi" % phase)
			if phase > 0:
				_check(b._blend < 0.1, "geçiş efekti başlamadı")
			b._t = 6.52  # şimşek ve kayan yıldız anına denk gelsin
		elif frames >= 40:
			phase += 1
			frames = 0
		return false
	# Geçiş (2,5 sn) tamamlanınca efekt kapanır
	if frames < 170:
		return false
	_check(b._blend >= 1.0, "geçiş efekti bitmedi")
	if DisplayServer.get_name() != "headless":
		_check(draws > n * 30, "arka plan çizilmedi")
	# Sesler: yeni efektler ve her dünyanın müziği taşmadan üretiliyor
	var S = load("res://scripts/sfx.gd")
	var s = S.new()
	root.add_child(s)
	_check(s._streams.has("world") and s._streams.has("record"), "dünya geçişi ya da rekor sesi yok")
	for bi in n:
		var mus: PackedFloat32Array = s._gen_music_loop(bi)
		var pk := 0.0
		for v in mus:
			pk = maxf(pk, absf(v))
		_check(pk > 0.05 and pk < 0.95, "dünya %d müziği sessiz ya da taşıyor (%.2f)" % [bi, pk])
	print("ASAMA3 ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
	return false
