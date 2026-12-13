extends Control
## Ana ekran: "Güneş Ocağı'na yolculuk" çubuğu. 7 dünya noktası, en iyi mesafeye kadar dolu.
## Oyuncuya tek, net uzun vadeli hedef gösterir.

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const COLS := [Color(1.0, 0.72, 0.35), Color(1.0, 0.55, 0.3), Color(1.0, 0.82, 0.4), Color(0.6, 0.95, 0.5), Color(0.65, 0.85, 1.0), Color(0.8, 0.65, 1.0), Color(1.0, 0.95, 0.75)]

var best_m := 0
var final_m := 2400.0
var done := false
var title := ""
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var x0 := 70.0
	var x1 := w - 70.0
	var y := 40.0
	var k := clampf(best_m / final_m, 0.0, 1.0)
	var label := title + "  %d%%" % int(round(k * 100.0))
	var lw := FontBold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string_outline(FontBold, Vector2((w - lw) * 0.5, 14), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0, 0, 0, 0.6))
	draw_string(FontBold, Vector2((w - lw) * 0.5, 14), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.9, 0.75, 0.9))
	draw_line(Vector2(x0, y), Vector2(x1, y), Color(0, 0, 0, 0.45), 8.0, true)
	draw_line(Vector2(x0, y), Vector2(x1, y), Color(1, 1, 1, 0.12), 4.0, true)
	var xf := lerpf(x0, x1, k)
	if k > 0.0:
		draw_line(Vector2(x0, y), Vector2(xf, y), Color(1.0, 0.6, 0.2, 0.35), 10.0, true)
		draw_line(Vector2(x0, y), Vector2(xf, y), Color(1.0, 0.78, 0.4), 4.0, true)
	for i in 7:
		var px := lerpf(x0, x1, float(i) / 6.0)
		var reached := best_m >= i * 300.0
		var c: Color = COLS[i]
		draw_circle(Vector2(px, y), 9.0, Color(0, 0, 0, 0.6))
		draw_circle(Vector2(px, y), 7.0, c if reached else Color(c, 0.25))
	# Oyuncunun ulaştığı yer: küçük nabız atan alev
	var pulse := 1.0 + 0.15 * sin(_t * 4.0)
	draw_circle(Vector2(xf, y), 12.0 * pulse, Color(1.0, 0.6, 0.2, 0.3))
	draw_circle(Vector2(xf, y), 5.0, Color(1.0, 0.97, 0.85))
	if done:
		draw_circle(Vector2(x1, y), 14.0 * pulse, Color(1.0, 0.95, 0.7, 0.35))
