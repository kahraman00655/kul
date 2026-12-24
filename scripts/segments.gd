extends Node2D
## Bölümler: turun her 20 saniyede değişen oyun biçimleri.
## Halkalar: dalga çizen ateş halkaları, ortasından geç.
## Geçit: üstten ve alttan uzanan kaya sütunları, aradaki boşluktan geç.
## main.gd konumları üretir, kaydırır ve çarpışmayı denetler; bu düğüm yalnızca çizer.

const RING_RX := 34.0
const RING_RY := 66.0
const PILLAR_W := 74.0
const FxTex := preload("res://scripts/fx_tex.gd")
const Tris := preload("res://scripts/tris2d.gd")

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
	# Ekranın sağında henüz görünmeyen geçitler çizilmez (şekilleri de o zaman üretilir):
	# bölüm başında art arda gelen geçitlerin hepsi aynı karede üretilip takılma yapmasın.
	var vw := get_viewport_rect().size.x + 220.0
	for p in pillars:
		if float(p["x"]) < vw:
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
	if not p.has("seed"):
		p["seed"] = randi() % 1000
	var sd: int = p["seed"]
	var w := _world_index()
	# Şekiller bir kez üretilir (dünyaya ve tohuma bağlı): her karede titremez, ucuzdur
	if int(p.get("gw", -1)) != w or not p.has("gfx"):
		p["gw"] = w
		p["gfx"] = [_build_gate(w, sd, -1.0), _build_gate(w, sd + 7, 1.0)]
	var q := FxTex.quality(self)
	var g := 0.6 + 0.4 * sin(_t * 5.0 + x * 0.01)
	var hot: Color = GATE_RIM[w]
	# Boşluk: iki kaya arasından sızan sıcak ışık (yuvarlak, yumuşak)
	if not p["done"]:
		var c := Vector2(x, p["gap_y"])
		var r := (bot - top) * 0.5
		if q >= 1:
			FxTex.glow(self, c, r * 1.15, Color(hot.lerp(Color(1.0, 0.62, 0.25), 0.5), 0.16 + 0.08 * g))
		else:
			draw_circle(c, r * 0.6, Color(1.0, 0.62, 0.25, 0.06 + 0.03 * g))
	var gfx: Array = p["gfx"]
	for half in 2:
		var s := -1.0 if half == 0 else 1.0
		var ey := top if half == 0 else bot
		var c: Dictionary = gfx[half]
		draw_set_transform(Vector2(x, ey))
		# Durağan şekiller bir kez tek üçgen dizisine yazılır (kalite başına): her karede
		# yüzlerce ayrı çizim çağrısı yerine bir çağrı. Ekran dışındaki parçalar zaten görünmez.
		var bk = c.get("bake%d" % q)
		if bk == null:
			bk = _bake_items(c["items"], q)
			c["bake%d" % q] = bk
		if not (bk as Tris).is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), bk.idx, bk.pts, bk.cols)
		if p["hit"]:
			draw_colored_polygon(c["body"], Color(0.8, 0.2, 0.1, 0.28))
		_gate_dyn(w, c, s, q, g, sd + half * 7)
		# Boşluğa bakan uç: çarpışma sınırını tam gösteren parlak kenar (dünya renginde)
		var l: float = c["l"]
		var rr: float = c["r"]
		var a := 0.95 * g if not p["done"] else 0.35
		if q >= 1:
			FxTex.glow(self, Vector2((l + rr) * 0.5, -s * 4.0), (rr - l) * 0.6, Color(hot, 0.22 * a))
		draw_line(Vector2(l - 1.0, s * 1.5), Vector2(rr + 1.0, s * 1.5), Color(hot, a), 4.0, true)
		draw_line(Vector2(l + 2.0, s * 0.5), Vector2(rr - 2.0, s * 0.5), Color(1.0, 0.96, 0.85, 0.6 * a), 1.5, true)
	draw_set_transform(Vector2.ZERO)
	# Kayan geçit: boşluğun hareket yönünü gösteren ok ve zincir
	if p.has("amp") and not p["done"]:
		var vy := cos(_t * float(p["spd"]) + float(p["ph"]))
		var ay := float(p["gap_y"]) + (-1.0 if vy < 0.0 else 1.0) * 26.0
		var dir := -1.0 if vy < 0.0 else 1.0
		var ac := Color(1.0, 0.85, 0.5, 0.75)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 14.0, ay - dir * 8.0), Vector2(x, ay + dir * 10.0), Vector2(x + 14.0, ay - dir * 8.0)]), ac)
		draw_line(Vector2(x, -40.0), Vector2(x, top - 22.0), Color(0.75, 0.7, 0.65, 0.35), 3.0)


## Geçidin durağan öğeleri -> tek üçgen dizisi (çizim sırası korunur)
func _bake_items(items: Array, q: int) -> Tris:
	var tr := Tris.new()
	for it: Array in items:
		if int(it[1]) > q:
			continue
		match int(it[0]):
			0:
				tr.colored_polygon(it[3], it[4])
			1:
				tr.polyline(it[3], it[4], it[5], q >= 1)
			2:
				tr.circle(it[3], it[4], it[5])
	return tr


## Deterministik küçük sapma (kaya kenarları her karede titremesin)
func _jit(n: int, amp: float) -> float:
	return (fmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)) * amp


# ---------------------------------------------------------------- dünyaya özel geçitler
## Her dünyanın geçidi kendi malzemesinden: orman kütüğü, bozkır kumtaşı, çöl peribacası,
## bataklık kökü, buz kaya, harabe sütunu, obsidyen. Yerel koordinat: (0,0) boşluğa bakan
## ucun ortası, gövde s yönünde uzar (s=-1 üst kaya, s=1 alt kaya). Çarpışma değişmez.

## Boşluğa bakan kenarın parlak çizgisi (dünya başına)
const GATE_RIM := [Color(1.0, 0.8, 0.45), Color(1.0, 0.82, 0.5), Color(1.0, 0.9, 0.62), Color(0.7, 1.0, 0.45),
	Color(0.8, 0.95, 1.0), Color(1.0, 0.85, 0.55), Color(1.0, 0.62, 0.2)]
const GATE_LEN := 1400.0   # gövde uzunluğu (ekran dışına taşar)
const GATE_DET := 1000.0   # ayrıntılar bu uzaklığa kadar (görünen kısım)

var world_override := -1
var _bi: Array = []


func _world_index() -> int:
	if world_override >= 0:
		return clampi(world_override, 0, 6)
	if not is_inside_tree():
		return 0
	var m := get_tree().current_scene
	if m == null:
		return 0
	var b: Variant = m.get("backdrop")
	if b == null or not (b is Object):
		return 0
	var ti: Variant = (b as Object).get("theme_index")
	return clampi(int(ti) if ti != null else 0, 0, 6)


func _build_gate(w: int, sd: int, s: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sd * 7919 + w * 131 + (1 if s > 0.0 else 0))
	_bi = []
	var hw := PILLAR_W * 0.5
	var c: Dictionary
	match w:
		0: c = _g_forest(rng, s, hw)
		1: c = _g_steppe(rng, s, hw)
		2: c = _g_desert(rng, s, hw)
		3: c = _g_swamp(rng, s, hw)
		4: c = _g_snow(rng, s, hw)
		5: c = _g_ruins(rng, s, hw)
		_: c = _g_forge(rng, s, hw)
	c["items"] = _bi
	_bi = []
	return c


func _P(pts: PackedVector2Array, col: Color, mq := 0) -> void:
	# Yalnızca üçgenlenebilen (kendini kesmeyen) çokgenler: "Invalid polygon" olmasın
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	_bi.append([0, mq, _dmin(pts), pts, col])


func _L(pts: PackedVector2Array, col: Color, wd: float, mq := 0) -> void:
	if pts.size() >= 2:
		_bi.append([1, mq, _dmin(pts), pts, col, wd])


func _C(c: Vector2, r: float, col: Color, mq := 0) -> void:
	_bi.append([2, mq, absf(c.y) - r, c, r, col])


## Öğenin uca en yakın noktası: ekran dışında kalan ayrıntılar çizilmez
func _dmin(pts: PackedVector2Array) -> float:
	var m := INF
	for v in pts:
		m = minf(m, absf(v.y))
	return m


## Gövde satırları: wf(d) -> Vector2(merkez kayması, yarı genişlik)
func _rows(s: float, step: float, wf: Callable) -> Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := int(ceilf(GATE_LEN / step))
	for i in n + 1:
		var d := minf(i * step, GATE_LEN)
		var cw: Vector2 = wf.call(d)
		left.append(Vector2(cw.x - cw.y, s * d))
		right.append(Vector2(cw.x + cw.y, s * d))
	return [left, right]


func _hull(lf: PackedVector2Array, rt: PackedVector2Array, i0 := 0, i1 := -1) -> PackedVector2Array:
	if i1 < 0:
		i1 = lf.size() - 1
	var poly := PackedVector2Array()
	for i in range(i0, i1 + 1):
		poly.append(lf[i])
	for i in range(i1, i0 - 1, -1):
		poly.append(rt[i])
	return poly


## Gövdenin boyuna şerit (t0..t1 enine oran)
func _band(lf: PackedVector2Array, rt: PackedVector2Array, t0: float, t1: float, i1 := -1) -> PackedVector2Array:
	if i1 < 0:
		i1 = lf.size() - 1
	var poly := PackedVector2Array()
	for i in i1 + 1:
		poly.append(lf[i].lerp(rt[i], t0))
	for i in range(i1, -1, -1):
		poly.append(lf[i].lerp(rt[i], t1))
	return poly


## Uçtan d uzaklıkta, enine t oranındaki nokta
func _at(lf: PackedVector2Array, rt: PackedVector2Array, d: float, t: float) -> Vector2:
	var st := absf(lf[1].y - lf[0].y)
	var f := clampf(d / st, 0.0, lf.size() - 1.001)
	var i := int(f)
	var k := f - i
	return lf[i].lerp(lf[i + 1], k).lerp(rt[i].lerp(rt[i + 1], k), t)


func _ell(c: Vector2, rx: float, ry: float, n := 14, a0 := 0.0, a1 := TAU) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var full := is_equal_approx(a1 - a0, TAU)
	var cnt := n if full else n + 1
	for i in cnt:
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Sivri yaprak / bıçak: taban b, yön dir, uzunluk ln, genişlik wd
func _leaf(b: Vector2, dir: Vector2, ln: float, wd: float, col: Color, mq := 0) -> void:
	var n := Vector2(-dir.y, dir.x)
	_P(PackedVector2Array([b, b + dir * ln * 0.45 + n * wd, b + dir * ln, b + dir * ln * 0.45 - n * wd]), col, mq)


func _blade(b: Vector2, dir: Vector2, ln: float, wd: float, col: Color, mq := 0) -> void:
	var n := Vector2(-dir.y, dir.x)
	_P(PackedVector2Array([b - n * wd, b + n * wd, b + dir * ln]), col, mq)


func _shade_body(lf: PackedVector2Array, rt: PackedVector2Array, base: Color, lit: Color, dark: Color, rim: Color) -> void:
	_P(_hull(lf, rt), base)
	_P(_band(lf, rt, 0.0, 0.26), lit)
	_P(_band(lf, rt, 0.74, 1.0), dark)
	_L(lf, rim, 2.0)
	_L(rt, dark.darkened(0.35), 2.5)


# Orman: kabuklu kütük, kesik uçta yıllık halkalar, yosun, yapraklı dal ve raf mantarı
func _g_forest(rng: RandomNumberGenerator, s: float, hw: float) -> Dictionary:
	var ph := rng.randf() * TAU
	var lr := _rows(s, 40.0, func(d: float) -> Vector2:
		return Vector2(2.5 * sin(d * 0.006 + ph), hw - 1.0 + 3.0 * sin(d * 0.013 + ph) + rng.randf_range(-1.2, 1.2)))
	var lf: PackedVector2Array = lr[0]
	var rt: PackedVector2Array = lr[1]
	_shade_body(lf, rt, Color(0.3, 0.19, 0.12), Color(0.46, 0.31, 0.19), Color(0.16, 0.1, 0.06), Color(0.62, 0.45, 0.28))
	_P(_band(lf, rt, 0.04, 0.1), Color(0.56, 0.4, 0.25, 0.8), 1)
	# Kabuk oluklari: kesik kesik, hafif dalgalı boyuna çizgiler
	for k in 6:
		var t := 0.12 + k * 0.15 + rng.randf_range(-0.03, 0.03)
		var d := rng.randf_range(16.0, 40.0)
		while d < GATE_DET:
			var seg := rng.randf_range(50.0, 140.0)
			var pts := PackedVector2Array()
			var dd := d
			while dd <= minf(d + seg, GATE_DET):
				pts.append(_at(lf, rt, dd, t) + Vector2(sin(dd * 0.05 + k * 1.7) * 2.5, 0.0))
				dd += 14.0
			var dark := t > 0.3
			_L(pts, Color(0.14, 0.08, 0.05) if dark else Color(0.3, 0.2, 0.12), 2.6 if dark else 2.0, 1)
			if dark and pts.size() >= 2:
				var hl := PackedVector2Array()
				for v in pts:
					hl.append(v + Vector2(-2.5, 0.0))
				_L(hl, Color(0.42, 0.29, 0.18, 0.7), 1.0, 2)
			d += seg + rng.randf_range(14.0, 40.0)
	# Budak
	for i in 2:
		var kc := _at(lf, rt, rng.randf_range(120.0, 600.0), rng.randf_range(0.35, 0.65))
		_P(_ell(kc, 7.0, 10.0), Color(0.14, 0.08, 0.05))
		_L(_ell(kc, 9.0, 13.0, 14, 0.0, TAU) + PackedVector2Array([kc + Vector2(9.0, 0.0)]), Color(0.45, 0.3, 0.18), 1.5, 1)
		_P(_ell(kc + Vector2(-1.5, 0.0), 3.0, 5.0, 8), Color(0.32, 0.2, 0.12))
	# Yosun: ışık alan yanda yeşil öbekler
	var md := rng.randf_range(20.0, 60.0)
	for i in 9:
		var mp := _at(lf, rt, md + i * rng.randf_range(10.0, 16.0), rng.randf_range(0.02, 0.2))
		_C(mp, rng.randf_range(4.0, 7.5), Color(0.24, 0.42, 0.16, 0.95))
		_C(mp + Vector2(-1.5, -1.5), rng.randf_range(2.0, 3.5), Color(0.42, 0.62, 0.26), 1)
	# Arkadaki yanda yapraklı kırık dal
	var bd := rng.randf_range(150.0, 330.0)
	var bp := _at(lf, rt, bd, 1.0) + Vector2(-2.0, 0.0)
	var bdir := Vector2(1.0, -0.55).normalized()
	var bn := Vector2(-bdir.y, bdir.x)
	_P(PackedVector2Array([bp + bn * 7.0, bp - bn * 7.0, bp + bdir * 30.0 - bn * 3.0, bp + bdir * 34.0 + bn * 2.5]), Color(0.3, 0.19, 0.12))
	_L(PackedVector2Array([bp - bn * 6.0, bp + bdir * 32.0 - bn * 2.0]), Color(0.5, 0.35, 0.22), 1.5)
	var tip := bp + bdir * 32.0
	for j in 6:
		var a := -1.3 + j * 0.48 + rng.randf_range(-0.15, 0.15)
		var ld := bdir.rotated(a)
		var col := Color(0.25, 0.5, 0.2) if j % 2 == 0 else Color(0.4, 0.66, 0.28)
		_leaf(tip + bdir * rng.randf_range(-12.0, 0.0), ld, rng.randf_range(14.0, 20.0), 5.0, col)
	# Raf mantarı (arkadaki yanda, dalın altında)
	var fd := bd + rng.randf_range(90.0, 180.0)
	for j in 2:
		var fp := _at(lf, rt, fd + j * 14.0, 1.0)
		_P(_ell(fp + Vector2(1.0, 0.0), 11.0 - j * 3.0, 5.0, 10, -PI * 0.5, PI * 0.5), Color(0.78, 0.6, 0.36))
		_L(_ell(fp + Vector2(1.0, 0.0), 11.0 - j * 3.0, 5.0, 10, -PI * 0.5, PI * 0.5), Color(0.95, 0.82, 0.55), 1.5, 1)
	# Kesik uç: açık renkli kesit ve yıllık halkalar
	var l0 := lf[0].x
	var r0 := rt[0].x
	var cc := Vector2((l0 + r0) * 0.5, s * 6.0)
	var rx := (r0 - l0) * 0.5
	_P(_ell(cc, rx, 6.0, 18), Color(0.74, 0.55, 0.33))
	_L(_ell(cc, rx * 0.72, 4.2, 18) + PackedVector2Array([cc + Vector2(rx * 0.72, 0.0)]), Color(0.58, 0.4, 0.23), 1.5, 1)
	_L(_ell(cc, rx * 0.42, 2.6, 14) + PackedVector2Array([cc + Vector2(rx * 0.42, 0.0)]), Color(0.58, 0.4, 0.23), 1.2, 1)
	_C(cc, 1.6, Color(0.45, 0.3, 0.18))
	return {"l": l0, "r": r0, "body": _hull(lf, rt)}


# Bozkır: katmanlı, rüzgârla aşınmış kumtaşı; çıkıntılı katmanlarda kuru ot öbekleri
func _g_steppe(rng: RandomNumberGenerator, s: float, hw: float) -> Dictionary:
	var tones := [Color(0.62, 0.4, 0.26), Color(0.71, 0.49, 0.31), Color(0.54, 0.33, 0.21), Color(0.67, 0.44, 0.28)]
	var d := 0.0
	var idx := 0
	var body := PackedVector2Array()
	var lpts := PackedVector2Array()
	var rpts := PackedVector2Array()
	var l0 := -hw
	var r0 := hw
	var tufts := 0
	while d < GATE_LEN:
		var h := rng.randf_range(22.0, 46.0) if d < GATE_DET else GATE_LEN - d + 4.0
		var w0 := hw + rng.randf_range(-6.0, 3.0)
		var w1 := w0 + rng.randf_range(-4.0, 3.0)
		var cx := rng.randf_range(-3.0, 3.0)
		if idx == 0:
			w0 = hw
			w1 = hw - 1.0
			cx = 0.0
		var a := Vector2(cx - w0, s * d)
		var b := Vector2(cx + w0, s * d)
		var c := Vector2(cx + w1, s * (d + h))
		var e := Vector2(cx - w1, s * (d + h))
		var col: Color = tones[(idx + (1 if rng.randf() < 0.3 else 0)) % tones.size()]
		_P(PackedVector2Array([a, b, c, e]), col)
		_P(PackedVector2Array([a, a + Vector2(11.0, 0.0), e + Vector2(11.0, 0.0), e]), col.lightened(0.18))
		_P(PackedVector2Array([b - Vector2(10.0, 0.0), b, c, c - Vector2(10.0, 0.0)]), col.darkened(0.35))
		# Katman sınırı: üstte ışık alan çizgi, altta gölge
		var up_a := a if s > 0.0 else e
		var up_b := b if s > 0.0 else c
		_L(PackedVector2Array([up_a, up_b]), col.lightened(0.32), 2.0)
		_L(PackedVector2Array([up_a + Vector2(0.0, 2.5), up_b + Vector2(0.0, 2.5)]), col.darkened(0.25), 1.2, 1)
		lpts.append(a)
		rpts.append(b)
		if idx == 0:
			l0 = a.x
			r0 = b.x
		# Aşınma delikleri ve ince dikey çatlak
		if d < GATE_DET:
			if rng.randf() < 0.45:
				var hp := Vector2(cx + rng.randf_range(-w0 * 0.5, w0 * 0.5), s * (d + h * 0.5))
				_P(_ell(hp, rng.randf_range(2.5, 5.0), 2.2, 8), col.darkened(0.45), 1)
			if rng.randf() < 0.3:
				var kx := cx + rng.randf_range(-w0 * 0.4, w0 * 0.4)
				_L(PackedVector2Array([Vector2(kx, s * d), Vector2(kx + 3.0, s * (d + h * 0.6)), Vector2(kx + 1.0, s * (d + h))]), col.darkened(0.4), 1.3, 1)
			# Kuru ot: çıkıntıdan dışa ve yukarı
			if d > 34.0 and d < 600.0 and tufts < 3 and rng.randf() < 0.4:
				tufts += 1
				var side := 1.0 if rng.randf() < 0.65 else -1.0
				var base := (b if side > 0.0 else a) if s > 0.0 else (c if side > 0.0 else e)
				for j in 8:
					var ang := lerpf(-0.1, -1.3, j / 7.0) + rng.randf_range(-0.1, 0.1)
					var dir := Vector2(cos(ang) * side, sin(ang))
					var gc := Color(0.86, 0.73, 0.38) if j % 2 == 0 else Color(0.66, 0.54, 0.27)
					_blade(base + Vector2(-side * 3.0, 0.0), dir, rng.randf_range(14.0, 24.0), 2.0, gc)
		d += h
		idx += 1
	return {"l": l0, "r": r0, "body": PackedVector2Array([Vector2(-hw, 0.0), Vector2(hw, 0.0), Vector2(hw, s * GATE_LEN), Vector2(-hw, s * GATE_LEN)])}


# Çöl: rüzgârın yonttuğu pürüzsüz peri bacası, dalgalı katmanlar, şapka kaya, dökülen kum, kaktüs
func _g_desert(rng: RandomNumberGenerator, s: float, hw: float) -> Dictionary:
	var ph := rng.randf() * TAU
	var ph2 := rng.randf() * TAU
	var lr := _rows(s, 22.0, func(d: float) -> Vector2:
		var neck := smoothstep(26.0, 120.0, d)
		var wv := 0.08 * sin(d * 0.016 + ph) + 0.04 * sin(d * 0.041 + ph2)
		return Vector2(2.5 * sin(d * 0.005 + ph2), hw * (0.8 + 0.16 * neck + wv * neck)))
	var lf: PackedVector2Array = lr[0]
	var rt: PackedVector2Array = lr[1]
	_shade_body(lf, rt, Color(0.8, 0.57, 0.36), Color(0.93, 0.72, 0.48), Color(0.56, 0.35, 0.22), Color(1.0, 0.86, 0.62))
	# Dalgalı katmanlar
	var d := rng.randf_range(34.0, 50.0)
	var k := 0
	while d < GATE_DET:
		var pts := PackedVector2Array()
		var wph := rng.randf() * TAU
		for j in 9:
			var t := j / 8.0
			pts.append(_at(lf, rt, d, t) + Vector2(0.0, sin(t * TAU + wph) * 3.0))
		var cols := [Color(0.95, 0.75, 0.52, 0.55), Color(0.66, 0.43, 0.27, 0.55), Color(0.86, 0.5, 0.3, 0.45)]
		_L(pts, cols[k % 3], rng.randf_range(3.0, 7.0), 0 if k % 2 == 0 else 1)
		d += rng.randf_range(16.0, 34.0)
		k += 1
	# Rüzgâr oyukları (gölgeli yanda)
	for i in 3:
		var hp := _at(lf, rt, rng.randf_range(140.0, 700.0), rng.randf_range(0.55, 0.8))
		_P(_ell(hp, rng.randf_range(4.0, 7.0), rng.randf_range(6.0, 11.0), 10), Color(0.5, 0.31, 0.2), 1)
		_P(_ell(hp + Vector2(-1.5, -1.5), 2.5, 4.0, 8), Color(0.4, 0.24, 0.15), 1)
	# Şapka kaya: uçta koyu, sert katman (gövdeyle aynı genişlikte, boşluğa taşmaz)
	var cap := PackedVector2Array([Vector2(-hw, 0.0), Vector2(hw, 0.0), Vector2(hw + 1.0, s * 8.0), Vector2(hw - 3.0, s * 22.0),
		Vector2(-(hw - 6.0), s * 24.0), Vector2(-(hw + 1.0), s * 9.0)])
	_P(cap, Color(0.6, 0.36, 0.22))
	_P(PackedVector2Array([Vector2(-hw, 0.0), Vector2(-hw + 12.0, 0.0), Vector2(-hw + 8.0, s * 23.0), Vector2(-(hw - 6.0), s * 24.0), Vector2(-(hw + 1.0), s * 9.0)]), Color(0.75, 0.48, 0.3))
	_L(PackedVector2Array([Vector2(-(hw - 6.0), s * 24.0), Vector2(hw - 3.0, s * 22.0)]), Color(0.4, 0.22, 0.13), 2.5)
	_L(PackedVector2Array([Vector2(-hw + 4.0, s * 12.0), Vector2(hw - 4.0, s * 13.0)]), Color(0.5, 0.29, 0.17, 0.7), 1.5, 1)
	# Kaktüs: arkadaki yanda küçük bir çıkıntının üstünde (yalnız alt kayada)
	var cact := Vector2.ZERO
	if s > 0.0:
		var cd := rng.randf_range(110.0, 220.0)
		var lp := _at(lf, rt, cd, 1.0)
		_P(PackedVector2Array([lp + Vector2(-4.0, -3.0), lp + Vector2(16.0, -2.0), lp + Vector2(12.0, 6.0), lp + Vector2(-4.0, 9.0)]), Color(0.62, 0.4, 0.25))
		_L(PackedVector2Array([lp + Vector2(-4.0, -3.0), lp + Vector2(16.0, -2.0)]), Color(0.95, 0.76, 0.5), 1.5)
		var cb := lp + Vector2(7.0, -3.0)
		var cg := Color(0.32, 0.52, 0.27)
		_P(PackedVector2Array([lp + Vector2(-4.0, -3.0), lp + Vector2(22.0, -2.0), lp + Vector2(18.0, 8.0), lp + Vector2(-4.0, 11.0)]), Color(0.62, 0.4, 0.25))
		_P(PackedVector2Array([cb + 1.4 * Vector2(-4.0, 0.0), cb + 1.4 * Vector2(4.0, 0.0), cb + 1.4 * Vector2(4.0, -27.0), cb + 1.4 * Vector2(2.5, -31.0), cb + 1.4 * Vector2(-2.5, -31.0), cb + 1.4 * Vector2(-4.0, -27.0)]), cg)
		_P(PackedVector2Array([cb + 1.4 * Vector2(3.0, -12.0), cb + 1.4 * Vector2(11.0, -12.0), cb + 1.4 * Vector2(11.0, -22.0), cb + 1.4 * Vector2(8.0, -22.0), cb + 1.4 * Vector2(8.0, -16.0), cb + 1.4 * Vector2(3.0, -16.0)]), cg)
		_P(PackedVector2Array([cb + 1.4 * Vector2(-3.0, -16.0), cb + 1.4 * Vector2(-9.0, -16.0), cb + 1.4 * Vector2(-9.0, -24.0), cb + 1.4 * Vector2(-6.5, -24.0), cb + 1.4 * Vector2(-6.5, -19.0), cb + 1.4 * Vector2(-3.0, -19.0)]), cg)
		_L(PackedVector2Array([cb + 1.4 * Vector2(-1.5, -2.0), cb + 1.4 * Vector2(-1.5, -29.0)]), Color(0.5, 0.72, 0.4), 1.2, 1)
		_C(cb + 1.4 * Vector2(0.0, -32.0), 2.2, Color(1.0, 0.55, 0.6), 1)
		cact = cb
	return {"l": -hw, "r": hw, "body": _hull(lf, rt), "pour": [Vector2(-(hw + 1.0), s * 9.0), Vector2(hw + 1.0, s * 8.0)], "cact": cact}


# Bataklık: burulmuş mangrov kökleri, çürük kütük ucu, sarkan yosun, ışıldayan mantarlar
func _g_swamp(rng: RandomNumberGenerator, s: float, hw: float) -> Dictionary:
	var ph := rng.randf() * TAU
	var lr := _rows(s, 30.0, func(d: float) -> Vector2:
		return Vector2(5.0 * sin(d * 0.011 + ph), hw * (0.92 + 0.08 * sin(d * 0.023 + ph * 2.0)) + rng.randf_range(-1.5, 1.5)))
	var lf: PackedVector2Array = lr[0]
	var rt: PackedVector2Array = lr[1]
	_shade_body(lf, rt, Color(0.17, 0.17, 0.1), Color(0.28, 0.29, 0.17), Color(0.08, 0.08, 0.05), Color(0.42, 0.44, 0.26))
	# Burulmuş kök lifleri: gövdeyi saran halat gibi
	for k in 3:
		var pts := PackedVector2Array()
		var hl := PackedVector2Array()
		var dd := 14.0
		while dd < GATE_DET:
			var t := 0.5 + 0.4 * sin(dd * 0.026 + k * 2.1 + ph)
			var v := _at(lf, rt, dd, t)
			pts.append(v)
			hl.append(v + Vector2(-2.5, 0.0))
			dd += 12.0
		_L(pts, Color(0.26, 0.25, 0.15), 8.0, 0 if k == 0 else 1)
		_L(hl, Color(0.4, 0.4, 0.24, 0.8), 2.0, 1)
	# Çürük oyuklar ve liken
	for i in 3:
		var hp := _at(lf, rt, rng.randf_range(80.0, 650.0), rng.randf_range(0.3, 0.7))
		_P(_ell(hp, 5.0, 9.0, 10), Color(0.05, 0.05, 0.03))
		_L(_ell(hp, 6.5, 10.5, 12) + PackedVector2Array([hp + Vector2(6.5, 0.0)]), Color(0.36, 0.36, 0.2), 1.5, 1)
	for i in 10:
		_C(_at(lf, rt, rng.randf_range(30.0, 500.0), rng.randf_range(0.05, 0.6)), rng.randf_range(1.5, 3.0), Color(0.6, 0.7, 0.45, 0.7), 1)
	# Uç: çürük, dişli kütük kenarı (dişlerin ucu tam sınırda)
	var l0 := lf[0].x
	var r0 := rt[0].x
	var crown := PackedVector2Array()
	var n := 7
	for i in n + 1:
		var xx := lerpf(l0, r0, float(i) / n)
		crown.append(Vector2(xx, 0.0 if i % 2 == 0 else s * rng.randf_range(6.0, 10.0)))
	crown.append(Vector2(r0, s * 16.0))
	crown.append(Vector2(l0, s * 16.0))
	_P(crown, Color(0.38, 0.33, 0.2))
	_L(PackedVector2Array([Vector2(l0 + 3.0, s * 15.0), Vector2(r0 - 3.0, s * 15.0)]), Color(0.1, 0.09, 0.05), 2.0, 1)
	# Yanlardan sarkan yosun (boşluğa uzanmaz)
	for i in 7:
		var side := -1.0 if i % 3 == 0 else 1.0
		var hd := rng.randf_range(24.0, 260.0)
		var hp := _at(lf, rt, hd, 0.0 if side < 0.0 else 1.0) + Vector2(side * 1.0, 0.0)
		var ln := rng.randf_range(34.0, 80.0)
		if s < 0.0:
			ln = minf(ln, hd - 6.0)
		var pts := PackedVector2Array()
		var m := 7
		for j in m + 1:
			var t := float(j) / m
			pts.append(hp + Vector2(side * (2.0 + 5.0 * t) + sin(t * 7.0 + i) * 2.5, ln * t))
		_L(pts, Color(0.36, 0.44, 0.3, 0.95), 5.0)
		_L(pts, Color(0.6, 0.7, 0.5, 0.85), 2.0, 1)
		# püskül uçları
		var e := pts[pts.size() - 1]
		_L(PackedVector2Array([e, e + Vector2(-3.0, 9.0)]), Color(0.5, 0.6, 0.42, 0.8), 1.5, 1)
		_L(PackedVector2Array([e, e + Vector2(3.0, 7.0)]), Color(0.5, 0.6, 0.42, 0.8), 1.5, 1)
	# Yeşil sızıntı: gövdeden aşağı akan parlak sümük
	for i in 2:
		var t := rng.randf_range(0.2, 0.8)
		var d0 := 4.0 if s > 0.0 else rng.randf_range(30.0, 120.0)
		var pts := PackedVector2Array()
		var ln := rng.randf_range(20.0, 46.0)
		for j in 7:
			pts.append(_at(lf, rt, d0 + ln * j / 6.0, t) + Vector2(sin(j * 1.3 + i * 2.0) * 2.0, 0.0))
		_L(pts, Color(0.42, 0.75, 0.2, 0.85), 4.0)
		_L(pts, Color(0.75, 1.0, 0.5, 0.6), 1.2, 1)
		_C(pts[pts.size() - 1], 3.2, Color(0.5, 0.85, 0.25, 0.9))
	# Işıldayan mantarlar: arkadaki yanda küme
	var shrooms := []
	var md := rng.randf_range(50.0, 170.0)
	var mb := _at(lf, rt, md, 1.0)
	for j in 4:
		var mp := mb + Vector2(-2.0, j * 11.0 - 10.0)
		var ml := 7.0 + (j % 2) * 5.0
		var top := mp + Vector2(ml, -6.0 - j)
		var cr := 10.0 - j * 1.4
		_L(PackedVector2Array([mp, mp + Vector2(ml * 0.6, -2.0), top]), Color(0.8, 0.9, 0.8), 2.5)
		_P(_ell(top, cr, cr * 0.6, 12, PI, TAU), Color(0.3, 0.9, 0.7))
		_P(_ell(top + Vector2(0.0, -0.5), cr * 0.6, cr * 0.35, 10, PI, TAU), Color(0.65, 1.0, 0.85))
		_C(top + Vector2(-cr * 0.4, -cr * 0.25), 1.2, Color(0.95, 1.0, 0.95), 1)
		shrooms.append(top)
	var drips := []
	for i in 3:
		drips.append(lerpf(l0 + 8.0, r0 - 8.0, (i + rng.randf()) / 3.0))
	return {"l": l0, "r": r0, "body": _hull(lf, rt), "shrooms": shrooms, "drips": drips}


# Karlı Dağ: yüzeyli buz kaya, kar şapkası, buz sarkıtları, kırağı parıltısı
func _g_snow(rng: RandomNumberGenerator, s: float, hw: float) -> Dictionary:
	var lr := _rows(s, 46.0, func(d: float) -> Vector2:
		var j := 0.0 if d < 1.0 else rng.randf_range(-5.0, 4.0)
		return Vector2(rng.randf_range(-2.0, 2.0) if d > 1.0 else 0.0, hw - 1.0 + j))
	var lf: PackedVector2Array = lr[0]
	var rt: PackedVector2Array = lr[1]
	_shade_body(lf, rt, Color(0.3, 0.36, 0.48), Color(0.5, 0.6, 0.75), Color(0.17, 0.2, 0.3), Color(0.82, 0.92, 1.0))
	# Kristal yüzeyler: her satırda açık ve koyu üçgen yüzler
	var sparks := []
	for i in lf.size() - 1:
		if absf(lf[i].y) > GATE_DET:
			break
		var m := lf[i].lerp(rt[i], rng.randf_range(0.4, 0.6)).lerp(lf[i + 1].lerp(rt[i + 1], 0.5), 0.5)
		_P(PackedVector2Array([lf[i], m, lf[i + 1]]), Color(0.62, 0.74, 0.9, 0.55))
		_P(PackedVector2Array([rt[i], rt[i + 1], m]), Color(0.12, 0.15, 0.24, 0.5))
		_P(PackedVector2Array([lf[i], rt[i], m]), Color(0.42, 0.52, 0.68, 0.35), 1)
		_L(PackedVector2Array([lf[i], m, rt[i + 1]]), Color(0.85, 0.95, 1.0, 0.35), 1.2, 1)
		if rng.randf() < 0.5:
			sparks.append(m + Vector2(rng.randf_range(-8.0, 8.0), 0.0))
	# Buz damarları
	for i in 3:
		var a := _at(lf, rt, rng.randf_range(60.0, 700.0), rng.randf_range(0.2, 0.5))
		_L(PackedVector2Array([a, a + Vector2(8.0, s * 14.0), a + Vector2(5.0, s * 30.0), a + Vector2(12.0, s * 42.0)]), Color(0.85, 0.97, 1.0, 0.6), 1.5, 1)
	var l0 := lf[0].x
	var r0 := rt[0].x
	if s > 0.0:
		# Kar şapkası: üstü tam sınırda, yanlardan aşağı damlar
		var snow := PackedVector2Array([Vector2(l0 - 2.0, 0.0), Vector2(r0 + 2.0, 0.0), Vector2(r0 + 3.0, 7.0)])
		var n := 8
		for i in range(n, -1, -1):
			var xx := lerpf(l0 - 1.0, r0 + 1.0, float(i) / n)
			var yy := 10.0 + (rng.randf_range(4.0, 13.0) if i % 2 == 0 else rng.randf_range(0.0, 3.0))
			if i == 0 or i == n:
				yy = 16.0
			snow.append(Vector2(xx, yy))
		snow.append(Vector2(l0 - 3.0, 7.0))
		_P(snow, Color(0.9, 0.95, 1.0))
		_P(PackedVector2Array([Vector2(l0 + 4.0, 2.0), Vector2(r0 - 4.0, 2.0), Vector2(r0 - 6.0, 6.0), Vector2(l0 + 6.0, 6.0)]), Color(1.0, 1.0, 1.0))
		_L(PackedVector2Array([Vector2(r0 - 14.0, 10.0), Vector2(r0 + 2.0, 12.0)]), Color(0.65, 0.78, 0.95), 2.0, 1)
	else:
		# Üst kaya: buzlu uç, kısa sarkıtlar sınırda (en çok 5 px)
		_P(PackedVector2Array([Vector2(l0, 0.0), Vector2(r0, 0.0), Vector2(r0 + 1.0, -10.0), Vector2(l0 - 1.0, -10.0)]), Color(0.7, 0.86, 1.0, 0.8))
		for i in 6:
			var xx := lerpf(l0 + 5.0, r0 - 5.0, (i + 0.5) / 6.0)
			_P(PackedVector2Array([Vector2(xx - 3.0, -1.0), Vector2(xx + 3.0, -1.0), Vector2(xx, rng.randf_range(2.0, 5.0))]), Color(0.85, 0.95, 1.0, 0.9))
	# Yan çıkıntılardan sarkan uzun buz sarkıtları (sınırın ötesine geçmez)
	var cnt := 0
	for i in range(1, lf.size() - 1):
		var dd := absf(lf[i].y)
		if dd > 520.0 or cnt >= 4:
			break
		if rng.randf() < 0.45:
			var side := 1.0 if rng.randf() < 0.6 else -1.0
			var b := (rt[i] if side > 0.0 else lf[i]) + Vector2(side * 1.0, 0.0)
			var ln := rng.randf_range(16.0, 34.0)
			if s < 0.0:
				ln = minf(ln, dd - 6.0)
			if ln < 8.0:
				continue
			cnt += 1
			_P(PackedVector2Array([b + Vector2(-side * 7.0, -2.0), b + Vector2(side * 3.0, -2.0), b + Vector2(side * 0.5, ln)]), Color(0.78, 0.92, 1.0, 0.9))
			_L(PackedVector2Array([b + Vector2(-side * 3.0, 0.0), b + Vector2(side * 0.0, ln * 0.8)]), Color(1.0, 1.0, 1.0, 0.8), 1.0, 1)
			# çıkıntının üstünde kar
			_P(_ell(b + Vector2(-side * 3.0, -3.0), 8.0, 3.5, 10, PI, TAU), Color(0.92, 0.96, 1.0))
	return {"l": l0, "r": r0, "body": _hull(lf, rt), "sparks": sparks}


# Harabeler: oluklu taş sütun, başlık, tambur ekleri, kırık köşeler, ışıldayan runlar, sarmaşık
func _g_ruins(rng: RandomNumberGenerator, s: float, hw: float) -> Dictionary:
	var sh := hw - 5.0
	var notch_d := rng.randf_range(160.0, 520.0)
	var notch_side := -1.0 if rng.randf() < 0.5 else 1.0
	var lr := _rows(s, 20.0, func(d: float) -> Vector2:
		var w := sh * (1.0 - 0.03 * sin(d * 0.004))
		return Vector2(0.0, w))
	var lf: PackedVector2Array = lr[0]
	var rt: PackedVector2Array = lr[1]
	# Kırık köşe: bir yanda gövdeden kopmuş parça (çokgen basit kalır)
	var ni := int(notch_d / 20.0)
	if notch_side < 0.0:
		lf[ni].x += 9.0
		lf[ni + 1].x += 5.0
	else:
		rt[ni].x -= 9.0
		rt[ni + 1].x -= 5.0
	_shade_body(lf, rt, Color(0.56, 0.52, 0.47), Color(0.72, 0.68, 0.6), Color(0.34, 0.31, 0.3), Color(0.86, 0.82, 0.72))
	# Oluklar
	for k in 5:
		var t := 0.18 + k * 0.16
		var pts := PackedVector2Array()
		var hl := PackedVector2Array()
		var dd := 30.0
		while dd <= GATE_DET:
			var v := _at(lf, rt, dd, t)
			pts.append(v)
			hl.append(v + Vector2(3.0, 0.0))
			dd += 40.0
		_L(pts, Color(0.36, 0.33, 0.31, 0.85), 3.0)
		_L(hl, Color(0.8, 0.76, 0.68, 0.5), 1.2, 1)
	# Tambur ekleri, yontuk kenarlar, çatlaklar
	var d := rng.randf_range(80.0, 110.0)
	var drums := []
	while d < GATE_DET:
		var a := _at(lf, rt, d, 0.0)
		var b := _at(lf, rt, d, 1.0)
		_L(PackedVector2Array([a, b]), Color(0.25, 0.22, 0.22), 2.5)
		_L(PackedVector2Array([a + Vector2(0.0, 2.5), b + Vector2(0.0, 2.5)]), Color(0.78, 0.74, 0.66, 0.6), 1.2, 1)
		if rng.randf() < 0.6:
			var cx := a if rng.randf() < 0.5 else b
			var sx := 1.0 if cx == a else -1.0
			_P(PackedVector2Array([cx + Vector2(0.0, -6.0), cx + Vector2(sx * 7.0, 0.0), cx + Vector2(0.0, 6.0)]), Color(0.22, 0.2, 0.2))
		drums.append(d)
		d += rng.randf_range(80.0, 120.0)
	var cr := _at(lf, rt, notch_d, 0.5 + notch_side * 0.3)
	_L(PackedVector2Array([cr, cr + Vector2(-notch_side * 8.0, s * 14.0), cr + Vector2(-notch_side * 4.0, s * 30.0), cr + Vector2(-notch_side * 12.0, s * 44.0)]), Color(0.22, 0.2, 0.2), 1.8)
	# Runlar: iki tamburda oyulmuş işaret (her karede soluk mor ışıldar)
	var runes := []
	for i in mini(2, drums.size()):
		var rc := _at(lf, rt, float(drums[i]) + s * 0.0 + 45.0, 0.5)
		var gl := PackedVector2Array()
		var kind := rng.randi() % 3
		match kind:
			# Uydurma, eski taş işaretleri: çatal, göz, ok
			0: gl = PackedVector2Array([rc + Vector2(-6, -9), rc + Vector2(0, -3), rc + Vector2(6, -9), rc + Vector2(0, -3), rc + Vector2(0, 10)])
			1: gl = PackedVector2Array([rc + Vector2(0, -10), rc + Vector2(7, 0), rc + Vector2(0, 10), rc + Vector2(-7, 0), rc + Vector2(0, -10), rc + Vector2(0, 10)])
			_: gl = PackedVector2Array([rc + Vector2(-6, 9), rc + Vector2(-6, -6), rc + Vector2(0, -10), rc + Vector2(6, -6), rc + Vector2(6, 9), rc + Vector2(0, 4)])
		_L(gl, Color(0.25, 0.2, 0.32), 3.5)
		runes.append(gl)
	# Sarmaşık: sütunun önünden dolanır, yapraklı
	var vp := PackedVector2Array()
	var v0 := rng.randf_range(40.0, 90.0)
	var vl := rng.randf_range(260.0, 480.0)
	var vph := rng.randf() * TAU
	var dd2 := v0
	var leaves := 0
	while dd2 < v0 + vl:
		var t := 0.5 + 0.48 * sin(dd2 * 0.03 + vph)
		var v := _at(lf, rt, dd2, t)
		vp.append(v)
		if leaves < 9 and int(dd2) % 3 == 0 and rng.randf() < 0.55:
			leaves += 1
			var ld := Vector2(1.0 if rng.randf() < 0.5 else -1.0, rng.randf_range(-0.6, 0.6)).normalized()
			_leaf(v, ld, 12.0, 4.0, Color(0.25, 0.48, 0.2) if leaves % 2 == 0 else Color(0.36, 0.6, 0.27))
		dd2 += 8.0
	_L(vp, Color(0.16, 0.3, 0.13), 3.0)
	# Başlık: abaküs tablası + yastık (uçta, gövdeden en çok 3 px taşar)
	var cw := hw + 3.0
	_P(PackedVector2Array([Vector2(-cw, 0.0), Vector2(cw, 0.0), Vector2(cw, s * 11.0), Vector2(-cw, s * 11.0)]), Color(0.7, 0.66, 0.58))
	_P(PackedVector2Array([Vector2(-cw, 0.0), Vector2(-cw + 10.0, 0.0), Vector2(-cw + 10.0, s * 11.0), Vector2(-cw, s * 11.0)]), Color(0.84, 0.8, 0.7))
	_P(PackedVector2Array([Vector2(cw - 9.0, 0.0), Vector2(cw, 0.0), Vector2(cw, s * 11.0), Vector2(cw - 9.0, s * 11.0)]), Color(0.42, 0.39, 0.36))
	_P(PackedVector2Array([Vector2(-(hw - 1.0), s * 11.0), Vector2(hw - 1.0, s * 11.0), Vector2(sh, s * 24.0), Vector2(-sh, s * 24.0)]), Color(0.62, 0.58, 0.52))
	_L(PackedVector2Array([Vector2(-cw, s * 11.0), Vector2(cw, s * 11.0)]), Color(0.3, 0.27, 0.26), 2.0)
	_L(PackedVector2Array([Vector2(-sh, s * 27.0), Vector2(sh, s * 27.0)]), Color(0.3, 0.27, 0.26), 2.0)
	_L(PackedVector2Array([Vector2(-sh, s * 30.0), Vector2(sh, s * 30.0)]), Color(0.8, 0.76, 0.68, 0.7), 1.5, 1)
	for sx in [-1.0, 1.0]:
		var vc := Vector2(sx * (hw - 5.0), s * 17.0)
		_C(vc, 5.5, Color(0.74, 0.7, 0.62))
		_L(_ell(vc, 3.5, 3.5, 10, 0.0, TAU * 0.85), Color(0.36, 0.33, 0.31), 1.4, 1)
	# Kırık başlık köşesi
	var bx := -cw if rng.randf() < 0.5 else cw - 12.0
	_P(PackedVector2Array([Vector2(bx, s * 11.0), Vector2(bx + 12.0, s * 11.0), Vector2(bx + (12.0 if bx < 0.0 else 0.0), s * 5.0)]), Color(0.36, 0.33, 0.31), 1)
	return {"l": -cw, "r": cw, "body": _hull(lf, rt), "runes": runes}


# Güneş Ocağı: obsidyen/bazalt sütun, magma çatlakları, kor dudak, ısı dalgası
func _g_forge(rng: RandomNumberGenerator, s: float, hw: float) -> Dictionary:
	var lr := _rows(s, 60.0, func(d: float) -> Vector2:
		return Vector2(0.0 if d < 1.0 else rng.randf_range(-2.0, 2.0), hw - (0.0 if d < 1.0 else rng.randf_range(0.0, 3.0))))
	var lf: PackedVector2Array = lr[0]
	var rt: PackedVector2Array = lr[1]
	# Altıgen bazalt: üç yüz (ışıklı, orta, gölge)
	_P(_hull(lf, rt), Color(0.12, 0.08, 0.09))
	_P(_band(lf, rt, 0.0, 0.3), Color(0.24, 0.17, 0.17))
	_P(_band(lf, rt, 0.72, 1.0), Color(0.05, 0.03, 0.04))
	_L(lf, Color(0.48, 0.3, 0.26), 2.0)
	_L(rt, Color(0.02, 0.01, 0.01), 2.5)
	for t in [0.3, 0.72]:
		var pts := PackedVector2Array()
		for i in lf.size():
			pts.append(lf[i].lerp(rt[i], t))
		_L(pts, Color(0.34, 0.22, 0.2, 0.8), 1.5, 1)
	# Obsidyen parlaması
	var gp := PackedVector2Array()
	var dd := 30.0
	while dd < 400.0:
		gp.append(_at(lf, rt, dd, 0.12))
		dd += 30.0
	_L(gp, Color(0.75, 0.55, 0.6, 0.35), 2.0, 1)
	# Kolon ekleri
	var d := rng.randf_range(70.0, 120.0)
	while d < GATE_DET:
		var a := _at(lf, rt, d, 0.0)
		var b := _at(lf, rt, d, 1.0)
		var m := a.lerp(b, rng.randf_range(0.3, 0.7)) + Vector2(0.0, s * rng.randf_range(-6.0, 6.0))
		_L(PackedVector2Array([a, m, b]), Color(0.03, 0.02, 0.02), 2.5)
		d += rng.randf_range(80.0, 140.0)
	# Magma çatlakları: uçtan gövdeye dallanan (her karede nabız gibi parlar)
	var cracks := []
	for k in 5:
		var pts := PackedVector2Array()
		var t := rng.randf_range(0.25, 0.75)
		var cd := rng.randf_range(10.0, 30.0) if k == 0 else rng.randf_range(60.0, 500.0)
		var p0 := _at(lf, rt, cd, t)
		pts.append(p0)
		var cur := p0
		for j in rng.randi_range(4, 6):
			cur += Vector2(rng.randf_range(-9.0, 9.0), s * rng.randf_range(12.0, 24.0))
			cur.x = clampf(cur.x, -hw + 8.0, hw - 8.0)
			pts.append(cur)
		cracks.append(pts)
		if pts.size() > 3:
			var br := PackedVector2Array([pts[2], pts[2] + Vector2(rng.randf_range(-14.0, 14.0), s * rng.randf_range(10.0, 18.0))])
			br[1].x = clampf(br[1].x, -hw + 6.0, hw - 6.0)
			cracks.append(br)
	# Kor dudak: uçta akkor katman
	_P(PackedVector2Array([Vector2(-hw, 0.0), Vector2(hw, 0.0), Vector2(hw - 1.0, s * 9.0), Vector2(-(hw - 1.0), s * 9.0)]), Color(0.55, 0.16, 0.05))
	_P(PackedVector2Array([Vector2(-hw, 0.0), Vector2(hw, 0.0), Vector2(hw - 1.0, s * 4.0), Vector2(-(hw - 1.0), s * 4.0)]), Color(0.95, 0.42, 0.1))
	return {"l": -hw, "r": hw, "body": _hull(lf, rt), "cracks": cracks}


## Her karede değişen dünya ayrıntıları (yerel koordinatta)
func _gate_dyn(w: int, c: Dictionary, s: float, q: int, g: float, sd: int) -> void:
	match w:
		2:
			# Şapka kayanın kenarlarından ince kum dökülür
			if q >= 1:
				var pour: Array = c["pour"]
				for i in pour.size():
					var b: Vector2 = pour[i]
					var side := -1.0 if i == 0 else 1.0
					var ln := 60.0 if s > 0.0 else 26.0
					for j in 5:
						var k := fmod(_t * 0.9 + j * 0.2 + sd * 0.13 + i * 0.37, 1.0)
						var pp := b + Vector2(side * (2.0 + 3.0 * k), ln * k * k + 2.0)
						draw_circle(pp, 1.6, Color(0.98, 0.84, 0.58, 0.75 * (1.0 - k)))
					draw_line(b + Vector2(side * 2.0, 1.0), b + Vector2(side * 3.5, ln * 0.35), Color(0.95, 0.8, 0.55, 0.35), 2.0, true)
		3:
			# Işıldayan mantarlar ve damlayan sümük
			var sh: Array = c["shrooms"]
			var pulse := 0.6 + 0.4 * sin(_t * 2.2 + sd)
			for v: Vector2 in sh:
				if q >= 1:
					FxTex.glow(self, v, 16.0, Color(0.4, 1.0, 0.75, 0.35 * pulse))
				draw_circle(v, 1.5, Color(0.8, 1.0, 0.9, 0.5 + 0.5 * pulse))
			if s < 0.0:
				var dr: Array = c["drips"]
				for i in dr.size():
					var k := fmod(_t * 0.45 + i * 0.33 + sd * 0.07, 1.0)
					var xx: float = dr[i]
					# damla uçta birikir (sınırı en çok 4 px geçer), sonra düşüp söner
					if k < 0.7:
						var r := lerpf(1.0, 3.2, k / 0.7)
						draw_circle(Vector2(xx, r * 0.6), r, Color(0.55, 0.95, 0.3, 0.9))
					elif q >= 1:
						var f := (k - 0.7) / 0.3
						draw_circle(Vector2(xx, 3.0 + f * 40.0), 2.4, Color(0.55, 0.95, 0.3, 0.8 * (1.0 - f)))
		4:
			# Kırağı parıltısı
			if q >= 1:
				var sp: Array = c["sparks"]
				for i in sp.size():
					var a := sin(_t * 3.0 + i * 1.7 + sd) * 0.5 + 0.5
					if a > 0.75:
						var v: Vector2 = sp[i]
						var r := (a - 0.75) * 24.0
						draw_line(v - Vector2(r, 0.0), v + Vector2(r, 0.0), Color(1, 1, 1, 0.8), 1.2)
						draw_line(v - Vector2(0.0, r), v + Vector2(0.0, r), Color(1, 1, 1, 0.8), 1.2)
		5:
			var rn: Array = c["runes"]
			var a := 0.35 + 0.35 * sin(_t * 1.8 + sd)
			for gl: PackedVector2Array in rn:
				draw_polyline(gl, Color(0.78, 0.62, 1.0, a + 0.2), 2.0, q >= 1)
				if q >= 1:
					FxTex.glow(self, gl[0].lerp(gl[gl.size() - 1], 0.5), 18.0, Color(0.7, 0.5, 1.0, 0.25 * a))
		6:
			var cr: Array = c["cracks"]
			var a := 0.65 + 0.35 * sin(_t * 2.6 + sd)
			for pts: PackedVector2Array in cr:
				draw_polyline(pts, Color(1.0, 0.38, 0.06, 0.9 * a), 4.0, q >= 1)
				draw_polyline(pts, Color(1.0, 0.85, 0.4, a), 1.5, q >= 1)
				if q >= 1:
					FxTex.glow(self, pts[0], 14.0, Color(1.0, 0.45, 0.1, 0.35 * a))
			if q >= 1:
				# Isı dalgası: uçtan yükselen titrek saydam çizgiler (yalnız alt kaya)
				if s > 0.0:
					for i in 3:
						var k := fmod(_t * 0.6 + i * 0.33 + sd * 0.11, 1.0)
						var x0 := -20.0 + i * 20.0
						var pts := PackedVector2Array()
						for j in 5:
							var yy := -6.0 - k * 34.0 - j * 4.0
							pts.append(Vector2(x0 + sin(_t * 6.0 + j + i) * 3.0, yy))
						draw_polyline(pts, Color(1.0, 0.75, 0.4, 0.16 * (1.0 - k)), 2.0, true)
				# Yükselen kıvılcımlar
				for i in 3:
					var k := fmod(_t * 0.5 + i * 0.31 + sd * 0.17, 1.0)
					var px := sin(sd * 3.1 + i * 2.3) * 28.0
					draw_circle(Vector2(px + sin(_t * 3.0 + i) * 4.0, s * 20.0 - k * 60.0 * (1.0 if s > 0.0 else 0.4)), 1.5, Color(1.0, 0.7, 0.3, 0.8 * (1.0 - k)))
