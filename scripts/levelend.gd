extends Control
## Bölüm tamam ekranı: bölüm adı, üç yıldız (bitir, 3 hatıra, hasarsız), kazanılan Kor,
## dünya sonuysa hikâyenin devamı. Düğmeler: Sonraki bölüm, Tekrar, Menü.

signal next_pressed
signal retry_pressed
signal menu_pressed

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")

var view := Vector2(720, 1280)
var _title := ""
var _best_mask := 0
var _run_mask := 0
var _kor := 0
var _shards := 0
var _hits := 0
var _outro := ""
var _t := 0.0


func setup(title: String, best_mask: int, run_mask: int, kor: int, shards: int, hits: int, outro: String, has_next: bool) -> void:
	_title = title
	_best_mask = best_mask
	_run_mask = run_mask
	_kor = kor
	_shards = shards
	_hits = hits
	_outro = outro
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = view
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.position = Vector2(view.x * 0.5 - 220.0, view.y - 420.0)
	box.custom_minimum_size = Vector2(440, 0)
	add_child(box)
	if has_next:
		box.add_child(_button(tr("Sonraki bölüm"), true, func() -> void: next_pressed.emit()))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var rb := _button(tr("Tekrar"), false, func() -> void: retry_pressed.emit())
	rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rb)
	var mb := _button(tr("Menü"), false, func() -> void: menu_pressed.emit())
	mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mb)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


func _button(t: String, main: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 96 if main else 80)
	b.add_theme_font_override("font", FontBold)
	b.add_theme_font_size_override("font_size", 36 if main else 28)
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.85))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.85))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1.0, 0.45, 0.12, 0.7) if main else Color(1.0, 0.5, 0.18, 0.18)
	st.border_color = Color(1.0, 0.75, 0.45, 0.9)
	st.set_border_width_all(3 if main else 2)
	st.set_corner_radius_all(48)
	var sp := st.duplicate() as StyleBoxFlat
	sp.bg_color = st.bg_color.lightened(0.15)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", sp)
	b.pressed.connect(cb)
	return b


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _center(font: Font, s: String, y: float, fs: int, col: Color) -> void:
	var tw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > view.x - 60.0:
		fs = int(fs * (view.x - 60.0) / tw)
		tw = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(font, Vector2((view.x - tw) * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, 0.5 * col.a))
	draw_string(font, Vector2((view.x - tw) * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _star(c: Vector2, r: float, on: bool, fresh: bool) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	if on:
		for k in 5:
			draw_circle(c, r * (1.6 - k * 0.12), Color(1.0, 0.75, 0.3, 0.05))
		draw_colored_polygon(pts, Color(1.0, 0.82, 0.35))
		if fresh:
			draw_arc(c, r * (1.2 + 0.1 * sin(_t * 6.0)), 0.0, TAU, 24, Color(1.0, 0.95, 0.7, 0.7), 3.0)
	else:
		draw_colored_polygon(pts, Color(1, 1, 1, 0.12))
	pts.append(pts[0])
	draw_polyline(pts, Color(1.0, 0.9, 0.6, 0.8 if on else 0.3), 2.0, true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.015, 0.03, 0.78))
	var y := 210.0
	_center(Font600, tr("Bölüm %s") % _title, y, 30, Color(1, 1, 1, 0.7))
	_center(FontBold, tr("Tamamlandı!"), y + 74.0, 68, Color(1.0, 0.85, 0.5))
	# Yıldızlar: sırayla belirir
	var names := [tr("Sona ulaştın"), tr("Güneş parçası %d/3") % _shards, tr("Hasarsız") if _hits <= 1 else tr("Hasar: %d") % _hits]
	for i in 3:
		var bit := 1 << i
		var k := clampf((_t - 0.3 - i * 0.25) / 0.25, 0.0, 1.0)
		var c := Vector2(view.x * 0.5 + (i - 1) * 170.0, y + 190.0)
		_star(c, 46.0 * (0.6 + 0.4 * k), (_best_mask & bit) != 0 and k > 0.5, (_run_mask & bit) != 0)
		var col := Color(1.0, 0.92, 0.75, 0.9) if (_run_mask & bit) != 0 else Color(1, 1, 1, 0.45)
		var tw := Font600.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string(Font600, Vector2(c.x - tw * 0.5, c.y + 84.0), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
	if _kor > 0:
		_center(FontBold, tr("+%d Kor") % _kor, y + 340.0, 40, Color(1.0, 0.8, 0.45, clampf((_t - 1.0) / 0.3, 0.0, 1.0)))
	if _outro != "":
		var a := clampf((_t - 1.2) / 0.8, 0.0, 1.0)
		var txt := "“" + _outro + "”"
		draw_multiline_string_outline(Font600, Vector2(60, y + 420.0), txt, HORIZONTAL_ALIGNMENT_CENTER, view.x - 120.0, 26, -1, 6, Color(0, 0, 0, 0.6 * a))
		draw_multiline_string(Font600, Vector2(60, y + 420.0), txt, HORIZONTAL_ALIGNMENT_CENTER, view.x - 120.0, 26, -1, Color(1.0, 0.85, 0.62, a))
