## Dünyaya özel gökyüzü ve zemin süsleri. backdrop.gd'nin _draw'ından çağrılır
## (gökyüzünün hemen üstüne, siluetlerin altına; zemin süsleri zeminin üstüne).
## Her şey kodla çizilir, durum tutmaz: zaman (t) ve kaydırma (scroll) yeter.
extends RefCounted


const FxTex := preload("res://scripts/fx_tex.gd")

## 2.03: ana menüde ay başlığın ("ASHBOUND") arkasına düşmesin: menüde başlığın üstüne, biraz küçülerek kayar.
## moon_k 0 = oyun konumu, 1 = menü konumu (backdrop yumuşakça değiştirir); moon_menu main'den gelir.
static var moon_k := 0.0
static var moon_menu := Vector2.ZERO


static func moon_pos(view: Vector2, gy: float) -> Vector2:
	var p := Vector2(view.x * 0.76, gy * 0.15)
	if moon_k <= 0.0 or moon_menu == Vector2.ZERO:
		return p
	return p.lerp(moon_menu, smoothstep(0.0, 1.0, moon_k))


static func moon_scale() -> float:
	return lerpf(1.0, 0.75, smoothstep(0.0, 1.0, moon_k))


## Gökyüzü olayları: ay ışını, batan güneş, kayan yıldız, kuzey ışıkları, şimşek, yanardağ
static func draw_sky(ci: CanvasItem, theme: String, view: Vector2, gy: float, t: float, scroll: float, a: float) -> void:
	if a <= 0.01:
		return
	match theme:
		"Orman":
			_moon_rays(ci, view, gy, t, a)
		"Bozkır":
			_setting_sun(ci, view, gy, t, a)
			_shooting_star(ci, view, gy, t, a)
		"Çöl":
			_low_moon(ci, view, gy, Color(1.0, 0.8, 0.55), a)
			_shooting_star(ci, view, gy, t + 2.0, a * 0.8)
		"Bataklık":
			_wisps(ci, view, gy, t, scroll, a)
		"Karlı Dağ":
			_aurora(ci, view, gy, t, a)
		"Harabe":
			_lightning(ci, view, gy, t, a)
		"Güneş Ocağı":
			_volcano(ci, view, gy, t, scroll, a)


## Ağaçların önünden geçen ay huzmeleri (orta katmanın üstünde, daha soluk)
static func god_rays(ci: CanvasItem, view: Vector2, gy: float, t: float, a: float) -> void:
	_moon_rays(ci, view, gy, t, a)


## Sıcak hava titreşimi: ufkun üstünde dalgalanan ince, soluk şeritler
static func heat_haze(ci: CanvasItem, view: Vector2, y0: float, t: float, a: float) -> void:
	for i in 6:
		var y := y0 - i * 26.0
		var pts := PackedVector2Array()
		var x := 0.0
		while x <= view.x:
			pts.append(Vector2(x, y + sin(x * 0.028 + t * 2.6 + i * 1.3) * 3.5))
			x += 24.0
		ci.draw_polyline(pts, Color(1.0, 0.82, 0.6, 0.035 * a), 5.0, true)


## Zemin hareketi: su parıltısı, kum akıntısı, kar ışıltısı (statik zemin süslerinin üstüne)
static func draw_ground(ci: CanvasItem, theme: String, view: Vector2, gy: float, t: float, scroll: float, a: float, light_x: float) -> void:
	if a <= 0.01:
		return
	var h := view.y - gy
	match theme:
		"Çöl":
			# zemine yakın savrulan ince kum telleri
			for i in 7:
				var x := fposmod(i * 131.0 - scroll * 1.6 - t * 90.0, view.x + 200.0) - 100.0
				var y := gy + 6.0 + fposmod(i * 37.0, h - 20.0)
				ci.draw_line(Vector2(x, y), Vector2(x + 60.0 + i * 6.0, y - 2.0), Color(1.0, 0.8, 0.6, 0.1 * a), 1.5, true)
		"Bataklık":
			# ayın sudaki titrek yansıması
			var mx := view.x * 0.76
			for r in 9:
				var y := gy + 8.0 + r * 11.0
				var wob := sin(t * 2.2 + r * 1.7) * 6.0
				var w := (46.0 - r * 3.0) * (0.75 + 0.25 * sin(t * 3.1 + r))
				ci.draw_line(Vector2(mx - w + wob, y), Vector2(mx + w + wob, y), Color(0.8, 1.0, 0.85, (0.22 - r * 0.02) * a), 2.0, true)
			# ateşin yansıması
			FxTex.glow(ci, Vector2(light_x, gy + 30.0), 120.0, Color(1.0, 0.55, 0.2, 0.08 * a))
			# dalgacıklar
			for r in 6:
				var y := gy + 14.0 + r * 16.0
				var off := fposmod(scroll * 0.9 + r * 37.0 + t * 8.0, 160.0)
				var x := -off
				while x < view.x:
					var d := clampf(1.0 - absf(x + 40.0 - light_x) / 380.0, 0.12, 1.0)
					var c := Color(1.0, 0.7, 0.4) if d > 0.4 else Color(0.55, 0.8, 0.65)
					ci.draw_line(Vector2(x, y), Vector2(x + 46.0 - r * 4.0, y), Color(c, 0.12 * d * a), 1.5, true)
					x += 160.0
		"Karlı Dağ":
			# kar yüzeyinde ışıltılar
			for i in 12:
				var x := fposmod(i * 97.0 - scroll, view.x + 40.0) - 20.0
				var y := gy + 6.0 + fposmod(i * 53.0, h - 16.0)
				var b := maxf(0.0, sin(t * 3.0 + i * 2.3))
				if b > 0.6:
					ci.draw_rect(Rect2(x, y, 2, 2), Color(1, 1, 1, (b - 0.6) * 1.6 * a))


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
	var mp := moon_pos(view, gy)
	for i in 5:
		var ang := 1.8 + i * 0.15 + sin(t * 0.15 + i) * 0.03
		var dir := Vector2(cos(ang), sin(ang))
		var side := Vector2(-dir.y, dir.x)
		var len := gy * 0.95
		var w0 := 14.0
		var w1 := 60.0 + i * 16.0
		var al := (0.03 + 0.016 * sin(t * 0.4 + i * 2.0)) * a
		var c0 := Color(0.75, 0.9, 1.0, al)
		var c1 := Color(0.75, 0.9, 1.0, 0.0)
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
	# ufka yakın, iri ve puslu ay: alt kısmı uzak masaların ardında kalır
	var mp := Vector2(view.x * 0.3, gy * 0.6)
	FxTex.glow(ci, mp, 420.0, Color(col.r, col.g, col.b, 0.16 * a))
	FxTex.glow(ci, mp, 190.0, Color(col.r, col.g, col.b, 0.22 * a))
	ci.draw_circle(mp, 96.0, Color(col.r, col.g, col.b, 0.5 * a))
	ci.draw_circle(mp + Vector2(-20, -18), 22.0, Color(col.darkened(0.12), 0.18 * a))
	ci.draw_circle(mp + Vector2(30, 14), 30.0, Color(col.darkened(0.12), 0.14 * a))
	# ayın önünden geçen ince bulut şeritleri
	for k in 3:
		var y := mp.y - 30.0 + k * 34.0
		ci.draw_texture_rect(FxTex.soft(), Rect2(mp.x - 220.0 + k * 40.0, y - 6.0, 380.0, 12.0), false, Color(0.25, 0.12, 0.2, 0.35 * a))


## Bozkır: ufukta batan iri güneş, yatay ışık bantları
static func _setting_sun(ci: CanvasItem, view: Vector2, gy: float, t: float, a: float) -> void:
	var sp := Vector2(view.x * 0.3, gy - 500.0)
	var col := Color(1.0, 0.62, 0.3)
	FxTex.glow(ci, sp, 520.0, Color(1.0, 0.45, 0.2, 0.22 * a))
	FxTex.glow(ci, sp, 200.0, Color(1.0, 0.7, 0.4, 0.3 * a))
	ci.draw_circle(sp, 74.0, Color(col, 0.85 * a))
	ci.draw_circle(sp, 60.0, Color(1.0, 0.82, 0.55, 0.5 * a))
	for k in 4:
		var y := sp.y - 26.0 + k * 20.0 + sin(t * 0.3 + k) * 2.0
		ci.draw_rect(Rect2(sp.x - 90.0, y, 180.0, 3.0 + k), Color(0.55, 0.2, 0.22, 0.4 * a))


static func _wisps(ci: CanvasItem, view: Vector2, gy: float, t: float, scroll: float, a: float) -> void:
	for i in 5:
		var x := fposmod(i * 173.0 - scroll * 0.25 + sin(t * 0.5 + i) * 40.0, view.x + 100.0) - 50.0
		var y := gy - 120.0 - i * 38.0 + sin(t * 1.3 + i * 2.0) * 22.0
		var b := 0.5 + 0.5 * sin(t * 2.0 + i * 1.3)
		FxTex.glow(ci, Vector2(x, y), 34.0, Color(0.45, 1.0, 0.75, 0.22 * b * a))
		ci.draw_circle(Vector2(x, y), 2.5, Color(0.9, 1.0, 0.95, 0.8 * b * a))


static func _aurora(ci: CanvasItem, view: Vector2, gy: float, t: float, a: float) -> void:
	var _aur = preload("res://scripts/tris2d.gd").new()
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
		# şerit: dikey geçişli dörtgenler (2.13: hepsi tek çizim çağrısında)
		for i in range(0, top.size() - 2, 2):
			_aur.quad(top[i], top[i + 2], top[i + 3], top[i + 1], colors[i], colors[i + 2], colors[i + 3], colors[i + 1])
	_aur.flush(ci)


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
	FxTex.glow(ci, Vector2(x, top), 380.0, Color(1.0, 0.3, 0.08, 0.3 * pulse * a))
	ci.draw_polygon(PackedVector2Array([Vector2(x - 420.0, base + 200.0), Vector2(x - 52.0, top),
		Vector2(x + 52.0, top), Vector2(x + 420.0, base + 200.0)]),
		PackedColorArray([Color(0.1, 0.025, 0.02, a), Color(0.24, 0.07, 0.04, a), Color(0.2, 0.05, 0.035, a), Color(0.1, 0.025, 0.02, a)]))
	# krater ağzı ve yamaçtan kıvrılarak inen lav dereleri
	FxTex.glow(ci, Vector2(x, top + 6.0), 90.0, Color(1.0, 0.55, 0.15, 0.5 * pulse * a))
	ci.draw_line(Vector2(x - 46.0, top + 1.0), Vector2(x + 46.0, top + 1.0), Color(1.0, 0.6, 0.2, 0.8 * pulse * a), 3.0, true)
	for side in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for k in 12:
			var f := k / 11.0
			pts.append(Vector2(x + side * (14.0 + f * 120.0) + sin(f * 7.0 + side) * 10.0, top + 4.0 + f * 210.0))
			cols.append(Color(1.0, 0.45 + 0.25 * (1.0 - f), 0.1, (0.8 - f * 0.7) * pulse * a))
		ci.draw_polyline_colors(pts, cols, 3.0, true)
	# duman sütunu
	for i in 6:
		var k := fposmod(t * 0.12 + i / 6.0, 1.0)
		var p := Vector2(x + sin(k * 5.0 + i) * 30.0 + k * 90.0, top - 10.0 - k * 360.0)
		ci.draw_texture_rect(FxTex.soft(), Rect2(p - Vector2.ONE * (40.0 + k * 90.0), Vector2.ONE * (80.0 + k * 180.0)), false, Color(0.14, 0.05, 0.04, 0.6 * (1.0 - k) * a))
