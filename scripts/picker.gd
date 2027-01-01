extends Control
## Başlangıç ekranındaki alev seçici. Kilitli alevler gereken skoru gösterir.

const FireScript := preload("res://scripts/fire.gd")
const SLOT := 88.0
## Yuva genişliği (Koleksiyon panelinde daha dar)
var slot := SLOT
const ProgressScript := preload("res://scripts/progress.gd")

var selected: int = 0
## Sahip olunan alevlerin sıraları (progress.skins_owned)
var owned: Array = [0]
var _t: float = 0.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()


## Dokunulan noktadaki yuvanın sırası, yoksa -1 (koordinatlar viewport'a göre)
func slot_at(p: Vector2) -> int:
	if not visible:
		return -1
	var local := p - position
	if local.y < -20.0 or local.y > size.y + 10.0:
		return -1
	var n := FireScript.SKINS.size()
	var x0 := (size.x - n * slot) * 0.5
	var i := int(floorf((local.x - x0) / slot))
	return i if i >= 0 and i < n else -1


func is_unlocked(i: int) -> bool:
	return owned.has(i)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var n := FireScript.SKINS.size()
	var x0 := (size.x - n * slot) * 0.5
	for i in n:
		var sk: Dictionary = FireScript.SKINS[i]
		var c := Vector2(x0 + slot * (i + 0.5), 62.0)
		var open := is_unlocked(i)
		if i == selected:
			draw_circle(c, 41.0, Color(1.0, 0.8, 0.5, 0.10))
			draw_arc(c, 41.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.6, 0.8), 3.0)
		else:
			draw_arc(c, 38.0, 0.0, TAU, 40, Color(1, 1, 1, 0.12), 2.0)
		var a := 1.0 if open else 0.22
		var sway := sin(_t * 6.0 + i) * 0.2
		var co: Color = sk["outer"]
		var cm: Color = sk["mid"]
		var cc: Color = sk["core"]
		_flame(c + Vector2(0, 4), 20.0, 34.0, sway, Color(co, a))
		_flame(c + Vector2(0, 4 + 34.0 * 0.3), 13.0, 34.0 * 0.7, sway * 0.8, Color(cm, a))
		_flame(c + Vector2(0, 4 + 34.0 * 0.58), 7.0, 34.0 * 0.42, sway * 0.5, Color(cc, a))
		var label: String = tr(sk["name"])
		if not open:
			var ms := _memory_score(i)
			if ms > 0:
				label = tr("Anı %d") % ms
			elif i == ProgressScript.STREAK_SKIN:
				label = tr("7. gün")
			elif i == ProgressScript.XMAS_SKIN:
				label = tr("%d hediye") % ProgressScript.XMAS_GIFTS
			elif i == ProgressScript.STAR_SKIN:
				label = tr("%d yıldız") % ProgressScript.STAR_SKIN_AT
			elif OS.is_debug_build() or OS.has_feature("testmode"):
				label = tr("Kor Yolu")
			else:
				label = tr("Yakında")   # 2.13: premium Kor Yolu satışı henüz yok
		var col := Color(1.0, 0.9, 0.78, 0.9 if open else 0.45)
		# Uzun etiketler (ör. İngilizce) yuvaya sığsın diye yazı küçülür
		var fs := 20
		while fs > 13 and _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > slot - 6.0:
			fs -= 1
		draw_string(_font, Vector2(c.x - slot * 0.5, 146.0), label, HORIZONTAL_ALIGNMENT_CENTER, slot, fs, col)


func _memory_score(skin_i: int) -> int:
	for m: Dictionary in ProgressScript.MEMORIES:
		if int(m["skin"]) == skin_i:
			return int(m["score"])
	return 0


func _flame(c: Vector2, w: float, h: float, sway: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * float(i) / 24.0
		var y := -h * cos(t)
		var k := (h - y) / (2.0 * h)
		pts.append(c + Vector2(w * sin(t) * sin(t * 0.5) + sway * w * k * k, y))
	draw_colored_polygon(pts, col)
