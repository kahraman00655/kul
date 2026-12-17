extends Control
## Giriş filmi: "Güneşin Parçaları" (yaklaşık 37 sn). Sahneler birbirine yumuşakça karışır,
## kamera her sahnede hareket eder. Dokunmak yazıyı gösterir / sonraki sahneye geçer, "Atla" hepsini geçer.
## 1) Akşam köyü, Nine ve feneri  2) Ayaz dağların ardından yükselir, uluyup güneşi ısırır
## 3) Güneş patlar, parçalar dünyaya saçılır, ocaklar söner  4) Yakın çekim: Nine'nin yüzü, fenerdeki kıvılcım uyanır
## 5) Nine kıvılcımı yola gönderir  6) Kıvılcım donmuş ormanın üstünden uçar, oyunun adı.

signal finished

const Cine := preload("res://scripts/cine.gd")
const SCENES := [0.0, 6.0, 12.0, 18.0, 24.5, 30.5]
const DUR := 37.0
const XF := 0.9          # sahneler arası karışma süresi


class Layer extends Control:
	var fn: Callable

	func _draw() -> void:
		fn.call(self)


var sfx: Node = null
var _t := 0.0
var _done := false
var _played := {}
var _texts: Array = []
var _last_tap := 0
var _a: Layer
var _b: Layer
var _top: Layer
var _flash := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texts = [
		tr("Evvel zaman içinde, karlı dağların eteğinde\nküçük bir köy varmış. Güneş onu her gün ısıtırmış."),
		tr("Dağların ardında buzdan bir kurt yaşarmış: Ayaz.\nSıcağı hiç sevmezmiş. Bir gece güneşi ısırmış!"),
		tr("Güneş paramparça olmuş, yedi diyara dağılmış.\nKöyün ocakları birer birer sönmüş."),
		tr("Geriye tek bir ışık kalmış: Nine'nin fenerindeki\nküçücük kıvılcım. O kıvılcım sensin."),
		tr("Nine fısıldamış: \"Parçaları bul, Güneş Ocağı'na götür.\nGüneşi ancak sen yeniden yakabilirsin.\""),
		tr("Yol uzun, gece soğuk.\nOdun topla, sakın sönme!"),
	]
	_a = _layer(_draw_a)
	_b = _layer(_draw_b)
	_top = _layer(_draw_top)


func _layer(f: Callable) -> Layer:
	var l := Layer.new()
	l.fn = f
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(l)
	return l


func _gui_input(event: InputEvent) -> void:
	var p := Vector2(-1, -1)
	if event is InputEventMouseButton and event.pressed:
		p = event.position
	elif event is InputEventScreenTouch and event.pressed:
		p = event.position
	else:
		return
	accept_event()
	# Telefonda bir dokunuş hem dokunma hem fare olayı olarak gelir: ikincisini yok say
	var now := Time.get_ticks_msec()
	if now - _last_tap < 350:
		return
	_last_tap = now
	# Sağ üst köşe: tamamen atla
	if p.x > size.x - 260.0 and p.y < 150.0:
		_finish()
		return
	# İlk dokunuş yazıyı hemen gösterir, ikincisi sonraki sahneye geçer
	var si := _scene()
	var start: float = SCENES[si]
	if _t - start < 2.2:
		_t = start + 2.2
		return
	for s: float in SCENES:
		if s > _t + 0.3:
			_t = s
			return
	_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void:
		finished.emit()
		queue_free())


func _cue(key: String, id: String, vol: float) -> void:
	if _played.has(key) or sfx == null:
		return
	_played[key] = true
	sfx.play(id, vol, 0.0)


func _process(delta: float) -> void:
	_t += delta
	if _t >= DUR:
		_finish()
	_flash = maxf(0.0, _flash - delta * 2.2)
	var si := _scene()
	var xa := 0.0
	if si + 1 < SCENES.size():
		xa = clampf((_t - (float(SCENES[si + 1]) - XF)) / XF, 0.0, 1.0)
	_b.visible = xa > 0.0
	_b.modulate.a = xa * xa * (3.0 - 2.0 * xa)
	_a.queue_redraw()
	if _b.visible:
		_b.queue_redraw()
	_top.queue_redraw()


func _scene() -> int:
	var i := 0
	for k in SCENES.size():
		if _t >= SCENES[k]:
			i = k
	return i


func _slen(si: int) -> float:
	var nxt: float = SCENES[si + 1] if si + 1 < SCENES.size() else DUR
	return nxt - float(SCENES[si])


func _draw_a(c: CanvasItem) -> void:
	var si := _scene()
	_render(c, si, _t - float(SCENES[si]))


func _draw_b(c: CanvasItem) -> void:
	var si := _scene() + 1
	if si < SCENES.size():
		_render(c, si, _t - float(SCENES[si]))


func _render(c: CanvasItem, si: int, lt: float) -> void:
	var w := size.x
	var h := size.y
	match si:
		0:
			_village(c, w, h, lt)
		1:
			_ayaz(c, w, h, lt)
		2:
			_shatter(c, w, h, lt)
		3:
			_portrait(c, w, h, lt)
		4:
			_send(c, w, h, lt)
		_:
			_flight(c, w, h, lt)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Üst katman: vinyet, altyazı, atla, parlama, açılış karartması
func _draw_top(c: CanvasItem) -> void:
	var w := size.x
	var h := size.y
	var si := _scene()
	var lt: float = _t - float(SCENES[si])
	var slen := _slen(si)
	Cine.frame(c, w, h, 0.0)
	if _flash > 0.0:
		c.draw_rect(Rect2(0, 0, w, h), Color(0.92, 0.97, 1.0, _flash))
	var open := clampf(1.0 - _t / 1.2, 0.0, 1.0)
	if open > 0.0:
		c.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, open))
	# Altyazı: alttan yükselen yumuşak karartma üstünde
	var ta := clampf((lt - 0.6) / 1.2, 0.0, 1.0) * clampf((slen - XF * 0.5 - lt) / 0.5, 0.0, 1.0)
	if si < 5 and ta > 0.0:
		Cine.grad(c, Rect2(0, h - 420.0, w, 200.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55 * ta))
		c.draw_rect(Rect2(0, h - 220.0, w, 220.0), Color(0, 0, 0, 0.55 * ta))
		Cine.story_text(c, _texts[si], w, h - 250.0, 33, ta)
	draw_string_safe(c, Vector2(w - 250.0, 62.0), tr("Atla") + "  ›", HORIZONTAL_ALIGNMENT_RIGHT, 220.0, 26, Color(1, 1, 1, 0.55))
	if si < 5 and lt > 2.5:
		draw_string_safe(c, Vector2(0, h - 34.0), tr("Dokun: devam"), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(1, 1, 1, 0.3 + 0.15 * sin(_t * 3.0)))


func draw_string_safe(c: CanvasItem, p: Vector2, s: String, al: HorizontalAlignment, wd: float, fs: int, col: Color) -> void:
	c.draw_string_outline(Cine.Font600, p, s, al, wd, fs, 6, Color(0, 0, 0, col.a * 0.5))
	c.draw_string(Cine.Font600, p, s, al, wd, fs, col)


## Kamera: odak noktası ekranın ortasına gelir, z yakınlaştırma, sarsıntı
func _cam(c: CanvasItem, focus: Vector2, z: float, shake := 0.0) -> void:
	var off := Vector2(sin(_t * 47.0), cos(_t * 39.0)) * shake * 14.0
	c.draw_set_transform(size * 0.5 - focus * z + off, 0.0, Vector2(z, z))


static func _ease(x: float) -> float:
	var k := clampf(x, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func _stars(c: CanvasItem, w: float, h: float, a: float, drift := 0.0) -> void:
	if a <= 0.0:
		return
	for i in 90:
		var sx := fposmod(i * 137.5 - drift, w + 200.0) - 100.0
		var sy := fposmod(i * 91.3, h * 0.62) - 100.0
		var tw := 0.4 + 0.35 * sin(_t * 2.0 + i)
		var r := 1.2 + fposmod(i * 0.37, 1.0) * 1.6
		c.draw_circle(Vector2(sx, sy), r, Color(1, 1, 1, a * tw))


func _cloud(c: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	for k in 6:
		var q := p + Vector2((k - 2.5) * 46.0 * s, sin(k * 1.9) * 10.0 * s)
		Cine.glow(c, q, (70.0 + 20.0 * sin(k * 2.7)) * s, col, 8)


func _birds(c: CanvasItem, w: float, h: float, lt: float, a: float) -> void:
	for i in 5:
		var x := -80.0 + fposmod(lt * 70.0 + i * 60.0, w + 200.0)
		var y := h * 0.3 + i * 22.0 + sin(lt * 1.3 + i) * 10.0 - (i % 2) * 30.0
		var fl := sin(_t * 9.0 + i * 1.3) * 7.0
		var bc := Color(0.15, 0.07, 0.1, a)
		c.draw_line(Vector2(x - 12, y - fl), Vector2(x, y), bc, 2.5, true)
		c.draw_line(Vector2(x, y), Vector2(x + 12, y - fl), bc, 2.5, true)


## Kenarlardan içeri büyüyen buz çiçekleri (ekran uzayında)
func _frost(c: CanvasItem, w: float, h: float, k: float) -> void:
	if k <= 0.0:
		return
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var corners := [Vector2(0, 0), Vector2(w, 0), Vector2(0, h), Vector2(w, h)]
	for ci in corners.size():
		var o: Vector2 = corners[ci]
		var dirc := (Vector2(w, h) * 0.5 - o).normalized()
		Cine.glow(c, o, 300.0 * k, Color(0.75, 0.9, 1.0, 0.25 * k), 10)
		for b in 7:
			var ang := dirc.angle() + (b - 3) * 0.28
			var ln := (160.0 + 90.0 * sin(b * 2.3 + ci)) * k
			var d := Vector2(cos(ang), sin(ang))
			var e := o + d * ln
			c.draw_line(o, e, Color(0.85, 0.95, 1.0, 0.55 * k), 2.5, true)
			for j in 3:
				var bp := o + d * ln * (0.35 + j * 0.2)
				var sl := ln * 0.18
				c.draw_line(bp, bp + d.rotated(0.7) * sl, Color(0.85, 0.95, 1.0, 0.4 * k), 1.6, true)
				c.draw_line(bp, bp + d.rotated(-0.7) * sl, Color(0.85, 0.95, 1.0, 0.4 * k), 1.6, true)


func _village_row(c: CanvasItem, w: float, h: float, wall: Color, lit_fn: Callable, snow: float) -> void:
	var xs := [0.1, 0.3, 0.5, 0.7, 0.9]
	var ys := [0.73, 0.70, 0.74, 0.71, 0.75]
	var sc := [0.95, 0.85, 1.1, 0.9, 1.0]
	for i in xs.size():
		var lit: float = lit_fn.call(i)
		Cine.house(c, Vector2(w * float(xs[i]), h * float(ys[i])), float(sc[i]), wall, lit, (_t + i) if lit > 0.3 else -1.0, snow)


func _lit_full(_i: int) -> float:
	return 1.0


## 1: akşam köyü; kamera gökyüzünden köye iner, önde Nine feneriyle
func _village(c: CanvasItem, w: float, h: float, lt: float) -> void:
	var k := _ease(lt / 5.5)
	_cam(c, Vector2(w * 0.5, lerpf(h * 0.4, h * 0.5, k)), lerpf(1.2, 1.02, k))
	Cine.grad(c, Rect2(-200, -300, w + 400, h * 0.62 + 300), Color(0.28, 0.12, 0.3), Color(1.0, 0.55, 0.28))
	var sun := Vector2(w * 0.4, h * 0.38)
	Cine.glow(c, sun, 520.0, Color(1.0, 0.6, 0.25, 0.6))
	# Güneş ışınları: yavaş döner
	for i in 12:
		var an := _t * 0.08 + TAU * float(i) / 12.0
		var d := Vector2(cos(an), sin(an))
		c.draw_colored_polygon(PackedVector2Array([sun + d.rotated(0.05) * 110.0, sun + d * 700.0, sun + d.rotated(-0.05) * 110.0]), Color(1.0, 0.8, 0.5, 0.05))
	c.draw_circle(sun, 104.0, Color(1.0, 0.8, 0.45))
	c.draw_circle(sun + Vector2(-20, -24), 60.0, Color(1.0, 0.9, 0.65, 0.5))
	_cloud(c, Vector2(w * 0.25 + lt * 8.0, h * 0.2), 1.0, Color(1.0, 0.65, 0.55, 0.22))
	_cloud(c, Vector2(w * 0.85 - lt * 6.0, h * 0.28), 0.8, Color(1.0, 0.7, 0.55, 0.2))
	_birds(c, w, h, lt, 0.9)
	Cine.ridge(c, w, h * 0.56, 120.0, 1.0, Color(0.38, 0.2, 0.3), h + 300.0)
	Cine.fog(c, w, h * 0.57, _t, Color(1.0, 0.7, 0.55, 0.12))
	Cine.ridge(c, w, h * 0.62, 80.0, 3.0, Color(0.25, 0.12, 0.2), h + 300.0)
	Cine.forest(c, w, h * 0.66, 0.9, Color(0.15, 0.08, 0.12), 2.0, 0.0, 0.0)
	Cine.grad(c, Rect2(-200, h * 0.66, w + 400, h * 0.34 + 300), Color(0.2, 0.1, 0.1), Color(0.06, 0.03, 0.04))
	_village_row(c, w, h, Color(0.32, 0.17, 0.15), _lit_full, 0.1)
	# Ateş böcekleri
	for i in 18:
		var p := Vector2(fposmod(i * 97.0 + _t * 14.0 * (1.0 + i % 3), w), h * 0.62 + fposmod(i * 53.0, h * 0.25) + sin(_t * 1.5 + i) * 18.0)
		var fa := 0.4 + 0.4 * sin(_t * 3.0 + i * 1.7)
		Cine.glow(c, p, 16.0, Color(1.0, 0.8, 0.4, 0.6 * fa), 5)
		c.draw_circle(p, 2.2, Color(1.0, 0.95, 0.7, fa))
	# Ön plan: Nine elinde feneriyle köye bakar
	var gp := Vector2(w * 0.2, h * 0.82)
	var gs := 1.9
	Cine.grandma(c, gp, gs, Color(0.08, 0.04, 0.05), 0.35 + 0.05 * sin(_t * 1.5), 1.0, 0.7)
	var hand := gp + Vector2(lerpf(30.0, 62.0, 0.35), lerpf(-96.0, -112.0, 0.35)) * gs
	Cine.lantern(c, hand + Vector2(0, 60.0), 0.6, 0.9, Color(0.12, 0.08, 0.06))
	Cine.ember(c, hand + Vector2(0, 60.0 - 24.0 * 0.6 - 32.0), 0.35, _t)


## 2: hava soğur, Ayaz dağların ardından yükselir, ulur ve güneşe atılır
func _ayaz(c: CanvasItem, w: float, h: float, lt: float) -> void:
	var dusk := _ease(lt / 2.5)
	var rise := _ease(lt / 2.0)
	var leap := clampf((lt - 3.2) / 1.2, 0.0, 1.0)
	var e := leap * leap
	var howl := clampf((lt - 1.8) / 0.5, 0.0, 1.0) * (1.0 - clampf((lt - 3.0) / 0.3, 0.0, 1.0))
	var jaw := maxf(howl, clampf((lt - 3.8) / 0.3, 0.0, 1.0))
	var shake := howl * 0.5 + (0.9 if lt > 4.4 and lt < 5.0 else 0.0)
	var sun := Vector2(w * 0.36, h * 0.34)
	var wc := Vector2(w * 0.74, h * 0.64 - rise * 230.0).lerp(sun + Vector2(170.0, 60.0), e)
	_cam(c, Vector2(lerpf(w * 0.5, w * 0.48, e), h * 0.47), lerpf(1.02, 1.12, _ease(lt / 5.5)), shake)
	Cine.grad(c, Rect2(-200, -300, w + 400, h * 0.62 + 300), Color(0.28, 0.12, 0.3).lerp(Color(0.04, 0.06, 0.16), dusk), Color(1.0, 0.55, 0.28).lerp(Color(0.28, 0.34, 0.55), dusk))
	_stars(c, w, h, dusk * 0.7)
	var bite := clampf((lt - 4.3) / 0.3, 0.0, 1.0)
	Cine.glow(c, sun, 420.0 * (1.0 - bite * 0.6), Color(1.0, 0.6, 0.25, 0.5 * (1.0 - dusk * 0.4)))
	c.draw_circle(sun, 100.0, Color(1.0, 0.8, 0.45).lerp(Color(1.0, 0.9, 0.75), dusk * 0.4))
	Cine.ridge(c, w, h * 0.56, 120.0, 1.0, Color(0.38, 0.2, 0.3).lerp(Color(0.12, 0.14, 0.24), dusk), h + 300.0)
	if lt > 1.8:
		_cue("howl", "boss", -4.0)
	Cine.wolf(c, wc, 470.0 + 90.0 * e, -1.0, jaw, clampf(lt / 0.6, 0.0, 1.0), _t)
	Cine.ridge(c, w, h * 0.62, 80.0, 3.0, Color(0.25, 0.12, 0.2).lerp(Color(0.07, 0.08, 0.14), dusk), h + 300.0)
	Cine.forest(c, w, h * 0.66, 0.9, Color(0.15, 0.08, 0.12).lerp(Color(0.04, 0.05, 0.09), dusk), 2.0, 0.0, dusk)
	Cine.grad(c, Rect2(-200, h * 0.66, w + 400, h * 0.34 + 300), Color(0.2, 0.1, 0.1).lerp(Color(0.3, 0.34, 0.46), dusk), Color(0.05, 0.04, 0.06))
	_village_row(c, w, h, Color(0.32, 0.17, 0.15).lerp(Color(0.13, 0.13, 0.2), dusk), _lit_full, 0.1 + dusk * 0.6)
	# Soğuk rüzgâr çizgileri
	for i in 9:
		var y := h * (0.18 + i * 0.07)
		var x0 := w - fposmod(lt * 700.0 + i * 190.0, w + 300.0) + 100.0
		c.draw_line(Vector2(x0, y), Vector2(x0 - 150.0, y + 16.0), Color(0.8, 0.9, 1.0, 0.2 * rise), 2.0, true)
	Cine.flakes(c, w, h, _t, int(90 * dusk), Color(0.9, 0.95, 1.0, 0.75), 90.0, -140.0, 2.6)
	_frost(c, w, h, clampf((lt - 1.0) / 3.0, 0.0, 1.0))
	if bite > 0.0 and not _played.has("bite"):
		_cue("bite", "die", -2.0)
		_flash = 0.95


## 3: güneş çatlar ve patlar; parçalar dünyaya saçılır, köyün ışıkları söner
func _shatter(c: CanvasItem, w: float, h: float, lt: float) -> void:
	var boom := 0.8
	var after := maxf(0.0, lt - boom)
	_cam(c, Vector2(w * 0.5, h * 0.48), lerpf(1.14, 1.0, _ease(after / 2.0)) + 0.04 * clampf(lt / boom, 0.0, 1.0), 1.0 if after > 0.0 and after < 0.6 else 0.0)
	Cine.grad(c, Rect2(-200, -300, w + 400, h * 0.62 + 300), Color(0.02, 0.03, 0.08), Color(0.12, 0.14, 0.26).lerp(Color(0.05, 0.06, 0.12), clampf(after / 3.0, 0.0, 1.0)))
	_stars(c, w, h, clampf(after / 2.0, 0.0, 1.0), lt * 4.0)
	var sun := Vector2(w * 0.5, h * 0.36)
	if lt < boom:
		# Çatlaklar büyür, güneş titrer
		var k := lt / boom
		var jit := Vector2(sin(_t * 60.0), cos(_t * 53.0)) * 4.0 * k
		Cine.glow(c, sun + jit, 360.0, Color(1.0, 0.65, 0.3, 0.55))
		c.draw_circle(sun + jit, 100.0, Color(1.0, 0.82, 0.5))
		for i in 7:
			var an := i * 0.9 + 0.3
			var p0 := sun + jit
			var dd := Vector2(cos(an), sin(an))
			var p1 := p0 + dd * 50.0 * k
			var p2 := p1 + dd.rotated(0.5) * 50.0 * k
			c.draw_polyline(PackedVector2Array([p0, p1, p2]), Color(0.35, 0.15, 0.1), 4.0, true)
	else:
		if not _played.has("burst"):
			_cue("burst", "fever", -4.0)
			_flash = 0.8
		# Şok dalgası
		var rr := after * 1100.0
		var ra := clampf(1.0 - after / 0.9, 0.0, 1.0)
		if ra > 0.0:
			c.draw_arc(sun, rr, 0.0, TAU, 64, Color(1.0, 0.85, 0.55, 0.7 * ra), 18.0 * ra + 2.0, true)
			Cine.glow(c, sun, 300.0 * ra + 40.0, Color(1.0, 0.7, 0.35, 0.8 * ra))
		# Parçalar: yedi kola savrulur, iz bırakır
		for arm in 7:
			var ang := -PI * 0.95 + arm * PI * 0.9 / 6.0 + 0.15 * sin(arm * 3.0)
			var dd := Vector2(cos(ang), sin(ang) * 0.6)
			for j in 4:
				var dist := (260.0 + j * 30.0) * (1.0 - exp(-after * (1.6 - j * 0.2))) * (1.2 + 0.25 * (arm % 3))
				var p := sun + dd * dist + Vector2(0, after * after * 10.0)
				var sa := clampf(1.0 - (after - 3.4) / 1.4, 0.0, 1.0)
				c.draw_line(p, p - dd * 60.0, Color(1.0, 0.75, 0.35, 0.3 * sa), 3.0, true)
				Cine.shard(c, p, 1.2 - j * 0.15, sa, _t + arm)
		# Kameraya doğru gelen büyük parçalar
		for i in 5:
			var an := i * 1.37 + 0.5
			var q := sun + Vector2(cos(an), sin(an)) * after * (420.0 + i * 60.0)
			var qs := 1.0 + after * 2.4
			Cine.shard(c, q, qs, clampf(1.0 - after / 1.6, 0.0, 1.0), _t + i)
	# Köy: ışıklar sırayla söner
	Cine.ridge(c, w, h * 0.58, 110.0, 1.0, Color(0.08, 0.09, 0.15), h + 300.0)
	Cine.forest(c, w, h * 0.66, 0.9, Color(0.03, 0.035, 0.06), 2.0, 0.0, 0.9)
	Cine.grad(c, Rect2(-200, h * 0.66, w + 400, h * 0.34 + 300), Color(0.34, 0.38, 0.5), Color(0.06, 0.06, 0.1))
	_village_row(c, w, h, Color(0.11, 0.11, 0.17), _lit_shatter.bind(lt), 0.9)
	# Ayaz karanlığa çekilir: önce gövde, en son gözler kaybolur
	Cine.wolf(c, Vector2(w * 1.05 + lt * 90.0, h * 0.2), 360.0, 1.0, 0.0, clampf(1.0 - lt / 2.0, 0.0, 1.0), _t)
	Cine.flakes(c, w, h, _t, int(30 + 70 * clampf(after / 3.0, 0.0, 1.0)), Color(0.9, 0.95, 1.0, 0.8), 70.0, -30.0, 2.6)


func _lit_shatter(i: int, lt: float) -> float:
	var off_t: float = 1.6 + float([3, 0, 4, 1, 2][i]) * 0.55
	var lit := clampf(1.0 - (lt - off_t) / 0.35, 0.0, 1.0)
	if lit <= 0.0:
		_cue("off%d" % i, "hiss", -16.0)
	return lit


## 4: yakın çekim; karanlıkta Nine'nin yüzü feneri aydınlatır, kıvılcım uyanır ve Nine gülümser
func _portrait(c: CanvasItem, w: float, h: float, lt: float) -> void:
	var grow := _ease(lt / 2.0)
	_cam(c, Vector2(w * 0.5, lerpf(h * 0.48, h * 0.52, _ease(lt / 6.0))), lerpf(1.0, 1.08, _ease(lt / 6.0)))
	Cine.grad(c, Rect2(-200, -300, w + 400, h + 600), Color(0.03, 0.025, 0.04), Color(0.09, 0.05, 0.05))
	var lb := Vector2(w * 0.5, h * 0.77)
	var ls := 1.9
	Cine.glow(c, lb + Vector2(0, -160), 620.0, Color(1.0, 0.55, 0.22, 0.35 * (0.35 + 0.65 * grow)))
	var smile := _ease((lt - 3.9) / 0.6)
	var blink := 0.0
	if lt > 2.6 and lt < 2.85:
		blink = 1.0 - absf(lt - 2.72) / 0.13
	Cine.grandma_face(c, Vector2(w * 0.5, h * 0.27), 1.2, _t, 1.0 - smile * 0.5, smile, 0.35 + 0.65 * grow, blink)
	# Fener ve iki el
	Cine.lantern(c, lb, ls, 0.35 + 0.65 * grow)
	var gy := lb.y - 24.0 * ls - 110.0 * ls * 0.5
	for side: float in [-1.0, 1.0]:
		var hp := Vector2(lb.x + side * 80.0, gy + 30.0)
		c.draw_circle(hp + Vector2(side * 10.0, 30.0), 34.0, Color(0.2, 0.07, 0.06))
		c.draw_circle(hp, 30.0, Color(0.85, 0.55, 0.4))
		for f in 3:
			c.draw_line(hp + Vector2(-side * 6.0, -14.0 + f * 12.0), hp + Vector2(-side * 30.0, -12.0 + f * 12.0), Color(0.5, 0.28, 0.2), 3.0, true)
	# Fenerdeki kıvılcım: 1.6'da göz açar, 2.7'de kırpar, 3.2'de Nine'ye bakar, 3.9'da güler
	var fp := Vector2(lb.x, gy + 10.0)
	var fs := 1.7 + 0.6 * grow + 0.05 * sin(_t * 6.0)
	var eb := 1.0
	if lt > 1.6:
		eb = clampf(1.0 - (lt - 1.6) / 0.3, 0.0, 1.0)
	if lt > 2.6 and lt < 2.9:
		eb = 1.0 - absf(lt - 2.75) / 0.15
	var look := Vector2(0.0, 0.3).lerp(Vector2(0.0, -1.0), _ease((lt - 3.1) / 0.4))
	Cine.hero(c, fp, fs, _t, 1.0 if lt > 3.9 else 0.0, eb, look)
	if lt > 1.6:
		_cue("eyes", "flare", -8.0)
	# Önde süzülen iri, bulanık kar taneleri
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Cine.flakes(c, w, h, _t, 40, Color(0.9, 0.95, 1.0, 0.35), 35.0, -20.0, 2.4)
	for i in 6:
		var p := Vector2(fposmod(i * 211.0 - _t * 18.0, w + 100.0) - 50.0, fposmod(i * 317.0 + _t * 40.0, h + 100.0) - 50.0)
		Cine.glow(c, p, 26.0, Color(0.9, 0.95, 1.0, 0.25), 6)


## 5: Nine feneri kaldırır; kıvılcım çıkar, Nine'nin çevresinde döner ve Güneş Ocağı'na uçar
func _send(c: CanvasItem, w: float, h: float, lt: float) -> void:
	var k := _ease(lt / 6.0)
	var peak := Vector2(w * 0.78, h * 0.36)
	_cam(c, Vector2(lerpf(w * 0.42, w * 0.56, k), lerpf(h * 0.58, h * 0.5, k)), lerpf(1.14, 1.0, k))
	Cine.grad(c, Rect2(-200, -300, w + 400, h * 0.7 + 300), Color(0.01, 0.015, 0.05), Color(0.08, 0.1, 0.2))
	_stars(c, w, h, 0.9)
	# Kuzey ışıkları: yavaş dalgalanan saydam perde
	for band in 2:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var n := 24
		for i in n + 1:
			var x := -100.0 + (w + 200.0) * float(i) / float(n)
			var y := h * (0.14 + band * 0.08) + sin(x * 0.008 + _t * 0.5 + band) * 40.0
			pts.append(Vector2(x, y))
			cols.append(Color(0.3, 1.0, 0.7, 0.0))
		for i in range(n, -1, -1):
			var x := -100.0 + (w + 200.0) * float(i) / float(n)
			var y := h * (0.14 + band * 0.08) + sin(x * 0.008 + _t * 0.5 + band) * 40.0 + 130.0
			pts.append(Vector2(x, y))
			cols.append(Color(0.35, 0.8, 1.0, 0.13 - band * 0.04))
		c.draw_polygon(pts, cols)
	# Uzakta en yüksek dağ ve tepesinde sönük Güneş Ocağı
	c.draw_colored_polygon(PackedVector2Array([Vector2(w * 0.36, h * 0.62), peak + Vector2(-24, 0), peak + Vector2(24, 0), Vector2(w * 1.3, h * 0.62)]), Color(0.1, 0.11, 0.18))
	c.draw_colored_polygon(PackedVector2Array([peak + Vector2(-24, 0), peak + Vector2(24, 0), peak + Vector2(60, 60), peak + Vector2(-70, 66)]), Color(0.75, 0.82, 0.95, 0.5))
	Cine.glow(c, peak + Vector2(0, -10), 120.0, Color(1.0, 0.75, 0.35, 0.4 + 0.15 * sin(_t * 2.0)))
	c.draw_rect(Rect2(peak.x - 18, peak.y - 12, 36, 12), Color(0.25, 0.2, 0.2))
	Cine.ridge(c, w, h * 0.62, 70.0, 5.0, Color(0.07, 0.08, 0.14), h + 300.0)
	Cine.forest(c, w, h * 0.66, 0.75, Color(0.04, 0.05, 0.09), 7.0, 0.0, 0.9)
	Cine.fog(c, w, h * 0.65, _t, Color(0.6, 0.7, 0.9, 0.12))
	Cine.grad(c, Rect2(-200, h * 0.68, w + 400, h * 0.32 + 300), Color(0.45, 0.5, 0.64), Color(0.12, 0.14, 0.22))
	# Karlı patika: Nine'den dağa uzanan ayak izleri
	for i in 12:
		var u := float(i) / 12.0
		var fpp := Vector2(lerpf(w * 0.32, w * 0.7, u), lerpf(h * 0.86, h * 0.7, u))
		c.draw_circle(fpp + Vector2((i % 2) * 10.0, 0), 5.0 * (1.0 - u * 0.6), Color(0.25, 0.28, 0.4, 0.6))
	# Arkada kapısı açık ev: sıcak ışık kara düşer
	Cine.house(c, Vector2(w * 0.04, h * 0.8), 2.2, Color(0.16, 0.12, 0.14), 1.0, _t, 0.9)
	Cine.glow(c, Vector2(w * 0.14, h * 0.82), 200.0, Color(1.0, 0.6, 0.25, 0.3))
	# Nine: feneri kaldırır (0-1.2 sn), kıvılcım çıkınca el sallar
	var gp := Vector2(w * 0.3, h * 0.84)
	var gs := 1.7
	var raise := _ease(lt / 1.2)
	var wave := 0.0
	if lt > 3.0:
		wave = 0.25 * sin((lt - 3.0) * 7.0) * clampf((lt - 3.0) / 0.4, 0.0, 1.0)
	var hands := clampf(0.3 + 0.7 * raise + wave, 0.0, 1.2)
	Cine.grandma(c, gp, gs, Color(0.03, 0.03, 0.05), hands, 0.9, 0.85)
	var hand := gp + Vector2(lerpf(30.0, 62.0, hands), lerpf(-96.0, -112.0, hands)) * gs
	var lbase := hand + Vector2(0, 70.0)
	Cine.lantern(c, lbase, 0.6, 0.85, Color(0.08, 0.06, 0.06))
	var start := lbase + Vector2(0, -24.0 * 0.6 - 34.0)
	# Kıvılcımın yolu: 1.3-2.8 Nine'nin çevresinde bir tur, 2.8-5.8 dağa yükselir
	var p := start
	var mood := 0.0
	var spark_s := 0.55
	var trail: Array[Vector2] = []
	for tk in 12:
		var tt := lt - tk * 0.05
		trail.append(_send_path(tt, start, gp, gs, peak))
	if lt > 1.3:
		_cue("out", "world", -8.0)
		p = trail[0]
		mood = 1.0 if lt < 3.2 else 0.0
		spark_s = lerpf(0.9, 0.35, _ease((lt - 2.8) / 3.0))
		for i in range(1, trail.size()):
			c.draw_circle(trail[i], (6.0 - i * 0.4) * spark_s * 1.4, Color(1.0, 0.65, 0.25, 0.55 - i * 0.04))
		Cine.hero(c, p, spark_s, _t, mood, 0.0, (trail[0] - trail[1]).normalized() * 0.8 if trail[0] != trail[1] else Vector2.ZERO)
	else:
		Cine.ember(c, start, 0.4, _t)
	Cine.flakes(c, w, h, _t, 70, Color(0.9, 0.95, 1.0, 0.65), 60.0, 50.0, 2.4)


func _send_path(tt: float, start: Vector2, gp: Vector2, gs: float, peak: Vector2) -> Vector2:
	if tt <= 1.3:
		return start
	if tt < 2.8:
		var u := (tt - 1.3) / 1.5
		var cc := gp + Vector2(10.0, -120.0) * gs
		var an := -PI * 0.5 + 0.2 + u * TAU
		var rad := Vector2(110.0, 150.0) * gs * 0.55
		var circle := cc + Vector2(cos(an) * rad.x, sin(an) * rad.y)
		return start.lerp(circle, clampf(u * 4.0, 0.0, 1.0))
	var cc2 := gp + Vector2(10.0, -120.0) * gs
	var q0 := cc2 + Vector2(cos(-PI * 0.5 + 0.2) * 110.0 * gs * 0.55, sin(-PI * 0.5 + 0.2) * 150.0 * gs * 0.55)
	var v := _ease((tt - 2.8) / 3.0)
	return q0.lerp(peak + Vector2(-50.0, 30.0), v) + Vector2(0, -sin(v * PI) * 180.0)


## 6: kıvılcım donmuş ormanın üstünden uçar, oyunun adı belirir
func _flight(c: CanvasItem, w: float, h: float, lt: float) -> void:
	_cam(c, Vector2(w * 0.5, h * 0.5), lerpf(1.06, 1.0, _ease(lt / 4.0)))
	Cine.grad(c, Rect2(-200, -300, w + 400, h + 600), Color(0.015, 0.02, 0.06), Color(0.09, 0.1, 0.18))
	_stars(c, w, h, 0.9, lt * 8.0)
	var src := Vector2(w * 0.86, h * 0.5)
	Cine.glow(c, src, 200.0, Color(1.0, 0.75, 0.35, 0.3 + 0.15 * sin(_t * 2.4)))
	Cine.ridge(c, w, h * 0.6, 140.0, 2.0, Color(0.08, 0.09, 0.15), h + 300.0, lt * 30.0)
	Cine.forest(c, w, h * 0.68, 0.8, Color(0.05, 0.06, 0.1), 3.0, lt * 90.0, 0.9)
	Cine.fog(c, w, h * 0.72, _t * 4.0, Color(0.6, 0.7, 0.9, 0.12), 40.0)
	# Uzaklarda parıldayan güneş parçaları: yolculuğun hedefleri
	for i in 5:
		var sp := Vector2(fposmod(w * 0.2 + i * 230.0 - lt * 60.0, w + 200.0) - 100.0, h * (0.58 + 0.04 * sin(i * 2.0)))
		Cine.shard(c, sp, 0.55, 0.5 + 0.5 * sin(_t * 3.0 + i), _t)
	Cine.forest(c, w, h * 0.82, 1.5, Color(0.02, 0.025, 0.045), 9.0, lt * 240.0, 1.0)
	var p := Vector2(w * 0.42, h * 0.5 + sin(lt * 2.2) * 30.0)
	for i in 16:
		var q := p + Vector2(-i * 22.0, sin(lt * 2.2 - i * 0.25) * 30.0 - sin(lt * 2.2) * 30.0 + 10.0)
		c.draw_circle(q, 6.0 - i * 0.33, Color(1.0, 0.65, 0.25, 0.6 - i * 0.036))
	Cine.hero(c, p, 1.4, _t, 0.0, 0.0, Vector2(1.0, 0.0))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Cine.flakes(c, w, h, _t, 70, Color(0.9, 0.95, 1.0, 0.6), 50.0, -180.0, 2.2)
	var ta := clampf((lt - 0.6) / 1.2, 0.0, 1.0)
	if ta > 0.0:
		var fs := 104
		var title := "ASHBOUND"
		var tw := Cine.FontBold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := Vector2((w - tw) * 0.5, h * 0.24 + (1.0 - ta) * 20.0)
		Cine.glow(c, tp + Vector2(tw * 0.5, -36.0), 300.0, Color(1.0, 0.5, 0.2, 0.25 * ta))
		c.draw_string_outline(Cine.FontBold, tp, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(0, 0, 0, 0.5 * ta))
		c.draw_string(Cine.FontBold, tp, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.8, 0.5, ta))
		_cue("title", "fever", -6.0)
	Cine.story_text(c, _texts[5], w, h * 0.24 + 70.0, 32, clampf((lt - 1.6) / 1.0, 0.0, 1.0), Color(1.0, 0.75, 0.5))
