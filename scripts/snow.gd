extends Node2D
## Yılbaşı etkinliği: ekranın önünde yavaşça yağan kar

var view := Vector2(720, 1280)
var _flakes: Array = []


func _ready() -> void:
	z_index = 5
	for i in 70:
		_flakes.append(_new_flake(true))


func _new_flake(anywhere: bool) -> Dictionary:
	return {"p": Vector2(randf() * view.x, randf() * view.y if anywhere else -10.0),
		"v": randf_range(40.0, 110.0), "r": randf_range(1.5, 4.0), "ph": randf() * TAU}


func _process(delta: float) -> void:
	for f: Dictionary in _flakes:
		f["ph"] = float(f["ph"]) + delta * 1.5
		var p: Vector2 = f["p"]
		p.y += float(f["v"]) * delta
		p.x += sin(float(f["ph"])) * 20.0 * delta - 30.0 * delta
		if p.y > view.y + 10.0 or p.x < -10.0:
			var n := _new_flake(false)
			p = n["p"]
			p.x = randf() * (view.x + 200.0)
		f["p"] = p
	queue_redraw()


func _draw() -> void:
	for f: Dictionary in _flakes:
		draw_circle(f["p"], float(f["r"]), Color(1, 1, 1, 0.55))
