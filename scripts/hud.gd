extends Control
## Üstteki ateş enerjisi çubuğu (değeri içinde) ve ateş seviyesi rozeti.

var temp: float = 100.0
var flash: float = 0.0
var top_inset: float = 0.0
var max_temp: float = 100.0
## Oyun sırasında mı (uyarı yazısı yalnızca oyunda)
var playing: bool = false
## Ateş seviyesi rozeti (0 = gizli)
var level: int = 0
var prog: float = -1.0          # bölüm ilerlemesi 0..1 (-1: gizli)
var marks: Array = []           # güneş parçası noktaları: [oran, alındı mı]
var bottom_inset: float = 0.0
## Isı = güç: kademe (0 = kapalı, 1/2/3 = puan çarpanı) ve atılım parıltısı
var power_tier: int = 0
var boost_k: float = 0.0
const POWER_TICKS := [0.40, 0.70]
## Patron çubuğu: kalan süre patronun canı gibi azalır (-1: gizli)
var boss_frac: float = -1.0
var boss_name := ""
var boss_col := Color(1, 0.5, 0.3)
var boss_phase := 1
var boss_intro := false
var _boss_shown := 0.0
var _font: Font = preload("res://fonts/Outfit_800ExtraBold.ttf")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


var _shown := 100.0      # görünen değer yumuşak akar
var _ghost := 100.0      # kayıp anında geride kalan açık renk parça
var _t := 0.0


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 2.5)
	_t += delta
	_shown = lerpf(_shown, temp, minf(1.0, delta * 12.0))
	# Girişte çubuk dolarak belirir, sonra kalan süreyi izler
	if boss_frac < 0.0:
		_boss_shown = 0.0
	else:
		_boss_shown = lerpf(_boss_shown, boss_frac, minf(1.0, delta * (3.0 if boss_intro else 10.0)))
	if temp >= _ghost:
		_ghost = temp
	else:
		_ghost = maxf(temp, _ghost - delta * max_temp * 0.35)
	queue_redraw()


func _draw() -> void:
	_sb_i = 0
	# Ateş enerjisi: solda alev rozeti, yanında parlak kapsül çubuk, değeri içinde
	var top := 38.0 + top_inset
	var badge_c := Vector2(66.0, top + 19.0)
	var r := Rect2(78.0, top, size.x - 78.0 - 36.0, 38.0)
	var f := clampf(_shown / max_temp, 0.0, 1.0)
	var fg := clampf(_ghost / max_temp, 0.0, 1.0)
	var cold := f < 0.25
	var pulse := absf(sin(_t * 6.0))
	var hot_a := Color(0.85, 0.2, 0.05)
	var hot_b := Color(1.0, 0.55, 0.12).lerp(Color(1.0, 0.86, 0.38), clampf((f - 0.5) / 0.5, 0.0, 1.0))
	if cold:
		hot_a = Color(0.2, 0.35, 0.8)
		hot_b = Color(0.45, 0.75, 1.0)
	# 4 enerji kademesi: 3 güçlü, 2 normal, 1 zayıf, 0 kritik
	var stage := 3 if f >= 0.75 else (2 if f >= 0.45 else (1 if f >= 0.25 else 0))
	if power_tier > 0:
		stage = 3 if f >= POWER_TICKS[1] else (2 if f >= POWER_TICKS[0] else (1 if f >= 0.25 else 0))
	if stage == 3 and playing:
		# Güçlü alev: çubuğun etrafında sıcak, nefes alan ışık
		var gl := 0.5 + 0.5 * sin(_t * 3.0)
		_box(r.grow(6.0 + 2.0 * gl), Color(1.0, 0.7, 0.3, 0.10 + 0.08 * gl), 25)
	# Gölge + koyu yuva + sıcak çerçeve
	_box(Rect2(r.position + Vector2(0, 4), r.size), Color(0, 0, 0, 0.35), 19)
	_box(r, Color(0.08, 0.04, 0.04, 0.78), 19)
	var inner := r.grow(-4.0)
	# Kayıp parçası (beyazımsı) ve dolgu (soldan sağa ısınan degrade)
	if fg > f + 0.005:
		_box(Rect2(inner.position, Vector2(maxf(inner.size.x * fg, 30.0), inner.size.y)), Color(1.0, 0.93, 0.85, 0.55), 15)
	if f > 0.0:
		var fw := maxf(inner.size.x * f, 30.0)
		_grad_capsule(Rect2(inner.position, Vector2(fw, inner.size.y)), hot_a, hot_b)
		# Parlak üst şerit
		_box(Rect2(inner.position + Vector2(8, 3), Vector2(maxf(fw - 16.0, 4.0), inner.size.y * 0.3)), Color(1, 1, 1, 0.22), 6)
		# Akan ışıltı
		var sx := inner.position.x + fposmod(_t * 220.0, fw + 120.0) - 60.0
		if sx > inner.position.x + 6.0 and sx < inner.position.x + fw - 10.0:
			draw_line(Vector2(sx, inner.position.y + 3), Vector2(sx - 14.0, inner.end.y - 3), Color(1, 1, 1, 0.28), 6.0, true)
	# Çeyrek çentikleri
	if power_tier > 0:
		# Kademe çentikleri: %40 (x2) ve %70 (x3), çubuğun üstünden ve altından taşan belirgin işaret
		for q: float in POWER_TICKS:
			var qx := inner.position.x + inner.size.x * q
			var on := f >= q
			draw_line(Vector2(qx, r.position.y - 4), Vector2(qx, r.end.y + 4), Color(0, 0, 0, 0.55), 4.0)
			draw_line(Vector2(qx, r.position.y - 3), Vector2(qx, r.end.y + 3), Color(1.0, 0.95, 0.8, 0.95) if on else Color(1, 1, 1, 0.45), 2.0)
	else:
		for q: float in [0.5, 0.75]:
			var qx := inner.position.x + inner.size.x * q
			draw_line(Vector2(qx, inner.position.y + 6), Vector2(qx, inner.end.y - 6), Color(0, 0, 0, 0.25), 2.0)
	var frame := Color(1.0, 0.78, 0.5, 0.45)
	if cold and playing:
		frame = Color(0.55, 0.8, 1.0, 0.5 + 0.5 * pulse)
	elif stage == 1 and playing:
		frame = Color(1.0, 0.55, 0.2, 0.45 + 0.35 * absf(sin(_t * 3.0)))
	_frame(r, frame, 19, 2.0)
	if flash > 0.0:
		_frame(r.grow(3.0), Color(1, 1, 1, flash * 0.8), 21, 3.0)
	# Rozet: koyu daire, sıcak halka, içinde alev
	draw_circle(badge_c + Vector2(0, 3), 31.0, Color(0, 0, 0, 0.35))
	draw_circle(badge_c, 30.0, Color(0.1, 0.05, 0.04, 0.95))
	draw_arc(badge_c, 30.0, 0.0, TAU, 40, Color(hot_b, 0.9), 3.0, true)
	draw_arc(badge_c, 30.0, -PI * 0.5, -PI * 0.5 + TAU * f, 40, Color(1.0, 0.95, 0.8, 0.9), 3.0, true)
	var fl := 0.75 + 0.25 * f + 0.05 * sin(_t * 9.0)
	_flame_icon(badge_c + Vector2(0, 2), 15.0 * fl, 36.0 * fl, hot_a.lerp(hot_b, 0.4), hot_b.lightened(0.35))
	# Yazılar
	var cold_warn := playing and cold
	var lbl := tr("ATEŞ ENERJİSİ")
	if cold_warn:
		lbl = tr("Soğuyorsun! Yakıt topla")
	elif playing:
		lbl = [tr("Soğuyorsun! Yakıt topla"), tr("ZAYIF ALEV"), tr("NORMAL ALEV"), tr("GÜÇLÜ ALEV")][stage]
		if power_tier > 0 and stage == 3:
			lbl = tr("ALEV")
	var la := (0.6 + 0.4 * pulse) if cold_warn else 0.92
	_text(Vector2(r.position.x + 22, r.position.y + 26), lbl, 17, Color(0.8, 0.93, 1.0, la) if cold_warn else Color(1, 0.97, 0.92, la), HORIZONTAL_ALIGNMENT_LEFT, -1)
	# Derece: dolu (açık sarı) çubukta da okunsun diye koyu küçük kapsülün içinde
	var dtxt := "%d°" % int(ceilf(temp))
	var dw := _font.get_string_size(dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	_box(Rect2(r.end.x - 16.0 - dw - 7.0, r.position.y + 6.0, dw + 14.0, r.size.y - 12.0), Color(0.1, 0.05, 0.04, 0.55 * clampf((f - 0.6) / 0.15, 0.0, 1.0)), 13)
	_text(Vector2(r.position.x, r.position.y + 27), dtxt, 21, Color(1, 1, 1, 0.97), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16)
	if power_tier > 0 and playing:
		_draw_tier_chip(r)
	# Ateş seviyesi rozeti: sağda, küçük alev simgesiyle
	if level > 0:
		var txt := tr("ATEŞ SV. %d") % level
		var tw := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var pr := Rect2(r.end.x - tw - 44, r.end.y + 10, tw + 44, 30)
		_box(pr, Color(0.22, 0.08, 0.04, 0.82), 15)
		_frame(pr, Color(1.0, 0.6, 0.3, 0.45), 15, 1.5)
		_flame_icon(pr.position + Vector2(18, 19), 6.0, 10.0, Color(1.0, 0.45, 0.12), Color(1.0, 0.85, 0.45))
		_text(pr.position + Vector2(32, 21), txt, 16, Color(1.0, 0.75, 0.45), HORIZONTAL_ALIGNMENT_LEFT, -1)
	if boss_frac >= 0.0:
		_draw_boss_bar()
	# Bölüm ilerlemesi: altta kapsül çizgi, parlayan baş, güneş parçası noktaları, bitiş bayrağı
	if prog >= 0.0:
		var by := size.y - 28.0 - bottom_inset
		var bx := 60.0
		var bw := size.x - 120.0
		var p := clampf(prog, 0.0, 1.0)
		_box(Rect2(bx - 4, by - 6, bw + 8, 12), Color(0, 0, 0, 0.4), 6)
		if p > 0.0:
			_grad_capsule(Rect2(bx - 2, by - 4, maxf(bw * p + 4.0, 8.0), 8), Color(0.9, 0.35, 0.1), Color(1.0, 0.8, 0.4))
		var hx := bx + bw * p
		draw_circle(Vector2(hx, by), 11.0, Color(1.0, 0.7, 0.3, 0.25))
		draw_circle(Vector2(hx, by), 5.5, Color(1.0, 0.95, 0.8))
		for m in marks:
			var mx: float = bx + bw * float(m[0])
			var got := bool(m[1])
			_diamond(Vector2(mx, by), 9.0, Color(1.0, 0.85, 0.35) if got else Color(0.18, 0.15, 0.18, 0.95))
			_diamond_frame(Vector2(mx, by), 9.0, Color(1.0, 0.85, 0.4, 0.9))
		# Bitiş: küçük bayrak
		var ex := bx + bw
		draw_line(Vector2(ex, by + 6), Vector2(ex, by - 22), Color(1, 1, 1, 0.8), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(ex, by - 22), Vector2(ex + 16, by - 17), Vector2(ex, by - 12)]), Color(1.0, 0.8, 0.4, 0.95))


func _grad_capsule(rr: Rect2, a: Color, b: Color) -> void:
	# Yuvarlak uçlu, soldan sağa degrade dolgu (köşe noktaları renk alır)
	var rad := rr.size.y * 0.5
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var n := 10
	for i in n + 1:
		var a1 := PI * 0.5 + PI * float(i) / float(n)
		pts.append(Vector2(rr.position.x + rad + cos(a1) * rad, rr.position.y + rad - sin(a1) * rad))
		cols.append(a)
	for i in n + 1:
		var a2 := -PI * 0.5 + PI * float(i) / float(n)
		pts.append(Vector2(rr.end.x - rad + cos(a2) * rad, rr.position.y + rad - sin(a2) * rad))
		cols.append(b)
	if rr.size.x < rad * 2.0 + 1.0:
		draw_circle(rr.get_center(), rad, a.lerp(b, 0.5))
		return
	draw_polygon(pts, cols)


## Her karede yeni StyleBox üretmek yerine havuzdan alınır (çizim anında kopyalanır, güvenli)
var _sb_pool: Array[StyleBoxFlat] = []
var _sb_i := 0


func _sb() -> StyleBoxFlat:
	if _sb_i >= _sb_pool.size():
		_sb_pool.append(StyleBoxFlat.new())
	var sb := _sb_pool[_sb_i]
	_sb_i += 1
	return sb


func _frame(rr: Rect2, c: Color, radius: int, wdt: float) -> void:
	var sb := _sb()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.draw_center = false
	sb.border_color = c
	sb.set_border_width_all(int(wdt))
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	draw_style_box(sb, rr)


func _flame_icon(c: Vector2, w: float, h: float, outer: Color, core: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var t := TAU * float(i) / 20.0
		pts.append(c + Vector2(w * sin(t) * sin(t * 0.5), -h * cos(t) * 0.5 + h * 0.05))
	draw_colored_polygon(pts, outer)
	var pts2 := PackedVector2Array()
	for i in 16:
		var t := TAU * float(i) / 16.0
		pts2.append(c + Vector2(w * 0.5 * sin(t) * sin(t * 0.5), -h * 0.5 * cos(t) * 0.5 + h * 0.22))
	draw_colored_polygon(pts2, core)


func _diamond(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.75, 0), c + Vector2(0, r), c + Vector2(-r * 0.75, 0)]), col)


func _diamond_frame(c: Vector2, r: float, col: Color) -> void:
	draw_polyline(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.75, 0), c + Vector2(0, r), c + Vector2(-r * 0.75, 0), c + Vector2(0, -r)]), col, 1.5, true)


func _box(r: Rect2, c: Color, radius: int) -> void:
	var sb := _sb()
	sb.bg_color = c
	sb.draw_center = true
	sb.border_color = Color(0.8, 0.8, 0.8)
	sb.set_border_width_all(0)
	sb.anti_aliasing = true
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, r)


func _text(pos: Vector2, txt: String, fs: int, c: Color, align: HorizontalAlignment, width: float) -> void:
	draw_string_outline(_font, pos, txt, align, width, fs, 5, Color(0, 0, 0, 0.6 * c.a))
	draw_string(_font, pos, txt, align, width, fs, c)


## Patron çubuğu: ekranın altında, patronun adı ve kalan "canı" (süre)
## Puan çarpanı rozeti: çubuğun altında solda "x1 / x2 / x3" (atılımda "x6")
func _draw_tier_chip(r: Rect2) -> void:
	var m := power_tier * (2 if boost_k > 0.0 else 1)
	var txt := "x%d" % m
	var hot := power_tier >= 3 or boost_k > 0.0
	var col := Color(1.0, 0.9, 0.55) if hot else (Color(1.0, 0.72, 0.4) if power_tier == 2 else Color(0.8, 0.8, 0.85))
	var tw := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	# Çubuğun içinde, derecenin solunda: duraklat düğmesi ve rozetlerle çakışmaz
	var pr := Rect2(r.end.x - 78.0 - (tw + 22.0), r.position.y + 5.0, tw + 22.0, r.size.y - 10.0)
	if hot:
		var gl := 0.5 + 0.5 * sin(_t * 6.0)
		_box(pr.grow(3.0 + 2.0 * gl), Color(1.0, 0.65, 0.25, 0.15 + 0.12 * gl + 0.25 * boost_k), 18)
	_box(pr, Color(0.22, 0.08, 0.04, 0.85) if power_tier > 1 else Color(0.1, 0.08, 0.1, 0.75), 16)
	_frame(pr, Color(col, 0.7), 16, 1.5)
	_text(pr.position + Vector2(11, 21), txt, 19, col, HORIZONTAL_ALIGNMENT_LEFT, -1)


func _draw_boss_bar() -> void:
	# Altta, ortada: üstteki puan ve duraklat düğmesiyle çakışmaz, sağdaki güneş düğmesine değmez
	var y := size.y - 66.0 - bottom_inset
	var bw := minf(440.0, size.x - 280.0)
	var br := Rect2((size.x - bw) * 0.5, y, bw, 16.0)
	var c := boss_col.lerp(Color(1.0, 0.3, 0.2), 0.6) if boss_phase == 2 else boss_col
	var pulse := 0.5 + 0.5 * sin(_t * 8.0)
	_text(Vector2(br.position.x, y - 8), boss_name.to_upper(), 18, Color(c.lightened(0.3), 0.95), HORIZONTAL_ALIGNMENT_CENTER, br.size.x)
	_box(br.grow(3.0), Color(0, 0, 0, 0.55), 10)
	var fw := br.size.x * clampf(_boss_shown, 0.0, 1.0)
	if fw > 2.0:
		_box(Rect2(br.position, Vector2(maxf(fw, 10.0), br.size.y)), Color(c.darkened(0.25), 0.95), 8)
		_box(Rect2(br.position + Vector2(2, 2), Vector2(maxf(fw - 4.0, 6.0), 5.0)), Color(c.lightened(0.45), 0.55), 3)
	if boss_phase == 2:
		_frame(br.grow(3.0), Color(1.0, 0.4, 0.3, 0.4 + 0.5 * pulse), 10, 2.0)
	else:
		_frame(br.grow(3.0), Color(c, 0.6), 10, 1.5)
	# Yarı yol işareti: 2. evrenin başladığı yer
	var mx := br.position.x + br.size.x * 0.5
	draw_line(Vector2(mx, y - 2), Vector2(mx, y + br.size.y + 2), Color(1, 1, 1, 0.5), 2.0)
