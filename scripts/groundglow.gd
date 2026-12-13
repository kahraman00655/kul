extends Node2D
## Zeminde ateşin ışığı: alev alçaldıkça zemindeki turuncu leke büyür ve parlar,
## zemine çok yaklaşınca kızıla döner. Hem atmosfer hem de "çok alçaldın" uyarısı.

var fire_pos := Vector2.ZERO
var ground_y := 1100.0
var heat := 1.0
var active := false
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var gap := ground_y - fire_pos.y
	var near := clampf(1.0 - (gap - 30.0) / 420.0, 0.0, 1.0)
	if near <= 0.0:
		return
	var danger := clampf(1.0 - (gap - 30.0) / 130.0, 0.0, 1.0)
	var col := Color(1.0, 0.55, 0.18).lerp(Color(1.0, 0.25, 0.12), danger)
	var flick := 0.9 + 0.1 * sin(_t * 13.0) * sin(_t * 7.3)
	var w := lerpf(60.0, 190.0, near) * (0.6 + 0.4 * heat)
	var c := Vector2(fire_pos.x, ground_y + 4.0)
	for i in 5:
		var k := float(i) / 5.0
		var rw := w * (1.0 - k * 0.7)
		var pts := PackedVector2Array()
		for j in 24:
			var a := TAU * j / 24.0
			pts.append(c + Vector2(cos(a) * rw, sin(a) * rw * 0.16))
		draw_colored_polygon(pts, Color(col, 0.07 * near * flick * (0.6 + 0.4 * heat) * (1.0 + danger)))
