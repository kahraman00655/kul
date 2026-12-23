extends Node2D
## Bölüm sonu kapısı: gökten yere inen sıcak ışık sütununun ortasında gizemli bir geçit.
## Geçidin içinde dönen gece mavisi enerji girdabı, çevresinde eğik dönen altın halkalar,
## içine çekilen ışık zerreleri var. Ekrana girince açılır, alev yaklaştıkça parlar.
## main.gd konumunu her karede bölümün kalan mesafesine göre ayarlar, `near` değerini verir;
## alev içinden geçince main enter() çağırır: patlama efekti oynar, `completed` bir kez yayılır,
## kapı efekt bitince kendini siler.

signal completed

var top := 150.0
var bottom := 1170.0
var near := 0.0          # 0 uzak .. 1 alev kapının içinde (main ayarlar)
var approach := 1.0      # 1.93: 0 ekrana yeni girdi .. 1 alev kapıda; kapı büyür ve parlar (main ayarlar)
var low_fx := false
var _t := 0.0
var _open := 0.0         # açılma animasyonu 0..1
var _glow := 0.0         # yumuşatılmış yakınlık
var _appr := 0.0         # yumuşatılmış approach
var _enter_t := -1.0     # giriş efekti zamanı (<0: girilmedi)
var _fired := false

const OPEN_T := 0.9
const ENTER_T := 1.1
const RX := 64.0
const RY := 150.0


## Alev kapıdan geçti. İlk çağrıda true döner ve completed yayar, sonrakiler false.
func enter() -> bool:
	if _fired:
		return false
	_fired = true
	_enter_t = 0.0
	completed.emit()
	return true


func is_done() -> bool:
	return _fired


func _process(delta: float) -> void:
	_t += delta
	_open = minf(1.0, _open + delta / OPEN_T)
	_glow = lerpf(_glow, near, minf(1.0, delta * 5.0))
	_appr = lerpf(_appr, approach, minf(1.0, delta * 5.0))
	if _enter_t >= 0.0:
		_enter_t += delta
		if _enter_t >= ENTER_T:
			queue_free()
			return
	queue_redraw()


func _center() -> Vector2:
	return Vector2(0, top + (bottom - top) * 0.42)


func _draw() -> void:
	var h := bottom - top
	# 1.93: yaklaştıkça hem büyür hem parlar (uzakta küçük ve sönük, kapıda tam boy ve parlak)
	var g := maxf(_glow, _appr * 0.6)
	# Açılma: kenarı hafif taşan yay eğrisi (ease out back)
	var o := _open
	var op := 1.0 + 2.2 * pow(o - 1.0, 3.0) + 1.2 * pow(o - 1.0, 2.0)
	var ent := 0.0
	if _enter_t >= 0.0:
		ent = clampf(_enter_t / ENTER_T, 0.0, 1.0)
	var fade := 1.0 - ent
	# Işık sütunu: katman katman, yaklaştıkça güçlenir
	for i in 5:
		var w := (22.0 + i * 26.0) * (1.0 + 0.25 * g)
		var a := (0.16 - i * 0.028) * (1.0 + 0.8 * g) * fade
		draw_rect(Rect2(-w * 0.5, top, w, h), Color(1.0, 0.78, 0.4, a))
	draw_rect(Rect2(-3, top, 6, h), Color(1.0, 0.95, 0.8, 0.7 * fade))
	# Yükselen ışık zerreleri
	var nz := 8 if low_fx else 14
	for k in nz:
		var y := bottom - fposmod(_t * 160.0 + k * 83.0, h)
		var x := sin(_t * 2.0 + k * 1.7) * 26.0
		draw_circle(Vector2(x, y), 2.5, Color(1.0, 0.9, 0.6, 0.75 * fade))
	var c := _center()
	var grow := lerpf(0.62, 1.08, _appr)
	var rx := RX * op * grow * (1.0 + 0.08 * g + sin(_t * 3.0) * 0.03)
	var ry := RY * op * grow * (1.0 + 0.05 * g)
	if ent > 0.0:
		# Giriş: geçit önce açılır, sonra ışığa dönüşüp kapanır
		var s := 1.0 + 0.6 * sin(minf(ent * 2.0, 1.0) * PI * 0.5) - 1.6 * maxf(0.0, ent - 0.5)
		rx *= maxf(s, 0.0)
		ry *= maxf(s, 0.0)
	if o > 0.02 and rx > 1.0:
		_draw_portal(c, rx, ry, g, fade)
	if ent > 0.0:
		_draw_enter(c, ent)


func _draw_portal(c: Vector2, rx: float, ry: float, g: float, fade: float) -> void:
	# Dış hale
	for i in 6:
		var f := 1.0 + 0.12 * (6 - i)
		_fill_ellipse(c, rx * f + 6.0, ry * f + 6.0, Color(1.0, 0.75, 0.35, (0.05 + 0.04 * g) * fade))
	# Gece mavisinden mora dolan girdap gövdesi (dıştan içe katmanlar)
	var layers := [[1.0, Color(0.22, 0.12, 0.32)], [0.8, Color(0.16, 0.1, 0.38)], [0.6, Color(0.12, 0.12, 0.42)], [0.4, Color(0.25, 0.3, 0.6)], [0.22, Color(0.75, 0.7, 0.95)]]
	for L in layers:
		var f: float = L[0]
		var col: Color = L[1]
		col.a = 0.92 * fade
		_fill_ellipse(c, rx * f, ry * f, col)
	# Merkezde atan enerji çekirdeği
	var beat := 0.5 + 0.5 * sin(_t * 5.0)
	draw_circle(c, (10.0 + 6.0 * beat + 8.0 * g) * minf(rx / RX, 1.2), Color(1.0, 0.95, 0.85, (0.7 + 0.3 * g) * fade))
	# Girdap kolları: merkeze dolanan altın spiraller
	var arms := 3 if low_fx else 4
	for a in arms:
		var pts := PackedVector2Array()
		var base := -_t * (1.6 + 1.6 * g) + TAU * a / arms
		for i in 18:
			var u := float(i) / 17.0
			var ang := base + u * 4.2
			pts.append(c + Vector2(cos(ang) * rx * 0.92 * u, sin(ang) * ry * 0.92 * u))
		draw_polyline(pts, Color(1.0, 0.82, 0.45, (0.45 + 0.3 * g) * fade), 2.5, true)
	# İçe çekilen ışık zerreleri
	var nm := 8 if low_fx else 16
	for k in nm:
		var u := 1.0 - fposmod(_t * (0.45 + 0.4 * g) + k * 0.137, 1.0)
		var ang := -_t * 2.0 + k * 2.39 + (1.0 - u) * 3.0
		var q := c + Vector2(cos(ang) * rx * 1.25 * u, sin(ang) * ry * 1.1 * u)
		draw_circle(q, 1.5 + 2.0 * u, Color(1.0, 0.92, 0.7, 0.85 * (1.0 - u * 0.4) * fade))
	# Altın çerçeve
	_ellipse_line(c, rx, ry, 0.0, Color(1.0, 0.85, 0.45, 0.95 * fade), 5.0)
	_ellipse_line(c, rx + 10.0, ry + 10.0, 0.0, Color(1.0, 0.7, 0.3, 0.35 * fade), 3.0)
	# Dönen eğik ışık halkaları (3 farklı eğim ve hız)
	var rings := [[1.25, 0.35, 0.9], [1.4, -0.5, -0.6], [1.55, 1.2, 0.45]]
	for R in rings:
		var f: float = R[0]
		var tilt: float = R[1] + sin(_t * 0.7) * 0.15
		var spd: float = R[2] * (1.0 + 1.5 * g)
		_ring(c, rx * f, ry * f * 0.42, tilt, _t * spd, Color(1.0, 0.85, 0.5, (0.35 + 0.35 * g) * fade))
	# Çevredeki güneş ışınları
	for i in 12:
		var ang := _t * 0.8 + TAU * i / 12.0
		var d := Vector2(cos(ang), sin(ang))
		var e := Vector2(d.x * (rx + 18.0), d.y * (ry + 18.0))
		var e2 := Vector2(d.x * (rx + 34.0 + 14.0 * g), d.y * (ry + 34.0 + 14.0 * g))
		draw_line(c + e, c + e2, Color(1.0, 0.85, 0.45, 0.7 * fade), 3.0, true)


## Giriş efekti: beyaz parlama, iki şok halkası, dışa saçılan ışınlar ve kıvılcımlar
func _draw_enter(c: Vector2, ent: float) -> void:
	var fade := 1.0 - ent
	if ent < 0.35:
		var k := ent / 0.35
		draw_circle(c, 60.0 + 260.0 * k, Color(1.0, 0.95, 0.8, 0.55 * (1.0 - k)))
	for j in 2:
		var k := clampf(ent * 1.3 - j * 0.18, 0.0, 1.0)
		if k > 0.0 and k < 1.0:
			var r := 40.0 + 520.0 * (1.0 - pow(1.0 - k, 3.0))
			draw_arc(c, r, 0.0, TAU, 56, Color(1.0, 0.88, 0.5, 0.8 * (1.0 - k)), 7.0 * (1.0 - k) + 1.0, true)
	for i in 16:
		var ang := TAU * i / 16.0 + 0.1
		var d := Vector2(cos(ang), sin(ang))
		var L := 120.0 + 380.0 * ent
		draw_line(c + d * (30.0 + 200.0 * ent), c + d * L, Color(1.0, 0.9, 0.6, 0.6 * fade), 4.0 * fade + 1.0, true)
	var ns := 14 if low_fx else 28
	for i in ns:
		var ang := TAU * i / ns + float(i % 4) * 0.13
		var spd := 260.0 + float((i * 53) % 7) * 55.0
		var d := Vector2(cos(ang), sin(ang))
		var t := ent * ENTER_T
		var q := c + d * spd * t + Vector2(0, 120.0 * t * t)
		draw_circle(q, (4.5 if i % 2 == 0 else 3.0) * fade + 0.5, Color(1.0, 0.85 + 0.1 * (i % 2), 0.45, fade))


func _fill_ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx < 1.0 or ry < 1.0:
		return
	var pts := PackedVector2Array()
	var n := 32
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _ellipse_line(c: Vector2, rx: float, ry: float, _rot: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	var n := 40
	for i in n + 1:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, w, true)


## Eğik halka: arkadaki yarısı sönük, öndeki yarısı parlak; üzerinde dönen ışık boncukları
func _ring(c: Vector2, rx: float, ry: float, tilt: float, spin: float, col: Color) -> void:
	var back := PackedVector2Array()
	var front := PackedVector2Array()
	var n := 28
	var cs := cos(tilt)
	var sn := sin(tilt)
	for i in n + 1:
		var a := PI * i / n
		var v := Vector2(cos(a) * rx, sin(a) * ry)
		front.append(c + Vector2(v.x * cs - v.y * sn, v.x * sn + v.y * cs))
		var v2 := Vector2(cos(a + PI) * rx, sin(a + PI) * ry)
		back.append(c + Vector2(v2.x * cs - v2.y * sn, v2.x * sn + v2.y * cs))
	draw_polyline(back, Color(col.r, col.g, col.b, col.a * 0.4), 2.0, true)
	draw_polyline(front, col, 3.0, true)
	for b in 3:
		var a := spin + TAU * b / 3.0
		var v := Vector2(cos(a) * rx, sin(a) * ry)
		var q := c + Vector2(v.x * cs - v.y * sn, v.x * sn + v.y * cs)
		var fr := 1.0 if sin(a) > 0.0 else 0.45
		draw_circle(q, 4.5 * fr, Color(1.0, 0.97, 0.85, col.a * 1.6 * fr))
