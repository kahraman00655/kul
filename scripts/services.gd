extends CanvasLayer
## Reklam ve satın alma katmanı.
##
## Reklamlar: Android'de gerçek AdMob (scripts/admob_bridge.gd). Masaüstü test modunda
## 3 saniyelik sahte ekran. Satın alma hâlâ TEST MODUNDA: ödeme almadan ürünü verir;
## Google Play Billing bağlanana kadar release derlemede satın alma gösterilmez.

signal ad_finished(placement: String, rewarded: bool)
signal purchase_finished(product_id: String, ok: bool)
## 2.13: Firebase Analytics yalnızca onay varsa (ya da gerekmiyorsa) veri toplar
signal analytics_consent(granted: bool)

var test_mode := OS.is_debug_build() or OS.has_feature("testmode")
## Android'de gerçek AdMob (test derlemesinde Google'ın test reklamları)
var ads_real := OS.get_name() == "Android"
var _admob: Node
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
	if ads_real:
		_admob = load("res://scripts/admob_bridge.gd").new()
		_admob.finished.connect(_on_admob_finished)
		_admob.consent_known.connect(_on_consent_known)
		add_child(_admob)
	else:
		analytics_consent.emit.call_deferred(true)


func _on_consent_known(granted: bool) -> void:
	analytics_consent.emit(granted)


var _pending_placement := ""


## Hata raporu için reklam durumu
func ad_diag() -> String:
	if _admob != null:
		return _admob.diag_text()
	return "Reklam: test modu" if test_mode else "Reklam: kapalı"


## Reklam özelliği açık mı (gerçek AdMob ya da masaüstü test modu)
func ads_on() -> bool:
	return ads_real or test_mode


## Bu yerleşim için reklam şu an gösterilebilir mi
func ad_ready(placement: String) -> bool:
	if ads_real:
		return _admob != null and _admob.is_ready(admob_unit_for(placement))
	return test_mode


## AdMob'da yalnız iki ödüllü birim var: "revive" kendi birimini, diğer her ödüllü yerleşim
## ("kor", "world", "heart", "double", "dchest"...) "kor" birimini kullanır
static func admob_unit_for(placement: String) -> String:
	if placement == "revive" or placement == "inter":
		return placement
	return "kor"


## AdMob'dan dönen birim adını asıl istenen yerleşime çevirir
static func restore_placement(admob_placement: String, pending: String) -> String:
	if admob_placement == "kor" and pending != "" and admob_unit_for(pending) == "kor":
		return pending
	return admob_placement


func privacy_options_required() -> bool:
	return _admob != null and _admob.privacy_options_required()


## Onay formu (UMP) açılabilir mi: main ilk tur/bölüm bitip menüye dönülünce izin verir.
## Masaüstünde yalnızca bayrak tutulur (test için)
var consent_form_allowed := false


func allow_consent_form() -> void:
	if consent_form_allowed:
		return
	consent_form_allowed = true
	if _admob:
		_admob.allow_form()


func show_privacy_options() -> void:
	if _admob:
		_admob.show_privacy_options()


func _on_admob_finished(placement: String, rewarded: bool) -> void:
	_busy = false
	# "revive" dışındaki ödüllü yerleşimler AdMob'da "kor" birimini kullanır; asıl isteği geri ver
	placement = restore_placement(placement, _pending_placement)
	_pending_placement = ""
	ad_finished.emit(placement, rewarded)


func _toast(text: String) -> void:
	_overlay.visible = true
	_label.text = text
	await get_tree().create_timer(1.3).timeout
	if not _busy:
		_overlay.visible = false


func is_busy() -> bool:
	return _busy


## placement: "revive" (sönünce devam), "kor" (mağazada +Kor), "world", "heart", "double" (bölüm sonu 2x),
## "dchest" (günlük sandık 2 kat). ad_finished aynı adla döner; ödül yalnız rewarded == true iken verilir
func show_rewarded_ad(placement: String) -> void:
	if _busy:
		# 2.13: başka bir reklam açıkken istenirse cevapsız kalmasın (ekran takılmasın)
		if placement != _pending_placement:
			ad_finished.emit.call_deferred(placement, false)
		return
	_pending_placement = placement
	if ads_real:
		if _admob.show_rewarded(admob_unit_for(placement)):
			_busy = true
		else:
			_toast(tr("Reklam henüz hazır değil, biraz sonra dene"))
			ad_finished.emit(placement, false)
		return
	if not test_mode:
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
	if ads_real:
		if _admob.show_inter():
			_busy = true
		else:
			ad_finished.emit("inter", false)
		return
	if not test_mode:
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
