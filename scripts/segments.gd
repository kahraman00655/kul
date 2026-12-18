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
	shards = shards.filter(func(d: Dictionary) -> bool: return d["pos"].x > -120.0 and not (d["got"] and d["t"] > SHARD_POP))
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


## Güneş parçası: eski güneşten kopmuş altın kristal.
## Kendi ekseninde döner (yüzeyler ışığa göre renk değiştirir), süzülür, çevresine titreyen ışık saçar.
## Toplanınca: kısa süre büyüyüp beyaz parlar, sonra ışın ve kıvılcım saçarak kaybolur (0.6 sn).
const SHARD_POP := 0.6


func _draw_shard(sh: Dictionary) -> void:
	var ph: float = sh["pos"].y * 0.013
	var p: Vector2 = sh["pos"] + Vector2(0, sin(_t * 2.6 + ph) * 8.0)
	var a := 1.0
	var sc := 1.0
	var flash := 0.0
	var t: float = sh["t"]
	if sh["got"]:
		if t < 0.14:
			var k := t / 0.14
			sc = 1.0 + 0.55 * k
			flash = k
		else:
			var k := clampf((t - 0.14) / (SHARD_POP - 0.14), 0.0, 1.0)
			sc = 1.55 * (1.0 - k * k)
			flash = 1.0 - k
			a = 1.0 - k * k
		_draw_shard_burst(p, t)
	var pulse := 0.5 + 0.5 * sin(_t * 4.0 + ph)
	var flick := 0.85 + 0.15 * sin(_t * 17.0 + ph * 3.0) * sin(_t * 7.3)
	# Dinamik ışık: titreyen, nefes alan sıcak hale
	var glow_r := (54.0 + pulse * 8.0) * flick * maxf(sc, 1.0)
	for i in 7:
		var f := 1.0 - i / 7.0
		draw_circle(p, glow_r * f, Color(1.0, 0.72 + 0.04 * i, 0.3, (0.045 + 0.02 * flash) * a))
	# Dönen ışınlar (ince, uzun-kısa sıralı)
	for i in 10:
		var ang := _t * 0.7 + TAU * i / 10.0
		var d := Vector2(cos(ang), sin(ang))
		var L := ((38.0 if i % 2 == 0 else 24.0) + pulse * 6.0 + flash * 40.0) * maxf(sc, 0.6)
		var r0 := 22.0 * sc
		draw_colored_polygon(PackedVector2Array([p + d * r0 + d.orthogonal() * 3.5, p + d * (r0 + L), p + d * r0 - d.orthogonal() * 3.5]),
			Color(1.0, 0.86, 0.45, (0.45 + 0.3 * flash) * a))
	if sc <= 0.02:
		return
	# Kristal: dikey eksende döner. Sırt çizgisi sağa-sola kayar, genişlik daralıp açılır.
	var spin := _t * 2.4 + ph
	var cw := absf(cos(spin))
	var r := 17.0 * sc
	var w := r * (0.45 + 0.55 * cw)
	var ridge := sin(spin) * w * 0.55
	var top := p + Vector2(0, -r * 1.7)
	var bot := p + Vector2(0, r * 1.45)
	var ul := p + Vector2(-w, -r * 0.55)
	var ur := p + Vector2(w, -r * 0.55)
	var ll := p + Vector2(-w * 0.82, r * 0.25)
	var lr := p + Vector2(w * 0.82, r * 0.25)
	var mt := p + Vector2(ridge, -r * 0.55)
	var mb := p + Vector2(ridge * 0.8, r * 0.25)
	var lit := 0.5 + 0.5 * sin(spin)
	var c_light := Color(1.0, 0.95, 0.7).lerp(Color(1.0, 0.78, 0.35), lit)
	var c_dark := Color(1.0, 0.6, 0.18).lerp(Color(1.0, 0.9, 0.6), lit)
	var c_crown := Color(1.0, 0.98, 0.85)
	var c_deep := Color(0.92, 0.45, 0.1)
	# Taç (üst) yüzeyleri
	draw_colored_polygon(PackedVector2Array([top, ul, mt]), _wa(c_crown.lerp(c_light, 0.4), a))
	draw_colored_polygon(PackedVector2Array([top, mt, ur]), _wa(c_light.lerp(c_dark, 0.5), a))
	# Gövde yüzeyleri
	draw_colored_polygon(PackedVector2Array([ul, mt, mb, ll]), _wa(c_light, a))
	draw_colored_polygon(PackedVector2Array([mt, ur, lr, mb]), _wa(c_dark, a))
	# Alt sivri uç
	draw_colored_polygon(PackedVector2Array([ll, mb, bot]), _wa(c_dark.lerp(c_deep, 0.35), a))
	draw_colored_polygon(PackedVector2Array([mb, lr, bot]), _wa(c_deep, a))
	# İç ışık: kristalin kalbi nabız gibi atar
	draw_circle(p + Vector2(ridge * 0.4, -r * 0.1), r * (0.28 + 0.1 * pulse), Color(1, 1, 0.9, (0.35 + 0.4 * flash) * a))
	# Kenar ve sırt çizgileri
	var edge := Color(0.55, 0.26, 0.04, 0.85 * a)
	draw_polyline(PackedVector2Array([top, ur, lr, bot, ll, ul, top]), edge, 2.0, true)
	draw_line(top, mt, Color(1, 1, 1, 0.55 * a), 1.5, true)
	draw_line(mt, mb, Color(1, 1, 1, 0.35 * a), 1.5, true)
	draw_line(ul, ur, Color(1, 0.95, 0.8, 0.5 * a), 1.2, true)
	# Toplanma parlaması: kristali beyaza boyar
	if flash > 0.0:
		draw_colored_polygon(PackedVector2Array([top, ur, lr, bot, ll, ul]), Color(1, 1, 1, 0.75 * flash * a))
	# Parıltı yıldızı: ışık yüzeye vurduğunda tepede çakar
	var k2 := pulse * cw
	if k2 > 0.25:
		var sp := top + Vector2(ridge * 0.5, r * 0.25)
		draw_line(sp + Vector2(-12 * k2, 0), sp + Vector2(12 * k2, 0), Color(1, 1, 1, 0.85 * k2 * a), 2.0, true)
		draw_line(sp + Vector2(0, -12 * k2), sp + Vector2(0, 12 * k2), Color(1, 1, 1, 0.85 * k2 * a), 2.0, true)


## Toplama patlaması: genişleyen ışık halkası + dışa saçılan altın kıvılcımlar
func _draw_shard_burst(p: Vector2, t: float) -> void:
	var k := clampf(t / SHARD_POP, 0.0, 1.0)
	var fade := 1.0 - k
	draw_arc(p, 20.0 + 120.0 * (1.0 - pow(1.0 - k, 3.0)), 0.0, TAU, 40, Color(1.0, 0.9, 0.55, 0.8 * fade), 4.0 * fade + 1.0, true)
	if k < 0.5:
		draw_circle(p, 30.0 + 90.0 * k, Color(1.0, 0.95, 0.8, 0.35 * (1.0 - k * 2.0)))
	for i in 16:
		var ang := TAU * i / 16.0 + float(i % 3) * 0.21
		var spd := 150.0 + float((i * 37) % 5) * 40.0
		var d := Vector2(cos(ang), sin(ang))
		var q := p + d * spd * t + Vector2(0, 160.0 * t * t)
		var sz := (4.0 if i % 2 == 0 else 2.6) * fade
		draw_line(q - d * 10.0 * fade, q, Color(1.0, 0.85, 0.4, 0.9 * fade), sz, true)
		draw_circle(q, sz * 0.7, Color(1, 1, 0.9, fade))


func _wa(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)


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
	if not p.has("seed"):
		p["seed"] = randi() % 1000
	var sd: int = p["seed"]
	var body := tint.darkened(0.55)
	var lit := tint.darkened(0.15)
	if p["hit"]:
		body = body.lerp(Color(0.5, 0.18, 0.12), 0.4)
	var g := 0.6 + 0.4 * sin(_t * 5.0 + x * 0.01)
	# Boşluk: iki kaya arasından sızan sıcak ışık (yuvarlak, yumuşak)
	if not p["done"]:
		var c := Vector2(x, p["gap_y"])
		var r := (bot - top) * 0.5
		for i in 4:
			var k := 1.0 - i / 4.0
			draw_circle(c, r * (0.45 + 0.25 * i), Color(1.0, 0.62, 0.25, (0.035 + 0.025 * g) * k))
	# Üst ve alt kaya: düz blok değil, doğal kenarlı sivri kaya
	_rock(x, hw, -60.0, top, sd, true, body, lit)
	_rock(x, hw, bot, ground_y + 200.0, sd + 7, false, body, lit)
	# Boşluğa bakan uçlar: kızgın kor gibi parlayan dudak
	var hot := Color(1.0, 0.55, 0.18, 0.95 * g) if not p["done"] else Color(1.0, 0.8, 0.5, 0.35)
	for e in [[top, -1.0], [bot, 1.0]]:
		var ey: float = e[0]
		var dir: float = e[1]
		var lip := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			var xx := lerpf(x - hw - 6.0, x + hw + 6.0, t)
			lip.append(Vector2(xx, ey + dir * (sin(t * PI) * 8.0 + _jit(sd + i, 3.0))))
		draw_polyline(lip, hot, 4.0, true)
		draw_polyline(lip, Color(1.0, 0.9, 0.6, 0.5 * g), 1.5, true)
		draw_circle(Vector2(x, ey - dir * 8.0), 22.0, Color(1.0, 0.55, 0.2, 0.12 * g))
	# Kayan geçit: boşluğun hareket yönünü gösteren ok ve zincir
	if p.has("amp") and not p["done"]:
		var vy := cos(_t * float(p["spd"]) + float(p["ph"]))
		var ay := float(p["gap_y"]) + (-1.0 if vy < 0.0 else 1.0) * 26.0
		var dir := -1.0 if vy < 0.0 else 1.0
		var ac := Color(1.0, 0.85, 0.5, 0.75)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 14.0, ay - dir * 8.0), Vector2(x, ay + dir * 10.0), Vector2(x + 14.0, ay - dir * 8.0)]), ac)
		draw_line(Vector2(x, -40.0), Vector2(x, top - 22.0), Color(0.75, 0.7, 0.65, 0.35), 3.0)


## Deterministik küçük sapma (kaya kenarları her karede titremesin)
func _jit(n: int, amp: float) -> float:
	return (fmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)) * amp


## Doğal kaya gövdesi: sol kenar ışık alır, katmanlı çatlaklar, uca doğru incelir
func _rock(x: float, hw: float, y0: float, y1: float, sd: int, tip_down: bool, body: Color, lit: Color) -> void:
	var step := 46.0
	var n := maxi(2, int(ceilf((y1 - y0) / step)))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n + 1:
		var y := lerpf(y0, y1, float(i) / n)
		# Uca yaklaştıkça hafifçe daralır
		var tip_d := (y1 - y) if tip_down else (y - y0)
		var narrow := clampf(tip_d / 90.0, 0.0, 1.0)
		var w := hw * lerpf(0.82, 1.0, narrow)
		left.append(Vector2(x - w + _jit(sd * 31 + i, 10.0) - 5.0, y))
		right.append(Vector2(x + w + _jit(sd * 17 + i, 10.0) - 5.0, y))
	var poly := PackedVector2Array(left)
	for i in range(right.size() - 1, -1, -1):
		poly.append(right[i])
	draw_colored_polygon(poly, body)
	# Işık alan sol kenar şeridi
	var rim := PackedVector2Array()
	for v in left:
		rim.append(v)
	for i in range(left.size() - 1, -1, -1):
		rim.append(left[i] + Vector2(16.0, 0.0))
	draw_colored_polygon(rim, Color(lit, 0.75))
	draw_polyline(left, lit.lightened(0.25), 2.0, true)
	# Gölgeli sağ kenar
	draw_polyline(right, body.darkened(0.4), 3.0, true)
	# Katman çizgileri ve içinde sönük kor olan çatlaklar
	for i in range(1, n):
		var a := left[i].lerp(right[i], 0.15)
		var b := left[i].lerp(right[i], 0.85)
		draw_line(a, b + Vector2(0, _jit(sd + i * 5, 8.0) - 4.0), body.darkened(0.3), 2.0, true)
		if i % 3 == 1:
			var c := left[i].lerp(right[i], 0.4)
			draw_line(c, c + Vector2(14.0, 22.0), Color(1.0, 0.45, 0.15, 0.4), 2.0, true)
