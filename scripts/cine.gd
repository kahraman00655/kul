extends RefCounted
## Sinematik sahneler için ortak çizim yardımcıları (giriş ve final).
## Hepsi statik: ci = çizim yapılan CanvasItem. Işık için yumuşak halkalar,
## derinlik için katmanlı siluetler, sinema hissi için siyah bantlar ve vinyet.

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")


## Dikey renk geçişi
static func grad(ci: CanvasItem, r: Rect2, top: Color, bot: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bot, bot]))


## Yumuşak ışık: iç içe saydam halkalar
static func glow(ci: CanvasItem, p: Vector2, r: float, col: Color, steps := 18) -> void:
	# Kare düşüşlü yarıçaplar: dışta seyrek, içte sık halka, bantlanma görünmez
	for i in steps:
		var k := 1.0 - float(i) / steps
		ci.draw_circle(p, r * k * k, Color(col.r, col.g, col.b, col.a / steps * 1.3))


## Dağ ya da tepe sırası: tohumla belirlenmiş yumuşak sırt çizgisi
static func ridge(ci: CanvasItem, w: float, base_y: float, amp: float, seed_k: float, col: Color, h: float, off := 0.0) -> void:
	var pts := PackedVector2Array()
	var n := 30
	for i in n + 1:
		var x := -20.0 + (w + 40.0) * i / n
		var u := (x + off) * 0.01
		var y := base_y - amp * (0.55 + 0.3 * sin(u * 1.3 + seed_k) + 0.15 * sin(u * 3.7 + seed_k * 2.0))
		pts.append(Vector2(x, y))
	pts.append(Vector2(w + 20.0, h + 10.0))
	pts.append(Vector2(-20.0, h + 10.0))
	ci.draw_colored_polygon(pts, col)


## Çam silueti (üç katlı)
static func pine(ci: CanvasItem, base: Vector2, s: float, col: Color, snow := 0.0) -> void:
	ci.draw_rect(Rect2(base.x - 4.0 * s, base.y - 16.0 * s, 8.0 * s, 16.0 * s), col)
	for i in 3:
		var y := base.y - 14.0 * s - i * 26.0 * s
		var hw := (34.0 - i * 9.0) * s
		ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - hw, y), Vector2(base.x, y - 42.0 * s), Vector2(base.x + hw, y)]), col)
		if snow > 0.0:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - hw * 0.45, y - 23.0 * s), Vector2(base.x, y - 42.0 * s), Vector2(base.x + hw * 0.45, y - 23.0 * s)]), Color(0.8, 0.86, 0.98, 0.32 * snow))


## Orman şeridi: çamlar yan yana, kaydırılabilir
static func forest(ci: CanvasItem, w: float, base_y: float, s: float, col: Color, seed_k: float, off := 0.0, snow := 0.0) -> void:
	var step := 46.0 * s
	var start := -fposmod(off, step) - step
	var i := int(floor(off / step))
	var x := start
	while x < w + step:
		var r := fposmod(sin((i + seed_k) * 12.9898) * 43758.5453, 1.0)
		pine(ci, Vector2(x + r * 14.0 * s, base_y + r * 8.0 * s), s * (0.75 + r * 0.5), col, snow)
		x += step
		i += 1


## Köy evi: duvar, çatı, baca, pencere (ışık 0..1)
static func house(ci: CanvasItem, base: Vector2, s: float, wall: Color, lit: float, smoke_t := -1.0) -> void:
	var w := 90.0 * s
	var hh := 62.0 * s
	ci.draw_rect(Rect2(base.x - w * 0.5, base.y - hh, w, hh), wall)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - w * 0.62, base.y - hh), Vector2(base.x, base.y - hh - 46.0 * s), Vector2(base.x + w * 0.62, base.y - hh)]), wall.darkened(0.25))
	ci.draw_rect(Rect2(base.x + w * 0.18, base.y - hh - 40.0 * s, 12.0 * s, 26.0 * s), wall.darkened(0.25))
	var win := Rect2(base.x - 14.0 * s, base.y - hh * 0.72, 28.0 * s, 24.0 * s)
	ci.draw_rect(win, Color(0.05, 0.05, 0.08))
	if lit > 0.0:
		glow(ci, win.get_center(), 60.0 * s, Color(1.0, 0.6, 0.2, 0.5 * lit), 6)
		ci.draw_rect(win, Color(1.0, 0.72, 0.3, lit))
		ci.draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), wall, 2.0 * s)
	if smoke_t >= 0.0 and lit > 0.3:
		for k in 5:
			var ph := fposmod(smoke_t * 0.5 + k * 0.2, 1.0)
			var sp := Vector2(base.x + w * 0.18 + 6.0 * s + sin(ph * 6.0 + k) * 10.0 * s, base.y - hh - 44.0 * s - ph * 90.0 * s)
			ci.draw_circle(sp, (6.0 + ph * 12.0) * s, Color(0.6, 0.55, 0.55, 0.25 * (1.0 - ph) * lit))


## Damla biçimli alev
static func flame(ci: CanvasItem, base: Vector2, w: float, h: float, col: Color, t: float) -> void:
	if w < 1.0 or h < 1.0:
		return
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		var x := w * sin(a) * sin(a * 0.5)
		var y := -h * 0.5 * cos(a)
		var k := (h * 0.5 - y) / h
		x += sin(t * 6.0 + base.x * 0.1) * w * 0.25 * k * k
		pts.append(base + Vector2(x, y - h * 0.5))
	ci.draw_colored_polygon(pts, col)


## Oyuncunun kıvılcımı: ışık halesi + üç katlı alev
static func ember(ci: CanvasItem, p: Vector2, s: float, t: float, col := Color(1.0, 0.55, 0.2)) -> void:
	glow(ci, p + Vector2(0, -10.0 * s), 70.0 * s, Color(col.r, col.g, col.b, 0.5))
	flame(ci, p, 16.0 * s, 40.0 * s, Color(col.r, col.g * 0.9, col.b, 0.95), t)
	flame(ci, p + Vector2(0, 4.0 * s), 10.0 * s, 26.0 * s, Color(1.0, 0.8, 0.35), t + 1.0)
	flame(ci, p + Vector2(0, 6.0 * s), 5.0 * s, 13.0 * s, Color(1.0, 0.97, 0.85), t + 2.0)


## Nine: kambur, şallı siluet. hands = avuç ileri uzanır (0..1)
static func grandma(ci: CanvasItem, base: Vector2, s: float, col: Color, hands: float) -> void:
	# Etek / gövde
	ci.draw_colored_polygon(PackedVector2Array([
		base + Vector2(-46, 0) * s, base + Vector2(-38, -70) * s, base + Vector2(-30, -120) * s,
		base + Vector2(-12, -150) * s, base + Vector2(18, -146) * s, base + Vector2(34, -118) * s,
		base + Vector2(38, -60) * s, base + Vector2(48, 0) * s]), col)
	# Baş ve başörtüsü (öne eğik)
	ci.draw_circle(base + Vector2(14, -166) * s, 22.0 * s, col)
	ci.draw_colored_polygon(PackedVector2Array([
		base + Vector2(-10, -170) * s, base + Vector2(8, -192) * s, base + Vector2(34, -186) * s,
		base + Vector2(40, -160) * s, base + Vector2(30, -140) * s, base + Vector2(-16, -140) * s]), col)
	# Kollar: avuçlar öne uzanır
	var hand := base + Vector2(lerpf(30.0, 62.0, hands), lerpf(-96.0, -112.0, hands)) * s
	ci.draw_line(base + Vector2(20, -132) * s, hand, col, 14.0 * s)
	ci.draw_circle(hand, 9.0 * s, col)
	# Baston
	ci.draw_line(base + Vector2(-30, -100) * s, base + Vector2(-44, 0) * s, col.darkened(0.2), 5.0 * s)


## Sinema bantları ve kenar kararması
static func frame(ci: CanvasItem, w: float, h: float, bars: float) -> void:
	for i in 10:
		var k := float(i) / 10.0
		var b := 30.0 + k * 140.0
		ci.draw_rect(Rect2(0, 0, w, b), Color(0, 0, 0, 0.035))
		ci.draw_rect(Rect2(0, h - b, w, b), Color(0, 0, 0, 0.035))
		ci.draw_rect(Rect2(0, 0, b * 0.6, h), Color(0, 0, 0, 0.03))
		ci.draw_rect(Rect2(w - b * 0.6, 0, b * 0.6, h), Color(0, 0, 0, 0.03))
	if bars > 0.0:
		ci.draw_rect(Rect2(0, 0, w, 90.0 * bars), Color.BLACK)
		ci.draw_rect(Rect2(0, h - 90.0 * bars, w, 90.0 * bars), Color.BLACK)


## Ortalanmış, gölgeli, satır satır beliren metin (daktilo değil, yumuşak açılma)
static func story_text(ci: CanvasItem, text: String, w: float, y: float, fs: int, a: float, col := Color(1.0, 0.93, 0.82)) -> void:
	if a <= 0.0 or text == "":
		return
	var lines := text.split("\n")
	for i in lines.size():
		var la := clampf(a * lines.size() - i * 0.6, 0.0, 1.0)
		if la <= 0.0:
			continue
		var f := fs
		var tw := Font600.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, f).x
		if tw > w - 70.0:
			f = int(f * (w - 70.0) / tw)
			tw = Font600.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, f).x
		var p := Vector2((w - tw) * 0.5, y + i * fs * 1.35 + (1.0 - la) * 10.0)
		ci.draw_string_outline(Font600, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, f, 10, Color(0, 0, 0, 0.55 * la))
		ci.draw_string(Font600, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, f, Color(col.r, col.g, col.b, la))


## Kar ya da kül tanesi alanı (tohumlu, zamanla akar)
static func flakes(ci: CanvasItem, w: float, h: float, t: float, n: int, col: Color, fall := 60.0, drift := -20.0, size := 2.5) -> void:
	for i in n:
		var r1 := fposmod(sin(i * 78.233) * 43758.5453, 1.0)
		var r2 := fposmod(sin(i * 12.9898) * 23421.631, 1.0)
		var x := fposmod(r1 * w + t * drift + sin(t * 0.8 + i) * 12.0, w)
		var y := fposmod(r2 * h + t * fall * (0.6 + r1 * 0.8), h)
		ci.draw_circle(Vector2(x, y), size * (0.6 + r2 * 0.8), Color(col.r, col.g, col.b, col.a * (0.4 + r1 * 0.6)))
