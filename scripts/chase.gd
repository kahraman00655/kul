extends Node2D
## Karanlık cephesi: soldan gelen kara duvar. Değerse alev hızla soğur. Kaçmak için sağa atıl.

var edge_x := -200.0   # duvarın sağ kenarı (ekran x)
var height := 1280.0
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if edge_x < -150.0:
		return
	var col := Color(0.01, 0.0, 0.02, 0.92)
	draw_rect(Rect2(-10.0, 0.0, edge_x + 10.0, height), col)
	# Dalgalı, kıvrılan kenar
	var pts := PackedVector2Array()
	var steps := 40
	pts.append(Vector2(edge_x - 2.0, 0.0))
	for i in steps + 1:
		var y := height * float(i) / float(steps)
		var w := 30.0 + 22.0 * sin(y * 0.02 + _t * 3.0) + 14.0 * sin(y * 0.051 - _t * 5.0)
		pts.append(Vector2(edge_x + w, y))
	pts.append(Vector2(edge_x - 2.0, height))
	draw_colored_polygon(pts, col)
	# Kenarda mor-gri duman şeritleri
	for i in 18:
		var y := fmod(i * 97.0 + _t * 60.0, height)
		var w := 30.0 + 22.0 * sin(y * 0.02 + _t * 3.0)
		draw_circle(Vector2(edge_x + w, y), 16.0 + 8.0 * sin(i + _t * 2.0), Color(0.25, 0.2, 0.3, 0.18))
