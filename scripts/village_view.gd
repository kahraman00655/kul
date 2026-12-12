extends Control
## Kül Köyü görünümü: gece tepesinde köy. Yapılmamış binalar kül rengi yıkıntı,
## yapılanlar ışıklı pencereler, duman ve sıcak hale ile görünür. Seviye arttıkça bina büyür.

var village   # village.gd örneği
var _t := 0.0
var _font: Font = preload("res://fonts/Outfit_600SemiBold.ttf")


func _ready() -> void:
	custom_minimum_size = Vector2(0, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _lv(id: String) -> int:
	return village.level(id) if village != null else 0


func _draw() -> void:
	var w := size.x
	var h := size.y
	var r := Rect2(0, 0, w, h)
	# gökyüzü ve tepe
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.08)
	sb.set_corner_radius_all(22)
	draw_style_box(sb, r)
	var total: int = village.total_level() if village != null else 0
	var warm := clampf(total / 15.0, 0.0, 1.0)
	for i in 6:
		draw_circle(Vector2(w * 0.5, h * 0.95), 260.0 - i * 30.0, Color(1.0, 0.45, 0.15, 0.02 + 0.03 * warm))
	for i in 24:
		var sx := fposmod(i * 97.0, w)
		var sy := fposmod(i * 53.0, h * 0.45) + 10.0
		draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, 0.3 + 0.3 * sin(_t * 2.0 + i)))
	var hill := PackedVector2Array()
	for i in 21:
		var x := w * i / 20.0
		hill.append(Vector2(x, h * 0.72 - sin(i / 20.0 * PI) * 40.0))
	hill.append(Vector2(w, h))
	hill.append(Vector2(0, h))
	draw_colored_polygon(hill, Color(0.08, 0.06, 0.06))
	var gy := h * 0.72
	# binalar
	_draw_anit(Vector2(w * 0.5, gy - 44.0), _lv("anit"))
	_draw_ambar(Vector2(w * 0.17, gy - 6.0), _lv("ambar"))
	_draw_house(Vector2(w * 0.33, gy - 26.0), _lv("kulube"), 0)
	_draw_house(Vector2(w * 0.67, gy - 26.0), _lv("kulube"), 1)
	_draw_fener(Vector2(w * 0.85, gy - 4.0), _lv("fener"))
	_draw_ocak(Vector2(w * 0.5, gy + 46.0), _lv("ocak"))
	# köy seviyesi
	var t := tr("Köy seviyesi %d / %d") % [total, 15]
	draw_string(_font, Vector2(16, h - 14), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.85, 0.6, 0.8))


func _window(p: Vector2, s: Vector2, lit: bool) -> void:
	if lit:
		draw_rect(Rect2(p - s * 0.5 - Vector2(3, 3), s + Vector2(6, 6)), Color(1.0, 0.6, 0.2, 0.25 + 0.08 * sin(_t * 3.0 + p.x)))
		draw_rect(Rect2(p - s * 0.5, s), Color(1.0, 0.8, 0.4))
	else:
		draw_rect(Rect2(p - s * 0.5, s), Color(0.12, 0.1, 0.1))


func _smoke(p: Vector2, n: int) -> void:
	for i in n:
		var k := fposmod(_t * 0.4 + i / float(n), 1.0)
		draw_circle(p + Vector2(sin(k * 6.0 + i) * 8.0, -k * 60.0), 6.0 + k * 10.0, Color(0.6, 0.55, 0.55, 0.25 * (1.0 - k)))


func _ruin_col(lv: int) -> Color:
	return Color(0.22, 0.2, 0.2) if lv <= 0 else Color(0.16, 0.1, 0.08)


func _draw_house(p: Vector2, lv: int, variant: int) -> void:
	var s := 1.0 + 0.12 * maxi(0, lv - 1)
	var body := Rect2(p + Vector2(-34, -20) * s, Vector2(68, 46) * s)
	if lv <= 0:
		# yıkıntı: yarım duvar, eğri kiriş
		draw_rect(Rect2(body.position + Vector2(0, body.size.y * 0.5), Vector2(body.size.x * 0.7, body.size.y * 0.5)), _ruin_col(0))
		draw_line(body.position + Vector2(4, body.size.y * 0.5), body.position + Vector2(body.size.x * 0.8, 4), _ruin_col(0), 4.0)
		return
	draw_rect(body, _ruin_col(lv))
	var roof := PackedVector2Array([body.position + Vector2(-8, 0), Vector2(body.get_center().x, body.position.y - 30.0 * s), body.position + Vector2(body.size.x + 8, 0)])
	draw_colored_polygon(roof, Color(0.3, 0.12, 0.08) if variant == 0 else Color(0.25, 0.14, 0.1))
	_window(body.get_center() + Vector2(-14, -2) * s, Vector2(12, 12) * s, true)
	_window(body.get_center() + Vector2(14, -2) * s, Vector2(12, 12) * s, lv >= 2)
	draw_rect(Rect2(body.get_center() + Vector2(-6, 6) * s, Vector2(12, 17) * s), Color(0.08, 0.05, 0.04))
	_smoke(body.position + Vector2(body.size.x * 0.75, -18.0 * s), 2 + lv)


func _draw_ambar(p: Vector2, lv: int) -> void:
	var s := 1.0 + 0.1 * maxi(0, lv - 1)
	if lv <= 0:
		for i in 3:
			draw_line(p + Vector2(-30 + i * 18, 0), p + Vector2(-20 + i * 18, -26), _ruin_col(0), 5.0)
		return
	var body := Rect2(p + Vector2(-40, -44) * s, Vector2(80, 50) * s)
	draw_rect(body, Color(0.2, 0.11, 0.07))
	draw_colored_polygon(PackedVector2Array([body.position, Vector2(body.get_center().x, body.position.y - 24.0 * s), body.position + Vector2(body.size.x, 0)]), Color(0.32, 0.14, 0.08))
	# odun yığını: seviye arttıkça büyür
	for i in lv * 3:
		var c := p + Vector2(-34 + (i % 5) * 16, 14 - (i / 5) * 12) * s
		draw_circle(c, 7.0 * s, Color(0.45, 0.28, 0.15))
		draw_circle(c, 3.0 * s, Color(0.7, 0.5, 0.3))
	_window(body.get_center(), Vector2(14, 14) * s, true)


func _draw_fener(p: Vector2, lv: int) -> void:
	var ht := 70.0 + 22.0 * lv
	if lv <= 0:
		draw_rect(Rect2(p + Vector2(-12, -40), Vector2(24, 40)), _ruin_col(0))
		return
	draw_colored_polygon(PackedVector2Array([p + Vector2(-18, 0), p + Vector2(-10, -ht), p + Vector2(10, -ht), p + Vector2(18, 0)]), Color(0.18, 0.11, 0.08))
	var top := p + Vector2(0, -ht - 10.0)
	var pulse := 0.7 + 0.3 * sin(_t * 3.0)
	# dönen ışık huzmesi
	var ang := _t * 1.2
	for side in [-1.0, 1.0]:
		var dir := Vector2(cos(ang) * side, -0.15)
		draw_colored_polygon(PackedVector2Array([top, top + dir.rotated(-0.12) * 260.0, top + dir.rotated(0.12) * 260.0]), Color(1.0, 0.8, 0.4, 0.07 * pulse * lv))
	draw_circle(top, 16.0, Color(1.0, 0.7, 0.3, 0.3 * pulse))
	draw_circle(top, 8.0, Color(1.0, 0.9, 0.6))


func _draw_anit(p: Vector2, lv: int) -> void:
	if lv <= 0:
		draw_rect(Rect2(p + Vector2(-26, 18), Vector2(52, 20)), _ruin_col(0))
		return
	draw_rect(Rect2(p + Vector2(-30, 18), Vector2(60, 22)), Color(0.25, 0.2, 0.18))
	var ht := 30.0 + lv * 18.0
	draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 18), p + Vector2(-6, 18 - ht), p + Vector2(6, 18 - ht), p + Vector2(14, 18)]), Color(0.3, 0.24, 0.2))
	# tepedeki alev, seviye 3'te altın
	var fp := p + Vector2(0, 18 - ht - 10)
	var col := Color(1.0, 0.85, 0.4) if lv >= 3 else Color(1.0, 0.55, 0.2)
	for i in 3:
		draw_circle(fp + Vector2(0, -i * 6.0), (12.0 - i * 3.0) * (1.0 + 0.1 * sin(_t * 8.0 + i)), Color(col, 0.9 - i * 0.2))
	draw_circle(fp, 30.0, Color(col, 0.12))


func _draw_ocak(p: Vector2, lv: int) -> void:
	# taş halka
	for i in 9:
		var a := PI + i * PI / 8.0
		draw_circle(p + Vector2(cos(a) * 38.0, sin(a) * -8.0 + 6.0), 8.0, Color(0.3, 0.27, 0.26))
	if lv <= 0:
		draw_circle(p + Vector2(0, 2), 10.0, Color(0.25, 0.22, 0.22))
		return
	var s := 0.7 + 0.25 * lv
	for i in 5:
		draw_circle(p + Vector2(0, -10), (60.0 - i * 10.0) * s, Color(1.0, 0.5, 0.15, 0.06))
	for k in 3:
		var pts := PackedVector2Array()
		var ww := (22.0 - k * 6.0) * s
		var hh := (46.0 - k * 12.0) * s * (1.0 + 0.08 * sin(_t * 9.0 + k))
		for i in 16:
			var t := TAU * i / 16.0
			var y := -hh * cos(t)
			pts.append(p + Vector2(ww * sin(t) * sin(t * 0.5) + sin(_t * 7.0) * 3.0 * (hh - y) / (2.0 * hh), y - hh * 0.5))
		draw_colored_polygon(pts, [Color(1.0, 0.45, 0.15), Color(1.0, 0.7, 0.3), Color(1.0, 0.95, 0.75)][k])
