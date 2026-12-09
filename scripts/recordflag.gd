extends Node2D
## Rekor mesafesini gösteren bayrak (yerde, dünya ile birlikte kayar).

var meters := 0
var passed := false
var _t := 0.0
var _font: Font = preload("res://fonts/Outfit_600SemiBold.ttf")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var col := Color(1.0, 0.85, 0.4, 0.5 if passed else 0.9)
	draw_line(Vector2(0, 0), Vector2(0, -170), Color(0.8, 0.75, 0.7, 0.8), 3.0)
	var wave := sin(_t * 5.0) * 6.0
	draw_primitive(PackedVector2Array([Vector2(0, -170), Vector2(70, -150 + wave), Vector2(0, -130)]),
		PackedColorArray([col, col, col]), PackedVector2Array())
	draw_string(_font, Vector2(-80, -184), tr("Rekor %d m") % meters, HORIZONTAL_ALIGNMENT_CENTER, 160, 22, Color(1, 0.92, 0.8, 0.85))
