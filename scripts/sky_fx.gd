## Dünyaya özel gökyüzü ve zemin süsleri. backdrop.gd'nin _draw'ından çağrılır
## (gökyüzünün hemen üstüne, siluetlerin altına; zemin süsleri zeminin üstüne).
## Her şey kodla çizilir, durum tutmaz: zaman (t) ve kaydırma (scroll) yeter.
extends RefCounted


## Gökyüzü olayları: ay ışını, kayan yıldız, sıcak dalgası, kuzey ışıkları, şimşek, yanardağ
static func draw_sky(ci: CanvasItem, theme: String, view: Vector2, gy: float, t: float, scroll: float, a: float) -> void:
	if a <= 0.01:
		return
	match theme:
		"Orman":
			_moon_rays(ci, view, gy, t, a)
		"Bozkır":
			_shooting_star(ci, view, gy, t, a)
		"Çöl":
			_low_moon(ci, view, gy, Color(1.0, 0.78, 0.5), a)
			_heat_shimmer(ci, view, gy, t, a)
		"Bataklık":
			_wisps(ci, view, gy, t, scroll, a)
		"Karlı Dağ":
			_aurora(ci, view, gy, t, a)
		"Harabe":
			_lightning(ci, view, gy, t, a)
		"Güneş Ocağı":
			_volcano(ci, view, gy, t, scroll, a)


## Zemin süsleri: ateşin üstünde koştuğu şerit dünyaya göre görünsün
static func draw_ground(ci: CanvasItem, theme: String, view: Vector2, gy: float, t: float, scroll: float, a: float, light_x: float) -> void:
	if a <= 0.01:
		return
	var h := view.y - gy
	match theme:
		"Orman", "Bozkır":
			var col := Color(0.12, 0.16, 0.1, 0.8 * a) if theme == "Orman" else Color(0.22, 0.14, 0.08, 0.8 * a)
			_tufts(ci, view, gy, scroll, 46.0, col, t)
		"Çöl":
			for r in 4:
				var y := gy + 14.0 + r * h * 0.2
				var off := fposmod(scroll * (1.0 + r * 0.15), 120.0)
				var x := -off
				while x < view.x:
					ci.draw_arc(Vector2(x + 60.0, y + 30.0), 44.0, PI * 1.25, PI * 1.75, 8, Color(0.75, 0.5, 0.32, 0.16 * a), 2.0)
					x += 120.0
		"Bataklık":
			# Durgun su: ışığı yansıtan dalgacıklar
			ci.draw_rect(Rect2(0, gy + 4.0, view.x, h), Color(0.05, 0.12, 0.1, 0.45 * a))
			for r in 6:
				var y := gy + 18.0 + r * 16.0
				var off := fposmod(scroll * 0.9 + r * 37.0 + t * 8.0, 160.0)
				var x := -off
				while x < view.x:
					var d := clampf(1.0 - absf(x + 40.0 - light_x) / 420.0, 0.15, 1.0)
					ci.draw_line(Vector2(x, y), Vector2(x + 50.0 - r * 4.0, y), Color(0.5, 0.75, 0.6, 0.12 * d * a), 2.0)
					x += 160.0
			_tufts(ci, view, gy, scroll, 70.0, Color(0.08, 0.14, 0.1, 0.85 * a), t, 1.8)
		"Karlı Dağ":
			ci.draw_rect(Rect2(0, gy, view.x, 10.0), Color(0.82, 0.88, 1.0, 0.35 * a))
			var off := fposmod(scroll, 210.0)
			var x := -off
			while x < view.x + 210.0:
				ci.draw_set_transform(Vector2(x, gy + 6.0), 0.0, Vector2(2.4, 0.5))
				ci.draw_circle(Vector2.ZERO, 30.0, Color(0.85, 0.9, 1.0, 0.25 * a))
				x += 210.0
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"Harabe":
			# Kırık taş levhalar
			var off := fposmod(scroll, 96.0)
			var x := -off
			var k := int(floor(scroll / 96.0))
			while x < view.x:
				var w := 80.0 + float((k * 37) % 13)
				ci.draw_rect(Rect2(x + 4.0, gy + 6.0, w, 24.0), Color(0.16, 0.09, 0.07, 0.5 * a), false, 2.0)
				x += 96.0
				k += 1
		"Güneş Ocağı":
			# Çatlaklarda nefes alan lav
			var off := fposmod(scroll, 150.0)
			var x := -off
			var k := int(floor(scroll / 150.0))
			while x < view.x + 150.0:
				var pulse := 0.55 + 0.45 * sin(t * 2.0 + k * 1.7)
				var c := Color(1.0, 0.35 + 0.2 * pulse, 0.08, 0.55 * pulse * a)
				var p0 := Vector2(x, gy + 10.0)
				var p1 := p0 + Vector2(28.0, 18.0)
				var p2 := p1 + Vector2(-10.0, 24.0)
				var p3 := p1 + Vector2(34.0, 8.0)
				ci.draw_polyline(PackedVector2Array([p0, p1, p2]), c, 3.0)
				ci.draw_line(p1, p3, c, 2.0)
				ci.draw_circle(p1, 10.0, Color(1.0, 0.4, 0.1, 0.12 * pulse * a))
				x += 150.0
				k += 1


## Dünya geçişi: yeni dünyanın rengiyle gökyüzünden geçen ışık perdesi (0..1 ilerleme)
static func draw_transition(ci: CanvasItem, view: Vector2, gy: float, k: float, col: Color) -> void:
	if k <= 0.0 or k >= 1.0:
		return
	var flash := pow(1.0 - k, 2.0) * 0.22
	ci.draw_rect(Rect2(0, 0, view.x, gy), Color(col.r, col.g, col.b, flash))
	var x := lerpf(-260.0, view.x + 260.0, k)
	for i in 5:
		var w := 60.0 + i * 50.0
		ci.draw_rect(Rect2(x - w * 0.5, 0, w, gy), Color(col.r, col.g, col.b, 0.05 * (1.0 - k)))


# ------------------------------------------------------------ parçalar

static func _moon_rays(ci: CanvasItem, view: Vector2, gy: float, t: float, a: float) -> void:
	var mp := Vector2(view.x * 0.78, gy * 0.16)
	for i in 5:
		var ang := 1.75 + i * 0.16 + sin(t * 0.15 + i) * 0.03
		var dir := Vector2(cos(ang), sin(ang))
		var side := Vector2(-dir.y, dir.x)
		var len := gy * 0.9
		var w0 := 10.0
		var w1 := 70.0 + i * 14.0
		var al := (0.022 + 0.012 * sin(t * 0.4 + i * 2.0)) * a
		var c0 := Color(0.8, 0.9, 1.0, al)
		var c1 := Color(0.8, 0.9, 1.0, 0.0)
		ci.draw_polygon(PackedVector2Array([mp + side * w0, mp - side * w0, mp + dir * len - side * w1, mp + dir * len + side * w1]),
			PackedColorArray([c0, c0, c1, c1]))


static func _shooting_star(ci: CanvasItem, view: Vector2, gy: float, t: float, a: float) -> void:
	# Her 5 saniyede bir, 0,7 sn süren kayan yıldız
	var cycle := 5.0
	var n := floorf(t / cycle)
	var k := (t - n * cycle) / 0.7
	if k > 1.0:
		return
	var sx := fposmod(n * 211.0, view.x * 0.7) + view.x * 0.2
	var sy := fposmod(n * 97.0, gy * 0.25) + gy * 0.05
	var head := Vector2(sx, sy) + Vector2(-260.0, 120.0) * k
	var fade := sin(PI * k) * a
	ci.draw_line(head, head + Vector2(90.0, -42.0), Color(1.0, 0.92, 0.8, 0.5 * fade), 2.0)
	ci.draw_circle(head, 2.5, Color(1.0, 1.0, 0.95, 0.9 * fade))


static func _low_moon(ci: CanvasItem, view: Vector2, gy: float, col: Color, a: float) -> void:
	var mp := Vector2(view.x * 0.3, gy * 0.58)
	for i in 6:
		ci.draw_circle(mp, 120.0 + i * 40.0, Color(col.r, col.g, col.b, 0.025 * a))
	ci.draw_circle(mp, 110.0, Color(col.r, col.g, col.b, 0.18 * a))


static func _heat_shimmer(ci: CanvasItem, view: Vector2, gy: float, t: float, a: float) -> void:
	for i in 7:
		var y := gy - 240.0 + i * 30.0
		var pts := PackedVector2Array()
		var x := 0.0
		while x <= view.x:
			pts.append(Vector2(x, y + sin(x * 0.03 + t * 3.0 + i) * 4.0))
			x += 24.0
		ci.draw_polyline(pts, Color(1.0, 0.8, 0.55, 0.04 * a), 3.0)


static func _wisps(ci: CanvasItem, view: Vector2, gy: float, t: float, scroll: float, a: float) -> void:
	for i in 5:
		var x := fposmod(i * 173.0 - scroll * 0.25 + sin(t * 0.5 + i) * 40.0, view.x + 100.0) - 50.0
		var y := gy - 120.0 - i * 38.0 + sin(t * 1.3 + i * 2.0) * 22.0
		var b := 0.5 + 0.5 * sin(t * 2.0 + i * 1.3)
		ci.draw_circle(Vector2(x, y), 26.0, Color(0.45, 1.0, 0.75, 0.05 * b * a))
		ci.draw_circle(Vector2(x, y), 7.0, Color(0.6, 1.0, 0.85, 0.35 * b * a))
		ci.draw_circle(Vector2(x, y), 3.0, Color(0.9, 1.0, 0.95, 0.8 * b * a))


static func _aurora(ci: CanvasItem, view: Vector2, gy: float, t: float, a: float) -> void:
	var cols := [Color(0.3, 1.0, 0.7), Color(0.4, 0.8, 1.0), Color(0.7, 0.5, 1.0)]
	for r in 3:
		var base := gy * (0.14 + r * 0.07)
		var top := PackedVector2Array()
		var colors := PackedColorArray()
		var x := -20.0
		var c: Color = cols[r]
		while x <= view.x + 20.0:
			var y := base + sin(x * 0.006 + t * 0.35 + r * 1.9) * 40.0 + sin(x * 0.017 - t * 0.6) * 12.0
			var al := (0.08 + 0.05 * sin(x * 0.01 + t * 0.8 + r)) * a
			top.append(Vector2(x, y))
			top.append(Vector2(x, y + 110.0))
			colors.append(Color(c.r, c.g, c.b, 0.0))
			colors.append(Color(c.r, c.g, c.b, al))
			x += 40.0
		# şerit: dikey geçişli dörtgenler
		for i in range(0, top.size() - 2, 2):
			ci.draw_polygon(PackedVector2Array([top[i], top[i + 2], top[i + 3], top[i + 1]]),
				PackedColorArray([colors[i], colors[i + 2], colors[i + 3], colors[i + 1]]))


static func _lightning(ci: CanvasItem, view: Vector2, gy: float, t: float, a: float) -> void:
	# Uzakta, 6,5 saniyede bir çakan şimşek: gök kısa süre aydınlanır
	var cycle := 6.5
	var n := floorf(t / cycle)
	var lt := t - n * cycle
	if lt > 0.35:
		return
	var flick := 1.0 if lt < 0.08 or (lt > 0.16 and lt < 0.22) else 0.35
	var fade := (1.0 - lt / 0.35) * flick * a
	ci.draw_rect(Rect2(0, 0, view.x, gy), Color(1.0, 0.75, 0.65, 0.12 * fade))
	var x := fposmod(n * 263.0, view.x * 0.8) + view.x * 0.1
	var p := Vector2(x, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(n) * 7919
	var pts := PackedVector2Array([p])
	while p.y < gy - 360.0:
		p += Vector2(rng.randf_range(-36.0, 36.0), rng.randf_range(40.0, 80.0))
		pts.append(p)
	ci.draw_polyline(pts, Color(1.0, 0.6, 0.45, 0.25 * fade), 7.0)
	ci.draw_polyline(pts, Color(1.0, 0.95, 0.9, 0.85 * fade), 2.5)


static func _volcano(ci: CanvasItem, view: Vector2, gy: float, t: float, scroll: float, a: float) -> void:
	var x := view.x * 0.62 - fposmod(scroll * 0.06, view.x + 600.0) + view.x * 0.6
	x = fposmod(x, view.x + 600.0) - 300.0
	var base := gy - 520.0
	var top := base - 240.0
	var pulse := 0.7 + 0.3 * sin(t * 1.4)
	for i in 7:
		ci.draw_circle(Vector2(x, top), 80.0 + i * 46.0, Color(1.0, 0.3, 0.08, 0.03 * pulse * a))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 420.0, base + 200.0), Vector2(x - 52.0, top),
		Vector2(x + 52.0, top), Vector2(x + 420.0, base + 200.0)]), Color(0.15, 0.04, 0.03, a))
	ci.draw_rect(Rect2(x - 52.0, top - 4.0, 104.0, 8.0), Color(1.0, 0.45, 0.12, 0.75 * pulse * a))
	# yamaçtan süzülen lav damarları
	for side in [-1.0, 1.0]:
		ci.draw_line(Vector2(x + side * 20.0, top + 2.0), Vector2(x + side * 120.0, top + 200.0), Color(1.0, 0.35, 0.08, 0.35 * pulse * a), 4.0)
	# duman sütunu
	for i in 6:
		var k := fposmod(t * 0.12 + i / 6.0, 1.0)
		var p := Vector2(x + sin(k * 5.0 + i) * 30.0 + k * 90.0, top - 10.0 - k * 360.0)
		ci.draw_circle(p, 30.0 + k * 70.0, Color(0.15, 0.06, 0.05, 0.35 * (1.0 - k) * a))


static func _tufts(ci: CanvasItem, view: Vector2, gy: float, scroll: float, gap: float, col: Color, t: float, s: float = 1.0) -> void:
	var off := fposmod(scroll, gap * 3.0)
	var x := -off
	var k := int(floor(scroll / (gap * 3.0))) * 3
	while x < view.x + gap:
		var sway := sin(t * 1.5 + k * 0.7) * 2.0
		var hh := (10.0 + float((k * 53) % 9)) * s
		for j in 3:
			var bx := x + j * 4.0
			ci.draw_line(Vector2(bx, gy + 2.0), Vector2(bx + (j - 1) * 4.0 + sway, gy - hh + j % 2 * 4.0), col, 2.0)
		x += gap
		k += 1
