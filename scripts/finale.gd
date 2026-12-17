extends Control
## Final: "Güneşin Parçaları". Kıvılcım Güneş Ocağı'na varır, Ayaz son kez karşısına çıkar,
## topladığı parçalar birleşir ve güneş yeniden doğar. Köy ısınır; kıvılcım Nine'nin fenerine döner.
## Dokunmak bir sonraki sahneye geçirir. Sonunda `finished` verir.

signal finished

const Cine := preload("res://scripts/cine.gd")

## [başlangıç saniyesi, metin]
const SCENES := [
	[0.0, "Sonunda Güneş Ocağı'na vardın.\nTopladığın güneş parçaları etrafında parlıyordu."],
	[6.5, "Ama Ayaz seni bekliyordu.\nUludu ve bütün dağ buz kesti."],
	[12.5, "Korkmadın. Bütün gücünle parladın!\nParçalar birleşmeye başladı..."],
	[18.5, "...ve güneş yeniden doğdu!\nAyaz eriyip rüzgâra karıştı."],
	[25.0, "Köyde ocaklar birer birer yandı.\nNine gökyüzüne bakıp gülümsedi."],
	[31.5, "Artık her akşam Nine'nin fenerinde\nküçük bir kıvılcım yanar. O kıvılcım sensin."],
	[38.0, ""],
]
const END_T := 38.0

var view := Vector2(720, 1280)
var flame_col := Color(1.0, 0.55, 0.2)
var _t := -1.2          # baştaki karartma
var _done := false
var _last_tap := 0
var sfx: Node = null
var _played := {}


func _cue(key: String) -> void:
	if _played.has(key) or sfx == null:
		return
	_played[key] = true
	var ids := {"howl": "boss", "power": "fever"}
	sfx.play(ids.get(key, "flare"), -6.0, 0.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if not tap:
		return
	accept_event()
	var now := Time.get_ticks_msec()
	if now - _last_tap < 350:
		return
	_last_tap = now
	if _t >= END_T + 1.0:
		_finish()
		return
	# İlk dokunuş yazıyı hemen gösterir, ikincisi sonraki sahneye geçer
	if _t >= 0.0:
		var start := float(SCENES[_scene_index()][0])
		if _t - start < 2.2 and _t < END_T:
			_t = start + 2.2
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
	if si < 6:
		var z := 1.0 + 0.04 * clampf(lt / minf(slen, 8.0), 0.0, 1.0)
		draw_set_transform(Vector2(w * 0.5, h * 0.5) * (1.0 - z), 0.0, Vector2(z, z))
	match si:
		0, 1, 2:
			_summit(w, h, si, lt)
		3:
			_ignite(w, h, lt)
		4:
			_dawn_village(w, h, lt)
		5:
			_lantern_home(w, h, lt)
		_:
			_end(w, h, lt)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fade := clampf(1.0 - lt / 0.6, 0.0, 1.0)
	if si == 3:
		fade = 0.0  # tutuşma sahnesi beyaz parlamayla açılır
	if fade > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, fade))
	Cine.frame(self, w, h, 1.0 if si < 6 else 0.0)
	var text: String = SCENES[si][1]
	if text != "":
		var ta := clampf((lt - 0.5) / 1.4, 0.0, 1.0) * clampf((slen - lt) / 0.5, 0.0, 1.0)
		Cine.text_band(self, w, h - 300.0, 210.0, ta)
		Cine.story_text(self, tr(text), w, h - 250.0, 31, ta)
		if _t > 1.0:
			draw_string(Cine.Font600, Vector2(0, h - 34.0), tr("Dokun: devam"), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(1, 1, 1, 0.3))


func _night_sky(w: float, h: float, drift: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.02, 0.015, 0.03), Color(0.12, 0.04, 0.05))
	for i in 60:
		var sx := fposmod(i * 137.5 - drift, w)
		var sy := fposmod(i * 91.3, h * 0.55)
		draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, 0.25 + 0.25 * sin(_t * 2.0 + i)))


## Dağın tepesi: taş Güneş Ocağı, etrafında dönen parçalar. 1: Ayaz yükselir. 2: kıvılcım parlar, parçalar birleşir
func _summit(w: float, h: float, si: int, lt: float) -> void:
	var frost := 0.0
	if si == 1:
		frost = clampf(lt / 3.0, 0.0, 1.0)
	elif si == 2:
		frost = clampf(1.0 - lt / 4.0, 0.0, 1.0)
	_night_sky(w, h, _t * 4.0)
	if frost > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0.3, 0.45, 0.8, 0.18 * frost))
	var altar := Vector2(w * 0.5, h * 0.66)
	# Ayaz: ocağın arkasından yükselir; parlamada geri çekilir
	if si >= 1:
		var rise := clampf(lt / 2.2, 0.0, 1.0) if si == 1 else 1.0
		var back := clampf(lt / 4.0, 0.0, 1.0) if si == 2 else 0.0
		var wa := rise * (1.0 - back * 0.8)
		var jaw := clampf((lt - 2.0) / 0.5, 0.0, 1.0) if si == 1 else 1.0 - back
		if si == 1 and lt > 2.0:
			_cue("howl")
		Cine.wolf(self, Vector2(w * 0.66 + back * 160.0, h * 0.44 - rise * 150.0 + back * 60.0), 460.0 * (1.0 - back * 0.3), -1.0, jaw, wa, _t)
	# Dağın tepesi
	draw_colored_polygon(PackedVector2Array([Vector2(-20, h), Vector2(-20, h * 0.78), Vector2(w * 0.3, h * 0.7), Vector2(w * 0.7, h * 0.7), Vector2(w + 20, h * 0.8), Vector2(w + 20, h)]), Color(0.08, 0.07, 0.1).lerp(Color(0.5, 0.6, 0.8), frost * 0.35))
	# Taş ocak: geniş taban, iç çukur, kenarında güneş işaretleri
	draw_rect(Rect2(altar.x - 170, altar.y - 40, 340, 64), Color(0.2, 0.17, 0.18))
	draw_rect(Rect2(altar.x - 190, altar.y + 18, 380, 30), Color(0.15, 0.13, 0.14))
	draw_rect(Rect2(altar.x - 130, altar.y - 54, 260, 18), Color(0.05, 0.04, 0.05))
	draw_line(Vector2(altar.x - 170, altar.y - 40), Vector2(altar.x + 170, altar.y - 40), Color(0.45, 0.38, 0.36), 3.0)
	for k in 5:
		var mx := altar.x - 120.0 + k * 60.0
		draw_arc(Vector2(mx, altar.y - 2), 8.0, 0.0, TAU, 12, Color(1.0, 0.75, 0.4, 0.25 + (0.5 if si == 2 else 0.0)), 2.0)
	# Kıvılcım ve parçalar
	var p := Vector2(w * 0.5, h * 0.575)
	if si == 0:
		var k0 := clampf(lt / 3.5, 0.0, 1.0)
		p = Vector2(w * 0.1, h * 0.66).lerp(Vector2(w * 0.5, h * 0.575), k0 * k0 * (3.0 - 2.0 * k0)) + Vector2(0, sin(_t * 2.0) * 10.0)
	else:
		p += Vector2(0, sin(_t * 2.0) * 8.0)
	var power := clampf(lt / 3.0, 0.0, 1.0) if si == 2 else 0.0
	var spin := _t * (0.9 + power * 3.0)
	var rad := 120.0 * (1.0 - power * 0.85)
	for i in 14:
		var a := spin + i * TAU / 14.0
		var sp := p + Vector2(cos(a) * rad, sin(a) * rad * 0.45 - 20.0)
		Cine.shard(self, sp, 0.9 + power * 0.4, 1.0, _t + i)
	if power > 0.0:
		Cine.glow(self, p, 260.0 * power, Color(1.0, 0.75, 0.35, 0.6 * power))
		_cue("power")
	var mood := 1.0 if si == 0 and lt > 3.5 else 0.0
	var look := Vector2(0.9, -0.4) if si == 1 else Vector2(0.0, 0.0)
	Cine.hero(self, p, 1.4 + power * 0.8, _t, mood, 0.0, look, flame_col)
	if frost > 0.0:
		Cine.flakes(self, w, h, _t, int(80 * frost), Color(0.9, 0.95, 1.0, 0.7 * frost), 70.0, -140.0, 2.4)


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
	# Ayaz güneş ışığında erir: soluklaşır, buhar olup rüzgâra karışır
	if k > 0.0:
		var melt := clampf(k * 1.3, 0.0, 1.0)
		Cine.wolf(self, Vector2(w * 0.82 + melt * 120.0, h * 0.62 - melt * 60.0), 360.0, 1.0, 0.0, 1.0 - melt, _t)
		for i in 24:
			var ph := fposmod(lt * 0.4 + i * 0.041, 1.0)
			var mp := Vector2(w * 0.78 + sin(i * 2.3) * 120.0 + ph * 200.0, h * 0.6 - ph * 300.0 + cos(i * 1.7) * 60.0)
			draw_circle(mp, 6.0 + ph * 18.0, Color(0.85, 0.93, 1.0, 0.3 * (1.0 - ph) * (1.0 - melt * 0.5)))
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
		Cine.house(self, Vector2(w * float(xs[i]), h * float(ys[i])), float(sc[i]), Color(0.32, 0.2, 0.18), on, _t + i, 0.8 * (1.0 - k))
	Cine.grandma(self, Vector2(w * 0.17, h * 0.79), 1.15, Color(0.1, 0.06, 0.06), 0.6, 0.85, 0.9)
	# Erirken düşen son kar taneleri
	Cine.flakes(self, w, h, _t, int(50 * (1.0 - k)), Color(1, 1, 1, 0.6 * (1.0 - k)), 60.0, -20.0, 2.4)


## Akşam: pencerenin önünde Nine'nin feneri, içinde gülümseyen kıvılcım; dışarıda güneş batıyor
func _lantern_home(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.2, 0.1, 0.12), Color(0.08, 0.05, 0.06))
	# Pencere: dışarıda gün batımı ve ışıklı köy
	var win := Rect2(w * 0.14, h * 0.16, w * 0.72, h * 0.36)
	Cine.grad(self, win, Color(0.45, 0.3, 0.5), Color(1.0, 0.62, 0.35))
	Cine.glow(self, Vector2(win.get_center().x, win.end.y - 60.0), 200.0, Color(1.0, 0.75, 0.4, 0.6))
	draw_circle(Vector2(win.get_center().x, win.end.y - 50.0), 60.0, Color(1.0, 0.85, 0.55))
	draw_colored_polygon(PackedVector2Array([Vector2(win.position.x, win.end.y), Vector2(win.position.x, win.end.y - 70.0), Vector2(win.position.x + win.size.x * 0.4, win.end.y - 40.0), Vector2(win.end.x, win.end.y - 80.0), win.end]), Color(0.3, 0.17, 0.2))
	var frame_c := Color(0.12, 0.07, 0.06)
	draw_rect(win, frame_c, false, 16.0)
	draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), frame_c, 10.0)
	draw_line(Vector2(win.position.x, win.get_center().y), Vector2(win.end.x, win.get_center().y), frame_c, 10.0)
	# Pervaz
	draw_rect(Rect2(0, h * 0.55, w, 40.0), Color(0.22, 0.13, 0.1))
	draw_rect(Rect2(0, h * 0.55 + 40.0, w, h), Color(0.1, 0.06, 0.06))
	var base := Vector2(w * 0.5, h * 0.55 + 4.0)
	var ls := 1.6
	Cine.lantern(self, base, ls, 1.0)
	var fp := Vector2(w * 0.5, base.y - 24.0 * ls - 110.0 * ls * 0.12)
	# Göz kırpma: tek göz kapanır gibi görünsün diye kısa mutlu an
	var mood := 1.0 if fposmod(lt, 3.0) > 2.2 else 0.0
	Cine.hero(self, fp, 1.5 + 0.05 * sin(_t * 6.0), _t, mood, 0.0, Vector2(0.0, 0.2), flame_col)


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
	Cine.story_text(self, tr("Teşekkürler, küçük kıvılcım!"), w, h * 0.22 + 140.0, 28, clampf((lt - 2.2) / 1.0, 0.0, 1.0), Color(0.4, 0.15, 0.1))
	if lt > 1.0:
		draw_string(Cine.Font600, Vector2(0, h * 0.92), tr("Devam etmek için dokun"), HORIZONTAL_ALIGNMENT_CENTER, w, 28, Color(1, 1, 1, 0.55 + 0.3 * sin(_t * 3.0)))
