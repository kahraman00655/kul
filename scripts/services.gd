extends CanvasLayer
## Reklam ve satın alma katmanı.
##
## Şu an TEST MODUNDA: ödüllü reklam 3 saniyelik sahte bir ekran gösterir, satın alma
## ödeme almadan ürünü verir. Yayından önce bu dosyadaki iki "GERÇEK" noktası
## Google Play Billing ve AdMob eklentilerine bağlanacak (bkz. docs/yayin.md).
## Test modu yalnızca debug derlemelerde çalışır; release derlemede hiçbir şey vermez.

signal ad_finished(placement: String, rewarded: bool)
signal purchase_finished(product_id: String, ok: bool)

var test_mode := OS.is_debug_build() or OS.has_feature("testmode")
var _overlay: ColorRect
var _label: Label
var _busy := false


func _ready() -> void:
	layer = 20
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.92)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 34)
	_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.78))
	_overlay.add_child(_label)


func is_busy() -> bool:
	return _busy


## placement: "revive" (sönünce devam) veya "kor" (mağazada +Kor)
func show_rewarded_ad(placement: String) -> void:
	if _busy:
		return
	if not test_mode:
		# GERÇEK: AdMob ödüllü reklamı burada yüklenip gösterilecek.
		ad_finished.emit(placement, false)
		return
	_busy = true
	_overlay.visible = true
	for i in range(3, 0, -1):
		_label.text = tr("Reklam (test modu)\n\n%d") % i
		await get_tree().create_timer(1.0).timeout
	_overlay.visible = false
	_busy = false
	ad_finished.emit(placement, true)


## Ara reklam (zorunlu, kısa). Gösterilip gösterilmeyeceğine progress.should_show_interstitial karar verir.
func show_interstitial() -> void:
	if _busy:
		return
	if not test_mode:
		# GERÇEK: AdMob geçiş reklamı burada gösterilecek.
		ad_finished.emit("inter", false)
		return
	_busy = true
	_overlay.visible = true
	for i in range(2, 0, -1):
		_label.text = tr("Ara reklam (test modu)\n\n%d") % i
		await get_tree().create_timer(1.0).timeout
	_overlay.visible = false
	_busy = false
	ad_finished.emit("inter", true)


func purchase(product_id: String) -> void:
	if _busy:
		return
	if not test_mode:
		# GERÇEK: Google Play Billing ile satın alma akışı burada başlatılacak,
		# onaylanınca purchase_finished(product_id, true) verilecek.
		purchase_finished.emit(product_id, false)
		return
	_busy = true
	_overlay.visible = true
	_label.text = tr("Satın alma (test modu)\n\nÖdeme alınmadı, ürün verildi.")
	await get_tree().create_timer(1.2).timeout
	_overlay.visible = false
	_busy = false
	purchase_finished.emit(product_id, true)
