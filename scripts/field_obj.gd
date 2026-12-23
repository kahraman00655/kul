extends Node2D
## Yeni bölüm nesneleri:
##  BLOOM  kor çiçeği: zemine yakın açar; alev değince patlar, ısıtır ve alevi yukarı fırlatır
##  VORTEX kül girdabı: yakındaki alevi kendine çeker; merkezine değen alev ısı kaybeder

enum Kind { BLOOM, VORTEX }

const BLOOM_R := 78.0        # değme yarıçapı
const VORTEX_PULL_R := 240.0 # çekim alanı
const VORTEX_CORE_R := 48.0  # hasar veren merkez
const VORTEX_PULL := 1700.0  # en güçlü çekim (px/s²)

var kind: Kind = Kind.BLOOM
var used := false            # çiçek patladı
var hit_cd := 0.0            # girdap: hasar arası bekleme
var _t := 0.0
var _burst := 0.0


func _process(delta: float) -> void:
	delta = minf(delta, 1.0 / 30.0)   # 1.92: ana döngüyle aynı kare sınırı
	_t += delta
	hit_cd = maxf(0.0, hit_cd - delta)
	_burst = maxf(0.0, _burst - delta * 2.5)
	queue_redraw()


func pop() -> void:
	used = true
	_burst = 1.0


## Girdabın alev üzerindeki çekim ivmesi
func pull_at(p: Vector2) -> Vector2:
	var d := position - p
	var l := d.length()
	if l > VORTEX_PULL_R or l < 1.0:
		return Vector2.ZERO
	var k := 1.0 - l / VORTEX_PULL_R
	# Merkeze doğru çekim + hafif dönme (girdap hissi)
	var tang := Vector2(-d.y, d.x) / l
	return (d / l) * VORTEX_PULL * k + tang * 500.0 * k


func _draw() -> void:
	match kind:
		Kind.BLOOM:
			_draw_bloom()
		Kind.VORTEX:
			_draw_vortex()


func _draw_bloom() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.3, 1.3))
	# Sap ve yapraklar
	draw_line(Vector2(0, 40), Vector2(0, 6), Color(0.35, 0.2, 0.12), 5.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 28), Vector2(-22, 18), Vector2(-8, 30)]), Color(0.3, 0.18, 0.1))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 24), Vector2(22, 12), Vector2(8, 28)]), Color(0.3, 0.18, 0.1))
	if used:
		# Patlamış çiçek: sönük çanak ve dağılan kıvılcımlar
		draw_circle(Vector2(0, 0), 8.0, Color(0.35, 0.15, 0.1))
		if _burst > 0.0:
			for i in 10:
				var a := TAU * i / 10.0
				var r := (1.0 - _burst) * 90.0 + 10.0
				draw_circle(Vector2(cos(a), sin(a) - 0.6) * r, 4.0 * _burst + 1.0, Color(1.0, 0.75, 0.3, _burst))
		return
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	# Sıcaklık halesi
	for i in 4:
		draw_circle(Vector2.ZERO, 30.0 + i * 12.0, Color(1.0, 0.5, 0.15, 0.06 * (1.0 - i / 4.0) * (0.7 + 0.3 * pulse)))
	# Taç yapraklar: kor renginde, nefes alır gibi açılıp kapanır
	for i in 6:
		var a := TAU * i / 6.0 + sin(_t * 1.5) * 0.08
		var tip := Vector2(cos(a), sin(a)) * (26.0 + 3.0 * pulse)
		var side := Vector2(-sin(a), cos(a)) * 9.0
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO + side * 0.6, tip, Vector2.ZERO - side * 0.6]), Color(1.0, 0.32 + 0.12 * float(i % 2), 0.1))
	draw_circle(Vector2.ZERO, 11.0, Color(1.0, 0.82, 0.35))
	draw_circle(Vector2(-3, -3), 4.0, Color(1.0, 0.97, 0.8))


func _draw_vortex() -> void:
	# Dış alan: belli belirsiz koyu halka (çekim sınırı)
	draw_circle(Vector2.ZERO, VORTEX_PULL_R, Color(0.1, 0.08, 0.1, 0.12))
	draw_set_transform(Vector2.ZERO)
	draw_arc(Vector2.ZERO, VORTEX_PULL_R, 0.0, TAU, 64, Color(0.75, 0.7, 0.75, 0.18), 2.0, true)
	# Dönen kül kolları
	for arm in 4:
		var pts := PackedVector2Array()
		for i in 22:
			var k := i / 21.0
			var a := -_t * 3.2 + arm * TAU / 4.0 + k * 4.2
			var r := lerpf(VORTEX_PULL_R * 0.9, VORTEX_CORE_R * 0.6, k)
			pts.append(Vector2(cos(a), sin(a)) * r)
		draw_polyline(pts, Color(0.55, 0.5, 0.55, 0.55), 5.0, true)
		draw_polyline(pts, Color(0.85, 0.8, 0.85, 0.25), 2.0, true)
	# Kül parçacıkları
	for i in 14:
		var a := -_t * (2.0 + i * 0.13) + i * 1.7
		var r := fmod(i * 37.0 + _t * 60.0, VORTEX_PULL_R - VORTEX_CORE_R) + VORTEX_CORE_R
		r = VORTEX_PULL_R - r + VORTEX_CORE_R
		draw_circle(Vector2(cos(a), sin(a)) * r, 2.5, Color(0.8, 0.75, 0.8, 0.6))
	# Merkez: koyu göz, kenarı soğuk mor parıltı
	draw_circle(Vector2.ZERO, VORTEX_CORE_R, Color(0.05, 0.03, 0.06, 0.92))
	draw_arc(Vector2.ZERO, VORTEX_CORE_R, 0.0, TAU, 40, Color(0.7, 0.55, 0.95, 0.7 + 0.3 * sin(_t * 6.0)), 3.0, true)
