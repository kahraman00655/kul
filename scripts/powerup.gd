extends Node2D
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
const FxTex := preload("res://scripts/fx_tex.gd")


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
	var c := color()
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	var br := 1.0 + 0.05 * sin(_t * 3.0)   # nefes alan küre
	FxTex.glow(self, Vector2.ZERO, (74.0 + pulse * 6.0) * br, Color(c, 0.55))
	# Cam küre: kenara doğru koyulaşan iç (hacim), alt kenarda yansıyan renk, koyu kontur
	var r := 26.0 * br
	draw_circle(Vector2.ZERO, r, Color(c.darkened(0.55), 0.92))
	draw_circle(Vector2(-1.5, -1.5), r * 0.86, Color(c.darkened(0.25), 0.9))
	draw_circle(Vector2(-3, -3), r * 0.62, Color(c, 0.85))
	FxTex.glow(self, Vector2(0, 2), r * 0.9, Color(c.lightened(0.4), 0.45 + 0.2 * pulse))
	draw_arc(Vector2.ZERO, r - 2.5, PI * 0.15, PI * 0.85, 14, Color(c.lightened(0.5), 0.55), 2.5, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(c.lightened(0.3), 0.95), 3.0, true)
	draw_arc(Vector2.ZERO, r + 1.8, 0.0, TAU, 36, Color(0.05, 0.04, 0.06, 0.5), 1.2, true)
	# Dönen kesikli dış halka
	for k in 8:
		var a0 := _t * 1.6 + TAU * k / 8.0
		draw_arc(Vector2.ZERO, r + 7.0, a0, a0 + 0.42, 6, Color(c.lightened(0.2), 0.8), 2.5, true)
	var w := Color(1, 1, 1, 0.97)
	var sh := Color(0, 0, 0, 0.35)
	for pass_i in 2:
		var o := Vector2(1.5, 2.0) if pass_i == 0 else Vector2.ZERO
		var col := sh if pass_i == 0 else w
		match kind:
			Kind.SHIELD:
				draw_colored_polygon(PackedVector2Array([o + Vector2(0, -14), o + Vector2(12, -9), o + Vector2(10, 5), o + Vector2(0, 14), o + Vector2(-10, 5), o + Vector2(-12, -9)]), col)
				if pass_i == 1:
					draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(7, -6), Vector2(6, 3), Vector2(0, 8)]), Color(c, 0.8))
			Kind.MAGNET:
				draw_arc(o + Vector2(0, 0), 9.0, 0.0, PI, 16, col, 6.0)
				draw_line(o + Vector2(-9, 0), o + Vector2(-9, -11), col, 6.0)
				draw_line(o + Vector2(9, 0), o + Vector2(9, -11), col, 6.0)
				if pass_i == 1:
					draw_line(Vector2(-9, -8), Vector2(-9, -13), Color(1.0, 0.3, 0.35), 6.0)
					draw_line(Vector2(9, -8), Vector2(9, -13), Color(1.0, 0.3, 0.35), 6.0)
			Kind.SLOW:
				draw_arc(o, 12.0, 0.0, TAU, 24, col, 3.0, true)
				if pass_i == 1:
					for tk in 4:
						var ta := TAU * tk / 4.0
						draw_line(Vector2.from_angle(ta) * 9.0, Vector2.from_angle(ta) * 12.0, w, 2.0)
				draw_line(o, o + Vector2(0, -8), col, 2.5)
				draw_line(o, o + Vector2.from_angle(_t * 0.7) * 7.0, col, 2.5)
			Kind.HEAT:
				draw_colored_polygon(PackedVector2Array([o + Vector2(0, -15), o + Vector2(9, 1), o + Vector2(5, 12), o + Vector2(-5, 12), o + Vector2(-9, 1)]), col)
				if pass_i == 1:
					draw_colored_polygon(PackedVector2Array([Vector2(0, -4), Vector2(4, 4), Vector2(2, 10), Vector2(-2, 10), Vector2(-4, 4)]), Color(1.0, 0.6, 0.15))
	# Cam parıltısı: geniş yumuşak yansıma + keskin nokta, ara sıra kayan ışık
	draw_set_transform(Vector2(-r * 0.32, -r * 0.42), -0.6, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, r * 0.36, Color(1, 1, 1, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(Vector2(-4, -4), r * 0.7, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.7), 3.0, true)
	draw_circle(Vector2(-r * 0.45, -r * 0.5), 3.0, Color(1, 1, 1, 0.95))
	var sw := fposmod(_t * 0.6, 2.0)
	if sw < 0.5:
		var a0 := PI * 1.0 + sw * 2.0 * PI
		draw_arc(Vector2.ZERO, r - 4.0, a0, a0 + 0.5, 6, Color(1, 1, 1, 0.6 * sin(sw * 2.0 * PI)), 2.0, true)
