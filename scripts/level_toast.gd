extends Control
## Bölüm bitti şeridi: skorun altında ince, kısa bir şerit. Ekranı kapatmaz, düğme yok.
## Yıldızlar tek tek parlar; kısa süre sonra kendiliğinden sıradaki bölüme geçilir (dokunmak hemen geçirir).

signal star_pop(index: int)

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")

var view := Vector2(720, 1280)
var top_y := 190.0
var dur := 1.8
var _title := ""
var _best_mask := 0
var _run_mask := 0
var _line := ""
var _sub := ""     # şeridin altında ikinci satır (ör. ilk zaferde hoş geldin hediyesi)
var _t := 0.0
var _popped := [false, false, false]


func setup(title: String, best_mask: int, run_mask: int, line: String, sub: String, _outro: String, d: float) -> void:
	_title = title
	_sub = sub
	_best_mask = best_mask
	_run_mask = run_mask
	_line = line
	dur = d
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = view


func _process(delta: float) -> void:
	_t += delta
	for i in 3:
		if not _popped[i] and _t >= 0.15 + i * 0.15:
			_popped[i] = true
			if (_best_mask & (1 << i)) != 0:
				star_pop.emit(i)
	queue_redraw()


func _star(c: Vector2, r: float, on: bool, a: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI * 0.5 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, Color(1.0, 0.82, 0.35, a) if on else Color(0, 0, 0, 0.35 * a))
	pts.append(pts[0])
	draw_polyline(pts, Color(1.0, 0.9, 0.6, (0.9 if on else 0.4) * a), 1.5, true)


func _draw() -> void:
	# Yukarıdan kayarak gelir, sonunda yukarı kayıp kaybolur
	var a := clampf(_t / 0.15, 0.0, 1.0) * clampf((dur - _t) / 0.25, 0.0, 1.0)
	var slide := (1.0 - clampf(_t / 0.2, 0.0, 1.0)) * -30.0 + (1.0 - clampf((dur - _t) / 0.25, 0.0, 1.0)) * -20.0
	var w := 560.0
	var h := 74.0
	var x0 := (view.x - w) * 0.5
	var y0 := top_y + slide
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.045, 0.05, 0.78 * a)
	sb.border_color = Color(1.0, 0.72, 0.4, 0.6 * a)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(37)
	draw_style_box(sb, Rect2(x0, y0, w, h))
	# Sol: onay ve bölüm adı
	var title := tr("Bölüm %s tamam!") % _title
	draw_string(FontBold, Vector2(x0 + 30.0, y0 + 47.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0, 0.86, 0.5, a))
	# Orta: üç küçük yıldız
	var tx := FontBold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var sx := x0 + 30.0 + tx + 34.0
	for i in 3:
		var st := 0.15 + i * 0.15
		var k := clampf((_t - st) / 0.15, 0.0, 1.0)
		var on := (_best_mask & (1 << i)) != 0 and k > 0.0
		var p := 1.0 + 0.4 * sin(clampf((_t - st) / 0.25, 0.0, 1.0) * PI) if on else 1.0
		_star(Vector2(sx + i * 34.0, y0 + h * 0.5), 13.0 * p, on, a)
	# Sağ: kazanılan Kor
	if _line != "":
		var lw := Font600.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(Font600, Vector2(x0 + w - 30.0 - lw, y0 + 46.0), _line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.8, 0.45, a))
	# İkinci satır: şeridin hemen altında, ortalı, hafif parlayarak
	if _sub != "":
		var sa := a * clampf((_t - 0.5) / 0.25, 0.0, 1.0)
		var fs := 30
		var sw := FontBold.get_string_size(_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var sp := Vector2((view.x - sw) * 0.5, y0 + h + 48.0)
		draw_string_outline(FontBold, sp, _sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.05, 0.03, 0.03, 0.85 * sa))
		draw_string(FontBold, sp, _sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.86 + 0.08 * sin(_t * 5.0), 0.5, sa))
	# Otomatik geçiş çizgisi (şeridin altında, ince)
	var k2 := clampf(_t / dur, 0.0, 1.0)
	draw_rect(Rect2(x0 + 37.0, y0 + h - 6.0, (w - 74.0) * k2, 3.0), Color(1.0, 0.8, 0.45, 0.55 * a))
