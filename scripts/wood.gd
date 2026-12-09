extends Node2D
## Toplanabilir odun parçası. Kuru odun ısıtır, ıslak odun soğutur ama puan verir.

const RADIUS := 30.0

var wet: bool = false
var _bob_phase: float = 0.0
var _base_y: float = 0.0


func setup(is_wet: bool, y: float) -> void:
	wet = is_wet
	_base_y = y
	position.y = y
	rotation = randf_range(-0.6, 0.6)
	_bob_phase = randf() * TAU


func _process(delta: float) -> void:
	_bob_phase += delta * 2.2
	position.y = _base_y + sin(_bob_phase) * 6.0
	queue_redraw()


func _draw() -> void:
	var bark: Color = Color(0.55, 0.33, 0.16) if not wet else Color(0.22, 0.27, 0.33)
	var ring: Color = Color(0.85, 0.62, 0.35) if not wet else Color(0.42, 0.5, 0.58)
	var hi: Color = Color(1.0, 0.7, 0.3, 0.35) if not wet else Color(0.55, 0.75, 1.0, 0.35)
	# gövde
	draw_rect(Rect2(-30, -11, 52, 22), bark)
	draw_circle(Vector2(-30, 0), 11.0, bark)
	# kesik uç (halkalar)
	draw_circle(Vector2(22, 0), 11.0, ring)
	draw_arc(Vector2(22, 0), 6.0, 0.0, TAU, 16, bark, 2.0)
	draw_circle(Vector2(22, 0), 2.0, bark)
	# ışıltı çizgisi
	draw_line(Vector2(-28, -6), Vector2(14, -6), hi, 3.0)
	if wet:
		# su damlaları
		var drip := Color(0.55, 0.78, 1.0, 0.9)
		for i in 3:
			var x := -22.0 + i * 16.0
			var off := fmod(_bob_phase * 6.0 + i * 7.0, 14.0)
			draw_circle(Vector2(x, 14 + off), 2.5, drip)
