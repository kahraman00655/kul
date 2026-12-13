extends Control
## Final: "Uzun Gece"nin sırrı. Kaynak bir ateş değil, eski güneşin soğumuş kalbi.
## Her Uzun Gece'de bir kıvılcım yola çıkar ve güneş olur. Bu kez o kıvılcım sensin.
## Dokunmak bir sonraki sahneye geçirir. Sonunda `finished` verir.

signal finished

const Cine := preload("res://scripts/cine.gd")

## [başlangıç saniyesi, metin]
const SCENES := [
	[0.0, "Güneş Ocağı'na ulaştın.\nKocaman ama buz gibi, içi kapkaranlık."],
	[6.0, "İçinde tek bir kıvılcım bile kalmamıştı.\nGüneş bu yüzden sönmüştü."],
	[12.0, "Taşlarında yüzlerce alev resmi vardı:\nher Uzun Gece'de bir kıvılcım gelip onu yakmıştı."],
	[18.0, "Şimdi sıra sendeydi. Ocağa atladın...\n...ve güneş yeniden yandı!"],
	[24.5, "Köyde ocaklar birer birer yandı.\nNine gökyüzüne baktı ve gülümsedi."],
	[31.0, "Buzlar eridi, Soğuk geri çekildi.\nDünya yeniden ısındı."],
	[37.5, ""],
]
const END_T := 37.5

var view := Vector2(720, 1280)
var flame_col := Color(1.0, 0.55, 0.2)
var _t := -1.2          # baştaki karartma
var _done := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if not tap:
		return
	accept_event()
	if _t >= END_T + 1.0:
		_finish()
		return
	for sc: Array in SCENES:
		if float(sc[0]) > _t + 0.3:
			_t = float(sc[0])
			return


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _scene_index() -> int:
	var idx := 0
	for i in SCENES.size():
		if _t >= float(SCENES[i][0]):
			idx = i
	return idx


func _draw() -> void:
	var w := view.x
	var h := view.y
	if _t < 0.0:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, clampf(1.0 + _t / 1.2, 0.0, 1.0)))
		return
	var si := _scene_index()
	var lt: float = _t - float(SCENES[si][0])
	var nxt: float = float(SCENES[si + 1][0]) if si + 1 < SCENES.size() else END_T + 99.0
	var slen: float = nxt - float(SCENES[si][0])
	match si:
		0, 1:
			_core(w, h, si, lt)
		2:
			_wall(w, h, lt)
		3:
			_ignite(w, h, lt)
		4:
			_dawn_village(w, h, lt)
		5:
			_cold_melts(w, h, lt)
		_:
			_end(w, h, lt)
	var fade := clampf(1.0 - lt / 0.6, 0.0, 1.0)
	if si == 3:
		fade = 0.0  # tutuşma sahnesi beyaz parlamayla açılır
	if fade > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, fade))
	Cine.frame(self, w, h, 1.0 if si < 6 else 0.0)
	var text: String = SCENES[si][1]
	if text != "":
		var ta := clampf((lt - 0.5) / 1.4, 0.0, 1.0) * clampf((slen - lt) / 0.5, 0.0, 1.0)
		Cine.story_text(self, tr(text), w, h - 250.0, 31, ta)
		if _t > 1.0:
			draw_string(Cine.Font600, Vector2(0, h - 34.0), tr("Dokun: devam"), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(1, 1, 1, 0.3))


func _night_sky(w: float, h: float, drift: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.02, 0.015, 0.03), Color(0.12, 0.04, 0.05))
	for i in 60:
		var sx := fposmod(i * 137.5 - drift, w)
		var sy := fposmod(i * 91.3, h * 0.55)
		draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, 0.25 + 0.25 * sin(_t * 2.0 + i)))


## Kaynak: kraterin ortasında dev, soğumuş bir küre. İçinde zayıf, kalp gibi atan kırmızılık.
func _core(w: float, h: float, si: int, lt: float) -> void:
	_night_sky(w, h, _t * 4.0)
	var zoom := 1.0 if si == 0 else 1.0 + 0.25 * clampf(lt / 5.0, 0.0, 1.0)
	var c := Vector2(w * 0.5, h * 0.5)
	draw_set_transform(c * (1.0 - zoom), 0.0, Vector2(zoom, zoom))
	var beat := 0.4 + 0.6 * pow(maxf(0.0, sin(_t * 2.2)), 8.0)
	var r := 190.0
	Cine.glow(self, c, r * 2.0, Color(0.9, 0.15, 0.1, 0.25 * beat))
	draw_circle(c, r, Color(0.09, 0.07, 0.08))
	draw_circle(c + Vector2(-30, -30), r * 0.8, Color(0.12, 0.09, 0.1))
	# Çatlaklar: içten sızan sönük kırmızı
	var cracks := [[Vector2(-120, -40), Vector2(-60, -10), Vector2(-20, -60), Vector2(30, -30)], [Vector2(40, 60), Vector2(90, 20), Vector2(140, 50)], [Vector2(-80, 90), Vector2(-20, 70), Vector2(10, 120)]]
	for cr: Array in cracks:
		var pts := PackedVector2Array()
		for q: Vector2 in cr:
			pts.append(c + q)
		draw_polyline(pts, Color(1.0, 0.3, 0.15, 0.25 + 0.5 * beat), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Krater kenarları
	Cine.ridge(self, w, h * 0.82, 120.0, 4.0, Color(0.05, 0.03, 0.04), h)
	# Kıvılcım yaklaşır
	var k := clampf(_t / 12.0, 0.0, 1.0)
	var p := Vector2(w * 0.15, h * 0.72).lerp(Vector2(w * 0.32, h * 0.62), k) + Vector2(0, sin(_t * 2.0) * 14.0)
	Cine.ember(self, p, 0.8, _t, flame_col)
	Cine.flakes(self, w, h, _t, 40, Color(1.0, 0.5, 0.3, 0.35), -30.0, 10.0, 2.0)


## Harabedeki duvar: yüzlerce küçük alev çizimi, her biri bir Uzun Gece
func _wall(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.09, 0.07, 0.07), Color(0.04, 0.03, 0.035))
	for row in 9:
		for col in 6:
			var idx := row * 6 + col
			var appear := clampf((lt * 9.0 - idx * 0.16), 0.0, 1.0)
			if appear <= 0.0:
				continue
			var p := Vector2(80.0 + col * 112.0 + (row % 2) * 30.0, 170.0 + row * 95.0)
			draw_rect(Rect2(p.x - 40.0, p.y - 46.0, 80.0, 86.0), Color(0.12, 0.1, 0.1, appear))
			Cine.flame(self, p + Vector2(0, 26), 12.0, 30.0, Color(0.75, 0.45, 0.25, 0.7 * appear), 0.0)
			# Her çizimin altında küçük bir güneş
			draw_arc(p + Vector2(0, -32), 7.0, 0.0, TAU, 12, Color(0.8, 0.6, 0.35, 0.5 * appear), 2.0)
	# Son boşluk: senin yerin
	var mine := Vector2(80.0 + 5 * 112.0 + 30.0, 170.0 + 8 * 95.0)
	var ma := clampf((lt - 3.0) / 1.0, 0.0, 1.0)
	if ma > 0.0:
		Cine.glow(self, mine, 120.0, Color(1.0, 0.6, 0.25, 0.6 * ma))
		Cine.ember(self, mine + Vector2(0, 20), 0.6, _t, flame_col)


## Kıvılcım kalbe girer: beyaz parlama, kalp tutuşur, güneş doğar
func _ignite(w: float, h: float, lt: float) -> void:
	var c := Vector2(w * 0.5, h * 0.45)
	var k := clampf((lt - 1.4) / 2.5, 0.0, 1.0)
	var sky_top := Color(0.02, 0.015, 0.03).lerp(Color(0.35, 0.2, 0.35), k)
	var sky_bot := Color(0.12, 0.04, 0.05).lerp(Color(1.0, 0.6, 0.3), k)
	Cine.grad(self, Rect2(0, 0, w, h), sky_top, sky_bot)
	var r := lerpf(170.0, 150.0, k)
	if k <= 0.0:
		draw_circle(c, r, Color(0.09, 0.07, 0.08))
		var e := clampf(lt / 1.4, 0.0, 1.0)
		var p := Vector2(w * 0.3, h * 0.6).lerp(c, e * e)
		Cine.ember(self, p, 0.8 * (1.0 - e * 0.5), _t, flame_col)
	else:
		# Işınlar
		for i in 16:
			var a := i * TAU / 16.0 + _t * 0.15
			var len := (260.0 + 90.0 * sin(_t * 3.0 + i)) * k
			draw_line(c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a), sin(a)) * (r + len), Color(1.0, 0.85, 0.5, 0.35 * k), 6.0)
		Cine.glow(self, c, 520.0 * k, Color(1.0, 0.7, 0.3, 0.8 * k))
		draw_circle(c, r, Color(0.09, 0.07, 0.08).lerp(Color(1.0, 0.82, 0.45), k))
		draw_circle(c, r * 0.7, Color(1.0, 0.95, 0.75, k))
	Cine.ridge(self, w, h * 0.82, 120.0, 4.0, Color(0.05, 0.03, 0.04).lerp(Color(0.3, 0.14, 0.12), k), h)
	# Parlama
	var flash := clampf(1.0 - absf(lt - 1.5) / 0.6, 0.0, 1.0)
	if flash > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.97, 0.9, flash))


## Şafak: köyde pencereler birer birer yanar, önde Nine gökyüzüne bakar
func _dawn_village(w: float, h: float, lt: float) -> void:
	var k := clampf(lt / 4.0, 0.0, 1.0)
	Cine.grad(self, Rect2(0, 0, w, h * 0.62), Color(0.25, 0.15, 0.3).lerp(Color(0.4, 0.5, 0.75), k), Color(1.0, 0.55, 0.3).lerp(Color(1.0, 0.8, 0.55), k))
	var sun := Vector2(w * 0.5, h * 0.5 - k * 140.0)
	Cine.glow(self, sun, 380.0, Color(1.0, 0.7, 0.35, 0.6))
	draw_circle(sun, 90.0, Color(1.0, 0.88, 0.55))
	Cine.ridge(self, w, h * 0.56, 120.0, 1.0, Color(0.45, 0.28, 0.35), h)
	Cine.ridge(self, w, h * 0.62, 80.0, 3.0, Color(0.32, 0.2, 0.26), h)
	Cine.forest(self, w, h * 0.66, 0.9, Color(0.2, 0.12, 0.16), 2.0, 0.0, 0.6 * (1.0 - k))
	Cine.grad(self, Rect2(0, h * 0.66, w, h * 0.34), Color(0.75, 0.68, 0.7).lerp(Color(0.45, 0.32, 0.25), k), Color(0.25, 0.18, 0.18))
	var xs := [0.14, 0.33, 0.52, 0.71, 0.88]
	var ys := [0.73, 0.70, 0.74, 0.71, 0.75]
	var sc := [0.85, 0.75, 1.0, 0.8, 0.9]
	for i in xs.size():
		var on: float = clampf((lt - 0.8 - [2, 0, 4, 1, 3][i] * 0.5) / 0.4, 0.0, 1.0)
		Cine.house(self, Vector2(w * float(xs[i]), h * float(ys[i])), float(sc[i]), Color(0.32, 0.2, 0.18), on, _t + i)
	Cine.grandma(self, Vector2(w * 0.24, h * 0.9), 1.3, Color(0.1, 0.06, 0.06), 0.6)
	# Erirken düşen son kar taneleri
	Cine.flakes(self, w, h, _t, int(50 * (1.0 - k)), Color(1, 1, 1, 0.6 * (1.0 - k)), 60.0, -20.0, 2.4)


## Soğuk: güneş ışığında eriyen karanlık bir siluet; içinden küçük bir kıvılcım çıkar
func _cold_melts(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.35, 0.45, 0.7), Color(1.0, 0.78, 0.55))
	Cine.glow(self, Vector2(w * 0.5, h * 0.18), 400.0, Color(1.0, 0.85, 0.55, 0.6))
	Cine.ridge(self, w, h * 0.7, 100.0, 6.0, Color(0.5, 0.35, 0.38), h)
	var melt := clampf(lt / 4.5, 0.0, 1.0)
	var c := Vector2(w * 0.5, h * 0.55)
	# Karanlık siluet: parçalara ayrılarak dağılır
	for i in 40:
		var a := i * 2.399
		var rr := 30.0 + fposmod(i * 37.0, 120.0)
		var base := c + Vector2(cos(a) * rr * 0.7, sin(a) * rr - 40.0)
		var drift := Vector2(sin(i * 1.7) * 160.0, -200.0 - fposmod(i * 53.0, 150.0)) * melt
		draw_circle(base + drift, (26.0 - fposmod(i * 7.0, 14.0)) * (1.0 - melt), Color(0.05, 0.05, 0.1, 0.85 * (1.0 - melt)))
	# İçinden çıkan küçük, sönük kıvılcım: barışır, yükselir
	var sa := clampf((lt - 2.0) / 2.0, 0.0, 1.0)
	if sa > 0.0:
		Cine.ember(self, c + Vector2(0, -60.0 - sa * 80.0), 0.45 * sa, _t, Color(0.7, 0.75, 1.0))


func _end(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.2, 0.12, 0.22), Color(1.0, 0.6, 0.32))
	var sun := Vector2(w * 0.5, h * 0.62)
	Cine.glow(self, sun, 480.0, Color(1.0, 0.75, 0.4, 0.7))
	draw_circle(sun, 110.0, Color(1.0, 0.9, 0.62))
	Cine.ridge(self, w, h * 0.76, 120.0, 2.0, Color(0.28, 0.13, 0.16), h)
	var a := clampf(lt / 1.0, 0.0, 1.0)
	var fs := 100
	var tw := Cine.FontBold.get_string_size("ASHBOUND", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var tp := Vector2((w - tw) * 0.5, h * 0.22)
	draw_string_outline(Cine.FontBold, tp, "ASHBOUND", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(0, 0, 0, 0.35 * a))
	draw_string(Cine.FontBold, tp, "ASHBOUND", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.85, a))
	Cine.story_text(self, tr("Güneşi sen yaktın."), w, h * 0.22 + 70.0, 40, clampf((lt - 0.8) / 1.0, 0.0, 1.0), Color(1.0, 0.92, 0.75))
	Cine.story_text(self, tr("Ama bir gün Uzun Gece yine gelecek..."), w, h * 0.22 + 140.0, 26, clampf((lt - 2.2) / 1.0, 0.0, 1.0), Color(0.35, 0.12, 0.12))
	if lt > 1.0:
		draw_string(Cine.Font600, Vector2(0, h * 0.92), tr("Devam etmek için dokun"), HORIZONTAL_ALIGNMENT_CENTER, w, 28, Color(1, 1, 1, 0.55 + 0.3 * sin(_t * 3.0)))
