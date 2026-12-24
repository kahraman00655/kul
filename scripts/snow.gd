extends Node2D
## Yılbaşı etkinliği: ekranın önünde yavaşça yağan kar

var view := Vector2(720, 1280)
var _flakes: Array = []
var count := 70   # grafik kalitesine göre (main._apply_settings)


func _ready() -> void:
	z_index = 5
	for i in 70:
		_flakes.append(_new_flake(true))


func _new_flake(anywhere: bool) -> Dictionary:
	return {"p": Vector2(randf() * view.x, randf() * view.y if anywhere else -10.0),
		"v": randf_range(40.0, 110.0), "r": randf_range(1.5, 4.0), "ph": randf() * TAU}


func _process(delta: float) -> void:
	while _flakes.size() < count:
		_flakes.append(_new_flake(true))
	if _flakes.size() > count:
		_flakes.resize(count)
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


## Tüm taneler tek üçgen dizisinde (eskiden tane başına bir çizim çağrısı): görünüm aynı
const SEG := 12
var _unit := PackedVector2Array()
var _idx := PackedInt32Array()
var _cols := PackedColorArray()


func _build_mesh() -> void:
	_unit = PackedVector2Array([Vector2.ZERO])
	for i in SEG:
		_unit.append(Vector2.from_angle(TAU * i / SEG))
	var n := _flakes.size()
	_idx.resize(0)
	for k in n:
		var b := k * (SEG + 1)
		for i in SEG:
			_idx.append_array([b, b + 1 + i, b + 1 + (i + 1) % SEG])
	_cols.resize(n * (SEG + 1))
	_cols.fill(Color(1, 1, 1, 0.55))


func _draw() -> void:
	if _cols.size() != _flakes.size() * (SEG + 1):
		_build_mesh()
	var pts := PackedVector2Array()
	for f: Dictionary in _flakes:
		var r := float(f["r"])
		pts.append_array(Transform2D(0.0, Vector2(r, r), 0.0, f["p"]) * _unit)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, pts, _cols)
