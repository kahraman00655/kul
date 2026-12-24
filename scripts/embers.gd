extends Node2D
## Kor tozları: odunların arasında akan küçük ışık dizileri (dalga, yay, merdiven).
## Toplaması kolay ve sürekli: ekran hiç boş kalmaz, her biri küçük bir ses ve parıltı verir.
## main.gd konumları kaydırır, çarpışmayı denetler; bu düğüm yalnızca çizer.

var dots: Array = []        # [pos: Vector2, phase: float, gold: bool]
var pops: Array = []        # toplanan tozun kısa parlaması: [pos, life]
var orbs: Array = []        # kor yumağı: dokununca patlar, [pos, phase]
var flyers: Array = []      # patlamadan alevin içine uçan kıvılcımlar: [pos, vel, life]
var flashes: Array = []     # patlama halkası: [pos, life]
var target := Vector2.ZERO  # alevin konumu (main.gd her kare yazar)
var rush := 0.0             # hız akışı (hız çizgileri için)
var view := Vector2(720, 1280)
var _lines: Array = []      # hız çizgileri: [pos, len]
var _t := 0.0
var spawned := 0            # üretilen toz sayısı (yumak 14 sayılır; hedef ölçümü ve testler için)
var glow := 1.0             # gece bölümünde kor tozları daha çok parlar
var bursts: Array = []      # yakıt yutulunca kısa ışık patlaması: [pos, life, big]
const FxTex := preload("res://scripts/fx_tex.gd")
const Tris := preload("res://scripts/tris2d.gd")
var _tr := Tris.new()
var _q := 2


func _ready() -> void:
	_q = FxTex.quality(self)


func clear() -> void:
	dots.clear()
	pops.clear()
	orbs.clear()
	flyers.clear()
	flashes.clear()
	bursts.clear()


func add_orb(at: Vector2) -> void:
	orbs.append([at, randf() * TAU])
	spawned += 14


## Kor yumağı patlar: kıvılcımlar dışa saçılır, sonra alevin içine çekilir
func burst(at: Vector2, n: int) -> void:
	flashes.append([at, 0.45])
	for i in n:
		var a := TAU * float(i) / float(n) + randf() * 0.3
		flyers.append([at, Vector2.from_angle(a) * randf_range(260.0, 520.0), 0.0])


## Yakıt yutulunca: parçaları kısa bir yay çizip alevin içine akar (sadece görsel)
func suck(at: Vector2, n: int) -> void:
	bursts.append([at, 0.32, n >= 10])
	for i in n:
		var a := TAU * float(i) / float(n) + randf() * 0.5
		flyers.append([at + Vector2.from_angle(a) * 10.0, Vector2.from_angle(a) * randf_range(120.0, 220.0), 0.1])


func add_line(start: Vector2, count: int, gap: float, shape: int, amp: float, gold := false) -> void:
	spawned += count
	for i in count:
		var k := float(i) / maxf(1.0, count - 1.0)
		var y := start.y
		match shape:
			0:  # dalga
				y += sin(k * TAU) * amp
			1:  # yay
				y -= sin(k * PI) * amp
			2:  # yükselen
				y -= (k - 0.5) * amp * 1.6
			_:  # düz
				pass
		dots.append([Vector2(start.x + i * gap, y), randf() * TAU, gold])


func scroll(dx: float) -> void:
	for d in dots:
		d[0].x -= dx
	dots = dots.filter(func(d: Array) -> bool: return d[0].x > -40.0)
	for o in orbs:
		o[0].x -= dx
	orbs = orbs.filter(func(o: Array) -> bool: return o[0].x > -60.0)
	for l in _lines:
		l[0].x -= dx * 2.2
	_lines = _lines.filter(func(l: Array) -> bool: return l[0].x + l[1] > -10.0)


func pop(at: Vector2) -> void:
	pops.append([at, 0.3])


func _process(delta: float) -> void:
	_t += delta
	for p in pops:
		p[1] -= delta
	pops = pops.filter(func(p: Array) -> bool: return p[1] > 0.0)
	for f in flashes:
		f[1] -= delta
	flashes = flashes.filter(func(f: Array) -> bool: return f[1] > 0.0)
	for b in bursts:
		b[1] -= delta
	bursts = bursts.filter(func(b: Array) -> bool: return b[1] > 0.0)
	# Uçan kıvılcımlar: önce saçılır, sonra hızla aleve çekilir
	for f in flyers:
		f[2] += delta
		var to: Vector2 = target - f[0]
		var pull := clampf((f[2] - 0.12) * 5.0, 0.0, 1.0)
		f[1] = f[1].lerp(to.normalized() * 1400.0, minf(1.0, delta * (2.0 + 10.0 * pull)))
		f[0] += f[1] * delta
	flyers = flyers.filter(func(f: Array) -> bool: return f[2] < 1.4 and f[0].distance_to(target) > 26.0)
	# Hız çizgileri: akış hızlandıkça ekranda rüzgâr çizgileri
	if rush > 0.14 and randf() < rush * 1.2:
		_lines.append([Vector2(view.x + 20.0, randf_range(120.0, view.y - 200.0)), randf_range(60.0, 160.0) * (0.6 + rush * 3.0)])
	queue_redraw()


func _draw() -> void:
	var e := PackedVector2Array()
	for l in _lines:
		draw_line(l[0], l[0] + Vector2(l[1], 0), Color(1.0, 0.9, 0.7, clampf(rush * 2.2, 0.0, 0.35)), 2.0)
	for o in orbs:
		var p: Vector2 = o[0]
		var tw := 0.8 + 0.2 * sin(_t * 9.0 + o[1])
		FxTex.glow(self, p, 64.0 * tw, Color(1.0, 0.5, 0.15, 0.45))
		FxTex.glow(self, p, 34.0, Color(1.0, 0.75, 0.35, 0.6))
		draw_circle(p, 16.0, Color(1.0, 0.62, 0.22))
		draw_circle(p + Vector2(-2, -2), 12.0, Color(1.0, 0.82, 0.42))
		draw_circle(p + Vector2(-2.5, -2.5), 7.5 * tw, Color(1.0, 0.98, 0.88))
		# İçinde dönen alev girdabı
		var sw: float = _t * 3.0 + float(o[1])
		draw_arc(p, 11.0, sw, sw + 2.2, 10, Color(1.0, 0.5, 0.15, 0.7), 2.0, true)
		draw_arc(p, 11.0, sw + PI, sw + PI + 2.2, 10, Color(1.0, 0.5, 0.15, 0.7), 2.0, true)
		for j in 6:
			var a: float = _t * 2.5 + TAU * j / 6.0 + float(o[1])
			var sp := p + Vector2.from_angle(a) * 27.0
			if _q > 0:
				# Arkasında kısa iz bırakan uydu kıvılcımlar
				draw_arc(p, 27.0, a - 0.45, a, 5, Color(1.0, 0.75, 0.35, 0.45), 2.0, true)
			draw_circle(sp, 3.5, Color(1.0, 0.9, 0.55))
			draw_circle(sp, 1.6, Color(1, 1, 1))
	for f in flashes:
		var k: float = f[1] / 0.45
		FxTex.glow(self, f[0], 50.0 + (1.0 - k) * 130.0, Color(1.0, 0.8, 0.4, 0.4 * k))
		draw_arc(f[0], 20.0 + (1.0 - k) * 150.0, 0.0, TAU, 32, Color(1.0, 0.9, 0.6, k), 4.0 * k + 1.0, true)
	for b in bursts:
		# Yakıt yutuldu: beyaz çekirdek, dışa koşan ışık hüzmeleri, genişleyen halka
		var k: float = b[1] / 0.32
		var big: bool = b[2]
		var R := (46.0 if big else 32.0)
		var pb: Vector2 = b[0]
		FxTex.glow(self, pb, R * (1.4 - 0.6 * k) * 1.4, Color(1.0, 0.85, 0.5, 0.7 * k))
		draw_arc(pb, R * (1.6 - k), 0.0, TAU, 24, Color(1.0, 0.92, 0.7, 0.9 * k), 1.5 + 3.0 * k, true)
		if _q > 0:
			var nr := 10 if big else 7
			for i in nr:
				var a := TAU * i / float(nr) + float(b[0].x) * 0.01
				var d := Vector2.from_angle(a)
				var r0 := R * (1.0 - k) * 0.9 + 6.0
				var r1 := r0 + R * 0.7 * k + 6.0
				draw_primitive(PackedVector2Array([pb + d * r0 + d.orthogonal() * 2.5 * k, pb + d * r1, pb + d * r0 - d.orthogonal() * 2.5 * k]),
					PackedColorArray([Color(1.0, 0.8, 0.4, k), Color(1, 1, 0.9, 0.0), Color(1.0, 0.8, 0.4, k)]), e)
	# Uçan kıvılcımlar ve kor tozları türüne göre gruplanır (iz, hale, çekirdek): her grup tek
	# çizim çağrısı. Eskiden her biri 3-4 ayrı çağrıydı; görünüm aynı (çekirdekler halelerin üstünde).
	for f in flyers:
		var v: Vector2 = f[1]
		var p: Vector2 = f[0]
		var tail := p - v * 0.03
		var n := v.normalized().orthogonal() * 3.5
		draw_primitive(PackedVector2Array([p + n, tail, p - n]), PackedColorArray([Color(1.0, 0.75, 0.3, 0.85), Color(1.0, 0.5, 0.15, 0.0), Color(1.0, 0.75, 0.3, 0.85)]), e)
	if _q > 0:
		for f in flyers:
			FxTex.glow(self, f[0], 11.0, Color(1.0, 0.75, 0.35, 0.6))
	for f in flyers:
		_tr.circle(f[0], 3.8, Color(1.0, 0.96, 0.8))
	_tr.emit(self)
	for d in dots:
		var p: Vector2 = d[0]
		var tw := 0.75 + 0.25 * sin(_t * 6.0 + d[1])
		if d[2]:
			FxTex.glow(self, p, 26.0 * tw, Color(1.0, 0.85, 0.3, 0.5))
		else:
			FxTex.glow(self, p, 18.0 * tw * glow, Color(1.0, 0.55, 0.15, 0.6 * minf(glow, 1.4)))
	var gold := false
	for d in dots:
		var p: Vector2 = d[0]
		var tw := 0.75 + 0.25 * sin(_t * 6.0 + d[1])
		if d[2]:
			# Altın rota: daha büyük, sarı-beyaz, yıldız gibi parlar
			gold = true
			_tr.circle(p, 9.0, Color(1.0, 0.78, 0.25, 1.0))
			_tr.circle(p + Vector2(-1, -1), 6.5, Color(1.0, 0.92, 0.5, 1.0))
			_tr.circle(p + Vector2(-1, -1), 3.5 * tw, Color(1.0, 1.0, 0.95))
			continue
		_tr.circle(p, 6.5, Color(1.0, 0.62, 0.22, 0.95))
		_tr.circle(p + Vector2(-0.8, -0.8), 4.6, Color(1.0, 0.82, 0.4))
		_tr.circle(p + Vector2(-0.8, -0.8), 2.6 * tw, Color(1.0, 0.98, 0.86))
	_tr.emit(self)
	if gold:
		for d in dots:
			if not d[2]:
				continue
			var p: Vector2 = d[0]
			var tw := 0.75 + 0.25 * sin(_t * 6.0 + d[1])
			var r := 13.0 + 4.0 * tw
			var w := 1.8
			draw_primitive(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(0, -w), p + Vector2(r, 0), p + Vector2(0, w)]), PackedColorArray([Color(1.0, 0.97, 0.75, 0.8)]), e)
			draw_primitive(PackedVector2Array([p + Vector2(0, -r), p + Vector2(w, 0), p + Vector2(0, r), p + Vector2(-w, 0)]), PackedColorArray([Color(1.0, 0.97, 0.75, 0.8)]), e)
		for d in dots:
			if d[2] and d.size() > 3:
				# Riskli rota tozu: kızıl halka, iki kat değerli
				var tw := 0.75 + 0.25 * sin(_t * 6.0 + d[1])
				_tr.arc(d[0], 15.0 + 2.0 * tw, 0.0, TAU, 20, Color(1.0, 0.42, 0.2, 0.85), 2.5, true)
		_tr.emit(self)
	for q in pops:
		var f: float = q[1] / 0.3
		FxTex.glow(self, q[0], 14.0 + (1.0 - f) * 16.0, Color(1.0, 0.8, 0.4, 0.5 * f))
		draw_arc(q[0], 8.0 + (1.0 - f) * 22.0, 0.0, TAU, 18, Color(1.0, 0.85, 0.5, f), 2.0, true)
		if _q > 0:
			for i in 4:
				var a := PI * 0.25 + TAU * i / 4.0
				draw_circle(q[0] + Vector2.from_angle(a) * (6.0 + (1.0 - f) * 26.0), 2.0 * f, Color(1.0, 0.95, 0.75, f))
