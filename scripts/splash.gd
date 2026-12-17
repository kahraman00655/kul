extends Control
## Açılış ekranı (her açılışta, ~3 sn, dokununca geçer):
## karanlıkta stüdyo adı, aşağıdan yükselen kıvılcım, patlayıp alev olur,
## ASHBOUND yazısı parlayarak gelir, sonra ana ekrana yumuşakça açılır.

signal finished

const FireScript := preload("res://scripts/fire.gd")
const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")

const DUR := 3.4
const IGNITE := 1.45
const OUT := 0.6

var sfx
var _t := 0.0
var _end := -1.0           # kapanış başladığı an
var _fire: Node2D
var _sparks: Array = []    # [pos, vel, life, max]
var _burst_done := false
var _last_tap := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fire = FireScript.new()
	add_child(_fire)
	_fire.scale = Vector2.ZERO
	_fire.visible = false


func _center() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.52)


func _gui_input(e: InputEvent) -> void:
	var tap: bool = (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed)
	if not tap:
		return
	# Telefonda bir dokunuş hem dokunma hem fare olayı gelir: 350 ms içinde tekini say
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_tap < 0.35:
		return
	_last_tap = now
	if _t > 0.25 and _end < 0.0:
		_end = _t
	accept_event()


func _process(delta: float) -> void:
	_t += delta
	if _end < 0.0 and _t >= DUR - OUT:
		_end = _t
	var c := _center()
	# Kıvılcım aşağıdan yükselir
	if _t < IGNITE:
		var k := clampf((_t - 0.55) / (IGNITE - 0.55), 0.0, 1.0)
		var p := Vector2(c.x + sin(k * 7.0) * 22.0 * (1.0 - k), lerpf(size.y + 40.0, c.y, 1.0 - pow(1.0 - k, 2.0)))
		if k > 0.0 and randf() < delta * 60.0:
			_sparks.append([p, Vector2(randf_range(-40, 40), randf_range(40, 120)), 0.6, 0.6])
	elif not _burst_done:
		_burst_done = true
		_fire.visible = true
		_fire.position = c
		_fire.heat = 1.0
		_fire.do_flare()
		_fire.pulse_ring(Color(1.0, 0.8, 0.45))
		for i in 48:
			var a := TAU * i / 48.0 + randf() * 0.1
			var v := Vector2.from_angle(a) * randf_range(220.0, 520.0)
			_sparks.append([c, v, randf_range(0.6, 1.1), 1.1])
		if sfx != null:
			sfx.play("flare", -2.0, 0.0)
	if _burst_done:
		var g := clampf((_t - IGNITE) / 0.35, 0.0, 1.0)
		var s := 1.9 * (1.0 + 0.18 * sin(g * PI)) * g
		_fire.scale = Vector2(s, s)
		_fire.position = c + Vector2(0, sin(_t * 2.0) * 6.0)
		_fire.look = Vector2(sin(_t * 0.8) * 0.4, 0.2)
	for sp in _sparks:
		sp[2] -= delta
		sp[1] *= 1.0 - delta * 2.2
		sp[1].y -= 60.0 * delta
		sp[0] += sp[1] * delta
	_sparks = _sparks.filter(func(sp: Array) -> bool: return sp[2] > 0.0)
	var fade := 1.0
	if _end >= 0.0:
		fade = 1.0 - clampf((_t - _end) / OUT, 0.0, 1.0)
		if fade <= 0.0:
			finished.emit()
			queue_free()
			return
	modulate.a = fade
	queue_redraw()


func _center_text(font: Font, s: String, y: float, fs: int, col: Color, spacing := 0.0) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + spacing * (s.length() - 1)
	var x := (size.x - w) * 0.5
	if spacing == 0.0:
		draw_string_outline(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(0, 0, 0, 0.5 * col.a))
		draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		return
	for ch in s:
		draw_string(font, Vector2(x, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + spacing


func _draw() -> void:
	var c := _center()
	# Gece: koyu degrade arka plan
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.025, 0.045))
	var glow := clampf((_t - IGNITE) / 0.8, 0.0, 1.0)
	for i in 10:
		var r := lerpf(60.0, size.x * 0.95, i / 9.0)
		draw_circle(c, r, Color(1.0, 0.45, 0.12, 0.045 * glow * (1.0 - i / 10.0)))
	# Stüdyo adı
	var sa := clampf((_t - 0.1) / 0.3, 0.0, 1.0) * clampf((1.15 - _t) / 0.3, 0.0, 1.0)
	if sa > 0.0:
		_center_text(Font600, "KAHRAMAN GAMES", size.y * 0.47, 30, Color(1.0, 0.9, 0.8, 0.8 * sa), 8.0)
	# Yükselen kıvılcımın başı
	if _t < IGNITE and _t > 0.55:
		var k := clampf((_t - 0.55) / (IGNITE - 0.55), 0.0, 1.0)
		var p := Vector2(c.x + sin(k * 7.0) * 22.0 * (1.0 - k), lerpf(size.y + 40.0, c.y, 1.0 - pow(1.0 - k, 2.0)))
		draw_circle(p, 26.0, Color(1.0, 0.55, 0.15, 0.18))
		draw_circle(p, 12.0, Color(1.0, 0.75, 0.3, 0.6))
		draw_circle(p, 6.0, Color(1.0, 0.97, 0.85))
	for sp in _sparks:
		var a: float = sp[2] / sp[3]
		draw_circle(sp[0], 2.5 + 2.0 * a, Color(1.0, 0.7 + 0.25 * a, 0.3, a))
	# Patlama halkası
	if _burst_done and _t - IGNITE < 0.7:
		var e := (_t - IGNITE) / 0.7
		draw_arc(c, 40.0 + e * 520.0, 0.0, TAU, 64, Color(1.0, 0.85, 0.55, 0.8 * (1.0 - e)), 4.0, true)
	# Başlık
	var ta := clampf((_t - IGNITE - 0.25) / 0.5, 0.0, 1.0)
	if ta > 0.0:
		var ty := size.y * 0.27 + (1.0 - ta) * 30.0
		var shine := 0.5 + 0.5 * sin(_t * 3.0)
		_center_text(FontBold, "ASHBOUND", ty, 104, Color(1.0, 0.78 + 0.08 * shine, 0.45, ta))
		draw_rect(Rect2(size.x * 0.5 - 220.0 * ta, ty + 28.0, 440.0 * ta, 3.0), Color(1.0, 0.75, 0.4, 0.8 * ta))
		var sa2 := clampf((_t - IGNITE - 0.55) / 0.4, 0.0, 1.0)
		_center_text(Font600, tr("SON KIVILCIM"), ty + 84.0, 30, Color(1.0, 0.88, 0.72, 0.85 * sa2), 10.0)
