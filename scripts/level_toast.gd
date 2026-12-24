extends Control
## Bölüm bitti şeridi: skorun altında ince, kısa bir şerit. Ekranı kapatmaz, düğme yok.
## Yıldızlar tek tek parlar; kısa süre sonra kendiliğinden sıradaki bölüme geçilir (dokunmak hemen geçirir).

signal star_pop(index: int)

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const Font600 := preload("res://fonts/Outfit_600SemiBold.ttf")

var view := Vector2(720, 1280)
var top_y := 190.0
var dur := 1.8
var _title := ""
var _best_mask := 0
var _run_mask := 0
var _line := ""
var _sub := ""     # şeridin altında ikinci satır (ör. ilk zaferde hoş geldin hediyesi)
var obj_line := ""  # bölüm hedef türünün sonucu (ör. "Hayatta kaldın 45 sn"); setup'tan önce yazılır
var obj_ok := false # hedef tuttu: başında onay işareti
## Tek kısa istatistik satırı (mükemmel geçiş · en uzun seri); boşsa çizilmez
var stat_line := ""
## Yıldız hedefleri: [{"text", "on"}]; doluysa istatistik satırının yerine tek satırda çizilir
var goal_items: Array = []
const GoalRows := preload("res://scripts/goal_rows.gd")
const STAT_STEP := 32.0
## Beceri ödülleri (hasarsız, boss ustası, seri ustası): şeridin altında küçük satırlar, yalnız kazanıldıysa
var skills: PackedStringArray = PackedStringArray()
const H := 74.0
const SUB_STEP := 48.0
const SKILL_STEP := 32.0
var _t := 0.0
var _popped := [false, false, false]


func setup(title: String, best_mask: int, run_mask: int, line: String, sub: String, _outro: String, d: float) -> void:
	_title = title
	_sub = sub
	_best_mask = best_mask
	_run_mask = run_mask
	_line = line
	dur = d
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = view


## Şeridin ve alt satırlarının kapladığı alan (bildirimler bununla çakışmasın)
func rect() -> Rect2:
	var bottom := top_y + H + 10.0
	if _sub != "":
		bottom = top_y + H + SUB_STEP + 12.0
	if stat_line != "" or not goal_items.is_empty():
		bottom = _stat_y() + 10.0
	if not skills.is_empty():
		bottom = _skill_base() + SKILL_STEP * (skills.size() - 1) + 10.0
	return Rect2(0, top_y - 30.0, view.x, bottom - (top_y - 30.0))


func _skill_base() -> float:
	# Hedef satırı varsa beceri satırları onun altından başlar
	return top_y + H + (SUB_STEP + 36.0 if _sub != "" else 36.0) + (34.0 if obj_line != "" else 0.0) \
		+ (STAT_STEP if (stat_line != "" or not goal_items.is_empty()) else 0.0)


## İstatistik satırının taban çizgisi: hedef satırının altında (yoksa onun yerinde)
func _stat_y() -> float:
	return top_y + H + (SUB_STEP + 36.0 if _sub != "" else 36.0) + (34.0 if obj_line != "" else 0.0)


## Bölüm sonu "2x Kor" reklamı izlenirken şerit sönmesin; bitince kalan süreyi uzatır
var hold := false


func extend(t_left: float) -> void:
	dur = maxf(dur, _t + t_left)


## Kor satırını değiştir (2x Kor alındı)
func set_line(t: String) -> void:
	_line = t
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if hold:
		dur = maxf(dur, _t + 0.3)
	for i in 3:
		if not _popped[i] and _t >= 0.15 + i * 0.15:
			_popped[i] = true
			if (_best_mask & (1 << i)) != 0:
				star_pop.emit(i)
	queue_redraw()


func _star(c: Vector2, r: float, on: bool, a: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI * 0.5 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, Color(1.0, 0.82, 0.35, a) if on else Color(0, 0, 0, 0.35 * a))
	pts.append(pts[0])
	draw_polyline(pts, Color(1.0, 0.9, 0.6, (0.9 if on else 0.4) * a), 1.5, true)


func _draw() -> void:
	# Yukarıdan kayarak gelir, sonunda yukarı kayıp kaybolur
	var a := clampf(_t / 0.15, 0.0, 1.0) * clampf((dur - _t) / 0.25, 0.0, 1.0)
	var slide := (1.0 - clampf(_t / 0.2, 0.0, 1.0)) * -30.0 + (1.0 - clampf((dur - _t) / 0.25, 0.0, 1.0)) * -20.0
	var w := 560.0
	var h := H
	var x0 := (view.x - w) * 0.5
	var y0 := top_y + slide
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.045, 0.05, 0.78 * a)
	sb.border_color = Color(1.0, 0.72, 0.4, 0.6 * a)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(37)
	draw_style_box(sb, Rect2(x0, y0, w, h))
	# Sol: onay ve bölüm adı
	var title := tr("Bölüm %s tamam!") % _title
	draw_string(FontBold, Vector2(x0 + 30.0, y0 + 47.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0, 0.86, 0.5, a))
	# Orta: üç küçük yıldız
	var tx := FontBold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var sx := x0 + 30.0 + tx + 34.0
	for i in 3:
		var st := 0.15 + i * 0.15
		var k := clampf((_t - st) / 0.15, 0.0, 1.0)
		var on := (_best_mask & (1 << i)) != 0 and k > 0.0
		var p := 1.0 + 0.4 * sin(clampf((_t - st) / 0.25, 0.0, 1.0) * PI) if on else 1.0
		_star(Vector2(sx + i * 34.0, y0 + h * 0.5), 13.0 * p, on, a)
	# Sağ: kazanılan Kor
	if _line != "":
		var lw := Font600.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(Font600, Vector2(x0 + w - 30.0 - lw, y0 + 46.0), _line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.8, 0.45, a))
	# İkinci satır: şeridin hemen altında, ortalı, hafif parlayarak
	if _sub != "":
		var sa := a * clampf((_t - 0.5) / 0.25, 0.0, 1.0)
		var fs := 30
		var sw := FontBold.get_string_size(_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var sp := Vector2((view.x - sw) * 0.5, y0 + h + 48.0)
		draw_string_outline(FontBold, sp, _sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.05, 0.03, 0.03, 0.85 * sa))
		draw_string(FontBold, sp, _sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.86 + 0.08 * sin(_t * 5.0), 0.5, sa))
	# Hedef satırı: onay işaretiyle (tutmadıysa sönük, işaretsiz)
	if obj_line != "":
		var oa := a * clampf((_t - 0.35) / 0.25, 0.0, 1.0)
		var ofs := 26
		var txt := ("✓ " if obj_ok else "") + obj_line
		var ow := FontBold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, ofs).x
		var oy := y0 + h + (40.0 if _sub == "" else 88.0)
		var op := Vector2((view.x - ow) * 0.5, oy)
		var oc := Color(0.75, 1.0, 0.6, oa) if obj_ok else Color(1.0, 0.85, 0.7, 0.75 * oa)
		draw_string_outline(FontBold, op, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, ofs, 7, Color(0.05, 0.03, 0.03, 0.85 * oa))
		draw_string(FontBold, op, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, ofs, oc)
	# İstatistik satırı: küçük, sönük; hedef satırından hemen sonra belirir
	if not goal_items.is_empty():
		_draw_goals(a, slide)
	elif stat_line != "":
		var qa := a * clampf((_t - 0.45) / 0.25, 0.0, 1.0)
		var qfs := 22
		var qw := Font600.get_string_size(stat_line, HORIZONTAL_ALIGNMENT_LEFT, -1, qfs).x
		var qp := Vector2((view.x - qw) * 0.5, _stat_y() + slide)
		draw_string_outline(Font600, qp, stat_line, HORIZONTAL_ALIGNMENT_LEFT, -1, qfs, 6, Color(0.05, 0.03, 0.03, 0.85 * qa))
		draw_string(Font600, qp, stat_line, HORIZONTAL_ALIGNMENT_LEFT, -1, qfs, Color(1.0, 0.9, 0.75, 0.85 * qa))
	# Beceri satırları: tek tek, kısa aralıkla belirir; küçük ve sade
	for i in skills.size():
		var ka := a * clampf((_t - 0.6 - 0.15 * i) / 0.2, 0.0, 1.0)
		if ka <= 0.0:
			continue
		var fs2 := 24
		var tx2 := skills[i]
		var w2 := Font600.get_string_size(tx2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		var p2 := Vector2((view.x - w2) * 0.5, _skill_base() + slide + SKILL_STEP * i)
		draw_string_outline(Font600, p2, tx2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, 6, Color(0.05, 0.03, 0.03, 0.85 * ka))
		draw_string(Font600, p2, tx2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(1.0, 0.92, 0.62, ka))
	# Otomatik geçiş çizgisi (şeridin altında, ince)
	var k2 := clampf(_t / dur, 0.0, 1.0)
	draw_rect(Rect2(x0 + 37.0, y0 + h - 6.0, (w - 74.0) * k2, 3.0), Color(1.0, 0.8, 0.45, 0.55 * a))


## Üç hedef yan yana: yıldız simgesi (bu turda kazanıldıysa dolu) ve kısa yazı
func _draw_goals(a: float, slide: float) -> void:
	var qa := a * clampf((_t - 0.45) / 0.25, 0.0, 1.0)
	var qfs := 21
	var gap := 26.0
	var widths: Array = []
	var total := 0.0
	for it: Dictionary in goal_items:
		var w := 24.0 + Font600.get_string_size(str(it["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, qfs).x
		widths.append(w)
		total += w
	total += gap * float(goal_items.size() - 1)
	var x := (view.x - total) * 0.5
	var by := _stat_y() + slide
	for i in goal_items.size():
		var it: Dictionary = goal_items[i]
		var on := bool(it["on"])
		GoalRows.draw_goal_star(self, Vector2(x + 9.0, by - 7.0), 9.0, on, qa)
		var tp := Vector2(x + 24.0, by)
		draw_string_outline(Font600, tp, str(it["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, qfs, 6, Color(0.05, 0.03, 0.03, 0.85 * qa))
		draw_string(Font600, tp, str(it["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, qfs, (Color(0.8, 1.0, 0.65, qa) if on else Color(1.0, 0.9, 0.75, 0.6 * qa)))
		x += float(widths[i]) + gap
