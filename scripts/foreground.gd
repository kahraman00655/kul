extends Node2D
## Ön plan: derinlik hissi için en öndeki katman (oyun alanının altında, arayüzün arkasında).
## - Ateşin zemine düşen sıcak ışık havuzu
## - Kameraya yakın, hızlı kayan koyu ot ve eğrelti siluetleri; ateşe yakın olanların kenarı ışıklanır
## - Havada süzülen, odak dışı büyük kor bokehleri
## Oynanışı etkilemez. Pil tasarrufunda bokehler kapanır.

const TILE := 1440.0
const PARALLAX := 1.35
## Dünyaya göre ön plan bitkileri / taşları: her satır, 4 tohum türünün o dünyadaki karşılığı
## 0-1 sivri ot, 2 eğrelti, 3 çalı, 4 başaklı ot, 5 kaya, 6 kuru çalı, 7 saz/kamış, 8 kar tümseği, 9 moloz, 10 sivri kaya
const KINDS := [[0, 1, 2, 3], [4, 0, 4, 6], [5, 6, 0, 5], [7, 7, 2, 0], [8, 6, 8, 5], [9, 0, 2, 9], [10, 10, 6, 10]]
static var world := 0   # backdrop her kare yazar

var view := Vector2(720, 1280)
var ground_y := 1170.0
var light_x := 300.0
var light_y := 600.0
var heat := 1.0
var tint := Color(0.02, 0.02, 0.02)   # dünyanın zemin rengi (backdrop verir)
var low_power := false
var _scroll := 0.0
var _t := 0.0
var _blades: Array = []   # {x, h, w, lean, kind}
## 2.13: bütün ön plan tek çizim çağrısında (eskiden ot/taş başına onlarca çağrı)
const Tris := preload("res://scripts/tris2d.gd")
var _tr := Tris.new()
var _bokeh: Array = []    # {p: Vector2, r, v: Vector2, a}


func _ready() -> void:
	z_index = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	var x := 0.0
	while x < TILE:
		var kind := rng.randi() % 4
		# Uzun otlar zemin çizgisini biraz aşar (derinlik), çalılar alçak kalır
		var tall := rng.randf() < 0.45 and kind != 3
		_blades.append({"x": x, "h": (rng.randf_range(1.0, 1.35) if tall else rng.randf_range(0.35, 0.7)), "w": rng.randf_range(10.0, 22.0), "lean": rng.randf_range(-0.3, 0.3), "kind": kind, "ph": rng.randf() * TAU})
		x += rng.randf_range(30.0, 90.0)
	for i in 4:
		_bokeh.append({"p": Vector2(rng.randf() * view.x, rng.randf_range(200.0, ground_y - 80.0)), "r": rng.randf_range(10.0, 26.0), "v": Vector2(rng.randf_range(-40.0, -15.0), rng.randf_range(-22.0, -8.0)), "a": rng.randf_range(0.05, 0.12)})


func scroll(dx: float) -> void:
	_scroll += dx * PARALLAX
	for b: Dictionary in _bokeh:
		var p: Vector2 = b["p"]
		b["p"] = p + Vector2(-dx * 0.6, 0.0)


func _process(delta: float) -> void:
	_t += delta
	for b: Dictionary in _bokeh:
		var p: Vector2 = b["p"] + Vector2(b["v"]) * delta
		if p.x < -40.0 or p.y < 120.0:
			p = Vector2(view.x + randf_range(10.0, 160.0), randf_range(ground_y * 0.45, ground_y - 60.0))
		b["p"] = p
	queue_redraw()


func _draw() -> void:
	var h := clampf(heat, 0.0, 1.0)
	# 1) zemindeki ışık havuzu: ateş yere yaklaştıkça güçlenir
	var near := clampf(1.0 - (ground_y - light_y) / 800.0, 0.3, 1.0)
	var pool := h * near
	for i in 5:
		var rx := (240.0 - i * 40.0) * (0.7 + 0.3 * h)
		_ellipse(Vector2(light_x, ground_y + 6.0), rx, rx * 0.12, Color(1.0, 0.55, 0.2, 0.06 * pool))
	_ellipse(Vector2(light_x, ground_y + 2.0), 70.0 * (0.6 + 0.4 * h), 7.0, Color(1.0, 0.75, 0.4, 0.18 * pool))
	# 2) ön plan otları
	var base := view.y + 4.0
	var dark := Color(tint.r * 0.5, tint.g * 0.5, tint.b * 0.5, 1.0)
	var off := fposmod(_scroll, TILE)
	for rep in 2:
		for b: Dictionary in _blades:
			var x: float = b["x"] - off + rep * TILE
			if x < -60.0 or x > view.x + 60.0:
				continue
			var d := absf(x - light_x)
			var lit := clampf(1.0 - d / 420.0, 0.0, 1.0) * h
			var sway := sin(_t * 1.6 + float(b["ph"]) + x * 0.01) * 0.12
			var kind: int = KINDS[clampi(world, 0, KINDS.size() - 1)][int(b["kind"])]
			_blade(Vector2(x, base), float(b["h"]) * (base - ground_y + 20.0), float(b["w"]), float(b["lean"]) + sway, kind, dark, lit)
	# 3) odak dışı kor bokehleri
	if low_power:
		_tr.emit(self)
		return
	for b: Dictionary in _bokeh:
		var p: Vector2 = b["p"]
		var tw := 0.7 + 0.3 * sin(_t * 2.0 + p.x * 0.05)
		var r: float = b["r"]
		# Yumuşak kenarlı (sert disk değil): dıştan içe artan saydam halkalar
		var a: float = float(b["a"]) * 0.55 * tw * (0.5 + 0.5 * h)
		for k in 3:
			_tr.circle(p, r * (1.0 - k * 0.28), Color(1.0, 0.62 + 0.06 * k, 0.28, a * 0.45))
	_tr.emit(self)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := i * TAU / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	_tr.colored_polygon(pts, col)


func _blade(p: Vector2, ht: float, w: float, lean: float, kind: int, col: Color, lit: float) -> void:
	var rim := Color(1.0, 0.55, 0.22, 0.55 * lit)
	match kind:
		0, 1:
			# sivri ot demeti: 3 yaprak
			for k in 3:
				var kk := float(k - 1)
				var tip := p + Vector2((lean + kk * 0.35) * ht, -ht * (1.0 - absf(kk) * 0.25))
				var pts := PackedVector2Array([p + Vector2(-w * 0.35 + kk * 4.0, 0), tip, p + Vector2(w * 0.35 + kk * 4.0, 0)])
				_tr.colored_polygon(pts, col)
				if lit > 0.02:
					_tr.line(p + Vector2(kk * 4.0, -2.0), tip, rim, 1.5, true)
		2:
			# eğrelti: kavisli sap, yanlarda yapraklar
			var prev := p
			for k in 6:
				var f := (k + 1) / 6.0
				var q := p + Vector2(lean * ht * f * f * 1.6 + f * w, -ht * 1.2 * f)
				_tr.line(prev, q, col, 3.0)
				var side := Vector2(10.0 * (1.0 - f) + 4.0, 3.0)
				_tr.colored_polygon(PackedVector2Array([q, q + Vector2(-side.x, side.y - 8.0), q + Vector2(-2, 4)]), col)
				_tr.colored_polygon(PackedVector2Array([q, q + Vector2(side.x, side.y - 8.0), q + Vector2(2, 4)]), col)
				prev = q
			if lit > 0.02:
				_tr.line(p, prev, rim, 1.5, true)
		4:
			# başaklı uzun ot: rüzgârla eğilen ince saplar
			for k in 4:
				var kk := float(k) - 1.5
				var tip := p + Vector2((lean * 1.3 + kk * 0.18) * ht, -ht * (1.05 - absf(kk) * 0.12))
				_tr.line(p + Vector2(kk * 3.0, 0), tip, col, 2.0, true)
				var d := (tip - p).normalized()
				_tr.line(tip, tip - d * 12.0, col, 4.0, true)
				if lit > 0.02:
					_tr.line(tip, tip - d * 12.0, rim, 1.2, true)
		5, 9, 10:
			# kaya / moloz / sivri volkan kayası
			var s := ht * (0.45 if kind == 5 else (0.35 if kind == 9 else 0.42))
			var pts: PackedVector2Array
			if kind == 10:
				pts = PackedVector2Array([p + Vector2(-s, 0), p + Vector2(-s * 0.7, -s * 0.6), p + Vector2(-s * 0.1, -s * 0.95), p + Vector2(s * 0.6, -s * 0.55), p + Vector2(s, 0)])
			elif kind == 9:
				pts = PackedVector2Array([p + Vector2(-s, 0), p + Vector2(-s * 0.9, -s * 0.8), p + Vector2(s * 0.7, -s * 0.9), p + Vector2(s, 0)])
			else:
				pts = PackedVector2Array([p + Vector2(-s, 0), p + Vector2(-s * 0.8, -s * 0.55), p + Vector2(-s * 0.2, -s * 0.85), p + Vector2(s * 0.6, -s * 0.7), p + Vector2(s, 0)])
			_tr.polygon(pts, PackedColorArray([col, col, col, col, col].slice(0, pts.size())))
			var edge := Color(1.0, 0.4, 0.12, 0.35) if kind == 10 else rim
			if lit > 0.02 or kind == 10:
				_tr.polyline(pts.slice(1, pts.size() - 1), Color(edge, maxf(edge.a, rim.a)), 1.6, true)
		6:
			# kuru çalı: dikenli ince dallar
			for k in 7:
				var a := -PI * 0.5 + (k - 3) * 0.3 + lean * 0.5
				var l := ht * (0.45 + float((k * 5) % 4) * 0.1)
				_tr.line(p, p + Vector2(cos(a), sin(a)) * l, col, 2.0, true)
		7:
			# saz ve su kamışı (kahverengi başlı)
			for k in 4:
				var kk := float(k) - 1.5
				var tip := p + Vector2((lean + kk * 0.12) * ht, -ht * (1.15 - absf(kk) * 0.15))
				_tr.line(p + Vector2(kk * 4.0, 0), tip, col, 2.5, true)
				if k == 1 or k == 3:
					var d := (tip - p).normalized()
					_tr.line(tip - d * 6.0, tip - d * 24.0, col, 7.0, true)
				if lit > 0.02:
					_tr.line(p + Vector2(kk * 4.0, -2.0), tip, rim, 1.2, true)
		8:
			# kar tümseği: açık mavi-beyaz, sırtı parlak
			var sc := Color(0.32, 0.38, 0.52)
			_tr.circle(p + Vector2(0, ht * 0.15), ht * 0.55, sc)
			_tr.circle(p + Vector2(-ht * 0.45, ht * 0.25), ht * 0.4, sc)
			_tr.arc(p + Vector2(0, ht * 0.15), ht * 0.55, PI * 1.15, PI * 1.85, 12, Color(0.8, 0.88, 1.0, 0.35), 2.0, true)
		_:
			# yuvarlak çalı
			_tr.circle(p + Vector2(0, -ht * 0.25), ht * 0.42, col)
			_tr.circle(p + Vector2(-ht * 0.3, -ht * 0.12), ht * 0.3, col)
			_tr.circle(p + Vector2(ht * 0.32, -ht * 0.1), ht * 0.32, col)
			if lit > 0.02:
				_tr.arc(p + Vector2(0, -ht * 0.25), ht * 0.42, PI * 1.1, PI * 1.9, 12, rim, 2.0, true)
