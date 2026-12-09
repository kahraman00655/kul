extends Node2D

const CrashlogScript := preload("res://scripts/crashlog.gd")
## İlk turun ilk saniyelerinde: ekranın altında atan bir dokunma halkası ve aleve uzanan ok.

var target := Vector2.ZERO
var view := Vector2(720, 1280)
var holding := false
var phase := 0   # 0: dokun, 1: basılı tut
var _t := 0.0
var _font: Font


func _ready() -> void:
	_font = preload("res://fonts/Outfit_600SemiBold.ttf")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	CrashlogScript.mark("çiz rehber ok")
	var c := Vector2(view.x * 0.5, view.y - 260.0)
	var pulse := fmod(_t * 1.4, 1.0)
	var col := Color(1.0, 0.85, 0.6)
	# atan halka (dokunma işareti)
	draw_circle(c, 34.0, Color(col, 0.18 if not holding else 0.4))
	draw_arc(c, 34.0 + pulse * 40.0, 0.0, TAU, 40, Color(col, 0.8 * (1.0 - pulse)), 3.0)
	draw_circle(c, 12.0, Color(col, 0.9))
	# aleve doğru kesik çizgili ok
	var dir := (target - c)
	var ln := dir.length()
	if ln > 120.0:
		dir /= ln
		var start := c + dir * 60.0
		var end := target - dir * 70.0
		var seg := 18.0
		var d := 0.0
		var total := start.distance_to(end)
		var off := fmod(_t * 40.0, seg * 2.0)
		while d < total:
			var a := start + dir * minf(total, d + off)
			var b := start + dir * minf(total, d + off + seg)
			draw_line(a, b, Color(col, 0.55), 3.0)
			d += seg * 2.0
		draw_line(end, end - dir.rotated(0.5) * 16.0, Color(col, 0.8), 3.0)
		draw_line(end, end - dir.rotated(-0.5) * 16.0, Color(col, 0.8), 3.0)
	var txt := "Dokun: alevi yukarı it" if phase == 0 else "Basılı tut: daha güçlü yüksel"
	draw_string(_font, Vector2(0, c.y + 80.0), txt, HORIZONTAL_ALIGNMENT_CENTER, view.x, 30, Color(col, 0.95))
