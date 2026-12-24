extends Node2D
const FxTex := preload("res://scripts/fx_tex.gd")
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
	var a := near * flick * (0.6 + 0.4 * heat) * (1.0 + danger)
	# Yumuşak kenarlı tek ışık lekesi (eskiden 5 sert halka): dış hale + sıcak çekirdek
	draw_texture_rect(FxTex.halo(), Rect2(c.x - w * 1.2, c.y - w * 0.22, w * 2.4, w * 0.44), false, Color(col, 0.22 * a))
	draw_texture_rect(FxTex.halo(), Rect2(c.x - w * 0.5, c.y - w * 0.08, w, w * 0.16), false, Color(col.lerp(Color(1.0, 0.85, 0.5), 0.4), 0.3 * a))
