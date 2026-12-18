extends Node2D
## Şerit koşusu engelleri. Her biri bir şeritte durur, alev aynı şeritte değerse vurur.
##  ICE   buz kayası: kaçmak zorundasın
##  LOG   yanık kütük barikatı: sağa kaydırıp atılırsan yakıp geçersin (+puan), yoksa çarparsın
##  CLOUD yağmur bulutu: şeridi kapatır, altında durursan ıslanırsın

enum Kind { ICE, LOG, CLOUD }

const HALF_W := 46.0     # çarpışma için yatay yarı genişlik

var kind: Kind = Kind.ICE
var lane := 0
var done := false        # vurdu ya da yandı
var burnt := false
var _t := 0.0
var _burn := 0.0


func _process(delta: float) -> void:
	_t += delta
	if burnt:
		_burn = minf(1.0, _burn + delta * 3.0)
	queue_redraw()


func burn() -> void:
	done = true
	burnt = true


func _draw() -> void:
	match kind:
		Kind.ICE:
			_draw_ice()
		Kind.LOG:
			_draw_log()
		Kind.CLOUD:
			_draw_cloud()


func _draw_ice() -> void:
	# Gölge
	draw_circle(Vector2(0, 58), 34.0, Color(0, 0, 0, 0.18))
	# Sivri buz kristali: ortada uzun, yanlarda kısa sivriler
	var spikes := [[-40.0, 20.0, -30.0], [-22.0, 62.0, -14.0], [0.0, 92.0, 0.0], [22.0, 70.0, 14.0], [40.0, 30.0, 30.0]]
	for sp in spikes:
		var x: float = sp[0]
		var h: float = sp[1]
		var tip := Vector2(float(sp[2]) * 0.5 + x * 0.3, 50.0 - h)
		var a := Vector2(x - 14.0, 52.0)
		var b := Vector2(x + 14.0, 52.0)
		draw_colored_polygon(PackedVector2Array([a, tip, b]), Color(0.55, 0.78, 0.95, 0.95))
		# Işık alan yüz
		draw_colored_polygon(PackedVector2Array([a, tip, a.lerp(b, 0.45)]), Color(0.85, 0.95, 1.0, 0.9))
		draw_line(tip, a.lerp(b, 0.45), Color(1, 1, 1, 0.6), 1.5, true)
	# Soğuk parıltı
	var gl := 0.5 + 0.5 * sin(_t * 3.0)
	draw_circle(Vector2(-6, -20), 4.0 + 2.0 * gl, Color(1, 1, 1, 0.7))
	draw_arc(Vector2(0, 10), 62.0, 0.0, TAU, 32, Color(0.6, 0.85, 1.0, 0.18 + 0.1 * gl), 3.0, true)


func _draw_log() -> void:
	if burnt:
		# Yanıp dağılan kütük: kor parçaları dışarı saçılır
		for i in 12:
			var a := TAU * i / 12.0
			var r := 20.0 + _burn * 90.0
			draw_circle(Vector2(cos(a), sin(a)) * r, 6.0 * (1.0 - _burn) + 1.0, Color(1.0, 0.6 + 0.3 * (i % 2), 0.2, 1.0 - _burn))
		return
	# Çapraz iki kütük ve ortada bağ ipi
	for s in [-1.0, 1.0]:
		var p0 := Vector2(-48.0 * s, -46.0)
		var p1 := Vector2(48.0 * s, 52.0)
		draw_line(p0, p1, Color(0.32, 0.2, 0.12), 26.0, true)
		draw_line(p0 + Vector2(-5, 3), p1 + Vector2(-5, 3), Color(0.5, 0.33, 0.2), 9.0, true)
		draw_circle(p0, 13.0, Color(0.62, 0.45, 0.28))
		draw_arc(p0, 8.0, 0.0, TAU, 16, Color(0.4, 0.27, 0.16), 2.0, true)
	draw_circle(Vector2.ZERO, 12.0, Color(0.7, 0.6, 0.4))
	# "Yak beni" işareti: üstünde titreyen kor
	var fl := 0.6 + 0.4 * sin(_t * 9.0)
	draw_circle(Vector2(0, -64), 9.0 * fl, Color(1.0, 0.55, 0.2, 0.85))
	draw_circle(Vector2(0, -66), 4.5 * fl, Color(1.0, 0.9, 0.5))


func _draw_cloud() -> void:
	var c := Color(0.32, 0.36, 0.46, 0.95)
	for b in [[-46.0, -40.0, 30.0], [-14.0, -54.0, 38.0], [24.0, -44.0, 32.0], [50.0, -34.0, 24.0], [0.0, -30.0, 40.0]]:
		draw_circle(Vector2(b[0], b[1]), b[2], c)
	draw_circle(Vector2(-20, -66), 18.0, Color(0.5, 0.55, 0.65, 0.8))
	# Yağmur damlaları şeridin içine iner
	for i in 7:
		var x := -54.0 + i * 18.0
		var y := fmod(_t * 380.0 + i * 37.0, 110.0) - 10.0
		draw_line(Vector2(x, y), Vector2(x - 4.0, y + 16.0), Color(0.65, 0.8, 1.0, 0.85), 2.5, true)
