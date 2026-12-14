extends Node2D
## İlk turun ilk saniyelerinde: ekranın altında atan bir dokunma halkası ve aleve uzanan ok.

var target := Vector2.ZERO
var view := Vector2(720, 1280)
var holding := false
var phase := 0   # 0: dokun, 1: basılı tut
var _t := 0.0
var _font: Font


func _ready() -> void:
	_font = preload("res://fonts/Outfit_600SemiBold.ttf")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := Vector2(view.x * 0.5, view.y - 260.0)
	var pulse := fmod(_t * 1.4, 1.0)
	var col := Color(1.0, 0.85, 0.6)
	# Sade ipucu: yalnızca yazı (halka ve ok ekranı kalabalıklaştırıyordu)
	var txt := tr("Dokun: alevi yukarı it") if phase == 0 else tr("Basılı tut: daha güçlü yüksel")
	draw_string(_font, Vector2(0, c.y + 80.0), txt, HORIZONTAL_ALIGNMENT_CENTER, view.x, 26, Color(col, 0.75 + 0.2 * sin(_t * 3.0)))
