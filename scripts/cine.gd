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


## Köy evi: taş temel, ahşap duvar, karlı çatı, kapı, çerçeveli pencere (ışık 0..1)
static func house(ci: CanvasItem, base: Vector2, s: float, wall: Color, lit: float, smoke_t := -1.0, snow := 0.5) -> void:
	var w := 90.0 * s
	var hh := 62.0 * s
	# Yere düşen pencere ışığı
	if lit > 0.0:
		glow(ci, base + Vector2(0, 6.0 * s), 70.0 * s, Color(1.0, 0.6, 0.25, 0.3 * lit), 6)
	ci.draw_rect(Rect2(base.x - w * 0.5, base.y - hh, w, hh), wall)
	# Ahşap tahta çizgileri
	for i in 4:
		var yy := base.y - hh + (i + 1) * hh / 5.0
		ci.draw_line(Vector2(base.x - w * 0.5, yy), Vector2(base.x + w * 0.5, yy), wall.darkened(0.18), 1.5 * s)
	# Taş temel
	ci.draw_rect(Rect2(base.x - w * 0.54, base.y - 10.0 * s, w * 1.08, 10.0 * s), wall.darkened(0.35).lerp(Color(0.35, 0.33, 0.35), 0.3))
	# Çatı + saçak
	var roof := wall.darkened(0.35)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - w * 0.64, base.y - hh + 2.0 * s), Vector2(base.x, base.y - hh - 46.0 * s), Vector2(base.x + w * 0.64, base.y - hh + 2.0 * s)]), roof)
	if snow > 0.0:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - w * 0.5, base.y - hh - 8.0 * s), Vector2(base.x, base.y - hh - 48.0 * s), Vector2(base.x + w * 0.5, base.y - hh - 8.0 * s), Vector2(base.x + w * 0.3, base.y - hh - 14.0 * s), Vector2(base.x, base.y - hh - 38.0 * s), Vector2(base.x - w * 0.3, base.y - hh - 14.0 * s)]), Color(0.85, 0.9, 1.0, 0.75 * snow))
	ci.draw_rect(Rect2(base.x + w * 0.18, base.y - hh - 40.0 * s, 12.0 * s, 26.0 * s), roof)
	# Kapı
	ci.draw_rect(Rect2(base.x - w * 0.36, base.y - 34.0 * s, 18.0 * s, 24.0 * s), wall.darkened(0.45))
	ci.draw_circle(Vector2(base.x - w * 0.36 + 14.0 * s, base.y - 22.0 * s), 1.5 * s, Color(0.9, 0.7, 0.4, 0.6))
	# Pencere
	var win := Rect2(base.x - 2.0 * s, base.y - hh * 0.75, 26.0 * s, 22.0 * s)
	ci.draw_rect(win, Color(0.05, 0.05, 0.08))
	if lit > 0.0:
		glow(ci, win.get_center(), 60.0 * s, Color(1.0, 0.6, 0.2, 0.5 * lit), 6)
		ci.draw_rect(win, Color(1.0, 0.72, 0.3, lit))
	ci.draw_rect(win, wall.darkened(0.5), false, 2.5 * s)
	ci.draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), wall.darkened(0.5), 2.0 * s)
	ci.draw_line(Vector2(win.position.x, win.get_center().y), Vector2(win.end.x, win.get_center().y), wall.darkened(0.5), 2.0 * s)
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


## Nine: kambur, renkli şallı, başörtülü yaşlı kadın (yüzü sağa bakar).
## col = gece rengi: lit 0 tam siluet, 1 tam renk. hands = avuç ileri uzanır (0..1). warm = önden gelen sıcak ışık
static func grandma(ci: CanvasItem, base: Vector2, s: float, col: Color, hands: float, lit := 0.55, warm := 0.0) -> void:
	var k := clampf(lit, 0.0, 1.0)
	var coat := Color(0.32, 0.12, 0.1).lerp(col, 1.0 - k)
	var apron := Color(0.62, 0.52, 0.4).lerp(col, 1.0 - k)
	var shawl := Color(0.62, 0.16, 0.12).lerp(col, 1.0 - k)
	var scarf := Color(0.82, 0.6, 0.22).lerp(col, 1.0 - k)
	var skin := Color(0.88, 0.66, 0.52).lerp(col, 1.0 - k * 0.9)
	var ink := Color(0.25, 0.12, 0.1).lerp(col, 1.0 - k)
	# Baston (arkada)
	ci.draw_line(base + Vector2(-30, -100) * s, base + Vector2(-44, 0) * s, Color(0.3, 0.2, 0.12).lerp(col, 1.0 - k), 5.0 * s)
	# Etek / palto
	ci.draw_colored_polygon(_pp(base, s, [Vector2(-46, 0), Vector2(-38, -70), Vector2(-30, -120), Vector2(-12, -150),
		Vector2(18, -146), Vector2(34, -118), Vector2(38, -60), Vector2(48, 0)]), coat)
	# Etek kıvrımları
	for fx: float in [-24.0, -6.0, 14.0]:
		ci.draw_line(base + Vector2(fx, -60) * s, base + Vector2(fx - 4.0, 0) * s, coat.darkened(0.25), 2.0 * s)
	# Önlük
	ci.draw_colored_polygon(_pp(base, s, [Vector2(8, -100), Vector2(30, -98), Vector2(42, -40), Vector2(46, -2), Vector2(10, -2)]), apron)
	ci.draw_line(base + Vector2(12, -70) * s, base + Vector2(40, -70) * s, apron.darkened(0.2), 2.0 * s)
	# Şal: omuzlarda üçgen, kenarında desen
	ci.draw_colored_polygon(_pp(base, s, [Vector2(-34, -124), Vector2(-14, -152), Vector2(22, -150), Vector2(40, -122), Vector2(10, -88), Vector2(-26, -96)]), shawl)
	var edge := _pp(base, s, [Vector2(-26, -96), Vector2(10, -88), Vector2(40, -122)])
	ci.draw_polyline(edge, scarf.lerp(apron, 0.4), 3.0 * s, true)
	for i in 6:
		var q := Vector2(-20 + i * 9, -110 + absf(i - 3.0) * 3.0)
		ci.draw_circle(base + q * s, 1.8 * s, scarf)
	# Kol ve el
	var hand := base + Vector2(lerpf(30.0, 62.0, hands), lerpf(-96.0, -112.0, hands)) * s
	ci.draw_line(base + Vector2(20, -132) * s, hand, shawl.darkened(0.15), 14.0 * s)
	ci.draw_circle(hand, 8.0 * s, skin)
	# Yüz (profil): yanak, burun, kapalı gülen göz, ağız
	var fc := base + Vector2(20, -164) * s
	ci.draw_circle(fc, 17.0 * s, skin)
	ci.draw_colored_polygon(_pp(base, s, [Vector2(34, -168), Vector2(42, -158), Vector2(34, -156)]), skin)
	ci.draw_arc(base + Vector2(27, -167) * s, 3.5 * s, PI * 0.1, PI * 0.9, 6, ink, 1.6 * s)
	ci.draw_arc(base + Vector2(30, -152) * s, 4.0 * s, PI * 0.2, PI * 0.8, 6, ink, 1.4 * s)
	ci.draw_circle(base + Vector2(24, -158) * s, 3.5 * s, Color(0.95, 0.45, 0.4, 0.35 * k))
	# Başörtüsü: başın arkasını ve üstünü sarar, desenli
	ci.draw_colored_polygon(_pp(base, s, [Vector2(-12, -168), Vector2(0, -190), Vector2(22, -194), Vector2(38, -182),
		Vector2(36, -176), Vector2(18, -178), Vector2(10, -166), Vector2(8, -150), Vector2(-4, -144), Vector2(-16, -150)]), scarf)
	for q: Vector2 in [Vector2(4, -182), Vector2(16, -186), Vector2(-4, -166), Vector2(2, -156)]:
		ci.draw_circle(base + q * s, 2.0 * s, shawl)
	# Sıcak ışık: önden kenar parıltısı
	if warm > 0.0:
		ci.draw_arc(fc, 17.5 * s, -1.0, 1.0, 12, Color(1.0, 0.7, 0.35, 0.7 * warm), 2.5 * s)
		ci.draw_line(base + Vector2(38, -118) * s, base + Vector2(46, -2) * s, Color(1.0, 0.65, 0.3, 0.5 * warm), 2.5 * s)


static func _pp(base: Vector2, s: float, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Vector2 in pts:
		out.append(base + q * s)
	return out


## Sis: yavaş akan yumuşak bulut şeridi
static func fog(ci: CanvasItem, w: float, y: float, t: float, col: Color, speed := 12.0) -> void:
	for i in 7:
		var x := fposmod(i * 173.0 + t * speed * (0.7 + 0.1 * i), w + 400.0) - 200.0
		var r := 110.0 + 40.0 * sin(i * 1.7)
		glow(ci, Vector2(x, y + sin(i * 2.3) * 24.0), r, col, 8)


## Metin bandı: yazının arkasında aşağı doğru koyulaşan yumuşak zemin
static func text_band(ci: CanvasItem, w: float, y: float, hgt: float, a: float) -> void:
	if a <= 0.0:
		return
	grad(ci, Rect2(0, y - 60.0, w, 60.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45 * a))
	ci.draw_rect(Rect2(0, y, w, hgt), Color(0, 0, 0, 0.45 * a))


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


## Ayaz: buzdan dev kurt. dir = 1 sağa, -1 sola bakar. jaw = ağız açıklığı 0..1, a = görünürlük
const WOLF := [
	Vector2(-0.98, 0.02), Vector2(-0.86, -0.10), Vector2(-0.70, -0.17), Vector2(-0.50, -0.20),
	Vector2(-0.25, -0.20), Vector2(0.00, -0.24), Vector2(0.15, -0.30), Vector2(0.24, -0.40),
	Vector2(0.30, -0.50), Vector2(0.33, -0.63), Vector2(0.385, -0.53), Vector2(0.42, -0.64),
	Vector2(0.47, -0.50), Vector2(0.60, -0.46), Vector2(0.76, -0.42), Vector2(0.80, -0.39),
	Vector2(0.66, -0.35), Vector2(0.76, -0.30), Vector2(0.58, -0.28), Vector2(0.48, -0.24),
	Vector2(0.40, -0.12), Vector2(0.40, 0.0), Vector2(0.48, 0.14), Vector2(0.56, 0.30),
	Vector2(0.62, 0.35), Vector2(0.52, 0.37), Vector2(0.44, 0.21), Vector2(0.32, 0.07),
	Vector2(0.27, 0.30), Vector2(0.30, 0.37), Vector2(0.19, 0.38), Vector2(0.17, 0.10),
	Vector2(0.0, 0.06), Vector2(-0.25, 0.05), Vector2(-0.36, 0.16), Vector2(-0.32, 0.34),
	Vector2(-0.26, 0.39), Vector2(-0.37, 0.40), Vector2(-0.45, 0.23), Vector2(-0.52, 0.31),
	Vector2(-0.50, 0.39), Vector2(-0.61, 0.40), Vector2(-0.63, 0.18), Vector2(-0.67, 0.03),
	Vector2(-0.80, 0.07), Vector2(-0.92, 0.10),
]
const WOLF_SHARP := [9, 11, 15, 17, 24, 29, 36, 40]


static func wolf(ci: CanvasItem, c: Vector2, s: float, dir: float, jaw: float, a: float, t: float) -> void:
	if a <= 0.0:
		return
	var ctrl: Array[Vector2] = []
	for i in WOLF.size():
		var q: Vector2 = WOLF[i]
		if i == 17:
			q += Vector2(-0.03, 0.07) * jaw    # alt çene iner
		elif i == 16:
			q += Vector2(-0.03, 0.02) * jaw
		if i <= 2 or i >= 44:
			q.y += sin(t * 2.5 + i * 0.7) * 0.012   # kuyruk sallanır
		ctrl.append(q)
	# Yumuşak siluet: köşelerde (kulak, burun, pençe) keskin kalır, aralar Catmull-Rom ile yuvarlanır
	var pts := PackedVector2Array()
	var n := ctrl.size()
	for i in n:
		var p0: Vector2 = ctrl[(i - 1 + n) % n]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[(i + 1) % n]
		var p3: Vector2 = ctrl[(i + 2) % n]
		var sharp: bool = WOLF_SHARP.has(i) or WOLF_SHARP.has((i + 1) % n)
		var steps := 1 if sharp else 4
		for k in steps:
			var u := float(k) / float(steps)
			var q: Vector2
			if sharp:
				q = p1.lerp(p2, u)
			else:
				q = 0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u * u * u)
			pts.append(c + Vector2(q.x * dir, q.y) * s)
	# Soğuk hale
	glow(ci, c + Vector2(0.1 * dir, -0.1) * s, s * 0.95, Color(0.5, 0.75, 1.0, 0.25 * a), 14)
	ci.draw_colored_polygon(pts, Color(0.62, 0.8, 1.0, 0.55 * a))
	var inner := PackedVector2Array()
	var ctr := c + Vector2(0.05 * dir, -0.05) * s
	for p in pts:
		inner.append(ctr + (p - ctr) * 0.9)
	ci.draw_colored_polygon(inner, Color(0.16, 0.27, 0.48, 0.72 * a))
	# Boyun yelesi: buz telleri
	for k in 7:
		var b := c + Vector2((0.12 + k * 0.035) * dir, -0.24 - k * 0.025) * s
		var tip := b + Vector2(-0.07 * dir, 0.05 + 0.02 * sin(t * 3.0 + k)) * s
		ci.draw_line(b, tip, Color(0.8, 0.92, 1.0, 0.55 * a), maxf(2.0, s * 0.008), true)
	# Kenar ışığı
	var rim := pts.duplicate()
	rim.append(pts[0])
	ci.draw_polyline(rim, Color(0.85, 0.95, 1.0, 0.65 * a), maxf(2.0, s * 0.007), true)
	# Parlayan göz
	var eye := c + Vector2(0.56 * dir, -0.43) * s
	glow(ci, eye, s * 0.1, Color(0.4, 0.9, 1.0, 0.9 * a), 8)
	ci.draw_circle(eye, s * 0.016, Color(0.9, 1.0, 1.0, a))
	# Soluk: ağzından çıkan soğuk buhar
	if jaw > 0.1:
		var m := c + Vector2(0.76 * dir, -0.33) * s
		for k in 6:
			var ph := fposmod(t * 1.2 + k * 0.17, 1.0)
			ci.draw_circle(m + Vector2((0.05 + ph * 0.35) * dir, -ph * 0.06 + sin(k * 3.0) * 0.04) * s, s * (0.02 + ph * 0.05), Color(0.85, 0.95, 1.0, 0.35 * (1.0 - ph) * jaw * a))


## Yüz: kırpan gözler. mood 0 = sakin, 1 = mutlu (^ ^), blink 0..1 (1 = kapalı)
static func face(ci: CanvasItem, c: Vector2, s: float, mood: float, blink: float, look := Vector2.ZERO) -> void:
	var ink := Color(0.16, 0.05, 0.03, 0.95)
	for side: float in [-1.0, 1.0]:
		var e := c + Vector2(side * 7.5 * s, 0.0)
		if mood > 0.5:
			ci.draw_arc(e + Vector2(0, 2.0 * s), 4.2 * s, PI * 1.15, PI * 1.85, 8, ink, 2.2 * s)
			continue
		var ry := 5.8 * s * maxf(0.12, 1.0 - blink)
		var pts := PackedVector2Array()
		for i in 14:
			var a := TAU * float(i) / 14.0
			pts.append(e + Vector2(cos(a) * 4.6 * s, sin(a) * ry))
		ci.draw_colored_polygon(pts, Color(1.0, 0.98, 0.92))
		if blink < 0.6:
			var po := look * 1.6 * s
			ci.draw_circle(e + po, 2.7 * s, ink)
			ci.draw_circle(e + po + Vector2(-0.9, -1.1) * s, 0.9 * s, Color(1, 1, 1, 0.9))
	ci.draw_arc(c + Vector2(0, 8.5 * s), 3.2 * s, PI * 0.15, PI * 0.85, 8, ink, 1.6 * s)


## Yüzlü kıvılcım (yakın çekim): ember + yüz
static func hero(ci: CanvasItem, p: Vector2, s: float, t: float, mood := 0.0, blink := 0.0, look := Vector2.ZERO, col := Color(1.0, 0.55, 0.2)) -> void:
	ember(ci, p, s, t, col)
	face(ci, p + Vector2(0, -12.0 * s), s * 0.55, mood, blink, look)


## Nine'nin feneri: şapka, halka, cam gövde, kafes çubukları, taban. glow = içindeki ışık
static func lantern(ci: CanvasItem, base: Vector2, s: float, glow_k: float, metal := Color(0.16, 0.11, 0.09)) -> void:
	var gw := 70.0 * s
	var gh := 110.0 * s
	var top := base.y - 24.0 * s - gh
	if glow_k > 0.0:
		glow(ci, Vector2(base.x, top + gh * 0.55), 260.0 * s, Color(1.0, 0.6, 0.25, 0.55 * glow_k))
	# Taban
	ci.draw_rect(Rect2(base.x - gw * 0.62, base.y - 24.0 * s, gw * 1.24, 24.0 * s), metal)
	ci.draw_rect(Rect2(base.x - gw * 0.5, base.y - 30.0 * s, gw, 8.0 * s), metal.lightened(0.15))
	# Cam
	var glass := Rect2(base.x - gw * 0.5, top, gw, gh)
	ci.draw_rect(glass, Color(1.0, 0.75, 0.4, 0.12 + 0.18 * glow_k))
	ci.draw_rect(Rect2(glass.position + Vector2(6.0 * s, 6.0 * s), Vector2(6.0 * s, gh - 12.0 * s)), Color(1, 1, 1, 0.18))
	# Kafes çubukları
	for k in 3:
		var x := glass.position.x + gw * (0.0 + k * 0.5)
		ci.draw_line(Vector2(x, top), Vector2(x, top + gh), metal, 5.0 * s)
	# Şapka ve halka
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(base.x - gw * 0.68, top), Vector2(base.x - gw * 0.3, top - 34.0 * s),
		Vector2(base.x + gw * 0.3, top - 34.0 * s), Vector2(base.x + gw * 0.68, top)]), metal)
	ci.draw_rect(Rect2(base.x - gw * 0.15, top - 46.0 * s, gw * 0.3, 14.0 * s), metal)
	ci.draw_arc(Vector2(base.x, top - 62.0 * s), 18.0 * s, PI * 0.95, PI * 2.05, 16, metal, 5.0 * s)


## Güneş parçası: altın, ışınlı küçük kristal
static func shard(ci: CanvasItem, p: Vector2, s: float, a: float, t: float) -> void:
	if a <= 0.0:
		return
	glow(ci, p, 34.0 * s, Color(1.0, 0.8, 0.35, 0.6 * a), 8)
	var rot := t * 1.5 + p.x * 0.01
	var pts := PackedVector2Array()
	for i in 4:
		var ang := rot + i * PI * 0.5
		var r := (11.0 if i % 2 == 0 else 6.0) * s
		pts.append(p + Vector2(cos(ang), sin(ang)) * r)
	ci.draw_colored_polygon(pts, Color(1.0, 0.86, 0.4, a))
	ci.draw_circle(p, 2.6 * s, Color(1.0, 1.0, 0.9, a))
