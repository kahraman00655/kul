extends Control
## Bölüm tamam ekranı, sırayla: başarı animasyonu, yıldızlar, skor ve rekor, hedefler (eksikler soluk),
## ödül ve açılan içerik, dünya sonuysa hikâyenin devamı. Düğmeler: Sonraki bölüm, Tekrar, Menü.

signal next_pressed
signal retry_pressed
signal menu_pressed
signal star_pop(index: int)

const SHEET_Y := 560.0   # alt panelin üst kenarı: üst yarıda oyun görünür kalır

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
var _score := 0
var _prev_best := 0
var _unlock := ""
var _g3_text := ""
var _g3_ok := false
var _t := 0.0
var _popped := [false, false, false]


func set_goal3(text: String, ok: bool) -> void:
	_g3_text = text
	_g3_ok = ok


func set_result(score: int, prev_best: int, unlock: String) -> void:
	_score = score
	_prev_best = prev_best
	_unlock = unlock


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
	box.add_theme_constant_override("separation", 14)
	box.position = Vector2(view.x * 0.5 - 220.0, SHEET_Y + 500.0)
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
	b.custom_minimum_size = Vector2(0, 86 if main else 72)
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
	# Yıldızlar tek tek: kazanılan her yıldız kendi anında patlar ve ses verir
	for i in 3:
		if not _popped[i] and _t >= 0.45 + i * 0.4:
			_popped[i] = true
			if (_best_mask & (1 << i)) != 0:
				star_pop.emit(i)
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
	var y0 := SHEET_Y
	var cx := view.x * 0.5
	# Üst kısım hafif karartılır: oyun görünür kalır
	draw_rect(Rect2(Vector2.ZERO, Vector2(view.x, y0)), Color(0.02, 0.015, 0.03, 0.35 * clampf(_t / 0.3, 0.0, 1.0)))
	# Alt panel: aşağıdan kayarak gelir
	var slide := (1.0 - clampf(_t / 0.35, 0.0, 1.0))
	slide = slide * slide * 260.0
	draw_set_transform(Vector2(0, slide))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.045, 0.05, 0.94)
	sb.border_color = Color(1.0, 0.7, 0.4, 0.55)
	sb.border_width_top = 2
	sb.corner_radius_top_left = 36
	sb.corner_radius_top_right = 36
	draw_style_box(sb, Rect2(0, y0, view.x, view.y - y0 + 40.0))
	# Başlık ve kısa ışık patlaması
	if _t < 0.8:
		draw_arc(Vector2(cx, y0 + 70.0), 30.0 + _t * 260.0, 0.0, TAU, 48, Color(1.0, 0.85, 0.5, 0.8 - _t), 3.0, true)
	_center(Font600, tr("Bölüm %s") % _title, y0 + 40.0, 22, Color(1, 1, 1, 0.6))
	_center(FontBold, tr("Tamamlandı!"), y0 + 92.0, 46, Color(1.0, 0.85, 0.5))
	# Yıldızlar: tek tek, kazanılan büyüyerek gelir
	for i in 3:
		var bit := 1 << i
		var st := 0.45 + i * 0.4
		var k := clampf((_t - st) / 0.25, 0.0, 1.0)
		var on := (_best_mask & bit) != 0 and k > 0.0
		var pop := 1.0 + 0.35 * sin(clampf((_t - st) / 0.3, 0.0, 1.0) * PI) if on else 1.0
		var c := Vector2(cx + (i - 1) * 120.0, y0 + 170.0 - (8.0 if i == 1 else 0.0))
		_star(c, 36.0 * pop * (0.55 + 0.45 * k if on else 1.0), on, (_run_mask & bit) != 0)
		if on and _t - st < 0.5:
			var e := (_t - st) / 0.5
			for j in 8:
				var a := TAU * j / 8.0
				draw_line(c + Vector2.from_angle(a) * (40.0 + e * 30.0), c + Vector2.from_angle(a) * (48.0 + e * 46.0), Color(1.0, 0.9, 0.55, 1.0 - e), 3.0, true)
	# Skor ve rekor tek satır
	var sa := clampf((_t - 1.6) / 0.3, 0.0, 1.0)
	var sline := tr("Skor %d") % _score
	if _score > _prev_best and _prev_best > 0:
		sline += "  ·  " + tr("Yeni rekor!")
	elif _prev_best > 0:
		sline += "  ·  " + tr("En iyi: %d") % _prev_best
	_center(FontBold, sline, y0 + 252.0, 28, Color(1.0, 0.95, 0.85, sa))
	# Yıldız hedefleri: tamamlanan parlak, eksik olan soluk (tekrar oynama sebebi)
	var ga := clampf((_t - 1.8) / 0.3, 0.0, 1.0)
	var goals := [
		[tr("Sona ulaştın"), true],
		[tr("Güneş parçası %d/3") % _shards, _shards >= 3],
		[_g3_text, _g3_ok] if _g3_text != "" else [tr("Hasarsız") if _hits <= 1 else tr("Hasar: %d (en fazla 1)") % _hits, _hits <= 1],
	]
	for i in goals.size():
		var ok: bool = goals[i][1]
		var line: String = ("✓  " if ok else "•  ") + str(goals[i][0])
		_center(Font600, line, y0 + 300.0 + i * 32.0, 22, Color(1.0, 0.92, 0.75, ga) if ok else Color(1, 1, 1, 0.42 * ga))
	# Ödül ve açılan içerik tek satır
	var ra := clampf((_t - 2.0) / 0.3, 0.0, 1.0)
	var rparts := PackedStringArray()
	if _kor > 0:
		rparts.append(tr("+%d Kor") % _kor)
	if _unlock != "":
		rparts.append(_unlock)
	if not rparts.is_empty():
		_center(FontBold, "  ·  ".join(rparts), y0 + 416.0, 24, Color(1.0, 0.8, 0.45, ra))
	draw_set_transform(Vector2.ZERO)
	# Dünya sonu hikâyesi: panelin üstündeki boş alanda, kesilmeden
	if _outro != "":
		var a := clampf((_t - 2.2) / 0.6, 0.0, 1.0)
		var txt := "“" + _outro + "”"
		draw_rect(Rect2(0, 250.0, view.x, 280.0), Color(0, 0, 0, 0.35 * a))
		draw_multiline_string_outline(Font600, Vector2(50, 310.0), txt, HORIZONTAL_ALIGNMENT_CENTER, view.x - 100.0, 24, 6, 6, Color(0, 0, 0, 0.6 * a))
		draw_multiline_string(Font600, Vector2(50, 310.0), txt, HORIZONTAL_ALIGNMENT_CENTER, view.x - 100.0, 24, 6, Color(1.0, 0.85, 0.62, a))
