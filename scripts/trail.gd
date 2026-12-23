extends Node2D
## Alev izi: alevin arkasında kalan süs. Mağazadan Kor ile alınır, oyunu etkilemez.

const TRAILS := [
	{"id": "none", "name": "İz yok", "price": 0},
	{"id": "ember", "name": "Kor izi", "price": 150, "a": Color(1.0, 0.45, 0.1), "b": Color(1.0, 0.85, 0.3), "style": "line"},
	{"id": "smoke", "name": "Duman", "price": 200, "a": Color(0.55, 0.55, 0.6), "b": Color(0.85, 0.85, 0.9), "style": "puff"},
	{"id": "star", "name": "Yıldız tozu", "price": 350, "a": Color(0.7, 0.85, 1.0), "b": Color(1.0, 1.0, 1.0), "style": "dots"},
	{"id": "aurora", "name": "Kutup ışığı", "price": 600, "a": Color(0.2, 1.0, 0.6), "b": Color(0.6, 0.4, 1.0), "style": "line"},
	{"id": "starpath", "name": "Yıldız yolu", "price": 0, "stars": 18, "a": Color(1.0, 0.85, 0.35), "b": Color(1.0, 1.0, 0.85), "style": "dots"},
]
const MAX_PTS := 34

var kind := 0
var gold := false   # Alev Koşusu: seçili izin yerine kalın altın iz
var pts: PackedVector2Array = PackedVector2Array()
var _t := 0.0
var _acc := 0.0


func reset() -> void:
	pts.clear()
	# Eski turun izi menüde ekranda kalmasın
	queue_redraw()


func shift(dx: float) -> void:
	for i in pts.size():
		pts[i].x -= dx


func feed(delta: float, p: Vector2) -> void:
	_t += delta
	_acc += delta
	if kind == 0 and not gold:
		if not pts.is_empty():
			pts.clear()
			queue_redraw()
		return
	if _acc >= 1.0 / 30.0:
		_acc = 0.0
		pts.append(p)
		if pts.size() > MAX_PTS:
			pts.remove_at(0)
	queue_redraw()


func _draw() -> void:
	if gold and pts.size() >= 2:
		var n0 := pts.size()
		for i in range(1, n0):
			var k := float(i) / float(n0)
			var col := Color(1.0, 0.72, 0.2).lerp(Color(1.0, 0.95, 0.6), 0.5 + 0.5 * sin(_t * 9.0 + i * 0.5))
			col.a = k * 0.75
			draw_line(pts[i - 1], pts[i], col, 4.0 + 18.0 * k, true)
		return
	if kind <= 0 or kind >= TRAILS.size() or pts.size() < 2:
		return
	var tr_def: Dictionary = TRAILS[kind]
	var ca: Color = tr_def["a"]
	var cb: Color = tr_def["b"]
	var n := pts.size()
	match str(tr_def["style"]):
		"line":
			for i in range(1, n):
				var k := float(i) / float(n)
				var col := ca.lerp(cb, 0.5 + 0.5 * sin(_t * 3.0 + i * 0.35))
				col.a = k * 0.55
				draw_line(pts[i - 1] + Vector2(0, 14), pts[i] + Vector2(0, 14), col, 3.0 + 9.0 * k, true)
		"puff":
			for i in range(0, n, 2):
				var k := float(i) / float(n)
				var col := ca.lerp(cb, k)
				col.a = k * 0.28
				draw_circle(pts[i] + Vector2(0, 10 - (1.0 - k) * 30.0), 6.0 + (1.0 - k) * 16.0, col)
		"dots":
			for i in n:
				var k := float(i) / float(n)
				var tw := 0.5 + 0.5 * sin(_t * 9.0 + i * 1.7)
				var col := ca.lerp(cb, tw)
				col.a = k * (0.4 + 0.6 * tw)
				var off := Vector2(sin(i * 2.3) * 10.0, cos(i * 1.9) * 10.0 + 12.0)
				draw_circle(pts[i] + off, 1.5 + 2.5 * k * tw, col)
