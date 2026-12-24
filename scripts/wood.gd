extends Node2D
## Toplanabilir yakıt: normal odun, kuru odun, ıslak odun, kömür, reçine.
## Karanlıkta görülsün diye her birinin etrafında hafif bir parıltı ve kenar çizgisi var.

enum Fuel { NORMAL, DRY, WET, COAL, RESIN, FIREFLY, CONE, LEAF, METEOR, CHEST, OIL, STRAW, FLINT }

## Isı (°) ve puan değerleri
const INFO := {
	Fuel.NORMAL: {"heat": 17.0, "score": 10, "name": "Odun", "glow": Color(1.0, 0.6, 0.25)},
	Fuel.DRY: {"heat": 27.0, "score": 15, "name": "Kuru odun", "glow": Color(1.0, 0.8, 0.35)},
	Fuel.WET: {"heat": 9.0, "score": 20, "name": "Islak odun", "glow": Color(0.5, 0.75, 1.0)},
	Fuel.COAL: {"heat": 45.0, "score": 25, "name": "Kömür", "glow": Color(1.0, 0.35, 0.1)},
	Fuel.RESIN: {"heat": 35.0, "score": 25, "name": "Reçine", "glow": Color(1.0, 0.7, 0.15)},
	Fuel.FIREFLY: {"heat": 5.0, "score": 8, "name": "Ateş böceği", "glow": Color(0.85, 1.0, 0.4)},
	Fuel.CONE: {"heat": 24.0, "score": 18, "name": "Kozalak", "glow": Color(1.0, 0.65, 0.3)},
	Fuel.LEAF: {"heat": 9.0, "score": 8, "name": "Kuru yaprak", "glow": Color(1.0, 0.6, 0.2)},
	# Rastgele olaylar (random_events.gd): gökten düşen meteor yakıtı ve gizemli sandık
	Fuel.METEOR: {"heat": 32.0, "score": 30, "name": "Meteor yakıtı", "glow": Color(0.55, 0.85, 1.0)},
	Fuel.CHEST: {"heat": 8.0, "score": 30, "name": "Gizemli sandık", "glow": Color(1.0, 0.85, 0.3)},
	# 1.88 yeni yakıtlar (main.gd: _pick_fuel, _new_fuel_pickup):
	# yağ testisi az ısıtır ama 5 sn sonraki yakıtları güçlendirir; saman dizisinin hepsi alınırsa bonus;
	# çakmaktaşı iki vuruş ister (ilk vuruşta çatlar ve ileri sıçrar), ikinci vuruşta büyük ısı
	Fuel.OIL: {"heat": 8.0, "score": 15, "name": "Yağ testisi", "glow": Color(1.0, 0.78, 0.2)},
	Fuel.STRAW: {"heat": 5.0, "score": 6, "name": "Saman demeti", "glow": Color(1.0, 0.88, 0.45)},
	Fuel.FLINT: {"heat": 30.0, "score": 40, "name": "Çakmaktaşı", "glow": Color(0.75, 0.85, 1.0)},
}

var fuel: Fuel = Fuel.NORMAL
## Yılbaşı etkinliği: hediye kutusu görünümlü yakıt (+Kor)
var gift := false
## Ayarlar > Yüksek kontrast: parıltı daha belirgin
static var contrast := false
## Eski kodla uyum: ıslak mı?
var wet: bool:
	get:
		return fuel == Fuel.WET

var _bob_phase: float = 0.0
var _base_y: float = 0.0
var _glow_tex: Texture2D
## Hareket: "" (durur), "orbit" (sürü halinde döner), "roll" (yerde yuvarlanır), "fall" (savrularak düşer)
var motion := ""
var ground_y := 1170.0
var _t := 0.0
var _off := Vector2.ZERO
var _phase := 0.0


var _rot0 := 0.0
## Çakmaktaşı: kaç kez vuruldu, yeniden vurulabilmesi için bekleme, vuruşla gelen sıçrama
var hits := 0
var hit_cd := 0.0
var kick := Vector2.ZERO


func setup(kind: Fuel, y: float) -> void:
	fuel = kind
	_base_y = y
	position.y = y
	rotation = randf_range(-0.6, 0.6) if kind != Fuel.RESIN and kind != Fuel.OIL else 0.0
	if kind == Fuel.STRAW:
		rotation = randf_range(-0.35, 0.35)
	_rot0 = rotation
	_bob_phase = randf() * TAU


func heat() -> float:
	return INFO[fuel]["heat"]


func score() -> int:
	return INFO[fuel]["score"]


func fuel_name() -> String:
	return INFO[fuel]["name"]


func glow_color() -> Color:
	return INFO[fuel]["glow"]


## Mıknatıs gücü: yakıtı hedefe doğru çeker
const PULL_MIN_STEP := 14.0


func pull_toward(target: Vector2, amount: float) -> void:
	# Oransal çekim tek başına dünyanın kayma hızıyla dengelenip odunu alevin yanında asılı bırakıyordu
	# ("odun takılı kalıp peşimden geliyor"): en az PULL_MIN_STEP px yaklaşsın ki mutlaka ulaşsın.
	var d := target - Vector2(position.x, _base_y)
	var dist := d.length()
	if dist < 0.001:
		return
	var step := minf(dist, maxf(dist * amount, PULL_MIN_STEP))
	var mv := d / dist * step
	position.x += mv.x
	_base_y += mv.y


func _ready() -> void:
	# Küçük ekranlarda da kolay seçilsin
	scale = Vector2(1.15, 1.15)
	if fuel == Fuel.OIL or fuel == Fuel.FLINT:
		scale = Vector2(1.35, 1.35)   # küçük gövdeli yeni yakıtlar uzaktan seçilsin
	match fuel:
		Fuel.FIREFLY:
			motion = "orbit"
		Fuel.CONE:
			motion = "roll"
		Fuel.LEAF:
			motion = "fall"
		Fuel.METEOR:
			motion = "meteor"
	if motion != "":
		rotation = 0.0
	_phase = randf() * TAU


## Çakmaktaşı ilk vuruşta çatlar ve ileri-yukarı sıçrar (ikinci vuruş için geri gelir)
func crack() -> void:
	hits = 1
	hit_cd = 0.45
	kick = Vector2(720.0, -230.0 if _base_y > 420.0 else 160.0)
	rotation = 0.0
	_rot0 = 0.0


func _process(delta: float) -> void:
	_bob_phase += delta * 2.2
	_t += delta
	hit_cd = maxf(0.0, hit_cd - delta)
	if kick != Vector2.ZERO:
		position.x += kick.x * delta
		_base_y = clampf(_base_y + kick.y * delta, 200.0, ground_y - 80.0)
		kick *= exp(-4.0 * delta)
		if kick.length() < 8.0:
			kick = Vector2.ZERO
	match motion:
		"orbit":
			var o := Vector2(cos(_t * 2.2 + _phase) * 46.0, sin(_t * 2.2 + _phase) * 30.0)
			position.x += o.x - _off.x - 30.0 * delta
			_base_y += o.y - _off.y
			_off = o
		"roll":
			position.x -= 140.0 * delta
			rotation -= 5.0 * delta
			position.y = _base_y
			return
		"meteor":
			# Çaprazlama hızla düşer, yere inince akkor taş olarak kalır
			if _base_y < ground_y - 50.0:
				position.x -= 230.0 * delta
				_base_y += 380.0 * delta
				position.y = _base_y
				queue_redraw()
				return
		"fall":
			if _base_y < ground_y - 60.0:
				_base_y += 95.0 * delta
			position.x += sin(_t * 3.0 + _phase) * 70.0 * delta - 25.0 * delta
			rotation = sin(_t * 3.0 + _phase) * 0.6
	position.y = _base_y + sin(_bob_phase) * 6.0
	if motion == "" and fuel != Fuel.RESIN and fuel != Fuel.OIL:
		# Havada hafifçe salınır (canlı dursun)
		rotation = _rot0 + sin(_bob_phase * 0.8) * 0.12
	queue_redraw()


func _draw() -> void:
	# Parıltı: dönmeyen, nabız gibi atan halka
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var g := glow_color()
	var pulse := 0.6 + 0.4 * sin(_bob_phase * 2.0)
	var gr := 0.45 if fuel == Fuel.FIREFLY else 1.0
	var ca := 1.8 if contrast else 1.0
	for i in 3:
		draw_circle(Vector2.ZERO, (26.0 + i * 9.0) * gr, Color(g, (0.10 - i * 0.025) * (0.7 + pulse * 0.5) * ca))
	if contrast:
		draw_arc(Vector2.ZERO, 46.0 * gr, 0.0, TAU, 36, Color(1, 1, 1, 0.75), 3.0)
	# Yağmur ve rüzgârda da seçilsin diye ince, nabız gibi atan halka
	if ca > 1.0:
		draw_arc(Vector2.ZERO, (40.0 + pulse * 4.0) * gr, 0.0, TAU, 36, Color(g, 0.22 + 0.2 * pulse), 2.0)
	# Işıltı: arada bir parlayan dört köşeli yıldız (yakıt uzaktan "al beni" desin)
	var gl := fmod(_bob_phase * 0.55, 2.6)
	if gl < 0.5 and fuel != Fuel.FIREFLY:
		var k := sin(gl / 0.5 * PI)
		var sp := Vector2(18, -18) * gr
		var L := 16.0 * k
		draw_line(sp + Vector2(-L, 0), sp + Vector2(L, 0), Color(1.0, 0.97, 0.85, 0.9 * k), 2.0, true)
		draw_line(sp + Vector2(0, -L), sp + Vector2(0, L), Color(1.0, 0.97, 0.85, 0.9 * k), 2.0, true)
		draw_circle(sp, 3.0 * k, Color(1, 1, 1, k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	match fuel:
		Fuel.COAL:
			_draw_coal(pulse)
		Fuel.RESIN:
			_draw_resin(pulse)
		Fuel.FIREFLY:
			_draw_firefly(pulse)
		Fuel.CONE:
			_draw_cone()
		Fuel.LEAF:
			_draw_leaf()
		Fuel.METEOR:
			_draw_meteor(pulse)
		Fuel.CHEST:
			_draw_chest(pulse)
		Fuel.OIL:
			_draw_oil(pulse)
		Fuel.STRAW:
			_draw_straw()
		Fuel.FLINT:
			_draw_flint(pulse)
		_:
			_draw_log()
	if gift:
		# Hediye kutusu: dönmeyen kırmızı kutu, sarı kurdele
		draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
		draw_rect(Rect2(-20, -16, 40, 32), Color(0.85, 0.12, 0.15))
		draw_rect(Rect2(-22, -20, 44, 8), Color(0.95, 0.2, 0.2))
		draw_rect(Rect2(-4, -20, 8, 36), Color(1.0, 0.85, 0.3))
		draw_circle(Vector2(-7, -23), 6.0, Color(1.0, 0.85, 0.3))
		draw_circle(Vector2(7, -23), 6.0, Color(1.0, 0.85, 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_log() -> void:
	var bark: Color
	var face: Color
	match fuel:
		Fuel.DRY:
			bark = Color(0.74, 0.52, 0.3)
			face = Color(1.0, 0.84, 0.58)
		Fuel.WET:
			bark = Color(0.24, 0.3, 0.37)
			face = Color(0.5, 0.58, 0.66)
		_:
			bark = Color(0.56, 0.33, 0.17)
			face = Color(0.93, 0.7, 0.42)
	var hi := bark.lightened(0.32)
	var lo := bark.darkened(0.45)
	var ink := Color(0.1, 0.06, 0.04, 0.9)
	# Silindir gövde: üstü ışık alır, altı gölgede (hacim hissi)
	var body := PackedVector2Array([Vector2(-30, -12), Vector2(22, -12), Vector2(22, 12), Vector2(-30, 12)])
	draw_polygon(body, PackedColorArray([hi, hi, lo, lo]))
	# Sol uç: yuvarlak kabuk
	draw_circle(Vector2(-30, 0), 12.0, bark)
	draw_arc(Vector2(-30, 0), 12.0, PI * 0.5, PI * 1.5, 14, ink, 2.0, true)
	draw_line(Vector2(-30, -12), Vector2(22, -12), ink, 2.0, true)
	draw_line(Vector2(-30, 12), Vector2(22, 12), ink, 2.0, true)
	# Kabuk dokusu: dalgalı ince çizgiler ve bir budak
	var grain := Color(lo, 0.8)
	for row in 3:
		var y := -6.0 + row * 6.0
		var pts := PackedVector2Array()
		for k in 7:
			var x := -32.0 + k * 8.5
			pts.append(Vector2(x, y + sin(k * 1.7 + row * 2.0) * 1.6))
		draw_polyline(pts, grain, 1.5, true)
	draw_set_transform(Vector2(-8, 3), 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, 4.5, lo)
	draw_circle(Vector2(0.8, -0.8), 2.0, hi)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Parlak üst kenar
	draw_line(Vector2(-27, -9), Vector2(18, -9), Color(1, 1, 1, 0.22), 2.5, true)
	# Sağ uç: kesik yüzey, yıllık halkalar
	draw_set_transform(Vector2(22, 0), 0.0, Vector2(0.62, 1.0))
	draw_circle(Vector2.ZERO, 13.0, bark.darkened(0.15))
	draw_circle(Vector2.ZERO, 11.0, face)
	draw_arc(Vector2.ZERO, 7.5, 0.0, TAU, 18, Color(face.darkened(0.3), 0.9), 1.5, true)
	draw_arc(Vector2.ZERO, 4.0, 0.0, TAU, 14, Color(face.darkened(0.3), 0.9), 1.5, true)
	draw_circle(Vector2.ZERO, 1.6, face.darkened(0.45))
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, ink, 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if fuel == Fuel.NORMAL:
		# Küçük dal ve yaprak: odunu canlı gösterir
		draw_line(Vector2(-12, -12), Vector2(-17, -22), lo, 3.0, true)
		draw_set_transform(Vector2(-19, -25), -0.6 + sin(_bob_phase * 1.3) * 0.15, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 5.0, Color(0.45, 0.62, 0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif fuel == Fuel.DRY:
		# Kuru çatlaklar ve ucunda kıvılcım
		draw_polyline(PackedVector2Array([Vector2(-22, 3), Vector2(-15, 6), Vector2(-9, 3)]), Color(0.3, 0.17, 0.08), 2.0, true)
		draw_polyline(PackedVector2Array([Vector2(0, -4), Vector2(6, 0), Vector2(11, -3)]), Color(0.3, 0.17, 0.08), 2.0, true)
		var fl := 0.5 + 0.5 * sin(_t * 12.0)
		draw_circle(Vector2(-41, -2), 3.0 + fl * 1.5, Color(1.0, 0.6, 0.15, 0.8))
		draw_circle(Vector2(-41, -2), 1.5, Color(1.0, 0.95, 0.7))
	elif fuel == Fuel.WET:
		var drip := Color(0.6, 0.82, 1.0, 0.95)
		for i in 3:
			var x := -22.0 + i * 16.0
			var off := fmod(_bob_phase * 6.0 + i * 7.0, 14.0)
			draw_circle(Vector2(x, 14 + off), 2.5 * (1.0 - off / 20.0), drip)


func _draw_coal(pulse: float) -> void:
	var pts := PackedVector2Array([Vector2(-22, -6), Vector2(-8, -18), Vector2(14, -15), Vector2(24, 0), Vector2(12, 16), Vector2(-14, 15), Vector2(-25, 6)])
	var c := Vector2(-2, -1)
	# Yüzeyler: her üçgen yüzey farklı tonda (taş gibi kesik kesik)
	var tones := [0.2, 0.15, 0.1, 0.06, 0.05, 0.08, 0.13]
	for k in pts.size():
		var a := pts[k]
		var b := pts[(k + 1) % pts.size()]
		var t: float = tones[k]
		draw_colored_polygon(PackedVector2Array([c, a, b]), Color(t, t * 0.9, t * 0.85))
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(1.0, 0.45, 0.15, 0.55 + pulse * 0.35), 2.5, true)
	# İçten yanan çatlaklar: nabız gibi parlar
	var hot := Color(1.0, 0.45 + pulse * 0.35, 0.1, 0.95)
	draw_polyline(PackedVector2Array([Vector2(-14, -4), Vector2(-2, 2), Vector2(10, -8)]), Color(hot, 0.35), 6.0, true)
	draw_polyline(PackedVector2Array([Vector2(-14, -4), Vector2(-2, 2), Vector2(10, -8)]), hot, 2.5, true)
	draw_line(Vector2(-2, 2), Vector2(3, 12), hot, 2.0, true)
	draw_line(Vector2(-10, -12), Vector2(4, -13), Color(1, 1, 1, 0.18), 2.0, true)
	# Yükselen küçük kıvılcımlar
	for k in 3:
		var tk := fposmod(_t * 0.9 + k * 0.33, 1.0)
		draw_circle(Vector2(-8.0 + k * 8.0 + sin(_t * 3.0 + k) * 3.0, -18.0 - tk * 26.0), 2.2 * (1.0 - tk), Color(1.0, 0.6, 0.2, 1.0 - tk))


func _draw_resin(pulse: float) -> void:
	# Kehribar damla: üstü açık, altı koyu; parlak yansıma
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in 24:
		var t := TAU * i / 24.0
		var p := Vector2(16.0 * sin(t) * sin(t * 0.5), -22.0 * cos(t))
		pts.append(p)
		cols.append(Color(1.0, 0.78, 0.25, 0.95).lerp(Color(0.75, 0.3, 0.02, 0.95), clampf((p.y + 22.0) / 44.0, 0.0, 1.0)))
	draw_polygon(pts, cols)
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(0.45, 0.18, 0.02, 0.9), 2.0, true)
	draw_circle(Vector2(0, 8), 7.0, Color(1.0, 0.9, 0.45, 0.35 + pulse * 0.3))
	draw_arc(Vector2(-3, 4), 9.0, PI * 0.9, PI * 1.45, 10, Color(1, 1, 1, 0.75), 2.5, true)
	draw_circle(Vector2(-6, -4), 1.8, Color(1, 1, 1, 0.9))


func _draw_firefly(pulse: float) -> void:
	var c := Color(0.9, 1.0, 0.5, 0.7 + 0.3 * pulse)
	draw_circle(Vector2.ZERO, 7.0 + pulse * 2.0, Color(0.85, 1.0, 0.4, 0.35))
	draw_circle(Vector2.ZERO, 4.5, c)
	var flap := absf(sin(_t * 18.0))
	draw_line(Vector2(-2, -3), Vector2(-9, -6 - flap * 4.0), Color(1, 1, 1, 0.5), 2.0)
	draw_line(Vector2(2, -3), Vector2(9, -6 - flap * 4.0), Color(1, 1, 1, 0.5), 2.0)


func _draw_cone() -> void:
	var body := Color(0.5, 0.3, 0.15)
	var scale_c := Color(0.72, 0.48, 0.25)
	draw_circle(Vector2.ZERO, 22.0, Color(1.0, 0.7, 0.35, 0.8))
	draw_circle(Vector2.ZERO, 20.0, body)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector2(cos(a), sin(a)) * 12.0
		draw_colored_polygon(PackedVector2Array([p + Vector2(cos(a), sin(a)) * 9.0, p + Vector2(cos(a + 1.3), sin(a + 1.3)) * 6.0, p + Vector2(cos(a - 1.3), sin(a - 1.3)) * 6.0]), scale_c)
	draw_circle(Vector2.ZERO, 5.0, scale_c)


func _draw_leaf() -> void:
	var col := Color(0.95, 0.55, 0.15)
	var pts := PackedVector2Array()
	for i in 16:
		var t := TAU * i / 16.0
		pts.append(Vector2(cos(t) * 20.0, sin(t) * 10.0 * (1.0 - 0.4 * cos(t))))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color(1.0, 0.8, 0.4, 0.9), 1.5)
	draw_line(Vector2(-20, 0), Vector2(18, 0), Color(0.6, 0.3, 0.1), 1.5)
	draw_line(Vector2(-22, 0), Vector2(-28, 3), Color(0.6, 0.3, 0.1), 2.0)


func _draw_meteor(pulse: float) -> void:
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	if _base_y < ground_y - 50.0:
		# kuyruk: düşüş yönünün tersine
		for i in 6:
			var k := float(i) / 6.0
			draw_circle(Vector2(36.0, -58.0) * k, 14.0 * (1.0 - k) + 3.0, Color(0.6, 0.85, 1.0, 0.35 * (1.0 - k)))
	var pts := PackedVector2Array([Vector2(-16, -6), Vector2(-6, -16), Vector2(10, -14), Vector2(17, 0), Vector2(8, 15), Vector2(-10, 14), Vector2(-17, 4)])
	draw_colored_polygon(pts, Color(0.12, 0.16, 0.24))
	var ol := pts.duplicate()
	ol.append(pts[0])
	draw_polyline(ol, Color(0.6, 0.9, 1.0, 0.9), 2.5)
	var c := Color(0.55, 0.9, 1.0, 0.7 + 0.3 * pulse)
	draw_line(Vector2(-9, -2), Vector2(2, 3), c, 2.5)
	draw_line(Vector2(2, 3), Vector2(9, -7), c, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_chest(pulse: float) -> void:
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var wood := Color(0.45, 0.25, 0.12)
	var gold := Color(1.0, 0.82, 0.3)
	draw_rect(Rect2(-22, -8, 44, 26), wood)
	draw_rect(Rect2(-22, -20, 44, 14), wood.lightened(0.15))
	draw_rect(Rect2(-22, -20, 44, 38), gold, false, 2.5)
	draw_line(Vector2(-22, -6), Vector2(22, -6), gold, 2.5)
	draw_rect(Rect2(-5, -10, 10, 10), gold)
	var q := Color(1.0, 0.95, 0.6, 0.6 + 0.4 * pulse)
	draw_string(ThemeDB.fallback_font, Vector2(-6, -26), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, q)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Yağ testisi: pişmiş topraktan şişkin küp (silindir gölgesi), bez tıpa, ağzından sızan parlak yağ
func _draw_oil(pulse: float) -> void:
	var clay := Color(0.72, 0.38, 0.2)
	var hi := clay.lightened(0.35)
	var lo := clay.darkened(0.5)
	var ink := Color(0.12, 0.06, 0.03, 0.9)
	# Gövde: sol üstten ışık alan şişkin küp (soldan sağa ton geçişi = hacim)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in 20:
		var a := TAU * i / 20.0
		var p := Vector2(cos(a) * 19.0, 4.0 + sin(a) * 17.0)
		pts.append(p)
		var lit := clampf(0.5 - (p.x * 0.6 + p.y * 0.4) / 30.0, 0.0, 1.0)
		cols.append(lo.lerp(hi, lit))
	draw_polygon(pts, cols)
	var ol := pts.duplicate()
	ol.append(pts[0])
	draw_polyline(ol, ink, 2.0, true)
	# Boyun ve ağız
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -16), Vector2(8, -16), Vector2(6, -10), Vector2(-6, -10)]), clay.darkened(0.15))
	draw_set_transform(Vector2(0, -17), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 10.0, clay.lightened(0.1))
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 20, ink, 3.0, true)
	draw_circle(Vector2.ZERO, 6.0, Color(0.15, 0.08, 0.03))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Kulp
	draw_arc(Vector2(17, -4), 7.0, -PI * 0.6, PI * 0.6, 10, clay.darkened(0.25), 3.5, true)
	# Gövde süsü: iki koyu bant ve dalga deseni
	draw_arc(Vector2(0, 4), 18.0, PI * 1.12, PI * 1.88, 14, Color(lo, 0.9), 2.0, true)
	var wave := PackedVector2Array()
	for k in 9:
		wave.append(Vector2(-14.0 + k * 3.5, 9.0 + sin(k * 1.6) * 2.0))
	draw_polyline(wave, Color(0.98, 0.85, 0.55, 0.8), 1.5, true)
	# Parlak yansıma
	draw_arc(Vector2(-4, 2), 12.0, PI * 1.05, PI * 1.4, 8, Color(1, 1, 1, 0.45), 2.5, true)
	# Bez tıpa ve ağızdan sızan yağ (nabız gibi parlar)
	draw_circle(Vector2(0, -21), 5.0, Color(0.9, 0.82, 0.62))
	draw_circle(Vector2(-1.5, -22.5), 2.0, Color(1, 0.97, 0.85))
	var oil := Color(1.0, 0.75 + 0.15 * pulse, 0.2, 0.95)
	draw_line(Vector2(-7, -15), Vector2(-11, -4), Color(oil, 0.4), 5.0, true)
	draw_line(Vector2(-7, -15), Vector2(-11, -4), oil, 2.5, true)
	var drop := fposmod(_t * 0.8, 1.0)
	draw_circle(Vector2(-11, -2 + drop * 10.0), 2.6 * (1.0 - drop * 0.5), Color(oil, 1.0 - drop))


## Saman demeti: bağlanmış altın sap destesi; her sap gölgeli çizgi, ortada kırmızı bağ
func _draw_straw() -> void:
	var gold := Color(0.98, 0.82, 0.4)
	var dark := Color(0.7, 0.5, 0.18)
	var ink := Color(0.25, 0.15, 0.05, 0.85)
	# Arka saplar koyu, öndekiler açık (deste derinliği)
	for i in 7:
		var k := float(i) / 6.0
		var y := -8.0 + i * 2.7
		var spread := (k - 0.5) * 14.0
		var c := dark.lerp(gold, 1.0 - absf(k - 0.45) * 1.4)
		draw_line(Vector2(-24, y + spread * 0.55), Vector2(0, y), ink, 4.5, true)
		draw_line(Vector2(0, y), Vector2(24, y + spread * 0.55), ink, 4.5, true)
		draw_line(Vector2(-24, y + spread * 0.55), Vector2(0, y), c, 2.6, true)
		draw_line(Vector2(0, y), Vector2(24, y + spread * 0.55), c, 2.6, true)
	# Uçlarda başak taneleri
	for s in [-1.0, 1.0]:
		for j in 3:
			draw_circle(Vector2(s * 25.0, -6.0 + j * 6.0), 2.2, gold.lightened(0.2))
	# Bağ: silindir gibi gölgeli kırmızı ip
	draw_rect(Rect2(-4, -11, 8, 24), Color(0.75, 0.18, 0.12))
	draw_rect(Rect2(-4, -11, 3, 24), Color(0.92, 0.35, 0.25))
	draw_rect(Rect2(-4, -11, 8, 24), ink, false, 1.5)
	draw_line(Vector2(-20, -6), Vector2(-6, -7), Color(1, 1, 1, 0.35), 1.5, true)


## Çakmaktaşı: mavi-gri kesik taş, açık renkli yontuk kenarlar; çatlayınca içten turuncu yanar
func _draw_flint(pulse: float) -> void:
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var pts := PackedVector2Array([Vector2(-20, -4), Vector2(-10, -17), Vector2(6, -19), Vector2(20, -8), Vector2(19, 9), Vector2(5, 18), Vector2(-14, 14)])
	var c := Vector2(-1, -2)
	var tones := [0.78, 0.7, 0.58, 0.42, 0.34, 0.4, 0.55]
	for k in pts.size():
		var t: float = tones[k]
		draw_colored_polygon(PackedVector2Array([c, pts[k], pts[(k + 1) % pts.size()]]), Color(t * 0.82, t * 0.9, t))
	var ol := pts.duplicate()
	ol.append(pts[0])
	draw_polyline(ol, Color(0.08, 0.09, 0.13, 0.95), 2.0, true)
	# Kırık yüzeylerde çakmaktaşına özgü midye kabuğu halkaları
	draw_arc(Vector2(8, 6), 7.0, PI * 0.9, PI * 1.6, 8, Color(1, 1, 1, 0.22), 1.5, true)
	draw_arc(Vector2(8, 6), 11.0, PI * 0.95, PI * 1.55, 8, Color(1, 1, 1, 0.15), 1.5, true)
	# Yontuk kenar parıltısı
	draw_line(Vector2(-18, -5), Vector2(-9, -15), Color(1, 1, 1, 0.55), 2.0, true)
	draw_line(Vector2(-9, -15), Vector2(5, -17), Color(0.9, 0.95, 1.0, 0.4), 2.0, true)
	if hits > 0:
		# Çatlak: içten yanan turuncu çizgi ve fışkıran kıvılcımlar
		var hot := Color(1.0, 0.55 + pulse * 0.35, 0.15, 1.0)
		var cr := PackedVector2Array([Vector2(-12, -10), Vector2(-3, -2), Vector2(2, 6), Vector2(12, 4)])
		draw_polyline(cr, Color(hot, 0.35), 7.0, true)
		draw_polyline(cr, hot, 2.5, true)
		draw_line(Vector2(-3, -2), Vector2(6, -12), hot, 2.0, true)
		for k in 4:
			var tk := fposmod(_t * 1.6 + k * 0.25, 1.0)
			var a := -PI * 0.5 + (k - 1.5) * 0.5
			draw_circle(Vector2(cos(a), sin(a)) * (14.0 + tk * 26.0), 2.4 * (1.0 - tk), Color(1.0, 0.8, 0.3, 1.0 - tk))
	else:
		# Ara sıra kendiliğinden çakan küçük kıvılcım: "vur beni"
		var f := fmod(_t * 0.9, 1.6)
		if f < 0.18:
			var k2 := sin(f / 0.18 * PI)
			draw_circle(Vector2(14, -12), 4.0 * k2, Color(1.0, 0.95, 0.7, k2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
