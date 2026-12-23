extends Node2D
## 1.88 yeni engeller (bölüm türleri). Hepsi önceden haber verir, ritimlidir ve her birinin
## görünen bir güvenli yolu vardır:
##  GEYSER   su fıskiyesi: yer kabarır, çizgi suyun çıkacağı yüksekliği gösterir (0,8 sn), sonra
##           yerden su sütunu fışkırır. Güvenli yol: çizginin üstü ya da su inmişken altı.
##  PENDULUM sallanan gülle (buz; Harabe'de taş): tavana zincirli, sabit ritimle sallanır. Yolu
##           noktalı yay olarak görünür. Güvenli yol: en alçak noktanın altı ya da gülle uzaktayken.
##  MILL     yel değirmeni: kulesi yere oturur, dört kanadı yavaşça döner. Güvenli yol: kanatların
##           üstü; cesur olan dönen kanatların arasından süzülür (kıl payı ödülü).
## main.gd kaydırır, çarpışmada ısı düşer; bu düğüm yalnızca konum, zaman ve çizimi tutar.

enum Kind { GEYSER, PENDULUM, MILL }

# --- Fıskiye
const GEYSER_W := 76.0       # su sütunu genişliği
const GEYSER_WARN := 0.8     # kabarma (uyarı) süresi
const GEYSER_RISE := 0.12    # su bu sürede tepeye çıkar
const GEYSER_UP := 0.85      # tepede kalma
const GEYSER_FALL := 0.35    # geri çekilme (hâlâ ıslatır)
const GEYSER_REST := 1.1     # iki fışkırma arası sessizlik
# --- Gülle
const BALL_R := 40.0
const SWING_A := 0.52        # en büyük açı (radyan)
# --- Değirmen
const BLADE_HW := 26.0       # yelken yarı genişliği (çizim)
const HUB_R := 30.0

const MAX_DT := 1.0 / 30.0   # main._process ile aynı kare sınırı

var kind: Kind = Kind.GEYSER
var used := false            # bu engel alevi bir kez vurdu
var passed := false          # alev geçti (bölüm derecesi için bir kez sayılır)
var near := false            # değirmen: alev kanat çemberinin içinden geçti
var stone := false           # gülle taş görünümlü (Harabe)
var ground := 1170.0
var top_y := 600.0           # fıskiye: suyun ulaşacağı yükseklik (dünya y)
var erupt_at := 1.0          # fıskiye: ilk fışkırma (doğuştan saniye)
var length := 600.0          # gülle zinciri / değirmen kanat boyu
var omega := 2.2             # gülle açısal hızı ya da değirmen dönüş hızı
var phase := 0.0
var _t := 0.0
var _hit_fx := 0.0
var _seeds := PackedFloat32Array()


func setup_geyser(x: float, ground_y: float, top: float, first_erupt: float) -> void:
	kind = Kind.GEYSER
	position = Vector2(x, ground_y)
	ground = ground_y
	top_y = top
	erupt_at = maxf(GEYSER_WARN + 0.1, first_erupt)
	_make_seeds(24)


## Gülle: düğümün yeri asma noktasıdır (tavanda)
func setup_pendulum(x: float, anchor_y: float, len_px: float, w: float, ph: float, is_stone: bool) -> void:
	kind = Kind.PENDULUM
	position = Vector2(x, anchor_y)
	length = len_px
	omega = w
	phase = ph
	stone = is_stone
	_make_seeds(12)


## Değirmen: düğümün yeri göbektir; kule göbekten yere iner
func setup_mill(x: float, hub_y: float, ground_y: float, blade: float, w: float) -> void:
	kind = Kind.MILL
	position = Vector2(x, hub_y)
	ground = ground_y
	length = blade
	omega = w
	phase = randf() * TAU
	_make_seeds(16)


func _make_seeds(n: int) -> void:
	_seeds.clear()
	for i in n:
		_seeds.append(randf())


func _process(delta: float) -> void:
	# 1.92: ana döngüyle aynı kare sınırı. Yoksa düşük fps'te ya da takılan karede engelin saati
	# dünyadan hızlı akar (fıskiye uyarısı kısalır, gülle zıplar)
	delta = minf(delta, MAX_DT)
	_t += delta
	_hit_fx = maxf(0.0, _hit_fx - delta * 2.0)
	queue_redraw()


func flash_hit() -> void:
	_hit_fx = 1.0


# ------------------------------------------------------------ fıskiye zamanı

func _cycle() -> float:
	return GEYSER_WARN + GEYSER_RISE + GEYSER_UP + GEYSER_FALL + GEYSER_REST


## Döngüdeki yer: 0 = sessiz, 1 = uyarı, 2 = fışkırma (yükselme + tepe + çekilme)
## İkinci değer evrenin içindeki saniye.
func geyser_state() -> Array:
	var first_warn := erupt_at - GEYSER_WARN
	if _t < first_warn:
		return [0, _t]
	var c := fposmod(_t - first_warn, _cycle())
	if c < GEYSER_WARN:
		return [1, c]
	c -= GEYSER_WARN
	if c < GEYSER_RISE + GEYSER_UP + GEYSER_FALL:
		return [2, c]
	return [0, c]


## Su sütununun şu anki tepe yüksekliği (dünya y). Su yoksa zemin.
func water_top() -> float:
	var st := geyser_state()
	if int(st[0]) != 2:
		return ground
	var c: float = st[1]
	var full := ground - top_y
	var k := 1.0
	if c < GEYSER_RISE:
		k = c / GEYSER_RISE
		k = 1.0 - (1.0 - k) * (1.0 - k)
	elif c > GEYSER_RISE + GEYSER_UP:
		k = 1.0 - (c - GEYSER_RISE - GEYSER_UP) / GEYSER_FALL
	return ground - full * clampf(k, 0.0, 1.0)


## Uyarı ilerlemesi 0..1 (çizim ve ses için)
func warn_k() -> float:
	var st := geyser_state()
	return float(st[1]) / GEYSER_WARN if int(st[0]) == 1 else 0.0


# ------------------------------------------------------------ gülle

func swing_angle() -> float:
	return SWING_A * sin(_t * omega + phase)


## Güllenin yeri (dünya koordinatı)
func ball_pos() -> Vector2:
	var a := swing_angle()
	return position + Vector2(sin(a), cos(a)) * length


func ball_vel() -> Vector2:
	var a := swing_angle()
	var da := SWING_A * omega * cos(_t * omega + phase)
	return Vector2(cos(a), -sin(a)) * length * da


## Güllenin ulaşabildiği en alçak nokta (gülle altı, dünya y)
func lowest_y() -> float:
	return position.y + length + BALL_R


func reach_x() -> float:
	return length * sin(SWING_A) + BALL_R


# ------------------------------------------------------------ değirmen

func blade_angle(i: int) -> float:
	return phase + _t * omega + TAU * i / 4.0


## Kanatların en üst noktası (dünya y)
func mill_top() -> float:
	return position.y - length - BLADE_HW


# ------------------------------------------------------------ ortak

## Alev bu engelin tehlikeli kısmına değiyor mu? (p: dünya koordinatı)
## Çarpışma çizimden biraz küçük: alev kenara sürtünürse affedilir.
func hits(p: Vector2) -> bool:
	if used:
		return false
	match kind:
		Kind.GEYSER:
			var wt := water_top()
			return wt < ground - 10.0 and absf(p.x - position.x) < GEYSER_W * 0.5 and p.y > wt + 14.0
		Kind.PENDULUM:
			return p.distance_to(ball_pos()) < BALL_R + 12.0
		Kind.MILL:
			var d := p - position
			if d.length() < HUB_R + 10.0:
				return true
			# Kule: göbekten yere inen, aşağı doğru genişleyen gövde
			if d.y > HUB_R and p.y < ground:
				var k := clampf(d.y / maxf(ground - position.y, 1.0), 0.0, 1.0)
				if absf(d.x) < lerpf(26.0, 56.0, k):
					return true
			if d.length() > length + 4.0:
				return false
			for i in 4:
				var a := blade_angle(i)
				var dir := Vector2(cos(a), sin(a))
				var along := d.dot(dir)
				if along < length * 0.12 or along > length:
					continue
				# 1.92: yelken göbeğe doğru daralır (çizimde 0,7 genişlik); çarpışma da daralsın
				var k := clampf((along - length * 0.16) / (length * 0.84), 0.0, 1.0)
				if absf(d.dot(dir.orthogonal())) < BLADE_HW * lerpf(0.7, 1.0, k) + 8.0:
					return true
	return false


## Bu engel alevin arkasında kaldı mı (bir daha tehlike yok)
func behind(fx: float) -> bool:
	match kind:
		Kind.GEYSER:
			return position.x + GEYSER_W * 0.5 < fx - 30.0
		Kind.PENDULUM:
			return position.x + reach_x() < fx - 30.0
		Kind.MILL:
			return position.x + length + BLADE_HW < fx - 30.0
	return true


func left_edge() -> float:
	match kind:
		Kind.PENDULUM:
			return position.x - reach_x()
		Kind.MILL:
			return position.x - length - BLADE_HW
	return position.x - GEYSER_W * 0.5


func right_edge() -> float:
	match kind:
		Kind.PENDULUM:
			return position.x + reach_x()
		Kind.MILL:
			return position.x + length + BLADE_HW
	return position.x + GEYSER_W * 0.5


## Test oyuncusu için güvenli yükseklik (dünya y). -1 = karışma.
func safe_y(play_top: float) -> float:
	match kind:
		Kind.GEYSER:
			return maxf(play_top + 70.0, top_y - 110.0)
		Kind.PENDULUM:
			return minf(ground - 150.0, lowest_y() + 120.0)
		Kind.MILL:
			return maxf(play_top + 60.0, mill_top() - 95.0)
	return -1.0


func _draw() -> void:
	match kind:
		Kind.GEYSER:
			_draw_geyser()
		Kind.PENDULUM:
			_draw_pendulum()
		Kind.MILL:
			_draw_mill()


# ------------------------------------------------------------ çizim: fıskiye
# Yerel koordinat: (0,0) zeminde, fıskiyenin ağzı.

func _draw_geyser() -> void:
	var st := geyser_state()
	var ph: int = st[0]
	var wk := warn_k()
	var shake := (sin(_t * 70.0) * 2.5 * wk) if ph == 1 else 0.0
	var h := ground - top_y
	# Uyarı: suyun çıkacağı yer ve yükseklik. Hayalet sütun + yanıp sönen yükseklik çizgisi.
	if ph == 1:
		var blink := 0.5 + 0.5 * sin(_t * (14.0 + 20.0 * wk))
		draw_rect(Rect2(-GEYSER_W * 0.5, -h, GEYSER_W, h), Color(0.55, 0.8, 1.0, 0.05 + 0.1 * wk))
		var my := -h
		var mc := Color(0.75, 0.92, 1.0, 0.45 + 0.5 * blink)
		# Kesik çizgi
		var x0 := -GEYSER_W * 0.5 - 34.0
		while x0 < GEYSER_W * 0.5 + 34.0:
			draw_line(Vector2(x0, my), Vector2(minf(x0 + 12.0, GEYSER_W * 0.5 + 34.0), my), mc, 3.0)
			x0 += 20.0
		# Yukarı bakan iki ok: su buraya kadar çıkar
		for sx: float in [-GEYSER_W * 0.5 - 18.0, GEYSER_W * 0.5 + 18.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(sx - 9, my + 16), Vector2(sx, my + 4), Vector2(sx + 9, my + 16)]), mc)
		# Ağızdan fışkıran damlacıklar, uyarı ilerledikçe yükselir
		for i in 6:
			var s := _seeds[i]
			var k := fposmod(_t * (2.2 + s) + s * 3.0, 1.0)
			var hy := -(20.0 + 90.0 * wk) * k
			draw_circle(Vector2((s - 0.5) * 40.0 + shake, hy), 3.5 * (1.0 - k) + 1.0, Color(0.75, 0.9, 1.0, 0.8 * (1.0 - k)))
	elif ph == 2:
		_draw_water_column(ground - water_top())
	# Buhar: her zaman hafif, uyarıda yoğun
	for i in 5:
		var s := _seeds[i + 6]
		var k := fposmod(_t * (0.35 + s * 0.2) + s, 1.0)
		var r := 10.0 + 22.0 * k + 14.0 * wk
		var a := (0.12 + 0.2 * wk) * (1.0 - k)
		draw_circle(Vector2((s - 0.5) * 50.0 + sin(_t + i) * 8.0, -20.0 - 110.0 * k), r, Color(0.88, 0.92, 0.95, a))
	_draw_vent(shake, wk)


func _draw_vent(shake: float, wk: float) -> void:
	# Islak, mineralli taş höyük: koyu gövde, açık kenar, ortada su dolu ağız
	var dark := Color(0.17, 0.19, 0.22)
	var mid := Color(0.27, 0.3, 0.34)
	var crust := Color(0.78, 0.86, 0.85)
	var o := Vector2(shake, 0.0)
	var mound := PackedVector2Array([Vector2(-74, 6), Vector2(-60, -12), Vector2(-38, -28), Vector2(-16, -34),
		Vector2(16, -34), Vector2(38, -28), Vector2(60, -12), Vector2(74, 6)])
	for i in mound.size():
		mound[i] += o
	draw_colored_polygon(mound, dark)
	# Işık alan sol yamaç
	draw_colored_polygon(PackedVector2Array([Vector2(-74, 6) + o, Vector2(-60, -12) + o, Vector2(-38, -28) + o,
		Vector2(-16, -34) + o, Vector2(-20, -24) + o, Vector2(-44, -14) + o]), mid)
	draw_polyline(mound, crust.darkened(0.25), 2.0, true)
	# Ağız: mineral kabuklu dudak ve içinde kaynayan su
	draw_circle(Vector2(0, -32) + o, 25.0, crust.darkened(0.15))
	draw_circle(Vector2(0, -32) + o, 19.0, Color(0.1, 0.16, 0.22))
	var glow := 0.4 + 0.6 * wk
	draw_circle(Vector2(0, -31) + o, 14.0, Color(0.35, 0.65, 0.9, 0.55 + 0.4 * wk))
	for i in 3:
		var bx := sin(_t * (5.0 + i) + i * 2.0) * 7.0
		draw_circle(Vector2(bx, -33 - i * 2.0) + o, 3.0 + 2.0 * glow * float(i % 2), Color(0.85, 0.95, 1.0, 0.7))
	# Yamaçtaki mineral izleri (su akıntısı)
	for sx: float in [-48.0, -26.0, 30.0, 52.0]:
		draw_line(Vector2(sx, -22.0 + absf(sx) * 0.2) + o, Vector2(sx * 1.1, 2) + o, Color(0.7, 0.8, 0.82, 0.35), 2.0)


func _draw_water_column(hh: float) -> void:
	if hh < 2.0:
		return
	var hw := GEYSER_W * 0.5
	# Dalgalı iki kenar: su hiç durmuyor
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := 12
	for i in n + 1:
		var k := float(i) / n
		var y := -hh * k
		var wob := sin(_t * 18.0 + k * 9.0) * 4.0
		var bulge := (1.0 - k) * 8.0   # tabanda biraz geniş
		left.append(Vector2(-hw - bulge + wob, y))
		right.append(Vector2(hw + bulge + sin(_t * 16.0 + k * 7.0 + 1.0) * 4.0, y))
	var poly := PackedVector2Array(left)
	for i in range(right.size() - 1, -1, -1):
		poly.append(right[i])
	# Dış hale
	draw_rect(Rect2(-hw - 22.0, -hh, (hw + 22.0) * 2.0, hh), Color(0.5, 0.78, 1.0, 0.1))
	draw_colored_polygon(poly, Color(0.38, 0.66, 0.95, 0.82))
	# Gölgeli sağ yarı, parlak orta çekirdek
	draw_rect(Rect2(hw * 0.25, -hh, hw * 0.6, hh), Color(0.22, 0.45, 0.78, 0.45))
	draw_rect(Rect2(-hw * 0.35, -hh, hw * 0.4, hh), Color(0.85, 0.95, 1.0, 0.55))
	# Akış çizgileri: yukarı hızla kayan beyaz çizgiler
	for i in 8:
		var s := _seeds[i]
		var x := (s - 0.5) * GEYSER_W * 0.8
		var y := -fposmod(s * 700.0 + _t * 900.0, hh)
		draw_line(Vector2(x, y), Vector2(x, minf(0.0, y + 34.0)), Color(1, 1, 1, 0.5), 2.0)
	draw_polyline(left, Color(0.85, 0.95, 1.0, 0.85), 2.5, true)
	draw_polyline(right, Color(0.6, 0.82, 1.0, 0.7), 2.0, true)
	# Köpüklü tepe ve saçılan damlalar
	var top := Vector2(0, -hh)
	for i in 7:
		var a := PI + PI * i / 6.0
		var r := 15.0 + 5.0 * sin(_t * 12.0 + i)
		draw_circle(top + Vector2(cos(a) * hw * 0.9, sin(a) * 10.0), r, Color(0.92, 0.97, 1.0, 0.95))
	for i in 10:
		var s := _seeds[i + 10]
		var k := fposmod(_t * 1.6 + s, 1.0)
		var dx := (s - 0.5) * 2.0 * (40.0 + 60.0 * k)
		var dy := -30.0 * sin(k * PI) + 80.0 * k * k
		draw_circle(top + Vector2(dx, dy), 4.0 * (1.0 - k) + 1.5, Color(0.8, 0.92, 1.0, 0.85 * (1.0 - k)))


# ------------------------------------------------------------ çizim: gülle
# Yerel koordinat: (0,0) asma noktası.

func _draw_pendulum() -> void:
	var ink := Color(0.12, 0.13, 0.17)
	# Yolu: noktalı yay (güllenin nereye kadar gideceği hep görünür)
	var n := 22
	for i in n + 1:
		var a := lerpf(-SWING_A, SWING_A, float(i) / n)
		var q := Vector2(sin(a), cos(a)) * length
		draw_circle(q, 3.5, Color(0.85, 0.93, 1.0, 0.3) if not stone else Color(1.0, 0.72, 0.45, 0.32))
	# En alçak noktanın altı güvenli: altında küçük çentik
	var low := Vector2(0, length + BALL_R + 10.0)
	draw_line(low + Vector2(-26, 0), low + Vector2(26, 0), Color(1, 1, 1, 0.14), 2.0)
	# Tavan bağlantısı: taş/demir kenet
	draw_colored_polygon(PackedVector2Array([Vector2(-30, -26), Vector2(30, -26), Vector2(20, 4), Vector2(-20, 4)]), ink)
	draw_line(Vector2(-30, -26), Vector2(30, -26), Color(0.4, 0.42, 0.48), 3.0)
	draw_circle(Vector2.ZERO, 8.0, Color(0.3, 0.32, 0.38))
	draw_circle(Vector2(-2, -2), 3.0, Color(0.6, 0.62, 0.68))
	var bp := ball_pos() - position
	var a := swing_angle()
	var dir := Vector2(sin(a), cos(a))
	# Zincir: sıra sıra halkalar (biri düz, biri yan)
	var links := int((length - BALL_R) / 16.0)
	for i in links:
		var c := dir * (10.0 + i * 16.0)
		if i % 2 == 0:
			draw_set_transform(c, -a, Vector2(1.0, 1.7))
			draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 10, ink, 3.5, true)
			draw_arc(Vector2.ZERO, 5.0, PI * 1.1, PI * 1.6, 5, Color(0.55, 0.58, 0.65), 1.5, true)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_line(c - dir * 7.0, c + dir * 7.0, ink, 4.0, true)
			draw_line(c - dir * 6.0 + Vector2(-1, 0), c + dir * 6.0 + Vector2(-1, 0), Color(0.5, 0.52, 0.58), 1.5, true)
	# Hız izi: hızlıyken arkasında soluk kopyalar
	var v := ball_vel()
	var sp := v.length()
	if sp > 250.0:
		var back := -v.normalized()
		for i in 3:
			var k := (i + 1) / 3.0
			draw_circle(bp + back * k * minf(70.0, sp * 0.06), BALL_R * (1.0 - 0.15 * k),
				(Color(0.75, 0.88, 1.0) if not stone else Color(0.5, 0.4, 0.34)) * Color(1, 1, 1, 0.13 * (1.0 - k * 0.6)))
	if stone:
		_draw_stone_ball(bp, a)
	else:
		_draw_ice_ball(bp, a)


func _draw_ice_ball(c: Vector2, rot: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	# Soğuk hale
	for i in 3:
		draw_circle(c, BALL_R + 24.0 - i * 8.0, Color(0.55, 0.8, 1.0, 0.05 + 0.03 * i + 0.03 * pulse))
	# Buz dikenleri: gülleyle birlikte döner
	for i in 8:
		var ang := -rot * 2.0 + TAU * i / 8.0
		var d := Vector2(cos(ang), sin(ang))
		var L := BALL_R + (14.0 if i % 2 == 0 else 9.0)
		var pts := PackedVector2Array([c + d * (BALL_R - 4.0) + d.orthogonal() * 7.0, c + d * L, c + d * (BALL_R - 4.0) - d.orthogonal() * 7.0])
		draw_colored_polygon(pts, Color(0.82, 0.93, 1.0))
		draw_line(pts[0], pts[1], Color(0.45, 0.65, 0.9), 1.5, true)
	# Gövde: demir çekirdek üstünde kalın buz kabuğu
	draw_circle(c, BALL_R, Color(0.36, 0.55, 0.78))
	draw_circle(c + Vector2(-5, -5), BALL_R - 5.0, Color(0.62, 0.8, 0.96))
	draw_circle(c + Vector2(-10, -11), BALL_R * 0.5, Color(0.8, 0.92, 1.0))
	# Çatlaklar
	draw_line(c + Vector2(4, -6), c + Vector2(20, 10), Color(0.3, 0.48, 0.72, 0.8), 2.0, true)
	draw_line(c + Vector2(12, 2), c + Vector2(24, -4), Color(0.3, 0.48, 0.72, 0.8), 1.5, true)
	draw_arc(c, BALL_R, 0.0, TAU, 36, Color(0.18, 0.3, 0.5), 3.0, true)
	draw_circle(c + Vector2(-16, -18), 6.0, Color(1, 1, 1, 0.85))
	if _hit_fx > 0.0:
		draw_circle(c, BALL_R + 4.0, Color(1, 1, 1, 0.5 * _hit_fx))


func _draw_stone_ball(c: Vector2, rot: float) -> void:
	var body := Color(0.4, 0.32, 0.27)
	var lit := Color(0.6, 0.48, 0.4)
	# Sıcak hale: koyu harabe zemininde de seçilsin
	for i in 3:
		draw_circle(c, BALL_R + 22.0 - i * 7.0, Color(1.0, 0.55, 0.25, 0.05 + 0.025 * i))
	# Taş çıkıntılar (dikensiz, küt)
	for i in 6:
		var ang := -rot * 2.0 + TAU * i / 6.0
		draw_circle(c + Vector2(cos(ang), sin(ang)) * (BALL_R - 2.0), 11.0, body.darkened(0.2))
	draw_circle(c, BALL_R, body)
	draw_circle(c + Vector2(-6, -6), BALL_R - 9.0, lit)
	draw_circle(c + Vector2(-12, -12), BALL_R * 0.35, lit.lightened(0.15))
	# İçinde sönük kor olan çatlak (eski ocak taşı)
	var g := 0.5 + 0.5 * sin(_t * 5.0)
	draw_polyline(PackedVector2Array([c + Vector2(-14, 8), c + Vector2(-2, 2), c + Vector2(6, 14), c + Vector2(18, 8)]),
		Color(1.0, 0.5, 0.2, 0.45 + 0.3 * g), 2.5, true)
	draw_arc(c, BALL_R, 0.0, TAU, 36, Color(0.15, 0.1, 0.08), 3.0, true)
	# Işık alan üst kenar: pillar kayalarındaki gibi sıcak bir çizgi
	draw_arc(c, BALL_R - 2.0, PI * 1.05, PI * 1.6, 12, Color(1.0, 0.7, 0.4, 0.8), 2.5, true)
	if _hit_fx > 0.0:
		draw_circle(c, BALL_R + 4.0, Color(1, 0.9, 0.8, 0.5 * _hit_fx))


# ------------------------------------------------------------ çizim: değirmen
# Yerel koordinat: (0,0) göbek.

func _draw_mill() -> void:
	var wood := Color(0.2, 0.14, 0.11)
	var wood_lit := Color(0.38, 0.27, 0.2)
	var gh := ground - position.y
	# Kanat çemberi: dönen kanatların süpürdüğü alan (belli belirsiz)
	draw_circle(Vector2.ZERO, length + BLADE_HW, Color(0.9, 0.85, 0.75, 0.04))
	draw_arc(Vector2.ZERO, length + BLADE_HW * 0.6, 0.0, TAU, 64, Color(1.0, 0.85, 0.6, 0.14), 2.0, true)
	# Kule: aşağı doğru genişleyen taş gövde, sol yanı ışık alır
	var tower := PackedVector2Array([Vector2(-24, 10), Vector2(24, 10), Vector2(56, gh + 10.0), Vector2(-56, gh + 10.0)])
	draw_colored_polygon(tower, Color(0.24, 0.2, 0.19))
	draw_colored_polygon(PackedVector2Array([Vector2(-24, 10), Vector2(-12, 10), Vector2(-36, gh + 10.0), Vector2(-56, gh + 10.0)]), Color(0.36, 0.3, 0.27))
	# Taş sıraları
	var rows := int(gh / 46.0)
	for i in range(1, rows + 1):
		var y := i * 46.0
		var k := y / gh
		var hw := lerpf(24.0, 56.0, k)
		draw_line(Vector2(-hw + 3, y), Vector2(hw - 3, y), Color(0.14, 0.11, 0.1), 2.0)
	draw_line(Vector2(24, 10), Vector2(56, gh + 10.0), Color(0.1, 0.08, 0.07), 3.0)
	# Kor ışıklı küçük pencere ve kapı (içeride hâlâ bir ocak yanıyor)
	var fl := 0.75 + 0.25 * sin(_t * 9.0) * sin(_t * 3.7)
	var wy := gh * 0.38
	draw_rect(Rect2(-9, wy - 12, 18, 22), Color(0.08, 0.05, 0.04))
	draw_rect(Rect2(-7, wy - 10, 14, 18), Color(1.0, 0.6, 0.22, 0.85 * fl))
	draw_line(Vector2(0, wy - 10), Vector2(0, wy + 8), Color(0.08, 0.05, 0.04), 2.0)
	draw_circle(Vector2(0, wy), 26.0, Color(1.0, 0.55, 0.2, 0.08 * fl))
	draw_colored_polygon(PackedVector2Array([Vector2(-16, gh + 10.0), Vector2(-16, gh - 30.0), Vector2(0, gh - 42.0), Vector2(16, gh - 30.0), Vector2(16, gh + 10.0)]), Color(0.08, 0.05, 0.04))
	# Çatı (göbeğin arkasında)
	draw_colored_polygon(PackedVector2Array([Vector2(-36, 14), Vector2(0, -30), Vector2(36, 14)]), wood)
	draw_line(Vector2(-36, 14), Vector2(0, -30), wood_lit, 3.0, true)
	# Kanatlar
	for i in 4:
		_draw_blade(blade_angle(i), wood, wood_lit)
	# Göbek
	draw_circle(Vector2.ZERO, HUB_R, wood)
	draw_circle(Vector2(-4, -4), HUB_R - 8.0, wood_lit)
	for i in 4:
		var a := blade_angle(i) + PI / 4.0
		draw_circle(Vector2(cos(a), sin(a)) * (HUB_R - 9.0), 3.5, Color(0.65, 0.55, 0.45))
	draw_circle(Vector2.ZERO, 6.0, Color(0.1, 0.07, 0.06))
	draw_arc(Vector2.ZERO, HUB_R, 0.0, TAU, 28, Color(0.08, 0.05, 0.04), 3.0, true)
	if _hit_fx > 0.0:
		draw_circle(Vector2.ZERO, length * 0.5, Color(1.0, 0.8, 0.6, 0.12 * _hit_fx))


func _draw_blade(a: float, wood: Color, wood_lit: Color) -> void:
	var d := Vector2(cos(a), sin(a))
	var o := d.orthogonal()
	var r0 := length * 0.16
	var r1 := length
	# Yelken: eski, isli kanvas. Dönüş yönüne bakan kenar hafif açık.
	var sail := PackedVector2Array([d * r0 + o * BLADE_HW * 0.7, d * r1 + o * BLADE_HW, d * r1 - o * BLADE_HW, d * r0 - o * BLADE_HW * 0.7])
	draw_colored_polygon(sail, Color(0.78, 0.7, 0.56))
	draw_colored_polygon(PackedVector2Array([d * r0, d * r1, d * r1 - o * BLADE_HW, d * r0 - o * BLADE_HW * 0.7]), Color(0.6, 0.52, 0.42))
	# Kafes çıtaları
	for k in 5:
		var r := lerpf(r0, r1, (k + 0.5) / 5.0)
		var w := lerpf(BLADE_HW * 0.7, BLADE_HW, (k + 0.5) / 5.0)
		draw_line(d * r + o * w, d * r - o * w, wood, 2.0, true)
	draw_line(d * r0 + o * BLADE_HW * 0.7, d * r1 + o * BLADE_HW, wood, 2.5, true)
	draw_line(d * r0 - o * BLADE_HW * 0.7, d * r1 - o * BLADE_HW, wood, 2.5, true)
	# Uç: kızgın kor gibi ince parlayan kenar (gün batımı ışığı)
	draw_line(d * r1 + o * BLADE_HW, d * r1 - o * BLADE_HW, Color(1.0, 0.62, 0.25, 0.85), 3.0, true)
	# Ana direk
	draw_line(Vector2.ZERO, d * (r1 + 6.0), wood, 7.0, true)
	draw_line(o * -1.5, d * (r1 + 6.0) - o * 1.5, wood_lit, 2.0, true)
