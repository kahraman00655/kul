extends Node2D
## Katmanlı arka plan: gökyüzü, ay, yıldızlar, üç kat kıpırdayan siluet, sis,
## ortam parçacıkları ve zemin. Mesafe ilerledikçe dünya teması değişir.

const TILE := 1440.0
const STEP := 24.0
const THEME_LENGTH := 300.0   # her tema kaç metre sürer
const PARALLAX := [0.12, 0.3, 0.6]
const SkyFx := preload("res://scripts/sky_fx.gd")

const THEMES := [
	{
		"name": "Orman",
		"sky_top": Color(0.015, 0.025, 0.05), "sky_bot": Color(0.06, 0.07, 0.11),
		"layers": [Color(0.07, 0.1, 0.14), Color(0.04, 0.065, 0.085), Color(0.018, 0.03, 0.035)],
		"fog": Color(0.5, 0.62, 0.75, 0.05), "ground": Color(0.025, 0.035, 0.035),
		"moon": Color(0.85, 0.9, 1.0), "stars": 1.0, "shape": "pine", "ambient": "firefly",
		"hazards": [0.4, 0.35, 0.25], "decay": 1.0, "dark": 0.0, "freq": 1.0,
	},
	{
		"name": "Bozkır",
		"sky_top": Color(0.04, 0.025, 0.06), "sky_bot": Color(0.2, 0.08, 0.07),
		"layers": [Color(0.13, 0.06, 0.07), Color(0.08, 0.04, 0.05), Color(0.035, 0.02, 0.025)],
		"fog": Color(0.8, 0.45, 0.35, 0.05), "ground": Color(0.04, 0.025, 0.025),
		"moon": Color(1.0, 0.75, 0.55), "stars": 0.6, "shape": "hills", "ambient": "dust",
		"hazards": [0.25, 0.55, 0.2], "decay": 1.0, "dark": 0.0, "freq": 1.0,
	},
	{
		"name": "Çöl",
		"sky_top": Color(0.05, 0.03, 0.08), "sky_bot": Color(0.24, 0.13, 0.12),
		"layers": [Color(0.2, 0.12, 0.1), Color(0.13, 0.08, 0.07), Color(0.06, 0.04, 0.035)],
		"fog": Color(0.95, 0.7, 0.45, 0.04), "ground": Color(0.09, 0.06, 0.045),
		"moon": Color(1.0, 0.88, 0.7), "stars": 1.0, "shape": "dunes", "ambient": "dust",
		"hazards": [0.05, 0.7, 0.25], "decay": 1.0, "dark": -0.05, "freq": 0.9,
	},
	{
		"name": "Bataklık",
		"sky_top": Color(0.01, 0.025, 0.02), "sky_bot": Color(0.05, 0.08, 0.06),
		"layers": [Color(0.06, 0.1, 0.08), Color(0.035, 0.065, 0.05), Color(0.015, 0.03, 0.022)],
		"fog": Color(0.55, 0.75, 0.6, 0.09), "ground": Color(0.02, 0.035, 0.028),
		"moon": Color(0.8, 0.95, 0.8), "stars": 0.5, "shape": "swamp", "ambient": "firefly",
		"hazards": [0.6, 0.1, 0.3], "decay": 1.0, "dark": 0.2, "freq": 1.0,
	},
	{
		"name": "Karlı Dağ",
		"sky_top": Color(0.015, 0.03, 0.08), "sky_bot": Color(0.08, 0.13, 0.22),
		"layers": [Color(0.17, 0.22, 0.32), Color(0.1, 0.14, 0.21), Color(0.045, 0.065, 0.1)],
		"fog": Color(0.75, 0.85, 1.0, 0.06), "ground": Color(0.06, 0.075, 0.1),
		"moon": Color(0.9, 0.95, 1.0), "stars": 1.0, "shape": "mountains", "ambient": "snow",
		"hazards": [0.1, 0.3, 0.6], "decay": 1.0, "dark": 0.05, "freq": 1.0,
	},
	{
		"name": "Harabe",
		"sky_top": Color(0.035, 0.015, 0.015), "sky_bot": Color(0.16, 0.05, 0.03),
		"layers": [Color(0.11, 0.05, 0.04), Color(0.075, 0.035, 0.03), Color(0.035, 0.018, 0.016)],
		"fog": Color(0.9, 0.4, 0.2, 0.045), "ground": Color(0.04, 0.02, 0.018),
		"moon": Color(1.0, 0.55, 0.35), "stars": 0.4, "shape": "ruins", "ambient": "embers",
		"hazards": [0.34, 0.33, 0.33], "decay": 1.0, "dark": 0.1, "freq": 0.8,
	},
	{
		# Son bölüm: ilk ateşin doğduğu yer. En zor kısım.
		"name": "Güneş Ocağı",
		"sky_top": Color(0.02, 0.005, 0.01), "sky_bot": Color(0.22, 0.04, 0.02),
		"layers": [Color(0.16, 0.04, 0.03), Color(0.09, 0.025, 0.02), Color(0.03, 0.01, 0.01)],
		"fog": Color(1.0, 0.35, 0.1, 0.06), "ground": Color(0.05, 0.015, 0.01),
		"moon": Color(1.0, 0.35, 0.2), "stars": 0.15, "shape": "ashland", "ambient": "embers",
		"hazards": [0.3, 0.3, 0.4], "decay": 1.1, "dark": 0.22, "freq": 0.55,
	},
]
const FINAL_THEME := 6

var view := Vector2(720, 1280)
var ground_y := 1170.0
var light_pos := Vector2.ZERO
var light_heat := 1.0

var theme_index := 0
var _prev_index := 0
var _blend := 1.0
var _scroll := 0.0
var _t := 0.0
var _layers := []          # [tema][katman] -> {"h": PackedFloat32Array, "props": Array}
var _stars := []
var _ambient := []

## Tema değişince main.gd'ye haber verir (ekranda isim gösterilir)
signal theme_changed(theme_name: String)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7151
	for ti in THEMES.size():
		var per := []
		for li in 3:
			per.append(_gen_layer(rng, THEMES[ti]["shape"], li))
		_layers.append(per)
	for i in 90:
		_stars.append(Vector3(rng.randf() * TILE, rng.randf() * 0.62, rng.randf() * TAU))
	for i in 46:
		_ambient.append({"p": Vector2(randf() * 720.0, randf() * 1280.0), "v": Vector2.ZERO, "ph": randf() * TAU})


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
	# Son biyomdan (Kaynak) sonra dünya artık değişmez
	var idx := mini(int(m / THEME_LENGTH), THEMES.size() - 1)
	if idx != theme_index:
		_prev_index = theme_index
		theme_index = idx
		_blend = 0.0
		theme_changed.emit(current_name())


func _process(delta: float) -> void:
	_t += delta
	_blend = minf(1.0, _blend + delta / 2.5)
	_update_ambient(delta)
	queue_redraw()


# ------------------------------------------------------------ üretim

func _gen_layer(rng: RandomNumberGenerator, shape: String, li: int) -> Dictionary:
	var n := int(TILE / STEP)
	var h := PackedFloat32Array()
	h.resize(n + 1)
	var props := []
	var amp: float = [150.0, 110.0, 60.0][li]
	var k1 := rng.randi_range(2, 3)
	var k2 := rng.randi_range(4, 7)
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	for i in n + 1:
		var x := i * STEP
		var a := TAU * x / TILE
		h[i] = amp * (0.55 + 0.3 * sin(a * k1 + p1) + 0.15 * sin(a * k2 + p2))

	match shape:
		"mountains", "ashland":
			# Sivri tepeler; uzak katmanda karlı (kül diyarında kar yok)
			var peaks := []
			var count: int = [5, 7, 0][li]
			for p in count:
				peaks.append(Vector2(rng.randf() * TILE, amp * rng.randf_range(1.6, 2.6)))
			for i in n + 1:
				var x := i * STEP
				for pk: Vector2 in peaks:
					var d := absf(x - pk.x)
					d = minf(d, TILE - d)
					h[i] = maxf(h[i], pk.y - d * 1.1)
			if shape == "mountains":
				for pk: Vector2 in peaks:
					props.append({"type": "snow", "x": pk.x, "y": pk.y})
				if li == 2:
					_add_pines(rng, props, 26, 40.0, 110.0)
			elif li == 2:
				for c in 8:
					props.append({"type": "deadtree", "x": rng.randf() * TILE, "s": rng.randf_range(0.9, 1.4)})
		"pine":
			if li == 0:
				_add_pines(rng, props, 34, 90.0, 170.0)
			elif li == 1:
				_add_pines(rng, props, 26, 120.0, 220.0)
			else:
				_add_pines(rng, props, 14, 160.0, 300.0)
		"hills":
			# Bozkır: tek tük ağaç ve kaya
			if li >= 1:
				for p in [3, 4][li - 1]:
					props.append({"type": "tree", "x": rng.randf() * TILE, "s": rng.randf_range(0.7, 1.3) * (1.0 + li * 0.2)})
			if li == 2:
				for p in 10:
					props.append({"type": "grass", "x": rng.randf() * TILE, "s": rng.randf_range(0.6, 1.4)})
		"dunes":
			# yumuşak kum tepeleri ve kaktüsler
			for i in n + 1:
				var a := TAU * i * STEP / TILE
				h[i] = amp * (0.5 + 0.35 * sin(a * 2.0 + p1) + 0.1 * sin(a * 5.0 + p2))
			if li >= 1:
				for p in [5, 4][li - 1]:
					props.append({"type": "cactus", "x": rng.randf() * TILE, "s": rng.randf_range(0.7, 1.2) * (1.0 + (li - 1) * 0.5)})
		"swamp":
			# alçak, düz zemin; kuru ağaçlar ve sazlar
			for i in n + 1:
				h[i] *= 0.45
			if li >= 1:
				for p in [6, 5][li - 1]:
					props.append({"type": "deadtree", "x": rng.randf() * TILE, "s": rng.randf_range(0.8, 1.3) * (1.0 + (li - 1) * 0.45)})
			if li == 2:
				for p in 18:
					props.append({"type": "grass", "x": rng.randf() * TILE, "s": rng.randf_range(1.2, 2.2)})
		"ruins":
			for p in [9, 7, 5][li]:
				var w := rng.randf_range(26.0, 46.0) * (1.0 + li * 0.35)
				props.append({"type": "column", "x": rng.randf() * TILE, "w": w,
					"h": rng.randf_range(120.0, 300.0) * (1.0 + li * 0.25), "broken": rng.randf() < 0.5})
			if li == 1:
				props.append({"type": "arch", "x": rng.randf() * TILE, "r": rng.randf_range(80.0, 120.0)})
	return {"h": h, "props": props}


func _add_pines(rng: RandomNumberGenerator, props: Array, count: int, hmin: float, hmax: float) -> void:
	for p in count:
		props.append({"type": "pine", "x": rng.randf() * TILE, "h": rng.randf_range(hmin, hmax)})


# ------------------------------------------------------------ çizim

func _col(key: String) -> Color:
	var a: Color = THEMES[_prev_index][key]
	var b: Color = THEMES[theme_index][key]
	return a.lerp(b, _blend)


## Bu dünyanın şu anki ağırlığı (geçiş sırasında 0..1)
func _theme_w(theme_name: String) -> float:
	var w := 0.0
	if THEMES[theme_index]["name"] == theme_name:
		w += _blend
	if THEMES[_prev_index]["name"] == theme_name:
		w += 1.0 - _blend
	return minf(w, 1.0)


func _layer_col(li: int) -> Color:
	var a: Color = THEMES[_prev_index]["layers"][li]
	var b: Color = THEMES[theme_index]["layers"][li]
	return a.lerp(b, _blend)


func _draw() -> void:
	# Gökyüzü
	var top := _col("sky_top")
	var bot := _col("sky_bot")
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(view.x, 0), Vector2(view.x, ground_y), Vector2(0, ground_y)]),
		PackedColorArray([top, top, bot, bot]))

	# Yıldızlar
	var sa0: float = THEMES[_prev_index]["stars"]
	var sa1: float = THEMES[theme_index]["stars"]
	var star_a := lerpf(sa0, sa1, _blend)
	for s: Vector3 in _stars:
		var x := fposmod(s.x - _scroll * 0.02, TILE)
		if x > view.x:
			continue
		var tw := 0.5 + 0.5 * sin(_t * 1.7 + s.z * 3.0)
		draw_rect(Rect2(x, s.y * ground_y, 2, 2), Color(1, 1, 1, star_a * (0.25 + tw * 0.55)))

	# Ay (Çöl'de ay ufukta, büyük ve puslu: onu sky_fx çizer)
	var moon := _col("moon")
	var mp := Vector2(view.x * 0.78, ground_y * 0.16)
	var ma := 1.0 - _theme_w("Çöl")
	for i in 5:
		draw_circle(mp, 46.0 + i * 26.0, Color(moon.r, moon.g, moon.b, 0.03 * ma))
	draw_circle(mp, 40.0, Color(moon.r, moon.g, moon.b, 0.9 * ma))
	draw_circle(mp + Vector2(12, -6), 36.0, Color(top.r, top.g, top.b, 0.55 * ma))

	# Dünyaya özel gök olayları (geçişte eskisi söner, yenisi belirir)
	if _blend < 1.0:
		SkyFx.draw_sky(self, THEMES[_prev_index]["name"], view, ground_y, _t, _scroll, 1.0 - _blend)
	SkyFx.draw_sky(self, THEMES[theme_index]["name"], view, ground_y, _t, _scroll, _blend)

	# Siluet katmanları (uzaktan yakına), aralarında sis
	var bases := [ground_y - 330.0, ground_y - 150.0, ground_y + 6.0]
	for li in 3:
		var off: float = _scroll * PARALLAX[li]
		var col := _layer_col(li)
		if _blend < 1.0:
			_draw_layer(_layers[_prev_index][li], bases[li], off, Color(col, 1.0 - _blend), THEMES[_prev_index]["shape"])
			_draw_layer(_layers[theme_index][li], bases[li], off, Color(col, _blend), THEMES[theme_index]["shape"])
		else:
			_draw_layer(_layers[theme_index][li], bases[li], off, col, THEMES[theme_index]["shape"])
		_draw_fog(li, bases[li])
	SkyFx.draw_transition(self, view, ground_y, _blend, THEMES[theme_index]["moon"])

	# Ateşin sıcak ışığı ortamı boyar
	var lr := 460.0 * (0.5 + light_heat * 0.5)
	for i in 6:
		draw_circle(light_pos, lr * (1.0 - i * 0.15), Color(1.0, 0.45, 0.15, 0.018 + light_heat * 0.012))

	# Zemin
	var g := _col("ground")
	draw_rect(Rect2(0, ground_y, view.x, view.y - ground_y + 40.0), g)
	draw_line(Vector2(0, ground_y), Vector2(view.x, ground_y), Color(0.55, 0.28, 0.14, 0.35), 2.0)
	var x := -fposmod(_scroll, 80.0)
	while x < view.x:
		var d := absf(x - light_pos.x)
		var a := clampf(1.0 - d / 500.0, 0.05, 1.0) * 0.35
		draw_line(Vector2(x, ground_y + 16), Vector2(x + 30, ground_y + 16), Color(0.6, 0.3, 0.15, a), 2.0)
		draw_line(Vector2(x + 44, ground_y + 38), Vector2(x + 58, ground_y + 38), Color(0.6, 0.3, 0.15, a * 0.6), 2.0)
		x += 80.0
	if _blend < 1.0:
		SkyFx.draw_ground(self, THEMES[_prev_index]["name"], view, ground_y, _t, _scroll, 1.0 - _blend, light_pos.x)
	SkyFx.draw_ground(self, THEMES[theme_index]["name"], view, ground_y, _t, _scroll, _blend, light_pos.x)

	_draw_ambient()


func _draw_layer(data: Dictionary, base: float, off: float, col: Color, shape: String) -> void:
	var h: PackedFloat32Array = data["h"]
	var o := fposmod(off, TILE)
	for rep in 2:
		var x0 := -o + rep * TILE
		if x0 > view.x or x0 + TILE < 0.0:
			continue
		# Sırt çizgisi ile zemin arası şerit üçgenlerle doğrudan çizilir.
		# (draw_colored_polygon her karede üçgenleme yapar; bazı cihazlarda çökmeye yol açtı.)
		var bottom := ground_y + 40.0
		var pts := PackedVector2Array()
		var idx := PackedInt32Array()
		for i in h.size():
			var x := x0 + i * STEP
			var y := minf(base - h[i], bottom - 1.0)
			pts.append(Vector2(x, y))
			pts.append(Vector2(x, bottom))
			if i > 0:
				var k := (i - 1) * 2
				idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, PackedColorArray([col]))
		for pr: Dictionary in data["props"]:
			var px: float = x0 + pr["x"]
			if px < -200.0 or px > view.x + 200.0:
				continue
			var gy := base - _height_at(h, pr["x"]) + 6.0
			match pr["type"]:
				"pine":
					_draw_pine(px, gy, pr["h"], col)
				"snow":
					var sy: float = base - pr["y"]
					var c := Color(0.85, 0.9, 1.0, col.a * 0.55)
					draw_colored_polygon(PackedVector2Array([Vector2(px, sy), Vector2(px + 34, sy + 30), Vector2(px + 14, sy + 24),
						Vector2(px, sy + 36), Vector2(px - 12, sy + 26), Vector2(px - 34, sy + 30)]), c)
				"tree":
					_draw_tree(px, gy, pr["s"], col)
				"grass":
					var s: float = pr["s"]
					for k in 5:
						draw_line(Vector2(px + k * 4, gy), Vector2(px + k * 4 + (k - 2) * 3 * s, gy - (14 + k % 3 * 6) * s), col, 2.0)
				"cactus":
					_draw_cactus(px, gy, pr["s"], col)
				"deadtree":
					_draw_deadtree(px, gy, pr["s"], col)
				"column":
					_draw_column(px, gy, pr["w"], pr["h"], pr["broken"], col)
				"arch":
					var r: float = pr["r"]
					draw_rect(Rect2(px - r - 18, gy - r * 1.4, 26, r * 1.4), col)
					draw_rect(Rect2(px + r - 8, gy - r * 1.4, 26, r * 1.4), col)
					draw_arc(Vector2(px + 5, gy - r * 1.4), r + 4, PI, TAU, 24, col, 26.0)


func _height_at(h: PackedFloat32Array, x: float) -> float:
	var i := clampi(int(x / STEP), 0, h.size() - 2)
	var f := (x - i * STEP) / STEP
	return lerpf(h[i], h[i + 1], f)


func _draw_pine(x: float, gy: float, ht: float, col: Color) -> void:
	var w := ht * 0.36
	draw_rect(Rect2(x - ht * 0.03, gy - ht * 0.15, ht * 0.06, ht * 0.16), col)
	for tier in 3:
		var tb := gy - ht * (0.12 + tier * 0.26)
		var tw := w * (1.0 - tier * 0.25)
		var tt := tb - ht * 0.42
		draw_primitive(PackedVector2Array([Vector2(x - tw, tb), Vector2(x + tw, tb), Vector2(x, tt)]), PackedColorArray([col, col, col]), PackedVector2Array())


func _draw_tree(x: float, gy: float, s: float, col: Color) -> void:
	# Bozkırda tek, yamuk ağaç
	draw_line(Vector2(x, gy), Vector2(x + 8 * s, gy - 70 * s), col, 7.0 * s)
	draw_line(Vector2(x + 6 * s, gy - 50 * s), Vector2(x - 26 * s, gy - 84 * s), col, 4.0 * s)
	draw_line(Vector2(x + 8 * s, gy - 70 * s), Vector2(x + 34 * s, gy - 96 * s), col, 4.0 * s)
	for c: Vector2 in [Vector2(-26, -88), Vector2(10, -96), Vector2(36, -100), Vector2(-6, -110)]:
		draw_circle(Vector2(x, gy) + c * s, 22.0 * s, col)


func _draw_cactus(x: float, gy: float, s: float, col: Color) -> void:
	var w := 14.0 * s
	var h := 110.0 * s
	draw_rect(Rect2(x - w * 0.5, gy - h, w, h), col)
	draw_circle(Vector2(x, gy - h), w * 0.5, col)
	# kollar
	draw_rect(Rect2(x - w * 2.0, gy - h * 0.55, w * 1.5, w * 0.8), col)
	draw_rect(Rect2(x - w * 2.0, gy - h * 0.8, w * 0.8, h * 0.3), col)
	draw_circle(Vector2(x - w * 1.6, gy - h * 0.8), w * 0.4, col)
	draw_rect(Rect2(x + w * 0.5, gy - h * 0.42, w * 1.3, w * 0.8), col)
	draw_rect(Rect2(x + w * 1.1, gy - h * 0.62, w * 0.8, h * 0.22), col)
	draw_circle(Vector2(x + w * 1.5, gy - h * 0.62), w * 0.4, col)


func _draw_deadtree(x: float, gy: float, s: float, col: Color) -> void:
	var top := Vector2(x + 6 * s, gy - 120 * s)
	draw_line(Vector2(x, gy), top, col, 6.0 * s)
	draw_line(Vector2(x + 3 * s, gy - 60 * s), Vector2(x - 34 * s, gy - 98 * s), col, 3.0 * s)
	draw_line(Vector2(x - 20 * s, gy - 84 * s), Vector2(x - 26 * s, gy - 112 * s), col, 2.0 * s)
	draw_line(Vector2(x + 5 * s, gy - 90 * s), Vector2(x + 38 * s, gy - 118 * s), col, 3.0 * s)
	draw_line(top, top + Vector2(-12 * s, -22 * s), col, 2.0 * s)
	draw_line(top, top + Vector2(14 * s, -16 * s), col, 2.0 * s)


func _draw_column(x: float, gy: float, w: float, ht: float, broken: bool, col: Color) -> void:
	if broken:
		draw_colored_polygon(PackedVector2Array([Vector2(x, gy), Vector2(x + w, gy), Vector2(x + w, gy - ht * 0.8),
			Vector2(x + w * 0.6, gy - ht * 0.68), Vector2(x + w * 0.3, gy - ht), Vector2(x, gy - ht * 0.86)]), col)
	else:
		draw_rect(Rect2(x, gy - ht, w, ht), col)
		draw_rect(Rect2(x - w * 0.18, gy - ht - 12, w * 1.36, 14), col)
	draw_rect(Rect2(x - w * 0.15, gy - 10, w * 1.3, 10), col)


func _draw_fog(li: int, base: float) -> void:
	var f := _col("fog")
	var speed: float = PARALLAX[li] * 1.3
	for k in 4:
		var x := fposmod(k * 420.0 - _scroll * speed - _t * 12.0, view.x + 600.0) - 300.0
		draw_set_transform(Vector2(x, base - 20.0 + sin(_t * 0.3 + k) * 14.0), 0.0, Vector2(3.2, 0.7))
		draw_circle(Vector2.ZERO, 90.0, f)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------ ortam parçacıkları

func _update_ambient(delta: float) -> void:
	var kind: String = THEMES[theme_index]["ambient"]
	for a: Dictionary in _ambient:
		var p: Vector2 = a["p"]
		a["ph"] = a["ph"] + delta
		var ph: float = a["ph"]
		match kind:
			"firefly":
				p += Vector2(sin(ph * 0.9) * 22.0 - 30.0, cos(ph * 1.3) * 16.0) * delta
			"dust":
				p += Vector2(-260.0 - sin(ph) * 60.0, sin(ph * 2.0) * 20.0) * delta
			"snow":
				p += Vector2(-70.0 + sin(ph * 1.5) * 30.0, 70.0) * delta
			"embers":
				p += Vector2(-60.0 + sin(ph * 2.0) * 25.0, -55.0) * delta
		if p.x < -20.0:
			p.x += view.x + 40.0
		if p.y > ground_y:
			p.y = 0.0
		if p.y < 0.0:
			p.y = ground_y
		a["p"] = p


func _draw_ambient() -> void:
	var kind: String = THEMES[theme_index]["ambient"]
	var fade := _blend
	for a: Dictionary in _ambient:
		var p: Vector2 = a["p"]
		var ph: float = a["ph"]
		match kind:
			"firefly":
				var b := maxf(0.0, sin(ph * 2.2))
				draw_circle(p, 6.0, Color(0.8, 1.0, 0.4, 0.12 * b * fade))
				draw_circle(p, 2.0, Color(0.9, 1.0, 0.6, 0.8 * b * fade))
			"dust":
				draw_line(p, p + Vector2(14, 0), Color(0.9, 0.6, 0.45, 0.18 * fade), 1.5)
			"snow":
				draw_circle(p, 2.2, Color(0.95, 0.97, 1.0, 0.55 * fade))
			"embers":
				var b := 0.5 + 0.5 * sin(ph * 5.0)
				draw_rect(Rect2(p, Vector2(3, 3)), Color(1.0, 0.5, 0.15, (0.3 + 0.4 * b) * fade))
