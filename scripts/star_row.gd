extends Control
## Küçük yıldız sırası: yazı tipinde ★ yok, yıldızlar çokgen olarak çizilir.
## n: kazanılan yıldız (0..3). Kazanılan altın, kalan soluk çerçeve.

var n := 0
var total := 3
var star_r := 11.0
var gap := 26.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + TAU * i / 10.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


func _draw() -> void:
	var w := gap * (total - 1)
	var x0 := size.x * 0.5 - w * 0.5
	for i in total:
		var c := Vector2(x0 + i * gap, size.y * 0.5)
		var pts := star_points(c, star_r)
		var ol := pts.duplicate()
		ol.append(pts[0])
		if i < n:
			draw_colored_polygon(pts, Color(1.0, 0.8, 0.28))
			draw_polyline(ol, Color(0.55, 0.3, 0.05), 1.5, true)
			draw_circle(c + Vector2(-2, -3), star_r * 0.22, Color(1, 1, 1, 0.6))
		else:
			draw_colored_polygon(pts, Color(0, 0, 0, 0.25))
			draw_polyline(ol, Color(1.0, 0.85, 0.6, 0.35), 1.5, true)
