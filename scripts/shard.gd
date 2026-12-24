extends Node2D
## Anı parçası: parlayan, dönen bir kristal. Toplayınca yeni alev görünümü açılır.

var memory_index := 0
var color := Color(1.0, 0.8, 0.3)
var _t := 0.0
var _base_y := 0.0
const FxTex := preload("res://scripts/fx_tex.gd")


func setup(idx: int, y: float, col: Color) -> void:
	memory_index = idx
	color = col
	_base_y = y
	position.y = y


func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t * 2.0) * 18.0
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	var e := PackedVector2Array()
	FxTex.glow(self, Vector2.ZERO, 86.0 + pulse * 8.0, Color(color, 0.32))
	FxTex.glow(self, Vector2.ZERO, 40.0, Color(color.lightened(0.4), 0.35 + 0.15 * pulse))
	# Arkada dönen ince ışık hüzmeleri
	for i in 6:
		var a := _t * 0.5 + TAU * i / 6.0
		var d := Vector2.from_angle(a)
		draw_primitive(PackedVector2Array([d * 18.0 + d.orthogonal() * 5.0, d * (58.0 + 8.0 * pulse), d * 18.0 - d.orthogonal() * 5.0]),
			PackedColorArray([Color(color.lightened(0.5), 0.35), Color(color, 0.0), Color(color.lightened(0.5), 0.35)]), e)
	# Kristal: dönen sekizgen taş; yüzeyleri ışığa göre (sol açık, sağ koyu), tepe ve dip sivri
	var s := 1.0 + pulse * 0.08
	var spin := cos(_t * 1.6)
	var w := 18.0 * s * absf(spin) + 4.0
	var top := Vector2(0, -32 * s)
	var bot := Vector2(0, 32 * s)
	var l := Vector2(-w, -4)
	var r := Vector2(w, -4)
	var m := Vector2(w * 0.35 * signf(spin + 0.001), -8)
	var lit := color.lightened(0.45)
	var mid := color
	var dark := color.darkened(0.4)
	draw_primitive(PackedVector2Array([top, l, m]), PackedColorArray([lit.lightened(0.3), lit, lit]), e)
	draw_primitive(PackedVector2Array([top, m, r]), PackedColorArray([mid.lightened(0.2), mid, mid.darkened(0.1)]), e)
	draw_primitive(PackedVector2Array([l, bot, m]), PackedColorArray([mid, dark.darkened(0.2), mid.darkened(0.05)]), e)
	draw_primitive(PackedVector2Array([m, bot, r]), PackedColorArray([dark.lightened(0.1), dark.darkened(0.3), dark]), e)
	draw_polyline(PackedVector2Array([top, r, bot, l, top]), Color(1, 1, 1, 0.75), 1.6, true)
	draw_line(l, r, Color(1, 1, 1, 0.45), 1.2, true)
	draw_line(top, m, Color(1, 1, 1, 0.5), 1.0, true)
	# İçteki ışık özü ve yansıma
	FxTex.glow(self, Vector2(0, -2), 14.0, Color(1, 1, 1, 0.55 + 0.3 * pulse))
	draw_line(top + Vector2(-2, 8), l + Vector2(4, 0), Color(1, 1, 1, 0.8), 1.8, true)
	# Yörüngedeki parıltılar: yanıp sönen yıldızlar
	for i in 4:
		var a := _t * 1.2 + TAU * i / 4.0
		var p := Vector2(cos(a), sin(a)) * 46.0
		var tw := 0.5 + 0.5 * sin(_t * 5.0 + i * 1.7)
		var L := 3.0 + 5.0 * tw
		draw_primitive(PackedVector2Array([p + Vector2(-L, 0), p + Vector2(0, -1.2), p + Vector2(L, 0), p + Vector2(0, 1.2)]), PackedColorArray([Color(1, 1, 1, 0.5 + 0.5 * tw)]), e)
		draw_primitive(PackedVector2Array([p + Vector2(0, -L), p + Vector2(1.2, 0), p + Vector2(0, L), p + Vector2(-1.2, 0)]), PackedColorArray([Color(1, 1, 1, 0.5 + 0.5 * tw)]), e)
