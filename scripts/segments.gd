extends Node2D
## Bölümler: turun her 20 saniyede değişen oyun biçimleri.
## Halkalar: dalga çizen ateş halkaları, ortasından geç.
## Geçit: üstten ve alttan uzanan kaya sütunları, aradaki boşluktan geç.
## main.gd konumları üretir, kaydırır ve çarpışmayı denetler; bu düğüm yalnızca çizer.

const RING_RX := 34.0
const RING_RY := 66.0
const PILLAR_W := 74.0

var rings: Array = []    # {pos: Vector2, done: bool, hit: bool, t: float}
var pillars: Array = []  # {x: float, gap_y: float, gap: float, done: bool, hit: bool}
var shards: Array = []   # macera hatıraları: {pos: Vector2, got: bool, t: float}
var tint := Color(0.36, 0.3, 0.3)
var ground_y := 1100.0
var _t := 0.0


func clear() -> void:
	rings.clear()
	pillars.clear()
	shards.clear()


func add_shard(p: Vector2) -> void:
	shards.append({"pos": p, "got": false, "t": 0.0})


func add_ring(p: Vector2) -> void:
	rings.append({"pos": p, "done": false, "hit": false, "t": 0.0})


func add_pillar(x: float, gap_y: float, gap: float) -> void:
	pillars.append({"x": x, "gap_y": gap_y, "gap": gap, "done": false, "hit": false})


## Boşluğu yukarı aşağı kayan geçit
func add_moving_pillar(x: float, base_y: float, gap: float, amp: float, spd: float) -> void:
	var ph := randf() * TAU
	pillars.append({"x": x, "gap_y": base_y + sin(_t * spd + ph) * amp, "gap": gap, "done": false, "hit": false,
		"base": base_y, "amp": amp, "spd": spd, "ph": ph})


func scroll(dx: float) -> void:
	for r in rings:
		r["pos"].x -= dx
	for p in pillars:
		p["x"] -= dx
		# Hareketli geçit: boşluk yukarı aşağı kayar
		if p.has("amp"):
			p["gap_y"] = float(p["base"]) + sin(_t * float(p["spd"]) + float(p["ph"])) * float(p["amp"])
	for sh in shards:
		sh["pos"].x -= dx
	shards = shards.filter(func(d: Dictionary) -> bool: return d["pos"].x > -120.0 and not (d["got"] and d["t"] > 0.6))
	rings = rings.filter(func(r: Dictionary) -> bool: return r["pos"].x > -120.0)
	pillars = pillars.filter(func(p: Dictionary) -> bool: return p["x"] > -120.0)


func active() -> bool:
	return not rings.is_empty() or not pillars.is_empty()


## Botun ve ipucunun hedefi: önümüzdeki ilk halka ya da geçit boşluğu
func next_target_y(from_x: float) -> float:
	var best_x := INF
	var y := -1.0
	for r in rings:
		if not r["done"] and r["pos"].x > from_x - 20.0 and r["pos"].x < best_x:
			best_x = r["pos"].x
			y = r["pos"].y
	for p in pillars:
		if not p["done"] and p["x"] > from_x - PILLAR_W and p["x"] < best_x:
			best_x = p["x"]
			y = p["gap_y"]
	for sh in shards:
		if not sh["got"] and sh["pos"].x > from_x - 20.0 and sh["pos"].x < best_x:
			best_x = sh["pos"].x
			y = sh["pos"].y
	return y


func _process(delta: float) -> void:
	_t += delta
	for r in rings:
		if r["done"]:
			r["t"] += delta
	for sh in shards:
		if sh["got"]:
			sh["t"] += delta
	queue_redraw()


func _draw() -> void:
	for p in pillars:
		_draw_pillar(p)
	for r in rings:
		_draw_ring(r)
	for sh in shards:
		_draw_shard(sh)


## Güneş parçası: eski güneşten kopmuş altın kristal, çevresinde dönen ışınlar
func _draw_shard(sh: Dictionary) -> void:
	var p: Vector2 = sh["pos"] + Vector2(0, sin(_t * 3.0 + sh["pos"].x * 0.01) * 6.0)
	var a := 1.0
	var sc := 1.0
	if sh["got"]:
		a = clampf(1.0 - sh["t"] / 0.6, 0.0, 1.0)
		sc = 1.0 + sh["t"] * 2.0
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	for i in 6:
		draw_circle(p, (50.0 - i * 6.0 + pulse * 4.0) * sc, Color(1.0, 0.75, 0.3, 0.05 * a))
	# Dönen ışınlar
	for i in 8:
		var ang := _t * 0.9 + TAU * i / 8.0
		var d := Vector2(cos(ang), sin(ang))
		var L := (34.0 if i % 2 == 0 else 26.0) * sc
		draw_colored_polygon(PackedVector2Array([p + d * 22.0 * sc + d.orthogonal() * 4.0, p + d * (22.0 * sc + L), p + d * 22.0 * sc - d.orthogonal() * 4.0]), Color(1.0, 0.85, 0.4, 0.55 * a))
	# Kristal: iki tonlu yüzey (sol ışık alır, sağ gölgede)
	var r := 16.0 * sc
	var top := p + Vector2(0, -r * 1.5)
	var bot := p + Vector2(0, r * 1.3)
	var lft := p + Vector2(-r, -r * 0.1)
	var rgt := p + Vector2(r, r * 0.1)
	draw_colored_polygon(PackedVector2Array([top, p, bot, lft]), Color(1.0, 0.9, 0.55, a))
	draw_colored_polygon(PackedVector2Array([top, rgt, bot, p]), Color(1.0, 0.62, 0.2, a))
	var ol := PackedVector2Array([top, rgt, bot, lft, top])
	draw_polyline(ol, Color(0.55, 0.28, 0.05, 0.9 * a), 2.0, true)
	draw_line(top.lerp(lft, 0.3), top.lerp(p, 0.8), Color(1, 1, 1, 0.8 * a), 2.0, true)
	# Parıltı yıldızı
	var k := pulse
	draw_line(top + Vector2(-10 * k, 0), top + Vector2(10 * k, 0), Color(1, 1, 1, 0.8 * k * a), 2.0, true)
	draw_line(top + Vector2(0, -10 * k), top + Vector2(0, 10 * k), Color(1, 1, 1, 0.8 * k * a), 2.0, true)


func _ellipse(c: Vector2, rx: float, ry: float, a0: float, a1: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	var n := 28
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, w, true)


func _draw_ring(r: Dictionary) -> void:
	var c: Vector2 = r["pos"]
	if r["done"]:
		var k: float = clampf(r["t"] / 0.4, 0.0, 1.0)
		if k >= 1.0:
			return
		if r["hit"]:
			# Geçildi: halka parlayıp büyüyerek dağılır
			_ellipse(c, RING_RX * (1.0 + k), RING_RY * (1.0 + k * 0.6), 0.0, TAU, Color(1.0, 0.92, 0.6, 1.0 - k), 6.0)
		else:
			_ellipse(c, RING_RX, RING_RY, 0.0, TAU, Color(0.5, 0.5, 0.55, 0.5 * (1.0 - k)), 4.0)
		return
	var pulse := 0.8 + 0.2 * sin(_t * 7.0 + c.y * 0.02)
	_ellipse(c, RING_RX + 10.0, RING_RY + 10.0, 0.0, TAU, Color(1.0, 0.5, 0.15, 0.18 * pulse), 14.0)
	_ellipse(c, RING_RX, RING_RY, 0.0, TAU, Color(1.0, 0.62, 0.22, 0.95), 7.0)
	_ellipse(c, RING_RX, RING_RY, 0.0, TAU, Color(1.0, 0.95, 0.75, pulse), 2.5)
	# Halkanın üstünde dönen kıvılcım
	var a := _t * 4.0 + c.x * 0.01
	draw_circle(c + Vector2(cos(a) * RING_RX, sin(a) * RING_RY), 5.0, Color(1.0, 0.97, 0.8))


func _draw_pillar(p: Dictionary) -> void:
	var x: float = p["x"]
	var top: float = p["gap_y"] - p["gap"] * 0.5
	var bot: float = p["gap_y"] + p["gap"] * 0.5
	var hw := PILLAR_W * 0.5
	var body := tint.darkened(0.45)
	var side := tint.darkened(0.2)
	if p["hit"]:
		body = body.lerp(Color(0.55, 0.2, 0.15), 0.4)
	var g := 0.6 + 0.4 * sin(_t * 5.0 + x * 0.01)
	# Boşluk: hedef belli olsun diye içi sıcak, yumuşak bir ışıkla dolu
	if not p["done"]:
		draw_rect(Rect2(x - hw - 30.0, top, PILLAR_W + 60.0, bot - top), Color(1.0, 0.6, 0.2, 0.07 + 0.05 * g))
	for part in [[-40.0, top], [bot, ground_y + 200.0]]:
		var y0: float = part[0]
		var y1: float = part[1]
		draw_rect(Rect2(x - hw, y0, PILLAR_W, y1 - y0), body)
		# Işık alan yan yüz (alev soldan gelir)
		draw_rect(Rect2(x - hw, y0, 14.0, y1 - y0), side)
		draw_rect(Rect2(x + hw - 8.0, y0, 8.0, y1 - y0), body.darkened(0.3))
	# Taş bloklar: yatay derzler ve şaşırtmalı dikey derzler
	var seam := body.darkened(0.35)
	var hl := side.lightened(0.1)
	for part in [[-40.0, top - 22.0], [bot + 22.0, ground_y + 40.0]]:
		var y := float(part[0]) + 64.0
		var row := 0
		while y < float(part[1]):
			draw_line(Vector2(x - hw, y), Vector2(x + hw, y), seam, 2.0)
			draw_line(Vector2(x - hw, y + 2.0), Vector2(x + hw, y + 2.0), Color(hl, 0.35), 1.0)
			var vx := x + (-8.0 if row % 2 == 0 else 14.0)
			draw_line(Vector2(vx, y - 62.0), Vector2(vx, y), Color(seam, 0.7), 2.0)
			y += 64.0
			row += 1
	# Boşluğa bakan ağızlar: kızgın kor gibi parlar
	var hot := Color(1.0, 0.55, 0.18, 0.95 * g) if not p["done"] else Color(1.0, 0.8, 0.5, 0.4)
	draw_rect(Rect2(x - hw - 8.0, top - 22.0, PILLAR_W + 16.0, 22.0), tint.lightened(0.05))
	draw_rect(Rect2(x - hw - 8.0, bot, PILLAR_W + 16.0, 22.0), tint.lightened(0.05))
	draw_line(Vector2(x - hw - 8.0, top), Vector2(x + hw + 8.0, top), hot, 4.0)
	draw_line(Vector2(x - hw - 8.0, bot), Vector2(x + hw + 8.0, bot), hot, 4.0)
	draw_circle(Vector2(x, top), 18.0, Color(1.0, 0.55, 0.2, 0.18 * g))
	draw_circle(Vector2(x, bot), 18.0, Color(1.0, 0.55, 0.2, 0.18 * g))
	# Kayan geçit: boşluğun hareket yönünü gösteren ok ve zincir
	if p.has("amp") and not p["done"]:
		var vy := cos(_t * float(p["spd"]) + float(p["ph"]))
		var ay := float(p["gap_y"]) + (-1.0 if vy < 0.0 else 1.0) * 26.0
		var dir := -1.0 if vy < 0.0 else 1.0
		var ac := Color(1.0, 0.85, 0.5, 0.75)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 14.0, ay - dir * 8.0), Vector2(x, ay + dir * 10.0), Vector2(x + 14.0, ay - dir * 8.0)]), ac)
		draw_line(Vector2(x, -40.0), Vector2(x, top - 22.0), Color(0.75, 0.7, 0.65, 0.35), 3.0)
	# Kaya çatlakları, içlerinde sönük kor
	for i in 4:
		var yy := top - 70.0 - i * 120.0
		if yy > 0.0:
			draw_line(Vector2(x - hw + 14.0, yy), Vector2(x + 4.0, yy - 28.0), Color(1.0, 0.45, 0.15, 0.35), 2.0)
		var yb := bot + 80.0 + i * 120.0
		if yb < ground_y:
			draw_line(Vector2(x + hw - 12.0, yb), Vector2(x - 6.0, yb + 24.0), Color(1.0, 0.45, 0.15, 0.35), 2.0)
