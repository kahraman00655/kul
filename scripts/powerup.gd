extends Node2D

const CrashlogScript := preload("res://scripts/crashlog.gd")
## Tur içi güçlendirici küresi: Koruma, Mıknatıs, Yavaşlatma, Anlık ısı.

enum Kind { SHIELD, MAGNET, SLOW, HEAT }

const INFO := {
	Kind.SHIELD: {"name": "Koruma", "color": Color(0.55, 0.85, 1.0), "time": 6.0},
	Kind.MAGNET: {"name": "Mıknatıs", "color": Color(1.0, 0.45, 0.55), "time": 8.0},
	Kind.SLOW: {"name": "Yavaşlatma", "color": Color(0.7, 0.6, 1.0), "time": 5.0},
	Kind.HEAT: {"name": "Anlık ısı", "color": Color(1.0, 0.6, 0.15), "time": 0.0},
}

var kind: Kind = Kind.SHIELD
var _t := 0.0
var _base_y := 0.0


func setup(k: Kind, y: float) -> void:
	kind = k
	_base_y = y
	position.y = y


func color() -> Color:
	return INFO[kind]["color"]


func label() -> String:
	return INFO[kind]["name"]


func duration() -> float:
	return INFO[kind]["time"]


func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t * 2.5) * 12.0
	queue_redraw()


func _draw() -> void:
	CrashlogScript.mark("çiz güç")
	var c := color()
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	for i in 4:
		draw_circle(Vector2.ZERO, 28.0 + i * 10.0 + pulse * 4.0, Color(c, 0.07))
	draw_circle(Vector2.ZERO, 24.0, Color(c, 0.35))
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(c, 0.95), 3.0)
	var w := Color(1, 1, 1, 0.95)
	match kind:
		Kind.SHIELD:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -13), Vector2(11, -8), Vector2(9, 5), Vector2(0, 13), Vector2(-9, 5), Vector2(-11, -8)]), w)
		Kind.MAGNET:
			draw_arc(Vector2(0, 2), 9.0, 0.0, PI, 16, w, 5.0)
			draw_line(Vector2(-9, 2), Vector2(-9, -10), w, 5.0)
			draw_line(Vector2(9, 2), Vector2(9, -10), w, 5.0)
		Kind.SLOW:
			draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, w, 2.5)
			draw_line(Vector2.ZERO, Vector2(0, -8), w, 2.5)
			draw_line(Vector2.ZERO, Vector2(6, 3), w, 2.5)
		Kind.HEAT:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -14), Vector2(8, 2), Vector2(4, 12), Vector2(-4, 12), Vector2(-8, 2)]), w)
