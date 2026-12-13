extends Control
## Giriş sahnesi: "Uzun Gece" (yaklaşık 24 sn). Dokunmak sonraki sahneye geçer, "Atla" hepsini geçer.
## 1) Akşam, ocakları yanan köy ve büyük güneş  2) Güneş söner, pencereler birer birer kararır
## 3) Son ocak: Nine son közü avuçlarına alır  4) Kapıda közü rüzgâra verir, uzakta Kaynak'ın ışığı
## 5) Kıvılcım donmuş ormanın üstünden uçar, oyun adı.

signal finished

const Cine := preload("res://scripts/cine.gd")
const SCENES := [0.0, 5.5, 11.0, 16.5, 22.0]
const DUR := 27.0

var sfx: Node = null
var _t := 0.0
var _done := false
var _played := {}
var _texts: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texts = [
		tr("Eskiden dünya sıcacıktı.\nGökte güneş, evlerde ocaklar yanardı."),
		tr("Bir gün güneş söndü.\nDünya karanlığa gömüldü: Uzun Gece başladı."),
		tr("Ocaklar birer birer söndü.\nKöyde tek bir köz kaldı."),
		tr("Yaşlı nine közü avucuna alıp fısıldadı:\n\"Dağların ardında Güneş Ocağı var.\nGüneş orada yanardı. Git, onu yeniden yak.\""),
		tr("Sen o son kıvılcımsın.\nYolda odun yakıp sıcak kal, sakın sönme."),
	]


func _gui_input(event: InputEvent) -> void:
	var p := Vector2(-1, -1)
	if event is InputEventMouseButton and event.pressed:
		p = event.position
	elif event is InputEventScreenTouch and event.pressed:
		p = event.position
	else:
		return
	accept_event()
	# Sağ üst köşe: tamamen atla
	if p.x > size.x - 170.0 and p.y < 150.0:
		_finish()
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
	queue_redraw()


func _scene() -> int:
	var i := 0
	for k in SCENES.size():
		if _t >= SCENES[k]:
			i = k
	return i


func _draw() -> void:
	var w := size.x
	var h := size.y
	var si := _scene()
	var lt: float = _t - float(SCENES[si])
	var nxt: float = SCENES[si + 1] if si + 1 < SCENES.size() else DUR
	var slen: float = nxt - float(SCENES[si])
	match si:
		0, 1:
			_village(w, h, si, lt)
		2:
			_hearth(w, h, lt)
		3:
			_door(w, h, lt)
		_:
			_flight(w, h, lt)
	# Sahne geçişlerinde kısa karartma
	var fade := clampf(1.0 - lt / 0.6, 0.0, 1.0) if si > 0 else clampf(1.0 - _t / 1.0, 0.0, 1.0)
	fade = maxf(fade, clampf((lt - (slen - 0.4)) / 0.4, 0.0, 1.0) if si != 0 else 0.0)
	if fade > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, fade))
	Cine.frame(self, w, h, 1.0 if si < 4 else clampf(1.0 - lt / 2.0, 0.0, 1.0))
	# Hikâye metni
	var ta := clampf((lt - 0.5) / 1.4, 0.0, 1.0) * clampf((slen - lt) / 0.5, 0.0, 1.0)
	if si < 4:
		Cine.story_text(self, _texts[si], w, h - 250.0, 33, ta)
	# Atla
	draw_string(Cine.Font600, Vector2(w - 150.0, 62.0), tr("Atla") + "  ›", HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 26, Color(1, 1, 1, 0.55))
	if si < 4 and lt > 2.5:
		draw_string(Cine.Font600, Vector2(0, h - 34.0), tr("Dokun: devam"), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(1, 1, 1, 0.3 + 0.15 * sin(_t * 3.0)))


## 1-2: akşam köyü; ikinci sahnede güneş söner, kar başlar, pencereler kararır
func _village(w: float, h: float, si: int, lt: float) -> void:
	var dim := 0.0 if si == 0 else clampf(lt / 3.2, 0.0, 1.0)
	# Hafif kamera yaklaşması
	var zoom := 1.0 + 0.05 * clampf(_t / 11.0, 0.0, 1.0)
	draw_set_transform(Vector2(w * 0.5, h * 0.55) * (1.0 - zoom), 0.0, Vector2(zoom, zoom))
	var top := Color(0.32, 0.16, 0.32).lerp(Color(0.02, 0.025, 0.06), dim)
	var mid := Color(1.0, 0.55, 0.28).lerp(Color(0.05, 0.06, 0.12), dim)
	Cine.grad(self, Rect2(0, 0, w, h * 0.62), top, mid)
	# Güneş: titrer, küçülür, soğuk bir diske döner
	var sun := Vector2(w * 0.5, h * 0.42)
	var flick := 1.0
	if si == 1 and lt < 2.4:
		flick = 0.75 + 0.25 * sin(lt * 40.0) * sin(lt * 13.0)
		_cue("dim", "hiss", -4.0)
	var sr := lerpf(110.0, 70.0, dim)
	var scol := Color(1.0, 0.78, 0.4).lerp(Color(0.18, 0.2, 0.26), dim)
	Cine.glow(self, sun, lerpf(420.0, 60.0, dim) * flick, Color(1.0, 0.6, 0.25, 0.55 * (1.0 - dim) * flick))
	draw_circle(sun, sr, scol)
	if dim > 0.6:
		draw_arc(sun, sr, 0.0, TAU, 48, Color(0.6, 0.65, 0.8, 0.25 * (dim - 0.6) / 0.4), 2.0)
	# Yıldızlar güneş sönünce belirir
	if dim > 0.4:
		for i in 50:
			var sx := fposmod(i * 137.5, w)
			var sy := fposmod(i * 91.3, h * 0.5)
			draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, (dim - 0.4) * (0.4 + 0.3 * sin(_t * 2.0 + i))))
	# Katmanlı dağlar ve orman
	Cine.ridge(self, w, h * 0.56, 120.0, 1.0, Color(0.36, 0.2, 0.3).lerp(Color(0.06, 0.07, 0.11), dim), h)
	Cine.ridge(self, w, h * 0.62, 80.0, 3.0, Color(0.24, 0.13, 0.2).lerp(Color(0.04, 0.05, 0.08), dim), h)
	Cine.forest(self, w, h * 0.66, 0.9, Color(0.14, 0.08, 0.12).lerp(Color(0.03, 0.035, 0.06), dim), 2.0, 0.0, dim)
	var ground := Color(0.16, 0.09, 0.1).lerp(Color(0.6, 0.66, 0.78), dim * 0.35)
	Cine.grad(self, Rect2(0, h * 0.66, w, h * 0.34), ground, ground.darkened(0.6))
	# Köy: beş ev; ikinci sahnede pencereler sırayla söner
	var xs := [0.14, 0.33, 0.52, 0.71, 0.88]
	var ys := [0.73, 0.70, 0.74, 0.71, 0.75]
	var sc := [0.85, 0.75, 1.0, 0.8, 0.9]
	var wall := Color(0.3, 0.17, 0.15).lerp(Color(0.1, 0.1, 0.14), dim)
	for i in xs.size():
		var lit := 1.0
		if si == 1:
			var off_t: float = 1.6 + [3, 0, 4, 1, 2][i] * 0.55
			lit = clampf(1.0 - (lt - off_t) / 0.35, 0.0, 1.0)
			if lit <= 0.0:
				_cue("off%d" % i, "hiss", -16.0)
		Cine.house(self, Vector2(w * xs[i], h * ys[i]), sc[i], wall, lit, _t + i)
	# Kar
	if dim > 0.0:
		Cine.flakes(self, w, h, _t, int(90 * dim), Color(0.9, 0.95, 1.0, 0.8 * dim), 70.0, -25.0, 2.6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 3: son ocak. Karanlık oda, sönmekte olan ocak, Nine son közü avuçlarına alır.
func _hearth(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.02, 0.02, 0.035), Color(0.05, 0.035, 0.04))
	var floor_y := h * 0.72
	draw_rect(Rect2(0, floor_y, w, h - floor_y), Color(0.035, 0.03, 0.035))
	# Taş ocak
	var hx := w * 0.66
	draw_rect(Rect2(hx - 130.0, floor_y - 260.0, 260.0, 260.0), Color(0.09, 0.075, 0.075))
	draw_rect(Rect2(hx - 90.0, floor_y - 170.0, 180.0, 170.0), Color(0.015, 0.012, 0.015))
	draw_rect(Rect2(hx - 150.0, floor_y - 285.0, 300.0, 30.0), Color(0.12, 0.1, 0.1))
	# Sönmekte olan közler
	var fade := clampf(1.0 - lt / 4.0, 0.25, 1.0)
	for i in 7:
		var cp := Vector2(hx - 60.0 + i * 20.0, floor_y - 14.0 - (i % 2) * 8.0)
		draw_circle(cp, 9.0, Color(0.9, 0.3 + 0.1 * sin(_t * 4.0 + i), 0.08, 0.7 * fade))
	Cine.glow(self, Vector2(hx, floor_y - 30.0), 220.0, Color(1.0, 0.4, 0.12, 0.35 * fade))
	# Pencereden giren don: kenarlardan beyazlık
	var frost := clampf(lt / 5.0, 0.0, 1.0)
	for i in 6:
		draw_rect(Rect2(0, 0, 18.0 * i * frost, h), Color(0.75, 0.85, 1.0, 0.025 * frost))
	# Nine: ocağa uzanır, son közü alır; köz avucunda parlar
	var take := clampf((lt - 1.0) / 1.6, 0.0, 1.0)
	var gp := Vector2(w * 0.3, floor_y)
	var ember_p := Vector2(hx - 20.0, floor_y - 20.0).lerp(gp + Vector2(66.0, -116.0) * 1.35, take * take * (3.0 - 2.0 * take))
	# Közün ışığı Nine'yi aydınlatır
	Cine.glow(self, ember_p, 300.0, Color(1.0, 0.5, 0.18, 0.55))
	Cine.grandma(self, gp, 1.35, Color(0.05, 0.035, 0.04), take)
	# Kenar ışığı: közün tarafında ince sıcak çizgi
	draw_arc(gp + Vector2(14, -166) * 1.35, 23.0 * 1.35, -0.9, 0.7, 16, Color(1.0, 0.55, 0.25, 0.5 * take), 3.0)
	Cine.ember(self, ember_p, 0.7 + 0.08 * sin(_t * 8.0), _t)
	if take >= 1.0:
		_cue("take", "flare", -6.0)


## 4: kapıda. Nine avuçlarını açar, rüzgâr közü göğe taşır; ufukta Kaynak'ın kırmızı ışığı
func _door(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h * 0.7), Color(0.01, 0.015, 0.04), Color(0.06, 0.07, 0.13))
	for i in 70:
		var sx := fposmod(i * 137.5, w)
		var sy := fposmod(i * 91.3, h * 0.6)
		draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, 0.3 + 0.3 * sin(_t * 2.0 + i)))
	# Ufukta Kaynak: zayıf, kalp gibi atan kırmızı ışık
	var beat := 0.5 + 0.5 * pow(maxf(0.0, sin(_t * 2.4)), 6.0)
	var src := Vector2(w * 0.78, h * 0.5)
	Cine.glow(self, src, 140.0, Color(1.0, 0.2, 0.15, 0.35 * beat))
	draw_circle(src, 6.0, Color(1.0, 0.35, 0.25, 0.8))
	Cine.ridge(self, w, h * 0.55, 110.0, 5.0, Color(0.07, 0.08, 0.13), h)
	Cine.forest(self, w, h * 0.62, 0.7, Color(0.05, 0.06, 0.09), 7.0, 0.0, 0.8)
	Cine.grad(self, Rect2(0, h * 0.66, w, h * 0.34), Color(0.42, 0.47, 0.58), Color(0.12, 0.14, 0.2))
	# Kapı ve Nine
	draw_rect(Rect2(0, h * 0.4, 110.0, h * 0.3), Color(0.03, 0.025, 0.03))
	draw_rect(Rect2(20.0, h * 0.46, 70.0, h * 0.24), Color(0.6, 0.3, 0.12, 0.25))
	var gp := Vector2(w * 0.27, h * 0.7)
	var lift := clampf((lt - 1.2) / 3.2, 0.0, 1.0)
	var hand := gp + Vector2(62.0, -112.0) * 1.2
	Cine.grandma(self, gp, 1.2, Color(0.02, 0.02, 0.03), 1.0)
	# Köz rüzgârla yükselir ve Kaynak'a doğru döner
	var e := lift * lift * (3.0 - 2.0 * lift)
	var mid := Vector2(w * 0.5, h * 0.28)
	var p := hand.lerp(mid, e) + Vector2(sin(lt * 3.0) * 30.0 * e, 0.0)
	if lift > 0.0:
		_cue("lift", "world", -8.0)
		# Rüzgâr çizgileri
		for i in 6:
			var y := h * (0.3 + i * 0.06)
			var x0 := fposmod(lt * 500.0 + i * 170.0, w + 300.0) - 200.0
			draw_line(Vector2(x0, y), Vector2(x0 + 120.0, y - 18.0), Color(0.8, 0.85, 1.0, 0.12), 2.0)
	Cine.ember(self, p, 0.75 + 0.15 * e, _t)
	Cine.flakes(self, w, h, _t, 70, Color(0.9, 0.95, 1.0, 0.7), 60.0, 90.0, 2.4)


## 5: kıvılcım donmuş ormanın üstünden uçar, oyunun adı belirir
func _flight(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.015, 0.02, 0.05), Color(0.08, 0.09, 0.16))
	for i in 70:
		var sx := fposmod(i * 137.5 - lt * 6.0, w)
		var sy := fposmod(i * 91.3, h * 0.6)
		draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, 0.3 + 0.3 * sin(_t * 2.0 + i)))
	var src := Vector2(w * 0.85, h * 0.52)
	Cine.glow(self, src, 160.0, Color(1.0, 0.2, 0.15, 0.3 + 0.15 * sin(_t * 2.4)))
	Cine.ridge(self, w, h * 0.6, 140.0, 2.0, Color(0.08, 0.09, 0.14), h, lt * 30.0)
	Cine.forest(self, w, h * 0.68, 0.8, Color(0.05, 0.06, 0.1), 3.0, lt * 90.0, 0.9)
	Cine.forest(self, w, h * 0.8, 1.4, Color(0.025, 0.03, 0.05), 9.0, lt * 220.0, 1.0)
	var p := Vector2(w * 0.42, h * 0.5 + sin(lt * 2.2) * 30.0)
	# Arkada bıraktığı kıvılcım izi
	for i in 14:
		var q := p + Vector2(-i * 22.0, sin(lt * 2.2 - i * 0.25) * 30.0 - sin(lt * 2.2) * 30.0 + 10.0)
		draw_circle(q, 5.0 - i * 0.3, Color(1.0, 0.65, 0.25, 0.6 - i * 0.04))
	Cine.ember(self, p, 1.0, _t)
	Cine.flakes(self, w, h, _t, 60, Color(0.9, 0.95, 1.0, 0.6), 50.0, -160.0, 2.2)
	# Oyun adı
	var ta := clampf((lt - 0.6) / 1.2, 0.0, 1.0)
	if ta > 0.0:
		var fs := 104
		var title := "ASHBOUND"
		var tw := Cine.FontBold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := Vector2((w - tw) * 0.5, h * 0.24 + (1.0 - ta) * 20.0)
		Cine.glow(self, tp + Vector2(tw * 0.5, -36.0), 300.0, Color(1.0, 0.5, 0.2, 0.25 * ta))
		draw_string_outline(Cine.FontBold, tp, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(0, 0, 0, 0.5 * ta))
		draw_string(Cine.FontBold, tp, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.8, 0.5, ta))
		_cue("title", "fever", -6.0)
	Cine.story_text(self, _texts[4], w, h * 0.24 + 70.0, 32, clampf((lt - 1.6) / 1.0, 0.0, 1.0), Color(1.0, 0.75, 0.5))
