extends RefCounted
## Ortak çizim yardımcıları (yakıt, engel, kor tozu): tek seferlik yumuşak ışık dokusu ve grafik kalitesi.
## Halkalı (bantlı) daireler yerine tek bir radyal degrade: hem daha yumuşak hem tek çizim çağrısı.

static var _halo: GradientTexture2D
static var _soft: GradientTexture2D


## Yumuşak parıltı: merkezde dolu, kenara doğru sönen beyaz (renk modulate ile verilir)
static func halo() -> Texture2D:
	if _halo == null:
		_halo = _make([0.0, 0.22, 0.55, 1.0], [1.0, 0.55, 0.16, 0.0])
	return _halo


## Bulut / sis / buhar topağı: daha geniş, düz omuzlu
static func soft() -> Texture2D:
	if _soft == null:
		_soft = _make([0.0, 0.45, 0.8, 1.0], [1.0, 0.8, 0.3, 0.0])
	return _soft


static func _make(offs: Array, alphas: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	var cols := PackedColorArray()
	for a: float in alphas:
		cols.append(Color(1, 1, 1, a))
	g.colors = cols
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## Bir CanvasItem'a yumuşak parıltı çizer (merkez c, yarıçap r)
static func glow(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_texture_rect(halo(), Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0), false, col)


static func puff(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_texture_rect(soft(), Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0), false, col)


## Grafik kalitesi: 0 düşük, 1 orta, 2 yüksek (main.fx_scale'den; ayar yoksa yüksek)
static func quality(n: Node) -> int:
	if n == null or not n.is_inside_tree():
		return 2
	var m := n.get_tree().current_scene
	if m == null:
		return 2
	var fs = m.get("fx_scale")
	if fs == null:
		return 2
	return 0 if float(fs) < 0.6 else (1 if float(fs) < 0.9 else 2)
