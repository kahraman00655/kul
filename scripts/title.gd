extends Control
## Ana ekran başlığı: harfleri tek tek düşen, kor gibi parlayan ASHBOUND yazısı,
## altında harf aralıklı alt başlık ve harflerden yükselen kıvılcımlar.

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const WORD := "ASHBOUND"
const FS := 96
const SUB_FS := 26

var sub := ""
var _t := 0.0
var _appear := 1.0
var _embers: Array = []   # [pos, vel, life, max_life, size]
var _letter_x: PackedFloat32Array = []
var _letter_w: PackedFloat32Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Harfleri baştan düşürerek göster
func play_in() -> void:
	_appear = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_appear = minf(1.0, _appear + delta / 1.4)
	# Harflerin üst kenarından kıvılcım yükselir
	if _letter_x.size() == WORD.length() and randf() < delta * 9.0:
		var i := randi() % WORD.length()
		var x := _letter_x[i] + randf() * _letter_w[i]
		var life := randf_range(0.9, 1.8)
		_embers.append([Vector2(x, _base_y() - FS * 0.62 + randf() * 20.0), Vector2(randf_range(-14.0, 14.0), randf_range(-70.0, -38.0)), life, life, randf_range(1.6, 3.4)])
	for e in _embers:
		e[2] -= delta
		e[1].x += sin(_t * 3.0 + e[0].y * 0.05) * 20.0 * delta
		e[0] += e[1] * delta
	_embers = _embers.filter(func(e: Array) -> bool: return e[2] > 0.0)
	queue_redraw()


func _base_y() -> float:
	return FS * 0.95


func _draw() -> void:
	var font := FontBold
	var spacing := 6.0
	_letter_x.resize(WORD.length())
	_letter_w.resize(WORD.length())
	var total := 0.0
	for i in WORD.length():
		_letter_w[i] = font.get_string_size(WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
		total += _letter_w[i] + (spacing if i < WORD.length() - 1 else 0.0)
	var x := (size.x - total) * 0.5
	var by := _base_y()
	# Arkadaki sıcak hale
	var halo := minf(1.0, _appear * 1.5)
	for k in 5:
		var r := 150.0 + k * 40.0
		draw_circle(Vector2(size.x * 0.5, by - FS * 0.3), r, Color(1.0, 0.42, 0.1, 0.035 * halo * (0.85 + 0.15 * sin(_t * 1.7))))
	for i in WORD.length():
		_letter_x[i] = x
		var k := clampf(_appear * 1.9 - i * 0.11, 0.0, 1.0)
		var ease_k := 1.0 - pow(1.0 - k, 3.0)
		var bounce := sin(k * PI) * 10.0 * (1.0 - k)
		var bob := sin(_t * 2.2 + i * 0.7) * 2.5 * ease_k
		var pos := Vector2(x, by - (1.0 - ease_k) * 120.0 - bounce + bob)
		var a := ease_k
		# Kızgın kor rengi: harf harf hafifçe titreşir
		var flick := 0.5 + 0.5 * sin(_t * 3.1 + i * 1.3) * sin(_t * 1.7 + i)
		var col := Color(1.0, 0.62, 0.2).lerp(Color(1.0, 0.94, 0.72), flick)
		# Parıltı
		for j in 8:
			var off := Vector2.from_angle(TAU * j / 8.0) * 5.0
			draw_string(font, pos + off, WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FS, Color(1.0, 0.38, 0.08, 0.10 * a))
		# Koyu kenar ve harf
		draw_string_outline(font, pos + Vector2(0, 4), WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FS, 10, Color(0.12, 0.03, 0.02, 0.55 * a))
		draw_string(font, pos, WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FS, Color(col, a))
		# Harfin alt yarısına daha koyu kor tonu (yukarıdan aşağı alev geçişi)
		draw_string(font, pos, WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FS, Color(0.95, 0.3, 0.06, 0.28 * a * (1.0 - flick)))
		x += _letter_w[i] + spacing
	# Alt çizgi: ortadan iki yana yanan ince kor
	var la := clampf(_appear * 1.6 - 0.7, 0.0, 1.0)
	if la > 0.0:
		var half := total * 0.42 * la
		var cy := by + 26.0
		for j in 3:
			draw_line(Vector2(size.x * 0.5 - half, cy), Vector2(size.x * 0.5 + half, cy), Color(1.0, 0.55, 0.18, 0.22 / (j + 1)), 2.0 + j * 4.0, true)
		draw_line(Vector2(size.x * 0.5 - half, cy), Vector2(size.x * 0.5 + half, cy), Color(1.0, 0.85, 0.55, 0.9), 2.0, true)
		draw_circle(Vector2(size.x * 0.5, cy), 4.0 + sin(_t * 4.0), Color(1.0, 0.95, 0.75, 0.95))
	# Alt başlık: harf aralıklı
	var sa := clampf(_appear * 1.6 - 0.9, 0.0, 1.0)
	if sa > 0.0 and sub != "":
		var spaced := " ".join(sub.split(""))
		var sw := font.get_string_size(spaced, HORIZONTAL_ALIGNMENT_LEFT, -1, SUB_FS).x
		draw_string(font, Vector2((size.x - sw) * 0.5, by + 72.0), spaced, HORIZONTAL_ALIGNMENT_LEFT, -1, SUB_FS, Color(1.0, 0.84, 0.6, 0.9 * sa))
	# Kıvılcımlar
	for e in _embers:
		var f: float = e[2] / e[3]
		draw_circle(e[0], e[4] * 2.6, Color(1.0, 0.5, 0.12, 0.12 * f))
		draw_circle(e[0], e[4], Color(1.0, 0.85 * f + 0.1, 0.45 * f, 0.9 * f))
