extends Node2D
## Toplanabilir yakıt: normal odun, kuru odun, ıslak odun, kömür, reçine.
## Karanlıkta görülsün diye her birinin etrafında hafif bir parıltı ve kenar çizgisi var.

enum Fuel { NORMAL, DRY, WET, COAL, RESIN }

## Isı (°) ve puan değerleri
const INFO := {
	Fuel.NORMAL: {"heat": 17.0, "score": 10, "name": "Odun", "glow": Color(1.0, 0.6, 0.25)},
	Fuel.DRY: {"heat": 27.0, "score": 15, "name": "Kuru odun", "glow": Color(1.0, 0.8, 0.35)},
	Fuel.WET: {"heat": 9.0, "score": 20, "name": "Islak odun", "glow": Color(0.5, 0.75, 1.0)},
	Fuel.COAL: {"heat": 45.0, "score": 25, "name": "Kömür", "glow": Color(1.0, 0.35, 0.1)},
	Fuel.RESIN: {"heat": 35.0, "score": 25, "name": "Reçine", "glow": Color(1.0, 0.7, 0.15)},
}

var fuel: Fuel = Fuel.NORMAL
## Eski kodla uyum: ıslak mı?
var wet: bool:
	get:
		return fuel == Fuel.WET

var _bob_phase: float = 0.0
var _base_y: float = 0.0
var _glow_tex: Texture2D


func setup(kind: Fuel, y: float) -> void:
	fuel = kind
	_base_y = y
	position.y = y
	rotation = randf_range(-0.6, 0.6) if kind != Fuel.RESIN else 0.0
	_bob_phase = randf() * TAU


func heat() -> float:
	return INFO[fuel]["heat"]


func score() -> int:
	return INFO[fuel]["score"]


func fuel_name() -> String:
	return INFO[fuel]["name"]


func glow_color() -> Color:
	return INFO[fuel]["glow"]


## Mıknatıs gücü: yakıtı hedefe doğru çeker
func pull_toward(target: Vector2, amount: float) -> void:
	var d := target - position
	position.x += d.x * amount
	_base_y += d.y * amount


func _ready() -> void:
	# Küçük ekranlarda da kolay seçilsin
	scale = Vector2(1.15, 1.15)


func _process(delta: float) -> void:
	_bob_phase += delta * 2.2
	position.y = _base_y + sin(_bob_phase) * 6.0
	queue_redraw()


func _draw() -> void:
	# Parıltı: dönmeyen, nabız gibi atan halka
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var g := glow_color()
	var pulse := 0.6 + 0.4 * sin(_bob_phase * 2.0)
	for i in 4:
		draw_circle(Vector2.ZERO, 30.0 + i * 9.0, Color(g, (0.11 - i * 0.02) * (0.7 + pulse * 0.5)))
	# Yağmur ve rüzgârda da seçilsin diye ince, nabız gibi atan halka
	draw_arc(Vector2.ZERO, 40.0 + pulse * 4.0, 0.0, TAU, 36, Color(g, 0.22 + 0.2 * pulse), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	match fuel:
		Fuel.COAL:
			_draw_coal(pulse)
		Fuel.RESIN:
			_draw_resin(pulse)
		_:
			_draw_log()


func _draw_log() -> void:
	var bark: Color
	var ring: Color
	match fuel:
		Fuel.DRY:
			bark = Color(0.72, 0.5, 0.28)
			ring = Color(0.95, 0.8, 0.55)
		Fuel.WET:
			bark = Color(0.22, 0.27, 0.33)
			ring = Color(0.42, 0.5, 0.58)
		_:
			bark = Color(0.55, 0.33, 0.16)
			ring = Color(0.85, 0.62, 0.35)
	var edge := Color(glow_color(), 0.75)
	# kenar çizgisi (karanlıkta seçilsin)
	draw_rect(Rect2(-33, -14, 58, 28), edge, false, 2.0)
	draw_rect(Rect2(-30, -11, 52, 22), bark)
	draw_circle(Vector2(-30, 0), 11.0, bark)
	draw_circle(Vector2(22, 0), 12.5, edge)
	draw_circle(Vector2(22, 0), 11.0, ring)
	draw_arc(Vector2(22, 0), 6.0, 0.0, TAU, 16, bark, 2.0)
	draw_circle(Vector2(22, 0), 2.0, bark)
	draw_line(Vector2(-28, -6), Vector2(14, -6), Color(1, 1, 1, 0.25), 3.0)
	if fuel == Fuel.DRY:
		# çatlaklar
		draw_line(Vector2(-20, 2), Vector2(-8, 6), Color(0.35, 0.2, 0.1), 2.0)
		draw_line(Vector2(0, -3), Vector2(10, 4), Color(0.35, 0.2, 0.1), 2.0)
	elif fuel == Fuel.WET:
		var drip := Color(0.55, 0.78, 1.0, 0.9)
		for i in 3:
			var x := -22.0 + i * 16.0
			var off := fmod(_bob_phase * 6.0 + i * 7.0, 14.0)
			draw_circle(Vector2(x, 14 + off), 2.5, drip)


func _draw_coal(pulse: float) -> void:
	var pts := PackedVector2Array([Vector2(-22, -6), Vector2(-8, -18), Vector2(14, -15), Vector2(24, 0), Vector2(12, 16), Vector2(-14, 15), Vector2(-25, 6)])
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_colored_polygon(pts, Color(0.08, 0.07, 0.07))
	draw_polyline(outline, Color(1.0, 0.45, 0.15, 0.8), 2.5)
	var crack := Color(1.0, 0.45 + pulse * 0.3, 0.1, 0.9)
	draw_line(Vector2(-14, -4), Vector2(0, 2), crack, 2.5)
	draw_line(Vector2(0, 2), Vector2(10, -8), crack, 2.0)
	draw_line(Vector2(0, 2), Vector2(4, 12), crack, 2.0)


func _draw_resin(pulse: float) -> void:
	# kehribar damla
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		pts.append(Vector2(16.0 * sin(t) * sin(t * 0.5), -22.0 * cos(t)))
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_colored_polygon(pts, Color(0.95, 0.55, 0.05, 0.92))
	draw_polyline(outline, Color(1.0, 0.85, 0.4, 0.9), 2.0)
	draw_circle(Vector2(-4, 6), 5.0, Color(1.0, 0.95, 0.7, 0.5 + pulse * 0.3))
