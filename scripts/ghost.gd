extends Node2D
## Hayalet alev: en iyi turun yolu. Yarı saydam bir alev olarak oyuncuyla yarışır.

const PATH := "user://ghost.dat"
const SAMPLE := 0.1   # saniyede 10 örnek

## Kayıtlı en iyi tur: her örnek Vector2(metre, y)
var best: PackedVector2Array = PackedVector2Array()
## Şu anki turun kaydı
var rec: PackedVector2Array = PackedVector2Array()
var _rec_t := 0.0
var _t := 0.0
var _gone := 0.0   # hayaletin turu bitti: yavaşça söner
var _font: Font = preload("res://fonts/Outfit_600SemiBold.ttf")
## Etiket ve renk: arkadaş hayaleti için değişir
var label := "Rekorun"
var tint := Color(0.75, 0.88, 1.0)


func load_best() -> void:
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var v: Variant = f.get_var()
			if v is PackedVector2Array:
				best = v
			f.close()


func save_best() -> void:
	best = rec.duplicate()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_var(best)
		f.close()


func begin() -> void:
	rec = PackedVector2Array()
	_rec_t = 0.0
	_t = 0.0
	_gone = 0.0
	visible = best.size() > 20


## Oyuncunun durumunu kaydeder ve hayaleti konumlar
func step(delta: float, meters: float, fire_y: float, home_x: float, px_per_m: float) -> void:
	_t += delta
	_rec_t += delta
	if _rec_t >= SAMPLE:
		_rec_t -= SAMPLE
		rec.append(Vector2(meters, fire_y))
	if not visible:
		return
	var f := _t / SAMPLE
	var i := int(f)
	if i >= best.size() - 1:
		# Hayaletin turu burada bitmişti
		_gone = minf(1.0, _gone + delta)
		var last := best[best.size() - 1]
		position = Vector2(home_x + (last.x - meters) * px_per_m, last.y)
	else:
		var a := best[i]
		var b := best[i + 1]
		var p := a.lerp(b, f - i)
		position = Vector2(home_x + (p.x - meters) * px_per_m, p.y)
	queue_redraw()


func _draw() -> void:
	var a := 0.45 * (1.0 - _gone)
	if a <= 0.01 or position.x < -60.0 or position.x > 2000.0:
		return
	var sway := sin(_t * 8.0) * 0.2
	for L in 2:
		var w := 20.0 - L * 9.0
		var h := 34.0 - L * 14.0
		var pts := PackedVector2Array()
		for i in 20:
			var t := TAU * float(i) / 20.0
			var y := -h * cos(t)
			var k := (h - y) / (2.0 * h)
			pts.append(Vector2(w * sin(t) * sin(t * 0.5) + sway * w * k * k, y + L * 10.0))
		draw_colored_polygon(pts, Color(tint.r, tint.g, tint.b, a * (0.7 + L * 0.3)))
	draw_string(_font, Vector2(-80, -48), tr(label), HORIZONTAL_ALIGNMENT_CENTER, 160, 18, Color(tint.lightened(0.2), a + 0.3))
