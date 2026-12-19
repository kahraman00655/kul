extends Control
## Güneş parçası defteri: bölüm sayısı kadar (49) ışınlı bir güneş. Her ışın bir bölüm; o bölümde toplanan
## parça sayısı kadar parlar (0..3). Ortadaki disk toplam parçayla dolar.

const LevelsRef := preload("res://scripts/levels.gd")

var shards: Array = []     # bölüm başına bir eleman, 0..3
var total := 0
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var R := minf(size.x, size.y) * 0.46
	var core := R * 0.42
	var k := clampf(float(total) / maxf(1.0, shards.size() * 3.0), 0.0, 1.0)
	# Arka hale: toplanan parçayla büyür
	for i in 6:
		draw_circle(c, core + i * 14.0 + k * 30.0, Color(1.0, 0.6, 0.2, 0.03 + 0.05 * k))
	# Işınlar: her biri bir bölüm
	var n := shards.size()
	for i in n:
		var a := -PI * 0.5 + TAU * i / float(n) + _t * 0.05
		var d := Vector2(cos(a), sin(a))
		var side := Vector2(-d.y, d.x)
		var v := int(shards[i])
		var len := core + 10.0 + (R - core - 10.0) * (0.45 + 0.55 * float(v) / 3.0)
		var w := 7.0
		var base := c + d * (core + 4.0)
		var tip := c + d * len
		var col := Color(0.35, 0.3, 0.32, 0.55)
		if v > 0:
			col = Color(1.0, 0.55 + 0.12 * v, 0.2 + 0.1 * v, 0.6 + 0.13 * v)
		draw_colored_polygon(PackedVector2Array([base + side * w, tip, base - side * w]), col)
		# Dünya ayracı: her dünyanın ilk ışınında ince boşluk çizgisi
		if i % LevelsRef.PER_WORLD == 0:
			draw_line(c + d * (core + 2.0), c + d * (core + 12.0), Color(0, 0, 0, 0.5), 2.0)
	# Disk: altından sıcak renge
	draw_circle(c, core, Color(0.18, 0.12, 0.12))
	var fill := Color(1.0, 0.72, 0.3).lerp(Color(1.0, 0.95, 0.75), k)
	draw_circle(c, core * (0.25 + 0.75 * k), Color(fill, 0.95))
	draw_arc(c, core, 0.0, TAU, 48, Color(1.0, 0.8, 0.45, 0.9), 3.0, true)
	var f := get_theme_default_font()
	var txt := "%d/%d" % [total, shards.size() * 3]
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_string_outline(f, c + Vector2(-tw * 0.5, 11), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0.1, 0.05, 0.03))
	draw_string(f, c + Vector2(-tw * 0.5, 11), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 1, 1))
