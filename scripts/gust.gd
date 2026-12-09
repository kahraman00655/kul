extends Node2D
## Ekran boyu rüzgâr çizgileri: esinti sırasında görünür, yönü gösterir.

var view: Vector2 = Vector2(720, 1280)
var strength: float = 0.0   # 0..1
var dir: float = 1.0        # 1 = aşağı, -1 = yukarı
var _streaks: Array[Vector3] = []   # x, y, uzunluk
var _t: float = 0.0


func _ready() -> void:
	for i in 34:
		_streaks.append(Vector3(randf() * view.x, randf() * view.y, randf_range(50.0, 140.0)))


func _process(delta: float) -> void:
	_t += delta
	if strength <= 0.01:
		visible = false
		return
	visible = true
	var v := Vector2(-520.0, 680.0 * dir) * (0.4 + strength)
	for i in _streaks.size():
		var s := _streaks[i]
		s.x += v.x * delta
		s.y += v.y * delta
		if s.x < -150.0 or s.y > view.y + 150.0 or s.y < -150.0:
			s.x = randf_range(view.x * 0.2, view.x + 150.0)
			s.y = randf() * view.y if randf() < 0.5 else (-100.0 if dir > 0.0 else view.y + 100.0)
		_streaks[i] = s
	queue_redraw()


func _draw() -> void:
	var d := Vector2(-0.6, 0.8 * dir).normalized()
	for s in _streaks:
		var p := Vector2(s.x, s.y)
		draw_line(p, p + d * s.z * (0.5 + strength), Color(0.85, 0.9, 1.0, 0.22 * strength), 2.0)
