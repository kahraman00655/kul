extends Node2D
## Şerit koşusunda üç şeridin yolu: soluk, kayan kor çizgileri. Alevin bulunduğu şerit biraz parlar.

var ys: Array[float] = []
var active := 1
var width := 720.0
var _off := 0.0


func scroll(dx: float) -> void:
	_off = fmod(_off + dx, 60.0)
	queue_redraw()


func _draw() -> void:
	for i in ys.size():
		var y: float = ys[i] + 46.0
		var on := i == active
		var col := Color(1.0, 0.62, 0.28, 0.32 if on else 0.12)
		var x := -_off
		while x < width:
			draw_line(Vector2(x, y), Vector2(x + 30.0, y), col, 3.0 if on else 2.0, true)
			x += 60.0
