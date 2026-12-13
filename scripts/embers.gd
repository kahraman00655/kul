extends Node2D
## Kor tozları: odunların arasında akan küçük ışık dizileri (dalga, yay, merdiven).
## Toplaması kolay ve sürekli: ekran hiç boş kalmaz, her biri küçük bir ses ve parıltı verir.
## main.gd konumları kaydırır, çarpışmayı denetler; bu düğüm yalnızca çizer.

var dots: Array = []        # [pos: Vector2, phase: float, gold: bool]
var pops: Array = []        # toplanan tozun kısa parlaması: [pos, life]
var _t := 0.0


func clear() -> void:
	dots.clear()
	pops.clear()


func add_line(start: Vector2, count: int, gap: float, shape: int, amp: float, gold := false) -> void:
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


func pop(at: Vector2) -> void:
	pops.append([at, 0.3])


func _process(delta: float) -> void:
	_t += delta
	for p in pops:
		p[1] -= delta
	pops = pops.filter(func(p: Array) -> bool: return p[1] > 0.0)
	queue_redraw()


func _draw() -> void:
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
			continue
		draw_circle(p, 13.0 * tw, Color(1.0, 0.55, 0.15, 0.13))
		draw_circle(p, 6.5, Color(1.0, 0.72, 0.3, 0.95))
		draw_circle(p, 3.2 * tw, Color(1.0, 0.97, 0.82))
	for q in pops:
		var f: float = q[1] / 0.3
		draw_arc(q[0], 8.0 + (1.0 - f) * 22.0, 0.0, TAU, 18, Color(1.0, 0.85, 0.5, f), 2.0, true)
