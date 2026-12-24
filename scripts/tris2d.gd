extends RefCounted
## Tek çizim çağrısında toplanan üçgenler (çokgen doğrulaması yok: "Invalid polygon" olamaz).
## Godot'nun kenar yumuşatmalı çizgi / çoklu çizgi / yay / daire / çokgen komutlarının her biri
## telefonda ayrı bir çizim çağrısıdır (birleştirilmez). Bunlar burada aynı geometriyle üçgen
## dizisine yazılır ve tek çağrıda çizilir: görüntü aynı, çizim çağrısı sayısı çok daha az.

## Godot'nun kenar yumuşatma şeridi (FEATHER_SIZE)
const FEATHER := 1.25

## Doğrudan çizimlerin sırasını korumak için bekleyen tampon (backdrop önbellek katmanları).
## Ayarlıysa her flush önce bunu çizer: doğrudan çizimler eskiden olduğu gibi bekleyen üçgenlerin önünde kalır.
static var pending = null

var pts := PackedVector2Array()
var cols := PackedColorArray()
var idx := PackedInt32Array()


func is_empty() -> bool:
	return idx.is_empty()


func tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	var k := pts.size()
	pts.append_array([a, b, c])
	cols.append_array([ca, cb, cc])
	idx.append_array([k, k + 1, k + 2])


func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var k := pts.size()
	pts.append_array([a, b, c, d])
	cols.append_array([ca, cb, cc, cd])
	idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## Yıldız biçimli çokgen: ilk noktadan yelpaze
func fan(p: PackedVector2Array, col: Color) -> void:
	var k := pts.size()
	pts.append_array(p)
	for i in p.size():
		cols.append(col)
	for i in range(1, p.size() - 1):
		idx.append_array([k, k + i, k + i + 1])


func ellipse(c: Vector2, rx: float, ry: float, col: Color, seg: int = 14) -> void:
	var p := PackedVector2Array([c])
	for i in seg + 1:
		var a := TAU * i / seg
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	fan(p, col)


## Kalınlığı uçtan uca azalan dal / gövde
func limb(a: Vector2, b: Vector2, wa: float, wb: float, col: Color) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	quad(a + n * wa * 0.5, b + n * wb * 0.5, b - n * wb * 0.5, a - n * wa * 0.5, col, col, col, col)


## draw_colored_polygon / draw_polygon karşılığı: aynı üçgenleme (Geometry2D)
func polygon(p: PackedVector2Array, pc: PackedColorArray) -> void:
	if p.size() < 3:
		return
	var tri_i := PackedInt32Array([0, 1, 2]) if p.size() == 3 else Geometry2D.triangulate_polygon(p)
	if tri_i.is_empty():
		return
	var k := pts.size()
	pts.append_array(p)
	if pc.size() == p.size():
		cols.append_array(pc)
	else:
		var c: Color = pc[0] if pc.size() > 0 else Color.WHITE
		for i in p.size():
			cols.append(c)
	for i in tri_i:
		idx.append(k + i)


func colored_polygon(p: PackedVector2Array, col: Color) -> void:
	polygon(p, PackedColorArray([col]))


## draw_circle (dolu) karşılığı. Küçük dairelerde daha az dilim: fark piksel altıdır.
static var _units := {}
static var _ufan := {}


static func _unit(seg: int) -> PackedVector2Array:
	var u: PackedVector2Array = _units.get(seg, PackedVector2Array())
	if u.is_empty():
		u.append(Vector2.ZERO)
		for i in seg:
			u.append(Vector2.from_angle(TAU * i / seg))
		_units[seg] = u
	return u


func circle(c: Vector2, r: float, col: Color) -> void:
	if r <= 0.0:
		return
	var seg := clampi(int(r * 1.6), 12, 64)
	seg -= seg % 4
	var k := pts.size()
	pts.append_array(Transform2D(0.0, Vector2(r, r), 0.0, c) * _unit(seg))
	var cc := PackedColorArray()
	cc.resize(seg + 1)
	cc.fill(col)
	cols.append_array(cc)
	for i in seg - 1:
		idx.append_array([k, k + 1 + i, k + 2 + i])
	idx.append_array([k, k + seg, k + 1])


## draw_line (kalın, isteğe bağlı kenar yumuşatma) karşılığı
func line(a: Vector2, b: Vector2, col: Color, w: float, aa := false) -> void:
	var d := b - a
	var ln := d.length()
	if ln <= 0.0:
		return
	d /= ln
	var n := Vector2(-d.y, d.x)
	w = 1.0 if w <= 0.0 else w
	var hw := w * 0.5
	var k := pts.size()
	if not aa:
		pts.append_array([a + n * hw, b + n * hw, b - n * hw, a - n * hw])
		cols.append_array([col, col, col, col])
		idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
		return
	var bs := FEATHER * (w if w < 1.0 else 1.0)
	var core := maxf(hw - bs * 0.5, 0.0)
	var outer := hw + bs * 0.5
	var e := d * (bs * 0.5)
	var cl := Color(col, 0.0)
	# 0,1: a sol/sağ gövde  2,3: b sol/sağ gövde  4..7: aynı sırayla saydam dış köşeler
	pts.append_array([a + n * core, a - n * core, b + n * core, b - n * core,
		a + n * outer - e, a - n * outer - e, b + n * outer + e, b - n * outer + e])
	cols.append_array([col, col, col, col, cl, cl, cl, cl])
	idx.append_array([k, k + 2, k + 3, k, k + 3, k + 1,
		k, k + 4, k + 6, k, k + 6, k + 2,
		k + 1, k + 3, k + 7, k + 1, k + 7, k + 5,
		k, k + 1, k + 5, k, k + 5, k + 4,
		k + 2, k + 6, k + 7, k + 2, k + 7, k + 3])


## draw_arc karşılığı (Godot ile aynı nokta dağılımı)
func arc(c: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w: float, aa := false) -> void:
	if n < 2:
		return
	var p := PackedVector2Array()
	p.resize(n)
	var delta := a1 - a0
	for i in n:
		var th := a0 + i * delta / float(n - 1)
		p[i] = c + Vector2(cos(th), sin(th)) * r
	polyline(p, col, w, aa)


## draw_polyline karşılığı: gövde şeridi + (aa ise) iki yanda ve uçlarda saydamlaşan ince şerit
func polyline(p: PackedVector2Array, col: Color, w: float, aa := false) -> void:
	var n := p.size()
	if n < 2:
		return
	w = maxf(w, 1.0) if w <= 0.0 else w
	var hw := w * 0.5
	var bs := FEATHER * (w if w < 1.0 else 1.0)
	var clear := Color(col, 0.0)
	# her noktada kenar yönü (köşelerde iki komşu doğrunun ortalaması)
	var offs := PackedVector2Array()
	offs.resize(n)
	var dirs := PackedVector2Array()
	dirs.resize(n - 1)
	for i in n - 1:
		var d := p[i + 1] - p[i]
		dirs[i] = d.normalized() if d.length_squared() > 0.0 else (dirs[i - 1] if i > 0 else Vector2.RIGHT)
	for i in n:
		var t0: Vector2 = dirs[maxi(i - 1, 0)].orthogonal()
		var t1: Vector2 = dirs[mini(i, n - 2)].orthogonal()
		var t := (t0 + t1)
		t = t.normalized() if t.length_squared() > 0.0001 else t1
		var cs := maxf(t.dot(t1), 0.5)
		offs[i] = t / cs
	var k := pts.size()
	# yumuşatmada şerit kalınlığın içine yarı yarıya taşar (Godot'daki gibi: görünen kalınlık aynı)
	var core := maxf(hw - bs * 0.5, 0.0) if aa else hw
	var outer := hw + bs * 0.5
	# gövde: her nokta için 2 köşe (sol, sağ)
	for i in n:
		pts.append(p[i] + offs[i] * core)
		pts.append(p[i] - offs[i] * core)
		cols.append(col)
		cols.append(col)
	for i in n - 1:
		var a := k + i * 2
		idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])
	if not aa:
		return
	# yumuşak kenar: dış köşeler saydam
	var e0 := dirs[0] * bs * 0.5
	var e1 := dirs[n - 2] * bs * 0.5
	var ko := pts.size()
	for i in n:
		var ext := Vector2.ZERO
		if i == 0:
			ext = -e0
		elif i == n - 1:
			ext = e1
		pts.append(p[i] + offs[i] * outer + ext)
		pts.append(p[i] - offs[i] * outer + ext)
		cols.append(clear)
		cols.append(clear)
	for i in n - 1:
		var a := k + i * 2
		var o := ko + i * 2
		# sol şerit
		idx.append_array([a, o, o + 2, a, o + 2, a + 2])
		# sağ şerit
		idx.append_array([a + 1, a + 3, o + 3, a + 1, o + 3, o + 1])
	# uç kapakları
	idx.append_array([k, k + 1, ko + 1, k, ko + 1, ko])
	var l := k + (n - 1) * 2
	var lo := ko + (n - 1) * 2
	idx.append_array([l, lo, lo + 1, l, lo + 1, l + 1])


func flush(ci: CanvasItem) -> void:
	flush_pending(ci, self)
	emit(ci)


func emit(ci: CanvasItem) -> void:
	if idx.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)
	clear()


func clear() -> void:
	pts = PackedVector2Array()
	cols = PackedColorArray()
	idx = PackedInt32Array()


## Bekleyen doğrudan çizimleri döker (doğrudan bir draw_* çağrısından önce çağrılır)
static func flush_pending(ci: CanvasItem, except = null) -> void:
	if pending != null and pending != except and not pending.is_empty():
		pending.emit(ci)
