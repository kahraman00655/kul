extends Control
## Ana ekranda OYNA'nın üstünde kalpler: dolu/boş kalp çizimi ve sıradaki kalbe kalan süre

const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")

var n := 5
var total := 5
var wait_text := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func heart_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		# Kalp eğrisi
		var x := 16.0 * pow(sin(a), 3)
		var y := -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))
		pts.append(c + Vector2(x, y) * (r / 16.0))
	return pts


func _draw() -> void:
	var r := 15.0
	var gap := 40.0
	var fs := 24
	var tw := 0.0
	if wait_text != "":
		tw = Font600.get_string_size(wait_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0
	var w := gap * (total - 1) + r * 2.0 + tw
	var x0 := size.x * 0.5 - w * 0.5 + r
	var cy := size.y * 0.5
	for i in total:
		var c := Vector2(x0 + i * gap, cy)
		var pts := heart_points(c, r)
		var ol := pts.duplicate()
		ol.append(pts[0])
		if i < n:
			draw_circle(c, r * 1.5, Color(1.0, 0.3, 0.25, 0.12))
			draw_colored_polygon(pts, Color(1.0, 0.36, 0.3))
			draw_polyline(ol, Color(0.45, 0.08, 0.06), 2.0, true)
			draw_circle(c + Vector2(-r * 0.4, -r * 0.35), r * 0.2, Color(1, 1, 1, 0.55))
		else:
			draw_colored_polygon(pts, Color(0, 0, 0, 0.35))
			draw_polyline(ol, Color(1.0, 0.8, 0.7, 0.45), 2.0, true)
	if wait_text != "":
		var p := Vector2(x0 + gap * (total - 1) + r + 18.0, cy + fs * 0.35)
		draw_string_outline(Font600, p, wait_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.5))
		draw_string(Font600, p, wait_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.92, 0.82))
