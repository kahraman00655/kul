extends Control
## Final sahnesi: ateşin doğuş hikâyesi. Tamamen kodla çizilir.
## Sahneler sırayla oynar; dokunmak bir sonraki sahneye geçirir. Sonunda `finished` verir.

signal finished

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")

## [başlangıç saniyesi, metin]
const SCENES := [
	[0.0, "Çok eskiden dünya karanlık ve soğuktu."],
	[6.0, "Bir gece gökyüzü yarıldı."],
	[10.5, "Yaşlı meşe tutuştu. İlk ateş doğdu."],
	[16.5, "Rüzgâr kıvılcımlarını dünyanın dört bir yanına savurdu."],
	[22.5, "Her kıvılcım, karanlıkta yolunu arayan bir ateş oldu. Sen de onlardan biriydin."],
	[29.0, "Ormanları, çölleri, karlı dağları aştın."],
	[34.0, "Ve sonunda eve döndün."],
	[41.0, ""],
]
const END_T := 41.0

var view := Vector2(720, 1280)
var flame_col := Color(1.0, 0.55, 0.2)
var _t := -1.2          # baştaki karartma
var _done := false
var _sparks: Array[Vector4] = []   # x, y, vx, vy


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 70:
		var a := rng.randf_range(-PI * 0.95, -PI * 0.05)
		var sp := rng.randf_range(60.0, 260.0)
		_sparks.append(Vector4(0, 0, cos(a) * sp, sin(a) * sp))


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if not tap:
		return
	accept_event()
	if _t >= END_T + 1.0:
		_finish()
		return
	# Bir sonraki sahneye atla
	for sc: Array in SCENES:
		if float(sc[0]) > _t + 0.3:
			_t = float(sc[0])
			return


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _scene_index() -> int:
	var idx := 0
	for i in SCENES.size():
		if _t >= float(SCENES[i][0]):
			idx = i
	return idx


func _draw() -> void:
	var w := view.x
	var h := view.y
	var gy := h * 0.72
	# Başta oyundan karanlığa geçiş
	if _t < 0.0:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, clampf(1.0 + _t / 1.2, 0.0, 1.0)))
		return
	var si := _scene_index()
	var local := _t - float(SCENES[si][0])
	# Gökyüzü: son sahnelerde şafak
	var dawn := clampf((_t - 34.0) / 6.0, 0.0, 1.0)
	var top := Color(0.01, 0.012, 0.03).lerp(Color(0.35, 0.18, 0.3), dawn)
	var bot := Color(0.03, 0.035, 0.06).lerp(Color(1.0, 0.55, 0.25), dawn)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, gy), Vector2(0, gy)]),
		PackedColorArray([top, top, bot, bot]))
	# Güneş doğuşu
	if dawn > 0.0:
		var sun := Vector2(w * 0.5, gy + 60.0 - dawn * 170.0)
		for i in 6:
			draw_circle(sun, 70.0 + i * 40.0, Color(1.0, 0.7, 0.35, 0.06 * dawn))
		draw_circle(sun, 64.0, Color(1.0, 0.85, 0.55, dawn))
	# Yıldızlar (ilk sahneler)
	if dawn < 1.0:
		for i in 60:
			var sx := fposmod(i * 137.5, w)
			var sy := fposmod(i * 91.3, gy * 0.8)
			draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, (0.35 + 0.3 * sin(_t * 2.0 + i)) * (1.0 - dawn)))
	# Ay (ilk sahneler)
	if si <= 1:
		var mp := Vector2(w * 0.78, h * 0.3)
		for i in 4:
			draw_circle(mp, 50.0 + i * 30.0, Color(0.8, 0.85, 1.0, 0.03))
		draw_circle(mp, 42.0, Color(0.85, 0.9, 1.0, 0.85))
	# Zemin ve tepeler
	var hill := Color(0.04, 0.04, 0.06).lerp(Color(0.14, 0.07, 0.07), dawn)
	var pts := PackedVector2Array()
	for i in 25:
		var x := w * i / 24.0
		pts.append(Vector2(x, gy - 40.0 - 30.0 * sin(i * 0.9) - 20.0 * sin(i * 2.3)))
	pts.append(Vector2(w, h))
	pts.append(Vector2(0, h))
	draw_colored_polygon(pts, hill)

	var tree := Vector2(w * 0.5, gy - 30.0)
	match si:
		0:
			_draw_tree(tree, 0.0)
			_draw_rain(0.6)
		1:
			_draw_tree(tree, 0.0)
			_draw_rain(0.6)
			# Yıldırım
			if local > 0.8 and local < 2.2:
				var f := 1.0 - (local - 0.8) / 1.4
				draw_rect(Rect2(Vector2.ZERO, view), Color(1, 1, 1, 0.55 * f * f))
				_draw_bolt(Vector2(w * 0.42, 0), tree + Vector2(0, -230), f)
		2:
			_draw_tree(tree, clampf(local / 2.0, 0.0, 1.0))
		3:
			_draw_tree(tree, 1.0)
			_draw_sparks(tree + Vector2(0, -200), local, 1.0)
		4:
			_draw_tree(tree, clampf(1.0 - local / 5.0, 0.25, 1.0))
			_draw_sparks(tree + Vector2(0, -200), local + 6.0, 0.5)
			# Bir kıvılcım öne çıkar: oyuncu
			var p := tree + Vector2(-60.0 - local * 40.0, -260.0 + sin(local * 2.0) * 30.0)
			_draw_small_flame(p, 1.0 + 0.2 * sin(local * 9.0))
		5:
			# Yolculuk: kıvılcım soldan sağa, arkada siluetler kayar
			for k in 5:
				var bx := fposmod(k * 190.0 - local * 160.0, w + 200.0) - 100.0
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 50, gy - 40), Vector2(bx, gy - 170 - k % 2 * 60), Vector2(bx + 50, gy - 40)]), Color(0.05, 0.05, 0.08))
			_draw_small_flame(Vector2(w * 0.35 + local * 30.0, gy - 220.0 + sin(local * 3.0) * 40.0), 1.0)
		_:
			# Eve dönüş: büyük ocak tutuşur, şafak söker
			var grow := clampf(local / 3.0, 0.0, 1.0)
			_draw_hearth(Vector2(w * 0.5, gy - 10.0), grow)
			if local < 3.0:
				var p := Vector2(w * 0.5, gy - 260.0 + local * 70.0)
				_draw_small_flame(p, 1.0)
	# Hikâye metni
	var text: String = SCENES[si][1]
	if text != "":
		var a := clampf(local / 0.8, 0.0, 1.0)
		draw_multiline_string(Font600, Vector2(50, h * 0.18), tr(text), HORIZONTAL_ALIGNMENT_CENTER, w - 100.0, 36, -1, Color(1.0, 0.92, 0.8, a))
	if _t >= END_T:
		var a2 := clampf((_t - END_T) / 1.0, 0.0, 1.0)
		draw_string(FontBold, Vector2(0, h * 0.2), tr("ASHBOUND"), HORIZONTAL_ALIGNMENT_CENTER, w, 96, Color(1.0, 0.92, 0.8, a2))
		draw_string(Font600, Vector2(0, h * 0.2 + 70.0), tr("Ateş eve döndü"), HORIZONTAL_ALIGNMENT_CENTER, w, 38, Color(1.0, 0.8, 0.55, a2))
		if _t > END_T + 1.0:
			draw_string(Font600, Vector2(0, h * 0.9), tr("Devam etmek için dokun"), HORIZONTAL_ALIGNMENT_CENTER, w, 28, Color(1, 1, 1, 0.5 + 0.3 * sin(_t * 3.0)))
	elif _t > 1.0:
		draw_string(Font600, Vector2(0, h - 40.0), tr("Dokun: sonraki"), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(1, 1, 1, 0.3))


func _draw_tree(base: Vector2, burn: float) -> void:
	var trunk := Color(0.11, 0.08, 0.07).lerp(Color(0.25, 0.1, 0.05), burn)
	draw_line(base, base + Vector2(0, -170), trunk, 26.0)
	var branches := [[Vector2(0, -120), Vector2(-90, -210)], [Vector2(0, -140), Vector2(100, -230)], [Vector2(0, -170), Vector2(-30, -280)], [Vector2(-50, -170), Vector2(-140, -220)], [Vector2(55, -190), Vector2(140, -260)]]
	for b: Array in branches:
		draw_line(base + b[0], base + b[1], trunk, 12.0)
	var crown := [Vector2(-90, -230), Vector2(100, -250), Vector2(-20, -290), Vector2(-140, -230), Vector2(140, -270), Vector2(30, -250)]
	for c: Vector2 in crown:
		draw_circle(base + c, 60.0, Color(0.09, 0.1, 0.12).lerp(Color(0.2, 0.08, 0.04), burn))
	if burn > 0.0:
		for i in 6:
			draw_circle(base + Vector2(0, -220), (260.0 - i * 35.0) * burn, Color(1.0, 0.45, 0.12, 0.05 * burn))
		for c: Vector2 in crown:
			var fh := (70.0 + 20.0 * sin(_t * 9.0 + c.x)) * burn
			_flame_shape(base + c + Vector2(0, -10), 34.0 * burn, fh, Color(1.0, 0.4, 0.1, 0.9 * burn))
			_flame_shape(base + c + Vector2(0, 0), 20.0 * burn, fh * 0.6, Color(1.0, 0.8, 0.35, burn))


func _draw_rain(a: float) -> void:
	for i in 90:
		var x := fposmod(i * 53.0 - _t * 120.0, view.x + 40.0)
		var y := fposmod(i * 97.0 + _t * 700.0, view.y)
		draw_line(Vector2(x, y), Vector2(x - 6, y + 22), Color(0.6, 0.7, 0.9, 0.25 * a), 1.5)


func _draw_bolt(from: Vector2, to: Vector2, f: float) -> void:
	var pts := PackedVector2Array([from])
	var steps := 9
	for i in range(1, steps):
		var k := float(i) / steps
		var p := from.lerp(to, k)
		p.x += sin(i * 12.9) * 40.0
		pts.append(p)
	pts.append(to)
	draw_polyline(pts, Color(0.85, 0.9, 1.0, f), 10.0)
	draw_polyline(pts, Color(1, 1, 1, f), 4.0)


func _draw_sparks(origin: Vector2, t: float, a: float) -> void:
	for s in _sparks:
		var p := origin + Vector2(s.z, s.w) * t + Vector2(0, 18.0 * t * t)
		if p.y > view.y * 0.72:
			continue
		draw_circle(p, 3.0, Color(1.0, 0.6 + 0.3 * sin(t * 5.0 + s.z), 0.2, a * clampf(1.0 - t / 9.0, 0.2, 1.0)))


func _draw_small_flame(p: Vector2, s: float) -> void:
	draw_circle(p, 40.0 * s, Color(flame_col, 0.12))
	_flame_shape(p, 16.0 * s, 32.0 * s, Color(flame_col, 0.95))
	_flame_shape(p + Vector2(0, 8), 8.0 * s, 16.0 * s, Color(1.0, 0.95, 0.8, 1.0))


func _draw_hearth(base: Vector2, grow: float) -> void:
	for i in 9:
		draw_circle(base + Vector2(-120 + i * 30, 6), 16.0, Color(0.12, 0.1, 0.1))
	for i in 7:
		draw_circle(base + Vector2(0, -120), (340.0 - i * 45.0) * grow, Color(1.0, 0.5, 0.15, 0.06 * grow))
	var fh := (200.0 + 20.0 * sin(_t * 7.0)) * grow
	_flame_shape(base, 110.0 * grow, fh, Color(1.0, 0.35, 0.08, 0.95))
	_flame_shape(base + Vector2(0, 10), 70.0 * grow, fh * 0.7, Color(1.0, 0.68, 0.2, 0.95))
	_flame_shape(base + Vector2(0, 16), 34.0 * grow, fh * 0.4, Color(1.0, 0.95, 0.8, 1.0))


## Taban noktası `base` olan damla biçimli alev
func _flame_shape(base: Vector2, w: float, h: float, col: Color) -> void:
	if w < 1.0 or h < 1.0:
		return
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * float(i) / 24.0
		var x := w * sin(t) * sin(t * 0.5)
		var y := -h * 0.5 * cos(t)
		var k := (h * 0.5 - y) / h
		x += sin(_t * 6.0 + base.x) * w * 0.25 * k * k
		pts.append(base + Vector2(x, y - h * 0.5))
	draw_colored_polygon(pts, col)
