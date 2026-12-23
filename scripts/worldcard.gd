extends Control
## Dünya geçiş anı: ekran kenarları kararır, dünyanın adı büyük harflerle belirir,
## altında "Dünya 3/7" ve o dünyanın kuralı. Oynanışı durdurmaz, dokunuşları engellemez.

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")
const DUR := 2.0

var _dur := DUR
var _story := ""

var _t := 99.0
var _name := ""
var _sub := ""
var _rule := ""
var _col := Color(1.0, 0.8, 0.5)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_world(world_name: String, sub: String, rule: String, col: Color, story := "") -> void:
	_story = story
	# Hikâye parçası varsa kart biraz daha uzun kalır, okunabilsin
	_dur = DUR + (1.8 if story != "" else 0.0)
	_name = world_name
	_sub = sub
	_rule = rule
	_col = col
	_t = 0.0
	visible = true


func _process(delta: float) -> void:
	if _t > _dur:
		if visible:
			visible = false
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var a := clampf(_t / 0.35, 0.0, 1.0) * clampf((_dur - _t) / 0.6, 0.0, 1.0)
	if a <= 0.0:
		return
	var w := size.x
	var h := size.y
	# Kenarlardan kararma (ortası açık kalır, oyun görünür)
	for i in 6:
		var k := float(i) / 6.0
		var band := 40.0 + i * 26.0
		draw_rect(Rect2(0, 0, w, band), Color(0, 0, 0, 0.05 * a))
		draw_rect(Rect2(0, 0, band * 0.5, h), Color(0, 0, 0, 0.05 * a * (1.0 - k)))
		draw_rect(Rect2(w - band * 0.5, 0, band * 0.5, h), Color(0, 0, 0, 0.05 * a * (1.0 - k)))
	var cy := h * 0.2
	# Ad: hafifçe büyüyerek gelir
	var fs := int(54 * (0.9 + 0.1 * clampf(_t / 0.5, 0.0, 1.0)))
	var tw := FontBold.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > w - 40.0:
		fs = int(fs * (w - 40.0) / tw)
		tw = FontBold.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var sw := FontBold.get_string_size(_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string(FontBold, Vector2((w - sw) * 0.5, cy - fs * 0.95), _sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.75 * a))
	for j in 8:
		var off := Vector2.from_angle(TAU * j / 8.0) * 5.0
		draw_string(FontBold, Vector2((w - tw) * 0.5, cy) + off, _name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(_col, 0.10 * a))
	draw_string_outline(FontBold, Vector2((w - tw) * 0.5, cy + 3), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(0, 0, 0, 0.5 * a))
	draw_string(FontBold, Vector2((w - tw) * 0.5, cy), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(_col.lightened(0.35), a))
	# Çizgi
	var half := minf(tw * 0.5, w * 0.35) * clampf(_t / 0.6, 0.0, 1.0)
	draw_line(Vector2(w * 0.5 - half, cy + 22), Vector2(w * 0.5 + half, cy + 22), Color(_col, 0.85 * a), 2.0, true)
	if _rule != "":
		var lines := _rule.split("\n")
		for i in lines.size():
			var rw := FontBold.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			var rfs := 22
			if rw > w - 50.0:
				rfs = int(22 * (w - 50.0) / rw)
				rw = FontBold.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, rfs).x
			draw_string_outline(FontBold, Vector2((w - rw) * 0.5, cy + 54 + i * 30), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, rfs, 6, Color(0, 0, 0, 0.6 * a))
			draw_string(FontBold, Vector2((w - rw) * 0.5, cy + 54 + i * 30), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, rfs, Color(1.0, 0.92, 0.8, 0.95 * a))
	if _story != "":
		var nl := 0 if _rule == "" else _rule.split("\n").size()
		var sy := cy + 54 + nl * 30 + 22
		var sa := clampf((_t - 0.7) / 0.6, 0.0, 1.0) * a
		var txt := "“" + _story + "”"
		draw_multiline_string_outline(Font600, Vector2(50, sy), txt, HORIZONTAL_ALIGNMENT_CENTER, w - 100.0, 22, -1, 6, Color(0, 0, 0, 0.6 * sa))
		draw_multiline_string(Font600, Vector2(50, sy), txt, HORIZONTAL_ALIGNMENT_CENTER, w - 100.0, 22, -1, Color(1.0, 0.85, 0.62, sa))


## Kartın ekranda kapladığı dikey alan (derece/kart gibi kısa bildirimler buna binmesin); kapalıysa boş
func rect() -> Rect2:
	if not visible or _t > _dur:
		return Rect2()
	var cy := size.y * 0.2
	var top := cy - 54.0 * 0.95 - 26.0
	var nl := 0 if _rule == "" else _rule.split("\n").size()
	var bottom := cy + 30.0 + nl * 30.0
	if _story != "":
		var lw := maxf(size.x - 100.0, 100.0)
		var sl := int(ceil(Font600.get_string_size("“" + _story + "”", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x / lw)) + 1
		bottom = cy + 54.0 + nl * 30.0 + 22.0 + sl * 28.0
	return Rect2(0, top, size.x, bottom - top)
