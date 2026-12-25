extends Node2D
## Katmanlı arka plan: gökyüzü (degrade, yıldız, ay/güneş, gök olayları), bulutlar,
## beş kat parallax siluet (uzaktan yakına: sis ve hava perspektifi azalır), aralarında
## kıpırdayan sis, zemin şeridi ve ortam parçacıkları. Mesafe ilerledikçe dünya değişir.
##
## Performans: siluet katmanları ve zemin, dünya başına bir kez çizilip önbellekte kalan
## alt düğümlerdir (StaticLayer); her karede yalnızca konumları kayar. Her kare yeniden
## çizilenler yalnızca gökyüzü, sis, ışık ve parçacıklardır. Düşük grafik kalitesinde
## bir katman, bulutlar ve sis topakları azalır.

const FxTex := preload("res://scripts/fx_tex.gd")
const SkyFx := preload("res://scripts/sky_fx.gd")
const ForegroundScript := preload("res://scripts/foreground.gd")

const TILE := 1440.0
const STEP := 16.0
const THEME_LENGTH := 300.0   # her tema kaç metre sürer
const NL := 5
## Katman başına: kayma hızı, zeminden yükseklik, sise karışma (hava perspektifi)
const PARALLAX := [0.04, 0.1, 0.2, 0.38, 0.7]
const BASE := [420.0, 300.0, 185.0, 80.0, 6.0]
const HAZE := [0.72, 0.54, 0.36, 0.18, 0.05]
const RIM_A := [0.12, 0.16, 0.2, 0.24, 0.2]
const SHADE := [0.10, 0.14, 0.18, 0.2, 0.14]
const FOG_MUL := [0.9, 1.0, 1.0, 0.8]

const THEMES := [
	{
		"name": "Orman",
		"sky_top": Color(0.012, 0.03, 0.08), "sky_mid": Color(0.04, 0.1, 0.18), "sky_bot": Color(0.13, 0.24, 0.3),
		"haze": Color(0.13, 0.23, 0.29), "deep": Color(0.008, 0.022, 0.03), "rim": Color(0.62, 0.8, 0.95),
		"glow": Color(0.45, 0.65, 0.8), "light_dir": 1.0,
		"layers": [Color(0.1, 0.18, 0.24), Color(0.04, 0.09, 0.12), Color(0.012, 0.032, 0.04)],
		"fog": Color(0.45, 0.6, 0.72, 0.07), "ground": Color(0.025, 0.045, 0.045),
		"moon": Color(0.85, 0.93, 1.0), "stars": 1.0, "shape": "pine", "ambient": "firefly",
		"hazards": [0.4, 0.35, 0.25], "decay": 1.0, "dark": 0.0, "freq": 1.0,
	},
	{
		"name": "Bozkır",
		"sky_top": Color(0.06, 0.035, 0.14), "sky_mid": Color(0.27, 0.1, 0.22), "sky_bot": Color(0.72, 0.34, 0.2),
		"haze": Color(0.56, 0.26, 0.22), "deep": Color(0.045, 0.018, 0.035), "rim": Color(1.0, 0.6, 0.34),
		"glow": Color(1.0, 0.52, 0.22), "light_dir": -1.0,
		"layers": [Color(0.36, 0.15, 0.21), Color(0.15, 0.058, 0.1), Color(0.048, 0.02, 0.04)],
		"fog": Color(0.85, 0.48, 0.34, 0.05), "ground": Color(0.06, 0.025, 0.035),
		"moon": Color(1.0, 0.72, 0.5), "stars": 0.55, "shape": "hills", "ambient": "dust",
		"hazards": [0.25, 0.55, 0.2], "decay": 1.0, "dark": 0.0, "freq": 1.0,
	},
	{
		"name": "Çöl",
		"sky_top": Color(0.04, 0.035, 0.15), "sky_mid": Color(0.26, 0.13, 0.3), "sky_bot": Color(0.7, 0.42, 0.3),
		"haze": Color(0.55, 0.32, 0.3), "deep": Color(0.085, 0.035, 0.05), "rim": Color(1.0, 0.8, 0.56),
		"glow": Color(1.0, 0.8, 0.55), "light_dir": -1.0,
		"layers": [Color(0.5, 0.26, 0.26), Color(0.23, 0.1, 0.12), Color(0.085, 0.036, 0.05)],
		"fog": Color(0.95, 0.7, 0.5, 0.035), "ground": Color(0.1, 0.05, 0.05),
		"moon": Color(1.0, 0.88, 0.7), "stars": 1.0, "shape": "dunes", "ambient": "dust",
		"hazards": [0.05, 0.7, 0.25], "decay": 1.0, "dark": -0.05, "freq": 0.9,
	},
	{
		"name": "Bataklık",
		"sky_top": Color(0.008, 0.035, 0.03), "sky_mid": Color(0.035, 0.12, 0.1), "sky_bot": Color(0.17, 0.3, 0.22),
		"haze": Color(0.16, 0.28, 0.22), "deep": Color(0.008, 0.026, 0.02), "rim": Color(0.62, 0.92, 0.7),
		"glow": Color(0.6, 0.95, 0.7), "light_dir": 1.0,
		"layers": [Color(0.12, 0.23, 0.17), Color(0.042, 0.1, 0.07), Color(0.012, 0.036, 0.026)],
		"fog": Color(0.42, 0.62, 0.5, 0.075), "ground": Color(0.015, 0.04, 0.035),
		"moon": Color(0.82, 0.98, 0.8), "stars": 0.5, "shape": "swamp", "ambient": "firefly",
		"hazards": [0.6, 0.1, 0.3], "decay": 1.0, "dark": 0.2, "freq": 1.0,
	},
	{
		"name": "Karlı Dağ",
		"sky_top": Color(0.015, 0.03, 0.11), "sky_mid": Color(0.07, 0.12, 0.28), "sky_bot": Color(0.24, 0.32, 0.5),
		"haze": Color(0.2, 0.27, 0.43), "deep": Color(0.025, 0.04, 0.085), "rim": Color(0.85, 0.93, 1.0),
		"glow": Color(0.5, 0.9, 0.8), "light_dir": 1.0,
		"layers": [Color(0.35, 0.44, 0.6), Color(0.14, 0.2, 0.31), Color(0.048, 0.072, 0.136)],
		"fog": Color(0.75, 0.85, 1.0, 0.06), "ground": Color(0.07, 0.09, 0.14),
		"moon": Color(0.92, 0.96, 1.0), "stars": 1.0, "shape": "mountains", "ambient": "snow",
		"hazards": [0.1, 0.3, 0.6], "decay": 1.0, "dark": 0.05, "freq": 1.0,
	},
	{
		"name": "Harabe",
		"sky_top": Color(0.035, 0.012, 0.05), "sky_mid": Color(0.16, 0.04, 0.085), "sky_bot": Color(0.42, 0.14, 0.11),
		"haze": Color(0.3, 0.1, 0.1), "deep": Color(0.035, 0.012, 0.022), "rim": Color(1.0, 0.56, 0.36),
		"glow": Color(1.0, 0.45, 0.25), "light_dir": 1.0,
		"layers": [Color(0.33, 0.11, 0.15), Color(0.13, 0.045, 0.07), Color(0.044, 0.016, 0.028)],
		"fog": Color(0.85, 0.4, 0.25, 0.05), "ground": Color(0.055, 0.025, 0.03),
		"moon": Color(1.0, 0.6, 0.42), "stars": 0.4, "shape": "ruins", "ambient": "embers",
		"hazards": [0.34, 0.33, 0.33], "decay": 1.0, "dark": 0.1, "freq": 0.8,
	},
	{
		# Son bölüm: ilk ateşin doğduğu yer. En zor kısım.
		"name": "Güneş Ocağı",
		"sky_top": Color(0.035, 0.0, 0.012), "sky_mid": Color(0.16, 0.025, 0.035), "sky_bot": Color(0.42, 0.12, 0.05),
		"haze": Color(0.3, 0.08, 0.045), "deep": Color(0.04, 0.007, 0.007), "rim": Color(1.0, 0.45, 0.16),
		"glow": Color(1.0, 0.38, 0.1), "light_dir": 0.0,
		"layers": [Color(0.26, 0.06, 0.05), Color(0.17, 0.036, 0.029), Color(0.052, 0.0096, 0.0096)],
		"fog": Color(1.0, 0.35, 0.12, 0.06), "ground": Color(0.06, 0.014, 0.012),
		"moon": Color(1.0, 0.42, 0.22), "stars": 0.15, "shape": "ashland", "ambient": "embers",
		"hazards": [0.3, 0.3, 0.4], "decay": 1.05, "dark": 0.22, "freq": 0.55,
	},
]
const FINAL_THEME := 6

var view := Vector2(720, 1280)
var ground_y := 1170.0
var light_pos := Vector2.ZERO
var light_heat := 1.0

var theme_index := 0
var menu_moon := false   # 2.03: ana menü açık: ay başlığın üstüne kayar (SkyFx.moon_pos)
var menu_moon_at := Vector2.ZERO   # menüdeki ay konumu (main başlığa göre verir)
var _prev_index := 0
var _blend := 1.0
var _scroll := 0.0
var _t := 0.0
var _layers := []          # [tema][katman] -> {"h": PackedFloat32Array, "props": Array}
var _ground := []          # [tema] -> zemin süsleri
var _clouds := []          # [tema] -> bulut listesi
var _stars := []
var _ambient := []
var _quality := 2
var _built_gy := -1.0
var _q_check := 0.0

# önbellekli alt düğümler
var _cloud_nodes := []     # [tema]
var _layer_nodes := []     # [katman][tema]
var _ground_nodes := []    # [tema]
var _atmo_nodes := []      # [katman] (her kare)
var _reflect: Node2D       # bataklık suyundaki yansıma
var _front: Node2D         # ışık, su parıltısı, parçacıklar (her kare)

## Tema değişince main.gd'ye haber verir (ekranda isim gösterilir)
signal theme_changed(theme_name: String)


## Bir kez çizilip önbellekte kalan katman: kaydırma yalnızca position ile yapılır
class StaticLayer extends Node2D:
	var bd: Node2D
	var ti := 0
	var li := 0          # 0..4 siluet, -1 bulut, -2 zemin
	func _draw() -> void:
		bd._paint_static(self, ti, li)


## Her kare yeniden çizilen ince katman (sis, ışık, parçacık)
class AnimLayer extends Node2D:
	var bd: Node2D
	var li := 0
	func _draw() -> void:
		bd._paint_anim(self, li)


## Tek çizim çağrısında toplanan üçgenler (bkz. tris2d.gd)
const Tris := preload("res://scripts/tris2d.gd")


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7151
	for ti in THEMES.size():
		var per := []
		for li in NL:
			per.append(_gen_layer(rng, ti, li))
		_layers.append(per)
		_ground.append(_gen_ground(rng, ti))
		_clouds.append(_gen_clouds(rng, ti))
	for i in 110:
		_stars.append(Vector4(rng.randf() * TILE, pow(rng.randf(), 1.4) * 0.6, rng.randf() * TAU, rng.randf()))
	for i in 46:
		_ambient.append({"p": Vector2(randf() * 720.0, randf() * 1280.0), "v": Vector2.ZERO, "ph": randf() * TAU, "z": randf()})
	# Düğümler: bulutlar, (katman + sis) x5, zemin, yansıma, ön ışık/parçacık
	for ti in THEMES.size():
		_cloud_nodes.append(_mk_static(ti, -1))
	for li in NL:
		var row := []
		for ti in THEMES.size():
			row.append(_mk_static(ti, li))
		_layer_nodes.append(row)
		var an := AnimLayer.new()
		an.bd = self
		an.li = li
		add_child(an)
		_atmo_nodes.append(an)
	for ti in THEMES.size():
		_ground_nodes.append(_mk_static(ti, -2))
	_reflect = _mk_static(3, 3)
	_reflect.scale = Vector2(1, -1)
	_front = AnimLayer.new()
	_front.bd = self
	_front.li = 9
	add_child(_front)
	_sync_nodes()


func _mk_static(ti: int, li: int) -> Node2D:
	var n := StaticLayer.new()
	n.bd = self
	n.ti = ti
	n.li = li
	n.visible = false
	add_child(n)
	return n


func reset() -> void:
	theme_index = 0
	_prev_index = 0
	_blend = 1.0


func current_name() -> String:
	return THEMES[theme_index]["name"]


func current() -> Dictionary:
	return THEMES[theme_index]


func scroll(dx: float) -> void:
	_scroll += dx


func update_meters(m: float) -> void:
	# Son biyomdan (Güneş Ocağı) sonra dünya artık değişmez
	var idx := mini(int(m / THEME_LENGTH), THEMES.size() - 1)
	if idx != theme_index:
		_prev_index = theme_index
		theme_index = idx
		_blend = 0.0
		theme_changed.emit(current_name())
		if idx + 1 < THEMES.size():
			prewarm(idx + 1)


func _process(delta: float) -> void:
	_t += delta
	SkyFx.moon_menu = menu_moon_at
	# açılışta kaymadan yerinde başlar, sonra yumuşak geçiş
	SkyFx.moon_k = (1.0 if menu_moon else 0.0) if _t < 0.5 else move_toward(SkyFx.moon_k, 1.0 if menu_moon else 0.0, delta * 1.25)
	_blend = minf(1.0, _blend + delta / 2.5)
	_q_check -= delta
	if _q_check <= 0.0:
		_q_check = 1.0
		_quality = FxTex.quality(self)
	if not is_equal_approx(_built_gy, ground_y):
		_built_gy = ground_y
		for n: Node2D in _cloud_nodes + _ground_nodes + [_reflect]:
			n.queue_redraw()
		for row: Array in _layer_nodes:
			for n: Node2D in row:
				n.queue_redraw()
	_update_ambient(delta)
	_sync_nodes()
	ForegroundScript.world = theme_index
	queue_redraw()
	for n: Node2D in _atmo_nodes:
		n.queue_redraw()
	_front.queue_redraw()


## Görünürlük, saydamlık (dünya geçişi) ve kaydırma.
## Bir kez çizilmiş önbellek katmanı gizlenmez, saydamlığı 0 yapılır (çizim motoru atlar):
## gizlenip yeniden görünen düğüm baştan çizildiği için her dünya değişiminde / bölüm başında
## ~20 ms'lik takılma oluyordu. Hiç çizilmemiş katman gizli kalır (bellek boşa gitmez).
func _show(n: Node2D, on: bool, a: float) -> void:
	if on:
		n.visible = true
		n.modulate.a = a
		n.set_meta("drawn", true)
	elif n.has_meta("drawn"):
		n.modulate.a = 0.0
	else:
		n.visible = false


func _sync_nodes() -> void:
	_prewarm_step()
	for ti in THEMES.size():
		var w := 0.0
		if ti == theme_index:
			w += _blend
		if ti == _prev_index and _blend < 1.0:
			w += 1.0 - _blend
		w = minf(w, 1.0)
		var on := w > 0.003
		var cn: Node2D = _cloud_nodes[ti]
		_show(cn, on and _quality > 0 and not (_clouds[ti] as Array).is_empty(), w)
		cn.position.x = -fposmod(_scroll * 0.02 + _t * 5.0, TILE)
		for li in NL:
			var n: Node2D = _layer_nodes[li][ti]
			_show(n, on and not (_quality == 0 and li == 1), w)
			n.position.x = -fposmod(_scroll * float(PARALLAX[li]), TILE)
		var gn: Node2D = _ground_nodes[ti]
		_show(gn, on, w)
		gn.position.x = -fposmod(_scroll, TILE)
		if ti == 3:
			_show(_reflect, on, 0.3 * w)
			_reflect.modulate = Color(0.75, 1.0, 0.85, _reflect.modulate.a)
			_reflect.position = Vector2(-fposmod(_scroll * float(PARALLAX[3]), TILE), ground_y * 2.0 + 8.0)


## Sıradaki dünyanın önbellek katmanlarını önceden, karede bir katman olmak üzere görünmez
## çizer (menüdeyken): bölüm başladığında ilk çizim takılması olmaz.
var _warm: Array = []


func prewarm(ti: int) -> void:
	ti = clampi(ti, 0, THEMES.size() - 1)
	var list: Array = [_cloud_nodes[ti], _ground_nodes[ti]]
	for li in NL:
		list.append(_layer_nodes[li][ti])
	if ti == 3:
		list.append(_reflect)
	for n: Node2D in list:
		if not n.has_meta("drawn") and not _warm.has(n):
			_warm.append(n)


func _prewarm_step() -> void:
	if _warm.is_empty():
		return
	var n: Node2D = _warm.pop_front()
	if n.has_meta("drawn") or (n in _cloud_nodes and _quality == 0):
		return
	n.set_meta("drawn", true)
	n.modulate.a = 0.0
	n.visible = true


# ------------------------------------------------------------ üretim

func _periodic(rng: RandomNumberGenerator, amp: float, waves: Array) -> PackedFloat32Array:
	# waves: [[frekans, ağırlık], ...]; frekanslar tam sayı -> kusursuz tekrar
	var n := int(TILE / STEP)
	var h := PackedFloat32Array()
	h.resize(n + 1)
	var ph := []
	for w: Array in waves:
		ph.append(rng.randf() * TAU)
	for i in n + 1:
		var a := TAU * i / n
		var v := 0.0
		for k in waves.size():
			v += float(waves[k][1]) * sin(a * float(waves[k][0]) + float(ph[k]))
		h[i] = amp * (0.5 + 0.5 * v)
	return h


func _peaks(rng: RandomNumberGenerator, h: PackedFloat32Array, count: int, hmin: float, hmax: float, slope: float, jag: float) -> Array:
	var pk := []
	for p in count:
		pk.append(Vector2(rng.randf() * TILE, rng.randf_range(hmin, hmax)))
	var n := h.size() - 1
	var jit := PackedFloat32Array()
	jit.resize(n + 1)
	for i in n:
		jit[i] = rng.randf_range(-1.0, 1.0) * jag
	jit[n] = jit[0]
	for i in n + 1:
		var x := i * STEP
		for v: Vector2 in pk:
			var d := absf(x - v.x)
			d = minf(d, TILE - d)
			h[i] = maxf(h[i], v.y - d * slope + jit[i] * minf(1.0, d / 30.0))
	return pk


func _gen_layer(rng: RandomNumberGenerator, ti: int, li: int) -> Dictionary:
	var shape: String = THEMES[ti]["shape"]
	var props := []
	var h: PackedFloat32Array
	var extra := {}
	match shape:
		"pine":
			var amp: float = [170.0, 95.0, 60.0, 40.0, 26.0][li]
			h = _periodic(rng, amp, [[2, 0.55], [5, 0.3], [11, 0.15]])
			if li == 0:
				_peaks(rng, h, 4, 150.0, 230.0, 0.55, 6.0)
				# sırtı kaplayan minik çam dokusu
				for i in 220:
					props.append({"type": "pine", "x": rng.randf() * TILE, "h": rng.randf_range(10.0, 20.0), "flat": true})
			else:
				var cnt: int = [0, 70, 40, 18, 7][li]
				var hr: Vector2 = [Vector2.ZERO, Vector2(40, 80), Vector2(80, 150), Vector2(150, 250), Vector2(60, 110)][li]
				for p in cnt:
					props.append({"type": "pine", "x": rng.randf() * TILE, "h": rng.randf_range(hr.x, hr.y)})
				if li == 4:
					for p in 9:
						props.append({"type": "bush", "x": rng.randf() * TILE, "s": rng.randf_range(0.7, 1.3)})
				if li == 3:
					for p in 5:
						props.append({"type": "bush", "x": rng.randf() * TILE, "s": rng.randf_range(0.9, 1.5)})
		"hills":
			var amp: float = [80.0, 85.0, 70.0, 50.0, 22.0][li]
			h = _periodic(rng, amp, [[1, 0.5], [3, 0.35], [7, 0.15]])
			if li >= 1:
				for p in [2, 3, 3, 0][li - 1]:
					props.append({"type": "tree", "x": rng.randf() * TILE, "s": [0.35, 0.65, 1.05, 1.0][li - 1] * rng.randf_range(0.8, 1.2)})
			if li == 2 or li == 3:
				for p in [3, 2][li - 2]:
					props.append({"type": "stone", "x": rng.randf() * TILE, "s": [0.6, 1.0][li - 2] * rng.randf_range(0.8, 1.3)})
			if li >= 2:
				for p in [16, 28, 46][li - 2]:
					props.append({"type": "grass", "x": rng.randf() * TILE, "s": [0.6, 1.0, 1.6][li - 2] * rng.randf_range(0.7, 1.3)})
		"dunes":
			if li == 0:
				h = _periodic(rng, 40.0, [[2, 0.6], [6, 0.4]])
				# masa dağları: düz tepe, dik yamaç
				for m in 4:
					var cx := rng.randf() * TILE
					var w := rng.randf_range(90.0, 220.0)
					var ht := rng.randf_range(120.0, 200.0)
					for i in h.size():
						var d := absf(i * STEP - cx)
						d = minf(d, TILE - d)
						var e := clampf((d - w * 0.5) / 60.0, 0.0, 1.0)
						h[i] = maxf(h[i], ht * (1.0 - e * e * (3.0 - 2.0 * e)) - (8.0 if i % 3 == 0 and e == 0.0 else 0.0))
				h[h.size() - 1] = h[0]
			else:
				var amp: float = [0.0, 120.0, 90.0, 60.0, 18.0][li]
				h = _dunes(rng, amp, [0, 4, 5, 6, 9][li])
				extra["crest"] = true
			if li >= 2:
				for p in [2, 4, 3][li - 2]:
					props.append({"type": "cactus", "x": rng.randf() * TILE, "s": [0.5, 0.9, 0.9][li - 2] * rng.randf_range(0.8, 1.25)})
				for p in [2, 4, 7][li - 2]:
					props.append({"type": "shrub", "x": rng.randf() * TILE, "s": [0.6, 1.0, 1.3][li - 2] * rng.randf_range(0.7, 1.2)})
			if li == 3 or li == 4:
				for p in 3:
					props.append({"type": "stone", "x": rng.randf() * TILE, "s": rng.randf_range(0.5, 0.9)})
			if li == 1:
				props.append({"type": "rockarch", "x": rng.randf() * TILE, "s": 1.0})
		"swamp":
			var amp: float = [26.0, 22.0, 18.0, 14.0, 12.0][li]
			h = _periodic(rng, amp, [[3, 0.6], [8, 0.4]])
			if li <= 1:
				# yuvarlak taçlı ağaç sırası (puslu)
				for p in [26, 18][li]:
					props.append({"type": "canopy", "x": rng.randf() * TILE, "s": [0.7, 1.0][li] * rng.randf_range(0.8, 1.3)})
			if li >= 1 and li <= 3:
				for p in [5, 5, 3][li - 1]:
					props.append({"type": "swamptree", "x": rng.randf() * TILE, "s": [0.55, 0.95, 1.45][li - 1] * rng.randf_range(0.85, 1.15), "seed": rng.randi()})
			if li >= 2:
				for p in [8, 14, 26][li - 2]:
					props.append({"type": "reed", "x": rng.randf() * TILE, "s": [0.6, 1.0, 1.5][li - 2] * rng.randf_range(0.7, 1.3), "seed": rng.randi()})
			if li == 3:
				for p in 6:
					props.append({"type": "knee", "x": rng.randf() * TILE, "s": rng.randf_range(0.7, 1.2)})
		"mountains":
			if li <= 1:
				h = _periodic(rng, [140.0, 90.0][li], [[2, 0.6], [5, 0.4]])
				var pk := _peaks(rng, h, [6, 7][li], [260.0, 160.0][li], [400.0, 250.0][li], [0.95, 1.05][li], [7.0, 6.0][li])
				extra["snow"] = pk
			else:
				var amp: float = [0.0, 0.0, 70.0, 46.0, 24.0][li]
				h = _periodic(rng, amp, [[2, 0.5], [5, 0.35], [12, 0.15]])
				var cnt: int = [0, 0, 46, 20, 6][li]
				var hr: Vector2 = [Vector2.ZERO, Vector2.ZERO, Vector2(50, 110), Vector2(120, 220), Vector2(60, 100)][li]
				for p in cnt:
					props.append({"type": "pine", "x": rng.randf() * TILE, "h": rng.randf_range(hr.x, hr.y), "snow": true})
				if li >= 3:
					for p in 4:
						props.append({"type": "snowrock", "x": rng.randf() * TILE, "s": rng.randf_range(0.7, 1.3) * (1.0 if li == 3 else 1.4)})
		"ruins":
			var amp: float = [30.0, 60.0, 40.0, 30.0, 14.0][li]
			h = _periodic(rng, amp, [[2, 0.6], [6, 0.4]])
			if li == 0:
				var x := 0.0
				while x < TILE - 60.0:
					props.append({"type": "tower", "x": x + rng.randf() * 30.0, "w": rng.randf_range(30.0, 70.0), "h": rng.randf_range(80.0, 230.0), "kind": rng.randi() % 3, "broken": rng.randf() < 0.45})
					x += rng.randf_range(70.0, 160.0)
			elif li == 1:
				props.append({"type": "aqueduct", "x": rng.randf() * 400.0, "n": 6, "r": 34.0, "h": 120.0})
				props.append({"type": "aqueduct", "x": 800.0 + rng.randf() * 200.0, "n": 3, "r": 34.0, "h": 120.0})
			elif li <= 3:
				for p in [6, 4][li - 2]:
					var w := rng.randf_range(26.0, 40.0) * (1.0 + (li - 2) * 0.4)
					props.append({"type": "column", "x": rng.randf() * TILE, "w": w,
						"h": rng.randf_range(110.0, 220.0) * (1.0 + (li - 2) * 0.3), "broken": rng.randf() < 0.6, "seed": rng.randi()})
				props.append({"type": "arch", "x": rng.randf() * TILE, "r": [70.0, 95.0][li - 2]})
				for p in [2, 3][li - 2]:
					props.append({"type": "drum", "x": rng.randf() * TILE, "s": [0.8, 1.2][li - 2], "rot": rng.randf_range(-0.3, 0.3)})
			else:
				for p in 10:
					props.append({"type": "rubble", "x": rng.randf() * TILE, "s": rng.randf_range(0.6, 1.3), "seed": rng.randi()})
				for p in 14:
					props.append({"type": "grass", "x": rng.randf() * TILE, "s": rng.randf_range(0.8, 1.3)})
		"ashland":
			if li == 0:
				h = _periodic(rng, 90.0, [[2, 0.6], [7, 0.4]])
				_peaks(rng, h, 6, 160.0, 270.0, 1.3, 10.0)
			elif li == 1:
				h = _periodic(rng, 50.0, [[3, 0.6], [9, 0.4]])
				# bazalt sütun kümeleri
				for p in 5:
					props.append({"type": "basalt", "x": rng.randf() * TILE, "n": rng.randi_range(4, 8), "h": rng.randf_range(70.0, 150.0), "seed": rng.randi()})
			else:
				var amp: float = [0.0, 0.0, 70.0, 46.0, 22.0][li]
				h = _periodic(rng, amp * 0.5, [[3, 0.6], [8, 0.4]])
				_peaks(rng, h, [0, 0, 7, 6, 0][li], amp * 0.8, amp * 1.6, 1.1, 5.0)
				for p in [0, 0, 3, 3, 0][li]:
					props.append({"type": "deadtree", "x": rng.randf() * TILE, "s": [0, 0, 0.7, 1.1, 0][li] * rng.randf_range(0.8, 1.2)})
				for p in [0, 0, 3, 2, 0][li]:
					props.append({"type": "spire", "x": rng.randf() * TILE, "s": [0, 0, 0.8, 1.2, 0.8][li] * rng.randf_range(0.7, 1.3)})
			extra["lava"] = li >= 1
	h[h.size() - 1] = h[0]
	var d := {"h": h, "props": props}
	d.merge(extra)
	return d


## Kum tepeleri: rüzgâr yönü yumuşak, kayma yüzü dik (keskin sırt)
func _dunes(rng: RandomNumberGenerator, amp: float, count: int) -> PackedFloat32Array:
	var n := int(TILE / STEP)
	var h := PackedFloat32Array()
	h.resize(n + 1)
	var cr := []
	var seg := TILE / count
	for c in count:
		cr.append(Vector2(c * seg + rng.randf_range(-0.2, 0.2) * seg, amp * rng.randf_range(0.6, 1.0)))
	for i in n + 1:
		var px := i * STEP
		var best := 0.0
		for k in count:
			var c: Vector2 = cr[k]
			var dx := px - c.x
			dx = fposmod(dx + TILE * 0.5, TILE) - TILE * 0.5
			var v := 0.0
			if dx <= 0.0:
				var f := clampf(1.0 + dx / (seg * 0.95), 0.0, 1.0)   # rüzgâr yamacı: uzun
				v = c.y * f * f * (3.0 - 2.0 * f)
			else:
				var f := clampf(1.0 - dx / (seg * 0.32), 0.0, 1.0)   # kayma yüzü: kısa
				v = c.y * sqrt(f)
			best = maxf(best, v)
		h[i] = best + amp * 0.12
	return h


func _gen_clouds(rng: RandomNumberGenerator, ti: int) -> Array:
	var shape: String = THEMES[ti]["shape"]
	var out := []
	var cnt: int = {"pine": 4, "hills": 6, "dunes": 0, "swamp": 4, "mountains": 4, "ruins": 7, "ashland": 6}[shape]
	for c in cnt:
		var w := rng.randf_range(200.0, 420.0)
		out.append({"x": rng.randf() * TILE, "y": rng.randf_range(0.08, 0.42), "w": w, "h": w * rng.randf_range(0.12, 0.22), "puffs": rng.randi_range(4, 7), "seed": rng.randi()})
	return out


func _gen_ground(rng: RandomNumberGenerator, ti: int) -> Array:
	var out := []
	for i in 46:
		out.append(Vector4(rng.randf() * TILE, rng.randf(), rng.randf(), rng.randf()))
	return out


# ------------------------------------------------------------ renkler

func _col(key: String) -> Color:
	var a: Color = THEMES[_prev_index][key]
	var b: Color = THEMES[theme_index][key]
	return a.lerp(b, _blend)


## Bu dünyanın şu anki ağırlığı (geçiş sırasında 0..1)
func _theme_w(theme_name: String) -> float:
	var w := 0.0
	if THEMES[theme_index]["name"] == theme_name:
		w += _blend
	if THEMES[_prev_index]["name"] == theme_name and _blend < 1.0:
		w += 1.0 - _blend
	return minf(w, 1.0)


func _layer_col(ti: int, li: int) -> Color:
	var th: Dictionary = THEMES[ti]
	var deep: Color = th["deep"]
	return deep.lerp(th["haze"], HAZE[li])


# ------------------------------------------------------------ gökyüzü (her kare)

func _draw() -> void:
	var top := _col("sky_top")
	var mid := _col("sky_mid")
	var bot := _col("sky_bot")
	var haze := _col("haze")
	var y1 := ground_y * 0.42
	var y2 := ground_y * 0.68
	var w := view.x
	draw_polygon(PackedVector2Array([Vector2(0, -60), Vector2(w, -60), Vector2(w, y1), Vector2(0, y1)]), PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(0, y1), Vector2(w, y1), Vector2(w, y2), Vector2(0, y2)]), PackedColorArray([mid, mid, bot, bot]))
	draw_polygon(PackedVector2Array([Vector2(0, y2), Vector2(w, y2), Vector2(w, ground_y + 60.0), Vector2(0, ground_y + 60.0)]), PackedColorArray([bot, bot, haze, haze]))

	# Yıldızlar: ufka doğru söner, birkaçı parlak ve ışıltılı
	var star_a := lerpf(float(THEMES[_prev_index]["stars"]), float(THEMES[theme_index]["stars"]), _blend)
	if star_a > 0.02:
		for s: Vector4 in _stars:
			var x := fposmod(s.x - _scroll * 0.015, TILE)
			if x > w:
				continue
			var y := s.y * ground_y
			var fade := 1.0 - s.y / 0.62
			var tw := 0.5 + 0.5 * sin(_t * (1.2 + s.w * 1.6) + s.z * 3.0) if _quality > 0 else 0.7
			var a := star_a * fade * (0.18 + tw * 0.5) * (0.5 + s.w * 0.5)
			if s.w > 0.93:
				FxTex.glow(self, Vector2(x, y), 9.0, Color(0.9, 0.95, 1.0, a * 0.5))
				draw_rect(Rect2(x - 1.0, y - 1.0, 2.5, 2.5), Color(1, 1, 1, minf(1.0, a * 1.6)))
			else:
				var r := 1.0 + s.w * 1.2
				draw_rect(Rect2(x, y, r, r), Color(0.92, 0.95, 1.0, a))

	# Ay (Çöl'de ufukta büyük ay, Bozkır'da batan güneş: onları sky_fx çizer)
	var ma := 1.0 - _theme_w("Çöl") - _theme_w("Bozkır")
	if ma > 0.01:
		_draw_moon(SkyFx.moon_pos(Vector2(w, ground_y), ground_y), 40.0 * SkyFx.moon_scale(), _col("moon"), top, ma)

	# Dünyaya özel gök olayları (geçişte eskisi söner, yenisi belirir)
	if _blend < 1.0:
		SkyFx.draw_sky(self, THEMES[_prev_index]["name"], view, ground_y, _t, _scroll, 1.0 - _blend)
	SkyFx.draw_sky(self, THEMES[theme_index]["name"], view, ground_y, _t, _scroll, _blend)


func _draw_moon(mp: Vector2, r: float, moon: Color, sky: Color, a: float) -> void:
	FxTex.glow(self, mp, r * 7.0, Color(moon.r, moon.g, moon.b, 0.16 * a))
	FxTex.glow(self, mp, r * 2.6, Color(moon.r, moon.g, moon.b, 0.28 * a))
	draw_circle(mp, r, Color(moon, 0.96 * a))
	for cr: Vector3 in [Vector3(-13, -9, 8), Vector3(10, 9, 11), Vector3(-5, 17, 5), Vector3(15, -14, 5), Vector3(-18, 8, 4)]:
		draw_circle(mp + Vector2(cr.x, cr.y), cr.z, Color(moon.darkened(0.14), 0.55 * a))
	# gölgeli kenar: yumuşak geçişli hilal gölgesi
	draw_arc(mp + Vector2(4, -2), r - 3.0, -0.5, PI * 0.95, 28, Color(sky.lerp(moon, 0.45), 0.45 * a), 6.0, true)
	draw_arc(mp, r, 0, TAU, 48, Color(1, 1, 1, 0.25 * a), 1.5, true)


# ------------------------------------------------------------ önbellekli katmanlar

func _paint_static(ci: CanvasItem, ti: int, li: int) -> void:
	# Kenar yumuşatmalı çizgi, yay, daire ve çokgenler tek üçgen dizisinde toplanır (çizim çağrısı azalır)
	Tris.pending = Tris.new()
	_paint_static_body(ci, ti, li)
	Tris.flush_pending(ci)
	Tris.pending = null


## Önbellekli katmanlar için yardımcılar: çokgen türü komutlar bekleyen tampona yazılır,
## diğerleri (dikdörtgen, ince çizgi, doku) önce tamponu döküp doğrudan çizilir: sıra aynı kalır.
func _dl(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w := -1.0, aa := false) -> void:
	if aa and w > 0.0 and Tris.pending != null:
		Tris.pending.line(a, b, col, w, true)
		return
	Tris.flush_pending(ci)
	ci.draw_line(a, b, col, w, aa)


func _dpl(ci: CanvasItem, p: PackedVector2Array, col: Color, w := -1.0, aa := false) -> void:
	if w > 0.0 and Tris.pending != null:
		Tris.pending.polyline(p, col, w, aa)
		return
	Tris.flush_pending(ci)
	ci.draw_polyline(p, col, w, aa)


func _darc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w := -1.0, aa := false) -> void:
	if w > 0.0 and Tris.pending != null:
		Tris.pending.arc(c, r, a0, a1, n, col, w, aa)
		return
	Tris.flush_pending(ci)
	ci.draw_arc(c, r, a0, a1, n, col, w, aa)


func _dcirc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if Tris.pending != null:
		Tris.pending.circle(c, r, col)
		return
	ci.draw_circle(c, r, col)


func _dpoly(ci: CanvasItem, p: PackedVector2Array, pc: PackedColorArray) -> void:
	if Tris.pending != null:
		Tris.pending.polygon(p, pc)
		return
	ci.draw_polygon(p, pc)


func _drect(ci: CanvasItem, r: Rect2, col: Color, filled := true, w := -1.0) -> void:
	Tris.flush_pending(ci)
	ci.draw_rect(r, col, filled, w)


func _dtex(ci: CanvasItem, tex: Texture2D, r: Rect2, tile: bool, col: Color) -> void:
	Tris.flush_pending(ci)
	ci.draw_texture_rect(tex, r, tile, col)


func _dglow(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	Tris.flush_pending(ci)
	FxTex.glow(ci, c, r, col)


func _dxf(ci: CanvasItem, pos: Vector2, rot := 0.0, sc := Vector2.ONE) -> void:
	Tris.flush_pending(ci)
	ci.draw_set_transform(pos, rot, sc)


func _paint_static_body(ci: CanvasItem, ti: int, li: int) -> void:
	if li == -1:
		_paint_clouds(ci, ti)
		return
	if li == -2:
		_paint_ground(ci, ti)
		return
	var th: Dictionary = THEMES[ti]
	var data: Dictionary = _layers[ti][li]
	var h: PackedFloat32Array = data["h"]
	var base: float = ground_y - float(BASE[li])
	var col := _layer_col(ti, li)
	var haze: Color = th["haze"]
	var rim: Color = th["rim"]
	var ldir: float = th["light_dir"]
	var tr := Tris.new()
	var bottom := ground_y + 4.0
	var foot := col.lerp(haze, 0.32 if li < 4 else 0.08)
	for rep in 2:
		var x0 := rep * TILE
		var prev_t := Vector2.ZERO
		var prev_b := Vector2.ZERO
		var prev_ct := col
		var prev_cb := foot
		for i in h.size():
			var x := x0 + i * STEP
			var y := minf(base - h[i], bottom - 1.0)
			# yamaç ışığı: ışığa bakan yüzler aydınlık
			var i0 := maxi(i - 1, 0)
			var i1 := mini(i + 1, h.size() - 1)
			var dh := (h[i1] - h[i0]) / (float(i1 - i0) * STEP)
			var lit := clampf(-ldir * dh * 1.6, 0.0, 1.0) if ldir != 0.0 else 0.0
			var ct := col.lerp(rim, lit * SHADE[li] + 0.03)
			var cb := foot
			var pt := Vector2(x, y)
			var pb := Vector2(x, bottom)
			if i > 0:
				tr.quad(prev_t, pt, pb, prev_b, prev_ct, ct, cb, prev_cb)
			prev_t = pt
			prev_b = pb
			prev_ct = ct
			prev_cb = cb
	tr.flush(ci)
	# kar örtüsü (dağ zirveleri)
	if data.has("snow"):
		_paint_snowcaps(ci, data, base, col, th)
	# sırt parıltısı
	var rl := PackedVector2Array()
	for i in range(0, h.size() * 2 - 1):
		var k := i % (h.size() - 1) if i >= h.size() else i
		rl.append(Vector2(i * STEP, base - h[k] + 1.0))
	_dpl(ci, rl, Color(rim, RIM_A[li] * (0.5 if th["shape"] == "ashland" else 1.0)), 1.6 if li < 3 else 2.0, true)
	# lav damarları (Güneş Ocağı): katman diplerinde parlayan çizgi
	if data.get("lava", false):
		_paint_lava_seams(ci, h, base, li, th)
	# Süsler
	var pc := col.lerp(th["deep"], 0.1 if li > 0 else 0.0)
	for pr: Dictionary in data["props"]:
		var px0: float = pr["x"]
		for rep in 3:
			var px := px0 + (rep - 1) * TILE
			if px < -260.0 or px > TILE * 2.0 + 60.0:
				continue
			var gy := base - _height_at(h, px0) + 4.0
			_paint_prop(ci, tr, pr, px, gy, pc, rim, li, th)
	tr.flush(ci)


func _paint_prop(ci: CanvasItem, tr: Tris, pr: Dictionary, px: float, gy: float, col: Color, rim: Color, li: int, th: Dictionary) -> void:
	var ra: float = RIM_A[li]
	match pr["type"]:
		"pine":
			_pine(tr, px, gy, pr["h"], col, rim, ra, pr.get("snow", false), pr.get("flat", false))
		"bush":
			var s: float = pr["s"]
			for k in 4:
				var o := Vector2((k - 1.5) * 16.0 * s, absf(k - 1.5) * 3.0)
				tr.ellipse(Vector2(px, gy) + o + Vector2(0, -10.0 * s), 18.0 * s, 13.0 * s, col)

		"tree":
			_tree(ci, tr, px, gy, pr["s"], col, rim, ra)
		"stone":
			var s: float = pr["s"]
			tr.fan(PackedVector2Array([Vector2(px, gy - 30.0 * s), Vector2(px - 10.0 * s, gy + 2), Vector2(px - 8.0 * s, gy - 34.0 * s),
				Vector2(px + 2.0 * s, gy - 46.0 * s), Vector2(px + 10.0 * s, gy - 40.0 * s), Vector2(px + 12.0 * s, gy + 2)]), col)
			tr.flush(ci)
			_dl(ci, Vector2(px + 2.0 * s, gy - 46.0 * s), Vector2(px + 10.0 * s, gy - 40.0 * s), Color(rim, ra * 1.5), 1.5, true)
		"grass":
			var s: float = pr["s"]
			for k in 5:
				var bx := px + k * 3.5 * s
				var tip := Vector2(bx - 4.0 * s - k * 1.5 * s, gy - (12.0 + float((k * 7) % 5) * 3.0) * s)
				tr.tri(Vector2(bx - 1.2 * s, gy + 2), tip, Vector2(bx + 1.2 * s, gy + 2), col, col, col)
		"cactus":
			_cactus(ci, tr, px, gy, pr["s"], col, rim, ra)
		"shrub":
			var s: float = pr["s"]
			for k in 7:
				var a := -PI * 0.5 + (k - 3) * 0.32
				var l := (14.0 + float((k * 5) % 4) * 4.0) * s
				_dl(ci, Vector2(px, gy + 1), Vector2(px, gy + 1) + Vector2(cos(a), sin(a)) * l, col, 1.6 * s + 0.4, true)
		"rockarch":
			var s: float = pr["s"]
			tr.limb(Vector2(px - 70, gy + 4), Vector2(px - 58, gy - 70), 34.0, 26.0, col)
			tr.limb(Vector2(px + 60, gy + 4), Vector2(px + 52, gy - 64), 30.0, 24.0, col)
			tr.flush(ci)
			_darc(ci, Vector2(px - 3, gy - 64), 56.0 * s, PI * 1.02, PI * 1.98, 20, col, 22.0)
			_darc(ci, Vector2(px - 3, gy - 64), 66.0 * s, PI * 1.12, PI * 1.6, 12, Color(rim, ra), 2.0, true)
		"canopy":
			var s: float = pr["s"]
			tr.limb(Vector2(px, gy + 2), Vector2(px + 2, gy - 40.0 * s), 6.0 * s, 4.0 * s, col)
			tr.ellipse(Vector2(px, gy - 50.0 * s), 30.0 * s, 20.0 * s, col)
			tr.ellipse(Vector2(px - 20.0 * s, gy - 38.0 * s), 20.0 * s, 13.0 * s, col)
			tr.ellipse(Vector2(px + 22.0 * s, gy - 40.0 * s), 22.0 * s, 14.0 * s, col)
		"swamptree":
			_swamp_tree(ci, tr, px, gy, pr["s"], int(pr["seed"]), col, th, ra)
		"reed":
			var s: float = pr["s"]
			var rr := RandomNumberGenerator.new()
			rr.seed = int(pr["seed"])
			for k in 6:
				var bx := px + rr.randf_range(-10.0, 10.0) * s
				var top := Vector2(bx + rr.randf_range(-8.0, 8.0) * s, gy - rr.randf_range(28.0, 56.0) * s)
				_dl(ci, Vector2(bx, gy + 2), top, col, 1.6 * s + 0.4, true)
				if k % 3 == 0:
					var d := (top - Vector2(bx, gy)).normalized()
					tr.limb(top - d * 12.0 * s, top - d * 2.0 * s, 5.0 * s, 4.0 * s, col)
		"knee":
			var s: float = pr["s"]
			tr.fan(PackedVector2Array([Vector2(px, gy - 10.0 * s), Vector2(px - 9.0 * s, gy + 2), Vector2(px - 3.0 * s, gy - 22.0 * s),
				Vector2(px + 3.0 * s, gy - 24.0 * s), Vector2(px + 9.0 * s, gy + 2)]), col)
		"snowrock":
			var s: float = pr["s"]
			tr.fan(PackedVector2Array([Vector2(px, gy - 12.0 * s), Vector2(px - 30.0 * s, gy + 2), Vector2(px - 22.0 * s, gy - 22.0 * s),
				Vector2(px - 4.0 * s, gy - 34.0 * s), Vector2(px + 18.0 * s, gy - 26.0 * s), Vector2(px + 30.0 * s, gy + 2)]), col)
			var sc := col.lerp(Color(0.8, 0.86, 1.0), 0.42)
			tr.fan(PackedVector2Array([Vector2(px - 4.0 * s, gy - 28.0 * s), Vector2(px - 22.0 * s, gy - 21.0 * s), Vector2(px - 4.0 * s, gy - 34.0 * s),
				Vector2(px + 18.0 * s, gy - 26.0 * s), Vector2(px + 6.0 * s, gy - 22.0 * s)]), sc)
		"tower":
			_tower(ci, tr, px, gy, pr, col, rim, ra)
		"aqueduct":
			_aqueduct(ci, tr, px, gy, pr, col, rim, ra, th)
		"column":
			_column(ci, tr, px, gy, pr, col, rim, ra, th)
		"arch":
			var r: float = pr["r"]
			var ht := r * 1.3
			tr.quad(Vector2(px - r - 16, gy + 2), Vector2(px - r - 16, gy - ht), Vector2(px - r + 10, gy - ht), Vector2(px - r + 10, gy + 2), col, col, col, col)
			tr.quad(Vector2(px + r - 10, gy + 2), Vector2(px + r - 10, gy - ht), Vector2(px + r + 16, gy - ht), Vector2(px + r + 16, gy + 2), col, col, col, col)
			tr.flush(ci)
			_darc(ci, Vector2(px, gy - ht), r + 3.0, PI, PI * 1.62, 16, col, 26.0)
			_darc(ci, Vector2(px, gy - ht), r + 3.0, PI * 1.8, TAU, 6, col, 26.0)
			_darc(ci, Vector2(px, gy - ht), r + 16.0, PI, PI * 1.62, 16, Color(rim, ra * 1.2), 2.0, true)
			_vines(ci, Vector2(px - r - 4, gy - ht - 6), 26.0, 5, int(r), th)
		"drum":
			var s: float = pr["s"]
			_dxf(ci, Vector2(px, gy - 12.0 * s), float(pr["rot"]), Vector2.ONE)
			_drect(ci, Rect2(-28.0 * s, -14.0 * s, 56.0 * s, 28.0 * s), col)
			_dl(ci, Vector2(-28.0 * s, -14.0 * s), Vector2(28.0 * s, -14.0 * s), Color(rim, ra * 1.3), 1.5)
			_dxf(ci, Vector2.ZERO, 0.0, Vector2.ONE)
		"rubble":
			var s: float = pr["s"]
			var rr := RandomNumberGenerator.new()
			rr.seed = int(pr["seed"])
			for k in 3:
				var bw := rr.randf_range(10.0, 22.0) * s
				var bh := rr.randf_range(7.0, 14.0) * s
				var bx := px + rr.randf_range(-18.0, 18.0) * s
				tr.quad(Vector2(bx, gy + 2), Vector2(bx + bw * 0.1, gy - bh), Vector2(bx + bw, gy - bh * 0.85), Vector2(bx + bw * 0.95, gy + 2), col, col, col, col)
		"basalt":
			_basalt(ci, tr, px, gy, pr, col, rim, ra)
		"deadtree":
			var s: float = pr["s"]
			var top := Vector2(px + 6.0 * s, gy - 110.0 * s)
			tr.limb(Vector2(px, gy + 2), top, 9.0 * s, 3.0 * s, col)
			tr.limb(Vector2(px + 3.0 * s, gy - 55.0 * s), Vector2(px - 32.0 * s, gy - 92.0 * s), 4.0 * s, 1.5 * s, col)
			tr.limb(Vector2(px + 5.0 * s, gy - 80.0 * s), Vector2(px + 36.0 * s, gy - 108.0 * s), 3.5 * s, 1.2 * s, col)
			tr.limb(top, top + Vector2(-12.0, -20.0) * s, 2.5 * s, 1.0, col)
		"spire":
			var s: float = pr["s"]
			tr.fan(PackedVector2Array([Vector2(px, gy - 20.0 * s), Vector2(px - 22.0 * s, gy + 2), Vector2(px - 8.0 * s, gy - 60.0 * s),
				Vector2(px + 4.0 * s, gy - 96.0 * s), Vector2(px + 12.0 * s, gy - 50.0 * s), Vector2(px + 24.0 * s, gy + 2)]), col)
			tr.flush(ci)
			_dpl(ci, PackedVector2Array([Vector2(px - 22.0 * s, gy), Vector2(px - 8.0 * s, gy - 60.0 * s), Vector2(px + 4.0 * s, gy - 96.0 * s)]),
				Color(th["rim"], ra * 1.4), 1.6, true)


## Çam: dişli katlar, ışığa bakan kenarda ince parıltı, isteğe bağlı karlı uçlar
func _pine(tr: Tris, x: float, gy: float, ht: float, col: Color, rim: Color, ra: float, snow: bool, flat: bool) -> void:
	var w := ht * 0.34
	var tiers := 2 if flat else 4
	tr.quad(Vector2(x - ht * 0.025, gy + 2), Vector2(x - ht * 0.025, gy - ht * 0.2), Vector2(x + ht * 0.025, gy - ht * 0.2), Vector2(x + ht * 0.025, gy + 2), col, col, col, col)
	var lit := col.lerp(rim, ra * 0.9)
	var sc := col.lerp(Color(0.85, 0.9, 1.0), 0.58)
	for tier in tiers:
		var f := float(tier) / tiers
		var tb := gy - ht * (0.1 + f * 0.72)
		var tw := w * (1.0 - f * 0.7)
		var tt := tb - ht * (0.42 - f * 0.12)
		if tier == tiers - 1:
			tt = gy - ht
		var droop := ht * 0.04
		# sağ yarı ışıklı, sol yarı gölgede (yelpaze: tepe, sağ uç, orta çentik, sol uç)
		tr.tri(Vector2(x, tt), Vector2(x + tw, tb + droop), Vector2(x, tb - droop * 0.5), lit, col, col)
		tr.tri(Vector2(x, tt), Vector2(x, tb - droop * 0.5), Vector2(x - tw, tb + droop), col, col, col)
		if snow:
			var k := 0.42
			var a := Vector2(x, tt)
			var r := a.lerp(Vector2(x + tw, tb + droop), k)
			var l := a.lerp(Vector2(x - tw, tb + droop), k)
			tr.tri(a, r, Vector2(x, lerpf(tt, tb, k * 0.7)), sc, sc, sc)
			tr.tri(a, Vector2(x, lerpf(tt, tb, k * 0.7)), l, sc, sc.darkened(0.15), sc.darkened(0.15))


func _tree(ci: CanvasItem, tr: Tris, x: float, gy: float, s: float, col: Color, rim: Color, ra: float) -> void:
	# Bozkırda rüzgârın eğdiği yalnız ağaç: yatık tepe, sola savrulmuş dallar
	var b := Vector2(x, gy + 2)
	var m := b + Vector2(10, -48) * s
	var t := m + Vector2(-8, -34) * s
	tr.limb(b, m, 12.0 * s, 8.0 * s, col)
	tr.limb(m, t, 8.0 * s, 5.0 * s, col)
	tr.limb(m, m + Vector2(-40, -26) * s, 5.0 * s, 2.0 * s, col)
	tr.limb(t, t + Vector2(30, -10) * s, 4.0 * s, 2.0 * s, col)
	var crown := [Vector4(-30, -92, 40, 15), Vector4(4, -100, 46, 17), Vector4(-56, -78, 26, 11), Vector4(32, -94, 26, 11), Vector4(-12, -112, 30, 11)]
	for c: Vector4 in crown:
		tr.ellipse(Vector2(x + c.x * s, gy + c.y * s), c.z * s, c.w * s, col)
	var lc := col.lerp(rim, ra * 1.1)
	for c: Vector4 in [Vector4(-36, -96, 26, 8), Vector4(-4, -106, 30, 8), Vector4(-60, -81, 15, 5)]:
		tr.ellipse(Vector2(x + c.x * s, gy + c.y * s), c.z * s, c.w * s, lc)
	tr.flush(ci)


func _cactus(ci: CanvasItem, tr: Tris, x: float, gy: float, s: float, col: Color, rim: Color, ra: float) -> void:
	var w := 14.0 * s
	var h := 104.0 * s
	tr.quad(Vector2(x - w * 0.5, gy + 2), Vector2(x - w * 0.5, gy - h), Vector2(x + w * 0.5, gy - h), Vector2(x + w * 0.5, gy + 2), col, col, col, col)
	tr.ellipse(Vector2(x, gy - h), w * 0.5, w * 0.5, col, 10)
	# kollar
	tr.quad(Vector2(x - w * 1.8, gy - h * 0.5), Vector2(x - w * 1.8, gy - h * 0.5 - w * 0.8), Vector2(x, gy - h * 0.5 - w * 0.8), Vector2(x, gy - h * 0.5), col, col, col, col)
	tr.quad(Vector2(x - w * 2.1, gy - h * 0.5), Vector2(x - w * 2.1, gy - h * 0.8), Vector2(x - w * 1.3, gy - h * 0.8), Vector2(x - w * 1.3, gy - h * 0.5), col, col, col, col)
	tr.ellipse(Vector2(x - w * 1.7, gy - h * 0.8), w * 0.4, w * 0.4, col, 8)
	tr.quad(Vector2(x, gy - h * 0.36), Vector2(x, gy - h * 0.36 - w * 0.8), Vector2(x + w * 1.7, gy - h * 0.36 - w * 0.8), Vector2(x + w * 1.7, gy - h * 0.36), col, col, col, col)
	tr.quad(Vector2(x + w * 1.0, gy - h * 0.36), Vector2(x + w * 1.0, gy - h * 0.62), Vector2(x + w * 1.8, gy - h * 0.62), Vector2(x + w * 1.8, gy - h * 0.36), col, col, col, col)
	tr.ellipse(Vector2(x + w * 1.4, gy - h * 0.62), w * 0.4, w * 0.4, col, 8)
	tr.flush(ci)
	_dl(ci, Vector2(x - w * 0.5, gy), Vector2(x - w * 0.5, gy - h), Color(rim, ra), 1.5)


## Bataklık ağacı: kıvrık gövde, eğri dallar, dallardan sarkan yosun
func _swamp_tree(ci: CanvasItem, tr: Tris, x: float, gy: float, s: float, sd: int, col: Color, th: Dictionary, ra: float) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = sd
	var moss := col.lerp(th["haze"], 0.22).lerp(Color(0.3, 0.45, 0.3), 0.08)
	# kök: geniş taban
	tr.fan(PackedVector2Array([Vector2(x, gy - 18.0 * s), Vector2(x - 26.0 * s, gy + 2), Vector2(x - 8.0 * s, gy - 30.0 * s),
		Vector2(x + 8.0 * s, gy - 30.0 * s), Vector2(x + 24.0 * s, gy + 2)]), col)
	var p := Vector2(x, gy - 20.0 * s)
	var wd := 17.0 * s
	var tips := []
	var lean := rr.randf_range(-0.5, 0.5)
	for k in 5:
		var q := p + Vector2((lean + rr.randf_range(-0.5, 0.5)) * 22.0 * s, -rr.randf_range(24.0, 34.0) * s)
		tr.limb(p, q, wd, wd * 0.8, col)
		tr.ellipse(q, wd * 0.4, wd * 0.4, col, 8)
		if k >= 2:
			var side := -1.0 if (k % 2 == 0) else 1.0
			var b1 := q + Vector2(side * rr.randf_range(30.0, 52.0) * s, -rr.randf_range(4.0, 22.0) * s)
			var b2 := b1 + Vector2(side * rr.randf_range(16.0, 30.0) * s, rr.randf_range(-6.0, 12.0) * s)
			tr.limb(q, b1, wd * 0.5, wd * 0.3, col)
			tr.limb(b1, b2, wd * 0.3, 1.2, col)
			tips.append(b1)
			tips.append(b2)
		p = q
		wd *= 0.8
	tips.append(p)
	# yaprak öbekleri (yassı) ve sarkan yosun
	for tp: Vector2 in tips:
		tr.ellipse(tp + Vector2(0, -3.0 * s), rr.randf_range(12.0, 18.0) * s, rr.randf_range(4.0, 6.5) * s, col, 10)
	tr.flush(ci)
	for tp: Vector2 in tips:
		for m in 7:
			var mx := tp.x + rr.randf_range(-15.0, 15.0) * s
			var l := rr.randf_range(18.0, 62.0) * s
			var a := Vector2(mx, tp.y + 2.0 * s)
			var mid := a + Vector2(rr.randf_range(-3.0, 3.0), l * 0.5)
			var e := a + Vector2(rr.randf_range(-4.0, 4.0), l)
			_dpl(ci, PackedVector2Array([a, mid, e]), Color(moss, 0.85), maxf(1.0, 1.8 * s), true)
	_dl(ci, Vector2(x + 6.0 * s, gy - 20.0 * s), p + Vector2(4.0 * s, 0), Color(th["rim"], ra * 0.8), 1.4, true)


func _tower(ci: CanvasItem, tr: Tris, x: float, gy: float, pr: Dictionary, col: Color, rim: Color, ra: float) -> void:
	var w: float = pr["w"]
	var ht: float = pr["h"]
	var top := gy - ht
	if pr["broken"]:
		tr.fan(PackedVector2Array([Vector2(x + w * 0.5, gy), Vector2(x, gy + 2), Vector2(x, top + ht * 0.2), Vector2(x + w * 0.35, top),
			Vector2(x + w * 0.55, top + ht * 0.12), Vector2(x + w, top + ht * 0.28), Vector2(x + w, gy + 2)]), col)
	else:
		tr.quad(Vector2(x, gy + 2), Vector2(x, top), Vector2(x + w, top), Vector2(x + w, gy + 2), col, col, col, col)
		match int(pr["kind"]):
			0:
				tr.ellipse(Vector2(x + w * 0.5, top), w * 0.5, w * 0.45, col, 16)
			1:
				tr.tri(Vector2(x - 4, top), Vector2(x + w * 0.5, top - w * 0.9), Vector2(x + w + 4, top), col, col, col)
			_:
				for k in 3:
					var bx := x + k * w * 0.4
					tr.quad(Vector2(bx, top), Vector2(bx, top - 10), Vector2(bx + w * 0.2, top - 10), Vector2(bx + w * 0.2, top), col, col, col, col)
	tr.flush(ci)
	# uzak pencerelerde sönük kor ışığı
	if int(pr["kind"]) == 1 and ht > 140.0:
		_drect(ci, Rect2(x + w * 0.42, top + 26.0, w * 0.16, 12.0), Color(1.0, 0.5, 0.25, 0.25))
	_dl(ci, Vector2(x + w, top + 4), Vector2(x + w, gy), Color(rim, ra * 0.7), 1.2)


func _aqueduct(ci: CanvasItem, tr: Tris, x: float, gy: float, pr: Dictionary, col: Color, rim: Color, ra: float, th: Dictionary) -> void:
	var n: int = pr["n"]
	var r: float = pr["r"]
	var ht: float = pr["h"]
	var span := r * 2.0 + 16.0
	for k in n + 1:
		var px := x + k * span
		tr.quad(Vector2(px - 8, gy + 2), Vector2(px - 8, gy - ht), Vector2(px + 8, gy - ht), Vector2(px + 8, gy + 2), col, col, col, col)
	tr.flush(ci)
	for k in n:
		var cx := x + k * span + span * 0.5
		if k == n - 1 and n > 4:
			continue   # yıkık açıklık
		_darc(ci, Vector2(cx, gy - ht + 2.0), r + 7.0, PI, TAU, 16, col, 14.0)
		_darc(ci, Vector2(cx, gy - ht + 2.0), r + 14.0, PI * 1.05, PI * 1.6, 10, Color(rim, ra), 1.5, true)
	var deck := x + (n - (1 if n > 4 else 0)) * span
	_drect(ci, Rect2(x - 10, gy - ht - r - 18.0, deck - x + 20.0, 14.0), col)
	_vines(ci, Vector2(x + span * 0.6, gy - ht - r - 6.0), span * 1.6, 6, n, th)


func _column(ci: CanvasItem, tr: Tris, x: float, gy: float, pr: Dictionary, col: Color, rim: Color, ra: float, th: Dictionary) -> void:
	var w: float = pr["w"]
	var ht: float = pr["h"]
	var dk := col.darkened(0.25)
	if pr["broken"]:
		tr.fan(PackedVector2Array([Vector2(x + w * 0.5, gy - ht * 0.5), Vector2(x, gy + 2), Vector2(x, gy - ht * 0.84), Vector2(x + w * 0.3, gy - ht),
			Vector2(x + w * 0.55, gy - ht * 0.7), Vector2(x + w, gy - ht * 0.78), Vector2(x + w, gy + 2)]), col)
	else:
		tr.quad(Vector2(x, gy + 2), Vector2(x, gy - ht), Vector2(x + w, gy - ht), Vector2(x + w, gy + 2), col, col, col, col)
		tr.quad(Vector2(x - w * 0.2, gy - ht), Vector2(x - w * 0.2, gy - ht - 12), Vector2(x + w * 1.2, gy - ht - 12), Vector2(x + w * 1.2, gy - ht), col, col, col, col)
	tr.quad(Vector2(x - w * 0.15, gy + 2), Vector2(x - w * 0.15, gy - 10), Vector2(x + w * 1.15, gy - 10), Vector2(x + w * 1.15, gy + 2), col, col, col, col)
	tr.flush(ci)
	# oluklar ve ışıklı kenar
	var top := gy - ht * (0.7 if pr["broken"] else 1.0)
	for k in 2:
		var fx := x + w * (0.33 + k * 0.33)
		_dl(ci, Vector2(fx, gy - 12), Vector2(fx, top + 6), dk, 1.5)
	_dl(ci, Vector2(x + w, gy - 10), Vector2(x + w, top), Color(rim, ra * 1.2), 1.6)
	_vines(ci, Vector2(x + w * 0.5, top), w * 0.8, 4, int(pr["seed"]), th)


func _vines(ci: CanvasItem, p: Vector2, w: float, n: int, sd: int, th: Dictionary) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = sd
	var vc := Color(0.05, 0.1, 0.06).lerp(th["haze"], 0.15)
	for k in n:
		var a := p + Vector2(rr.randf_range(-w * 0.5, w * 0.5), 0)
		var l := rr.randf_range(18.0, 60.0)
		_dpl(ci, PackedVector2Array([a, a + Vector2(rr.randf_range(-4, 4), l * 0.5), a + Vector2(rr.randf_range(-6, 6), l)]), Color(vc, 0.9), 2.0, true)
		_dcirc(ci, a + Vector2(0, l * 0.3), 3.0, Color(vc, 0.9))


func _basalt(ci: CanvasItem, tr: Tris, x: float, gy: float, pr: Dictionary, col: Color, rim: Color, ra: float) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = int(pr["seed"])
	var n: int = pr["n"]
	var ht: float = pr["h"]
	var cw := 18.0
	var mid := (n - 1) * 0.5
	for k in n:
		var hh := ht * (1.0 - absf(k - mid) / (mid + 1.5)) * rr.randf_range(0.8, 1.1)
		var bx := x + k * cw
		var tilt := rr.randf_range(-6.0, 6.0)
		var c := col.lerp(rim, 0.04 * (k % 2))
		tr.quad(Vector2(bx, gy + 2), Vector2(bx, gy - hh + tilt), Vector2(bx + cw - 1.5, gy - hh - tilt), Vector2(bx + cw - 1.5, gy + 2), c, c, c, c)
	tr.flush(ci)


## Kar örtüsü: tepe noktasından aşağı, dişli alt kenarlı şerit; ışığa bakan yamaç açık
func _paint_snowcaps(ci: CanvasItem, data: Dictionary, base: float, col: Color, th: Dictionary) -> void:
	var h: PackedFloat32Array = data["h"]
	var tr := Tris.new()
	var snow_l := col.lerp(Color(0.86, 0.92, 1.0), 0.62)
	var snow_d := col.lerp(Color(0.6, 0.7, 0.9), 0.25)
	for pk: Vector2 in data["snow"]:
		var depth := pk.y * 0.4
		for rep in 3:
			var cx := pk.x + (rep - 1) * TILE
			var prev := Vector2.ZERO
			var prevb := Vector2.ZERO
			var pc := snow_l
			var first := true
			var x := cx - depth * 1.4
			while x <= cx + depth * 1.4:
				if x < -40.0 or x > TILE * 2.0 + 40.0:
					x += STEP
					first = true
					continue
				var top := base - _height_at(h, x)
				var rel := absf(x - cx) / (depth * 1.4)
				var tip := base - pk.y
				# yalnız zirveye yakın, yükseklikçe sınırlı kısım
				var limit := tip + depth * (1.0 - rel) * (0.72 + 0.18 * sin(x * 0.09 + pk.x) + 0.1 * sin(x * 0.031))
				var bot := maxf(top, limit)
				var c := snow_l if x > cx else snow_d
				var pt := Vector2(x, top)
				var pb := Vector2(x, bot)
				if not first:
					tr.quad(prev, pt, pb, prevb, pc, c, c.darkened(0.1), pc.darkened(0.1))
				prev = pt
				prevb = pb
				pc = c
				first = false
				x += STEP * 0.5
	tr.flush(ci)


func _paint_lava_seams(ci: CanvasItem, h: PackedFloat32Array, base: float, li: int, th: Dictionary) -> void:
	# katmanın dibinde, aralıklı lav gölleri: sıcak hale + parlak ince çizgi
	var a: float = [0.0, 0.3, 0.34, 0.36, 0.3][li]
	var y := ground_y - float(BASE[li]) + 4.0
	var rr := RandomNumberGenerator.new()
	rr.seed = 91 + li
	var x := rr.randf_range(0.0, 200.0)
	while x < TILE:
		var w := rr.randf_range(60.0, 160.0)
		for rep in 2:
			var cx := x + rep * TILE
			_dglow(ci, Vector2(cx, y), w * 0.8, Color(1.0, 0.35, 0.08, a * 0.6))
			_dl(ci, Vector2(cx - w * 0.4, y), Vector2(cx + w * 0.4, y), Color(1.0, 0.65, 0.25, a), 2.0, true)
		x += w + rr.randf_range(180.0, 420.0)


func _paint_clouds(ci: CanvasItem, ti: int) -> void:
	var th: Dictionary = THEMES[ti]
	var body: Color = Color(th["sky_mid"]).lerp(th["deep"], 0.35)
	var lit: Color = th["rim"]
	var glow: Color = th["glow"]
	var lower_lit: bool = th["shape"] in ["hills", "ashland", "ruins"]   # alttan aydınlık (gün batımı, lav)
	for c: Dictionary in _clouds[ti]:
		var rr := RandomNumberGenerator.new()
		rr.seed = int(c["seed"])
		var w: float = c["w"]
		var hh: float = c["h"]
		var cy: float = float(c["y"]) * ground_y
		for rep in 2:
			var cx: float = float(c["x"]) + rep * TILE
			for k in int(c["puffs"]):
				var o := Vector2(rr.randf_range(-0.5, 0.5) * w, rr.randf_range(-0.4, 0.3) * hh)
				var r := rr.randf_range(0.35, 0.6) * w * 0.5
				var rect := Rect2(cx + o.x - r, cy + o.y - r * hh / w * 2.2, r * 2.0, r * hh / w * 4.4)
				_dtex(ci, FxTex.soft(), rect, false, Color(body, 0.55))
				var lo := Vector2(0, r * hh / w * 1.1) if lower_lit else Vector2(r * 0.25, -r * hh / w * 0.9)
				var lc: Color = glow if lower_lit else lit
				_dtex(ci, FxTex.soft(), Rect2(rect.position + lo + Vector2(r * 0.2, rect.size.y * 0.25), rect.size * Vector2(0.8, 0.5)), false, Color(lc, 0.07))
			rr.seed = int(c["seed"])


## Zemin şeridi: dünyaya göre toprak, kum, su, kar, taş levha ya da bazalt
func _paint_ground(ci: CanvasItem, ti: int) -> void:
	var th: Dictionary = THEMES[ti]
	var g: Color = th["ground"]
	var gy := ground_y
	var hgt := view.y - gy + 60.0
	var top := g.lerp(th["haze"], 0.16)
	var dk := g.darkened(0.55)
	var shape: String = th["shape"]
	if shape == "swamp":
		top = Color(0.03, 0.08, 0.07).lerp(th["haze"], 0.25)
		dk = Color(0.008, 0.025, 0.022)
	elif shape == "mountains":
		top = Color(0.3, 0.36, 0.5)
		dk = Color(0.08, 0.1, 0.16)
	_dpoly(ci, PackedVector2Array([Vector2(-10, gy), Vector2(TILE * 2.0 + 10.0, gy), Vector2(TILE * 2.0 + 10.0, gy + hgt), Vector2(-10, gy + hgt)]),
		PackedColorArray([top, top, dk, dk]))
	var rim: Color = th["rim"]
	_dl(ci, Vector2(0, gy + 0.5), Vector2(TILE * 2.0, gy + 0.5), Color(rim, 0.18 if shape != "swamp" else 0.3), 2.0)
	var tr := Tris.new()
	for rep in 2:
		var x0 := rep * TILE
		for d: Vector4 in _ground[ti]:
			var x := x0 + d.x
			var y := gy + 8.0 + d.y * (view.y - gy - 14.0)
			var s := 0.6 + d.z * 0.8
			match shape:
				"pine", "hills":
					if d.w < 0.5:
						tr.ellipse(Vector2(x, y), 5.0 * s, 2.2 * s, top.lightened(0.05), 8)
					else:
						for k in 3:
							tr.tri(Vector2(x + k * 3.0, gy + 2), Vector2(x + k * 3.0 + (k - 1) * 3.0, gy - (7.0 + k % 2 * 4.0) * s), Vector2(x + k * 3.0 + 1.6, gy + 2), top, top, top)
				"dunes":
					_darc(ci, Vector2(x, y + 26.0 * s), 36.0 * s, PI * 1.3, PI * 1.7, 8, Color(rim, 0.07), 1.5, true)
				"swamp":
					if d.w < 0.3:
						tr.ellipse(Vector2(x, y), 14.0 * s, 4.0 * s, Color(0.04, 0.1, 0.06), 10)
						tr.tri(Vector2(x, y), Vector2(x + 14.0 * s, y - 1.0), Vector2(x + 12.0 * s, y + 2.0), top, top, top)
				"mountains":
					if d.w < 0.6:
						_dl(ci, Vector2(x, y), Vector2(x + 26.0 * s, y - 1.0), Color(1, 1, 1, 0.07), 1.5)
					else:
						tr.ellipse(Vector2(x, gy), 20.0 * s, 5.0 * s, top.lightened(0.08), 12)
				"ruins":
					var bw := 60.0 + d.z * 50.0
					_drect(ci, Rect2(x, gy + 6.0 + floorf(d.y * 3.0) * 30.0, bw, 26.0), Color(rim, 0.06), false, 1.5)
				"ashland":
					var p0 := Vector2(x, y)
					var p1 := p0 + Vector2(22.0, 10.0) * s
					_dpl(ci, PackedVector2Array([p0, p1, p1 + Vector2(-8.0, 16.0) * s]), Color(0.8, 0.22, 0.06, 0.35), 2.0, true)
					_dl(ci, p1, p1 + Vector2(26.0, 4.0) * s, Color(0.8, 0.22, 0.06, 0.25), 1.5, true)
	tr.flush(ci)


func _height_at(h: PackedFloat32Array, x: float) -> float:
	x = fposmod(x, TILE)
	var i := clampi(int(x / STEP), 0, h.size() - 2)
	var f := (x - i * STEP) / STEP
	return lerpf(h[i], h[i + 1], f)


# ------------------------------------------------------------ her kare: sis, ışık, parçacık

func _paint_anim(ci: CanvasItem, li: int) -> void:
	if li == 9:
		_paint_front(ci)
		return
	if li >= 4:
		return
	var f := _col("fog")
	var shape_w := 1.0 + _theme_w("Bataklık") * 0.5 - _theme_w("Çöl") * 0.4
	var y := ground_y - float(BASE[li]) + 8.0
	var cnt := 4 if _quality >= 2 else (3 if _quality == 1 else 2)
	var speed: float = float(PARALLAX[li]) * 1.25
	for k in cnt:
		var w := 520.0 + (k % 3) * 120.0
		var x := fposmod(k * 380.0 - _scroll * speed - _t * (8.0 + k * 3.0), view.x + w) - w * 0.5
		var yy := y + sin(_t * 0.25 + k * 1.7) * 10.0 - 10.0
		ci.draw_texture_rect(FxTex.soft(), Rect2(x - w * 0.5, yy - 70.0, w, 140.0), false, Color(f, f.a * 2.2 * FOG_MUL[li] * shape_w))
	# sürekli pus bandı (katmanın dibi sise gömülür)
	var band := Color(f, f.a * 1.4 * shape_w)
	ci.draw_polygon(PackedVector2Array([Vector2(0, y - 70.0), Vector2(view.x, y - 70.0), Vector2(view.x, y + 10.0), Vector2(0, y + 10.0)]),
		PackedColorArray([Color(band, 0.0), Color(band, 0.0), band, band]))
	ci.draw_polygon(PackedVector2Array([Vector2(0, y + 10.0), Vector2(view.x, y + 10.0), Vector2(view.x, y + 80.0), Vector2(0, y + 80.0)]),
		PackedColorArray([band, band, Color(band, 0.0), Color(band, 0.0)]))
	# orman: ağaçların önünden geçen ay ışığı huzmeleri
	if li == 2:
		var ow := _theme_w("Orman")
		if ow > 0.01 and _quality > 0:
			SkyFx.god_rays(ci, view, ground_y, _t, ow * 0.7)
		var sw := _theme_w("Çöl")
		if sw > 0.01:
			SkyFx.heat_haze(ci, view, ground_y - 160.0, _t, sw)


func _paint_front(ci: CanvasItem) -> void:
	SkyFx.draw_transition(ci, view, ground_y, _blend, THEMES[theme_index]["moon"])
	# Ateşin sıcak ışığı ortamı boyar (tek yumuşak doku)
	var lr := 420.0 * (0.55 + light_heat * 0.45)
	FxTex.glow(ci, light_pos, lr, Color(1.0, 0.5, 0.2, 0.10 + light_heat * 0.06))
	# en yakın siluetin sırtında ateş ışığı
	var near: Dictionary = _layers[theme_index][4]
	var h: PackedFloat32Array = near["h"]
	var off := fposmod(_scroll * float(PARALLAX[4]), TILE)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var x := floorf((light_pos.x - 260.0) / STEP) * STEP
	while x <= light_pos.x + 260.0:
		var y := ground_y - float(BASE[4]) - _height_at(h, x + off) + 1.0
		pts.append(Vector2(x, y))
		var d := clampf(1.0 - absf(x - light_pos.x) / 260.0, 0.0, 1.0)
		var near_k := clampf(1.0 - (ground_y - light_pos.y) / 700.0, 0.2, 1.0)
		cols.append(Color(1.0, 0.6, 0.28, 0.5 * d * d * light_heat * near_k * _blend))
		x += STEP
	if pts.size() > 1:
		ci.draw_polyline_colors(pts, cols, 2.0, true)
	# dünyaya özel zemin hareketi (su parıltısı, lav nabzı, kar parıltısı)
	if _blend < 1.0:
		SkyFx.draw_ground(ci, THEMES[_prev_index]["name"], view, ground_y, _t, _scroll, 1.0 - _blend, light_pos.x)
	SkyFx.draw_ground(ci, THEMES[theme_index]["name"], view, ground_y, _t, _scroll, _blend, light_pos.x)
	_lava_pulse(ci)
	_draw_ambient(ci)


## Güneş Ocağı: zemindeki çatlaklar nefes alır gibi parlar (önbellekli çatlaklarla hizalı)
func _lava_pulse(ci: CanvasItem) -> void:
	var w := _theme_w("Güneş Ocağı")
	if w <= 0.01:
		return
	var off := fposmod(_scroll, TILE)
	for d: Vector4 in _ground[6]:
		for rep in 2:
			var x := d.x - off + rep * TILE
			if x < -40.0 or x > view.x + 40.0:
				continue
			var y := ground_y + 8.0 + d.y * (view.y - ground_y - 14.0)
			var s := 0.6 + d.z * 0.8
			var pulse := 0.5 + 0.5 * sin(_t * 1.8 + d.w * 9.0)
			FxTex.glow(ci, Vector2(x, y) + Vector2(22.0, 10.0) * s, 26.0 * s, Color(1.0, 0.35, 0.08, 0.28 * pulse * w))


# ------------------------------------------------------------ ortam parçacıkları

func _update_ambient(delta: float) -> void:
	var kind: String = THEMES[theme_index]["ambient"]
	for a: Dictionary in _ambient:
		var p: Vector2 = a["p"]
		a["ph"] = a["ph"] + delta
		var ph: float = a["ph"]
		var z: float = a["z"]
		match kind:
			"firefly":
				p += Vector2(sin(ph * 0.9) * 22.0 - 30.0 * (0.5 + z), cos(ph * 1.3) * 16.0) * delta
			"dust":
				p += Vector2(-200.0 * (0.5 + z) - sin(ph) * 60.0, sin(ph * 2.0) * 20.0) * delta
			"snow":
				p += Vector2(-50.0 * (0.4 + z) + sin(ph * 1.5) * 30.0, 40.0 + 60.0 * z) * delta
			"embers":
				p += Vector2(-50.0 * (0.5 + z) + sin(ph * 2.0) * 25.0, -40.0 - 40.0 * z) * delta
		if p.x < -20.0:
			p.x += view.x + 40.0
		if p.y > ground_y:
			p.y = 0.0
		if p.y < 0.0:
			p.y = ground_y
		a["p"] = p


func _draw_ambient(ci: CanvasItem) -> void:
	var kind: String = THEMES[theme_index]["ambient"]
	var fade := _blend
	var n := _ambient.size() if _quality >= 2 else (30 if _quality == 1 else 16)
	var swamp := _theme_w("Bataklık")
	for i in n:
		var a: Dictionary = _ambient[i]
		var p: Vector2 = a["p"]
		var ph: float = a["ph"]
		var z: float = a["z"]
		match kind:
			"firefly":
				if i % 2 == 1 and swamp < 0.5:
					continue   # ormanda daha seyrek
				var b := maxf(0.0, sin(ph * 2.2))
				if b <= 0.02:
					continue
				var c := Color(0.75, 1.0, 0.45).lerp(Color(1.0, 0.9, 0.45), z)
				FxTex.glow(ci, p, 10.0 + z * 8.0, Color(c, 0.35 * b * fade))
				ci.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2.2, 2.2)), Color(1.0, 1.0, 0.8, 0.9 * b * fade))
			"dust":
				ci.draw_line(p, p + Vector2(10.0 + z * 12.0, 0), Color(1.0, 0.75, 0.55, (0.08 + 0.14 * z) * fade), 1.0 + z)
			"snow":
				var r := 1.2 + z * 2.2
				ci.draw_circle(p, r, Color(0.95, 0.97, 1.0, (0.3 + 0.4 * z) * fade))
			"embers":
				var b := 0.5 + 0.5 * sin(ph * 5.0)
				if z > 0.6:
					FxTex.glow(ci, p, 7.0, Color(1.0, 0.45, 0.12, 0.35 * b * fade))
				ci.draw_rect(Rect2(p, Vector2(1.5 + z * 1.5, 1.5 + z * 1.5)), Color(1.0, 0.55 + 0.2 * b, 0.2, (0.3 + 0.5 * b) * fade))
