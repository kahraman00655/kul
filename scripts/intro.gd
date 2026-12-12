extends Control
## İlk açılış sahnesi (yaklaşık 5 sn, dokununca geçilir):
## yağmurlu gece, yaşlı meşe, yıldırım, meşe tutuşur, bir kıvılcım kopup ortaya süzülür.
## Finaldeki hikâyenin başı: "son kıvılcım" buradan doğar.

signal finished

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const DUR := 5.2

var sfx: Node = null
var _t := 0.0
var _done := false
var _flash := 0.0
var _bolt: PackedVector2Array = []
var _rain: Array = []
var _sparks: Array = []   # [pos, vel, life]
var _struck := false
var _spark_sfx := false
var _line1 := ""
var _line2 := ""
var _skip := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line1 = tr("Bir gece, yaşlı meşeye yıldırım düştü...")
	_line2 = tr("...ve son kıvılcım doğdu.")
	_skip = tr("Geçmek için dokun")
	for i in 90:
		_rain.append(Vector2(randf() * 800.0, randf() * 1600.0))


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func() -> void:
		finished.emit()
		queue_free())


func _tree_pos() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.74)


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 2.2)
	for i in _rain.size():
		var p: Vector2 = _rain[i]
		p += Vector2(-120.0, 1300.0) * delta
		if p.y > size.y + 20.0:
			p = Vector2(randf() * (size.x + 200.0), -20.0)
		_rain[i] = p
	if not _struck and _t >= 1.1:
		_struck = true
		_flash = 1.0
		_make_bolt()
		if sfx != null:
			sfx.play("die", -2.0, 0.0)
			sfx.play("flare", 0.0, 0.0)
	# Tutuşan meşeden kıvılcımlar
	if _t > 1.3 and _t < 4.6 and randf() < delta * 30.0:
		var tp := _tree_pos() + Vector2(randf_range(-110.0, 110.0), -230.0 + randf_range(-60.0, 60.0))
		_sparks.append([tp, Vector2(randf_range(-30.0, 30.0), randf_range(-120.0, -50.0)), randf_range(0.6, 1.4)])
	for s in _sparks:
		s[2] -= delta
		s[0] += s[1] * delta
	_sparks = _sparks.filter(func(s: Array) -> bool: return s[2] > 0.0)
	if not _spark_sfx and _t >= 2.6:
		_spark_sfx = true
		if sfx != null:
			sfx.play("fever", -6.0, 0.0)
	if _t >= DUR:
		_finish()
	queue_redraw()


func _make_bolt() -> void:
	_bolt.clear()
	var target := _tree_pos() + Vector2(10.0, -250.0)
	var p := Vector2(target.x + randf_range(-160.0, 160.0), -20.0)
	_bolt.append(p)
	var steps := 11
	for i in range(1, steps + 1):
		var k := float(i) / steps
		var q := p.lerp(target, k)
		if i < steps:
			q.x += randf_range(-46.0, 46.0)
		_bolt.append(q)


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Gece göğü
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.035, 0.07))
	draw_rect(Rect2(0, h * 0.5, w, h * 0.5), Color(0.05, 0.04, 0.06, 0.6))
	# Bulutlar
	for i in 6:
		var cx := fmod(i * 170.0 + _t * 12.0, w + 300.0) - 150.0
		draw_circle(Vector2(cx, 120.0 + (i % 2) * 50.0), 120.0, Color(0.09, 0.09, 0.14, 0.8))
	var fire_k := clampf((_t - 1.2) / 0.8, 0.0, 1.0)
	# Meşe ışığı
	if fire_k > 0.0:
		for k in 5:
			draw_circle(_tree_pos() + Vector2(0, -220.0), 160.0 + k * 70.0, Color(1.0, 0.45, 0.12, 0.05 * fire_k * (0.8 + 0.2 * sin(_t * 9.0 + k))))
	# Zemin
	draw_rect(Rect2(0, _tree_pos().y, w, h - _tree_pos().y), Color(0.02, 0.02, 0.03))
	_draw_oak(fire_k)
	# Yağmur
	for p: Vector2 in _rain:
		draw_line(p, p + Vector2(-5.0, 22.0), Color(0.6, 0.7, 0.9, 0.22), 1.5)
	# Yıldırım
	if _bolt.size() > 1 and _t < 1.55:
		var ba := clampf(1.0 - (_t - 1.1) / 0.45, 0.0, 1.0)
		draw_polyline(_bolt, Color(0.6, 0.75, 1.0, 0.35 * ba), 14.0, true)
		draw_polyline(_bolt, Color(0.95, 0.97, 1.0, ba), 4.0, true)
	# Kıvılcımlar
	for s in _sparks:
		var f: float = clampf(s[2], 0.0, 1.0)
		draw_circle(s[0], 2.6, Color(1.0, 0.8, 0.35, f))
	# Kopan son kıvılcım: meşeden ekranın ortasına süzülür ve büyür
	var sk := clampf((_t - 2.4) / 1.8, 0.0, 1.0)
	if sk > 0.0:
		var e := sk * sk * (3.0 - 2.0 * sk)
		var start := _tree_pos() + Vector2(30.0, -280.0)
		var goal := Vector2(w * 0.5, h * 0.42)
		var pos := start.lerp(goal, e) + Vector2(sin(sk * 9.0) * 26.0 * (1.0 - e), 0.0)
		var r := lerpf(5.0, 20.0, e)
		for k in 4:
			draw_circle(pos, r * (2.6 + k * 1.2), Color(1.0, 0.55, 0.15, 0.07))
		draw_circle(pos, r, Color(1.0, 0.7, 0.25))
		draw_circle(pos, r * 0.55, Color(1.0, 0.97, 0.8))
	# Şimşek parlaması
	if _flash > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0.85, 0.9, 1.0, 0.75 * _flash * _flash))
	# Yazılar
	var font := FontBold
	var a1 := clampf((_t - 0.3) / 0.6, 0.0, 1.0) * clampf((2.6 - _t) / 0.4, 0.0, 1.0)
	var a2 := clampf((_t - 2.8) / 0.6, 0.0, 1.0)
	_center_text(font, _line1, h * 0.2, 34, Color(0.92, 0.9, 1.0, a1))
	_center_text(font, _line2, h * 0.2, 40, Color(1.0, 0.85, 0.55, a2))
	_center_text(font, _skip, h - 70.0, 22, Color(1.0, 1.0, 1.0, 0.45 * clampf(_t / 1.0, 0.0, 1.0)))


func _center_text(font: Font, s: String, y: float, fs: int, col: Color) -> void:
	if col.a <= 0.0:
		return
	var lines := s.split("\n")
	for i in lines.size():
		var tw := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw > size.x - 60.0:
			fs = int(fs * (size.x - 60.0) / tw)
			tw = font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(font, Vector2((size.x - tw) * 0.5, y + i * fs * 1.3), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, col.a * 0.6))
		draw_string(font, Vector2((size.x - tw) * 0.5, y + i * fs * 1.3), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Yaşlı meşe silueti; yıldırımdan sonra tepesi alev alır
func _draw_oak(fire_k: float) -> void:
	var b := _tree_pos()
	var dark := Color(0.015, 0.012, 0.02)
	var trunk := PackedVector2Array([b + Vector2(-34, 0), b + Vector2(-22, -150), b + Vector2(-40, -200), b + Vector2(-8, -185), b + Vector2(10, -230), b + Vector2(22, -180), b + Vector2(48, -195), b + Vector2(24, -140), b + Vector2(36, 0)])
	draw_colored_polygon(trunk, dark)
	var blobs := [Vector2(-90, -250), Vector2(-20, -300), Vector2(70, -265), Vector2(120, -215), Vector2(-130, -200), Vector2(20, -220)]
	var radii := [80.0, 95.0, 85.0, 60.0, 55.0, 70.0]
	for i in blobs.size():
		draw_circle(b + blobs[i], radii[i], dark)
	if fire_k <= 0.0:
		return
	# Tepedeki alevler
	for i in blobs.size():
		var c: Vector2 = b + blobs[i] + Vector2(0, -radii[i] * 0.45)
		var fl := 0.75 + 0.25 * sin(_t * 11.0 + i * 1.9)
		var rr: float = radii[i] * 0.55 * fire_k * fl
		var flame := PackedVector2Array([c + Vector2(-rr, 0), c + Vector2(-rr * 0.4, -rr * 1.2), c + Vector2(0, -rr * 2.0 * fl), c + Vector2(rr * 0.4, -rr * 1.2), c + Vector2(rr, 0), c + Vector2(0, rr * 0.4)])
		draw_colored_polygon(flame, Color(1.0, 0.42, 0.08, 0.85 * fire_k))
		var inner := PackedVector2Array()
		for p in flame:
			inner.append(c + (p - c) * 0.55)
		draw_colored_polygon(inner, Color(1.0, 0.85, 0.4, 0.9 * fire_k))
