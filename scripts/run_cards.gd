extends Control
## Kor kartları: her yeni dünyaya girerken zaman durur, oyuncu üç karttan birini seçer.
## Kart yalnızca o tur için geçerlidir, aynı kart bir turda iki kez çıkmaz.
## Etkiler main.gd içinde RunCards.mult(cards, "anahtar") ile okunur.

signal chosen(id: String)

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const FontSemi := preload("res://fonts/Outfit_600SemiBold.ttf")
const OFFER := 3
const CARD := Vector2(206, 330)
const GAP := 16.0

## id, ad, açıklama, renk, etki anahtarı ve değeri
const CARDS := [
	{"id": "yagmur", "name": "Yağmur pelerini", "desc": "Yağmurda yarı yarıya soğursun", "col": Color(0.45, 0.75, 1.0), "key": "rain", "v": 0.5},
	{"id": "kuru", "name": "Kuru dal", "desc": "Yakıtlar %25 daha çok ısıtır", "col": Color(1.0, 0.7, 0.3), "key": "heat", "v": 1.25},
	{"id": "atilim", "name": "Çifte atılma", "desc": "Atılma iki kat hızlı dolar", "col": Color(1.0, 0.5, 0.3), "key": "dash_cd", "v": 0.5},
	{"id": "cekim", "name": "Kor çekimi", "desc": "Yakıt toplama alanı %40 geniş", "col": Color(1.0, 0.85, 0.4), "key": "reach", "v": 1.4},
	{"id": "buz", "name": "Buz zırhı", "desc": "Soğuk engeller %40 az yakar", "col": Color(0.65, 0.9, 1.0), "key": "cold", "v": 0.6},
	{"id": "kese", "name": "Kor kesesi", "desc": "Tur sonunda +%30 Kor", "col": Color(1.0, 0.6, 0.85), "key": "kor", "v": 1.3},
	{"id": "seri", "name": "Uzun seri", "desc": "Seri süresi +1 saniye", "col": Color(1.0, 0.95, 0.5), "key": "combo", "v": 1.0},
	{"id": "sabir", "name": "Sabırlı alev", "desc": "%15 daha yavaş soğursun", "col": Color(1.0, 0.55, 0.2), "key": "decay", "v": 0.85},
	{"id": "nefes", "name": "İkinci nefes", "desc": "Sönünce bir kez 50° ile dirilirsin", "col": Color(0.6, 1.0, 0.6), "key": "breath", "v": 50.0},
]

var view := Vector2(720, 1280)
var offer: Array = []        # bu seçimde sunulan kart indeksleri
var _t := 0.0
var _done := false
var _hover := -1


## Seçilmiş kartlara göre etki çarpanı (yoksa etkisiz değer)
static func mult(cards: Dictionary, key: String) -> float:
	var neutral := 0.0 if key in ["combo", "breath"] else 1.0
	for c: Dictionary in CARDS:
		if c["key"] == key and cards.has(c["id"]):
			return float(c["v"])
	return neutral


static func by_id(id: String) -> Dictionary:
	for c: Dictionary in CARDS:
		if c["id"] == id:
			return c
	return {}


## Sunulacak kartları seç: alınmamışlardan rastgele OFFER tane
static func roll(cards: Dictionary) -> Array:
	var pool: Array = []
	for i in CARDS.size():
		if not cards.has(CARDS[i]["id"]):
			pool.append(i)
	pool.shuffle()
	return pool.slice(0, OFFER)


func build(cards: Dictionary) -> bool:
	offer = roll(cards)
	if offer.is_empty():
		return false
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = view
	return true


func _row_origin() -> Vector2:
	var w := offer.size() * CARD.x + (offer.size() - 1) * GAP
	return Vector2((view.x - w) * 0.5, view.y * 0.36)


func _card_rect(k: int) -> Rect2:
	var o := _row_origin()
	# Kartlar sırayla aşağıdan kayarak gelir
	var rise := clampf((_t - k * 0.08) / 0.35, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - rise, 3.0)
	return Rect2(o + Vector2(k * (CARD.x + GAP), (1.0 - ease) * 260.0), CARD)


func card_at(p: Vector2) -> int:
	for k in offer.size():
		if _card_rect(k).has_point(p):
			return k
	return -1


func pick(k: int) -> void:
	if _done or k < 0 or k >= offer.size():
		return
	_done = true
	var id: String = CARDS[offer[k]]["id"]
	chosen.emit(id)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)


func _gui_input(e: InputEvent) -> void:
	var mm := e as InputEventMouseMotion
	if mm != null:
		_hover = card_at(mm.position)
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _t > 0.45:
		pick(card_at(mb.position))
	var st := e as InputEventScreenTouch
	if st != null and st.pressed and _t > 0.45:
		pick(card_at(st.position))
	accept_event()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var fade := clampf(_t / 0.25, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.03, 0.01, 0.02, 0.72 * fade))
	# Arkada yavaşça dönen kor ışınları
	var c := Vector2(view.x * 0.5, view.y * 0.5)
	for i in 12:
		var a := _t * 0.15 + i * TAU / 12.0
		var p := PackedVector2Array([c, c + Vector2.from_angle(a - 0.08) * 900.0, c + Vector2.from_angle(a + 0.08) * 900.0])
		draw_colored_polygon(p, Color(1.0, 0.55, 0.2, 0.035 * fade))
	_text_c(tr("Yeni dünya!"), Vector2(view.x * 0.5, view.y * 0.24), FontBold, 52, Color(1.0, 0.85, 0.55, fade))
	_text_c(tr("Bu tur için bir kor kartı seç"), Vector2(view.x * 0.5, view.y * 0.29), FontSemi, 26, Color(1.0, 0.9, 0.8, 0.75 * fade))
	for k in offer.size():
		_draw_card(k, CARDS[offer[k]])


func _draw_card(k: int, d: Dictionary) -> void:
	var r := _card_rect(k)
	var col: Color = d["col"]
	var lift := 1.0 if k == _hover else 0.0
	r.position.y -= lift * 8.0
	# gölge
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(0, 0, 0, 0.45)
	sh.set_corner_radius_all(22)
	draw_style_box(sh, Rect2(r.position + Vector2(0, 10), r.size))
	# gövde: koyu degrade + renkli kenar
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.06, 0.05, 0.97)
	sb.set_corner_radius_all(22)
	sb.border_color = col.lerp(Color.WHITE, 0.15 + 0.15 * sin(_t * 4.0 + k))
	sb.set_border_width_all(3)
	draw_style_box(sb, r)
	var top := Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, r.size.y * 0.5))
	for i in 10:
		var f := i / 10.0
		draw_rect(Rect2(top.position + Vector2(0, top.size.y * f), Vector2(top.size.x, top.size.y / 10.0 + 1.0)), Color(col.r, col.g, col.b, 0.22 * (1.0 - f)))
	# simge
	var ic := Vector2(r.get_center().x, r.position.y + 100.0)
	draw_circle(ic, 58.0, Color(col.r, col.g, col.b, 0.12))
	draw_circle(ic, 44.0, Color(col.r, col.g, col.b, 0.18))
	draw_icon(self, str(d["id"]), ic, 1.0, col, _t)
	# yazılar
	_text_c(tr(d["name"]), Vector2(r.get_center().x, r.position.y + 196.0), FontBold, 25, Color(1.0, 0.95, 0.88))
	_text_wrap(tr(d["desc"]), Rect2(r.position.x + 14.0, r.position.y + 222.0, r.size.x - 28.0, 100.0), FontSemi, 20, Color(1.0, 0.88, 0.75, 0.85))


func _text_c(s: String, p: Vector2, f: Font, fs: int, col: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(p.x - w * 0.5, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _text_wrap(s: String, r: Rect2, f: Font, fs: int, col: Color) -> void:
	draw_multiline_string(f, r.position + Vector2(0, fs), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, 4, col)


## Kart simgeleri: hepsi çizimle, dosya yok
static func draw_icon(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color, t: float) -> void:
	var w := Color(1.0, 0.97, 0.9)
	match id:
		"yagmur":
			ci.draw_arc(c + Vector2(0, 6) * s, 30.0 * s, PI, TAU, 24, col, 7.0 * s, true)
			ci.draw_line(c + Vector2(0, 6) * s, c + Vector2(0, 34) * s, w, 4.0 * s)
			for i in 3:
				var y := fmod(t * 60.0 + i * 20.0, 40.0)
				ci.draw_line(c + Vector2(-36 + i * 36, -40 + y) * s, c + Vector2(-38 + i * 36, -30 + y) * s, Color(0.6, 0.85, 1.0, 0.8), 3.0 * s)
		"kuru":
			ci.draw_line(c + Vector2(-30, 20) * s, c + Vector2(30, -14) * s, Color(0.6, 0.38, 0.2), 14.0 * s)
			ci.draw_line(c + Vector2(4, 4) * s, c + Vector2(18, 22) * s, Color(0.55, 0.34, 0.18), 7.0 * s)
			_flame(ci, c + Vector2(0, -18) * s, 0.6 * s, col, t)
		"atilim":
			for i in 3:
				var x := -26.0 + i * 20.0
				ci.draw_polyline(PackedVector2Array([c + Vector2(x, -22) * s, c + Vector2(x + 18, 0) * s, c + Vector2(x, 22) * s]), Color(col.r, col.g, col.b, 0.4 + i * 0.3), 7.0 * s, true)
		"cekim":
			ci.draw_arc(c + Vector2(0, -4) * s, 24.0 * s, PI, TAU, 20, Color(1.0, 0.35, 0.3), 14.0 * s)
			ci.draw_rect(Rect2(c + Vector2(-31, -4) * s, Vector2(14, 22) * s), Color(1.0, 0.35, 0.3))
			ci.draw_rect(Rect2(c + Vector2(17, -4) * s, Vector2(14, 22) * s), Color(1.0, 0.35, 0.3))
			ci.draw_rect(Rect2(c + Vector2(-31, 12) * s, Vector2(14, 8) * s), w)
			ci.draw_rect(Rect2(c + Vector2(17, 12) * s, Vector2(14, 8) * s), w)
			for i in 3:
				ci.draw_circle(c + Vector2(-24 + i * 24, 40 - fmod(t * 30.0 + i * 8.0, 20.0)) * s, 4.0 * s, col)
		"buz":
			for i in 6:
				var a := i * TAU / 6.0 + t * 0.3
				var e := c + Vector2.from_angle(a) * 32.0 * s
				ci.draw_line(c, e, col, 5.0 * s, true)
				ci.draw_line(c + Vector2.from_angle(a) * 18.0 * s, c + Vector2.from_angle(a) * 18.0 * s + Vector2.from_angle(a + 0.8) * 10.0 * s, col, 3.0 * s, true)
			ci.draw_circle(c, 7.0 * s, w)
		"kese":
			ci.draw_circle(c + Vector2(0, 10) * s, 28.0 * s, Color(0.55, 0.32, 0.2))
			ci.draw_rect(Rect2(c + Vector2(-10, -24) * s, Vector2(20, 14) * s), Color(0.5, 0.3, 0.18))
			ci.draw_line(c + Vector2(-14, -12) * s, c + Vector2(14, -12) * s, col, 4.0 * s)
			ci.draw_circle(c + Vector2(0, 12) * s, 10.0 * s, Color(1.0, 0.6, 0.25, 0.7 + 0.3 * sin(t * 5.0)))
		"seri":
			for i in 3:
				ci.draw_arc(c, (14.0 + i * 11.0) * s, t * 2.0 + i, t * 2.0 + i + 3.6, 16, Color(col.r, col.g, col.b, 1.0 - i * 0.25), 5.0 * s, true)
			ci.draw_circle(c, 6.0 * s, w)
		"sabir":
			ci.draw_line(c + Vector2(-20, -32) * s, c + Vector2(20, -32) * s, w, 5.0 * s)
			ci.draw_line(c + Vector2(-20, 32) * s, c + Vector2(20, 32) * s, w, 5.0 * s)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -28) * s, c + Vector2(16, -28) * s, c, c]), Color(col.r, col.g, col.b, 0.5))
			ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(16, 28) * s, c + Vector2(-16, 28) * s]), col)
		"nefes":
			_flame(ci, c + Vector2(0, 6) * s, 0.85 * s, col, t)
			ci.draw_line(c + Vector2(-8, 4) * s, c + Vector2(8, 4) * s, w, 4.0 * s)
			ci.draw_line(c + Vector2(0, -4) * s, c + Vector2(0, 12) * s, w, 4.0 * s)
		_:
			_flame(ci, c, s, col, t)


static func _flame(ci: CanvasItem, c: Vector2, s: float, col: Color, t: float) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := i * TAU / 20.0
		var rr := 26.0 * (1.0 + 0.6 * maxf(0.0, -sin(a))) * (1.0 + 0.06 * sin(t * 9.0 + i))
		pts.append(c + Vector2(cos(a) * 24.0, sin(a) * rr) * s)
	ci.draw_colored_polygon(pts, col)
	ci.draw_circle(c + Vector2(0, 6) * s, 11.0 * s, Color(1.0, 0.95, 0.75))
