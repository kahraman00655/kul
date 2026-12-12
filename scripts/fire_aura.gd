extends Node2D
## Alevin tur içinde büyümesi: her 300 m'de bir kademe (en çok 4). Kademe tur bitince sıfırlanır.
## 1: dönen kıvılcım tacı · 2: alev kanatları · 3: altın hale · 4: mavi-beyaz sıcak çekirdek
## Alevin (fire.gd) çocuğudur, onun arkasında çizilir. Oynanışı değiştirmez, sadece görünüştür.

const STAGE_M := 300.0
const MAX_STAGE := 4

var stage := 0
var _shown := 0.0      # kademe geçişi yumuşak görünsün
var _t := 0.0


func _ready() -> void:
	show_behind_parent = true


## Tur başında ve her karede: koşulan mesafeye göre kademe. Yükseldiyse true döner.
func update_stage(run_m: float) -> bool:
	var s := mini(MAX_STAGE, int(maxf(0.0, run_m) / STAGE_M))
	if s > stage:
		stage = s
		return true
	stage = s
	return false


func reset() -> void:
	stage = 0
	_shown = 0.0


func _process(delta: float) -> void:
	_t += delta
	_shown = move_toward(_shown, float(stage), delta * 1.5)
	queue_redraw()


func _draw() -> void:
	var f := get_parent()
	if f == null or _shown <= 0.01 or f.dead:
		return
	var s: float = f._size()
	if s <= 0.05:
		return
	var heat: float = clampf(f.heat, 0.0, 1.0)
	var a := clampf(heat * 1.4, 0.0, 1.0)
	var sk: Dictionary = f.SKINS[f.skin]
	var outer: Color = sk["outer"]
	var mid: Color = sk["mid"]
	# 3: altın hale (en arkada)
	var k3 := clampf(_shown - 2.0, 0.0, 1.0)
	if k3 > 0.0:
		for i in 4:
			var rr := (60.0 + i * 16.0) * s * (1.0 + 0.05 * sin(_t * 3.0 + i))
			draw_circle(Vector2(0, -8.0 * s), rr, Color(1.0, 0.8, 0.35, 0.05 * k3 * a))
		for i in 8:
			var ang := _t * 0.6 + i * TAU / 8.0
			var p0 := Vector2(0, -8.0 * s) + Vector2.from_angle(ang) * 46.0 * s
			var p1 := Vector2(0, -8.0 * s) + Vector2.from_angle(ang) * (78.0 + 8.0 * sin(_t * 5.0 + i)) * s
			draw_line(p0, p1, Color(1.0, 0.85, 0.45, 0.22 * k3 * a), 3.0 * s, true)
	# 2: alev kanatları, yavaşça çırpar
	var k2 := clampf(_shown - 1.0, 0.0, 1.0)
	if k2 > 0.0:
		var flap := sin(_t * 5.0) * 0.18
		for side in [-1.0, 1.0]:
			_wing(Vector2(side * 14.0 * s, -4.0 * s), side, s * (0.6 + 0.4 * k2), flap, Color(outer, 0.75 * a * k2), Color(mid, 0.6 * a * k2))
	# 1: dönen kıvılcım tacı
	var k1 := clampf(_shown, 0.0, 1.0)
	var n := 5 + stage * 2
	for i in n:
		var ang := _t * 2.2 + i * TAU / n
		var p := Vector2(cos(ang) * 34.0 * s, -54.0 * s + sin(ang) * 9.0 * s)
		var front := sin(ang) > 0.0
		var r := (3.2 if front else 2.2) * s * (1.0 + 0.3 * sin(_t * 9.0 + i))
		draw_circle(p, r * 2.2, Color(1.0, 0.7, 0.3, 0.18 * k1 * a))
		draw_circle(p, r, Color(1.0, 0.95, 0.7, (0.95 if front else 0.55) * k1 * a))
	# 4: mavi-beyaz sıcak çekirdek (alevin önünde görünmesi için parlak ve küçük)
	var k4 := clampf(_shown - 3.0, 0.0, 1.0)
	if k4 > 0.0:
		var pulse := 0.6 + 0.4 * sin(_t * 6.0)
		draw_circle(Vector2(0, 14.0 * s), 30.0 * s, Color(0.55, 0.8, 1.0, 0.16 * k4 * a * pulse))
		draw_circle(Vector2(0, 14.0 * s), 16.0 * s, Color(0.75, 0.9, 1.0, 0.3 * k4 * a))


func _wing(root: Vector2, side: float, s: float, flap: float, col: Color, inner: Color) -> void:
	var pts := PackedVector2Array()
	var tips := [Vector2(58, -46), Vector2(70, -18), Vector2(62, 6), Vector2(42, 18)]
	pts.append(root)
	for i in tips.size():
		var tp: Vector2 = tips[i]
		var p := tp.rotated(-flap * (1.0 + i * 0.2)) * s
		pts.append(root + Vector2(p.x * side, p.y))
		if i < tips.size() - 1:
			var nx: Vector2 = tips[i + 1]
			var mp := ((tp + nx) * 0.5 * 0.72).rotated(-flap) * s
			pts.append(root + Vector2(mp.x * side, mp.y))
	pts.append(root + Vector2(0, 14.0 * s))
	draw_colored_polygon(pts, col)
	var in_pts := PackedVector2Array()
	for p in pts:
		in_pts.append(root + (p - root) * 0.6)
	draw_colored_polygon(in_pts, inner)
