extends Control
const Analytics := preload("res://scripts/analytics.gd")
const SpiritPickerScript := preload("res://scripts/spirit_picker.gd")
const CompanionScript := preload("res://scripts/companion.gd")
## Başlangıç ekranı düğmeleri ile Yükseltmeler ve Görevler panelleri.

signal changed  # bir şey satın alınınca
signal daily_pressed  # "Günün turu" düğmesi
signal world_pressed(w: int, by_ad: bool)  # Dünyalar panelinden "buradan başla"
signal play_pressed  # büyük OYNA düğmesi
signal companion_changed(i: int)
signal rate_pressed  # Daha fazla > Oyunu puanla
signal endless_pressed  # Daha fazla > Sonsuz gece
signal level_pressed(g: int)  # Bölümler haritası
signal free_pressed  # Daha fazla > Serbest uçuş
signal skin_pressed(i: int)  # Koleksiyon panelinde alev seçimi
signal friend_changed  # Arkadaşla yarış: kod yüklendi ya da silindi

const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const ProgressScript := preload("res://scripts/progress.gd")
const LangScript := preload("res://scripts/lang.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const TrailScript := preload("res://scripts/trail.gd")
const BackdropScript := preload("res://scripts/backdrop.gd")
const LevelsRef := preload("res://scripts/levels.gd")
const PickerScript := preload("res://scripts/picker.gd")
const FireScriptRef := preload("res://scripts/fire.gd")
const FriendCode := preload("res://scripts/friend_code.gd")
const VillageScript := preload("res://scripts/village.gd")
const VillageView := preload("res://scripts/village_view.gd")
const PRIVACY_URL := "https://sites.google.com/view/ashboundgizlilikpolitikasi/ana-sayfa"
const INK := Color(1.0, 0.9, 0.78)
const EMBER := Color(1.0, 0.55, 0.2)

var progress: ProgressScript  # main.gd verir
var sfx  # sfx.gd örneği
var services  # services.gd örneği
var crashlog  # crashlog.gd örneği
var notify  # notify.gd örneği (Android bildirim eklentisi yoksa satır görünmez)
var ghost  # ghost.gd örneği (rekor yolu)
var _friend_msg := ""
var village := VillageScript.new()  # Kül Köyü (kendi kayıt dosyası)

var _buttons: Control
var _worlds_btn: Button
var _lang_btn: Button
var _play_btn: Button
var _upg_btn: Button
var _more_btn: Button
var _col_btn: Button
var _task_btn: Button
var _shop_btn: Button
var _dchest_btn: Button          # 2.01 Günlük sandık (sağ üst, dil düğmesinin karşısı)
var dchest_msg := ""             # sandık panelinde son açılışın yazısı (main reklamdan sonra yazar)
var _buttons_on := false
var _play_style: StyleBoxFlat
var _top_inset := 0.0
var _buttons_simple := false
var _view := Vector2(720, 1280)
## "Daha fazla" panelinin içindeki sistemler: biri yeniyse Daha fazla düğmesinde rozet
const MORE_FEATS := ["village", "pass", "streak", "daily", "free", "endless", "worlds", "friend"]
## Panel açılınca rozeti sönen sistemler
const PANEL_FEATS := {"upgrades": ["upgrades"], "tasks": ["tasks"], "shop": ["shop"], "spirits": ["spirits"],
	"collection": ["collection", "spirits"], "village": ["village"], "pass": ["pass"], "streak": ["streak"],
	"worlds": ["worlds"], "friend": ["friend"], "dchest": ["dchest"]}
var _picker: PickerScript = null  # Koleksiyon panelindeki alev seçici
var _overlay: ColorRect
var _box: VBoxContainer
var _scroll: ScrollContainer
var _head: VBoxContainer  # 2.05: kaydırılmayan panel başlığı (Bölümler: başlık + yıldız + açıklama)
var _press_scroll := 0
var _open := ""


func _ready() -> void:
	village.load_state()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = _make_theme()

	# Düğmeler elle dizilir (_layout_buttons): kilitli olanlar gizlenir, satırlar ortalanır, boşluk kalmaz
	_buttons = Control.new()
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons)
	# Ana ekran: büyük OYNA, altında en çok 6 düğme. İkincil menüler "Daha fazla" panelinde.
	_worlds_btn = _btn(tr("Bölümler"), func() -> void: open_panel("levels"), Vector2(200, 72))
	_worlds_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	_buttons.add_child(_worlds_btn)
	_upg_btn = _btn(tr("Geliştir"), func() -> void: open_panel("upgrades"), Vector2(200, 72))
	_buttons.add_child(_upg_btn)
	_col_btn = _btn(tr("Koleksiyon"), func() -> void: open_panel("collection" if progress.feature_open("collection") else "spirits"), Vector2(200, 72))
	_buttons.add_child(_col_btn)
	_task_btn = _btn(tr("Görevler"), func() -> void: open_panel("tasks"), Vector2(200, 72))
	_buttons.add_child(_task_btn)
	_shop_btn = _btn(tr("Mağaza"), func() -> void: open_panel("shop"), Vector2(200, 72))
	_buttons.add_child(_shop_btn)
	_more_btn = _btn(tr("Daha fazla"), func() -> void: open_panel("more"), Vector2(200, 72))
	_buttons.add_child(_more_btn)
	for b: Button in [_upg_btn, _more_btn]:
		var dot := Dot.new()
		dot.name = "Dot"
		dot.visible = false
		b.add_child(dot)
	var kinds := ["map", "up", "gem", "list", "bag", "dots"]
	for i in _buttons.get_child_count():
		var b := _buttons.get_child(i) as Button
		b.add_theme_font_size_override("font_size", 24)
		_with_icon(b, kinds[i], 200.0, 24)
		_badge(b, false)
	_play_btn = _btn(tr("OYNA"), func() -> void: play_pressed.emit(), Vector2(640, 112))
	_play_btn.add_theme_font_size_override("font_size", 50)
	_play_btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	_play_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.92))
	_play_btn.add_theme_color_override("font_outline_color", Color(0.45, 0.12, 0.02, 0.7))
	_play_btn.add_theme_constant_override("outline_size", 8)
	# Kahraman düğme: parlak turuncu geçiş, sıcak kenar ışığı, yumuşak hale (nabız _process'te)
	_play_style = ember_style(Color(0.88, 0.34, 0.08), Color(1.0, 0.84, 0.5), 46, Color(1.0, 0.42, 0.08, 0.42), 18, 0.0)
	_play_style.border_width_left = 3
	_play_style.border_width_right = 3
	_play_style.border_width_bottom = 3
	var ph := ember_style(Color(0.95, 0.4, 0.1), Color(1.0, 0.9, 0.6), 46, Color(1.0, 0.45, 0.1, 0.5), 20, 0.0)
	var pp := ember_style(Color(0.78, 0.28, 0.06), Color(1.0, 0.78, 0.45), 24, Color(1.0, 0.42, 0.08, 0.3), 10, 0.0)
	_play_btn.add_theme_stylebox_override("normal", _play_style)
	_play_btn.add_theme_stylebox_override("hover", ph)
	_play_btn.add_theme_stylebox_override("pressed", pp)
	add_child(_play_btn)
	# Ana ekranda her zaman görünen dil düğmesi: dokununca Türkçe <-> English
	_lang_btn = _btn("Dil: Türkçe", _toggle_lang, Vector2(210, 64))
	_lang_btn.add_theme_font_size_override("font_size", 24)
	_with_icon(_lang_btn, "globe", 210.0, 24)
	add_child(_lang_btn)
	# Günlük sandık: yalnız açılabilir ya da 2 kat teklifi varken görünür (gün bitince ekranda yer kaplamaz)
	_dchest_btn = _btn(tr("Günlük sandık"), func() -> void: open_dchest(), Vector2(210, 64))
	_dchest_btn.add_theme_font_size_override("font_size", 24)
	_dchest_btn.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	_dchest_btn.visible = false
	_with_icon(_dchest_btn, "chest", 210.0, 24)
	add_child(_dchest_btn)
	var cdot := Dot.new()
	cdot.name = "Dot"
	cdot.visible = false
	_dchest_btn.add_child(cdot)
	cdot.position = Vector2(186, -6)

	_overlay = ColorRect.new()
	_overlay.color = Color(0.03, 0.02, 0.025, 0.985)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 110)
	margin.add_theme_constant_override("margin_bottom", 60)
	_overlay.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 16)
	margin.add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	_scroll = scroll
	_head = VBoxContainer.new()
	_head.add_theme_constant_override("separation", 6)
	_head.visible = false
	outer.add_child(_head)
	outer.add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 18)
	scroll.add_child(_box)
	outer.add_child(_btn(tr("Geri"), close, Vector2(0, 84)))


func layout(view: Vector2, top_inset: float) -> void:
	_overlay.position = Vector2.ZERO
	_overlay.size = view
	(_overlay.get_child(0) as MarginContainer).add_theme_constant_override("margin_top", int(90 + top_inset))
	_view = view
	_buttons.size = Vector2(640, 160)
	_buttons.position = Vector2((view.x - 640.0) * 0.5, view.y - 196.0)
	_layout_buttons()
	_play_btn.size = Vector2(640, 112)
	_play_btn.position = Vector2((view.x - 640.0) * 0.5, view.y - 330.0)
	_play_btn.pivot_offset = _play_btn.size * 0.5
	_lang_btn.size = Vector2(210, 64)
	_lang_btn.position = Vector2(24.0, 88.0 + top_inset)
	_top_inset = top_inset
	_place_dchest()


## Uzun çevirilerde (ör. Rusça) sandık hapı sola doğru genişler, ekrandan taşmaz
func _place_dchest() -> void:
	var dw := clampf(_dchest_btn.get_combined_minimum_size().x, 210.0, _view.x * 0.5 - 60.0)
	_dchest_btn.size = Vector2(dw, 64)
	_dchest_btn.position = Vector2(_view.x - 24.0 - dw, 88.0 + _top_inset)
	(_dchest_btn.get_node("Dot") as Control).position = Vector2(dw - 24.0, -6)


## simple: ilk turlarda sadece OYNA görünür
func show_buttons(on: bool, simple := false) -> void:
	_buttons.visible = on and not simple
	_play_btn.visible = on
	_lang_btn.visible = on and not simple
	_lang_btn.text = LangScript.NAMES[LangScript.resolve(progress.lang)]
	_fit_text(_lang_btn)
	_buttons_on = on
	_buttons_simple = simple
	update_dots()


## Aşamalı açılım: kilitli sistemlerin düğmesi hiç görünmez; görünenler 3'lü satırlara ortalanır
func _layout_buttons() -> void:
	if _buttons == null:
		return
	if progress != null:
		_upg_btn.visible = progress.feature_open("upgrades")
		_task_btn.visible = progress.feature_open("tasks")
		_shop_btn.visible = progress.feature_open("shop")
		_col_btn.visible = progress.feature_open("spirits") or progress.feature_open("collection")
		_col_btn.text = tr("Koleksiyon") if progress.feature_open("collection") else tr("Ateş ruhları")
		_fit_text(_col_btn)
	var vis: Array = []
	for b in _buttons.get_children():
		if (b as Control).visible:
			vis.append(b)
	var bw := 200.0
	var bh := 72.0
	var gap := Vector2(20.0, 16.0)
	var rows := ceili(vis.size() / 3.0)
	for i in vis.size():
		var r := i / 3
		var in_row := mini(3, vis.size() - r * 3)
		var row_w := in_row * bw + (in_row - 1) * gap.x
		var c: Control = vis[i]
		c.size = Vector2(bw, bh)
		c.position = Vector2((640.0 - row_w) * 0.5 + (i % 3) * (bw + gap.x), r * (bh + gap.y))
	_buttons.size = Vector2(640, maxf(1.0, rows * bh + maxf(0.0, rows - 1) * gap.y))


## Alınacak bir şey varsa düğmenin köşesinde kırmızı nokta; yeni açılan sistemde "YENİ!" rozeti.
## 2.05: ekran rozet dolmasın: aynı anda en çok MAX_BADGES rozet (önce Günlük sandık, sonra en son açılan sistem)
const MAX_BADGES := 2


## Düğmenin yeni sistemleri içinden en geç açılanın eşiği (yeni değilse -1)
func _newest(ids: Array) -> int:
	var best := -1
	for id: String in ids:
		if progress.feature_new(id):
			best = maxi(best, int(ProgressScript.UNLOCK_AT.get(id, 0)))
	return best


func update_dots() -> void:
	if progress == null or _upg_btn == null:
		return
	_layout_buttons()
	# Aday düğmeler eşit eşikte bu sırayla: Koleksiyon, Daha fazla, Mağaza, Görevler, Geliştir
	var cands := [[_col_btn, _newest(["spirits", "collection"])], [_more_btn, _newest(MORE_FEATS)],
		[_shop_btn, _newest(["shop"])], [_task_btn, _newest(["tasks"])], [_upg_btn, _newest(["upgrades"])]]
	var slots := MAX_BADGES - (1 if _update_dchest_btn() else 0)
	var on := {}
	while slots > 0:
		var pick := -1
		for i in cands.size():
			if int(cands[i][1]) >= 0 and not on.has(i) and (pick < 0 or int(cands[i][1]) > int(cands[pick][1])):
				pick = i
		if pick < 0:
			break
		on[pick] = true
		slots -= 1
	for i in cands.size():
		_badge(cands[i][0], on.has(i))
	(_upg_btn.get_node("Dot") as Control).visible = not _badge_shown(_upg_btn) and progress.feature_open("upgrades") and progress.any_upgrade_affordable()
	var more_dot: bool = (progress.feature_open("pass") and progress.pass_claimable()) \
		or (progress.feature_open("streak") and progress.streak_pending() > 0) \
		or (progress.feature_open("village") and village.has_something())
	(_more_btn.get_node("Dot") as Control).visible = not _badge_shown(_more_btn) and more_dot


func _badge_shown(b: Button) -> bool:
	var nb := b.get_node_or_null("New") as Control
	return nb != null and nb.visible


func _dchest_ad_ok() -> bool:
	return services != null and services.ads_on() and services.ad_ready("dchest")


## true: sandık düğmesinde "YENİ!" rozeti yanıyor (update_dots rozet sayısına katar)
func _update_dchest_btn() -> bool:
	if _dchest_btn == null:
		return false
	var claim := progress.dchest_claimable()
	# 2.13: açıldıktan sonra gizlenmez, bir sonraki sandığa kalan süreyi gösterir
	var show := _buttons_on and not _buttons_simple and progress.feature_open("dchest")
	_dchest_btn.visible = show
	var want := tr("Günlük sandık")
	if not claim and not (progress.dchest_can_double() and _dchest_ad_ok()):
		want = dchest_wait_text()
	if _dchest_btn.text != want:
		_dchest_btn.text = want
		_fit_text(_dchest_btn)
		_place_dchest()
	var is_new := progress.feature_new("dchest")
	_badge(_dchest_btn, show and is_new)
	(_dchest_btn.get_node("Dot") as Control).visible = show and claim and not is_new
	return show and is_new


## Yerel gece yarısına (yeni sandık) kalan süre: "5 sa sonra" / "40 dk sonra"
static func dchest_wait_text(now := {}) -> String:
	var t: Dictionary = now if not now.is_empty() else Time.get_datetime_dict_from_system()
	var left := 86400 - (int(t["hour"]) * 3600 + int(t["minute"]) * 60 + int(t["second"]))
	if left >= 3600:
		return TranslationServer.translate("%d sa sonra") % ceili(left / 3600.0)
	return TranslationServer.translate("%d dk sonra") % maxi(1, ceili(left / 60.0))


## Düğmenin sağ üst köşesindeki "YENİ!" rozeti (yoksa oluşturur)
func _badge(b: Button, on: bool, inset := false) -> void:
	var nb := b.get_node_or_null("New") as Control
	if nb == null:
		if not on:
			return
		nb = NewBadge.new()
		nb.inset = inset
		nb.name = "New"
		b.add_child(nb)
	nb.visible = on


## Oyuncu yeni sistemi bir kez açtı: rozet söner
func _seen(ids: Array) -> void:
	if progress == null:
		return
	for id: String in ids:
		progress.mark_seen(id)
	update_dots()


class NewBadge extends Control:
	const F := preload("res://fonts/Outfit_800ExtraBold.ttf")
	const FS := 20
	var txt := ""
	var inset := false  # true: düğmenin içinde, sağda ortalı (kaydırılan listelerde kırpılmasın)
	var _sb: StyleBoxFlat

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt = tr("YENİ!")
		var w := F.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x + 34.0
		anchor_left = 1.0
		anchor_right = 1.0
		var r := -18.0 if inset else 6.0
		offset_left = r - w
		offset_right = r
		offset_top = 26.0 if inset else -14.0
		offset_bottom = offset_top + 28.0
		_sb = StyleBoxFlat.new()
		_sb.bg_color = Color(0.86, 0.14, 0.1)
		_sb.border_color = Color(1.0, 0.55, 0.45)
		_sb.border_blend = true
		_sb.border_width_top = 10
		_sb.set_border_width(SIDE_BOTTOM, 1)
		_sb.set_corner_radius_all(14)
		_sb.anti_aliasing = true
		_sb.shadow_color = Color(0, 0, 0, 0.45)
		_sb.shadow_size = 3
		_sb.shadow_offset = Vector2(0, 2)

	func _draw() -> void:
		draw_style_box(_sb, Rect2(Vector2.ZERO, size))
		# Parlak beyaz nokta + yazı
		draw_circle(Vector2(12.0, size.y * 0.5), 4.0, Color(1.0, 0.96, 0.85), true, -1.0, true)
		draw_string(F, Vector2(21.0, size.y * 0.5 + 7.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, FS, Color(1.0, 0.98, 0.94))


class Dot extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(180, -8)
		size = Vector2(26, 26)

	func _draw() -> void:
		draw_circle(Vector2(13, 13), 11.5, Color(0.12, 0.04, 0.02, 0.9), true, -1.0, true)
		draw_circle(Vector2(13, 13), 8.5, Color(0.92, 0.18, 0.12), true, -1.0, true)
		draw_circle(Vector2(11, 10.5), 3.2, Color(1.0, 0.6, 0.5, 0.8), true, -1.0, true)


func is_open() -> bool:
	return _overlay.visible


func close() -> void:
	_overlay.visible = false
	_open = ""


func open_panel(which: String) -> void:
	_open = which
	_overlay.visible = true
	if sfx:
		sfx.play("click", -10.0)
	_seen(PANEL_FEATS.get(which, []))
	_rebuild()


func _rebuild() -> void:
	for c in _box.get_children():
		c.queue_free()
	for c in _head.get_children():
		c.queue_free()
	_head.visible = _open == "levels"
	match _open:
		"upgrades":
			_build_upgrades()
		"tasks":
			_build_tasks()
		"shop":
			_build_shop()
		"pass":
			_build_pass()
		"settings":
			_build_settings()
		"help":
			_build_help()
		"report":
			_build_report()
		"streak":
			_build_streak()
		"worlds":
			_build_worlds()
		"levels":
			_build_levels()
		"collection":
			_build_collection()
		"spirits":
			_box.add_child(_label(tr("Ateş ruhları"), 52, INK, true))
			_build_spirits()
		"more":
			_build_more()
		"friend":
			_build_friend()
		"village":
			_build_village()
		"dchest":
			_build_dchest()
	_passify.call_deferred(_box)


## Parmakla kaydırma her yerde çalışsın: satırlar ve düğmeler dokunuşu kaydırma kutusuna da iletir
func _passify(n: Node) -> void:
	if n is Control and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for c in n.get_children():
		_passify(c)


## Kaydırırken parmağın altındaki düğme yanlışlıkla basılmasın
func _scroll_moved() -> bool:
	return _scroll != null and absi(_scroll.scroll_vertical - _press_scroll) > 12


## OYNA düğmesi hafifçe nefes alır: ana ekran canlı hissettirsin
var _dchest_tick := 0.0


func _process(_delta: float) -> void:
	# 2.13: sandık geri sayımı dakikada bir tazelenir (gece yarısı düğme yeniden "Günlük sandık" olur)
	_dchest_tick -= _delta
	if _dchest_tick <= 0.0 and _dchest_btn != null and _dchest_btn.visible:
		_dchest_tick = 30.0
		var t0 := _dchest_btn.text
		_update_dchest_btn()
		if _dchest_btn.text != t0:
			update_dots()
	if _play_btn and _play_btn.visible:
		var w := sin(Time.get_ticks_msec() * 0.003)
		var k := 1.0 + 0.02 * w
		_play_btn.scale = Vector2(k, k)
		if _play_style != null:
			_play_style.shadow_color.a = 0.32 + 0.16 * w
			_play_style.shadow_size = int(16.0 + 5.0 * w)


## Koleksiyon: alev görünümleri (seçilebilir, kilitliyse nasıl açılacağı yazar) ve izler
const SunBook := preload("res://scripts/sun_book.gd")
const TrophyRow := preload("res://scripts/trophy_row.gd")


func _build_collection() -> void:
	_box.add_child(_label(tr("Koleksiyon"), 52, INK, true))
	_box.add_child(_label(tr("Alevler: %d/%d") % [progress.skins_owned.size(), FireScriptRef.SKINS.size()], 28, EMBER))
	_picker = PickerScript.new()
	_picker.slot = minf(76.0, 600.0 / float(FireScriptRef.SKINS.size()))
	_picker.owned = progress.skins_owned
	_picker.selected = progress.skin
	_picker.custom_minimum_size = Vector2(0, 170)
	_picker.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var i := _picker.slot_at(mb.position + _picker.position)
			if i >= 0:
				skin_pressed.emit(i)
				if _picker != null and is_instance_valid(_picker):
					_picker.selected = progress.skin
				var pl := _box.get_node_or_null("Perk") as Label
				if pl != null:
					pl.text = tr("Yetenek") + ": " + tr(ProgressScript.PERKS[clampi(progress.skin, 0, ProgressScript.PERKS.size() - 1)]))
	_box.add_child(_picker)
	_picker.mouse_filter = Control.MOUSE_FILTER_STOP  # picker kendi _ready'sinde IGNORE yapıyor
	var pk := clampi(progress.skin, 0, ProgressScript.PERKS.size() - 1)
	var perk := _label(tr("Yetenek") + ": " + tr(ProgressScript.PERKS[pk]), 26, EMBER, true)
	perk.name = "Perk"
	perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(perk)
	_box.add_child(_label(tr("Kilitli alevlerin altında nasıl açılacağı yazar."), 22, Color(INK, 0.6)))
	# Güneş parçası defteri: 49 ışınlı güneş, her ışın bir bölüm
	_box.add_child(_label(tr("Güneş parçaları"), 34, INK, true))
	# Eski kayıttan gelen ya da bekleyen ödül varsa burada verilir
	var claim: Array = progress.record_shards(-1, 0)
	if int(claim[0]) > 0:
		progress.save()
		_box.add_child(_label(tr("Güneş parçası ödülü: +%d Kor") % int(claim[0]), 26, Color(1.0, 0.85, 0.4), true))
	var book: Control = SunBook.new()
	book.shards = progress.level_shard_best.duplicate()
	book.total = progress.total_shards()
	book.custom_minimum_size = Vector2(0, 320)
	_box.add_child(book)
	var nxt: Array = progress.next_shard_reward()
	var ninfo := tr("Güneşi parça parça yeniden yaptın!") if nxt.is_empty() else tr("Sonraki ödül: %d parça → +%d Kor") % [int(nxt[0]), int(nxt[1])]
	_box.add_child(_label(ninfo, 24, EMBER))
	_box.add_child(_label(tr("Her ışın bir bölüm. Bölümdeki 3 parçayı topladıkça ışın uzar."), 21, Color(INK, 0.6)))
	_build_spirits()
	# Bekçi kupaları: her yenilen Bekçi (dünya patronu) bir kupa
	_box.add_child(_label(tr("Bekçi kupaları: %d/%d") % [progress.bosses_beaten.size(), TrophyRow.COUNT], 34, INK, true))
	var tr_row: Control = TrophyRow.new()
	tr_row.beaten = progress.bosses_beaten.duplicate()
	tr_row.custom_minimum_size = Vector2(0, 150)
	_box.add_child(tr_row)
	_box.add_child(_label(tr("Her dünyanın son bölümündeki Bekçiyi yen."), 21, Color(INK, 0.6)))
	_box.add_child(_label(tr("İzler"), 34, INK, true))
	_box.add_child(_label(tr("%d iz açık. Yeni izler mağazada.") % progress.trails_owned.size(), 24, Color(INK, 0.75)))
	_box.add_child(_btn(tr("Mağaza"), func() -> void: open_panel("shop"), Vector2(0, 76)))


## Eşlikçi ateş ruhları (Koleksiyon'un parçası; Koleksiyon açılmadan önce tek başına da açılır)
func _build_spirits() -> void:
	# Eşlikçi ateş ruhları
	_box.add_child(_label(tr("Ateş ruhları: %d/%d") % [CompanionScript.unlocked_count(progress), CompanionScript.SPIRITS.size()], 34, INK, true))
	var sp := SpiritPickerScript.new()
	sp.progress = progress
	sp.selected = progress.companion
	_box.add_child(sp)
	var sinfo := _label(CompanionScript.info_text(progress, progress.companion), 22, Color(INK, 0.8))
	sinfo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(sinfo)
	# Seçili ruhu Kor ile yükselt (seviye 1-3)
	var up := _btn("", func() -> void: pass, Vector2(0, 76))
	_box.add_child(up)
	var refresh_up := func() -> void:
		var i: int = sp.selected
		var c := CompanionScript.upgrade_cost(i, progress.spirit_level(i))
		up.visible = CompanionScript.is_unlocked(progress, i)
		up.text = tr("En üst seviye") if c < 0 else tr("Ruhu yükselt: Sv %d · %d Kor") % [progress.spirit_level(i) + 1, c]
		up.disabled = c < 0 or progress.kor < c
	refresh_up.call()
	up.pressed.connect(func() -> void:
		if progress.buy_spirit(sp.selected):
			_log_upgrade({"id": "spirit%d" % sp.selected, "kind": "spirit"})
			if sfx:
				var snd: Array = CompanionScript.SPIRITS[sp.selected]["snd"]
				sfx.play_pitch(str(snd[0]), -4.0, float(snd[1]))
			changed.emit()
			sinfo.text = CompanionScript.info_text(progress, sp.selected)
			refresh_up.call())
	sp.info.connect(func(t: String) -> void:
		sinfo.text = t
		refresh_up.call())
	sp.picked.connect(func(i: int) -> void:
		progress.companion = i
		progress.save()
		sinfo.text = CompanionScript.info_text(progress, i)
		refresh_up.call()
		companion_changed.emit(i))


## Daha fazla: ikincil menüler
func _build_more() -> void:
	_box.add_child(_label(tr("Daha fazla"), 52, INK, true))
	# Aşamalı açılım: henüz açılmamış sistemler listede hiç görünmez
	if progress.feature_open("village"):
		var vt := tr("Kül Köyü") + ("  •  " + tr("toplanacak Kor var") if village.has_something() else "")
		var vb := _more_item(vt, "village", func() -> void: open_panel("village"))
		vb.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	if progress.feature_open("daily"):
		var dtext := tr("Günün turu  ·  en iyi %d") % progress.daily_best if progress.daily_best > 0 else tr("Günün turu")
		var d := _more_item(dtext, "daily", func() -> void:
			_seen(["daily"])
			close()
			daily_pressed.emit())
		d.add_theme_color_override("font_color", EMBER)
	if progress.feature_open("endless"):
		var et := tr("Sonsuz gece") + ("  ·  " + tr("bu hafta %d m") % progress.endless_week_value() if progress.endless_week_value() > 0 else "")
		if not progress.finale_done:
			et = tr("Sonsuz gece  (Güneş Ocağı'na ulaşınca açılır)")
		var eb := _more_item(et, "endless", func() -> void:
			_seen(["endless"])
			endless_pressed.emit())
		eb.disabled = not progress.finale_done
		eb.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	if progress.feature_open("free"):
		var fr := _more_item(tr("Serbest uçuş  ·  Güneş Ocağı'na tek seferde"), "free", func() -> void:
			_seen(["free"])
			close()
			free_pressed.emit())
		fr.add_theme_color_override("font_color", Color(1.0, 0.75, 0.5))
	if progress.feature_open("worlds"):
		_more_item(tr("Dünyalar (serbest uçuş)"), "worlds", func() -> void: open_panel("worlds"))
	if progress.feature_open("friend"):
		var fb := _more_item(tr("Arkadaşla yarış"), "friend", func() -> void:
			_friend_msg = ""
			open_panel("friend"))
		fb.add_theme_color_override("font_color", Color(1.0, 0.7, 0.45))
	if progress.feature_open("pass"):
		_more_item(tr("Kor Yolu") + ("  •  " + tr("ödül var") if progress.pass_claimable() else ""), "pass", func() -> void: open_panel("pass"))
	if progress.feature_open("streak"):
		_more_item(tr("Ateş serisi") + ("  •  " + tr("ödül var") if progress.streak_pending() > 0 else ""), "streak", func() -> void: open_panel("streak"))
	_box.add_child(_btn(tr("Ayarlar"), func() -> void: open_panel("settings"), Vector2(0, 84)))
	_box.add_child(_btn(tr("Nasıl oynanır?"), func() -> void: open_panel("help"), Vector2(0, 84)))
	_box.add_child(_btn(tr("Oyunu puanla"), func() -> void: rate_pressed.emit(), Vector2(0, 84)))


## Daha fazla listesinde bir sistem düğmesi; yeni açıldıysa "YENİ!" rozeti taşır
func _more_item(t: String, id: String, cb: Callable) -> Button:
	var b := _btn(t, cb, Vector2(0, 84))
	_box.add_child(b)
	_badge(b, progress.feature_new(id), true)
	return b


## Arkadaşla yarış: rekor yolunu kod olarak paylaş, arkadaşının kodunu yükle
func _build_friend() -> void:
	_box.add_child(_label(tr("Arkadaşla yarış"), 52, INK, true))
	var info := _label(tr("Rekor turunun kodunu kopyalayıp arkadaşına gönder. O kodu kendi oyununa yapıştırınca senin alevinle yarışır. Sen de onun kodunu yükleyebilirsin."), 22, Color(INK, 0.75))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(info)
	var have: bool = ghost != null and ghost.best.size() > 20
	var cb := _btn(tr("Rekor kodumu kopyala") if have else tr("Önce baştan bir rekor turu koş"), _copy_friend_code, Vector2(0, 84))
	cb.disabled = not have
	_box.add_child(cb)
	_box.add_child(_btn(tr("Panodaki kodu yükle"), _load_friend_code, Vector2(0, 84)))
	var fp := FriendCode.load_friend()
	if fp.size() > 20:
		_box.add_child(_label(tr("Yüklü arkadaş turu: %d m") % FriendCode.distance(fp), 26, EMBER))
		_box.add_child(_btn(tr("Arkadaş hayaletini kaldır"), func() -> void:
			FriendCode.clear_friend()
			_friend_msg = tr("Arkadaş hayaleti kaldırıldı")
			friend_changed.emit()
			_rebuild(), Vector2(0, 72)))
	if _friend_msg != "":
		var m := _label(_friend_msg, 24, INK)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_box.add_child(m)


func _copy_friend_code() -> void:
	var code := FriendCode.encode(ghost.best)
	if code == "":
		return
	var m := FriendCode.distance(ghost.best)
	var msg := tr("ASHBOUND'da %d m rekorumu geçebilir misin? Kodu oyunda Daha fazla > Arkadaşla yarış bölümüne yapıştır:") % m + "\n" + code
	DisplayServer.clipboard_set(msg)
	# 2.13: kod panoya da kopyalanır, ayrıca Android paylaşım menüsü açılır
	if preload("res://scripts/share_text.gd").share(preload("res://scripts/share_text.gd").with_link(msg)):
		_friend_msg = tr("Kod kopyalandı, paylaşım menüsü açıldı.")
	else:
		_friend_msg = tr("Kod panoya kopyalandı. Mesajla arkadaşına gönder.")
	if sfx:
		sfx.play("pickup", -6.0)
	_rebuild()


func _load_friend_code() -> void:
	var path := FriendCode.decode(DisplayServer.clipboard_get())
	if path.size() < 20:
		_friend_msg = tr("Panoda geçerli bir kod yok. Arkadaşının mesajındaki kodu kopyalayıp tekrar dene.")
	else:
		FriendCode.save_friend(path)
		_friend_msg = tr("Arkadaşının %d m'lik turu yüklendi. Sıradaki turda onunla yarışacaksın.") % FriendCode.distance(path)
		friend_changed.emit()
		if sfx:
			sfx.play("chime", -6.0)
	_rebuild()


## Kül Köyü: köyü Kor ile yeniden yak; ocak sen yokken Kor biriktirir
func _build_village() -> void:
	_box.add_child(_label(tr("Kül Köyü"), 52, INK, true))
	var view := VillageView.new()
	view.village = village
	_box.add_child(view)
	_box.add_child(_label(tr("Kor: %d") % progress.kor, 28, EMBER))
	var waiting := village.pending()
	var gift := village.gift_ready()
	if village.level("ocak") > 0 or gift:
		var row := _row()
		var h: HBoxContainer = row.get_child(0)
		var txt := tr("Ocakta %d Kor birikti") % waiting
		if gift:
			txt += "\n" + tr("Köylülerin armağanı: %d Kor") % village.value("kulube")
		var l := _label(txt, 24, INK, false, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(l)
		var cb := _btn(tr("Topla"), _collect_village, Vector2(150, 76))
		cb.disabled = waiting <= 0 and not gift
		h.add_child(cb)
		_box.add_child(row)
	for bd: Dictionary in VillageScript.BUILDINGS:
		var id: String = bd["id"]
		var lv := village.level(id)
		var row := _row()
		var h: HBoxContainer = row.get_child(0)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(_label(tr(bd["name"]), 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT))
		var shown := lv if lv > 0 else 1
		var d := _label(tr(bd["desc"]) % int(bd["v"][shown - 1]) + ("" if lv > 0 else "  " + tr("(yıkık)")), 21, Color(INK, 0.65), false, HORIZONTAL_ALIGNMENT_LEFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		v.add_child(_level_bar(lv, VillageScript.MAX_LV))
		var bt := tr("Tam") if lv >= VillageScript.MAX_LV else ((tr("Yak · %d Kor") if lv == 0 else tr("%d Kor")) % village.cost(id))
		var b := _btn(bt, func() -> void: _build_house(id), Vector2(170, 76))
		b.disabled = not village.can_build(id, progress.kor)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		_box.add_child(row)


func _build_house(id: String) -> void:
	var paid := village.build(id, progress.kor)
	if paid <= 0:
		return
	progress.kor -= paid
	if id == "anit":
		var gift := village.value("anit")
		progress.kor += gift
		progress.kor_lifetime += gift
	progress.save()
	_log_upgrade({"id": id, "kind": "village"})
	if sfx:
		sfx.play("record" if village.complete() else "pickup", -2.0)
	changed.emit()
	_rebuild()


func _collect_village() -> void:
	var got := village.collect()
	if got <= 0:
		return
	progress.kor += got
	progress.kor_lifetime += got
	progress.save()
	if sfx:
		sfx.play("chime", -4.0)
	changed.emit()
	update_dots()
	_rebuild()


var _upg_cat := "isi"   # yükseltme panelinde açık sekme (ProgressScript.UPGRADE_CATS)


func _build_upgrades() -> void:
	_box.add_child(_label(tr("Yükseltmeler"), 52, INK, true))
	_box.add_child(_label(tr("Kor: %d   ·   Kor seviyesi %d") % [progress.kor, progress.kor_level()], 28, EMBER))
	# Sekmeler: Isı / Toplama / Uçuş / Destek. Alınabilir yükseltmesi olan sekmede nokta yanar.
	var tabs := HBoxContainer.new()
	tabs.name = "UpgTabs"
	tabs.add_theme_constant_override("separation", 8)
	for cdef: Array in ProgressScript.UPGRADE_CATS:
		var cid: String = cdef[0]
		var dot := ""
		for u: Dictionary in ProgressScript.UPGRADES:
			if u["cat"] == cid and progress.can_buy(str(u["id"])):
				dot = " •"
				break
		var tb := _btn(tr(str(cdef[1])) + dot, func() -> void:
			_upg_cat = cid
			_rebuild(), Vector2(0, 70))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_size_override("font_size", 24)
		if cid == _upg_cat:
			tb.add_theme_stylebox_override("normal", _box_style(Color(EMBER, 0.55), 16))
			tb.add_theme_stylebox_override("hover", _box_style(Color(EMBER, 0.6), 16))
		tabs.add_child(tb)
	_box.add_child(tabs)
	for u: Dictionary in ProgressScript.UPGRADES:
		if u["cat"] != _upg_cat:
			continue
		var id: String = u["id"]
		var lv: int = progress.level(id)
		var mx := ProgressScript.max_level(id)
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.05), 18))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		row.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(_label(tr(u["name"]), 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT))
		var d := _label(tr(u["desc"]), 21, Color(INK, 0.65), false, HORIZONTAL_ALIGNMENT_LEFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		v.add_child(_level_bar(lv, mx))
		var txt := tr("Tam") if lv >= mx else tr("%d Kor") % progress.cost(id)
		var b := _btn(txt, func() -> void: _buy(id), Vector2(150, 76))
		b.disabled = not progress.can_buy(id)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		_box.add_child(row)


func _buy(id: String) -> void:
	if progress.buy(id):
		_log_upgrade({"id": id, "kind": "upgrade"})
		if sfx:
			sfx.play("pickup", -2.0)
		if OS.has_feature("mobile"):
			Input.vibrate_handheld(25)
		changed.emit()
		_rebuild()


func _build_tasks() -> void:
	_box.add_child(_label(tr("Görevler"), 52, INK, true))
	_box.add_child(_label(tr("Kor seviyesi %d   ·   Kor: %d") % [progress.kor_level(), progress.kor], 28, EMBER))
	_task_row(tr("Günlük görev"), progress.daily_def(), "day", progress.daily, ProgressScript.DAILY_REWARD)
	_task_row(tr("Haftalık görev"), progress.weekly_def(), "week", progress.weekly, ProgressScript.WEEKLY_REWARD)
	_box.add_child(_label(tr("Başarımlar  %d / %d") % [progress.achieved.size(), ProgressScript.ACHIEVEMENTS.size()], 34, INK, true))
	for a: Dictionary in ProgressScript.ACHIEVEMENTS:
		var got: bool = progress.achieved.has(a["id"])
		var row := _row()
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.get_child(0).add_child(v)
		v.add_child(_label(tr("%s   +%d Kor") % [tr(a["name"]), int(a["kor"])], 26, EMBER if got else Color(INK, 0.6), true, HORIZONTAL_ALIGNMENT_LEFT))
		v.add_child(_label((tr("Kazanıldı · ") if got else "") + tr(str(a["desc"])), 21, Color(INK, 0.85 if got else 0.5), false, HORIZONTAL_ALIGNMENT_LEFT))
		_box.add_child(row)
	var we: Dictionary = ProgressScript.week_event()
	_box.add_child(_label(tr("Haftanın olayı") + "  ·  " + tr("%d gün kaldı") % ProgressScript.week_days_left(), 34, INK, true))
	var wl := _label("%s\n%s" % [tr(we["name"]), tr(we["desc"])], 24, EMBER)
	wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(wl)
	_box.add_child(_label(tr("Yolculuk günlüğü  %d / %d") % [progress.journal.size(), ProgressScript.JOURNAL.size()], 34, INK, true))
	for i in ProgressScript.JOURNAL.size():
		var jl: Label
		var biome := tr(BackdropScript.THEMES[i]["name"])
		if progress.journal.has(i):
			jl = _label("%s\n%s" % [biome, tr(ProgressScript.JOURNAL[i])], 22, Color(INK, 0.9), false, HORIZONTAL_ALIGNMENT_LEFT)
		else:
			jl = _label(tr("%s: bu sayfa için oraya ulaş") % biome, 22, Color(INK, 0.4), false, HORIZONTAL_ALIGNMENT_LEFT)
		jl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_box.add_child(jl)
	_box.add_child(_label(tr("Unvanlar"), 34, INK, true))
	var cur := progress.rank_index()
	for i in ProgressScript.RANKS.size():
		var r: Dictionary = ProgressScript.RANKS[i]
		var t := "%s  —  %d m" % [tr(r["name"]), int(r["m"])]
		if int(r["kor"]) > 0:
			t += tr("   +%d Kor") % int(r["kor"])
		_box.add_child(_label(t, 24, EMBER if i == cur else (INK if i < cur else Color(INK, 0.45)), i == cur, HORIZONTAL_ALIGNMENT_LEFT))
	_box.add_child(_label(tr("En iyi skorların"), 34, INK, true))
	if progress.top_scores.is_empty():
		_box.add_child(_label(tr("Henüz tur yok"), 22, Color(INK, 0.5)))
	for i in progress.top_scores.size():
		var e: Dictionary = progress.top_scores[i]
		_box.add_child(_label(tr("%d.   %d skor   ·   %d m   ·   %s") % [i + 1, int(e["score"]), int(e["meters"]), e["date"]], 23, INK if i > 0 else EMBER, i == 0, HORIZONTAL_ALIGNMENT_LEFT))
	_box.add_child(_label(tr("Arkadaşlar ve dünya sıralaması Play Games ile gelecek"), 20, Color(INK, 0.45)))
	_box.add_child(_label(tr("Anılar"), 34, INK, true))
	for m: Dictionary in ProgressScript.MEMORIES:
		var owned: bool = progress.skins_owned.has(int(m["skin"]))
		var t := "%s  —  %s" % [tr(m["name"]), tr("toplandı") if owned else tr("%d skorda düşer") % int(m["score"])]
		_box.add_child(_label(t, 24, INK if owned else Color(INK, 0.5), false, HORIZONTAL_ALIGNMENT_LEFT))


## 7 günlük giriş serisi: her gün gelince bir ödül, 7. gün yeni alev
func _build_streak() -> void:
	var pending := progress.streak_pending()
	var shown := progress.streak_display()
	_box.add_child(_label(tr("Ateş serisi"), 52, INK, true))
	_box.add_child(_label(tr("Her gün gel, ödülün büyüsün.\nBir gün kaçırırsan seri baştan başlar."), 24, Color(INK, 0.75)))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(grid)
	for i in 7:
		var d := i + 1
		var done := d < shown or (d == shown and pending == 0)
		var today_tile := d == pending
		var tile := PanelContainer.new()
		tile.custom_minimum_size = Vector2(148, 140)
		var bg := Color(1, 1, 1, 0.05)
		if done:
			bg = Color(1.0, 0.5, 0.18, 0.28)
		elif today_tile:
			bg = Color(1.0, 0.7, 0.3, 0.22)
		var st := _box_style(bg, 20)
		st.content_margin_left = 4
		st.content_margin_right = 4
		if today_tile:
			st.border_color = EMBER
			st.set_border_width_all(3)
		elif d == 7 and not done:
			st.bg_color = Color(1.0, 0.72, 0.3, 0.12)
			st.border_color = Color(1.0, 0.8, 0.4, 0.55)
			st.set_border_width_all(2)
		tile.add_theme_stylebox_override("panel", st)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		tile.add_child(v)
		v.add_child(_label(tr("%d. gün") % d, 21, Color(INK, 0.8), true))
		var k: int = ProgressScript.STREAK_KOR[i]
		v.add_child(_label(tr("+%d Kor") % k, 21, EMBER if (done or today_tile) else Color(INK, 0.5), true))
		if d == 7:
			# Büyük ödül: kalkan + ikinci şans, ilk seride Şafak alevi
			tile.custom_minimum_size = Vector2(148 * 4 + 36, 150)
			tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			(v.get_child(0) as Label).text = tr("7. gün · BÜYÜK ÖDÜL")
			var extra := tr("Sıcaklık kalkanı") + " + " + tr("Sönmeme koruması")
			if not progress.skins_owned.has(ProgressScript.STREAK_SKIN):
				extra += " + " + tr("Şafak alevi")
			v.add_child(_label(extra, 18, Color(1.0, 0.75, 0.5)))
		elif done:
			v.add_child(_label(tr("Alındı"), 18, Color(INK, 0.6)))
		(grid if d < 7 else _box).add_child(tile)
	if pending > 0:
		var b := _btn(tr("Bugünkü ödülü al"), _claim_streak, Vector2(0, 84))
		b.add_theme_font_size_override("font_size", 30)
		b.add_theme_color_override("font_color", EMBER)
		_box.add_child(b)
	else:
		var done_l := _label(tr("Bugünkü ödül alındı. Yarın gel: %d. gün") % (progress.streak_day % 7 + 1), 24, Color(INK, 0.7))
		done_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_box.add_child(done_l)


## Dünyalar: her dünyanın 3 yıldızı ve ulaşılan dünyadan başlama
func _build_worlds() -> void:
	_box.add_child(_label(tr("Dünyalar"), 52, INK, true))
	_box.add_child(_label(tr("Yıldız: %d / %d   ·   Kor: %d") % [progress.stars.size(), ProgressScript.STAR_TOTAL, progress.kor], 28, EMBER))
	var info := _label(tr("Her dünyada 3 yıldız var:\n1) Dünyayı geç   2) Orada 10'lu seri yap   3) Hiç hasar almadan geç\nHer yıldız +%d Kor · %d yıldız: Yıldız alevi · %d yıldız: Yıldız yolu izi") % [ProgressScript.STAR_KOR, ProgressScript.STAR_SKIN_AT, ProgressScript.STAR_TRAIL_AT], 21, Color(INK, 0.75))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(info)
	var ad_ok: bool = services != null and services.ads_on() and services.ad_ready("kor")
	for w in ProgressScript.STAR_WORLDS:
		var row := _row()
		var h: HBoxContainer = row.get_child(0)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var reached: bool = w == 0 or progress.journal.has(w)
		var nm := tr(BackdropScript.THEMES[w]["name"]) if reached else tr("???")
		v.add_child(_label("%d. %s" % [w + 1, nm], 28, INK if reached else Color(INK, 0.45), true, HORIZONTAL_ALIGNMENT_LEFT))
		var st := StarRow.new()
		st.got = [progress.has_star(w, "a"), progress.has_star(w, "b"), progress.has_star(w, "c")]
		st.custom_minimum_size = Vector2(150, 44)
		v.add_child(st)
		if w > 0 and reached:
			var price := progress.world_start_price(w)
			var bv := VBoxContainer.new()
			bv.add_theme_constant_override("separation", 8)
			bv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(bv)
			var kb := _btn(tr("Başla · %d Kor") % price, func() -> void: world_pressed.emit(w, false), Vector2(230, 62))
			kb.add_theme_font_size_override("font_size", 22)
			kb.disabled = progress.kor < price
			bv.add_child(kb)
			if ad_ok:
				var ab := _btn(tr("Başla · Reklam"), func() -> void: world_pressed.emit(w, true), Vector2(230, 62))
				ab.add_theme_font_size_override("font_size", 22)
				bv.add_child(ab)
		elif not reached:
			h.add_child(_label(tr("Henüz ulaşılmadı"), 21, Color(INK, 0.45)))
		_box.add_child(row)


## Üç küçük yıldız: kazanılan dolu, kalan boş
class StarRow extends Control:
	var got: Array = [false, false, false]

	func _draw() -> void:
		for i in 3:
			var c := Vector2(20.0 + i * 46.0, size.y * 0.5)
			var pts := PackedVector2Array()
			for j in 10:
				var r := 18.0 if j % 2 == 0 else 7.5
				var a := -PI * 0.5 + TAU * float(j) / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			if got[i]:
				draw_colored_polygon(pts, Color(1.0, 0.85, 0.3))
			else:
				var line := pts.duplicate()
				line.append(pts[0])
				draw_polyline(line, Color(1, 1, 1, 0.3), 2.0, true)


func _use_trail(i: int) -> void:
	if progress.use_trail(i, int(TrailScript.TRAILS[i]["price"])):
		if sfx:
			sfx.play("pickup", -4.0)
		changed.emit()
		_rebuild()


## 2.01 Günlük sandık: günde bir bedava açılır; açınca isteğe bağlı reklamla bir kez daha (2 kat)
func open_dchest() -> void:
	dchest_msg = ""
	open_panel("dchest")


func _build_dchest() -> void:
	var opened := not progress.dchest_claimable()
	_box.add_child(_label(tr("Günlük sandık"), 52, INK, true))
	var icon := ChestIcon.new()
	icon.open = opened
	icon.custom_minimum_size = Vector2(0, 220)
	_box.add_child(icon)
	if not opened:
		var info := _label(tr("Her gün bir bedava sandık: Kor ya da güçlendirici."), 24, Color(INK, 0.75))
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_box.add_child(info)
		var b := _btn(tr("Sandığı aç"), _dchest_open_free, Vector2(0, 88))
		b.add_theme_font_size_override("font_size", 32)
		b.add_theme_color_override("font_color", EMBER)
		_box.add_child(b)
		return
	var msg := dchest_msg if dchest_msg != "" else tr("Bugünkü sandık: %s") % progress.dchest_text(progress.dchest_last)
	var got := _label(msg, 30, EMBER, true)
	got.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(got)
	if progress.dchest_can_double() and _dchest_ad_ok():
		var ab := _btn(tr("Reklam izle: sandığı 2 kat aç"), func() -> void:
			if not services.is_busy():
				services.show_rewarded_ad("dchest"), Vector2(0, 84))
		ab.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
		_box.add_child(ab)
	var nx := _label(tr("Yarın yeni sandık seni bekliyor."), 22, Color(INK, 0.6))
	nx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(nx)


func _dchest_open_free() -> void:
	var line := progress.open_dchest()
	if line == "":
		return
	if sfx:
		sfx.play("pickup", -6.0)
	dchest_msg = tr("Sandıktan çıktı: %s") % line
	changed.emit()
	update_dots()
	_rebuild()


## Kodla çizilen küçük sandık: açıkken kapak arkaya yatar, içinden kor ışığı taşar
class ChestIcon extends Control:
	var open := false
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.62)
		var w := 200.0
		var h := 110.0
		var wood := Color(0.55, 0.3, 0.14)
		var dark := Color(0.28, 0.14, 0.07)
		var gold := Color(1.0, 0.78, 0.36)
		var glow := 0.5 + 0.5 * sin(_t * 3.0)
		if open:
			for i in 3:
				draw_circle(c + Vector2(0, -h * 0.5), 70.0 + i * 26.0 + glow * 6.0, Color(1.0, 0.6, 0.2, 0.10 - i * 0.025))
		else:
			draw_circle(c, 120.0 + glow * 6.0, Color(1.0, 0.55, 0.2, 0.06))
		var body := Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h)
		draw_rect(Rect2(body.position + Vector2(6, 8), body.size), Color(0, 0, 0, 0.35))
		var lid_h := 52.0
		if open:
			var back := PackedVector2Array([Vector2(body.position.x, body.position.y - 6.0), Vector2(body.end.x, body.position.y - 6.0),
				Vector2(body.end.x - 16.0, body.position.y - 6.0 - lid_h), Vector2(body.position.x + 16.0, body.position.y - 6.0 - lid_h)])
			draw_colored_polygon(back, wood.darkened(0.25))
			draw_polyline(back + PackedVector2Array([back[0]]), dark, 4.0)
			var inner := Rect2(body.position.x + 8.0, body.position.y - 8.0, w - 16.0, 18.0)
			draw_rect(inner, Color(1.0, 0.62, 0.22).lerp(Color(1.0, 0.85, 0.45), glow))
			for i in 5:
				var px := body.position.x + 30.0 + i * 35.0
				draw_circle(Vector2(px, body.position.y - 6.0 - (i % 2) * 6.0), 9.0, Color(1.0, 0.75 + 0.05 * (i % 3), 0.35))
		draw_rect(body, wood)
		draw_rect(body, dark, false, 4.0)
		for x in [body.position.x + 34.0, body.end.x - 34.0]:
			draw_rect(Rect2(x - 7.0, body.position.y, 14.0, h), gold.darkened(0.15))
		if not open:
			var lid := Rect2(body.position.x - 6.0, body.position.y - lid_h, w + 12.0, lid_h)
			draw_rect(lid, wood.lightened(0.08))
			draw_rect(lid, dark, false, 4.0)
			for x in [body.position.x + 34.0, body.end.x - 34.0]:
				draw_rect(Rect2(x - 7.0, lid.position.y, 14.0, lid_h), gold.darkened(0.15))
			# Kilit
			draw_rect(Rect2(c.x - 16.0, body.position.y - 16.0, 32.0, 36.0), gold)
			draw_rect(Rect2(c.x - 16.0, body.position.y - 16.0, 32.0, 36.0), dark, false, 3.0)
			draw_circle(Vector2(c.x, body.position.y), 5.0, dark)


func _claim_streak() -> void:
	var line := progress.claim_streak()
	if line == "":
		return
	if sfx:
		sfx.play("pickup", -6.0)
	changed.emit()
	_rebuild()
	var got := _label(line, 28, EMBER, true)
	got.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(got)


func _task_row(title: String, def: Dictionary, which: String, st: Dictionary, reward: int) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.05), 18))
	var v := VBoxContainer.new()
	row.add_child(v)
	var where := tr("Macera görevi") if str(def.get("mode", "")) == "level" else tr("Serbest uçuş görevi")
	v.add_child(_label(tr("%s   +%d Kor") % [title, reward] + "   ·   " + where, 24, EMBER, false, HORIZONTAL_ALIGNMENT_LEFT))
	var d := _label(progress.describe(def, which), 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var target := int(def[which])
	var prog := mini(int(st["progress"]), target)
	var bar := ProgressBar.new()
	bar.max_value = target
	bar.value = prog
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.add_theme_stylebox_override("background", _box_style(Color(1, 1, 1, 0.08), 7))
	bar.add_theme_stylebox_override("fill", _box_style(EMBER, 7))
	v.add_child(bar)
	v.add_child(_label(tr("Tamamlandı") if st["done"] else "%d / %d" % [prog, target], 22, Color(INK, 0.7), false, HORIZONTAL_ALIGNMENT_LEFT))
	_box.add_child(row)


func _build_shop() -> void:
	_box.add_child(_label(tr("Mağaza"), 52, INK, true))
	_box.add_child(_label(tr("Kor: %d") % progress.kor, 28, EMBER))
	if services and services.test_mode:
		var tm := _label(tr("Test modu: ödeme alınmaz, reklamlar test reklamı"), 20, Color(INK, 0.5))
		_box.add_child(tm)
	_box.add_child(_label(tr("Güçler"), 34, INK, true, HORIZONTAL_ALIGNMENT_LEFT))
	for pw: Dictionary in ProgressScript.POWERS:
		var id: String = pw["id"]
		var row := _row()
		var h: HBoxContainer = row.get_child(0)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(_label(tr("%s  (elinde %d)") % [tr(pw["name"]), int(progress.inventory[id])], 28, INK, true, HORIZONTAL_ALIGNMENT_LEFT))
		var d := _label(pw["desc"], 21, Color(INK, 0.65), false, HORIZONTAL_ALIGNMENT_LEFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		if bool(pw["equip"]):
			var on: bool = progress.equipped[id]
			var eb := _btn(tr("Sonraki turda: açık") if on else tr("Sonraki turda: kapalı"), func() -> void: _equip(id), Vector2(0, 56))
			eb.add_theme_font_size_override("font_size", 22)
			eb.disabled = int(progress.inventory[id]) <= 0
			v.add_child(eb)
		var b := _btn(tr("%d Kor") % int(pw["price"]), func() -> void: _buy_power(id), Vector2(150, 76))
		b.disabled = progress.kor < int(pw["price"])
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		_box.add_child(row)

	_box.add_child(_label(tr("Alev izleri"), 34, INK, true, HORIZONTAL_ALIGNMENT_LEFT))
	for i in TrailScript.TRAILS.size():
		var td: Dictionary = TrailScript.TRAILS[i]
		var trow := _row()
		var th: HBoxContainer = trow.get_child(0)
		var tl := _label(tr(td["name"]), 28, EMBER if progress.trail == i else INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		th.add_child(tl)
		var owned: bool = progress.trails_owned.has(i)
		var bt := tr("Seçili") if progress.trail == i else (tr("Seç") if owned else tr("%d Kor") % int(td["price"]))
		if not owned and td.has("stars"):
			bt = tr("%d yıldız") % int(td["stars"])
		var tb := _btn(bt, func() -> void: _use_trail(i), Vector2(150, 70))
		tb.disabled = progress.trail == i or (not owned and (td.has("stars") or progress.kor < int(td["price"])))
		th.add_child(tb)
		_box.add_child(trow)

	# Reklam: AdMob bağlıysa; satın alma: şimdilik yalnızca test modunda
	if services == null or not services.ads_on():
		return
	_box.add_child(_label(tr("Ücretsiz Kor"), 34, INK, true, HORIZONTAL_ALIGNMENT_LEFT))
	var arow := _row()
	var ah: HBoxContainer = arow.get_child(0)
	var al := _label(tr("Reklam izle, +%d Kor kazan (günde %d kez)") % [ProgressScript.AD_KOR, ProgressScript.ADS_PER_DAY], 24, INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ah.add_child(al)
	var ab := _btn(tr("İzle"), func() -> void: services.show_rewarded_ad("kor"), Vector2(150, 76))
	ab.disabled = not progress.can_watch_kor_ad() or services == null
	ah.add_child(ab)
	_box.add_child(arow)

	if not services.test_mode:
		return
	_box.add_child(_label(tr("Kor paketleri"), 34, INK, true, HORIZONTAL_ALIGNMENT_LEFT))
	for it: Dictionary in ProgressScript.IAP:
		var pid: String = it["id"]
		if pid == "pass_premium":
			continue
		var row := _row()
		var h: HBoxContainer = row.get_child(0)
		var l := _label(it["name"], 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(_btn(it["price_hint"], func() -> void: services.purchase(pid), Vector2(200, 76)))
		_box.add_child(row)


func _build_pass() -> void:
	_box.add_child(_label(tr("Kor Yolu"), 52, INK, true))
	var tier: int = progress.pass_tier()
	var into := progress.pass_xp - tier * ProgressScript.PASS_XP
	var sub := tr("Kademe %d / %d") % [tier, ProgressScript.PASS_TIERS]
	if tier < ProgressScript.PASS_TIERS:
		sub += tr("   ·   sonraki: %d / %d skor") % [into, ProgressScript.PASS_XP]
	_box.add_child(_label(sub, 26, EMBER))
	_box.add_child(_label(tr("Her turun skoru Kor Yolu'nda ilerletir"), 21, Color(INK, 0.6)))
	if not progress.pass_premium and services and services.test_mode:
		var pr := _row()
		var ph: HBoxContainer = pr.get_child(0)
		var pl := _label(tr("Premium: her kademede ek ödül ve 25. kademede Zümrüt alev"), 22, INK, false, HORIZONTAL_ALIGNMENT_LEFT)
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ph.add_child(pl)
		ph.add_child(_btn(ProgressScript.IAP[3]["price_hint"], func() -> void: services.purchase("pass_premium"), Vector2(200, 76)))
		_box.add_child(pr)
	for t in range(1, ProgressScript.PASS_TIERS + 1):
		var row := _row()
		var h: HBoxContainer = row.get_child(0)
		var reached: bool = t <= tier
		h.add_child(_label(str(t), 30, EMBER if reached else Color(INK, 0.35), true))
		h.get_child(0).custom_minimum_size = Vector2(52, 0)
		# 2.13: ödeme sistemi bağlı değilken premium sütunu (satın alınamayan kilitli ödüller) gösterilmez
		var cols: Array = [false, true] if (progress.pass_premium or (services and services.test_mode)) else [false]
		for prem in cols:
			var rw: Dictionary = progress.pass_reward(t, prem)
			var claimed: bool = progress.pass_claimed_prem.has(t) if prem else progress.pass_claimed_free.has(t)
			var txt: String = str(rw["label"])
			var b := _btn(txt, func() -> void: _claim(t, prem), Vector2(0, 64))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 20)
			b.disabled = not progress.can_claim(t, prem)
			if claimed:
				b.text = tr("Alındı")
			elif prem and not progress.pass_premium:
				b.text = tr("Premium: ") + tr(str(rw["label"]))
			h.add_child(b)
		_box.add_child(row)


func _build_settings() -> void:
	_box.add_child(_label(tr("Ayarlar"), 52, INK, true))
	var names := {"sound": tr("Ses efektleri"), "music": tr("Müzik"), "vibration": tr("Titreşim"), "shake": tr("Ekran sallantısı"), "battery": tr("Pil tasarrufu (30 FPS)"), "autogfx": tr("Otomatik grafik ayarı"), "contrast": tr("Yüksek kontrast"), "left": tr("Sol el modu")}
	for k: String in names.keys():
		var row := _row()
		var h: HBoxContainer = row.get_child(0)
		var l := _label(names[k], 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var on: bool = progress.settings[k]
		h.add_child(_btn(tr("Açık") if on else tr("Kapalı"), func() -> void: _toggle_setting(k), Vector2(170, 72)))
		_box.add_child(row)
		if k == "sound" or k == "music":
			_box.add_child(_volume_row(k))
	# Bildirimler: yalnızca eklenti varken (Android). Açık = ayar açık ve sistem izni var
	if notify != null and notify.available():
		var nrow := _row()
		var nh: HBoxContainer = nrow.get_child(0)
		var nl := _label(tr("Bildirimler"), 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nh.add_child(nl)
		nh.add_child(_btn(tr("Açık") if notify.is_on() else tr("Kapalı"), func() -> void:
			notify.toggle()
			_rebuild(), Vector2(170, 72)))
		_box.add_child(nrow)
	# Grafik kalitesi (Düşük = eski "Az efekt") ve dokunma hassasiyeti: üç kademeli seçim
	_box.add_child(_choice_row(tr("Grafik kalitesi"), [tr("Düşük"), tr("Orta"), tr("Yüksek")], progress.gfx_quality,
		func(i: int) -> void: progress.set_gfx_quality(i), "gfx"))
	_box.add_child(_choice_row(tr("Dokunma hassasiyeti"), [tr("Düşük"), tr("Normal"), tr("Yüksek")], progress.tap_sens,
		func(i: int) -> void: progress.tap_sens = i, "sens"))
	var lrow := _row()
	var lh: HBoxContainer = lrow.get_child(0)
	var ll := _label(tr("Dil") + " / Language", 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lh.add_child(ll)
	var lname: String = tr("Otomatik") if progress.lang == "auto" else str(LangScript.NAMES.get(progress.lang, progress.lang))
	lh.add_child(_btn(lname, _cycle_lang, Vector2(200, 72)))
	_box.add_child(lrow)
	var reset := _btn(tr("Öğreticiyi tekrar göster"), _replay_tutorial, Vector2(0, 72))
	_box.add_child(reset)
	_box.add_child(_btn(tr("Hata raporu"), func() -> void: open_panel("report"), Vector2(0, 72)))
	if services and services.privacy_options_required():
		_box.add_child(_btn(tr("Reklam gizlilik seçenekleri"), func() -> void: services.show_privacy_options(), Vector2(0, 72)))
	# 2.13: oyun içinden gizlilik politikası (Play mağaza sayfasındakiyle aynı adres)
	_box.add_child(_btn(tr("Gizlilik politikası"), func() -> void: OS.shell_open(PRIVACY_URL), Vector2(0, 72)))


## Başlık + üç kademeli düğme dizisi (seçili olan vurgulu). Seçim kaydedilir ve ayarlar uygulanır
func _choice_row(title: String, opts: Array, cur: int, apply: Callable, id: String) -> PanelContainer:
	var row := _row()
	var h: HBoxContainer = row.get_child(0)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	h.add_child(v)
	v.add_child(_label(title, 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT))
	var bh := HBoxContainer.new()
	bh.name = "choice_" + id
	bh.add_theme_constant_override("separation", 10)
	v.add_child(bh)
	for i in opts.size():
		var b := _btn(str(opts[i]), func() -> void:
			apply.call(i)
			progress.save()
			changed.emit()
			_rebuild(), Vector2(0, 68))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 24)
		if i == cur:
			var sel := _box_style(Color(1.0, 0.55, 0.2, 0.85), 34)
			b.add_theme_stylebox_override("normal", sel)
			b.add_theme_stylebox_override("hover", sel)
			b.add_theme_color_override("font_color", Color(0.12, 0.06, 0.04))
			b.add_theme_color_override("font_hover_color", Color(0.12, 0.06, 0.04))
		bh.add_child(b)
	return row


## Ses seviyesi kaydırıcısı (müzik ya da efekt)
func _volume_row(k: String) -> PanelContainer:
	var row := _row()
	var h: HBoxContainer = row.get_child(0)
	var l := _label(tr("Ses düzeyi"), 24, Color(INK, 0.7), false, HORIZONTAL_ALIGNMENT_LEFT)
	l.custom_minimum_size.x = 120
	h.add_child(l)
	var sl := HSlider.new()
	sl.name = "vol_" + k
	sl.min_value = 0
	sl.max_value = 100
	sl.step = 5
	sl.focus_mode = Control.FOCUS_NONE
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size.y = 56
	sl.value = (progress.vol_music if k == "music" else progress.vol_sfx) * 100.0
	var pct := _label("%d%%" % int(sl.value), 24, INK, true, HORIZONTAL_ALIGNMENT_RIGHT)
	pct.custom_minimum_size.x = 80
	sl.value_changed.connect(func(v: float) -> void:
		if k == "music":
			progress.vol_music = v / 100.0
		else:
			progress.vol_sfx = v / 100.0
		pct.text = "%d%%" % int(v)
		SfxScript.apply_volumes(progress.vol_music, progress.vol_sfx)
		progress.save())
	var track := _box_style(Color(1, 1, 1, 0.12), 8)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := _box_style(Color(1.0, 0.55, 0.2, 0.85), 8)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	# Dokunmatikte kaydırıcıyı tutturmak zor olabilir: yanında %5'lik − / + düğmeleri
	var minus := _btn("−", func() -> void: sl.value = maxf(0.0, sl.value - 5.0), Vector2(64, 64))
	var plus := _btn("+", func() -> void: sl.value = minf(100.0, sl.value + 5.0), Vector2(64, 64))
	minus.name = "minus_" + k
	plus.name = "plus_" + k
	h.add_child(minus)
	h.add_child(sl)
	h.add_child(plus)
	h.add_child(pct)
	return row


func _toggle_lang() -> void:
	# Dokununca sıradaki dile geçer: Türkçe, English, Deutsch, Español, Português, Русский, Indonesia
	var cur := LangScript.LANGS.find(LangScript.resolve(progress.lang))
	progress.lang = LangScript.LANGS[(cur + 1) % LangScript.LANGS.size()]
	progress.save()
	LangScript.apply(progress.lang)
	get_tree().reload_current_scene()


func _cycle_lang() -> void:
	var order: Array = ["auto"] + LangScript.LANGS
	progress.lang = order[(order.find(progress.lang) + 1) % order.size()]
	progress.save()
	LangScript.apply(progress.lang)
	# Bütün arayüz kodla kurulduğu için sahneyi yeniden yüklemek en temizi
	get_tree().reload_current_scene()


func _build_help() -> void:
	_box.add_child(_label(tr("Nasıl oynanır?"), 52, INK, true))
	var lines := [
		[tr("Dokun"), tr("Küçük bir sıçrama. Kısa ve sık dokunuşlarla dengede kal.")],
		[tr("Basılı tut"), tr("Güçlü yükseliş, ama alev yana savrulur.")],
		[tr("Atılma"), tr("Sağa hızlı kaydır: ileri doğru atılırsın. 5° ısı harcar, 0,3 saniye buz, güve ve sarkıttan etkilenmezsin. Saniyede bir kullanılabilir.")],
		[tr("Sıcaklık"), tr("Sürekli düşer. 0 olursa sönersin.")],
		[tr("Yer"), tr("Yere değersen seker ve ısı kaybedersin. Isın biterse sönersin.")],
		[tr("Kamp ateşi"), tr("300 m'de, sonra her 400 m'de yerde bir kamp ateşi var. Üstünden alçaktan geçersen tam ısınırsın. Ama yere değme!")],
		[tr("Kıl payı"), tr("Buz kristali ya da güveyi çok yakından atlatırsan bonus puan alırsın, serin de sürer.")],
		[tr("Rekor bayrağı"), tr("En uzun mesafen yerde bayrakla işaretli. Onu geçmeye çalış.")],
		[tr("Gece olayları"), tr("Bazı turlar özel bir gece olur: Dolunay, Fırtına, Kıvılcım gecesi, Ayaz.")],
		[tr("Haftanın olayı"), tr("Her hafta herkese aynı bir olay: sert rüzgâr, bol kömür, ayaz ya da güve akını. Olay haftasında turlar daha çok Kor verir.")],
		[tr("Yolculuk günlüğü"), tr("Her dünyaya ilk varışında yolculuk günlüğüne bir sayfa eklenir (+30 Kor). Görevler ekranından oku.")],
		[tr("Unvanlar"), tr("En uzun mesafen arttıkça unvanın yükselir: Köz, Alev, Ocak, Meşale… Her yeni unvan Kor verir.")],
		[tr("Ateş serisi"), tr("Her gün oyunu aç, ödülü al. 7. gün yeni alev Şafak açılır. Bir gün kaçırırsan seri baştan başlar.")],
		[tr("Günün turu"), tr("Her gün herkese aynı gece. Günün ilk turu +50 Kor verir, en iyi skorun düğmede yazar.")],
		[tr("Odun"), tr("+17° ve +10 puan.")],
		[tr("Kuru odun"), tr("Açık renkli, çatlak. +27° ve +15 puan.")],
		[tr("Islak odun"), tr("Yağmurda çıkar. Sadece +9° ama +20 puan.")],
		[tr("Kömür"), tr("Nadir. +45° ve +25 puan.")],
		[tr("Reçine"), tr("Nadir kehribar damla. +35° ve 2,5 saniye hiç soğumazsın.")],
		[tr("Yağ testisi"), tr("2. dünyadan sonra çıkar. Sadece +8°, ama 5 saniye boyunca topladığın her yakıt %50 fazla ısıtır.")],
		[tr("Saman demeti"), tr("3. dünyadan sonra 5'li bir yay halinde gelir. Her biri +5°; hepsini sırayla toplarsan +15° ve +40 puan.")],
		[tr("Çakmaktaşı"), tr("4. dünyadan sonra çıkar. İlk vuruşta çatlar ve ileri sıçrar (+6°); yakalayıp ikinci kez vurursan +30° ve +40 puan.")],
		[tr("Güçlendiriciler"), tr("Seyrek gelir, aynı anda tek biri. Koruma (soğuğa bağışıklık), Mıknatıs (yakıtı çeker), Yavaşlatma, Anlık ısı (+40°).")],
		[tr("Seri"), tr("Yakıtları 2,4 saniye içinde art arda topla. Her 5 toplamada puan çarpanı artar (en çok x4).")],
		[tr("Hareketli yakıtlar"), tr("Ateş böceği sürüleri döner (+5° her biri, seriyi büyütür), kozalak yerde yuvarlanır (+24°, ama yere yakın), kuru yapraklar savrularak düşer (+9°).")],
		[tr("Biyom olayları"), tr("Her dünyada bir kez büyük bir an yaşanır: Orman'da kıvılcım yağmuru, Bozkır'da hortum, Çöl'de kum fırtınası, Bataklık'ta sis, Karlı Dağ'da çığ, Harabe'de çöküş. Atlatırsan +40 puan.")],
		[tr("Yol seçimi"), tr("Ara sıra dikenli bir dal yolu ikiye böler. Üstte kömür ve kuru odun ama buz kristali var, altta sıradan odun. Dala değersen -10° ve seker.")],
		[tr("Karanlık cephesi"), tr("250 m'den sonra ara sıra soldan kara bir duvar gelir. İçinde kalırsan hızla soğursun. Sağa atılarak önünde kal; hiç değmeden kaçarsan +80 puan.")],
		[tr("Tutuştur"), tr("Yolda asılı fenerler, meşaleler ve kuru çalılar çıkar. Değince tutuşur: +5° ve puan. 3,5 saniye içinde art arda yakarsan zincir büyür.")],
		[tr("Tur görevi"), tr("Her turun başında küçük bir görev gelir (yakıt, kömür, seri, mesafe…). Tamamlarsan +25 Kor.")],
		[tr("Alev seli"), tr("10'luk seride 5 saniye boyunca soğumazsın, yakıtlar sana çekilir ve puan iki kat olur.")],
		[tr("Dizilimler"), tr("Bazen odunlar yay, merdiven ya da sıra halinde gelir. Sonundaki kuru odun ya da kömür ödüldür.")],
		[tr("Yağmur"), tr("İçindeyken hızla soğursun. Çabuk geç.")],
		[tr("Rüzgâr"), tr("Seni okun yönüne savurur.")],
		[tr("Buz akımı"), tr("Çarparsan ani -20°. Kaçın.")],
		[tr("Güve"), tr("150 m'den sonra gelir, alevinin yüksekliğine doğru süzülür. Çarparsa -14° ve aşağı iter.")],
		[tr("Bataklık gazı"), tr("Bataklık'ta yerden yeşil kabarcıklar yükselir. Değersen patlar: +14° ve +20 puan, ama seni yukarı ve yana savurur.")],
		[tr("Sıcak hava akımı"), tr("Bozkır ve Çöl'de turuncu titreşen sütunlar. İçinden geçerken ısınır ve yukarı itilirsin.")],
		[tr("Buz sarkıtı"), tr("Karlı Dağ, Harabe ve Güneş Ocağı'nda üstte yanıp sönen işaret çıkar, ardından buz düşer. Altından çekil: -16° ve aşağı iter.")],
		[tr("Anılar"), tr("Belirli skorlarda parlayan kristal düşer. Topla, yeni alev aç.")],
		[tr("Biyomlar"), tr("Her 300 m'de dünya değişir: Orman, Bozkır, Çöl (rüzgârlı, ılık), Bataklık (yağmurlu, karanlık), Karlı Dağ (buz), Harabe (hepsi), Güneş Ocağı (en zor).")],
		[tr("Güneş Ocağı"), tr("1800 m'den sonra son dünya: en zor kısım. 2400 m'ye ulaşırsan hikâyenin sonunu görürsün.")],
		[tr("Karanlık"), tr("İlerledikçe çevren kararır. Karanlıkta görüş yükseltmesi bunu azaltır.")],
	]
	# 1.95 Isı = güç: atılma satırı alev atılımı olur, kademe satırı eklenir
	var sc: Node = get_tree().current_scene if is_inside_tree() else null
	if sc != null and bool(sc.get("heat_power")):
		lines[2] = [tr("Alev atılımı"), tr("Sağa kaydır ya da alttaki alev düğmesine bas: ısının %18'ini harcar, 1,3 sn hızlanırsın, puan x2. Güve, yağmur, sis, buz ve dikenleri parçalarsın. Isı %25'in altındaysa olmaz.")]
		lines.insert(3, [tr("Isı = güç"), tr("Isı %40'ın üstünde puan x2, %70'in üstünde x3 (ALEV). Isı doluyken toplanan odun taşar, boşa gider.")])

	for pair: Array in lines:
		var row := _row()
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.get_child(0).add_child(v)
		v.add_child(_label(pair[0], 28, EMBER, true, HORIZONTAL_ALIGNMENT_LEFT))
		var d := _label(pair[1], 23, INK, false, HORIZONTAL_ALIGNMENT_LEFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		_box.add_child(row)


func _report_text() -> String:
	if crashlog == null:
		return ""
	var t: String = crashlog.previous_report
	if t == "":
		t = tr("Önceki oturum düzgün kapandı.\n\nBu oturum:\n") + "\n".join(crashlog._lines)
	var ad := ""
	if services != null and services.has_method("ad_diag"):
		ad = services.ad_diag() + "\n"
	return "Kül " + str(ProjectSettings.get_setting("application/config/version", "")) + "\n" + ad + t


func _copy_report() -> void:
	DisplayServer.clipboard_set(_report_text())
	if sfx:
		sfx.play("pickup", -6.0)


func _build_report() -> void:
	_box.add_child(_label(tr("Hata raporu"), 52, INK, true))
	_box.add_child(_btn(tr("Kopyala"), _copy_report, Vector2(0, 80)))
	var l := _label(_report_text(), 18, Color(INK, 0.8), false, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_box.add_child(l)


## Satın alma olayı + oyuncunun ilk yükseltmesi (bir kez)
func _log_upgrade(params: Dictionary) -> void:
	Analytics.event(Analytics.UPGRADE_PURCHASE, params)
	Analytics.once(progress, Analytics.FIRST_UPGRADE, params)


func _replay_tutorial() -> void:
	progress.reset_tutorial()
	progress.save()
	close()


func _toggle_setting(k: String) -> void:
	progress.settings[k] = not bool(progress.settings[k])
	progress.save()
	changed.emit()
	_rebuild()


func _equip(id: String) -> void:
	progress.toggle_equip(id)
	_rebuild()


func _buy_power(id: String) -> void:
	if progress.buy_power(id):
		_log_upgrade({"id": id, "kind": "power"})
		if sfx:
			sfx.play("pickup", -2.0)
		changed.emit()
		_rebuild()


func _claim(t: int, prem: bool) -> void:
	if progress.claim(t, prem):
		if sfx:
			sfx.play("pickup", -2.0)
		changed.emit()
		_rebuild()


## main.gd reklam / satın alma sonucunu bildirince paneli tazeler
func refresh() -> void:
	if is_open():
		_rebuild()


# ------------------------------------------------------------ yardımcılar

func _row() -> PanelContainer:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.05), 18))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	row.add_child(h)
	return row


func _level_bar(lv: int, max_lv: int) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for i in max_lv:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(34, 12)
		c.color = EMBER if i < lv else Color(1, 1, 1, 0.12)
		h.add_child(c)
	return h


func _label(t: String, size_px: int, col: Color, bold := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", FontBold)
	return l


func _btn(t: String, cb: Callable, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.button_down.connect(func() -> void: _press_scroll = _scroll.scroll_vertical if _scroll != null else 0)
	b.pressed.connect(func() -> void:
		if _scroll_moved():
			return
		cb.call())
	return b


func _box_style(col: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s


## 2.05: köz/fener düğmeleri. StyleBoxFlat border_blend: üst kenardaki sıcak ışık gövdeye
## doğru yumuşakça söner (dikey geçiş), ince kenar ışığı ve alttaki gölge düğmeye derinlik verir.
const BTN_RADIUS := 26


static func ember_style(base: Color, rim: Color, top := 18, shadow := Color(0, 0, 0, 0.45), sh_size := 6, sh_off := 4.0, radius := BTN_RADIUS) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = base
	s.border_color = rim
	s.border_blend = true
	s.border_width_top = top
	s.border_width_left = 2
	s.border_width_right = 2
	s.border_width_bottom = 2
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.anti_aliasing = true
	s.shadow_color = shadow
	s.shadow_size = sh_size
	s.shadow_offset = Vector2(0, sh_off)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


func _make_theme() -> Theme:
	var th := Theme.new()
	var normal := ember_style(Color(0.2, 0.09, 0.05, 0.94), Color(1.0, 0.6, 0.3, 0.62))
	var hover := ember_style(Color(0.26, 0.12, 0.06, 0.96), Color(1.0, 0.68, 0.36, 0.75))
	var pressed := ember_style(Color(0.34, 0.15, 0.06, 0.98), Color(1.0, 0.72, 0.4, 0.6), 8, Color(0, 0, 0, 0.4), 3, 1.0)
	var disabled := ember_style(Color(0.1, 0.08, 0.08, 0.8), Color(1, 1, 1, 0.1), 10, Color(0, 0, 0, 0.25), 3, 2.0)
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("disabled", "Button", disabled)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", INK)
	th.set_color("font_hover_color", "Button", INK)
	th.set_color("font_pressed_color", "Button", Color(1, 1, 1))
	th.set_color("font_disabled_color", "Button", Color(INK, 0.35))
	th.set_color("font_outline_color", "Button", Color(0.1, 0.03, 0.01, 0.55))
	th.set_constant("outline_size", "Button", 4)
	th.set_font_size("font_size", "Button", 30)
	th.set_font("font", "Button", FontBold)
	return th


## Düğmeye soldan küçük çizilmiş simge koyar; yazı sağa kayar, sığmazsa yazı biraz küçülür
func _with_icon(b: Button, kind: String, w: float, fs: int) -> void:
	var ic := BtnIcon.new()
	ic.kind = kind
	ic.name = "Icon"
	b.add_child(ic)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := (theme.get_stylebox(st, "Button") as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.content_margin_left = 50
		sb.content_margin_right = 14
		b.add_theme_stylebox_override(st, sb)
	b.set_meta("icon_w", w)
	b.set_meta("icon_fs", fs)
	_fit_text(b)


## Simgeli düğmenin yazısı kutuya sığsın (uzun çeviriler): yazı boyu 20'ye kadar iner
func _fit_text(b: Button) -> void:
	if not b.has_meta("icon_w"):
		return
	var avail: float = float(b.get_meta("icon_w")) - 64.0
	var fs: int = int(b.get_meta("icon_fs"))
	while fs > 20 and FontBold.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > avail:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)


## Ana menü düğmelerinin küçük simgeleri (kodla çizilir, tek üçgen dizisi)
class BtnIcon extends Control:
	const Tris := preload("res://scripts/tris2d.gd")
	var kind := ""
	var _tr := Tris.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_LEFT_WIDE)
		offset_left = 14.0
		offset_right = 44.0
		offset_top = 0.0
		offset_bottom = 0.0

	func _draw() -> void:
		var c := Vector2(15.0, size.y * 0.5)
		var dis: bool = get_parent() is Button and (get_parent() as Button).disabled
		var gold := Color(1.0, 0.8, 0.4) if not dis else Color(1, 1, 1, 0.3)
		var ink := Color(1.0, 0.93, 0.82) if not dis else Color(1, 1, 1, 0.3)
		var dark := Color(0.16, 0.06, 0.03, 0.9)
		var t := _tr
		t.circle(c + Vector2(0, 1), 15.0, Color(0, 0, 0, 0.22))
		match kind:
			"map":   # bayraklı harita iğnesi
				t.line(c + Vector2(-6, 12), c + Vector2(-6, -12), ink, 2.6, true)
				t.colored_polygon(PackedVector2Array([c + Vector2(-5, -12), c + Vector2(10, -8), c + Vector2(-5, -3)]), Color(1.0, 0.45, 0.22))
				t.ellipse(c + Vector2(-6, 12), 8.0, 2.6, Color(gold, 0.7))
				t.circle(c + Vector2(6, 8), 2.2, gold)
				t.circle(c + Vector2(11, 3), 1.6, Color(gold, 0.7))
			"up":   # yukarı ok + kıvılcım
				t.colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(10, -1), c + Vector2(4, -1), c + Vector2(4, 11), c + Vector2(-4, 11), c + Vector2(-4, -1), c + Vector2(-10, -1)]), gold)
				t.colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(5, -2), c + Vector2(1.5, -2), c + Vector2(1.5, 8), c + Vector2(-1.5, 8), c + Vector2(-1.5, -2), c + Vector2(-5, -2)]), Color(1.0, 0.96, 0.8, 0.6))
			"gem":   # mücevher
				var top := c + Vector2(0, -11)
				var pts := PackedVector2Array([c + Vector2(-12, -3), c + Vector2(-6, -11), c + Vector2(6, -11), c + Vector2(12, -3), c + Vector2(0, 12)])
				t.colored_polygon(pts, Color(0.45, 0.8, 1.0))
				t.colored_polygon(PackedVector2Array([c + Vector2(-12, -3), c + Vector2(-6, -11), c + Vector2(6, -11), c + Vector2(12, -3)]), Color(0.75, 0.93, 1.0))
				t.colored_polygon(PackedVector2Array([c + Vector2(-5, -3), c + Vector2(5, -3), c + Vector2(0, 12)]), Color(0.3, 0.62, 0.95))
				t.line(top + Vector2(-3, 2), top + Vector2(-6, 7), Color(1, 1, 1, 0.8), 1.6, true)
			"list":   # görev listesi
				t.colored_polygon(PackedVector2Array([c + Vector2(-10, -13), c + Vector2(10, -13), c + Vector2(10, 13), c + Vector2(-10, 13)]), Color(0.98, 0.9, 0.74))
				for i in 3:
					var y := -6.0 + i * 7.0
					if i < 2:
						t.polyline(PackedVector2Array([c + Vector2(-7, y), c + Vector2(-5, y + 2.5), c + Vector2(-1.5, y - 2.5)]), Color(0.25, 0.6, 0.25), 2.0, true)
					else:
						t.circle(c + Vector2(-4.5, y), 2.0, Color(0.6, 0.45, 0.35))
					t.line(c + Vector2(1, y), c + Vector2(7, y), Color(0.45, 0.32, 0.25), 2.0)
			"bag":   # kese + kor parası
				t.arc(c + Vector2(0, -6), 5.0, PI, TAU, 10, ink, 2.4, true)
				t.colored_polygon(PackedVector2Array([c + Vector2(-11, -5), c + Vector2(11, -5), c + Vector2(13, 12), c + Vector2(-13, 12)]), Color(0.86, 0.5, 0.24))
				t.colored_polygon(PackedVector2Array([c + Vector2(-11, -5), c + Vector2(11, -5), c + Vector2(11.5, -1), c + Vector2(-11.5, -1)]), Color(1.0, 0.7, 0.4))
				t.circle(c + Vector2(0, 5), 4.6, gold)
				t.circle(c + Vector2(0, 5), 2.2, Color(0.75, 0.45, 0.1))
			"dots":
				for i in 3:
					t.circle(c + Vector2(-8 + i * 8, 0), 3.0, ink)
			"globe":
				t.circle(c, 11.5, Color(0.42, 0.68, 0.95))
				t.arc(c, 11.5, 0.0, TAU, 24, Color(0.85, 0.95, 1.0), 1.6, true)
				t.line(c + Vector2(-11, 0), c + Vector2(11, 0), Color(0.85, 0.95, 1.0, 0.8), 1.4, true)
				for k in [-1.0, 1.0]:
					var e := PackedVector2Array()
					for j in 9:
						var a := -PI * 0.5 + PI * j / 8.0
						e.append(c + Vector2(cos(a) * 5.0 * k, sin(a) * 11.0))
					t.polyline(e, Color(0.85, 0.95, 1.0, 0.8), 1.4, true)
			"chest":
				t.colored_polygon(PackedVector2Array([c + Vector2(-12, -2), c + Vector2(12, -2), c + Vector2(12, 11), c + Vector2(-12, 11)]), Color(0.62, 0.34, 0.15))
				t.colored_polygon(PackedVector2Array([c + Vector2(-12, -2), c + Vector2(-10, -9), c + Vector2(10, -9), c + Vector2(12, -2)]), Color(0.75, 0.43, 0.2))
				t.line(c + Vector2(-12, -2), c + Vector2(12, -2), dark, 1.6)
				t.colored_polygon(PackedVector2Array([c + Vector2(-3, -4), c + Vector2(3, -4), c + Vector2(3, 3), c + Vector2(-3, 3)]), gold)
				t.line(c + Vector2(-7, -9), c + Vector2(-7, 11), Color(gold, 0.6), 2.0)
				t.line(c + Vector2(7, -9), c + Vector2(7, 11), Color(gold, 0.6), 2.0)
		t.flush(self)


## Bölümler haritası: 7 dünya x 7 bölüm. 2.05: her dünya kendi renginde bir kart (simge + geçişli zemin),
## bölümler ince bir yolla bağlı yuvarlak madalyonlar; 7. (bekçi) daha büyük, kırmızı taçlı.
const StarIcons := preload("res://scripts/star_row.gd")
## Dünya kartı vurgu renkleri: orman yeşili, bozkır kehribarı, çöl altını, bataklık camgöbeği, kar buz mavisi,
## harabe kızıl taş, Güneş Ocağı turuncusu
const WORLD_ACCENT := [Color(0.42, 0.78, 0.42), Color(0.95, 0.66, 0.3), Color(1.0, 0.82, 0.36), Color(0.32, 0.8, 0.7),
	Color(0.62, 0.82, 1.0), Color(0.88, 0.42, 0.34), Color(1.0, 0.5, 0.16)]
const MEDAL_W := 78.0
const BOSS_W := 88.0
const MEDAL_H := 106.0
const MEDAL_CY := 40.0


func _build_levels() -> void:
	_head.add_child(_label(tr("Bölümler"), 48, INK, true))
	_head.add_child(_label(tr("Yıldız: %d / %d") % [progress.level_total_stars(), LevelsRef.COUNT * 3], 26, EMBER, true))
	var info := _label(tr("Her bölümde 3 yıldız var: sona ulaş, 3 güneş parçasını topla, hasar alma."), 22, Color(INK, 0.72))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head.add_child(info)
	var next_row: Control = null
	for w in 7:
		var acc: Color = WORLD_ACCENT[w]
		var th: Dictionary = BackdropScript.THEMES[w]
		var w_open := progress.level_unlocked(w * LevelsRef.PER_WORLD)
		var row := PanelContainer.new()
		var cs := ember_style(Color(th["sky_mid"]).lerp(Color(0.04, 0.03, 0.03), 0.55), Color(acc, 0.42 if w_open else 0.16), 60, Color(0, 0, 0, 0.4), 8, 4.0, 22)
		cs.bg_color.a = 0.97
		cs.content_margin_left = 16
		cs.content_margin_right = 16
		cs.content_margin_top = 12
		cs.content_margin_bottom = 8
		row.add_theme_stylebox_override("panel", cs)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		row.add_child(v)
		var hh := HBoxContainer.new()
		hh.add_theme_constant_override("separation", 12)
		v.add_child(hh)
		var em := WorldEmblem.new()
		em.w = w
		em.accent = acc
		em.locked = not w_open
		em.custom_minimum_size = Vector2(52, 52)
		hh.add_child(em)
		var ws := 0
		for i in LevelsRef.PER_WORLD:
			ws += ProgressScript.star_bits(int(progress.level_stars[w * LevelsRef.PER_WORLD + i]))
		var name_l := _label("%d. %s" % [w + 1, tr(str(th["name"]))], 28, acc.lerp(INK, 0.55) if w_open else Color(INK, 0.6), true, HORIZONTAL_ALIGNMENT_LEFT)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_l.size_flags_vertical = Control.SIZE_FILL
		name_l.clip_text = true
		hh.add_child(name_l)
		if w_open:
			var st := _label(tr("Yıldız: %d / %d") % [ws, LevelsRef.PER_WORLD * 3], 22, Color(1.0, 0.84, 0.45) if ws == LevelsRef.PER_WORLD * 3 else Color(INK, 0.8), true, HORIZONTAL_ALIGNMENT_RIGHT)
			st.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			st.size_flags_vertical = Control.SIZE_FILL
			hh.add_child(st)
		else:
			var lk := Padlock.new()
			lk.big = true
			lk.custom_minimum_size = Vector2(44, 52)
			hh.add_child(lk)
		var grid := PathRow.new()
		grid.accent = acc
		grid.alignment = BoxContainer.ALIGNMENT_CENTER
		grid.add_theme_constant_override("separation", 4)
		v.add_child(grid)
		for i in LevelsRef.PER_WORLD:
			var g := w * LevelsRef.PER_WORLD + i
			var open := progress.level_unlocked(g)
			var stars := ProgressScript.star_bits(int(progress.level_stars[g]))
			var boss := i == LevelsRef.PER_WORLD - 1
			var b := _btn("%d-%d" % [w + 1, i + 1], func() -> void:
				close()
				level_pressed.emit(g), Vector2(BOSS_W if boss else MEDAL_W, MEDAL_H))
			b.add_theme_font_size_override("font_size", 22 if boss else 20)
			b.add_theme_constant_override("outline_size", 5)
			var es := StyleBoxEmpty.new()
			es.content_margin_bottom = (MEDAL_H - MEDAL_CY * 2.0)
			for stn in ["normal", "hover", "pressed", "disabled"]:
				b.add_theme_stylebox_override(stn, es)
			b.clip_text = true
			b.disabled = not open
			var md := Medal.new()
			md.accent = acc
			md.boss = boss
			md.open = open
			md.done = stars > 0
			md.r = 36.0 if boss else 30.0
			b.add_child(md)
			if boss:
				b.add_theme_color_override("font_color", Color(1.0, 0.62, 0.52))
				b.add_theme_color_override("font_hover_color", Color(1.0, 0.62, 0.52))
			# Madalyonun altında yıldızlar (açık bölümlerde) ya da küçük asma kilit
			if open:
				var sr: Control = StarIcons.new()
				sr.n = stars
				sr.star_r = 7.5
				sr.gap = 20.0
				sr.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
				sr.offset_top = -26.0
				sr.offset_bottom = -2.0
				b.add_child(sr)
			else:
				b.add_child(Padlock.new())
			if g == progress.level_next() and open:
				b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
				var ng := NextGlow.new()
				ng.r = md.r
				b.add_child(ng)
				next_row = row
			grid.add_child(b)
		if not w_open:
			row.modulate = Color(1, 1, 1, 0.72)
		_box.add_child(row)
	# Sıradaki bölümün dünyası görünsün: düzen oturunca kaydır
	if next_row != null:
		_scroll_to_row(next_row)


func _scroll_to_row(target: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(target) or _open != "levels" or _scroll == null:
		return
	_scroll.scroll_vertical = int(maxf(0.0, target.position.y - 12.0))


## Sıradaki bölüm: madalyonun çevresinde yavaşça nabız atan köz halkası
class NextGlow extends Control:
	const Tris := preload("res://scripts/tris2d.gd")
	var r := 30.0
	var _t := 0.0
	var _tr := Tris.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var k := 0.5 + 0.5 * sin(_t * 3.2)
		var c := Vector2(size.x * 0.5, 40.0)
		for j in 3:
			_tr.arc(c, r + 3.0 + j * 2.5 + k * 2.0, 0.0, TAU, 40, Color(1.0, 0.5, 0.15, (0.32 - j * 0.09) * (0.5 + 0.5 * k)), 3.0, true)
		_tr.arc(c, r + 1.5, 0.0, TAU, 40, Color(1.0, 0.72 + 0.15 * k, 0.32, 0.65 + 0.35 * k), 2.5, true)
		_tr.flush(self)


## Bölüm madalyonu: düğmenin arkasında (show_behind_parent) çizilir, yazı üstünde kalır
class Medal extends Control:
	const Tris := preload("res://scripts/tris2d.gd")
	var accent := Color.WHITE
	var boss := false
	var open := true
	var done := false
	var r := 30.0
	var _tr := Tris.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_behind_parent = true
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var b := get_parent() as Button
		if b != null:
			b.button_down.connect(queue_redraw)
			b.button_up.connect(queue_redraw)

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 40.0)
		var b := get_parent() as Button
		var down := b != null and b.is_pressed()
		var t := _tr
		var ring := accent if done else accent.lerp(Color(1.0, 0.9, 0.78), 0.3)
		var body_d := accent.darkened(0.78)
		var body_l := accent.darkened(0.5)
		if boss:
			ring = Color(0.95, 0.3, 0.22) if open else Color(0.5, 0.25, 0.22)
			body_d = Color(0.22, 0.04, 0.03)
			body_l = Color(0.5, 0.1, 0.07)
		if not open:
			ring = Color(ring.lerp(Color(0.5, 0.5, 0.52), 0.75), 0.55)
			body_d = Color(0.08, 0.08, 0.09)
			body_l = Color(0.16, 0.16, 0.17)
		if down:
			body_l = body_l.lightened(0.25)
		t.circle(c + Vector2(0, 3), r + 2.0, Color(0, 0, 0, 0.4))
		t.circle(c, r, ring)
		t.circle(c, r - 3.0, body_d)
		t.circle(c + Vector2(0, -r * 0.16), r - 6.0, body_l)
		t.circle(c + Vector2(0, -r * 0.05), r - 8.5, body_l.lerp(body_d, 0.35))
		t.ellipse(c + Vector2(-r * 0.32, -r * 0.48), r * 0.32, r * 0.14, Color(1, 1, 1, 0.13 if open else 0.05), 12)
		if boss:
			# Taç: madalyonun üst kenarında kırmızı-altın üç diş
			var cy := c.y - r + 1.0
			var col := Color(1.0, 0.42, 0.28) if open else Color(0.55, 0.32, 0.3)
			var crown := PackedVector2Array([Vector2(c.x - 13, cy + 5), Vector2(c.x - 15, cy - 8), Vector2(c.x - 7, cy - 2),
				Vector2(c.x, cy - 11), Vector2(c.x + 7, cy - 2), Vector2(c.x + 15, cy - 8), Vector2(c.x + 13, cy + 5)])
			t.colored_polygon(crown, Color(0.2, 0.04, 0.02))
			var inner := PackedVector2Array()
			for p in crown:
				inner.append(c.lerp(p, 1.0) + (Vector2(c.x, cy) - p) * 0.18)
			t.colored_polygon(inner, col)
			t.circle(Vector2(c.x, cy - 8.0), 2.0, Color(1.0, 0.85, 0.45))
		t.flush(self)


## Kilitli bölüm: yazının altında çizilmiş küçük asma kilit (big: kilitli dünya kartının başlığında)
class Padlock extends Control:
	var big := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if big:
			return
		set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		offset_left = 0.0
		offset_right = 0.0
		offset_top = -26.0
		offset_bottom = -2.0

	func _draw() -> void:
		var k := 1.6 if big else 1.0
		var c := Vector2(size.x * 0.5, size.y * 0.5 + 3.0 * k)
		var col := Color(1.0, 0.9, 0.78, 0.5)
		draw_arc(c + Vector2(0, -6) * k, 5.5 * k, PI, TAU, 14, col, 2.2 * k, true)
		draw_line(c + Vector2(-5.5, -6) * k, c + Vector2(-5.5, -2) * k, col, 2.2 * k, true)
		draw_line(c + Vector2(5.5, -6) * k, c + Vector2(5.5, -2) * k, col, 2.2 * k, true)
		var body := Rect2(c + Vector2(-8, -2) * k, Vector2(16, 12) * k)
		draw_rect(body, col)
		draw_circle(c + Vector2(0, 3) * k, 1.8 * k, Color(0.1, 0.06, 0.05, 0.8))


## Dünya kartındaki madalyonları bağlayan ince yol (kapsayıcı kendisi çizmez: çizgi düğmelerin arkasında kalır)
class PathRow extends HBoxContainer:
	var accent := Color.WHITE

	func _ready() -> void:
		sort_children.connect(queue_redraw)

	func _draw() -> void:
		var pts := PackedVector2Array()
		var lit := 0
		for ch in get_children():
			var b := ch as Button
			if b == null:
				continue
			pts.append(Vector2(b.position.x + b.size.x * 0.5, b.position.y + 40.0))
			if not b.disabled:
				lit = pts.size()
		if pts.size() < 2:
			return
		draw_line(pts[0], pts[pts.size() - 1], Color(0, 0, 0, 0.35), 7.0)
		draw_line(pts[0], pts[pts.size() - 1], Color(accent, 0.18), 3.0)
		if lit >= 2:
			draw_line(pts[0], pts[lit - 1], Color(accent, 0.7), 3.0)


## Dünya simgesi: kendi renginde yuvarlak rozet içinde kodla çizilmiş küçük resim
class WorldEmblem extends Control:
	const Tris := preload("res://scripts/tris2d.gd")
	var w := 0
	var accent := Color.WHITE
	var locked := false
	var _tr := Tris.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var R := 25.0
		var t := _tr
		var a := accent if not locked else accent.lerp(Color(0.5, 0.5, 0.5), 0.7)
		var bg := a.darkened(0.8)
		var fg := a.lerp(Color(1, 1, 1), 0.15)
		var dk := a.darkened(0.45)
		t.circle(c + Vector2(0, 2), R + 1.5, Color(0, 0, 0, 0.4))
		t.circle(c, R, a.darkened(0.25))
		t.circle(c, R - 2.5, bg)
		t.circle(c + Vector2(0, -5), R - 7.0, bg.lerp(a, 0.12))
		match w:
			0:   # çam
				t.line(c + Vector2(0, 8), c + Vector2(0, 16), dk.lightened(0.2), 3.5)
				for j in 3:
					var y := 10.0 - j * 7.0
					var hw := 12.0 - j * 3.0
					t.colored_polygon(PackedVector2Array([c + Vector2(-hw, y), c + Vector2(0, y - 12.0), c + Vector2(hw, y)]), fg.darkened(j * 0.08))
			1:   # otlu tepe + güneş
				t.circle(c + Vector2(8, -8), 5.0, Color(1.0, 0.85, 0.5))
				_clip(t, c, R - 2.5, _oval(c + Vector2(-3, 16), 22.0, 13.0), fg)
				for j in 4:
					var x := -12.0 + j * 7.0
					t.line(c + Vector2(x, 6 - absf(x) * 0.15), c + Vector2(x + 2.0, 0 - absf(x) * 0.15), fg.lightened(0.25), 1.8, true)
			2:   # kum tepesi + güneş
				t.circle(c + Vector2(4, -6), 8.0, Color(1.0, 0.9, 0.55))
				_clip(t, c, R - 2.5, _oval(c + Vector2(-8, 15), 19.0, 10.0), fg.darkened(0.15))
				_clip(t, c, R - 2.5, _oval(c + Vector2(9, 18), 17.0, 9.0), fg)
			3:   # sazlık
				t.line(c + Vector2(-16, 12), c + Vector2(16, 12), Color(fg, 0.6), 2.0)
				for j in 3:
					var x := -7.0 + j * 7.0
					var h := 18.0 - absf(x) * 0.6
					t.line(c + Vector2(x, 12), c + Vector2(x + 1.0, 12 - h), fg, 2.0, true)
					t.ellipse(c + Vector2(x + 1.0, 12 - h + 4.0), 2.6, 5.0, dk.lightened(0.1).lerp(Color(0.5, 0.32, 0.2), 0.6), 10)
			4:   # karlı dağ
				t.colored_polygon(PackedVector2Array([c + Vector2(-17, 13), c + Vector2(-2, -12), c + Vector2(13, 13)]), fg.darkened(0.3))
				t.colored_polygon(PackedVector2Array([c + Vector2(-8, -2), c + Vector2(-2, -12), c + Vector2(4, -2), c + Vector2(0, 0), c + Vector2(-4, -3)]), Color(0.95, 0.98, 1.0))
				t.colored_polygon(PackedVector2Array([c + Vector2(2, 13), c + Vector2(10, 1), c + Vector2(18, 13)]), fg.darkened(0.15))
			5:   # kırık sütun
				t.colored_polygon(PackedVector2Array([c + Vector2(-10, 14), c + Vector2(10, 14), c + Vector2(10, 10), c + Vector2(-10, 10)]), fg)
				t.colored_polygon(PackedVector2Array([c + Vector2(-7, 10), c + Vector2(7, 10), c + Vector2(7, -6), c + Vector2(3, -10), c + Vector2(0, -6), c + Vector2(-4, -12), c + Vector2(-7, -9)]), fg.darkened(0.12))
				t.line(c + Vector2(-2.5, 9), c + Vector2(-2.5, -7), dk, 1.5)
				t.line(c + Vector2(2.5, 9), c + Vector2(2.5, -6), dk, 1.5)
				t.colored_polygon(PackedVector2Array([c + Vector2(10, 14), c + Vector2(16, 14), c + Vector2(14, 10)]), fg.darkened(0.25))
			_:   # alev
				_flame(t, c + Vector2(0, 4), 13.0, Color(1.0, 0.45, 0.12) if not locked else fg)
				_flame(t, c + Vector2(0, 7), 8.0, Color(1.0, 0.82, 0.4) if not locked else fg.lightened(0.2))
		t.flush(self)

	static func _oval(o: Vector2, rx: float, ry: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		for j in 20:
			var u := TAU * j / 20.0
			p.append(o + Vector2(cos(u) * rx, sin(u) * ry))
		return p

	## Şekli rozetin iç dairesiyle kırpar (taşmasın)
	static func _clip(t, c: Vector2, r: float, poly: PackedVector2Array, col: Color) -> void:
		for q in Geometry2D.intersect_polygons(poly, _oval(c, r, r)):
			t.colored_polygon(q, col)

	static func _flame(t, base: Vector2, h: float, col: Color) -> void:
		# damla biçimi: alt yarım daire + sivri tepe (dışbükey, kendini kesmez)
		var p := PackedVector2Array()
		var rr := h * 0.55
		p.append(base + Vector2(0, -h * 1.25))
		for j in 13:
			var u := -PI * 0.1 + (PI * 1.2) * j / 12.0
			p.append(base + Vector2(cos(u) * rr, sin(u) * rr))
		t.colored_polygon(p, col)
