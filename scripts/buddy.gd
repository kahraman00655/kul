extends Node2D
## Kıvılcım yoldaşı: alevin çevresinde uçar, yakındaki odunu alevin yanına çeker

var home := Vector2.ZERO   # alevin konumu (main.gd her karede verir)
var target: Node2D = null  # çekilen odun
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	var orbit := home + Vector2(cos(_t * 2.4) * 70.0, sin(_t * 2.4) * 34.0 - 40.0)
	if target != null and is_instance_valid(target):
		position = position.lerp(target.position.lerp(home, 0.3), minf(1.0, delta * 8.0))
	else:
		target = null
		position = position.lerp(orbit, minf(1.0, delta * 6.0))
	queue_redraw()


func _draw() -> void:
	var p := 0.7 + 0.3 * sin(_t * 9.0)
	draw_circle(Vector2.ZERO, 16.0, Color(1.0, 0.6, 0.2, 0.18 * p))
	draw_circle(Vector2.ZERO, 8.0, Color(1.0, 0.75, 0.35, 0.9))
	draw_circle(Vector2.ZERO, 4.0, Color(1.0, 1.0, 0.85))
	if target != null and is_instance_valid(target):
		draw_line(Vector2.ZERO, target.position - position, Color(1.0, 0.75, 0.35, 0.35), 2.0, true)
