extends Node2D
## Yakılabilir nesneler: asılı fener, meşale, kuru çalı. Alev değince tutuşur.

enum Kind { LANTERN, TORCH, BUSH }

var kind: Kind = Kind.LANTERN
var lit := false
var ground_y := 1170.0
var _t := 0.0
var _lit_t := 0.0


func setup(k: Kind, y: float, gy: float) -> void:
	kind = k
	ground_y = gy
	position.y = y
	_t = randf() * TAU


## Alevin değmesi için noktaya uzaklık (dünya koordinatı)
func hit_point() -> Vector2:
	return position


func light() -> void:
	lit = true
	_lit_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	if lit:
		_lit_t += delta
	queue_redraw()


func _draw() -> void:
	match kind:
		Kind.LANTERN:
			_draw_lantern()
		Kind.TORCH:
			_draw_torch()
		Kind.BUSH:
			_draw_bush()


func _flame(base: Vector2, w: float, h: float, a: float) -> void:
	var sway := sin(_t * 9.0) * 0.25
	for L in 3:
		var ww := w * (1.0 - L * 0.3)
		var hh := h * (1.0 - L * 0.28)
		var col: Color = [Color(1.0, 0.4, 0.1, a), Color(1.0, 0.72, 0.25, a), Color(1.0, 0.95, 0.75, a)][L]
		var pts := PackedVector2Array()
		for i in 14:
			var t := TAU * float(i) / 14.0
			var y := -hh * 0.5 - hh * 0.5 * cos(t)
			var k := clampf(-y / hh, 0.0, 1.0)
			pts.append(base + Vector2(ww * sin(t) * (1.0 - k * 0.7) + sway * ww * k * k, y + L * 3.0))
		draw_colored_polygon(pts, col)


func _glow(c: Vector2, r: float) -> void:
	var f := minf(1.0, _lit_t * 4.0)
	for i in 4:
		draw_circle(c, r * (1.0 + i * 0.45), Color(1.0, 0.6, 0.25, 0.09 * f * (1.0 - i * 0.2)))


## Yanmamışken nazik bir işaret: "bana değ"
func _hint(c: Vector2, r: float) -> void:
	var p := 0.5 + 0.5 * sin(_t * 4.0)
	draw_arc(c, r + p * 5.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.5, 0.25 + 0.25 * p), 2.0)


func _draw_lantern() -> void:
	# Yukarıdan sarkan ip
	var swing := sin(_t * 1.6) * 0.08
	var c := Vector2(sin(swing) * 20.0, 0)
	# İp yalnızca fenerin hemen üstünde görünür, yukarı doğru kaybolur (ekranı dikey çizgilerle bölmesin)
	for k in 4:
		var y0 := -26.0 - k * 30.0
		draw_line(c + Vector2(0, y0), c + Vector2(0, y0 - 30.0), Color(0.35, 0.3, 0.25, 0.7 - k * 0.17), 2.0)
	if lit:
		_glow(c, 50.0)
	else:
		_hint(c, 34.0)
	var frame := Color(0.22, 0.17, 0.13)
	var hi := Color(0.55, 0.42, 0.3)
	# Askı halkası ve şapka
	draw_arc(c + Vector2(0, -30), 6.0, PI * 1.1, PI * 1.9 + TAU * 0.5, 12, frame, 2.5, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -27), c + Vector2(8, -27), c + Vector2(19, -17), c + Vector2(-19, -17)]), frame)
	draw_line(c + Vector2(-7, -26), c + Vector2(6, -26), hi, 1.5)
	# Cam gövde: fıçı biçimli, ortası aydınlık (renk geçişli)
	var edge := Color(1.0, 0.62, 0.28, 0.85) if lit else Color(0.3, 0.36, 0.42, 0.6)
	var mid := Color(1.0, 0.92, 0.65, 0.95) if lit else Color(0.5, 0.58, 0.64, 0.55)
	var body := PackedVector2Array([c + Vector2(-13, -16), c + Vector2(13, -16), c + Vector2(16, -1), c + Vector2(13, 14), c + Vector2(-13, 14), c + Vector2(-16, -1)])
	draw_polygon(body, PackedColorArray([edge, edge, mid, edge, edge, mid]))
	# Kafes çubukları
	for bx in [-7.0, 0.0, 7.0]:
		draw_line(c + Vector2(bx * 1.6, -16), c + Vector2(bx * 2.1, -1), frame, 2.0, true)
		draw_line(c + Vector2(bx * 2.1, -1), c + Vector2(bx * 1.6, 14), frame, 2.0, true)
	draw_polyline(PackedVector2Array([body[0], body[1], body[2], body[3], body[4], body[5], body[0]]), frame, 2.5, true)
	# Taban
	draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 14), c + Vector2(16, 14), c + Vector2(11, 22), c + Vector2(-11, 22)]), frame)
	draw_line(c + Vector2(-14, 15), c + Vector2(14, 15), hi, 1.5)
	if lit:
		_flame(c + Vector2(0, 9), 6.0, 18.0, 1.0)
	else:
		# Sönük fitil
		draw_line(c + Vector2(0, 12), c + Vector2(0, 6), Color(0.15, 0.12, 0.1), 2.0)


func _draw_torch() -> void:
	# Yerden yükselen uzun direk, tepesinde çanak
	var top := Vector2.ZERO
	draw_line(top + Vector2(0, 10), Vector2(0, ground_y - position.y), Color(0.28, 0.2, 0.14), 7.0)
	draw_line(top + Vector2(-2, 10), Vector2(-2, ground_y - position.y), Color(0.4, 0.3, 0.2, 0.6), 2.0)
	if lit:
		_glow(top, 55.0)
	else:
		_hint(top + Vector2(0, -6), 30.0)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-18, -4), top + Vector2(18, -4), top + Vector2(8, 12), top + Vector2(-8, 12)]), Color(0.35, 0.26, 0.18))
	if lit:
		_flame(top + Vector2(0, -2), 13.0, 38.0, 1.0)


func _draw_bush() -> void:
	# Yere yakın kuru çalı: tutuşturmak için alçaktan geçmek gerekir (riskli)
	var base := Vector2(0, ground_y - position.y)
	if lit:
		_glow(Vector2(0, -10), 60.0)
	else:
		_hint(Vector2(0, -10), 40.0)
	var col := Color(0.5, 0.38, 0.2) if not lit else Color(0.25, 0.15, 0.1)
	for i in 9:
		var a := -PI * 0.5 + (float(i) - 4.0) * 0.28
		var ln := 50.0 + sin(i * 3.1) * 12.0
		draw_line(base, base + Vector2(cos(a), sin(a)) * ln, col, 3.0)
		draw_line(base + Vector2(cos(a), sin(a)) * ln * 0.6, base + Vector2(cos(a + 0.5), sin(a + 0.5)) * ln * 0.85, col, 2.0)
	if lit:
		var a2 := clampf(1.0 - (_lit_t - 3.0) / 2.0, 0.0, 1.0)
		_flame(base + Vector2(-14, -6), 14.0, 46.0, a2)
		_flame(base + Vector2(12, -4), 12.0, 38.0, a2)
