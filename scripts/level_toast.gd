extends Control
## Bölüm bitti kartı: ekranı kapatmaz, düğme yok. Yıldızlar tek tek parlar,
## kısa süre sonra kendiliğinden bir sonraki bölüme geçilir (dokunmak hemen geçirir).

signal star_pop(index: int)

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")

var view := Vector2(720, 1280)
var dur := 2.6
var _title := ""
var _best_mask := 0
var _run_mask := 0
var _line := ""
var _sub := ""
var _outro := ""
var _t := 0.0
var _popped := [false, false, false]


func setup(title: String, best_mask: int, run_mask: int, line: String, sub: String, outro: String, d: float) -> void:
	_title = title
	_best_mask = best_mask
	_run_mask = run_mask
	_line = line
	_sub = sub
	_outro = outro
	dur = d
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = view


func _process(delta: float) -> void:
	_t += delta
	for i in 3:
		if not _popped[i] and _t >= 0.3 + i * 0.25:
			_popped[i] = true
			if (_best_mask & (1 << i)) != 0:
				star_pop.emit(i)
	queue_redraw()


func _center(font: Font, s: String, y: float, fs: int, col: Color) -> void:
	var tw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > view.x - 80.0:
		fs = int(fs * (view.x - 80.0) / tw)
		tw = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(font, Vector2((view.x - tw) * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, 0.55 * col.a))
	draw_string(font, Vector2((view.x - tw) * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _star(c: Vector2, r: float, on: bool, fresh: bool, a: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI * 0.5 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	if on:
		for k in 4:
			draw_circle(c, r * (1.5 - k * 0.12), Color(1.0, 0.75, 0.3, 0.06 * a))
		draw_colored_polygon(pts, Color(1.0, 0.82, 0.35, a))
		if fresh:
			draw_arc(c, r * (1.2 + 0.1 * sin(_t * 6.0)), 0.0, TAU, 24, Color(1.0, 0.95, 0.7, 0.7 * a), 3.0)
	else:
		draw_colored_polygon(pts, Color(0, 0, 0, 0.3 * a))
	pts.append(pts[0])
	draw_polyline(pts, Color(1.0, 0.9, 0.6, (0.9 if on else 0.35) * a), 2.0, true)


func _draw() -> void:
	# Giriş ve çıkış: yumuşak, oyun hep görünür kalır
	var a := clampf(_t / 0.2, 0.0, 1.0) * clampf((dur - _t) / 0.3, 0.0, 1.0)
	var pop := 1.0 + 0.12 * sin(clampf(_t / 0.3, 0.0, 1.0) * PI)
	var cx := view.x * 0.5
	var y0 := view.y * 0.2
	draw_set_transform(Vector2(cx, y0 + 110.0) * (1.0 - pop), 0.0, Vector2(pop, pop))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.045, 0.05, 0.82 * a)
	sb.border_color = Color(1.0, 0.7, 0.4, 0.55 * a)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(30)
	var hgt := 250.0 if _outro == "" else 360.0
	draw_style_box(sb, Rect2(70.0, y0, view.x - 140.0, hgt))
	if _t < 0.7:
		draw_arc(Vector2(cx, y0 + 60.0), 30.0 + _t * 300.0, 0.0, TAU, 48, Color(1.0, 0.85, 0.5, 0.8 - _t), 3.0, true)
	_center(FontBold, tr("Bölüm %s tamam!") % _title, y0 + 62.0, 40, Color(1.0, 0.85, 0.5, a))
	for i in 3:
		var bit := 1 << i
		var st := 0.3 + i * 0.25
		var k := clampf((_t - st) / 0.2, 0.0, 1.0)
		var on := (_best_mask & bit) != 0 and k > 0.0
		var p := 1.0 + 0.35 * sin(clampf((_t - st) / 0.3, 0.0, 1.0) * PI) if on else 1.0
		var c := Vector2(cx + (i - 1) * 96.0, y0 + 120.0 - (6.0 if i == 1 else 0.0))
		_star(c, 30.0 * p * (0.55 + 0.45 * k if on else 1.0), on, (_run_mask & bit) != 0, a)
	if _line != "":
		_center(FontBold, _line, y0 + 190.0, 26, Color(1.0, 0.8, 0.45, a))
	if _sub != "":
		_center(Font600, _sub, y0 + 226.0, 20, Color(1, 1, 1, 0.65 * a))
	if _outro != "":
		var txt := "“" + _outro + "”"
		draw_multiline_string(Font600, Vector2(100.0, y0 + 270.0), txt, HORIZONTAL_ALIGNMENT_CENTER, view.x - 200.0, 21, 4, Color(1.0, 0.85, 0.62, a))
	# Otomatik geçiş çubuğu
	var k2 := clampf(_t / dur, 0.0, 1.0)
	draw_rect(Rect2(110.0, y0 + hgt - 14.0, (view.x - 220.0) * k2, 4.0), Color(1.0, 0.8, 0.45, 0.6 * a))
	draw_set_transform(Vector2.ZERO)
