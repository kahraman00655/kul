extends Control
## Eski ruh: tur sırasında bir kez belirir, zaman durur, oyuncu iki armağandan birini seçer.
## Seçmezse birkaç saniye sonra ruh kaybolur. main.gd seçimi uygular (signal chosen).

signal chosen(id: String)

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const WAIT := 7.0
const OPTIONS := [
	{"id": "power", "title": "Alevin gücü", "desc": "8 sn soğumazsın,\npuan iki kat"},
	{"id": "kor", "title": "Kor armağanı", "desc": "+60 Kor,\nhemen kasana"},
]

var view := Vector2(720, 1280)
var _t := 0.0
var _done := false
var _box: VBoxContainer
var _bar: ColorRect


func build(theme_res: Theme) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = view
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	_box.size = Vector2(minf(view.x - 60.0, 640.0), 0)
	_box.position = Vector2((view.x - _box.size.x) * 0.5, view.y * 0.42)
	add_child(_box)
	_box.add_child(_label(tr("Eski bir ruh belirdi"), 46, Color(0.85, 0.93, 1.0), true))
	_box.add_child(_label(tr("Bir armağan seç"), 26, Color(0.85, 0.93, 1.0, 0.7), false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_box.add_child(row)
	for o: Dictionary in OPTIONS:
		var b := Button.new()
		b.theme = theme_res
		b.text = tr(o["title"]) + "\n" + tr(o["desc"])
		b.custom_minimum_size = Vector2(0, 150)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 26)
		var id: String = o["id"]
		b.pressed.connect(func() -> void: pick(id))
		row.add_child(b)
	_bar = ColorRect.new()
	_bar.color = Color(0.7, 0.85, 1.0, 0.6)
	_bar.custom_minimum_size = Vector2(0, 6)
	_box.add_child(_bar)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


func _label(t: String, px: int, col: Color, bold: bool) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06))
	l.add_theme_constant_override("outline_size", 8)
	if bold:
		l.add_theme_font_override("font", FontBold)
	return l


## Seçim yapıldı ("" = süre doldu, armağan yok)
func pick(id: String) -> void:
	if _done:
		return
	_done = true
	chosen.emit(id)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	if not _done:
		if _bar:
			_bar.custom_minimum_size.x = _box.size.x * clampf(1.0 - _t / WAIT, 0.0, 1.0)
			_bar.size.x = _bar.custom_minimum_size.x
		if _t >= WAIT:
			pick("")
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.01, 0.02, 0.05, 0.62))
	# Ruh: soluk mavi, süzülen, iki gözlü yaşlı bir alev
	var c := Vector2(view.x * 0.5, view.y * 0.27 + sin(_t * 1.8) * 12.0)
	for i in 5:
		var r := 150.0 - i * 26.0
		draw_circle(c + Vector2(0, 20), r, Color(0.45, 0.65, 1.0, 0.035 + i * 0.012))
	var sway := sin(_t * 2.6) * 10.0
	var body := PackedVector2Array([
		c + Vector2(sway * 1.6, -120), c + Vector2(34 + sway * 0.6, -50), c + Vector2(52, 10),
		c + Vector2(40, 52), c + Vector2(0, 70), c + Vector2(-40, 52), c + Vector2(-52, 10), c + Vector2(-34 + sway * 0.6, -50)])
	draw_colored_polygon(body, Color(0.55, 0.75, 1.0, 0.55))
	var core := PackedVector2Array([
		c + Vector2(sway, -70), c + Vector2(22, -10), c + Vector2(18, 34), c + Vector2(0, 46), c + Vector2(-18, 34), c + Vector2(-22, -10)])
	draw_colored_polygon(core, Color(0.85, 0.93, 1.0, 0.7))
	var blink := 1.0 if fmod(_t, 3.2) > 0.12 else 0.15
	draw_circle(c + Vector2(-12, 6), 5.0, Color(0.05, 0.08, 0.2, 0.9 * blink))
	draw_circle(c + Vector2(12, 6), 5.0, Color(0.05, 0.08, 0.2, 0.9 * blink))
	# Yükselen soluk kıvılcımlar
	for i in 10:
		var ph := fmod(_t * 0.5 + i * 0.137, 1.0)
		var p := c + Vector2(sin(i * 2.3 + _t) * 60.0, 60.0 - ph * 220.0)
		draw_circle(p, 3.0 * (1.0 - ph), Color(0.75, 0.88, 1.0, 0.6 * (1.0 - ph)))
