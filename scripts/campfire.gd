extends Node2D
## Kamp ateşi: yerde duran büyük ateş. Üstünden alçaktan geçen alev tamamen ısınır.
## Ama yere değmek söndürür: risk ve ödül.

var used := false
var _t := 0.0
var _glow := 1.0


func _process(delta: float) -> void:
	_t += delta
	if used:
		_glow = maxf(0.25, _glow - delta * 0.8)
	queue_redraw()


func _draw() -> void:
	var g := _glow
	# Işık halesi
	for i in 5:
		draw_circle(Vector2(0, -50), 150.0 - i * 24.0, Color(1.0, 0.5, 0.15, 0.05 * g))
	# Isınma bölgesini gösteren hafif sütun
	if not used:
		var a := 0.06 + 0.04 * sin(_t * 4.0)
		draw_rect(Rect2(-90, -260, 180, 260), Color(1.0, 0.6, 0.2, a))
		for k in 3:
			var y := -fposmod(_t * 120.0 + k * 85.0, 255.0)
			draw_line(Vector2(-40 + k * 40, y), Vector2(-40 + k * 40, y - 22.0), Color(1.0, 0.8, 0.4, 0.35), 3.0)
	# Taş halka ve kütükler
	var stone := Color(0.25, 0.22, 0.21)
	for i in 7:
		draw_circle(Vector2(-60 + i * 20, 4), 11.0, stone)
	draw_line(Vector2(-50, -6), Vector2(40, -22), Color(0.4, 0.24, 0.12), 14.0)
	draw_line(Vector2(-40, -22), Vector2(50, -6), Color(0.45, 0.27, 0.14), 14.0)
	# Alevler
	var cols := [Color(1.0, 0.35, 0.08, 0.9 * g), Color(1.0, 0.65, 0.18, 0.95 * g), Color(1.0, 0.95, 0.75, g)]
	var hs := [95.0, 65.0, 38.0]
	var ws := [44.0, 30.0, 16.0]
	for L in 3:
		var pts := PackedVector2Array()
		var h: float = hs[L] * (0.4 + 0.6 * g) * (1.0 + 0.08 * sin(_t * 11.0 + L))
		var w: float = ws[L]
		for i in 20:
			var t := TAU * float(i) / 20.0
			var x := w * sin(t) * sin(t * 0.5)
			var y := -h * cos(t)
			var k := (h - y) / (2.0 * h)
			x += sin(_t * 7.0 + L) * 8.0 * k * k
			pts.append(Vector2(x, y - h - 10.0))
		draw_colored_polygon(pts, cols[L])
