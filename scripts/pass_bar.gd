extends Control
## Sonuç ekranında Kor Yolu şeridi: bu turun skoru şeridi doldururken canlı gösterilir.
## Kademe atlanınca şerit parlar ve "ödül hazır" yazar. Böylece her tur bir sonraki ödüle yaklaştırır.

signal tier_up(tier: int)

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const FontSemi := preload("res://fonts/Outfit_600SemiBold.ttf")
const FILL_TIME := 1.4

var xp_from := 0
var xp_to := 0
var per_tier := 300
var tiers := 25
var claimable := false
var _t := 0.0
var _flash := 0.0
var _last_tier := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 74)


func show_progress(from_xp: int, to_xp: int, per: int, max_tiers: int, can_claim: bool) -> void:
	xp_from = from_xp
	xp_to = to_xp
	per_tier = maxi(1, per)
	tiers = max_tiers
	claimable = can_claim
	_t = 0.0
	_flash = 0.0
	_last_tier = mini(tiers, int(xp_from / per_tier))
	visible = true


func current_xp() -> float:
	var k := clampf((_t - 0.35) / FILL_TIME, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	return lerpf(xp_from, xp_to, k)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_flash = maxf(0.0, _flash - delta * 1.6)
	var tier := mini(tiers, int(current_xp() / per_tier))
	if tier > _last_tier:
		_last_tier = tier
		_flash = 1.0
		tier_up.emit(tier)
	queue_redraw()


func _draw() -> void:
	var xp := current_xp()
	var tier := mini(tiers, int(xp / per_tier))
	var done := tier >= tiers
	var frac := 1.0 if done else fmod(xp, per_tier) / per_tier
	var w := size.x
	var title := tr("Kor Yolu · Kademe %d") % tier
	draw_string(FontBold, Vector2(0, 24), title, HORIZONTAL_ALIGNMENT_LEFT, w * 0.6, 24, Color(1.0, 0.85, 0.55))
	var right := tr("Ödül hazır!") if (claimable and _t > FILL_TIME + 0.35) or _flash > 0.0 else ("+%d" % (xp_to - xp_from))
	var rc := Color(0.6, 1.0, 0.6) if right != "+%d" % (xp_to - xp_from) else Color(1.0, 0.9, 0.78, 0.7)
	draw_string(FontSemi, Vector2(w * 0.5, 24), right, HORIZONTAL_ALIGNMENT_RIGHT, w * 0.5, 22, rc)
	# şerit
	var r := Rect2(0, 36, w, 26)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.4)
	bg.set_corner_radius_all(13)
	draw_style_box(bg, r)
	if frac > 0.01:
		var fr := Rect2(r.position, Vector2(maxf(26.0, r.size.x * frac), r.size.y))
		var fs := StyleBoxFlat.new()
		fs.bg_color = Color(1.0, 0.5, 0.18).lerp(Color(1.0, 0.95, 0.6), _flash)
		fs.set_corner_radius_all(13)
		draw_style_box(fs, fr)
		# parıltı: dolan ucun üstünde gezinen ışık
		var hl := StyleBoxFlat.new()
		hl.bg_color = Color(1.0, 0.95, 0.75, 0.35)
		hl.set_corner_radius_all(8)
		draw_style_box(hl, Rect2(fr.position + Vector2(6, 4), Vector2(fr.size.x - 12, 7)))
		var tip := Vector2(fr.end.x - 10.0, r.get_center().y)
		draw_circle(tip, 9.0 + 3.0 * sin(_t * 10.0), Color(1.0, 0.9, 0.5, 0.5))
	# sonraki kademenin ödül işareti
	if not done:
		var c := Vector2(r.end.x - 13.0, r.get_center().y)
		draw_circle(c, 15.0, Color(0.15, 0.08, 0.05))
		draw_arc(c, 15.0, 0.0, TAU, 20, Color(1.0, 0.8, 0.4), 2.5, true)
		draw_string(FontBold, c + Vector2(-14, 7), str(tier + 1), HORIZONTAL_ALIGNMENT_CENTER, 28, 18, Color(1.0, 0.85, 0.5))
	if _flash > 0.0:
		var g := StyleBoxFlat.new()
		g.bg_color = Color(0, 0, 0, 0)
		g.border_color = Color(1.0, 0.9, 0.5, _flash)
		g.set_border_width_all(3)
		g.set_corner_radius_all(15)
		draw_style_box(g, r.grow(4.0))
