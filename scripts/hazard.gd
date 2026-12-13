extends Node2D
## Sağdan gelen engel bölgeleri: yağmur, rüzgâr, soğuk hava akımı.

enum Kind { RAIN, WIND, COLD, MOTH, ICICLE, THERMAL, GAS, LEDGE }

var kind: Kind = Kind.RAIN
## RAIN/WIND için bölge genişliği
var width: float = 360.0
## WIND için itme yönü ve gücü (px/s²)
var dir: Vector2 = Vector2.UP
var strength: float = 1000.0
## COLD için yarıçap ve kullanıldı mı
var radius: float = 62.0
var used: bool = false

## MOTH: ateşe doğru süzülen güve; main her karede hedef yüksekliği verir
var target_y: float = 600.0

var top: float = 170.0
var bottom: float = 1170.0
var _t: float = 0.0
var _base_y: float = 0.0
var _seeds := PackedFloat32Array()


func setup_band(k: Kind, w: float, top_y: float, bottom_y: float) -> void:
	kind = k
	width = w
	top = top_y
	bottom = bottom_y
	_seeds.clear()
	for i in 70:
		_seeds.append(randf())


func setup_moth(y: float) -> void:
	kind = Kind.MOTH
	radius = 28.0
	position.y = y
	_t = randf() * TAU


## Düşen buz sarkıtı: önce üstte uyarı yanıp söner, sonra hızla düşer
const ICICLE_WARN := 1.1
## Harabe: sarkıt yerine düşen taş (aynı davranış, farklı görünüm)
var stone := false
const ICICLE_FALL := 1150.0
var ground: float = 1170.0


func setup_icicle(top_y: float, ground_y: float) -> void:
	kind = Kind.ICICLE
	radius = 22.0
	top = top_y
	ground = ground_y
	position.y = top_y
	_t = 0.0


## Bataklık gazı: yerden yavaşça yükselen yeşil kabarcık. Alev değince patlar: ısıtır ama savurur.
func setup_gas(ground_y: float) -> void:
	kind = Kind.GAS
	radius = 26.0
	ground = ground_y
	position.y = ground_y - 10.0
	_t = randf() * TAU


## Dikenli dal: yolu ikiye böler (üst riskli, alt güvenli). Değersen sekersin ve soğursun.
func setup_ledge(y: float, w: float) -> void:
	kind = Kind.LEDGE
	width = w
	position.y = y
	_seeds.clear()
	for i in 40:
		_seeds.append(randf())


func setup_cold(y: float) -> void:
	kind = Kind.COLD
	_base_y = y
	position.y = y
	_t = randf() * TAU


## Ateş bu bölgenin içinde mi? (global x/y, dünya koordinatı)
func contains(p: Vector2) -> bool:
	if kind == Kind.LEDGE:
		return p.x > position.x and p.x < position.x + width and absf(p.y - position.y) < 22.0
	# Adil çarpışma: zarar veren engellerin çarpışma alanı çizimden biraz küçük
	if kind == Kind.ICICLE:
		return not used and _t > ICICLE_WARN and absf(p.x - position.x) < radius + 6.0 and absf(p.y - (position.y - 30.0)) < 42.0
	if kind == Kind.GAS:
		return not used and p.distance_to(position) < radius + 18.0
	if kind == Kind.COLD or kind == Kind.MOTH:
		return not used and p.distance_to(position) < radius + 8.0
	return p.x > position.x and p.x < position.x + width and p.y > top - 40.0 and p.y < bottom


func right_edge() -> float:
	return position.x + (radius if kind == Kind.COLD or kind == Kind.MOTH or kind == Kind.ICICLE or kind == Kind.GAS else width)


func _process(delta: float) -> void:
	_t += delta
	if kind == Kind.COLD:
		position.y = _base_y + sin(_t * 1.4) * 90.0
	elif kind == Kind.GAS and not used:
		position.y = maxf(200.0, position.y - 110.0 * delta)
		position.x += sin(_t * 2.0) * 20.0 * delta
	elif kind == Kind.ICICLE and _t > ICICLE_WARN:
		position.y = minf(ground + 40.0, position.y + ICICLE_FALL * delta)
	elif kind == Kind.MOTH and not used:
		# Kaydırmadan biraz daha hızlı gelir, yavaşça alevin yüksekliğine döner
		position.x -= 90.0 * delta
		position.y += clampf(target_y - position.y, -1.0, 1.0) * 150.0 * delta + sin(_t * 7.0) * 40.0 * delta
	queue_redraw()


func _draw() -> void:
	match kind:
		Kind.MOTH:
			_draw_moth()
		Kind.RAIN:
			_draw_rain()
		Kind.WIND:
			_draw_wind()
		Kind.COLD:
			_draw_cold()
		Kind.ICICLE:
			_draw_icicle()
		Kind.THERMAL:
			_draw_thermal()
		Kind.GAS:
			_draw_gas()
		Kind.LEDGE:
			_draw_ledge()


func _draw_rain() -> void:
	var h := bottom - top
	# Bölgenin kenarları yumuşak: üç şerit
	draw_rect(Rect2(0, top - 40.0, width, h + 40.0), Color(0.3, 0.45, 0.7, 0.07))
	draw_rect(Rect2(14, top - 40.0, width - 28, h + 40.0), Color(0.3, 0.45, 0.7, 0.05))
	var drop := Color(0.6, 0.75, 1.0, 0.45)
	for i in _seeds.size():
		var s := _seeds[i]
		var x := s * width
		var y := top - 40.0 + fmod(s * 997.0 + _t * (900.0 + s * 300.0), h + 40.0)
		draw_line(Vector2(x, y), Vector2(x - 4.0, y + 22.0), drop, 2.0)
	# Zeminde sıçrayan damlalar
	for i in 8:
		var x := fmod(_seeds[i] * width + _t * 40.0, width)
		var r := fmod(_t * 3.0 + _seeds[i] * 5.0, 1.0)
		draw_arc(Vector2(x, bottom + 6.0), 4.0 + r * 12.0, PI, TAU, 10, Color(0.6, 0.75, 1.0, 0.4 * (1.0 - r)), 1.5)


func _draw_wind() -> void:
	var h := bottom - top
	draw_rect(Rect2(0, top - 40.0, width, h + 40.0), Color(0.8, 0.8, 0.85, 0.035))
	var d := dir.normalized()
	var streak := Color(0.85, 0.85, 0.95, 0.22)
	for i in 34:
		var s := _seeds[i]
		var s2 := _seeds[i + 34]
		var travel := fmod(s2 * 1000.0 + _t * 520.0, h + 200.0)
		var p := Vector2(s * width, top + s2 * h)
		p += d * (travel - 100.0) * 0.6
		p.x = fposmod(p.x, width)
		p.y = top + fposmod(p.y - top, h)
		var ln := 30.0 + s * 50.0
		draw_line(p, p + d * ln, streak, 2.0)
	# Yön oku (bölgenin tepesinde)
	var c := Vector2(width * 0.5, top - 10.0)
	draw_line(c - d * 22.0, c + d * 22.0, Color(0.9, 0.9, 1.0, 0.5), 3.0)
	draw_line(c + d * 22.0, c + d * 22.0 - d.rotated(0.6) * 12.0, Color(0.9, 0.9, 1.0, 0.5), 3.0)
	draw_line(c + d * 22.0, c + d * 22.0 - d.rotated(-0.6) * 12.0, Color(0.9, 0.9, 1.0, 0.5), 3.0)


func _draw_cold() -> void:
	if used:
		return
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	for i in 4:
		var r := radius * (1.0 - i * 0.2) + pulse * 4.0
		draw_circle(Vector2.ZERO, r, Color(0.45, 0.7, 1.0, 0.07 + i * 0.03))
	# Dönen buz kristali
	var col := Color(0.8, 0.92, 1.0, 0.8)
	for i in 6:
		var a := _t * 0.8 + TAU * i / 6.0
		var tip := Vector2(cos(a), sin(a)) * radius * 0.55
		draw_line(Vector2.ZERO, tip, col, 2.5)
		draw_line(tip * 0.6, tip * 0.6 + Vector2(cos(a + 0.8), sin(a + 0.8)) * 10.0, col, 2.0)
		draw_line(tip * 0.6, tip * 0.6 + Vector2(cos(a - 0.8), sin(a - 0.8)) * 10.0, col, 2.0)


func _draw_moth() -> void:
	if used:
		return
	var flap := absf(sin(_t * 16.0))
	var body := Color(0.32, 0.26, 0.22)
	var wing := Color(0.62, 0.55, 0.45, 0.9)
	# Hafif koyu hale: karanlıkta da seçilsin
	draw_circle(Vector2.ZERO, radius + 8.0, Color(0.9, 0.8, 0.6, 0.08))
	for sgn in [-1.0, 1.0]:
		var tip := Vector2(-6.0, sgn * (10.0 + 22.0 * flap))
		draw_primitive(PackedVector2Array([Vector2(4, 0), tip + Vector2(-14, 0), tip + Vector2(8, 0)]),
			PackedColorArray([wing, wing, wing]), PackedVector2Array())
		draw_circle(tip * 0.6 + Vector2(-2, 0), 3.0, Color(0.95, 0.85, 0.6, 0.8))
	draw_rect(Rect2(-12, -4, 26, 8), body)
	draw_circle(Vector2(14, 0), 5.0, body)
	draw_line(Vector2(17, -2), Vector2(26, -9), body, 1.5)
	draw_line(Vector2(17, 2), Vector2(26, 9), body, 1.5)


func _draw_icicle() -> void:
	if used:
		return
	if _t <= ICICLE_WARN:
		# Uyarı: düşeceği sütunda yanıp sönen işaret ve ince çizgi
		var blink := 0.5 + 0.5 * sin(_t * 22.0)
		var c := Color(0.7, 0.88, 1.0, 0.35 + 0.5 * blink)
		draw_line(Vector2(0, 8), Vector2(0, ground - top), Color(0.7, 0.88, 1.0, 0.06 + 0.06 * blink), 26.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-16, -4), Vector2(16, -4), Vector2(0, 22)]), c)
		return
	if stone:
		_draw_stone()
		return
	var ice := Color(0.82, 0.93, 1.0, 0.95)
	var edge := Color(0.5, 0.75, 1.0, 0.9)
	# Arkasında hız izi
	draw_line(Vector2(0, -90), Vector2(0, -40), Color(0.8, 0.9, 1.0, 0.15), 10.0)
	var pts := PackedVector2Array([Vector2(-13, -60), Vector2(13, -60), Vector2(4, -10), Vector2(0, 8), Vector2(-4, -10)])
	draw_colored_polygon(pts, ice)
	pts.append(pts[0])
	draw_polyline(pts, edge, 2.0)
	draw_line(Vector2(-4, -54), Vector2(-1, -18), Color(1, 1, 1, 0.8), 2.0)


func _draw_stone() -> void:
	draw_line(Vector2(0, -90), Vector2(0, -40), Color(0.6, 0.45, 0.35, 0.18), 12.0)
	var rock := PackedVector2Array([Vector2(-18, -44), Vector2(2, -54), Vector2(19, -40), Vector2(16, -14), Vector2(-2, -4), Vector2(-17, -16)])
	draw_colored_polygon(rock, Color(0.32, 0.24, 0.2))
	rock.append(rock[0])
	draw_polyline(rock, Color(0.55, 0.38, 0.28), 2.0)
	draw_line(Vector2(-8, -40), Vector2(6, -30), Color(0.18, 0.12, 0.1), 2.0)
	draw_circle(Vector2(6, -44), 3.0, Color(1.0, 0.55, 0.25, 0.6))


## Sıcak hava akımı (Çöl, Bozkır): yukarı kaldırır ve ısıtır. Yardımcı bölge.
func _draw_thermal() -> void:
	var h := bottom - top
	draw_rect(Rect2(0, top - 40.0, width, h + 40.0), Color(1.0, 0.55, 0.2, 0.05))
	draw_rect(Rect2(width * 0.2, top - 40.0, width * 0.6, h + 40.0), Color(1.0, 0.6, 0.25, 0.04))
	# Titreşen yükselen çizgiler
	for i in 14:
		var s := _seeds[i]
		var x0 := 12.0 + s * (width - 24.0)
		var y := bottom - fmod(_seeds[i + 14] * 900.0 + _t * (260.0 + s * 120.0), h)
		var pts := PackedVector2Array()
		for j in 7:
			pts.append(Vector2(x0 + sin(_t * 6.0 + j * 0.9 + s * 9.0) * 6.0, y - j * 14.0))
		draw_polyline(pts, Color(1.0, 0.72, 0.35, 0.22), 2.0)
	# Zeminde sıcak parıltı
	draw_rect(Rect2(0, bottom - 8.0, width, 8.0), Color(1.0, 0.5, 0.15, 0.18 + 0.08 * sin(_t * 4.0)))


func _draw_gas() -> void:
	if used:
		return
	var wob := sin(_t * 5.0) * 2.5
	var r := radius + wob
	draw_circle(Vector2.ZERO, r + 10.0, Color(0.5, 1.0, 0.4, 0.07))
	draw_circle(Vector2.ZERO, r, Color(0.45, 0.85, 0.35, 0.28))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.7, 1.0, 0.55, 0.7), 2.0)
	draw_circle(Vector2(-r * 0.35, -r * 0.4), r * 0.22, Color(1, 1, 1, 0.45))
	# Küçük eşlik eden kabarcıklar
	for i in 3:
		var a := _t * 1.5 + i * 2.1
		draw_circle(Vector2(cos(a) * (r + 12.0), sin(a) * 8.0 + r * 0.6), 4.0, Color(0.6, 1.0, 0.5, 0.35))


func _draw_ledge() -> void:
	var dark := Color(0.16, 0.11, 0.08)
	var hi := Color(0.45, 0.3, 0.2)
	draw_rect(Rect2(0, -9, width, 18), dark)
	draw_line(Vector2(0, -6), Vector2(width, -6), hi, 2.0)
	# Dikenler, alttan ve üstten
	for i in 40:
		var x := _seeds[i] * width
		var up := 1.0 if i % 2 == 0 else -1.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6, up * 8.0), Vector2(x + 6, up * 8.0), Vector2(x + 2, up * 24.0)]), dark)
	# Uçlarda sarmaşık yaprakları
	for e in [0.0, width]:
		draw_circle(Vector2(e, 0), 14.0, Color(0.2, 0.3, 0.15))
	# Kırmızımsı uyarı parıltısı
	draw_rect(Rect2(0, -14, width, 28), Color(1.0, 0.3, 0.2, 0.05 + 0.04 * sin(_t * 4.0)))
