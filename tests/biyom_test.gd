extends SceneTree
## Biyom eşleşme testi: backdrop.gd dünya adları ile biome_rules.gd kuralları birebir aynı olmalı;
## set_theme() önceki dünyanın zamanlayıcılarını sıfırlamalı, overlay yeni dünyanın rengine yumuşakça geçmeli.
## Çalıştırma: godot --headless -s res://tests/biyom_test.gd  → "BIYOM PASS" / "BIYOM FAIL"

var ok := true


func _fail(msg: String) -> void:
	ok = false
	print("BIYOM FAIL: ", msg)


func _initialize() -> void:
	var bd: Script = load("res://scripts/backdrop.gd")
	var br: Script = load("res://scripts/biome_rules.gd")
	var names: Array = []
	for th: Dictionary in bd.THEMES:
		names.append(th["name"])
		if not br.RULES.has(th["name"]):
			_fail("biome_rules kuralı yok: " + str(th["name"]))
	for k: String in br.RULES.keys():
		if not names.has(k):
			_fail("backdrop'ta olmayan kural: " + k)
	var r: Node = br.new()
	var layer := CanvasLayer.new()
	root.add_child(layer)
	root.add_child(r)
	r.setup(layer, 0)
	# Bataklık sisi ve Çöl sıcak dalgası çalışırken dünya değişsin
	r.set_theme("Bataklık")
	for i in 120:
		r.update(1.0 / 60.0, Vector2(720, 1280))
	r.set_theme("Çöl")
	r.heatwave_t = 2.0
	r.set_theme("Orman")
	if r.heatwave_t != 0.0 or r._fog_t != 0.0:
		_fail("set_theme zamanlayıcıları sıfırlamadı")
	if r._gas_timer < 6.0 or r._fly_timer < 10.0:
		_fail("gaz/ateş böceği zamanlayıcısı sıfırlanmadı")
	for i in 180:
		r.update(1.0 / 60.0, Vector2(720, 1280))
	if r.overlay.color.a > 0.01:
		_fail("Orman'a geçince sis kaybolmadı (a=%.3f)" % r.overlay.color.a)
	if r.rare_mult() != 1.0:
		_fail("Orman'da nadir yakıt çarpanı")
	r.set_theme("Güneş Ocağı")
	if r.rare_mult() <= 1.0:
		_fail("Güneş Ocağı nadir yakıt çarpanı çalışmıyor")
	print("BIYOM PASS" if ok else "BIYOM FAIL")
	quit(0 if ok else 1)
