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


func clear() -> void:
	dots.clear()
	pops.clear()
	orbs.clear()
	flyers.clear()
	flashes.clear()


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
	for l in _lines:
		draw_line(l[0], l[0] + Vector2(l[1], 0), Color(1.0, 0.9, 0.7, clampf(rush * 2.2, 0.0, 0.35)), 2.0)
	for o in orbs:
		var p: Vector2 = o[0]
		var tw := 0.8 + 0.2 * sin(_t * 9.0 + o[1])
		draw_circle(p, 46.0 * tw, Color(1.0, 0.45, 0.1, 0.12))
		draw_circle(p, 30.0 * tw, Color(1.0, 0.6, 0.2, 0.25))
		draw_circle(p, 17.0, Color(1.0, 0.75, 0.3))
		draw_circle(p, 9.0 * tw, Color(1.0, 0.98, 0.85))
		for j in 6:
			var a: float = _t * 2.5 + TAU * j / 6.0 + float(o[1])
			draw_circle(p + Vector2.from_angle(a) * 27.0, 3.5, Color(1.0, 0.85, 0.45, 0.9))
	for f in flashes:
		var k: float = f[1] / 0.45
		draw_circle(f[0], 30.0 + (1.0 - k) * 120.0, Color(1.0, 0.8, 0.4, 0.18 * k))
		draw_arc(f[0], 20.0 + (1.0 - k) * 150.0, 0.0, TAU, 32, Color(1.0, 0.9, 0.6, k), 4.0, true)
	for f in flyers:
		var v: Vector2 = f[1]
		draw_line(f[0], f[0] - v * 0.025, Color(1.0, 0.7, 0.3, 0.7), 4.0, true)
		draw_circle(f[0], 4.5, Color(1.0, 0.95, 0.75))
	for d in dots:
		var p: Vector2 = d[0]
		var tw := 0.75 + 0.25 * sin(_t * 6.0 + d[1])
		if d[2]:
			# Altın rota: daha büyük, sarı-beyaz, yıldız gibi parlar
			draw_circle(p, 20.0 * tw, Color(1.0, 0.85, 0.3, 0.16))
			draw_circle(p, 9.0, Color(1.0, 0.86, 0.35, 1.0))
			draw_circle(p, 4.5 * tw, Color(1.0, 1.0, 0.92))
			var r := 13.0 + 3.0 * tw
			draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), Color(1.0, 0.95, 0.7, 0.6), 1.5)
			draw_line(p + Vector2(0, -r), p + Vector2(0, r), Color(1.0, 0.95, 0.7, 0.6), 1.5)
			if d.size() > 3:
				# Riskli rota tozu: kızıl halka, iki kat değerli
				draw_arc(p, 15.0 + 2.0 * tw, 0.0, TAU, 20, Color(1.0, 0.42, 0.2, 0.85), 2.5, true)
			continue
		draw_circle(p, 13.0 * tw * glow, Color(1.0, 0.55, 0.15, 0.13 * glow))
		draw_circle(p, 6.5, Color(1.0, 0.72, 0.3, 0.95))
		draw_circle(p, 3.2 * tw, Color(1.0, 0.97, 0.82))
	for q in pops:
		var f: float = q[1] / 0.3
		draw_arc(q[0], 8.0 + (1.0 - f) * 22.0, 0.0, TAU, 18, Color(1.0, 0.85, 0.5, f), 2.0, true)
