extends Control
## Başlangıç ekranı düğmeleri ile Yükseltmeler ve Görevler panelleri.

signal changed  # bir şey satın alınınca

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const ProgressScript := preload("res://scripts/progress.gd")
const INK := Color(1.0, 0.9, 0.78)
const EMBER := Color(1.0, 0.55, 0.2)

var progress: ProgressScript  # main.gd verir
var sfx  # sfx.gd örneği

var _buttons: HBoxContainer
var _overlay: ColorRect
var _box: VBoxContainer
var _open := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = _make_theme()

	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons.add_theme_constant_override("separation", 24)
	add_child(_buttons)
	_buttons.add_child(_btn("Yükseltmeler", func() -> void: open_panel("upgrades"), Vector2(300, 84)))
	_buttons.add_child(_btn("Görevler", func() -> void: open_panel("tasks"), Vector2(240, 84)))

	_overlay = ColorRect.new()
	_overlay.color = Color(0.02, 0.015, 0.02, 0.93)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 110)
	margin.add_theme_constant_override("margin_bottom", 60)
	_overlay.add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 18)
	margin.add_child(_box)


func layout(view: Vector2, top_inset: float) -> void:
	_overlay.position = Vector2.ZERO
	_overlay.size = view
	(_overlay.get_child(0) as MarginContainer).add_theme_constant_override("margin_top", int(90 + top_inset))
	_buttons.size = Vector2(view.x, 84)
	_buttons.position = Vector2(0, view.y - 150.0)


func show_buttons(on: bool) -> void:
	_buttons.visible = on


func is_open() -> bool:
	return _overlay.visible


func close() -> void:
	_overlay.visible = false
	_open = ""


func open_panel(which: String) -> void:
	_open = which
	_overlay.visible = true
	if sfx:
		sfx.play("flare", -10.0)
	_rebuild()


func _rebuild() -> void:
	for c in _box.get_children():
		c.queue_free()
	if _open == "upgrades":
		_build_upgrades()
	else:
		_build_tasks()
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(spacer)
	var back := _btn("Geri", close, Vector2(0, 84))
	_box.add_child(back)


func _build_upgrades() -> void:
	_box.add_child(_label("Yükseltmeler", 52, INK, true))
	_box.add_child(_label("Kor: %d   ·   Kor seviyesi %d" % [progress.kor, progress.kor_level()], 28, EMBER))
	for u: Dictionary in ProgressScript.UPGRADES:
		var id: String = u["id"]
		var lv: int = progress.level(id)
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.05), 18))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		row.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(_label(u["name"], 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT))
		var d := _label(u["desc"], 21, Color(INK, 0.65), false, HORIZONTAL_ALIGNMENT_LEFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		var pips := ""
		for i in ProgressScript.MAX_LEVEL:
			pips += "● " if i < lv else "○ "
		v.add_child(_label(pips.strip_edges(), 24, EMBER, false, HORIZONTAL_ALIGNMENT_LEFT))
		var txt := "Tam" if lv >= ProgressScript.MAX_LEVEL else "%d Kor" % progress.cost(id)
		var b := _btn(txt, func() -> void: _buy(id), Vector2(150, 76))
		b.disabled = not progress.can_buy(id)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		_box.add_child(row)


func _buy(id: String) -> void:
	if progress.buy(id):
		if sfx:
			sfx.play("pickup", -2.0)
		if OS.has_feature("mobile"):
			Input.vibrate_handheld(25)
		changed.emit()
		_rebuild()


func _build_tasks() -> void:
	_box.add_child(_label("Görevler", 52, INK, true))
	_box.add_child(_label("Kor seviyesi %d   ·   Kor: %d" % [progress.kor_level(), progress.kor], 28, EMBER))
	_task_row("Günlük görev", progress.daily_def(), "day", progress.daily, ProgressScript.DAILY_REWARD)
	_task_row("Haftalık görev", progress.weekly_def(), "week", progress.weekly, ProgressScript.WEEKLY_REWARD)
	_box.add_child(_label("Anılar", 34, INK, true))
	for m: Dictionary in ProgressScript.MEMORIES:
		var owned: bool = progress.skins_owned.has(int(m["skin"]))
		var t := "%s  —  %s" % [m["name"], "toplandı" if owned else "%d skorda düşer" % int(m["score"])]
		_box.add_child(_label(t, 24, INK if owned else Color(INK, 0.5), false, HORIZONTAL_ALIGNMENT_LEFT))


func _task_row(title: String, def: Dictionary, which: String, st: Dictionary, reward: int) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.05), 18))
	var v := VBoxContainer.new()
	row.add_child(v)
	v.add_child(_label("%s   +%d Kor" % [title, reward], 24, EMBER, false, HORIZONTAL_ALIGNMENT_LEFT))
	var d := _label(progress.describe(def, which), 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var target := int(def[which])
	var prog := mini(int(st["progress"]), target)
	var bar := ProgressBar.new()
	bar.max_value = target
	bar.value = prog
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.add_theme_stylebox_override("background", _box_style(Color(1, 1, 1, 0.08), 7))
	bar.add_theme_stylebox_override("fill", _box_style(EMBER, 7))
	v.add_child(bar)
	v.add_child(_label("Tamamlandı" if st["done"] else "%d / %d" % [prog, target], 22, Color(INK, 0.7), false, HORIZONTAL_ALIGNMENT_LEFT))
	_box.add_child(row)


# ------------------------------------------------------------ yardımcılar

func _label(t: String, size_px: int, col: Color, bold := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", FontBold)
	return l


func _btn(t: String, cb: Callable, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _box_style(col: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s


func _make_theme() -> Theme:
	var th := Theme.new()
	var normal := _box_style(Color(1.0, 0.5, 0.18, 0.16), 42)
	normal.border_color = Color(1.0, 0.65, 0.35, 0.55)
	normal.set_border_width_all(2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1.0, 0.5, 0.18, 0.28)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(1.0, 0.5, 0.18, 0.45)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(1, 1, 1, 0.04)
	disabled.border_color = Color(1, 1, 1, 0.12)
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("disabled", "Button", disabled)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", INK)
	th.set_color("font_hover_color", "Button", INK)
	th.set_color("font_pressed_color", "Button", Color(1, 1, 1))
	th.set_color("font_disabled_color", "Button", Color(INK, 0.35))
	th.set_font_size("font_size", "Button", 30)
	th.set_font("font", "Button", FontBold)
	return th
