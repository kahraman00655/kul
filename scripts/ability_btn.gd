extends Control
## Güneş Patlaması düğmesi: yakıt toplandıkça dolan halka, dolunca parlayan güneş.
## Telefonlar tek dokunuşta hem dokunma hem fare olayı yollar: 350 ms içinde ikincisi yok sayılır.

signal used

var charge: float = 0.0      # 0..1
var _t := 0.0
var _last_tap := 0
var _pop := 0.0
var _was_full := false


func _ready() -> void:
	custom_minimum_size = Vector2(104, 104)
	size = Vector2(104, 104)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	_t += delta
	_pop = maxf(0.0, _pop - delta * 3.0)
	var full := charge >= 1.0
	if full and not _was_full:
		_pop = 1.0
	_was_full = full
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pressed = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if not pressed:
		return
	accept_event()
	var now := Time.get_ticks_msec()
	if now - _last_tap < 350:
		return
	_last_tap = now
	if charge >= 1.0:
		used.emit()
	else:
		_pop = 0.4


func _draw() -> void:
	var c := size * 0.5
	var full := charge >= 1.0
	var beat := 0.5 + 0.5 * sin(_t * 6.0)
	var r := 40.0 * (1.0 + _pop * 0.18)
	if full:
		draw_circle(c, r + 14.0 + beat * 6.0, Color(1.0, 0.75, 0.3, 0.16 + 0.12 * beat))
	draw_circle(c + Vector2(0, 3), r + 1.0, Color(0, 0, 0, 0.35))
	draw_circle(c, r, Color(0.12, 0.06, 0.04, 0.88))
	draw_arc(c, r, 0.0, TAU, 48, Color(1.0, 0.8, 0.45, 0.28), 5.0, true)
	if charge > 0.0:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(charge, 0.0, 1.0), 48,
			Color(1.0, 0.85, 0.4, 1.0) if full else Color(1.0, 0.6, 0.2, 0.95), 5.0, true)
	# Güneş: çekirdek + ışınlar (dolu değilken soluk)
	var a := 1.0 if full else 0.35 + 0.35 * charge
	var sr := 13.0 + (2.0 * beat if full else 0.0)
	var rot := _t * (1.2 if full else 0.3)
	for i in 8:
		var ang := rot + TAU * float(i) / 8.0
		var d := Vector2(cos(ang), sin(ang))
		var pts := PackedVector2Array([c + d * (sr + 3.0) + d.orthogonal() * 4.0, c + d * (sr + 13.0), c + d * (sr + 3.0) - d.orthogonal() * 4.0])
		draw_colored_polygon(pts, Color(1.0, 0.78, 0.3, a))
	draw_circle(c, sr, Color(1.0, 0.86, 0.45, a))
	draw_circle(c + Vector2(-3, -3), sr * 0.45, Color(1.0, 0.98, 0.85, a * 0.8))
