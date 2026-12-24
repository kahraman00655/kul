extends Node2D

const Tris := preload("res://scripts/tris2d.gd")
var _tr := Tris.new()
## Atılma ve dalışta alevin arkasında kalan solan iz görüntüleri (alev siluetleri)

const LIFE := 0.28

var _items: Array = []    # [pos, age, size, color]
var _spawn := 0.0


## Her karede çağrılır: etkin ise kısa aralıklarla yeni bir iz bırakır
func feed(delta: float, active: bool, pos: Vector2, size: float, col: Color) -> void:
	_spawn -= delta
	if active and _spawn <= 0.0:
		_spawn = 0.03
		_items.append([pos, 0.0, size, col])


## Dünya kaydıkça izler de sola kayar
func scroll(dx: float) -> void:
	for it in _items:
		it[0].x -= dx


func clear() -> void:
	_items.clear()
	queue_redraw()


func _process(delta: float) -> void:
	for it in _items:
		it[1] += delta
	_items = _items.filter(func(it: Array) -> bool: return it[1] < LIFE)
	queue_redraw()


## Hepsi tek üçgen dizisinde (dokusuz şekiller; çizim sırası aynı)
func _draw() -> void:
	_draw_shapes()
	_tr.emit(self)


func _draw_shapes() -> void:
	for it in _items:
		var k: float = 1.0 - it[1] / LIFE
		var p: Vector2 = it[0]
		var s: float = it[2] * (0.8 + 0.2 * k)
		var col: Color = it[3]
		var pts := PackedVector2Array()
		for i in 16:
			var a := TAU * i / 16.0
			# Damla biçimi: altta yuvarlak, üstte sivri
			var r := 26.0 * s
			var x := sin(a) * r * 0.8
			var y := -cos(a) * r
			if y < 0.0:
				y *= 1.0 + 0.9 * absf(cos(a))
				x *= 0.75
			pts.append(p + Vector2(x, y + 6.0 * s))
		_tr.colored_polygon(pts, Color(col, 0.55 * k))
		_tr.circle(p + Vector2(0, 4.0 * s), 9.0 * s, Color(1.0, 0.95, 0.75, 0.3 * k))
