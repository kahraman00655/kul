extends Control
## Koleksiyon: Bekçi kupaları. Her dünyanın Bekçisi (progress.bosses_beaten, dünya sırası) yenilince
## kupası Bekçinin renginde parlar; yenilmeyenler soluk siluet olarak kalır.

const BossFx := preload("res://scripts/boss_fx.gd")
const COUNT := 7

var beaten: Array = []
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x / float(COUNT)
	var font := ThemeDB.fallback_font
	for i in COUNT:
		var cx := w * (float(i) + 0.5)
		var top := 18.0
		var got := beaten.has(i)
		var col: Color = BossFx.BOSSES[i]["col"] if got else Color(1, 1, 1, 0.14)
		if got:
			var beat := 0.5 + 0.5 * sin(_t * 2.5 + float(i))
			draw_circle(Vector2(cx, top + 28.0), 34.0 + beat * 3.0, Color(col, 0.13))
		# Kupa: kâse, iki kulp, sap, taban
		var bowl := PackedVector2Array([Vector2(cx - 24, top), Vector2(cx + 24, top), Vector2(cx + 16, top + 34),
			Vector2(cx + 6, top + 44), Vector2(cx - 6, top + 44), Vector2(cx - 16, top + 34)])
		draw_colored_polygon(bowl, col)
		draw_arc(Vector2(cx - 24, top + 14), 10.0, PI * 0.5, PI * 1.5, 12, col, 4.0, true)
		draw_arc(Vector2(cx + 24, top + 14), 10.0, -PI * 0.5, PI * 0.5, 12, col, 4.0, true)
		draw_rect(Rect2(cx - 4, top + 44, 8, 14), col)
		draw_rect(Rect2(cx - 16, top + 58, 32, 8), col)
		if got:
			draw_rect(Rect2(cx - 15, top + 4, 6, 22), Color(1, 1, 1, 0.35))
		else:
			draw_string(font, Vector2(cx - 6, top + 30), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.35))
		var nm := tr(str(BossFx.BOSSES[i]["name"])) if got else "%d" % (i + 1)
		draw_string(font, Vector2(cx - w * 0.5, top + 96), nm, HORIZONTAL_ALIGNMENT_CENTER, w, 15,
			Color(1.0, 0.9, 0.78, 0.9 if got else 0.4))
