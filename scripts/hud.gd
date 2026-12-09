extends Control

const CrashlogScript := preload("res://scripts/crashlog.gd")
## Üstteki sıcaklık çubuğu. Yazılar main.gd'deki Label'larda.

var temp: float = 100.0
var flash: float = 0.0
var top_inset: float = 0.0
var max_temp: float = 100.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 2.5)
	queue_redraw()


func _draw() -> void:
	CrashlogScript.mark("çiz hud")
	var w := size.x - 80.0
	var r := Rect2(40, 44 + top_inset, w, 18)
	draw_rect(r, Color(1, 1, 1, 0.08))
	var f := clampf(temp / max_temp, 0.0, 1.0)
	var col := Color(0.35, 0.55, 1.0).lerp(Color(1.0, 0.45, 0.1), f)
	if f > 0.7:
		col = col.lerp(Color(1.0, 0.85, 0.4), (f - 0.7) / 0.3)
	# Düşük sıcaklıkta yanıp sönen uyarı
	if f < 0.25:
		col.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.012))
	draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), col)
	if flash > 0.0:
		draw_rect(r.grow(3.0), Color(1, 1, 1, flash * 0.6), false, 2.0)
