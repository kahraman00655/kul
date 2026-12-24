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
const FxTex := preload("res://scripts/fx_tex.gd")
## Grafik kalitesi (0 düşük: süs ayrıntıları ve kıvılcımlar çizilmez)
var _q := 2
## Kabuk çatlakları (her odunda farklı, bir kez üretilir)
var _fiss: Array = []
var _knot := Vector2(-8, 3)
## Alev soldan gelir: sıcak kenar ışığı (rim) rengi
const RIM := Color(1.0, 0.74, 0.4)
const INK := Color(0.08, 0.05, 0.03, 0.95)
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


## Mıknatıs gücü: yakıtı hedefe doğru çeker.
## 2.02: çekim kare başına değil saniye başına; dünyanın kayma hızı (scroll) eklenir ki
## alevin arkasında kalan odun düşük FPS'te ya da hızlanmada asılı kalmasın.
const PULL_MIN_SPEED := 900.0   # px/sn: en az bu hızla aleve yaklaşır (kaymaya ek olarak)
## Bu kadar süre çekilen yakıt mutlaka alınır (takılı kalıp peşinden gelmesin)
const PULL_FORCE_T := 0.45
## Bu karede çekildi mi, toplam kaç sn çekiliyor (main._collide okur/sıfırlar)
var pull_t := 0.0
var pulled := false


func pull_toward(target: Vector2, rate: float, delta: float = 1.0 / 60.0, scroll: float = 0.0) -> void:
	# Eski sürüm kare başına oransal + 14 px adım atıyordu: kayma kare başına 14 px'i geçince
	# (30 FPS'te 420 px/sn, hızlanmada 60 FPS'te de) odun alevin arkasında dengede asılı kalıyordu.
	var d := target - Vector2(position.x, _base_y)
	var dist := d.length()
	pulled = true
	pull_t += delta
	if dist < 0.001:
		return
	var step := minf(dist, (maxf(dist * rate, PULL_MIN_SPEED) + maxf(scroll, 0.0)) * delta)
	var mv := d / dist * step
	position.x += mv.x
	_base_y += mv.y
	# Çekilen yakıt kendi hareketiyle (sıçrama, yuvarlanma) kaçmasın
	kick = Vector2.ZERO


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
	_q = FxTex.quality(self)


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
	# Parıltı: dönmeyen, nabız gibi atan yumuşak hale (bantsız radyal degrade: arka plandan ayrılır)
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var g := glow_color()
	var pulse := 0.6 + 0.4 * sin(_bob_phase * 2.0)
	var gr := 0.6 if fuel == Fuel.FIREFLY else 1.0
	var ca := 1.6 if contrast else 1.0
	FxTex.glow(self, Vector2.ZERO, 62.0 * gr, Color(g, (0.48 + 0.12 * pulse) * ca))
	FxTex.glow(self, Vector2.ZERO, 32.0 * gr, Color(g.lightened(0.3), (0.26 + 0.1 * pulse) * ca))
	if contrast:
		draw_arc(Vector2.ZERO, 46.0 * gr, 0.0, TAU, 36, Color(1, 1, 1, 0.75), 3.0)
		draw_arc(Vector2.ZERO, (40.0 + pulse * 4.0) * gr, 0.0, TAU, 36, Color(g, 0.22 + 0.2 * pulse), 2.0)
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
		_draw_gift(pulse)
	# Işıltı: arada bir parlayan dört köşeli yıldız (yakıt uzaktan "al beni" desin)
	var gl := fmod(_bob_phase * 0.55, 2.6)
	if gl < 0.5 and fuel != Fuel.FIREFLY and _q > 0:
		draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
		_star(Vector2(18, -18), 17.0 * sin(gl / 0.5 * PI), Color(1.0, 0.97, 0.85))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Dört kollu parıltı yıldızı: iki ince eşkenar dörtgen + yumuşak çekirdek
func _star(c: Vector2, L: float, col: Color) -> void:
	if L < 0.5:
		return
	var k := clampf(L / 16.0, 0.0, 1.0)
	FxTex.glow(self, c, L * 0.9, Color(col, 0.5 * k))
	var w := 1.2 + L * 0.09
	var e := PackedVector2Array()
	draw_primitive(PackedVector2Array([c + Vector2(-L, 0), c + Vector2(0, -w), c + Vector2(L, 0), c + Vector2(0, w)]), PackedColorArray([Color(col, 0.95 * k)]), e)
	draw_primitive(PackedVector2Array([c + Vector2(0, -L), c + Vector2(w, 0), c + Vector2(0, L), c + Vector2(-w, 0)]), PackedColorArray([Color(col, 0.95 * k)]), e)
	draw_circle(c, 1.5 + 1.5 * k, Color(1, 1, 1, k))


## Işığın (alevin) yerel koordinattaki yönü: alev solda ve biraz yukarıda
func _light_dir() -> Vector2:
	return Vector2(-0.8, -0.6).rotated(-rotation)


## Silindir gövde tonu: üstte parlak şerit, altta koyu (ortam gölgesi)
func _band(y: float, bark: Color) -> Color:
	var t := clampf((y + 12.0) / 24.0, 0.0, 1.0)
	var hi := bark.lightened(0.38)
	var mid := bark.lightened(0.08)
	var lo := bark.darkened(0.55)
	if t < 0.18:
		return mid.lerp(hi, t / 0.18)
	if t < 0.45:
		return hi.lerp(mid, (t - 0.18) / 0.27)
	return mid.lerp(lo, (t - 0.45) / 0.55)


func _make_fissures() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = get_instance_id()
	_fiss.clear()
	for row in 5:
		var y := -8.0 + row * 4.0 + rng.randf_range(-1.0, 1.0)
		var x := -30.0 + rng.randf_range(0.0, 10.0)
		while x < 14.0:
			var ln := rng.randf_range(10.0, 22.0)
			var pts := PackedVector2Array()
			var n := 4
			for k in n:
				pts.append(Vector2(x + ln * k / float(n - 1), y + rng.randf_range(-1.2, 1.2)))
			_fiss.append(pts)
			x += ln + rng.randf_range(4.0, 9.0)
	_knot = Vector2(rng.randf_range(-20.0, 6.0), rng.randf_range(-3.0, 5.0))


func _draw_log() -> void:
	var bark: Color
	var face: Color
	match fuel:
		Fuel.DRY:
			bark = Color(0.7, 0.5, 0.3)
			face = Color(1.0, 0.86, 0.6)
		Fuel.WET:
			bark = Color(0.22, 0.29, 0.36)
			face = Color(0.5, 0.58, 0.67)
		_:
			bark = Color(0.54, 0.32, 0.16)
			face = Color(0.95, 0.72, 0.44)
	if _fiss.is_empty():
		_make_fissures()
	var lo := bark.darkened(0.55)
	var hi := bark.lightened(0.38)
	var e := PackedVector2Array()
	# Gövde: 4 şerit degrade (üstte ışık bandı, altta ortam gölgesi)
	var ys := [-12.0, -8.0, -3.0, 4.0, 12.0]
	for i in 4:
		var y0: float = ys[i]
		var y1: float = ys[i + 1]
		var c0 := _band(y0, bark)
		var c1 := _band(y1, bark)
		draw_primitive(PackedVector2Array([Vector2(-30, y0), Vector2(22, y0), Vector2(22, y1), Vector2(-30, y1)]), PackedColorArray([c0, c0, c1, c1]), e)
	# Sol uç: kabuklu yuvarlak (aynı degrade ile yarım disk)
	var cap := PackedVector2Array()
	var capc := PackedColorArray()
	for k in 13:
		var a := PI * 0.5 + PI * k / 12.0
		var p := Vector2(-30, 0) + Vector2(cos(a), sin(a)) * 12.0
		cap.append(p)
		capc.append(_band(p.y, bark))
	draw_polygon(cap, capc)
	# Kabuk dokusu: boyuna kırık çatlaklar, her birinin üstünde ince ışık
	for f: PackedVector2Array in _fiss:
		draw_polyline(f, Color(lo, 0.85), 1.6, true)
		if _q > 0:
			draw_polyline(f, Color(hi, 0.35), 0.8, true)
	# Budak
	draw_set_transform(_knot, 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, 4.8, lo)
	draw_arc(Vector2.ZERO, 4.8, PI * 1.0, PI * 1.9, 8, Color(hi, 0.7), 1.2, true)
	draw_circle(Vector2(0.6, 0.4), 2.0, bark.darkened(0.7))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Kontur
	draw_line(Vector2(-30, -12), Vector2(22, -12), INK, 2.0, true)
	draw_line(Vector2(-30, 12), Vector2(22, 12), INK, 2.0, true)
	draw_arc(Vector2(-30, 0), 12.0, PI * 0.5, PI * 1.5, 14, INK, 2.0, true)
	# Alev tarafından gelen sıcak kenar ışığı (sol uç ve üst kenar)
	var L := _light_dir()
	var la := L.angle()
	draw_arc(Vector2(-30, 0), 10.8, la - 0.9, la + 0.9, 10, Color(RIM, 0.75), 2.2, true)
	if L.y < 0.0:
		draw_line(Vector2(-28, -10.6), Vector2(18, -10.6), Color(RIM, 0.45 * -L.y), 1.6, true)
	else:
		draw_line(Vector2(-28, 10.6), Vector2(18, 10.6), Color(RIM, 0.45 * L.y), 1.6, true)
	# Sağ uç: kesik yüzey (kabuk halkası, diri odun, öz, yıllık halkalar, kuruma çatlağı)
	draw_set_transform(Vector2(22, 0), 0.0, Vector2(0.6, 1.0))
	draw_circle(Vector2.ZERO, 13.0, bark.darkened(0.35))
	draw_circle(Vector2.ZERO, 11.2, face.darkened(0.14))
	draw_circle(Vector2(-0.8, -1.0), 9.8, face)
	draw_circle(Vector2(0.4, 0.3), 4.6, face.darkened(0.1))
	var ring := Color(face.darkened(0.32), 0.75)
	draw_arc(Vector2(0.3, 0.2), 8.0, 0.0, TAU, 18, ring, 1.3, true)
	draw_arc(Vector2(0.4, 0.3), 5.6, 0.0, TAU, 16, ring, 1.2, true)
	draw_arc(Vector2(0.5, 0.4), 3.0, 0.0, TAU, 12, ring, 1.1, true)
	draw_circle(Vector2(0.5, 0.4), 1.3, face.darkened(0.5))
	draw_line(Vector2(1.5, -0.5), Vector2(10.5, -4.0), Color(face.darkened(0.5), 0.9), 1.6, true)
	if fuel == Fuel.DRY:
		draw_line(Vector2(0.0, 1.5), Vector2(-3.0, 10.5), Color(face.darkened(0.5), 0.9), 1.4, true)
	draw_arc(Vector2.ZERO, 10.5, PI * 1.0, PI * 1.6, 8, Color(1, 1, 1, 0.4), 1.8, true)
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, INK, 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if fuel == Fuel.NORMAL and not gift:
		# Küçük dal ve iki yaprak: odunu canlı gösterir
		draw_line(Vector2(-12, -11), Vector2(-17, -22), INK, 4.5, true)
		draw_line(Vector2(-12, -11), Vector2(-17, -22), bark.lightened(0.1), 2.6, true)
		var sway := sin(_bob_phase * 1.3) * 0.15
		_small_leaf(Vector2(-19, -25), -0.7 + sway, Color(0.47, 0.66, 0.26))
		_small_leaf(Vector2(-15, -20), 0.5 + sway, Color(0.38, 0.56, 0.2))
	elif fuel == Fuel.DRY:
		# Kuru çatlaklar ve içlerinde için için yanan kor; sol uçta kıvılcımlı kor yığını
		var fl := 0.5 + 0.5 * sin(_t * 9.0)
		var ember := Color(1.0, 0.55 + 0.25 * fl, 0.15)
		for cr: PackedVector2Array in [PackedVector2Array([Vector2(-25, 5), Vector2(-14, 6.5), Vector2(-4, 5), Vector2(6, 7)]), PackedVector2Array([Vector2(-10, -5), Vector2(0, -6.5), Vector2(12, -5)])]:
			draw_polyline(cr, Color(0.28, 0.15, 0.07), 2.4, true)
			draw_polyline(cr, Color(ember, 0.5 + 0.4 * fl), 1.0, true)
		FxTex.glow(self, Vector2(-40, -1), 13.0 + fl * 3.0, Color(1.0, 0.55, 0.15, 0.8))
		draw_circle(Vector2(-40, -1), 3.4 + fl, Color(1.0, 0.62, 0.2))
		draw_circle(Vector2(-40, -1), 1.7, Color(1.0, 0.96, 0.75))
		for k in 3:
			var a := PI * 0.75 + k * 0.45
			draw_circle(Vector2(-30, 0) + Vector2(cos(a), sin(a)) * 10.5, 1.4 + 0.8 * sin(_t * 7.0 + k * 2.0), Color(1.0, 0.6, 0.2, 0.85))
		if _q > 0:
			for k in 3:
				var tk := fposmod(_t * 0.8 + k * 0.33, 1.0)
				var sp := Vector2(-40.0 + sin(_t * 3.0 + k * 2.0) * 4.0, -4.0).rotated(0.0) + Vector2(0, -tk * 30.0).rotated(-rotation)
				draw_circle(sp, 1.8 * (1.0 - tk) + 0.4, Color(1.0, 0.75, 0.3, 1.0 - tk))
	elif fuel == Fuel.WET:
		# Yosun lekeleri, ıslak parlaklık, damlayan su
		for m: Vector3 in [Vector3(-20, -11, 4.0), Vector3(-14, -12, 3.0), Vector3(4, -11.5, 3.5)]:
			draw_circle(Vector2(m.x, m.y), m.z, Color(0.24, 0.42, 0.26, 0.95))
			draw_circle(Vector2(m.x - 0.8, m.y - 1.0), m.z * 0.5, Color(0.42, 0.62, 0.36, 0.9))
		draw_line(Vector2(-24, -7.5), Vector2(14, -7.5), Color(0.85, 0.95, 1.0, 0.45), 2.2, true)
		draw_circle(Vector2(-6, -7.5), 1.8, Color(1, 1, 1, 0.85))
		draw_line(Vector2(-26, 8.5), Vector2(16, 8.5), Color(0.5, 0.75, 1.0, 0.35), 1.5, true)
		var drip := Color(0.6, 0.85, 1.0, 0.95)
		for i in 3:
			var x := -22.0 + i * 16.0
			var off := fmod(_bob_phase * 6.0 + i * 7.0, 14.0)
			var r := 2.6 * (1.0 - off / 20.0)
			draw_circle(Vector2(x, 14 + off), r, drip)
			draw_circle(Vector2(x - r * 0.35, 14 + off - r * 0.35), r * 0.35, Color(1, 1, 1, 0.9))


func _small_leaf(at: Vector2, rot: float, col: Color) -> void:
	draw_set_transform(at, rot, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 6.0, col.darkened(0.45))
	draw_circle(Vector2(-0.4, -0.6), 5.0, col)
	draw_circle(Vector2(-1.5, -2.0), 2.2, col.lightened(0.35))
	draw_line(Vector2(-5.5, 0), Vector2(5.5, 0), col.darkened(0.35), 1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Kesik taş yüzeyleri: her üçgen yüzey ışığa (alev) bakışına göre tonlanır
func _facets(pts: PackedVector2Array, c: Vector2, base: Color, lit_amt: float) -> void:
	var L := _light_dir()
	var e := PackedVector2Array()
	for k in pts.size():
		var a := pts[k]
		var b := pts[(k + 1) % pts.size()]
		var n := ((a + b) * 0.5 - c).normalized()
		var lit := clampf(n.dot(L) * 0.5 + 0.5, 0.0, 1.0)
		var col := base.darkened(0.45).lerp(base.lightened(lit_amt), lit * lit)
		draw_primitive(PackedVector2Array([c, a, b]), PackedColorArray([col.lightened(0.06), col, col.darkened(0.12)]), e)


const COAL_PTS := [Vector2(-22, -6), Vector2(-8, -18), Vector2(14, -15), Vector2(24, 0), Vector2(12, 16), Vector2(-14, 15), Vector2(-25, 6)]


func _draw_coal(pulse: float) -> void:
	var pts := PackedVector2Array(COAL_PTS)
	var c := Vector2(-2, -1)
	# Alttan gelen kızıl ısı ışığı (sıcak taban)
	FxTex.glow(self, Vector2(0, 8), 30.0, Color(1.0, 0.35, 0.08, 0.35 + 0.2 * pulse))
	_facets(pts, c, Color(0.2, 0.17, 0.17), 0.35)
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, INK, 2.5, true)
	# Sıcak alt kenarlar, alev tarafında açık kenar
	draw_polyline(PackedVector2Array([pts[3], pts[4], pts[5], pts[6]]), Color(1.0, 0.42, 0.12, 0.55 + 0.35 * pulse), 2.0, true)
	draw_polyline(PackedVector2Array([pts[6], pts[0], pts[1], pts[2]]), Color(RIM, 0.45), 1.5, true)
	# İçten yanan çatlaklar: parlayan hale + kızıl + beyaz-sarı öz
	var hot := Color(1.0, 0.45 + pulse * 0.35, 0.1, 0.95)
	var cr := PackedVector2Array([Vector2(-14, -4), Vector2(-2, 2), Vector2(10, -8)])
	for q: Vector2 in [Vector2(-8, -1), Vector2(4, -3), Vector2(1, 8)]:
		FxTex.glow(self, q, 11.0, Color(1.0, 0.5, 0.15, 0.4 + 0.25 * pulse))
	draw_polyline(cr, Color(hot, 0.4), 5.5, true)
	draw_polyline(cr, hot, 2.4, true)
	draw_polyline(cr, Color(1.0, 0.92, 0.6, 0.6 + 0.4 * pulse), 1.0, true)
	draw_line(Vector2(-2, 2), Vector2(3, 12), hot, 2.0, true)
	# Yüzeyde nabız gibi atan kor benekleri
	var spots := [Vector2(-15, 7), Vector2(8, 9), Vector2(16, -3), Vector2(-5, -12), Vector2(-19, -1)]
	for k in spots.size():
		var f := 0.5 + 0.5 * sin(_t * (3.0 + k * 0.7) + k * 1.9)
		var sp: Vector2 = spots[k]
		draw_circle(sp, 1.2 + 1.0 * f, Color(1.0, 0.5 + 0.3 * f, 0.15, 0.4 + 0.6 * f))
	draw_line(Vector2(-10, -12), Vector2(4, -13), Color(1, 1, 1, 0.2), 1.8, true)
	if _q > 0:
		# Yükselen küçük kıvılcımlar (dünyada yukarı)
		for k in 3:
			var tk := fposmod(_t * 0.9 + k * 0.33, 1.0)
			var p := Vector2(-8.0 + k * 8.0 + sin(_t * 3.0 + k) * 3.0, -16.0) + Vector2(0, -tk * 26.0).rotated(-rotation)
			draw_circle(p, 2.2 * (1.0 - tk) + 0.3, Color(1.0, 0.65, 0.25, 1.0 - tk))


static var _resin_pts := PackedVector2Array()


func _draw_resin(pulse: float) -> void:
	# Kehribar damla: üstü açık, altı koyu; içinde parlayan öz, hapsolmuş kabarcıklar, cam gibi yansıma
	if _resin_pts.is_empty():
		for i in 24:
			var t := TAU * i / 24.0
			_resin_pts.append(Vector2(16.0 * sin(t) * sin(t * 0.5), -22.0 * cos(t)))
	var cols := PackedColorArray()
	for p in _resin_pts:
		cols.append(Color(1.0, 0.8, 0.3, 0.96).lerp(Color(0.62, 0.22, 0.02, 0.96), clampf((p.y + 22.0) / 44.0, 0.0, 1.0)))
	draw_polygon(_resin_pts, cols)
	FxTex.glow(self, Vector2(0, 7), 15.0, Color(1.0, 0.88, 0.45, 0.45 + 0.3 * pulse))
	var outline := _resin_pts.duplicate()
	outline.append(_resin_pts[0])
	draw_polyline(outline, Color(0.38, 0.14, 0.02, 0.95), 2.0, true)
	# Odak ışığı: alt kenarda yoğunlaşan parlak hilal (kostik)
	draw_arc(Vector2(0, 8), 11.5, PI * 0.15, PI * 0.85, 12, Color(1.0, 0.85, 0.4, 0.55 + 0.3 * pulse), 2.0, true)
	# Hapsolmuş kabarcıklar
	for b: Vector3 in [Vector3(4, -1, 2.0), Vector3(-3, 11, 1.4), Vector3(6, 9, 1.0)]:
		draw_arc(Vector2(b.x, b.y), b.z, 0.0, TAU, 10, Color(1.0, 0.95, 0.7, 0.6), 1.0, true)
		draw_circle(Vector2(b.x - b.z * 0.35, b.y - b.z * 0.35), b.z * 0.3, Color(1, 1, 1, 0.8))
	# Cam yansıması: uzun ince ışık ve parlak nokta
	draw_arc(Vector2(-3, 4), 9.0, PI * 0.9, PI * 1.45, 10, Color(1, 1, 1, 0.8), 2.4, true)
	draw_line(Vector2(-4, -13), Vector2(-1.5, -18), Color(1, 1, 1, 0.55), 1.5, true)
	draw_circle(Vector2(-6, -4), 1.8, Color(1, 1, 1, 0.95))


func _draw_firefly(pulse: float) -> void:
	# Küçük böcek: saydam çırpan kanatlar, koyu baş-göğüs, ışıldayan karın
	var blink := clampf(0.55 + 0.45 * sin(_t * 3.5 + _phase), 0.0, 1.0)
	var lamp := Color(0.86, 1.0, 0.42)
	FxTex.glow(self, Vector2(0, 4), 20.0 + 6.0 * blink, Color(lamp, 0.35 + 0.4 * blink))
	var flap := absf(sin(_t * 22.0))
	for s: float in [-1.0, 1.0]:
		draw_set_transform(Vector2(s * 4.0, -3.0), s * (0.5 + 0.35 * flap), Vector2(1.0, 0.45 + 0.35 * flap))
		draw_circle(Vector2(s * 4.0, 0), 5.5, Color(0.85, 0.92, 1.0, 0.35))
		draw_arc(Vector2(s * 4.0, 0), 5.5, 0.0, TAU, 12, Color(1, 1, 1, 0.5), 0.8, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Karın: segmentli fener
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(0.8, 1.1))
	draw_circle(Vector2.ZERO, 4.6, lamp.lerp(Color(1, 1, 0.8), blink * 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_line(Vector2(-3.2, 3.5), Vector2(3.2, 3.5), Color(0.5, 0.6, 0.2, 0.6), 0.8)
	draw_line(Vector2(-2.6, 6.2), Vector2(2.6, 6.2), Color(0.5, 0.6, 0.2, 0.6), 0.8)
	draw_circle(Vector2(0, -2.0), 3.0, Color(0.18, 0.14, 0.1))
	draw_circle(Vector2(0, -5.2), 2.2, Color(0.12, 0.1, 0.08))
	draw_circle(Vector2(-0.8, -2.8), 1.0, Color(0.5, 0.4, 0.3))
	draw_line(Vector2(-1, -6.5), Vector2(-4, -10), Color(0.12, 0.1, 0.08), 0.9, true)
	draw_line(Vector2(1, -6.5), Vector2(4, -10), Color(0.12, 0.1, 0.08), 0.9, true)


## Kozalak pulları: bir kez hesaplanır (yan görünüş, sıra sıra yuvarlak uçlu pullar)
static var _cone_scales: Array = []


func _draw_cone() -> void:
	if _cone_scales.is_empty():
		for r in 6:
			var y := -14.0 + r * 5.8
			var w := 14.5 * sin(PI * (r + 0.8) / 6.6)
			var n := 3 if r % 2 == 0 else 4
			var sr := 3.4 + 1.4 * sin(PI * (r + 0.8) / 6.6)
			for i in n:
				var x := lerpf(-w * 0.78, w * 0.78, (i + 0.5) / n)
				_cone_scales.append(Vector4(x, y, sr, x / 15.0))
	var body := Color(0.3, 0.16, 0.08)
	var scale_c := Color(0.78, 0.52, 0.27)
	# Gövde: koyu yumurta (pulların arası derin gölge)
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(0.78, 1.0))
	draw_circle(Vector2.ZERO, 22.0, INK)
	draw_circle(Vector2.ZERO, 20.5, body)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Pullar: altta gölge, üstünde pul, ucunda koyu çentik; soldakiler ışıkta
	for sc: Vector4 in _cone_scales:
		var c := Vector2(sc.x, sc.y)
		var col := scale_c.lerp(scale_c.darkened(0.5), clampf(sc.w * 0.8 + 0.4, 0.0, 1.0))
		draw_circle(c + Vector2(0.6, 1.4), sc.z, Color(0.12, 0.06, 0.03, 0.95))
		draw_circle(c, sc.z, col)
		draw_circle(c + Vector2(0, sc.z * 0.45), sc.z * 0.38, col.darkened(0.45))
		if _q > 0:
			draw_arc(c, sc.z - 0.6, PI * 1.1, PI * 1.75, 6, Color(col.lightened(0.45), 0.9), 1.0, true)
	# Sap ve alev tarafı kenar ışığı
	draw_line(Vector2(0, -20), Vector2(2, -27), INK, 4.0, true)
	draw_line(Vector2(0, -20), Vector2(2, -27), Color(0.5, 0.32, 0.16), 2.2, true)
	var la := _light_dir().angle()
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(0.78, 1.0))
	draw_arc(Vector2.ZERO, 20.5, la - 0.8, la + 0.8, 12, Color(RIM, 0.75), 2.4, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static var _leaf_out := PackedVector2Array()
static var _leaf_in := PackedVector2Array()


func _draw_leaf() -> void:
	# Kuru yaprak: sivri uçlu, kenarları kızıl, ortası sarı; ana damar ve yan damarlar, kuruma lekeleri
	if _leaf_out.is_empty():
		var top := PackedVector2Array()
		var bot := PackedVector2Array()
		for i in 11:
			var k := i / 10.0
			var x := -20.0 + 42.0 * k
			var w := 12.0 * pow(sin(PI * k), 0.85) * (1.0 - 0.3 * k)
			top.append(Vector2(x, -w))
			bot.append(Vector2(x, w * 0.92))
		for i in 11:
			_leaf_out.append(top[i])
		for i in range(9, 0, -1):
			_leaf_out.append(bot[i])
		for p in _leaf_out:
			_leaf_in.append(Vector2(p.x * 0.9 - 1.0, p.y * 0.62))
	var rim := Color(0.82, 0.28, 0.08)
	var inner := PackedColorArray()
	for p in _leaf_in:
		inner.append(Color(1.0, 0.75, 0.25).lerp(Color(0.98, 0.45, 0.12), clampf((p.x + 20.0) / 42.0, 0.0, 1.0)))
	draw_colored_polygon(_leaf_out, rim)
	draw_polygon(_leaf_in, inner)
	var ol := _leaf_out.duplicate()
	ol.append(_leaf_out[0])
	draw_polyline(ol, Color(0.35, 0.12, 0.03, 0.95), 1.6, true)
	# Damarlar
	var vein := Color(0.6, 0.28, 0.08, 0.9)
	draw_line(Vector2(-22, 0), Vector2(19, 0), vein, 1.6, true)
	for k in 4:
		var x := -12.0 + k * 8.0
		var vl := 8.0 - k * 1.2
		draw_line(Vector2(x, 0), Vector2(x + vl * 0.7, -vl), vein, 1.0, true)
		draw_line(Vector2(x, 0), Vector2(x + vl * 0.7, vl * 0.9), vein, 1.0, true)
	draw_circle(Vector2(6, -5), 1.8, Color(0.45, 0.2, 0.05, 0.7))
	draw_circle(Vector2(-4, 5), 1.3, Color(0.45, 0.2, 0.05, 0.6))
	# Kıvrılan üst kenarda ışık; sap
	draw_polyline(_leaf_out.slice(2, 8), Color(1.0, 0.85, 0.5, 0.6), 1.2, true)
	draw_line(Vector2(-21, 0), Vector2(-28, 3), Color(0.45, 0.22, 0.08), 2.2, true)


const METEOR_PTS := [Vector2(-16, -6), Vector2(-6, -16), Vector2(10, -14), Vector2(17, 0), Vector2(8, 15), Vector2(-10, 14), Vector2(-17, 4)]


func _draw_meteor(pulse: float) -> void:
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var e := PackedVector2Array()
	var cy := Color(0.55, 0.88, 1.0)
	if _base_y < ground_y - 50.0:
		# Kuyruk: düşüş yönünün tersine sivrilen soğuk ateş
		var d := Vector2(36.0, -58.0)
		var n := d.normalized().orthogonal()
		draw_primitive(PackedVector2Array([n * 16.0, d * 1.25 + n * 2.0, d * 1.25 - n * 2.0, -n * 16.0]),
			PackedColorArray([Color(cy, 0.5), Color(cy, 0.0), Color(cy, 0.0), Color(cy, 0.5)]), e)
		draw_primitive(PackedVector2Array([n * 8.0, d * 0.8, -n * 8.0]),
			PackedColorArray([Color(0.9, 0.98, 1.0, 0.75), Color(1, 1, 1, 0.0), Color(0.9, 0.98, 1.0, 0.75)]), e)
		if _q > 0:
			for i in 4:
				var k := fposmod(_t * 2.5 + i * 0.25, 1.0)
				draw_circle(d * k + n * sin(i * 2.3 + _t * 6.0) * 10.0, 2.2 * (1.0 - k), Color(0.85, 0.96, 1.0, 1.0 - k))
	else:
		# Yere indi: soğuyan taştan yükselen buhar
		for i in 2:
			var k := fposmod(_t * 0.5 + i * 0.5, 1.0)
			FxTex.puff(self, Vector2(sin(_t + i) * 6.0, -18.0 - k * 34.0), 9.0 + k * 10.0, Color(0.85, 0.92, 1.0, 0.22 * (1.0 - k)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var pts := PackedVector2Array(METEOR_PTS)
	FxTex.glow(self, Vector2.ZERO, 26.0, Color(cy, 0.3 + 0.2 * pulse))
	_facets(pts, Vector2(-1, -1), Color(0.18, 0.22, 0.32), 0.35)
	var ol := pts.duplicate()
	ol.append(pts[0])
	draw_polyline(ol, Color(0.05, 0.07, 0.12), 2.5, true)
	draw_polyline(ol, Color(cy, 0.55 + 0.3 * pulse), 1.2, true)
	var c := Color(0.65, 0.95, 1.0, 0.75 + 0.25 * pulse)
	var cr := PackedVector2Array([Vector2(-9, -2), Vector2(2, 3), Vector2(9, -7)])
	draw_polyline(cr, Color(cy, 0.35), 5.0, true)
	draw_polyline(cr, c, 2.2, true)
	draw_line(Vector2(2, 3), Vector2(0, 11), c, 1.6, true)


func _draw_chest(pulse: float) -> void:
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var e := PackedVector2Array()
	var wood := Color(0.5, 0.28, 0.13)
	var gold := Color(1.0, 0.82, 0.3)
	var iron := Color(0.2, 0.17, 0.16)
	# Gövde: üstten aşağı koyulaşan tahta; kapak bombeli ve daha açık
	draw_primitive(PackedVector2Array([Vector2(-22, -6), Vector2(22, -6), Vector2(22, 18), Vector2(-22, 18)]),
		PackedColorArray([wood, wood, wood.darkened(0.5), wood.darkened(0.5)]), e)
	var lid := PackedVector2Array()
	var lidc := PackedColorArray()
	for k in 11:
		var a := PI + PI * k / 10.0
		var p := Vector2(cos(a) * 22.0, -8.0 + sin(a) * 12.0)
		lid.append(p)
		lidc.append(wood.lightened(0.3).lerp(wood.darkened(0.1), clampf((p.y + 20.0) / 12.0, 0.0, 1.0)))
	draw_polygon(lid, lidc)
	# Tahta çizgileri
	for y: float in [2.0, 10.0]:
		draw_line(Vector2(-21, y), Vector2(21, y), Color(0.22, 0.11, 0.05, 0.8), 1.4)
	# Demir kuşaklar, altın köşeler
	for x: float in [-14.0, 14.0]:
		draw_rect(Rect2(x - 2.5, -18.5 + absf(x) * 0.25, 5, 36.5 - absf(x) * 0.25), iron)
		draw_line(Vector2(x - 1.5, -16), Vector2(x - 1.5, 17), Color(0.5, 0.45, 0.42, 0.7), 1.0)
	for q: Vector2 in [Vector2(-22, 18), Vector2(22, 18)]:
		var sx := signf(q.x)
		draw_primitive(PackedVector2Array([q, q + Vector2(-sx * 7, 0), q + Vector2(0, -7)]), PackedColorArray([gold]), e)
	# Kapak aralığından sızan altın ışık
	FxTex.glow(self, Vector2(0, -7), 26.0, Color(1.0, 0.85, 0.4, 0.35 + 0.3 * pulse))
	draw_line(Vector2(-21, -7), Vector2(21, -7), Color(1.0, 0.92, 0.55, 0.7 + 0.3 * pulse), 2.2)
	# Kilit
	draw_rect(Rect2(-5.5, -11, 11, 11), gold)
	draw_rect(Rect2(-5.5, -11, 11, 3), gold.lightened(0.35))
	draw_circle(Vector2(0, -6), 1.8, Color(0.15, 0.08, 0.03))
	draw_line(Vector2(0, -6), Vector2(0, -3), Color(0.15, 0.08, 0.03), 1.5)
	# Kontur
	var ol := lid.duplicate()
	ol.append(Vector2(22, 18))
	ol.append(Vector2(-22, 18))
	ol.append(lid[0])
	draw_polyline(ol, INK, 2.2, true)
	draw_set_transform(Vector2(0, -8).rotated(-rotation), -rotation, Vector2(1.0, 0.55))
	draw_arc(Vector2.ZERO, 19.5, PI * 1.1, PI * 1.45, 8, Color(1, 1, 1, 0.4), 2.0, true)
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var q2 := Color(1.0, 0.95, 0.6, 0.6 + 0.4 * pulse)
	FxTex.glow(self, Vector2(1, -32), 14.0, Color(1.0, 0.9, 0.4, 0.4 * pulse + 0.2))
	draw_string(ThemeDB.fallback_font, Vector2(-6, -24), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, q2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_gift(pulse: float) -> void:
	# Hediye kutusu: dönmeyen kırmızı kutu (ön yüz + yan yüz + kapak), altın kurdele ve fiyonk
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var e := PackedVector2Array()
	var red := Color(0.86, 0.13, 0.16)
	var gold := Color(1.0, 0.84, 0.3)
	draw_primitive(PackedVector2Array([Vector2(-18, -11), Vector2(14, -11), Vector2(14, 16), Vector2(-18, 16)]),
		PackedColorArray([red, red, red.darkened(0.45), red.darkened(0.45)]), e)
	draw_primitive(PackedVector2Array([Vector2(14, -11), Vector2(20, -15), Vector2(20, 12), Vector2(14, 16)]),
		PackedColorArray([red.darkened(0.35), red.darkened(0.4), red.darkened(0.65), red.darkened(0.6)]), e)
	draw_primitive(PackedVector2Array([Vector2(-21, -18), Vector2(16, -18), Vector2(16, -10), Vector2(-21, -10)]),
		PackedColorArray([red.lightened(0.15), red.lightened(0.15), red.darkened(0.1), red.darkened(0.1)]), e)
	draw_primitive(PackedVector2Array([Vector2(-21, -18), Vector2(-15, -22), Vector2(22, -22), Vector2(16, -18)]),
		PackedColorArray([red.lightened(0.3)]), e)
	draw_primitive(PackedVector2Array([Vector2(16, -18), Vector2(22, -22), Vector2(22, -14), Vector2(16, -10)]),
		PackedColorArray([red.darkened(0.3)]), e)
	# Kurdele
	draw_rect(Rect2(-5, -18, 8, 34), gold)
	draw_rect(Rect2(-5, -18, 2.5, 34), gold.lightened(0.4))
	draw_primitive(PackedVector2Array([Vector2(-5, -18), Vector2(1, -22), Vector2(9, -22), Vector2(3, -18)]), PackedColorArray([gold.lightened(0.2)]), e)
	draw_rect(Rect2(14, -3, 6, 6), gold.darkened(0.25))
	# Fiyonk: iki eğik ilmek ve düğüm
	for s: float in [-1.0, 1.0]:
		draw_set_transform(Vector2(2.0 + s * 8.0, -29.0).rotated(-rotation), -rotation - s * 0.45, Vector2(1.0, 0.68))
		draw_circle(Vector2.ZERO, 9.0, INK)
		draw_circle(Vector2.ZERO, 7.8, gold.darkened(0.1))
		draw_circle(Vector2(s * 1.0, 0.8), 3.8, gold.darkened(0.55))
		draw_arc(Vector2.ZERO, 6.4, PI * 1.1, PI * 1.7, 6, Color(1, 1, 0.9, 0.8), 1.6, true)
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	draw_circle(Vector2(2, -25), 4.8, INK)
	draw_circle(Vector2(2, -25), 3.8, gold)
	draw_circle(Vector2(1, -26), 1.4, gold.lightened(0.5))
	# Kontur ve parıltı
	draw_polyline(PackedVector2Array([Vector2(-18, -10), Vector2(-18, 16), Vector2(14, 16), Vector2(20, 12), Vector2(20, -15)]), INK, 1.8, true)
	draw_polyline(PackedVector2Array([Vector2(-21, -10), Vector2(-21, -18), Vector2(-15, -22), Vector2(22, -22), Vector2(22, -14)]), INK, 1.8, true)
	for k in 3:
		var f := 0.5 + 0.5 * sin(_t * 5.0 + k * 2.1)
		draw_circle(Vector2(-12 + k * 9, 4 + (k % 2) * 6), 1.3 + f, Color(1, 1, 1, 0.35 + 0.4 * f * pulse))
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
	# Alev tarafı sıcak kenar ışığı, altta ortam gölgesi
	var la := _light_dir().angle()
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 17.0 / 19.0))
	draw_arc(Vector2.ZERO, 17.6, la - 0.75, la + 0.75, 12, Color(RIM, 0.8), 2.2, true)
	draw_arc(Vector2.ZERO, 17.0, la + PI - 0.9, la + PI + 0.9, 12, Color(0.1, 0.04, 0.02, 0.45), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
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
	draw_line(Vector2(-23, -9.5), Vector2(-5, -8.5), Color(RIM, 0.6), 1.4, true)
	if _q > 0:
		# Dışarı taşan tek tük saplar
		draw_line(Vector2(6, -6), Vector2(20, -14), Color(0.95, 0.8, 0.4, 0.9), 1.4, true)
		draw_line(Vector2(-8, 9), Vector2(-21, 15), Color(0.85, 0.65, 0.3, 0.9), 1.4, true)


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
	draw_polyline(PackedVector2Array([pts[6], pts[0], pts[1]]), Color(RIM, 0.55), 1.4, true)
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
