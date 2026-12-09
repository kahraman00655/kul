extends Node2D
## Anı parçası: parlayan, dönen bir kristal. Toplayınca yeni alev görünümü açılır.

var memory_index := 0
var color := Color(1.0, 0.8, 0.3)
var _t := 0.0
var _base_y := 0.0


func setup(idx: int, y: float, col: Color) -> void:
	memory_index = idx
	color = col
	_base_y = y
	position.y = y


func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t * 2.0) * 18.0
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	for i in 5:
		draw_circle(Vector2.ZERO, 26.0 + i * 12.0 + pulse * 6.0, Color(color, 0.06))
	var s := 1.0 + pulse * 0.08
	var w := 18.0 * s * absf(cos(_t * 1.6)) + 4.0
	var pts := PackedVector2Array([Vector2(0, -30 * s), Vector2(w, 0), Vector2(0, 30 * s), Vector2(-w, 0)])
	draw_colored_polygon(pts, color)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -30 * s), Vector2(w * 0.4, -4), Vector2(0, 10), Vector2(-w * 0.4, -4)]), Color(1, 1, 1, 0.55))
	for i in 4:
		var a := _t * 1.2 + TAU * i / 4.0
		draw_circle(Vector2(cos(a), sin(a)) * 44.0, 2.5, Color(1, 1, 1, 0.7))
