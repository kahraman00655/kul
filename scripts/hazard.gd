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
const FxTex := preload("res://scripts/fx_tex.gd")
## Grafik kalitesi (0 düşük: daha az damla ve süs)
var _q := 2


func _ready() -> void:
	_q = FxTex.quality(self)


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
	# 1.92: ana döngüyle aynı kare sınırı: takılan karede düşen sarkıt alevin içinden atlamasın
	delta = minf(delta, 1.0 / 20.0)   # main.MAX_FRAME_DT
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
		position.y += clampf(target_y - position.y, -1.0, 1.0) * 110.0 * delta + sin(_t * 7.0) * 40.0 * delta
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
	# Bölgenin kenarları yumuşak: soğuk mavi perde
	draw_rect(Rect2(0, top - 40.0, width, h + 40.0), Color(0.3, 0.45, 0.7, 0.07))
	draw_rect(Rect2(14, top - 40.0, width - 28, h + 40.0), Color(0.3, 0.45, 0.7, 0.05))
	# Tepede kabarık yağmur bulutu: koyu alt taban, ışık alan üst kenar, içinde ara sıra çakan şimşek
	var cy := top - 30.0
	var n := int(width / 46.0) + 2
	var flash := 0.0
	var fl := fposmod(_t + _seeds[0] * 5.0, 4.2)
	if fl < 0.22:
		flash = sin(fl / 0.22 * PI)
	for i in n:
		var x := -10.0 + i * (width + 20.0) / float(n - 1)
		var r := 34.0 + _seeds[i % _seeds.size()] * 18.0
		draw_circle(Vector2(x, cy + 6.0 + sin(_t * 1.2 + i) * 3.0), r, Color(0.12, 0.14, 0.2, 0.95))
	for i in n:
		var x := -10.0 + i * (width + 20.0) / float(n - 1)
		var r2 := 22.0 + _seeds[(i + 7) % _seeds.size()] * 10.0
		var c2 := Vector2(x - 6, cy - 12.0 + sin(_t * 1.0 + i * 1.7) * 2.5)
		draw_circle(c2, r2, Color(0.27, 0.31, 0.42, 0.95))
		draw_circle(c2 + Vector2(-3, -4), r2 * 0.7, Color(0.36, 0.41, 0.53, 0.9))
		if _q > 0:
			draw_arc(c2, r2 - 1.5, PI * 1.1, PI * 1.7, 8, Color(0.62, 0.68, 0.8, 0.6), 2.0, true)
	draw_rect(Rect2(-10, cy + 4.0, width + 20, 24), Color(0.1, 0.12, 0.18, 0.95))
	if flash > 0.0:
		FxTex.puff(self, Vector2(width * (0.3 + _seeds[1] * 0.4), cy), 90.0, Color(0.75, 0.85, 1.0, 0.55 * flash))
	# Damlalar: parlak baş, sönen kuyruk
	var cnt := _seeds.size() if _q > 0 else _seeds.size() / 2
	var e := PackedVector2Array()
	for i in cnt:
		var s := _seeds[i]
		var x := s * width
		var y := top - 20.0 + fmod(s * 997.0 + _t * (900.0 + s * 300.0), h + 20.0)
		var ln := 18.0 + s * 10.0
		draw_primitive(PackedVector2Array([Vector2(x - 1.2, y + ln), Vector2(x + 4.0, y), Vector2(x + 1.2, y + ln)]),
			PackedColorArray([Color(0.75, 0.88, 1.0, 0.7), Color(0.6, 0.75, 1.0, 0.0), Color(0.75, 0.88, 1.0, 0.7)]), e)
	# Zeminde sıçrayan damlalar
	for i in 8:
		var x := fmod(_seeds[i] * width + _t * 40.0, width)
		var r := fmod(_t * 3.0 + _seeds[i] * 5.0, 1.0)
		draw_arc(Vector2(x, bottom + 6.0), 4.0 + r * 12.0, PI, TAU, 10, Color(0.6, 0.75, 1.0, 0.45 * (1.0 - r)), 1.5)
		if _q > 0:
			draw_circle(Vector2(x - 6.0 * r, bottom + 2.0 - sin(r * PI) * 10.0), 1.6, Color(0.75, 0.88, 1.0, 0.7 * (1.0 - r)))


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
	# Soğuk hale ve çevresinde dönen kırağı sisi
	FxTex.glow(self, Vector2.ZERO, radius * 1.5 + pulse * 5.0, Color(0.45, 0.72, 1.0, 0.5))
	if _q > 0:
		for i in 4:
			var a := _t * 0.7 + TAU * i / 4.0
			FxTex.puff(self, Vector2(cos(a), sin(a)) * radius * 0.7, radius * 0.55, Color(0.8, 0.9, 1.0, 0.13))
	# Çevrede dönen buz kırıntıları
	var e := PackedVector2Array()
	for i in 8:
		var a := -_t * 1.4 + TAU * i / 8.0
		var p := Vector2(cos(a), sin(a)) * (radius * 0.95)
		draw_primitive(PackedVector2Array([p + Vector2(0, -4.5), p + Vector2(3, 0), p + Vector2(0, 4.5), p + Vector2(-3, 0)]),
			PackedColorArray([Color(1, 1, 1, 0.9), Color(0.7, 0.85, 1.0, 0.8), Color(0.55, 0.75, 1.0, 0.7), Color(0.85, 0.95, 1.0, 0.85)]), e)
	# Kar tanesi: 6 kol, her kolda iki çift dal; koyu kontur + açık iç çizgi, ortada altıgen buz plakası
	var ink := Color(0.12, 0.25, 0.45, 0.85)
	var ice := Color(0.88, 0.96, 1.0, 0.95)
	var rot := _t * 0.8
	for pass_i in 2:
		var col := ink if pass_i == 0 else ice
		var wdt := 5.0 if pass_i == 0 else 2.5
		for i in 6:
			var a := rot + TAU * i / 6.0
			var d := Vector2(cos(a), sin(a))
			var tip := d * radius * 0.62
			draw_line(Vector2.ZERO, tip, col, wdt, true)
			for k: float in [0.45, 0.75]:
				var b := tip * k
				var L := 11.0 * (1.1 - k)
				draw_line(b, b + d.rotated(0.75) * L, col, wdt * 0.85, true)
				draw_line(b, b + d.rotated(-0.75) * L, col, wdt * 0.85, true)
			if pass_i == 1:
				draw_circle(tip, 2.2, Color(1, 1, 1, 0.6 + 0.4 * pulse))
	var hexp := PackedVector2Array()
	var hexc := PackedColorArray()
	for i in 6:
		var a := rot + TAU * i / 6.0 + PI / 6.0
		var p := Vector2(cos(a), sin(a)) * 11.0
		hexp.append(p)
		hexc.append(Color(0.95, 0.99, 1.0, 0.95) if p.y < 0.0 else Color(0.55, 0.78, 1.0, 0.95))
	draw_polygon(hexp, hexc)
	hexp.append(hexp[0])
	draw_polyline(hexp, ink, 1.5, true)
	FxTex.glow(self, Vector2.ZERO, 14.0 + pulse * 3.0, Color(1, 1, 1, 0.75))


## Güve kanatları (sola bakan, üst kanat için; y aşağıda aynalanır). Taban noktası ilk sırada (yelpaze çizimi).
const MOTH_FORE := [Vector2(-8, -2), Vector2(-14, -12), Vector2(-11, -26), Vector2(-2, -33), Vector2(10, -31), Vector2(15, -21), Vector2(6, -6)]
const MOTH_HIND := [Vector2(0, -1), Vector2(4, -12), Vector2(15, -19), Vector2(24, -15), Vector2(24, -6), Vector2(14, -1)]


func _draw_moth() -> void:
	if used:
		return
	# Ateşe aç güve (sola, aleve uçar): tüylü bölümlü gövde, damarlı çırpan kanatlar, ateşe kilitlenen kor gözler
	var flap := absf(sin(_t * 16.0))
	var dy := target_y - position.y
	var lock := clampf(1.0 - absf(dy) / 120.0, 0.0, 1.0)
	var blink := 0.5 + 0.5 * sin(_t * 14.0)
	var body := Color(0.27, 0.2, 0.16)
	var fur := Color(0.55, 0.45, 0.36)
	var wing_lo := Color(0.42, 0.32, 0.24)
	var wing_hi := Color(0.88, 0.8, 0.66)
	var ink := Color(0.12, 0.08, 0.06)
	var e := PackedVector2Array()
	FxTex.glow(self, Vector2.ZERO, radius + 26.0, Color(1.0, 0.35, 0.2, 0.16 + 0.2 * lock))
	# Hafif yalpalama
	draw_set_transform(Vector2(0, sin(_t * 5.0) * 1.5), sin(_t * 3.1) * 0.08, Vector2.ONE)
	for sgn: float in [-1.0, 1.0]:
		var sy := (0.38 + 0.62 * flap) * sgn * -1.0
		for wi in 2:
			var src: Array = MOTH_HIND if wi == 0 else MOTH_FORE
			var lo := wing_lo.darkened(0.15) if wi == 0 else wing_lo
			var hi := wing_hi.darkened(0.12) if wi == 0 else wing_hi
			var w := PackedVector2Array()
			for q: Vector2 in src:
				w.append(Vector2(q.x, q.y * sy))
			# Yelpaze: tabandan dışa doğru açılan degrade (kenarda ince koyu bant)
			for k in range(1, w.size() - 1):
				draw_primitive(PackedVector2Array([w[0], w[k], w[k + 1]]), PackedColorArray([lo, hi, hi]), e)
			var ol := w.duplicate()
			ol.append(w[0])
			draw_polyline(ol, ink, 2.0, true)
			if _q > 0:
				# Damarlar
				for k in range(2, w.size() - 1):
					draw_line(w[0], w[0].lerp(w[k], 0.88), Color(lo.darkened(0.2), 0.7), 1.0, true)
				# Kenar bandı ve enine desen şeridi (tüylü kanat dokusu)
				var band := PackedVector2Array()
				var band2 := PackedVector2Array()
				for k in range(1, w.size()):
					band.append(w[0].lerp(w[k], 0.8))
					band2.append(w[0].lerp(w[k], 0.5))
				draw_polyline(band, Color(lo.darkened(0.25), 0.6), 2.2, true)
				draw_polyline(band2, Color(lo, 0.45), 1.6, true)
		# Ön kanatta göz deseni (yırtıcıyı korkutan halka)
		var spot := Vector2(2.0, -20.0 * sy)
		var sr := 6.5 * absf(sy) + 1.0
		draw_circle(spot, sr, ink)
		draw_circle(spot, sr * 0.72, Color(1.0, 0.62, 0.25))
		draw_circle(spot, sr * 0.38, Color(0.15, 0.08, 0.05))
		draw_circle(spot + Vector2(-1.0, sr * 0.2 * signf(sy)), sr * 0.16, Color(1, 1, 1, 0.9))
	# Karın: uca doğru incelen halka halka bölümler (açık şeritli)
	for i in 4:
		var x := 5.0 + i * 4.6
		var r := 5.6 - i * 0.9
		draw_circle(Vector2(x, 0), r + 1.0, ink)
	for i in 4:
		var x := 5.0 + i * 4.6
		var r := 5.6 - i * 0.9
		draw_circle(Vector2(x, 0), r, body.lerp(fur, 0.25 * (i % 2)))
		draw_arc(Vector2(x, 0), r - 0.8, PI * 1.15, PI * 1.85, 6, Color(fur.lightened(0.2), 0.8), 1.2, true)
	# Göğüs: tüylü (çevresinde kabarık tüy topakları)
	draw_circle(Vector2(-4, 0), 8.0, ink)
	if _q > 0:
		for i in 9:
			var a := TAU * i / 9.0 + 0.2
			draw_circle(Vector2(-4, 0) + Vector2(cos(a), sin(a)) * 6.4, 2.6, fur.darkened(0.15))
	draw_circle(Vector2(-4, 0), 6.8, fur)
	draw_circle(Vector2(-5.5, -1.5), 3.8, fur.lightened(0.25))
	# Baş ve tüylü antenler (öne/sola)
	draw_circle(Vector2(-12, 0), 5.0, ink)
	draw_circle(Vector2(-12, 0), 4.0, body)
	for sg: float in [-1.0, 1.0]:
		var a0 := Vector2(-14, sg * 2.5)
		var a1 := Vector2(-24, sg * 11.0)
		var a2 := Vector2(-29, sg * 10.0)
		draw_polyline(PackedVector2Array([a0, a1, a2]), body, 1.6, true)
		if _q > 0:
			for k in 4:
				var p := a0.lerp(a1, 0.3 + k * 0.2)
				draw_line(p, p + Vector2(-2.5, sg * 3.2), body, 1.0, true)
				draw_line(p, p + Vector2(2.0, sg * 3.2), body, 1.0, true)
	# Gözler: aleve kilitlendikçe parlar
	var eyeg := 0.55 + 0.45 * lock * blink
	var eye := Color(1.0, 0.35 + 0.35 * lock, 0.15)
	for ey: float in [-2.8, 2.8]:
		FxTex.glow(self, Vector2(-14, ey), 7.0 + 6.0 * lock, Color(eye, 0.6 * eyeg))
		draw_circle(Vector2(-14, ey), 2.6, eye)
		draw_circle(Vector2(-14.6, ey - 0.8), 0.9, Color(1, 1, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Kilitlenme uyarısı: alevin hizasındayken önünde yanıp sönen kızıl oklar
	if lock > 0.3:
		var la := (lock - 0.3) / 0.7 * blink
		for k in 2:
			var x := -radius - 14.0 - k * 12.0
			draw_polyline(PackedVector2Array([Vector2(x + 6, -8), Vector2(x, 0), Vector2(x + 6, 8)]), Color(1.0, 0.4, 0.25, 0.85 * la), 3.0, true)


func _draw_icicle() -> void:
	if used:
		return
	var e := PackedVector2Array()
	if _t <= ICICLE_WARN:
		# Uyarı: düşeceği sütunda yanıp sönen işaret ve ince çizgi; tepede titreyen, çatlayan sarkıt
		var blink := 0.5 + 0.5 * sin(_t * 22.0)
		var wk := _t / ICICLE_WARN
		var c := Color(0.7, 0.88, 1.0, 0.35 + 0.5 * blink)
		draw_line(Vector2(0, 8), Vector2(0, ground - top), Color(0.7, 0.88, 1.0, 0.06 + 0.06 * blink), 26.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-16, -4), Vector2(16, -4), Vector2(0, 22)]), c)
		if not stone:
			var sh := sin(_t * 60.0) * 1.5 * wk
			draw_primitive(PackedVector2Array([Vector2(-7 + sh, -4), Vector2(7 + sh, -4), Vector2(sh, 16)]),
				PackedColorArray([Color(0.95, 1.0, 1.0, 0.9), Color(0.55, 0.78, 1.0, 0.9), Color(0.8, 0.92, 1.0, 0.9)]), e)
			draw_polyline(PackedVector2Array([Vector2(-5 + sh, -3), Vector2(-1 + sh, 2), Vector2(-3 + sh, 6)]), Color(1, 1, 1, 0.5 + 0.5 * wk), 1.2, true)
		return
	if stone:
		_draw_stone()
		return
	# Soğuk sis izi ve hale
	FxTex.glow(self, Vector2(0, -28), 46.0, Color(0.6, 0.85, 1.0, 0.3))
	if _q > 0:
		for i in 3:
			var k := fposmod(_t * 3.0 + i / 3.0, 1.0)
			FxTex.puff(self, Vector2(sin(i * 2.0 + _t * 4.0) * 5.0, -66.0 - k * 50.0), 12.0 + k * 12.0, Color(0.85, 0.93, 1.0, 0.22 * (1.0 - k)))
	draw_primitive(PackedVector2Array([Vector2(-6, -96), Vector2(6, -96), Vector2(10, -52), Vector2(-10, -52)]),
		PackedColorArray([Color(0.8, 0.9, 1.0, 0.0), Color(0.8, 0.9, 1.0, 0.0), Color(0.8, 0.9, 1.0, 0.25), Color(0.8, 0.9, 1.0, 0.25)]), e)
	# Kristal: sol yüz ışıkta, sağ yüz gölgede, ortada keskin sırt
	draw_primitive(PackedVector2Array([Vector2(-13, -60), Vector2(1, -60), Vector2(0, 8), Vector2(-4, -10)]),
		PackedColorArray([Color(0.95, 0.99, 1.0, 0.97), Color(0.85, 0.95, 1.0, 0.97), Color(0.75, 0.9, 1.0, 0.97), Color(0.72, 0.88, 1.0, 0.97)]), e)
	draw_primitive(PackedVector2Array([Vector2(1, -60), Vector2(13, -60), Vector2(4, -10), Vector2(0, 8)]),
		PackedColorArray([Color(0.55, 0.76, 0.96, 0.95), Color(0.42, 0.66, 0.92, 0.95), Color(0.35, 0.58, 0.88, 0.95), Color(0.5, 0.72, 0.95, 0.95)]), e)
	# İç kırılma çizgileri
	draw_polyline(PackedVector2Array([Vector2(-8, -54), Vector2(-3, -38), Vector2(-6, -26), Vector2(-2, -14)]), Color(1, 1, 1, 0.55), 1.2, true)
	draw_polyline(PackedVector2Array([Vector2(7, -52), Vector2(4, -36), Vector2(6, -24)]), Color(0.8, 0.92, 1.0, 0.5), 1.0, true)
	draw_line(Vector2(1, -60), Vector2(0, 8), Color(1, 1, 1, 0.6), 1.0, true)
	var pts := PackedVector2Array([Vector2(-13, -60), Vector2(13, -60), Vector2(4, -10), Vector2(0, 8), Vector2(-4, -10), Vector2(-13, -60)])
	draw_polyline(pts, Color(0.3, 0.55, 0.9, 0.95), 2.0, true)
	# Kırık tepe: pürüzlü buz kenarı
	draw_polyline(PackedVector2Array([Vector2(-13, -60), Vector2(-8, -64), Vector2(-3, -59), Vector2(3, -65), Vector2(8, -60), Vector2(13, -63)]), Color(0.92, 0.98, 1.0, 0.95), 2.0, true)
	draw_line(Vector2(-6, -54), Vector2(-2, -18), Color(1, 1, 1, 0.85), 2.5, true)
	var gl := fposmod(_t * 3.0, 1.0)
	draw_circle(Vector2(-4, -50 + gl * 40.0), 2.5 * (1.0 - gl), Color(1, 1, 1, 1.0 - gl))
	FxTex.glow(self, Vector2(0, 6), 9.0, Color(1, 1, 1, 0.8))


func _draw_stone() -> void:
	# Toz izi, ışığa göre tonlanan kaya yüzeyleri, çatlağında sönük kor
	if _q > 0:
		for i in 3:
			var k := fposmod(_t * 3.0 + i / 3.0, 1.0)
			FxTex.puff(self, Vector2(sin(i * 2.0) * 6.0, -60.0 - k * 50.0), 14.0 + k * 12.0, Color(0.6, 0.48, 0.38, 0.25 * (1.0 - k)))
	var rock := PackedVector2Array([Vector2(-18, -44), Vector2(2, -54), Vector2(19, -40), Vector2(16, -14), Vector2(-2, -4), Vector2(-17, -16)])
	var c := Vector2(0, -30)
	var L := Vector2(-0.8, -0.6)
	var e := PackedVector2Array()
	for k in rock.size():
		var a := rock[k]
		var b := rock[(k + 1) % rock.size()]
		var lit := clampf(((a + b) * 0.5 - c).normalized().dot(L) * 0.5 + 0.5, 0.0, 1.0)
		var col := Color(0.2, 0.15, 0.12).lerp(Color(0.52, 0.4, 0.32), lit)
		draw_primitive(PackedVector2Array([c, a, b]), PackedColorArray([col.lightened(0.08), col, col.darkened(0.15)]), e)
	rock.append(rock[0])
	draw_polyline(rock, Color(0.12, 0.08, 0.06), 2.2, true)
	draw_polyline(PackedVector2Array([rock[5], rock[0], rock[1]]), Color(1.0, 0.7, 0.45, 0.6), 1.5, true)
	draw_polyline(PackedVector2Array([Vector2(-8, -40), Vector2(0, -32), Vector2(6, -26)]), Color(0.12, 0.08, 0.06), 2.0, true)
	var g := 0.5 + 0.5 * sin(_t * 6.0)
	draw_polyline(PackedVector2Array([Vector2(-8, -40), Vector2(0, -32), Vector2(6, -26)]), Color(1.0, 0.5, 0.2, 0.35 + 0.35 * g), 1.0, true)
	FxTex.glow(self, Vector2(6, -44), 7.0, Color(1.0, 0.55, 0.25, 0.6))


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
	FxTex.glow(self, Vector2.ZERO, r + 26.0, Color(0.5, 1.0, 0.4, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0 + sin(_t * 5.0) * 0.04, 1.0 - sin(_t * 5.0) * 0.04))
	draw_circle(Vector2.ZERO, r, Color(0.3, 0.6, 0.22, 0.32))
	FxTex.glow(self, Vector2(r * 0.15, r * 0.2), r * 0.95, Color(0.75, 1.0, 0.45, 0.35))
	# İçte dönen zehir girdabı
	draw_arc(Vector2.ZERO, r * 0.55, _t * 1.5, _t * 1.5 + 2.4, 12, Color(0.7, 1.0, 0.45, 0.35), 2.5, true)
	draw_arc(Vector2.ZERO, r * 0.3, -_t * 2.0, -_t * 2.0 + 2.0, 10, Color(0.8, 1.0, 0.5, 0.3), 2.0, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.7, 1.0, 0.55, 0.75), 2.0, true)
	draw_arc(Vector2.ZERO, r - 3.0, PI * 0.1, PI * 0.8, 12, Color(0.9, 1.0, 0.7, 0.4), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_set_transform(Vector2(-r * 0.35, -r * 0.42), -0.6, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, r * 0.24, Color(1, 1, 1, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2(-r * 0.5, -r * 0.2), 2.2, Color(1, 1, 1, 0.7))
	# Küçük eşlik eden kabarcıklar
	for i in 3:
		var a := _t * 1.5 + i * 2.1
		var bp := Vector2(cos(a) * (r + 12.0), sin(a) * 8.0 + r * 0.6)
		draw_circle(bp, 4.0, Color(0.6, 1.0, 0.5, 0.3))
		draw_arc(bp, 4.0, 0.0, TAU, 10, Color(0.75, 1.0, 0.6, 0.6), 1.0, true)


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
