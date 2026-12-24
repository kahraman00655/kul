extends Control
## Bölümün 3 yıldız hedefi: kısa satırlar, başında yıldız simgesi (yazı tipinde ★ yok, çokgen çizilir).
## rows: [{"text": String, "on": bool (yıldız dolu), "hi": bool (sıradaki hedef satırı: ok + parlak)}]
## Bölüm başında (2 sn), sönüş ekranında ve bölüm sonu şeridinde kullanılır.

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")
const StarRow := preload("res://scripts/star_row.gd")
const ROW_H := 34.0
const HI_H := 42.0

var rows: Array = []
var fs := 23


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_rows(r: Array) -> void:
	rows = r
	custom_minimum_size = Vector2(0.0, total_h())
	queue_redraw()


func total_h() -> float:
	var h := 0.0
	for r: Dictionary in rows:
		h += HI_H if bool(r.get("hi", false)) else ROW_H
	return h


## Tek bir hedef simgesi: dolu altın yıldız ya da soluk çerçeve
static func draw_goal_star(ci: CanvasItem, c: Vector2, r: float, on: bool, a: float) -> void:
	var pts: PackedVector2Array = StarRow.star_points(c, r)
	var ol := pts.duplicate()
	ol.append(pts[0])
	if on:
		ci.draw_colored_polygon(pts, Color(1.0, 0.8, 0.28, a))
		ci.draw_polyline(ol, Color(0.55, 0.3, 0.05, a), 1.5, true)
	else:
		ci.draw_colored_polygon(pts, Color(0, 0, 0, 0.3 * a))
		ci.draw_polyline(ol, Color(1.0, 0.85, 0.6, 0.6 * a), 1.5, true)


func _draw() -> void:
	var y := 0.0
	var a := 1.0
	for r: Dictionary in rows:
		var hi := bool(r.get("hi", false))
		var h := HI_H if hi else ROW_H
		var txt := str(r.get("text", ""))
		var f: Font = FontBold if hi else Font600
		var s := fs + (3 if hi else 0)
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		var icon_w := 30.0
		var x0 := (size.x - (icon_w + tw)) * 0.5
		var cy := y + h * 0.5
		if hi:
			# Sıradaki hedef: küçük parlak ok
			var p := Vector2(x0 + 8.0, cy)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -9), p + Vector2(9, 0), p + Vector2(-7, 9)]), Color(1.0, 0.82, 0.35, a))
		else:
			draw_goal_star(self, Vector2(x0 + 10.0, cy), 11.0, bool(r.get("on", false)), a)
		var bp := Vector2(x0 + icon_w, cy + s * 0.36)
		var col := Color(1.0, 0.84, 0.42) if hi else (Color(0.8, 1.0, 0.65) if bool(r.get("on", false)) else Color(1.0, 0.92, 0.8, 0.85))
		draw_string_outline(f, bp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 6, Color(0.05, 0.03, 0.03, 0.85))
		draw_string(f, bp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
		y += h
