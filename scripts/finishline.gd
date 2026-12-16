extends Node2D
## Bölüm sonu kapısı: gökten yere inen sıcak ışık sütunu ve ortasında güneş halkası.
## main.gd konumunu her karede bölümün kalan mesafesine göre ayarlar; oyuncu içinden geçince bölüm biter.

var top := 150.0
var bottom := 1170.0
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var h := bottom - top
	# Işık sütunu: kenarlara doğru sönen, katman katman
	for i in 5:
		var w := 22.0 + i * 26.0
		var a := 0.16 - i * 0.028
		draw_rect(Rect2(-w * 0.5, top, w, h), Color(1.0, 0.78, 0.4, a))
	draw_rect(Rect2(-3, top, 6, h), Color(1.0, 0.95, 0.8, 0.7))
	# Yükselen ışık zerreleri
	for k in 14:
		var y := bottom - fposmod(_t * 160.0 + k * 83.0, h)
		var x := sin(_t * 2.0 + k * 1.7) * 26.0
		draw_circle(Vector2(x, y), 2.5, Color(1.0, 0.9, 0.6, 0.75))
	# Ortada dönen güneş halkası
	var c := Vector2(0, top + h * 0.42)
	var r := 62.0 + sin(_t * 3.0) * 4.0
	draw_arc(c, r, 0.0, TAU, 48, Color(1.0, 0.85, 0.45, 0.9), 5.0, true)
	draw_arc(c, r + 12.0, 0.0, TAU, 48, Color(1.0, 0.7, 0.3, 0.3), 3.0, true)
	for i in 12:
		var ang := _t * 0.8 + TAU * i / 12.0
		var d := Vector2(cos(ang), sin(ang))
		draw_line(c + d * (r + 18.0), c + d * (r + 34.0), Color(1.0, 0.85, 0.45, 0.7), 3.0, true)
