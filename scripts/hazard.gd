extends Node2D

const CrashlogScript := preload("res://scripts/crashlog.gd")
## Sağdan gelen engel bölgeleri: yağmur, rüzgâr, soğuk hava akımı.

enum Kind { RAIN, WIND, COLD }

var kind: Kind = Kind.RAIN
## RAIN/WIND için bölge genişliği
var width: float = 360.0
## WIND için itme yönü ve gücü (px/s²)
var dir: Vector2 = Vector2.UP
var strength: float = 1000.0
## COLD için yarıçap ve kullanıldı mı
var radius: float = 62.0
var used: bool = false

var top: float = 170.0
var bottom: float = 1170.0
var _t: float = 0.0
var _base_y: float = 0.0
var _seeds := PackedFloat32Array()


func setup_band(k: Kind, w: float, top_y: float, bottom_y: float) -> void:
	kind = k
	width = w
	top = top_y
	bottom = bottom_y
	_seeds.clear()
	for i in 70:
		_seeds.append(randf())


func setup_cold(y: float) -> void:
	kind = Kind.COLD
	_base_y = y
	position.y = y
	_t = randf() * TAU


## Ateş bu bölgenin içinde mi? (global x/y, dünya koordinatı)
func contains(p: Vector2) -> bool:
	if kind == Kind.COLD:
		return not used and p.distance_to(position) < radius + 18.0
	return p.x > position.x and p.x < position.x + width and p.y > top - 40.0 and p.y < bottom


func right_edge() -> float:
	return position.x + (radius if kind == Kind.COLD else width)


func _process(delta: float) -> void:
	_t += delta
	if kind == Kind.COLD:
		position.y = _base_y + sin(_t * 1.4) * 90.0
	queue_redraw()


func _draw() -> void:
	CrashlogScript.mark("çiz engel")
	match kind:
		Kind.RAIN:
			_draw_rain()
		Kind.WIND:
			_draw_wind()
		Kind.COLD:
			_draw_cold()


func _draw_rain() -> void:
	var h := bottom - top
	# Bölgenin kenarları yumuşak: üç şerit
	draw_rect(Rect2(0, top - 40.0, width, h + 40.0), Color(0.3, 0.45, 0.7, 0.07))
	draw_rect(Rect2(14, top - 40.0, width - 28, h + 40.0), Color(0.3, 0.45, 0.7, 0.05))
	var drop := Color(0.6, 0.75, 1.0, 0.45)
	for i in _seeds.size():
		var s := _seeds[i]
		var x := s * width
		var y := top - 40.0 + fmod(s * 997.0 + _t * (900.0 + s * 300.0), h + 40.0)
		draw_line(Vector2(x, y), Vector2(x - 4.0, y + 22.0), drop, 2.0)
	# Zeminde sıçrayan damlalar
	for i in 8:
		var x := fmod(_seeds[i] * width + _t * 40.0, width)
		var r := fmod(_t * 3.0 + _seeds[i] * 5.0, 1.0)
		draw_arc(Vector2(x, bottom + 6.0), 4.0 + r * 12.0, PI, TAU, 10, Color(0.6, 0.75, 1.0, 0.4 * (1.0 - r)), 1.5)


func _draw_wind() -> void:
	var h := bottom - top
	draw_rect(Rect2(0, top - 40.0, width, h + 40.0), Color(0.8, 0.8, 0.85, 0.035))
	var d := dir.normalized()
	var streak := Color(0.85, 0.85, 0.95, 0.22)
	for i in 34:
		var s := _seeds[i]
		var s2 := _seeds[i + 34]
		var travel := fmod(s2 * 1000.0 + _t * 520.0, h + 200.0)
		var p := Vector2(s * width, top + s2 * h)
		p += d * (travel - 100.0) * 0.6
		p.x = fposmod(p.x, width)
		p.y = top + fposmod(p.y - top, h)
		var ln := 30.0 + s * 50.0
		draw_line(p, p + d * ln, streak, 2.0)
	# Yön oku (bölgenin tepesinde)
	var c := Vector2(width * 0.5, top - 10.0)
	draw_line(c - d * 22.0, c + d * 22.0, Color(0.9, 0.9, 1.0, 0.5), 3.0)
	draw_line(c + d * 22.0, c + d * 22.0 - d.rotated(0.6) * 12.0, Color(0.9, 0.9, 1.0, 0.5), 3.0)
	draw_line(c + d * 22.0, c + d * 22.0 - d.rotated(-0.6) * 12.0, Color(0.9, 0.9, 1.0, 0.5), 3.0)


func _draw_cold() -> void:
	if used:
		return
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	for i in 4:
		var r := radius * (1.0 - i * 0.2) + pulse * 4.0
		draw_circle(Vector2.ZERO, r, Color(0.45, 0.7, 1.0, 0.07 + i * 0.03))
	# Dönen buz kristali
	var col := Color(0.8, 0.92, 1.0, 0.8)
	for i in 6:
		var a := _t * 0.8 + TAU * i / 6.0
		var tip := Vector2(cos(a), sin(a)) * radius * 0.55
		draw_line(Vector2.ZERO, tip, col, 2.5)
		draw_line(tip * 0.6, tip * 0.6 + Vector2(cos(a + 0.8), sin(a + 0.8)) * 10.0, col, 2.0)
		draw_line(tip * 0.6, tip * 0.6 + Vector2(cos(a - 0.8), sin(a - 0.8)) * 10.0, col, 2.0)
