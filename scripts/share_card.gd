extends Control
## Paylaşılabilir rekor kartı: sunucusuz. Kart oyun içinde çizilir, PNG olarak kaydedilir.
## Paylaşma: Android'de bir paylaşım eklentisi (singleton) varsa sistem paylaşım menüsü açılır.
## Eklenti yoksa kart cihazda kalır ve paylaşım metni panoya kopyalanır (dürüst geri dönüş).

const FireScript := preload("res://scripts/fire.gd")
const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const CARD := Vector2i(720, 900)
const SAVE_DIR := "user://share"
## Bilinen Android paylaşım eklentilerinin singleton adları ve çağrıları
const SHARE_SINGLETONS := ["AndroidShare", "GodotAndroidShare", "Share"]

var view := Vector2(720, 1280)
var last_path := ""
var last_text := ""
var _preview: TextureRect
var _status: Label


## Kart verisi: meters, best_m, skin, world (Türkçe ad, tr() ile çevrilir)
func open(data: Dictionary, theme_res: Theme) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = view
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.02, 0.92)
	bg.size = view
	add_child(bg)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	var w := minf(view.x - 80.0, 560.0)
	box.size = Vector2(w, 0)
	box.position = Vector2((view.x - w) * 0.5, view.y * 0.08)
	add_child(box)
	_preview = TextureRect.new()
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.custom_minimum_size = Vector2(w, w * float(CARD.y) / float(CARD.x))
	box.add_child(_preview)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 22)
	_status.add_theme_color_override("font_color", Color(1.0, 0.9, 0.78, 0.75))
	box.add_child(_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for spec: Array in [[tr("Paylaş"), share], [tr("Kapat"), close]]:
		var b := Button.new()
		b.theme = theme_res
		b.text = spec[0]
		b.custom_minimum_size = Vector2(0, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(spec[1])
		row.add_child(b)
	last_text = tr("ASHBOUND'da %d metreye ulaştım. Sen geçebilir misin?") % int(data.get("meters", 0))
	var img := await render(data)
	if img == null:
		_status.text = tr("Kart oluşturulamadı")
		return
	_preview.texture = ImageTexture.create_from_image(img)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	last_path = SAVE_DIR + "/ashbound_rekor.png"
	img.save_png(last_path)


func close() -> void:
	queue_free()


## Paylaş: eklenti varsa sistem menüsü; yoksa metni panoya kopyala ve kartın kaydedildiğini söyle
func share() -> void:
	if last_path == "":
		return
	var abs_path := ProjectSettings.globalize_path(last_path)
	for n: String in SHARE_SINGLETONS:
		if Engine.has_singleton(n):
			var s := Engine.get_singleton(n)
			if s.has_method("shareImage"):
				s.shareImage(abs_path, "ASHBOUND", last_text, last_text)
				_status.text = tr("Paylaşım menüsü açıldı")
				return
			if s.has_method("share_image"):
				s.share_image(abs_path, "ASHBOUND", last_text, last_text)
				_status.text = tr("Paylaşım menüsü açıldı")
				return
	# 2.13: Android'in kendi paylaşım menüsü (metin + mağaza bağlantısı); kart galeriye kaydedilmiş kalır
	if preload("res://scripts/share_text.gd").share(preload("res://scripts/share_text.gd").with_link(last_text)):
		_status.text = tr("Paylaşım menüsü açıldı")
		return
	DisplayServer.clipboard_set(last_text)
	_status.text = tr("Bu sürümde paylaşım menüsü yok. Metin panoya kopyalandı, kart kaydedildi.")


## Kartı ekran dışı bir SubViewport'ta çiz ve görüntü olarak döndür
func render(data: Dictionary) -> Image:
	var vp := SubViewport.new()
	vp.size = CARD
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var art := CardArt.new()
	art.data = data
	art.size = Vector2(CARD)
	vp.add_child(art)
	var fire := FireScript.new()
	vp.add_child(fire)
	fire.set_skin(int(data.get("skin", 0)))
	fire.level = int(data.get("level", 1))
	fire.position = Vector2(CARD.x * 0.5, CARD.y * 0.45)
	fire.scale = Vector2.ONE * 2.4
	fire.heat = 1.0
	var labels := [
		["ASHBOUND", 72, Color(1.0, 0.92, 0.8), 70.0],
		[tr("Son kıvılcım sensin. Sakın sönme!"), 26, Color(1.0, 0.9, 0.78, 0.75), 160.0],
		["%d m" % int(data.get("meters", 0)), 120, Color(1.0, 0.78, 0.42), 590.0],
		[tr("En iyi: %d m") % int(data.get("best_m", 0)) + "  ·  " + tr(str(data.get("world", ""))), 30, Color(1.0, 0.9, 0.78, 0.9), 755.0],
		[tr("Sen geçebilir misin?"), 28, Color(1.0, 0.7, 0.4), 815.0],
	]
	for spec: Array in labels:
		var l := Label.new()
		l.text = spec[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", FontBold)
		l.add_theme_font_size_override("font_size", spec[1])
		l.add_theme_color_override("font_color", spec[2])
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02))
		l.add_theme_constant_override("outline_size", 10)
		l.size = Vector2(CARD.x, 0)
		l.position = Vector2(0, spec[3])
		vp.add_child(l)
	# Alevin parçacıkları ve çizimi otursun diye birkaç kare bekle
	for i in 12:
		await get_tree().process_frame
	var img: Image = null
	if DisplayServer.get_name() != "headless":
		img = vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	return img


## Kartın arka planı: biyomun gökyüzü renkleri, siluet tepeler, yıldızlar, sıcak ışık
class CardArt extends Control:
	const BackdropScript := preload("res://scripts/backdrop.gd")
	var data := {}

	func _draw() -> void:
		var th: Dictionary = BackdropScript.THEMES[0]
		for t: Dictionary in BackdropScript.THEMES:
			if t["name"] == str(data.get("world", "")):
				th = t
		var top: Color = th["sky_top"]
		var bot: Color = th["sky_bot"]
		var n := 40
		for i in n:
			var k := float(i) / float(n)
			draw_rect(Rect2(0, size.y * k, size.x, size.y / n + 1.0), top.lerp(bot, k))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 70:
			draw_circle(Vector2(rng.randf() * size.x, rng.randf() * size.y * 0.5), rng.randf_range(0.8, 2.2), Color(1, 1, 1, rng.randf_range(0.2, 0.7)))
		# Sıcak ışık
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		for i in 8:
			draw_circle(c, 340.0 - i * 38.0, Color(1.0, 0.5, 0.2, 0.035))
		# Siluet katmanları
		var layers: Array = th["layers"]
		for li in layers.size():
			var col: Color = layers[li]
			var base := size.y * (0.66 + li * 0.08)
			var pts := PackedVector2Array([Vector2(0, size.y)])
			for x in range(0, int(size.x) + 40, 40):
				pts.append(Vector2(x, base - absf(sin(x * 0.011 + li * 1.7)) * (70.0 - li * 15.0) - rng.randf() * 18.0))
			pts.append(Vector2(size.x, size.y))
			draw_colored_polygon(pts, col)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.65, 0.35, 0.5), false, 6.0)
