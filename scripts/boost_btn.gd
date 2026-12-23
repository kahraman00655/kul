extends Control
## Alev atılımı düğmesi (Isı = güç): sol altta yuvarlak düğme. Halka ısıyı gösterir,
## atılım yapılabilirken alev simgesi parlar, %25 sınırında küçük bir çentik vardır.
## Telefonlar tek dokunuşta hem dokunma hem fare olayı yollar: 350 ms içinde ikincisi yok sayılır.

signal used

var heat: float = 0.0        # 0..1 (ısı oranı)
var ready_ok := false        # şu an atılım yapılabilir mi
var active: float = 0.0      # atılım sürüyor 0..1
var min_frac := 0.25
var hint_t := 0.0            # ipucu sırasında nabız
var _t := 0.0
var _last_tap := 0
var _pop := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(104, 104)
	size = Vector2(104, 104)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	_t += delta
	_pop = maxf(0.0, _pop - delta * 3.0)
	hint_t = maxf(0.0, hint_t - delta)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pressed = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if not pressed:
		return
	accept_event()
	var now := Time.get_ticks_msec()
	if now - _last_tap < 350:
		return
	_last_tap = now
	_pop = 1.0 if ready_ok else 0.4
	used.emit()


func _draw() -> void:
	var c := size * 0.5
	var beat := 0.5 + 0.5 * sin(_t * 6.0)
	var r := 40.0 * (1.0 + _pop * 0.15)
	var hot := Color(1.0, 0.62, 0.22)
	if ready_ok:
		var ga := 0.12 + 0.1 * beat + (0.25 * beat if hint_t > 0.0 else 0.0)
		draw_circle(c, r + 12.0 + beat * 5.0 + (8.0 if hint_t > 0.0 else 0.0), Color(1.0, 0.6, 0.25, ga))
	draw_circle(c + Vector2(0, 3), r + 1.0, Color(0, 0, 0, 0.35))
	draw_circle(c, r, Color(0.12, 0.06, 0.04, 0.88))
	draw_arc(c, r, 0.0, TAU, 48, Color(1.0, 0.8, 0.45, 0.28), 5.0, true)
	var f := clampf(heat, 0.0, 1.0)
	if f > 0.0:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * f, 48, hot if ready_ok else Color(0.55, 0.6, 0.75, 0.8), 5.0, true)
	# %25 sınırı çentiği
	var ma := -PI * 0.5 + TAU * min_frac
	var md := Vector2(cos(ma), sin(ma))
	draw_line(c + md * (r - 7.0), c + md * (r + 7.0), Color(1, 1, 1, 0.7), 2.0, true)
	# Simge: sağa atılan kuyruklu alev (baş sağda, kuyruk solda) ve hız çizgileri
	var a := 1.0 if ready_ok else 0.4
	var st := 6.0 * active
	for y: float in [-15.0, 15.0]:
		draw_line(c + Vector2(-6.0 - st, y), c + Vector2(-24.0 - st, y), Color(1.0, 0.8, 0.45, a * 0.75), 3.0, true)
	var head := c + Vector2(9.0, 0.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-26.0 - st, 0.0), head + Vector2(0, -13), head + Vector2(0, 13)]), Color(1.0, 0.45, 0.12, a))
	draw_circle(head, 13.0, Color(1.0, 0.5, 0.15, a))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10.0 - st, 0.0), head + Vector2(1, -6.5), head + Vector2(1, 6.5)]), Color(1.0, 0.85, 0.45, a))
	draw_circle(head + Vector2(1, 0), 6.5, Color(1.0, 0.95, 0.7, a))
