extends Control
## Giriş sahnesi: "Güneşin Parçaları" (yaklaşık 35 sn). Dokunmak sonraki sahneye geçer, "Atla" hepsini geçer.
## 1) Akşam, sıcak köy ve güneş  2) Ayaz (buzdan dev kurt) dağlardan iner, güneşi ısırır
## 3) Güneş parçalanır, parçalar yedi diyara savrulur, ocaklar söner
## 4) Nine'nin fenerinde tek kıvılcım kalır, gözlerini açar  5) Nine kıvılcımı yola gönderir
## 6) Kıvılcım donmuş ormanın üstünden uçar, oyun adı.

signal finished

const Cine := preload("res://scripts/cine.gd")
const SCENES := [0.0, 5.5, 11.5, 17.5, 23.5, 29.5]
const DUR := 35.0

var sfx: Node = null
var _t := 0.0
var _done := false
var _played := {}
var _texts: Array = []
var _last_tap := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texts = [
		tr("Dağların eteğinde küçük bir köy vardı.\nHer sabah güneş doğar, evler sıcacık olurdu."),
		tr("Bir gece dağlardan Ayaz indi.\nBuzdan dev bir kurttu. Uludu ve güneşi ısırdı!"),
		tr("Güneş binlerce parçaya bölündü.\nParçalar yedi diyara savruldu, bütün ateşler söndü."),
		tr("Bir tek Nine'nin fenerinde\nküçücük bir kıvılcım kaldı. O kıvılcım sendin."),
		tr("Nine fısıldadı: \"Güneşin parçalarını topla,\nGüneş Ocağı'na götür. Güneş yeniden doğsun.\""),
		tr("Yolda odun yakıp sıcak kal.\nSakın sönme!"),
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
	# Telefonda bir dokunuş hem dokunma hem fare olayı olarak gelir: ikincisini yok say
	var now := Time.get_ticks_msec()
	if now - _last_tap < 350:
		return
	_last_tap = now
	# Sağ üst köşe: tamamen atla
	if p.x > size.x - 170.0 and p.y < 150.0:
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
	# Yavaş kamera yaklaşması (köy sahnesi kendi kamerasını kullanır)
	if si != 0 and si != 2:
		var z := 1.0 + 0.045 * clampf(lt / slen, 0.0, 1.0)
		draw_set_transform(Vector2(w * 0.5, h * 0.5) * (1.0 - z), 0.0, Vector2(z, z))
	match si:
		0:
			_village(w, h, 0, lt)
		1:
			_ayaz(w, h, lt)
		2:
			_shatter(w, h, lt)
		3:
			_lantern_close(w, h, lt)
		4:
			_send(w, h, lt)
		_:
			_flight(w, h, lt)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Sahne geçişlerinde kısa karartma
	var fade := clampf(1.0 - lt / 0.6, 0.0, 1.0) if si > 0 else clampf(1.0 - _t / 1.0, 0.0, 1.0)
	fade = maxf(fade, clampf((lt - (slen - 0.4)) / 0.4, 0.0, 1.0) if si != 0 else 0.0)
	if fade > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, fade))
	Cine.frame(self, w, h, 1.0 if si < 5 else clampf(1.0 - lt / 2.0, 0.0, 1.0))
	# Hikâye metni
	var ta := clampf((lt - 0.5) / 1.4, 0.0, 1.0) * clampf((slen - lt) / 0.5, 0.0, 1.0)
	if si < 5:
		Cine.text_band(self, w, h - 300.0, 210.0, ta)
		Cine.story_text(self, _texts[si], w, h - 250.0, 33, ta)
	# Atla
	draw_string(Cine.Font600, Vector2(w - 150.0, 62.0), tr("Atla") + "  ›", HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 26, Color(1, 1, 1, 0.55))
	if si < 5 and lt > 2.5:
		draw_string(Cine.Font600, Vector2(0, h - 34.0), tr("Dokun: devam"), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(1, 1, 1, 0.3 + 0.15 * sin(_t * 3.0)))


## 1-2: akşam köyü; ikinci sahnede güneş söner, kar başlar, pencereler kararır
func _village(w: float, h: float, si: int, lt: float, draw_sun := true) -> void:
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
	var sr := lerpf(110.0, 70.0, dim)
	var scol := Color(1.0, 0.78, 0.4).lerp(Color(0.18, 0.2, 0.26), dim)
	if draw_sun:
		Cine.glow(self, sun, lerpf(420.0, 60.0, dim) * flick, Color(1.0, 0.6, 0.25, 0.55 * (1.0 - dim) * flick))
		draw_circle(sun, sr, scol)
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
	Cine.fog(self, w, h * 0.64, _t, Color(1.0, 0.75, 0.6, 0.1).lerp(Color(0.6, 0.7, 0.9, 0.12), dim))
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
		Cine.house(self, Vector2(w * xs[i], h * ys[i]), sc[i], wall, lit, _t + i, 0.15 + dim * 0.85)
	# Kar
	if dim > 0.0:
		Cine.flakes(self, w, h, _t, int(90 * dim), Color(0.9, 0.95, 1.0, 0.8 * dim), 70.0, -25.0, 2.6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 2: Ayaz dağların ardından yükselir, ağzını açar ve güneşe atılır
func _ayaz(w: float, h: float, lt: float) -> void:
	var dusk := clampf(lt / 3.0, 0.0, 1.0)
	Cine.grad(self, Rect2(0, 0, w, h * 0.62), Color(0.32, 0.16, 0.32).lerp(Color(0.08, 0.1, 0.22), dusk), Color(1.0, 0.55, 0.28).lerp(Color(0.35, 0.4, 0.6), dusk))
	var sun := Vector2(w * 0.38, h * 0.36)
	var bite := clampf((lt - 3.6) / 0.5, 0.0, 1.0)
	Cine.glow(self, sun, 380.0 * (1.0 - bite * 0.5), Color(1.0, 0.6, 0.25, 0.5))
	draw_circle(sun, 100.0, Color(1.0, 0.78, 0.4))
	# Kurt: sağdaki dağların ardından yükselir (0-2 sn), uluyup atılır (2.6-4.1 sn)
	var rise := clampf(lt / 2.0, 0.0, 1.0)
	var leap := clampf((lt - 2.6) / 1.5, 0.0, 1.0)
	var e := leap * leap
	var wc := Vector2(w * 0.72, h * 0.6 - rise * 250.0).lerp(sun + Vector2(150.0, 50.0), e)
	var jaw := clampf((lt - 1.6) / 0.6, 0.0, 1.0)
	if lt > 1.6:
		_cue("howl", "boss", -4.0)
	Cine.ridge(self, w, h * 0.56, 120.0, 1.0, Color(0.36, 0.2, 0.3).lerp(Color(0.14, 0.15, 0.24), dusk), h)
	Cine.wolf(self, wc, 400.0 + 80.0 * e, -1.0, jaw, rise, _t)
	Cine.ridge(self, w, h * 0.62, 80.0, 3.0, Color(0.24, 0.13, 0.2).lerp(Color(0.08, 0.09, 0.15), dusk), h)
	Cine.forest(self, w, h * 0.66, 0.9, Color(0.14, 0.08, 0.12).lerp(Color(0.05, 0.06, 0.1), dusk), 2.0, 0.0, dusk)
	Cine.grad(self, Rect2(0, h * 0.66, w, h * 0.34), Color(0.16, 0.09, 0.1).lerp(Color(0.3, 0.34, 0.45), dusk), Color(0.05, 0.04, 0.05))
	var xs := [0.14, 0.33, 0.52, 0.71, 0.88]
	var ys := [0.73, 0.70, 0.74, 0.71, 0.75]
	var sc := [0.85, 0.75, 1.0, 0.8, 0.9]
	for i in xs.size():
		Cine.house(self, Vector2(w * xs[i], h * ys[i]), sc[i], Color(0.3, 0.17, 0.15).lerp(Color(0.14, 0.14, 0.2), dusk), 1.0, _t + i, 0.15 + dusk * 0.5)
	# Soğuk rüzgâr çizgileri
	for i in 7:
		var y := h * (0.2 + i * 0.07)
		var x0 := w - fposmod(lt * 650.0 + i * 190.0, w + 300.0) + 100.0
		draw_line(Vector2(x0, y), Vector2(x0 - 130.0, y + 14.0), Color(0.8, 0.9, 1.0, 0.18 * rise), 2.0)
	Cine.flakes(self, w, h, _t, int(70 * dusk), Color(0.9, 0.95, 1.0, 0.7), 80.0, -120.0, 2.4)
	# Isırış: beyaz parlama
	if bite > 0.0:
		_cue("bite", "die", -2.0)
		var fl := clampf(1.0 - absf(lt - 4.1) / 0.35, 0.0, 1.0)
		draw_rect(Rect2(0, 0, w, h), Color(0.9, 0.95, 1.0, fl * 0.9))


## 3: güneş parçalanır; parçalar yedi yöne savrulur, köyde pencereler söner
func _shatter(w: float, h: float, lt: float) -> void:
	_village(w, h, 1, lt + 1.2, false)
	var sun := Vector2(w * 0.5, h * 0.42) + Vector2(0, 0)
	var k := clampf(lt / 2.6, 0.0, 1.0)
	# Kalan çatlak güneş: söner
	var core_a := 1.0 - k
	if core_a > 0.0:
		Cine.glow(self, sun, 260.0 * core_a, Color(1.0, 0.6, 0.25, 0.5 * core_a))
		draw_circle(sun, 70.0 * (1.0 - k * 0.6), Color(1.0, 0.78, 0.4, core_a))
		for c in 5:
			var a0 := c * TAU / 5.0 + 0.4
			draw_line(sun, sun + Vector2(cos(a0), sin(a0)) * 70.0, Color(0.3, 0.2, 0.2, core_a), 4.0)
	# Parçalar: yedi kol halinde ufka uçar, arkalarında ışık izi
	_cue("burst", "fever", -6.0)
	for arm in 7:
		var ang := -PI * 0.92 + arm * PI * 0.84 / 6.0
		for j in 4:
			var d := (120.0 + j * 46.0 + lt * 210.0) * (0.75 + 0.1 * j)
			var p := sun + Vector2(cos(ang), sin(ang) * 0.55) * d + Vector2(0, lt * lt * 18.0)
			var a := clampf(1.0 - (lt - 3.2) / 1.6, 0.0, 1.0)
			draw_line(p, p - Vector2(cos(ang), sin(ang) * 0.55) * 40.0, Color(1.0, 0.75, 0.35, 0.35 * a), 3.0)
			Cine.shard(self, p, 1.1 - j * 0.15, a, _t + arm)
	# Ayaz uzaklaşır
	Cine.wolf(self, Vector2(w * 0.95 + lt * 60.0, h * 0.34), 420.0, 1.0, 0.0, clampf(1.0 - lt / 2.0, 0.0, 1.0), _t)


## 4: karanlıkta Nine'nin feneri; içindeki kıvılcım gözlerini açar, kırpar, gülümser
func _lantern_close(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.02, 0.025, 0.05), Color(0.06, 0.05, 0.07))
	Cine.flakes(self, w, h, _t, 50, Color(0.9, 0.95, 1.0, 0.45), 40.0, -20.0, 2.2)
	var grow := clampf(lt / 2.0, 0.0, 1.0)
	var base := Vector2(w * 0.5, h * 0.66)
	var ls := 2.4
	Cine.lantern(self, base, ls, 0.35 + 0.65 * grow)
	var fp := Vector2(w * 0.5, base.y - 24.0 * ls - 110.0 * ls * 0.12)
	var fs := 1.6 + 0.7 * grow + 0.05 * sin(_t * 6.0)
	# Gözler 2. saniyede açılır, 3.6'da kırpar, 4.4'ten sonra mutlu
	var blink := 1.0
	if lt > 1.8:
		blink = clampf(1.0 - (lt - 1.8) / 0.3, 0.0, 1.0)
	if lt > 3.5 and lt < 3.8:
		blink = 1.0 - absf(lt - 3.65) / 0.15
	var mood := 1.0 if lt > 4.4 else 0.0
	Cine.hero(self, fp, fs, _t, mood, blink, Vector2(0.0, 0.3))
	if lt > 1.8:
		_cue("eyes", "flare", -8.0)


## 5: Nine fenerin kapağını açar; kıvılcım çıkar ve uzaktaki Güneş Ocağı'na doğru yükselir
func _send(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h * 0.7), Color(0.01, 0.015, 0.04), Color(0.07, 0.08, 0.15))
	for i in 70:
		var sx := fposmod(i * 137.5, w)
		var sy := fposmod(i * 91.3, h * 0.6)
		draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, 0.3 + 0.3 * sin(_t * 2.0 + i)))
	# Uzakta en yüksek dağın tepesinde Güneş Ocağı: sönük altın ışık; yollarda parıldayan parçalar
	var peak := Vector2(w * 0.74, h * 0.38)
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.38, h * 0.6), peak + Vector2(-20, 0), peak + Vector2(20, 0), Vector2(w * 1.05, h * 0.6)]), Color(0.1, 0.11, 0.17))
	Cine.glow(self, peak + Vector2(0, -8), 90.0, Color(1.0, 0.75, 0.35, 0.35 + 0.15 * sin(_t * 2.0)))
	draw_rect(Rect2(peak.x - 16, peak.y - 10, 32, 10), Color(0.25, 0.2, 0.2))
	for i in 7:
		var sp := Vector2(w * (0.12 + i * 0.13), h * (0.56 + 0.03 * sin(i * 2.0)))
		Cine.shard(self, sp, 0.45, 0.5 + 0.5 * sin(_t * 3.0 + i), _t)
	Cine.ridge(self, w, h * 0.6, 70.0, 5.0, Color(0.07, 0.08, 0.13), h)
	Cine.forest(self, w, h * 0.64, 0.7, Color(0.05, 0.06, 0.09), 7.0, 0.0, 0.8)
	Cine.fog(self, w, h * 0.63, _t, Color(0.6, 0.7, 0.9, 0.1))
	Cine.grad(self, Rect2(0, h * 0.68, w, h * 0.32), Color(0.42, 0.47, 0.58), Color(0.12, 0.14, 0.2))
	var gp := Vector2(w * 0.24, h * 0.74)
	Cine.grandma(self, gp, 1.3, Color(0.03, 0.025, 0.04), 1.0, 0.45, 0.8)
	var hand := gp + Vector2(62.0, -112.0) * 1.3
	var lb := hand + Vector2(0, 70.0)
	Cine.lantern(self, lb, 0.55, 0.8, Color(0.05, 0.04, 0.05))
	var out := clampf((lt - 1.6) / 3.4, 0.0, 1.0)
	var e := out * out * (3.0 - 2.0 * out)
	var start := lb + Vector2(0, -24.0 * 0.55 - 30.0)
	var p := start.lerp(peak + Vector2(-60.0, 40.0), e) + Vector2(0, -sin(e * PI) * 160.0)
	if out > 0.0:
		_cue("out", "world", -8.0)
		for i in 10:
			var q := start.lerp(peak + Vector2(-60.0, 40.0), maxf(0.0, e - i * 0.025)) + Vector2(0, -sin(maxf(0.0, e - i * 0.025) * PI) * 160.0)
			draw_circle(q, 5.0 - i * 0.4, Color(1.0, 0.65, 0.25, 0.5 - i * 0.045))
		Cine.hero(self, p, 0.9 - 0.4 * e, _t, 1.0 if lt < 2.4 else 0.0, 0.0, Vector2(0.8, -0.4))
	else:
		Cine.ember(self, start, 0.4, _t)
	Cine.flakes(self, w, h, _t, 60, Color(0.9, 0.95, 1.0, 0.6), 60.0, 60.0, 2.4)


## 5: kıvılcım donmuş ormanın üstünden uçar, oyunun adı belirir
func _flight(w: float, h: float, lt: float) -> void:
	Cine.grad(self, Rect2(0, 0, w, h), Color(0.015, 0.02, 0.05), Color(0.08, 0.09, 0.16))
	for i in 70:
		var sx := fposmod(i * 137.5 - lt * 6.0, w)
		var sy := fposmod(i * 91.3, h * 0.6)
		draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, 0.3 + 0.3 * sin(_t * 2.0 + i)))
	var src := Vector2(w * 0.85, h * 0.52)
	Cine.glow(self, src, 160.0, Color(1.0, 0.75, 0.35, 0.3 + 0.15 * sin(_t * 2.4)))
	Cine.ridge(self, w, h * 0.6, 140.0, 2.0, Color(0.08, 0.09, 0.14), h, lt * 30.0)
	Cine.forest(self, w, h * 0.68, 0.8, Color(0.05, 0.06, 0.1), 3.0, lt * 90.0, 0.9)
	Cine.fog(self, w, h * 0.72, _t * 4.0, Color(0.6, 0.7, 0.9, 0.1), 40.0)
	Cine.forest(self, w, h * 0.8, 1.4, Color(0.025, 0.03, 0.05), 9.0, lt * 220.0, 1.0)
	var p := Vector2(w * 0.42, h * 0.5 + sin(lt * 2.2) * 30.0)
	# Arkada bıraktığı kıvılcım izi
	for i in 14:
		var q := p + Vector2(-i * 22.0, sin(lt * 2.2 - i * 0.25) * 30.0 - sin(lt * 2.2) * 30.0 + 10.0)
		draw_circle(q, 5.0 - i * 0.3, Color(1.0, 0.65, 0.25, 0.6 - i * 0.04))
	Cine.hero(self, p, 1.3, _t, 0.0, 0.0, Vector2(1.0, 0.0))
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
	Cine.story_text(self, _texts[5], w, h * 0.24 + 70.0, 32, clampf((lt - 1.6) / 1.0, 0.0, 1.0), Color(1.0, 0.75, 0.5))
