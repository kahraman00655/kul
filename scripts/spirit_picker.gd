## Koleksiyon panelinde eşlikçi ateş ruhu seçici: 4x2 ızgara, kilitliler sönük ve kilitli.
## Dokununca açıksa seçer, kilitliyse açılma koşulunu gösterir.
extends Control

const CompanionScript := preload("res://scripts/companion.gd")
const COLS := 4
const CELL := Vector2(150, 132)

signal picked(i: int)
signal info(text: String)

var progress: Object
var selected := 0
var _t := 0.0
var _font: Font = preload("res://fonts/Outfit_600SemiBold.ttf")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rows := ceili(CompanionScript.SPIRITS.size() / float(COLS))
	custom_minimum_size = Vector2(CELL.x * COLS, CELL.y * rows)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _origin() -> Vector2:
	return Vector2((size.x - CELL.x * COLS) * 0.5, 0.0)


func slot_at(p: Vector2) -> int:
	var q := p - _origin()
	if q.x < 0.0 or q.y < 0.0:
		return -1
	var c := int(q.x / CELL.x)
	var r := int(q.y / CELL.y)
	var i := r * COLS + c
	if c >= COLS or i >= CompanionScript.SPIRITS.size():
		return -1
	return i


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var i := slot_at(mb.position)
	if i < 0:
		return
	var d: Dictionary = CompanionScript.SPIRITS[i]
	if CompanionScript.is_unlocked(progress, i):
		selected = i
		picked.emit(i)
		info.emit(CompanionScript.info_text(progress, i))
	else:
		info.emit(tr("%s kilitli: %s") % [tr(d["name"]), CompanionScript.need_text(i)])
	accept_event()


func _draw() -> void:
	var o := _origin()
	for i in CompanionScript.SPIRITS.size():
		var cell := Rect2(o + Vector2(i % COLS, i / COLS) * CELL, CELL).grow(-6.0)
		var open := progress != null and CompanionScript.is_unlocked(progress, i)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.12, 0.07, 0.05, 0.7)
		sb.set_corner_radius_all(16)
		if i == selected and open:
			sb.border_color = Color(1.0, 0.75, 0.4)
			sb.set_border_width_all(3)
		draw_style_box(sb, cell)
		var c := cell.get_center() + Vector2(0, -12)
		if open:
			CompanionScript.draw_spirit(self, c, 1.25, i, _t + i)
		else:
			draw_circle(c, 18.0, Color(1, 1, 1, 0.06))
			# kilit
			draw_rect(Rect2(c + Vector2(-10, -2), Vector2(20, 16)), Color(1, 1, 1, 0.35))
			draw_arc(c + Vector2(0, -3), 7.0, PI, TAU, 12, Color(1, 1, 1, 0.35), 3.0)
		if open:
			# Nadirlik rengi (üst kenarda ince şerit) ve seviye noktaları (sağ üst)
			var rc: Color = CompanionScript.RARITY_COL[int(CompanionScript.SPIRITS[i]["rar"])]
			draw_rect(Rect2(cell.position + Vector2(16, 4), Vector2(cell.size.x - 32, 4)), Color(rc, 0.85))
			var lv: int = progress.spirit_level(i)
			for k in CompanionScript.MAX_LV:
				draw_circle(cell.position + Vector2(cell.size.x - 16 - k * 13, 20), 4.5, Color(1.0, 0.8, 0.4, 0.95) if CompanionScript.MAX_LV - k <= lv else Color(1, 1, 1, 0.18))
		var nm: String = tr(CompanionScript.SPIRITS[i]["name"])
		draw_string(_font, Vector2(cell.position.x, cell.end.y - 14), nm, HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, 20,
			Color(1.0, 0.9, 0.78, 0.95 if open else 0.45))
