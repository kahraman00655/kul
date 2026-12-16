extends Control
## Üstteki ateş enerjisi çubuğu (değeri içinde) ve ateş seviyesi rozeti.

var temp: float = 100.0
var flash: float = 0.0
var top_inset: float = 0.0
var max_temp: float = 100.0
## Oyun sırasında mı (uyarı yazısı yalnızca oyunda)
var playing: bool = false
## Ateş seviyesi rozeti (0 = gizli)
var level: int = 0
var prog: float = -1.0          # bölüm ilerlemesi 0..1 (-1: gizli)
var marks: Array = []           # güneş parçası noktaları: [oran, alındı mı]
var bottom_inset: float = 0.0
var _font: Font = preload("res://fonts/Outfit_800ExtraBold.ttf")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 2.5)
	queue_redraw()


func _draw() -> void:
	# Ateş enerjisi: ekranın en önemli göstergesi. Kalın, yuvarlak köşeli, değeri içinde
	var w := size.x - 80.0
	var r := Rect2(40, 40 + top_inset, w, 30)
	var f := clampf(temp / max_temp, 0.0, 1.0)
	var col := Color(0.35, 0.55, 1.0).lerp(Color(1.0, 0.45, 0.1), f)
	if f > 0.7:
		col = col.lerp(Color(1.0, 0.85, 0.4), (f - 0.7) / 0.3)
	# Düşük sıcaklıkta yanıp sönen uyarı
	if f < 0.25:
		col.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.012))
	_box(r, Color(0.05, 0.03, 0.03, 0.55), 15)
	if f > 0.0:
		_box(Rect2(r.position, Vector2(maxf(r.size.x * f, 30.0), r.size.y)), col, 15)
	if flash > 0.0:
		draw_rect(r.grow(3.0), Color(1, 1, 1, flash * 0.6), false, 2.0)
	# Soğurken çubuğun kendi yazısı uyarıya döner (skorun üstüne binmesin)
	var cold_warn := playing and f < 0.25
	var lbl := tr("Soğuyorsun! Yakıt topla") if cold_warn else tr("ATEŞ ENERJİSİ")
	var la := (0.6 + 0.4 * absf(sin(Time.get_ticks_msec() * 0.008))) if cold_warn else 0.95
	_text(Vector2(r.position.x + 14, r.position.y + 22), lbl, 17, Color(0.75, 0.9, 1.0, la) if cold_warn else Color(1, 1, 1, la), HORIZONTAL_ALIGNMENT_LEFT, -1)
	_text(Vector2(r.position.x, r.position.y + 22), "%d°" % int(ceilf(temp)), 19, Color(1, 1, 1, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 14)
	# Ateş seviyesi rozeti
	if level > 0:
		var txt := tr("ATEŞ SV. %d") % level
		var tw := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var pr := Rect2(r.end.x - tw - 24, r.end.y + 8, tw + 24, 28)  # sağda: solda duraklat düğmesi var
		_box(pr, Color(0.35, 0.12, 0.05, 0.75), 14)
		_text(pr.position + Vector2(12, 20), txt, 16, Color(1.0, 0.62, 0.3), HORIZONTAL_ALIGNMENT_LEFT, -1)
	# Bölüm ilerlemesi: ekranın en altında ince çizgi, güneş parçalarının yerleri küçük noktalar
	if prog >= 0.0:
		var by := size.y - 26.0 - bottom_inset
		var bx := 60.0
		var bw := size.x - 120.0
		draw_line(Vector2(bx, by), Vector2(bx + bw, by), Color(1, 1, 1, 0.16), 4.0, true)
		draw_line(Vector2(bx, by), Vector2(bx + bw * clampf(prog, 0.0, 1.0), by), Color(1.0, 0.7, 0.35, 0.85), 4.0, true)
		for m in marks:
			var mx: float = bx + bw * float(m[0])
			draw_circle(Vector2(mx, by), 7.0, Color(1.0, 0.85, 0.4, 0.95) if bool(m[1]) else Color(0.2, 0.18, 0.2, 0.9))
			draw_arc(Vector2(mx, by), 7.0, 0.0, TAU, 16, Color(1.0, 0.85, 0.4, 0.8), 1.5)
		draw_circle(Vector2(bx + bw, by), 5.0, Color(1, 1, 1, 0.5))


func _box(r: Rect2, c: Color, radius: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, r)


func _text(pos: Vector2, txt: String, fs: int, c: Color, align: HorizontalAlignment, width: float) -> void:
	draw_string_outline(_font, pos, txt, align, width, fs, 5, Color(0, 0, 0, 0.6 * c.a))
	draw_string(_font, pos, txt, align, width, fs, c)
