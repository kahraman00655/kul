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


## Yerel koordinattan ekrana (dir = 1 sağa bakar)
static func _wp(c: Vector2, s: float, dir: float, q: Vector2) -> Vector2:
	return c + Vector2(q.x * dir, q.y) * s


## Kapalı yumuşak eğri (Catmull-Rom), yerel noktalar
static func _smooth(pts: Array, steps := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var p0: Vector2 = pts[(i - 1 + n) % n]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[(i + 1) % n]
		var p3: Vector2 = pts[(i + 2) % n]
		for k in steps:
			var u := float(k) / float(steps)
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u * u * u))
	return out


## Yerel noktalardan dikey renk geçişli dolgu
static func _wfill(ci: CanvasItem, c: Vector2, s: float, dir: float, loc: PackedVector2Array, top: Color, bot: Color, y0: float, y1: float) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for q in loc:
		pts.append(_wp(c, s, dir, q))
		cols.append(top.lerp(bot, clampf((q.y - y0) / (y1 - y0), 0.0, 1.0)))
	ci.draw_polygon(pts, cols)


## Bacak: eklem noktaları boyunca incelen şerit + pati
static func _wleg(ci: CanvasItem, c: Vector2, s: float, dir: float, j: Array, wd: Array, top: Color, bot: Color) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in j.size():
		var a: Vector2 = j[maxi(i - 1, 0)]
		var b: Vector2 = j[mini(i + 1, j.size() - 1)]
		var tg := (b - a).normalized()
		var nr := Vector2(-tg.y, tg.x)
		left.append(j[i] + nr * float(wd[i]) * 0.5)
		right.append(j[i] - nr * float(wd[i]) * 0.5)
	right.reverse()
	left.append_array(right)
	_wfill(ci, c, s, dir, left, top, bot, -0.1, 0.4)
	var paw: Vector2 = j[j.size() - 1]
	var pp := PackedVector2Array()
	for i in 12:
		var an := PI + PI * float(i) / 11.0
		pp.append(paw + Vector2(0.025 + cos(an) * 0.045, sin(an) * 0.028))
	pp.append(paw + Vector2(0.07, 0.012))
	pp.append(paw + Vector2(-0.02, 0.012))
	_wfill(ci, c, s, dir, pp, top.lerp(bot, 0.6), bot, -0.1, 0.4)


## Ayaz: buzdan dev kurt, yandan. dir = 1 sağa, -1 sola bakar. jaw = ağız açıklığı 0..1, a = görünürlük.
## Parça parça çizilir: arka bacaklar, kuyruk, gövde, yele, ön bacaklar, baş (alt çene ayrı döner).
static func wolf(ci: CanvasItem, c: Vector2, s: float, dir: float, jaw: float, a: float, t: float) -> void:
	if a <= 0.0:
		return
	var br := sin(t * 2.0) * 0.006          # nefes
	var tw := sin(t * 2.4) * 0.05            # kuyruk sallanır
	var lite := Color(0.74, 0.88, 1.0, a)
	var mid := Color(0.36, 0.52, 0.8, a)
	var deep := Color(0.08, 0.11, 0.26, a)
	var far_top := Color(0.3, 0.42, 0.68, a)
	var far_bot := Color(0.05, 0.07, 0.18, a)
	glow(ci, _wp(c, s, dir, Vector2(0.0, -0.12)), s * 0.9, Color(0.45, 0.7, 1.0, 0.22 * a), 14)
	# Uzak bacaklar (koyu, biraz geride)
	_wleg(ci, c, s, dir, [Vector2(0.24, -0.07), Vector2(0.25, 0.07), Vector2(0.27, 0.272), Vector2(0.29, 0.38)], [0.1, 0.075, 0.05, 0.045], far_top, far_bot)
	_wleg(ci, c, s, dir, [Vector2(-0.28, -0.01), Vector2(-0.38, 0.218), Vector2(-0.34, 0.38)], [0.08, 0.055, 0.045], far_top, far_bot)
	# Kuyruk: gür, aşağı ve geriye kıvrılan buz fırçası
	var tail := [Vector2(-0.44, -0.27), Vector2(-0.6, -0.27 + tw * 0.3), Vector2(-0.78, -0.17 + tw), Vector2(-0.94, 0.01 + tw),
		Vector2(-0.88, 0.1 + tw), Vector2(-0.73, 0.02 + tw * 0.6), Vector2(-0.57, -0.07), Vector2(-0.44, -0.12)]
	_wfill(ci, c, s, dir, _smooth(tail), lite.lerp(mid, 0.25), deep, -0.25, 0.17)
	# Gövde: yuvarlak sağrı, derin göğüs, içe çekik karın
	var body := [Vector2(-0.5, -0.15), Vector2(-0.46, -0.29), Vector2(-0.3, -0.34), Vector2(-0.08, -0.36 - br), Vector2(0.12, -0.4 - br),
		Vector2(0.3, -0.37), Vector2(0.42, -0.21), Vector2(0.4, -0.03), Vector2(0.28, 0.06 + br), Vector2(0.12, 0.03),
		Vector2(-0.05, -0.05), Vector2(-0.25, -0.07), Vector2(-0.42, -0.01)]
	_wfill(ci, c, s, dir, _smooth(body), lite, deep, -0.39, 0.05)
	# Tüy dokusu: gövdede kısa koyu çizgiler
	for i in 10:
		var fx := -0.4 + i * 0.075
		var fy := -0.23 + 0.07 * sin(i * 2.3)
		ci.draw_line(_wp(c, s, dir, Vector2(fx, fy)), _wp(c, s, dir, Vector2(fx - 0.05, fy + 0.03)), Color(deep, 0.35 * a), maxf(1.5, s * 0.006), true)
	# Yakın arka bacak: güçlü uyluk, geriye kırılan topuk
	var thigh := [Vector2(-0.52, -0.17), Vector2(-0.38, -0.28), Vector2(-0.22, -0.17), Vector2(-0.24, 0.01), Vector2(-0.33, 0.09), Vector2(-0.48, 0.01)]
	_wleg(ci, c, s, dir, [Vector2(-0.32, 0.01), Vector2(-0.44, 0.218), Vector2(-0.4, 0.38)], [0.13, 0.075, 0.055], mid, deep)
	_wfill(ci, c, s, dir, _smooth(thigh), lite, deep, -0.39, 0.05)
	# Yele: boyun ve göğüste katman katman buz tüyleri
	var ruff := PackedVector2Array()
	var rc := Vector2(0.36, -0.27)
	var nr := 26
	for i in nr:
		var an := -PI * 0.9 + PI * 1.45 * float(i) / float(nr - 1)
		var rr := (0.2 if i % 2 == 0 else 0.18) + 0.006 * sin(t * 3.0 + i)
		ruff.append(rc + Vector2(cos(an) * rr, sin(an) * rr * 1.05) + Vector2(0.02 if i % 2 == 0 else 0.0, 0.0))
	ruff.append(Vector2(0.3, -0.01))
	ruff.append(Vector2(0.16, -0.19))
	_wfill(ci, c, s, dir, ruff, lite, mid, -0.42, 0.06)
	for i in 6:
		var an := -PI * 0.6 + i * 0.4
		var q0 := rc + Vector2(cos(an), sin(an)) * 0.08
		ci.draw_line(_wp(c, s, dir, q0), _wp(c, s, dir, q0 + Vector2(cos(an), sin(an)) * 0.08 + Vector2(-0.03, 0.02)), Color(mid, 0.6 * a), maxf(1.5, s * 0.007), true)
	# Yakın ön bacak
	_wleg(ci, c, s, dir, [Vector2(0.3, -0.09), Vector2(0.31, 0.07), Vector2(0.33, 0.272), Vector2(0.36, 0.38)], [0.14, 0.1, 0.065, 0.055], mid, deep)
	# Baş: alçak ve ileri uzanmış, kafa + üst çene; alt çene menteşede döner
	var hinge := Vector2(0.58, -0.33)
	var ja := jaw * 0.5
	var low := [Vector2(0.5, -0.32), Vector2(0.62, -0.33), Vector2(0.8, -0.325), Vector2(0.79, -0.28), Vector2(0.62, -0.26), Vector2(0.5, -0.27)]
	var lowr: Array = []
	for q: Vector2 in low:
		lowr.append(hinge + (q - hinge).rotated(ja))
	if jaw > 0.1:
		var tip_up := Vector2(0.86, -0.34)
		var tip_lo: Vector2 = lowr[2]
		_wfill(ci, c, s, dir, PackedVector2Array([hinge, tip_up, tip_lo]), Color(0.3, 0.05, 0.12, a), Color(0.1, 0.02, 0.08, a), -0.3, -0.15)
		for k in 4:
			var u := 0.3 + k * 0.18
			var up := hinge.lerp(tip_up, u)
			var lo := hinge.lerp(tip_lo, u)
			_wfill(ci, c, s, dir, PackedVector2Array([up + Vector2(-0.012, 0.0), up + Vector2(0.0, 0.035), up + Vector2(0.012, 0.0)]), Color(0.95, 0.98, 1.0, a), Color(0.8, 0.9, 1.0, a), -0.3, -0.2)
			_wfill(ci, c, s, dir, PackedVector2Array([lo + Vector2(-0.01, 0.0), lo + Vector2(0.0, -0.028), lo + Vector2(0.01, 0.0)]), Color(0.95, 0.98, 1.0, a), Color(0.8, 0.9, 1.0, a), -0.3, -0.15)
	_wfill(ci, c, s, dir, _smooth(lowr, 3), mid, deep, -0.27, -0.18)
	# Kulaklar (uzak kulak koyu)
	_wfill(ci, c, s, dir, PackedVector2Array([Vector2(0.42, -0.45), Vector2(0.41, -0.59), Vector2(0.49, -0.48)]), far_top, far_bot, -0.52, -0.38)
	var head := [Vector2(0.4, -0.37), Vector2(0.43, -0.47), Vector2(0.53, -0.51), Vector2(0.63, -0.46), Vector2(0.76, -0.405),
		Vector2(0.86, -0.375), Vector2(0.865, -0.34), Vector2(0.72, -0.32), Vector2(0.58, -0.315), Vector2(0.48, -0.28), Vector2(0.4, -0.31)]
	_wfill(ci, c, s, dir, _smooth(head, 4), lite, mid, -0.44, -0.22)
	_wfill(ci, c, s, dir, PackedVector2Array([Vector2(0.47, -0.48), Vector2(0.49, -0.63), Vector2(0.57, -0.49)]), lite, mid, -0.56, -0.4)
	_wfill(ci, c, s, dir, PackedVector2Array([Vector2(0.495, -0.49), Vector2(0.505, -0.58), Vector2(0.54, -0.49)]), Color(0.15, 0.2, 0.4, a), Color(0.25, 0.35, 0.6, a), -0.51, -0.42)
	# Yanak tüyleri
	for k in 3:
		var bq := Vector2(0.45 + k * 0.03, -0.24)
		ci.draw_line(_wp(c, s, dir, bq), _wp(c, s, dir, bq + Vector2(-0.05, 0.05)), Color(lite, 0.9 * a), maxf(2.0, s * 0.01), true)
	# Burun
	ci.draw_circle(_wp(c, s, dir, Vector2(0.855, -0.36)), s * 0.022, Color(0.03, 0.04, 0.1, a))
	ci.draw_circle(_wp(c, s, dir, Vector2(0.85, -0.367)), s * 0.007, Color(1, 1, 1, 0.5 * a))
	# Göz: kısık, öfkeli, parlayan; üstünde çatık kaş
	var eye := _wp(c, s, dir, Vector2(0.635, -0.425))
	glow(ci, eye, s * 0.07, Color(0.35, 0.9, 1.0, 0.9 * a), 8)
	ci.draw_colored_polygon(PackedVector2Array([_wp(c, s, dir, Vector2(0.6, -0.42)), _wp(c, s, dir, Vector2(0.635, -0.438)), _wp(c, s, dir, Vector2(0.672, -0.432)), _wp(c, s, dir, Vector2(0.64, -0.415))]), Color(0.85, 1.0, 1.0, a))
	ci.draw_line(_wp(c, s, dir, Vector2(0.585, -0.455)), _wp(c, s, dir, Vector2(0.68, -0.436)), Color(0.06, 0.1, 0.24, a), maxf(2.0, s * 0.011), true)
	# Ay ışığı: sırt ve kafa üstü
	var rim := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.46, -0.29), Vector2(-0.3, -0.34), Vector2(-0.08, -0.36 - br), Vector2(0.12, -0.4)]:
		rim.append(_wp(c, s, dir, q))
	ci.draw_polyline(rim, Color(0.92, 0.98, 1.0, 0.7 * a), maxf(2.0, s * 0.008), true)
	var rim2 := PackedVector2Array()
	for q: Vector2 in [Vector2(0.43, -0.47), Vector2(0.53, -0.51), Vector2(0.63, -0.46), Vector2(0.76, -0.405), Vector2(0.855, -0.38)]:
		rim2.append(_wp(c, s, dir, q))
	ci.draw_polyline(rim2, Color(0.92, 0.98, 1.0, 0.75 * a), maxf(2.0, s * 0.008), true)
	# Buz parıltıları
	for i in 6:
		var gq := Vector2(-0.38 + i * 0.13, -0.27 + 0.04 * sin(i * 2.0))
		var gl := 0.5 + 0.5 * sin(t * 3.0 + i * 1.7)
		ci.draw_circle(_wp(c, s, dir, gq), s * 0.006 * (0.6 + gl), Color(1, 1, 1, 0.7 * gl * a))
	# Soluk: ağzından çıkan soğuk buhar
	if jaw > 0.1:
		var m := _wp(c, s, dir, Vector2(0.86, -0.33))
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


## Elips noktaları (a0..a1 açı aralığı)
static func _ell(c: Vector2, rx: float, ry: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / float(n))
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


## Nine yakın çekim (önden): başörtülü, gözlüklü, aşağıdan fener ışığıyla aydınlanan yüz.
## look_down 0..1 göz kapakları iner, smile 0..1 gülümser (1 = gözler ^ ^), warm = fener ışığı
static func grandma_face(ci: CanvasItem, c: Vector2, s: float, t: float, look_down: float, smile: float, warm: float, blink := 0.0) -> void:
	var scarf := Color(0.56, 0.13, 0.1)
	var scarf_lit := Color(0.85, 0.32, 0.16)
	var gold := Color(0.95, 0.72, 0.3)
	var skin_d := Color(0.36, 0.22, 0.2)
	var skin_l := Color(0.98, 0.72, 0.52)
	var ink := Color(0.22, 0.1, 0.08)
	var breath := sin(t * 1.6) * 2.0 * s
	# Omuzlar / palto ve sarkan başörtüsü
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-150, 90) * s, c + Vector2(-330, 420) * s, c + Vector2(330, 420) * s, c + Vector2(150, 90) * s]), Color(0.16, 0.07, 0.07))
	var drape := PackedVector2Array([c + Vector2(-150, -10) * s, c + Vector2(-215, 330) * s, c + Vector2(-60, 300) * s, c + Vector2(0, 170) * s, c + Vector2(60, 300) * s, c + Vector2(215, 330) * s, c + Vector2(150, -10) * s])
	var dcols := PackedColorArray()
	for p in drape:
		dcols.append(scarf.lerp(scarf_lit, clampf((p.y - c.y) / (300.0 * s), 0.0, 1.0) * warm))
	ci.draw_polygon(drape, dcols)
	# Başörtüsünün arkası (baş çevresi)
	var back := _ell(c + Vector2(0, -12) * s + Vector2(0, breath), 168.0 * s, 186.0 * s, 0.0, TAU, 40)
	back.remove_at(back.size() - 1)
	ci.draw_colored_polygon(back, scarf)
	# Desen: altın benekler
	for i in 14:
		var a := PI * 0.95 + float(i) * PI * 1.1 / 13.0
		ci.draw_circle(c + Vector2(cos(a) * 150.0, sin(a) * 168.0 - 12.0) * s, 6.0 * s, Color(gold, 0.85))
	# Yüz: üst gölgede, alt fenerle aydınlık
	var fc := c + Vector2(0, 10) * s
	var face := _ell(fc, 112.0 * s, 138.0 * s, 0.0, TAU, 44)
	face.remove_at(face.size() - 1)
	var fcol := PackedColorArray()
	for p in face:
		fcol.append(skin_d.lerp(skin_l, clampf(0.25 + (p.y - fc.y) / (138.0 * s) * 0.55 + 0.35 * warm, 0.0, 1.0)))
	ci.draw_polygon(face, fcol)
	# Alttan sıcak ışık parıltısı (çene ve yanaklar)
	glow(ci, fc + Vector2(0, 110) * s, 140.0 * s, Color(1.0, 0.6, 0.25, 0.22 * warm), 10)
	# Alın bandı: başörtüsü alnı örter
	var band := _ell(fc + Vector2(0, -6) * s, 124.0 * s, 150.0 * s, PI, TAU, 24)
	var inner := _ell(fc + Vector2(0, -30) * s, 104.0 * s, 70.0 * s, TAU, PI, 24)
	band.append_array(inner)
	ci.draw_colored_polygon(band, scarf.lerp(scarf_lit, 0.25 * warm))
	ci.draw_polyline(_ell(fc + Vector2(0, -30) * s, 104.0 * s, 70.0 * s, PI * 1.05, PI * 1.95, 20), Color(gold, 0.9), 4.0 * s, true)
	# Gri saç telleri alnın altından görünür
	for k in 5:
		var hx := -60.0 + k * 30.0
		ci.draw_arc(fc + Vector2(hx, -86) * s, 18.0 * s, PI * 0.1, PI * 0.9, 8, Color(0.82, 0.8, 0.78), 5.0 * s, true)
	# Yanaklar
	for side: float in [-1.0, 1.0]:
		glow(ci, fc + Vector2(side * 62.0, 34.0) * s, 34.0 * s, Color(1.0, 0.45, 0.4, 0.35 + 0.15 * smile), 8)
	# Kaşlar (gri, yumuşak)
	for side: float in [-1.0, 1.0]:
		var bc := fc + Vector2(side * 44.0, -36.0 - 4.0 * smile) * s
		ci.draw_arc(bc, 26.0 * s, PI * 1.2, PI * 1.8, 10, Color(0.75, 0.72, 0.7), 6.0 * s, true)
	# Gözler
	var lid := clampf(maxf(look_down * 0.55, blink), 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		var ec := fc + Vector2(side * 44.0, -6.0) * s
		if smile > 0.6 and blink < 0.5:
			ci.draw_arc(ec + Vector2(0, 6) * s, 15.0 * s, PI * 1.15, PI * 1.85, 10, ink, 4.5 * s, true)
		else:
			var ry := 11.0 * s * (1.0 - lid * 0.85)
			var eye := _ell(ec, 17.0 * s, ry, 0.0, TAU, 18)
			eye.remove_at(eye.size() - 1)
			ci.draw_colored_polygon(eye, Color(0.97, 0.94, 0.9))
			if ry > 2.0 * s:
				var ip := ec + Vector2(0, (look_down * 4.0) * s)
				ci.draw_circle(ip, minf(8.5 * s, ry), Color(0.32, 0.2, 0.12))
				ci.draw_circle(ip, minf(4.5 * s, ry * 0.6), ink)
				ci.draw_circle(ip + Vector2(-3, -3) * s, 2.2 * s, Color(1, 1, 1, 0.9))
			# Üst kapak çizgisi
			ci.draw_polyline(_ell(ec, 18.0 * s, ry + 1.0 * s, PI * 1.05, PI * 1.95, 12), ink, 3.5 * s, true)
		# Kaz ayağı kırışıklıkları
		for k in 3:
			var wa := (-0.35 + k * 0.35)
			var w0 := ec + Vector2(side * 24.0, wa * 10.0) * s
			ci.draw_line(w0, w0 + Vector2(side * 12.0, wa * 9.0) * s, Color(ink, 0.35), 2.0 * s, true)
	# Yuvarlak gözlük: fener ışığını yansıtır
	for side: float in [-1.0, 1.0]:
		var gc := fc + Vector2(side * 44.0, -4.0) * s
		ci.draw_arc(gc, 30.0 * s, 0.0, TAU, 28, Color(0.85, 0.65, 0.3, 0.95), 3.5 * s, true)
		ci.draw_arc(gc, 24.0 * s, PI * 0.15, PI * 0.45, 6, Color(1.0, 0.85, 0.55, 0.5 * warm), 3.0 * s, true)
	ci.draw_arc(fc + Vector2(0, -2) * s, 15.0 * s, PI * 1.2, PI * 1.8, 8, Color(0.85, 0.65, 0.3, 0.95), 3.0 * s, true)
	# Burun
	ci.draw_arc(fc + Vector2(6, 22) * s, 14.0 * s, -PI * 0.1, PI * 0.6, 8, Color(ink, 0.45), 3.0 * s, true)
	ci.draw_circle(fc + Vector2(0, 38) * s, 11.0 * s, skin_l.lerp(skin_d, 0.15))
	ci.draw_circle(fc + Vector2(-4, 34) * s, 3.5 * s, Color(1, 1, 1, 0.25))
	# Gülümseme çizgileri ve ağız
	for side: float in [-1.0, 1.0]:
		ci.draw_arc(fc + Vector2(side * 40.0, 52.0) * s, 30.0 * s, PI * (0.5 - side * 0.25) - 0.4, PI * (0.5 - side * 0.25) + 0.4, 8, Color(ink, 0.25), 2.5 * s, true)
	var mw := 26.0 + 10.0 * smile
	ci.draw_arc(fc + Vector2(0, 62.0 - 6.0 * smile) * s, mw * s, PI * (0.25 - 0.05 * smile), PI * (0.75 + 0.05 * smile), 14, Color(0.5, 0.15, 0.12), 5.0 * s, true)
	# Çene altındaki düğüm
	ci.draw_colored_polygon(PackedVector2Array([fc + Vector2(-20, 130) * s, fc + Vector2(0, 148) * s, fc + Vector2(20, 130) * s, fc + Vector2(0, 118) * s]), scarf.lerp(scarf_lit, 0.5 * warm))
	ci.draw_colored_polygon(PackedVector2Array([fc + Vector2(-6, 142) * s, fc + Vector2(-34, 210) * s, fc + Vector2(-8, 200) * s]), scarf.lerp(scarf_lit, 0.6 * warm))
	ci.draw_colored_polygon(PackedVector2Array([fc + Vector2(6, 142) * s, fc + Vector2(30, 214) * s, fc + Vector2(8, 198) * s]), scarf.lerp(scarf_lit, 0.6 * warm))
