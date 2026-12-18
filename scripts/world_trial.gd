## Dünya sonu sınavı: her dünyanın son kısmında o dünyanın bekçisi belirir.
## Bekçi seni izlerken engeller sıklaşır; önüne üç kor halkası çıkar.
## Her halka ısı verir, üçünden de geçersen sınavı geçersin (+Kor). Kaçırmanın cezası yok.
## Güneş Ocağı'nda sınav yok: orada final sahnesi var.
extends Node2D

const AT_M := 230.0              # dünyanın kaçıncı metresinde başlar (dünya 300 m)
const RINGS := 3
const GAP := 540.0               # halkalar arası (px)
const RING_R := 62.0
const RING_HEAT := 8.0
const KOR := 40
const GUARDIANS := ["Orman Bekçisi", "Bozkır Bekçisi", "Çöl Bekçisi", "Bataklık Bekçisi", "Dağ Bekçisi", "Harabe Bekçisi"]
const COLORS := [Color(0.6, 1.0, 0.5), Color(1.0, 0.65, 0.4), Color(1.0, 0.8, 0.45), Color(0.5, 1.0, 0.75), Color(0.6, 0.85, 1.0), Color(1.0, 0.45, 0.3)]

var view := Vector2(720, 1280)
var ground_y := 1170.0
var active := false
var world := -1
var passed := 0
var done_worlds: Array = []      # bu turda sınavı başlamış dünyalar
var _rings: Array = []           # [{"p": Vector2, "hit": bool, "t": float}]
var _t := 0.0
var _fade := 0.0
var show_guardian := true        # patron yaratığı (boss_fx.gd) varken genel bekçi çizilmez


func reset() -> void:
	active = false
	world = -1
	passed = 0
	done_worlds = []
	_rings = []
	_fade = 0.0
	queue_redraw()


## Bu metrede sınav başlamalı mı? (dünya 0-5, her dünyada bir kez)
func should_start(meters: float, theme_len: float, last_world: int) -> int:
	if active:
		return -1
	var w := int(meters / theme_len)
	if w > last_world or done_worlds.has(w):
		return -1
	if meters - w * theme_len >= AT_M:
		return w
	return -1


func start(w: int) -> String:
	active = true
	world = w
	passed = 0
	done_worlds.append(w)
	_rings = []
	for k in RINGS:
		var y := randf_range(330.0, ground_y - 280.0)
		_rings.append({"p": Vector2(view.x + 120.0 + k * GAP, y), "hit": false, "t": 0.0})
	return GUARDIANS[w]


## Engel sıklığı çarpanı (küçük = daha sık)
func hazard_mult() -> float:
	return 0.65 if active else 1.0


## Her karede: halkaları kaydırır, geçişi denetler.
## Dönüş: "ring" (bir halkadan geçildi), "pass" (üçü de geçildi, sınav bitti),
## "end" (sınav bitti ama hepsinden geçilmedi), "" (sürüyor)
func update(delta: float, spd: float, fire_pos: Vector2) -> String:
	_t += delta
	_fade = clampf(_fade + (delta if active else -delta) * 1.5, 0.0, 1.0)
	queue_redraw()
	if not active:
		return ""
	var ev := ""
	var all_gone := true
	for r: Dictionary in _rings:
		var p: Vector2 = r["p"]
		p.x -= spd * delta
		r["p"] = p
		if r["hit"]:
			r["t"] = float(r["t"]) + delta
		elif p.distance_to(fire_pos) < RING_R:
			r["hit"] = true
			passed += 1
			ev = "ring"
		if p.x > -RING_R * 2.0:
			all_gone = false
	if passed >= RINGS:
		active = false
		return "pass"
	if all_gone:
		active = false
		return "end"
	return ev


func _draw() -> void:
	if world < 0 or _fade <= 0.0:
		return
	var c: Color = COLORS[world]
	# Bekçi: uzakta, sağ üstte büyük bir gölge ve parlayan gözler
	var gp := Vector2(view.x - 150.0, 300.0 + sin(_t * 0.8) * 10.0)
	var a := _fade if show_guardian else 0.0
	for k in 4:
		draw_circle(gp + Vector2(0, 40), 120.0 + k * 30.0, Color(c, 0.025 * a))
	var body := PackedVector2Array([gp + Vector2(-110, 170), gp + Vector2(-80, 20), gp + Vector2(-55, -50), gp + Vector2(-30, -95),
		gp + Vector2(0, -110), gp + Vector2(30, -95), gp + Vector2(55, -50), gp + Vector2(80, 20), gp + Vector2(110, 170)])
	draw_colored_polygon(body, Color(0.03, 0.02, 0.03, 0.75 * a))
	# boynuzlar
	draw_line(gp + Vector2(-30, -95), gp + Vector2(-58, -150), Color(0.03, 0.02, 0.03, 0.75 * a), 10.0)
	draw_line(gp + Vector2(30, -95), gp + Vector2(58, -150), Color(0.03, 0.02, 0.03, 0.75 * a), 10.0)
	var blink := 1.0 if fmod(_t, 4.0) > 0.15 else 0.15
	for side in [-1.0, 1.0]:
		var e := gp + Vector2(side * 22.0, -58.0)
		draw_circle(e, 14.0, Color(c, 0.18 * a * blink))
		draw_circle(e, 6.0, Color(c.lightened(0.4), 0.95 * a * blink))
	# Kor halkaları
	for r: Dictionary in _rings:
		var p: Vector2 = r["p"]
		if p.x < -RING_R * 2.0 or p.x > view.x + RING_R * 2.0:
			continue
		if r["hit"]:
			var k := clampf(float(r["t"]) / 0.5, 0.0, 1.0)
			draw_arc(p, RING_R + k * 50.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.45, 0.8 * (1.0 - k)), 6.0)
			continue
		var pulse := 0.6 + 0.4 * sin(_t * 5.0)
		draw_circle(p, RING_R + 18.0, Color(c, 0.05))
		draw_arc(p, RING_R, 0.0, TAU, 40, Color(1.0, 0.55, 0.2, 0.9), 7.0)
		draw_arc(p, RING_R - 6.0, 0.0, TAU, 40, Color(c, 0.5 + 0.3 * pulse), 3.0)
		for k in 6:
			var ang := _t * 1.8 + TAU * k / 6.0
			draw_circle(p + Vector2(cos(ang), sin(ang)) * RING_R, 4.0, Color(1.0, 0.85, 0.5, 0.9))
