extends Node2D

const Tris := preload("res://scripts/tris2d.gd")
var _tr := Tris.new()
## Nadir kor (mor-mavi kristal) ve efsanevi kor (altın kristal): çizim, kayma, alınınca patlama.
## main.gd konum verir ve çarpışmayı take() ile sorar; bu düğüm yalnızca çizer.

const Rewards := preload("res://scripts/rewards.gd")
const COL_RARE := Color(0.66, 0.5, 1.0)
const COL_RARE_CORE := Color(0.55, 0.9, 1.0)
const COL_LEGEND := Color(1.0, 0.8, 0.25)
const COL_LEGEND_CORE := Color(1.0, 0.98, 0.8)
const CARD_H := 64.0     # kartın yaklaşık boyu (yer seçimi için)
const CARD_HOLD := 0.76

var items: Array = []    # {pos: Vector2, kind: int, ph: float}
var bursts: Array = []   # {pos, kind, t, sparks: [[dir: Vector2, spd: float]]}
var _t := 0.0
var _dirty := false


static func color(kind: int) -> Color:
	return COL_LEGEND if kind == Rewards.LEGEND else COL_RARE


func clear() -> void:
	items.clear()
	bursts.clear()


func add(at: Vector2, kind: int) -> void:
	items.append({"pos": at, "kind": kind, "ph": randf() * TAU})


func scroll(dx: float) -> void:
	for it in items:
		it["pos"].x -= dx
	for b in bursts:
		b["pos"].x -= dx
	items = items.filter(func(d: Dictionary) -> bool: return d["pos"].x > -80.0)


## Alev menzildeyse kristali alır: türünü döndürür (yoksa NONE)
func take(at: Vector2, reach: float) -> Dictionary:
	for i in items.size():
		var it: Dictionary = items[i]
		if (it["pos"] as Vector2).distance_to(at) < reach:
			items.remove_at(i)
			_burst(it["pos"], int(it["kind"]))
			return it
	return {}


func _burst(at: Vector2, kind: int) -> void:
	var sp: Array = []
	var n := 22 if kind == Rewards.LEGEND else 16
	for i in n:
		sp.append([Vector2.from_angle(TAU * i / float(n) + randf() * 0.2), randf_range(220.0, 420.0)])
	bursts.append({"pos": at, "kind": kind, "t": 0.0, "sparks": sp})


func _process(delta: float) -> void:
	_t += delta
	for b in bursts:
		b["t"] += delta
	bursts = bursts.filter(func(b: Dictionary) -> bool: return b["t"] < 0.8)
	var busy := not items.is_empty() or not bursts.is_empty()
	if busy or _dirty:
		queue_redraw()   # boşalınca son bir kez temizle
	_dirty = busy


func _gem(p: Vector2, s: float, rot: float, body: Color, core: Color) -> void:
	# Dışbükey eşkenar dörtgen kristal (dönse de dışbükey kalır: geçersiz çokgen olmaz)
	var pts := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -1.6), Vector2(0.95, -0.2), Vector2(0, 1.5), Vector2(-0.95, -0.2)]:
		pts.append(p + (v * s).rotated(rot))
	_tr.colored_polygon(pts, body)
	var inner := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -1.0), Vector2(0.45, -0.2), Vector2(0, 0.7), Vector2(-0.45, -0.2)]:
		inner.append(p + (v * s).rotated(rot))
	_tr.colored_polygon(inner, core)
	pts.append(pts[0])
	_tr.polyline(pts, Color(1, 1, 1, 0.85), 2.0, true)


## Hepsi tek üçgen dizisinde (dokusuz şekiller; çizim sırası aynı)
func _draw() -> void:
	_draw_shapes()
	_tr.emit(self)


func _draw_shapes() -> void:
	for it in items:
		var p: Vector2 = it["pos"]
		var leg := int(it["kind"]) == Rewards.LEGEND
		var ph: float = it["ph"]
		var tw := 0.82 + 0.18 * sin(_t * 7.0 + ph)
		var body := COL_LEGEND if leg else COL_RARE
		var core := COL_LEGEND_CORE if leg else COL_RARE_CORE
		var s := (19.0 if leg else 15.0)
		p.y += sin(_t * 2.6 + ph) * 6.0
		_tr.circle(p, (62.0 if leg else 50.0) * tw, Color(body, 0.12))
		_tr.circle(p, (36.0 if leg else 30.0) * tw, Color(body, 0.22))
		if leg:
			for j in 8:
				var a := _t * 0.8 + TAU * j / 8.0
				_tr.line(p + Vector2.from_angle(a) * 30.0, p + Vector2.from_angle(a) * (52.0 + 10.0 * tw), Color(1.0, 0.9, 0.5, 0.55), 3.0, true)
		_gem(p, s, sin(_t * 1.8 + ph) * 0.25, body, core)
		# Çevresinde dönen küçük parıltılar
		for j in 4:
			var a := _t * 2.2 + TAU * j / 4.0 + ph
			var q := p + Vector2(cos(a) * 34.0, sin(a) * 18.0)
			var r := 3.0 + 1.5 * sin(_t * 9.0 + j)
			_tr.line(q + Vector2(-r * 1.6, 0), q + Vector2(r * 1.6, 0), Color(core, 0.9), 1.5)
			_tr.line(q + Vector2(0, -r * 1.6), q + Vector2(0, r * 1.6), Color(core, 0.9), 1.5)
	for b in bursts:
		var k: float = b["t"] / 0.8
		var leg2 := int(b["kind"]) == Rewards.LEGEND
		var col := COL_LEGEND if leg2 else COL_RARE
		var p2: Vector2 = b["pos"]
		_tr.circle(p2, 40.0 + k * 150.0, Color(col, 0.22 * (1.0 - k)))
		_tr.arc(p2, 24.0 + k * 190.0, 0.0, TAU, 40, Color(col.lightened(0.4), 1.0 - k), 5.0, true)
		for s2 in b["sparks"]:
			var d: Vector2 = s2[0]
			var dist: float = float(s2[1]) * (1.0 - pow(1.0 - minf(k * 1.6, 1.0), 2.0)) * 0.6
			var q2 := p2 + d * dist
			var r2 := 6.0 * (1.0 - k)
			_tr.line(q2 - d * r2 * 2.0, q2 + d * r2 * 2.0, Color(col.lightened(0.5), 1.0 - k), 3.0, true)
			_tr.circle(q2, r2 * 0.6, Color(1, 1, 1, 1.0 - k))


## Üstte kayarak gelen ödül kartı (oyunu kapatmaz, dokunmayı engellemez), 1,2 sn
static func show_card(parent: Node, text: String, col: Color, y: float, width: float, font: Font) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.04, 0.1, 0.8)
	st.border_color = col
	st.set_border_width_all(3)
	st.set_corner_radius_all(18)
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 8
	st.content_margin_bottom = 10
	st.shadow_color = Color(col, 0.45)
	st.shadow_size = 12
	panel.add_theme_stylebox_override("panel", st)
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 34)
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_color_override("font_color", col.lightened(0.35))
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(l)
	panel.add_to_group("reward_card")
	parent.add_child(panel)
	panel.reset_size()
	var w := panel.size.x
	panel.position = Vector2((width - w) * 0.5, y - 140.0)
	panel.set_meta("slot_y", y)
	panel.set_meta("t_end", Time.get_ticks_msec() / 1000.0 + 0.22 + CARD_HOLD)
	var tw := panel.create_tween()
	panel.set_meta("tw", tw)
	tw.set_ignore_time_scale(true)   # ağır çekimde de tam 1,2 sn
	# Kısa kayma (60 px) ve belirme: inerken başka bir yazının üstünden geçmez
	panel.position.y = y - 60.0
	panel.modulate.a = 0.0
	tw.tween_property(panel, "position:y", y, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(panel, "modulate:a", 1.0, 0.12)
	tw.tween_interval(CARD_HOLD)
	tw.tween_property(panel, "position:y", y - 140.0, 0.22).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(panel, "modulate:a", 0.0, 0.22)
	tw.tween_callback(panel.queue_free)
	return panel


## Kart ekrandayken yeni bir duyuru altına girerse kısa bir kaymayla boş yere geçer; süresi uzamaz
static func move_card(panel: Control, y: float) -> void:
	if not is_instance_valid(panel):
		return
	var old: Variant = panel.get_meta("tw", null)
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	panel.set_meta("slot_y", y)
	var left := maxf(float(panel.get_meta("t_end", 0.0)) - Time.get_ticks_msec() / 1000.0 - 0.15, 0.0)
	var tw := panel.create_tween()
	panel.set_meta("tw", tw)
	tw.set_ignore_time_scale(true)
	tw.tween_property(panel, "position:y", y, 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_interval(left)
	tw.tween_property(panel, "position:y", y - 140.0, 0.22).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(panel, "modulate:a", 0.0, 0.22)
	tw.tween_callback(panel.queue_free)
