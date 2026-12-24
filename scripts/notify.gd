extends Node
## Yerel hatırlatma bildirimi (Android, "Notification Scheduler" eklentisi v6.0, MIT).
##
## Kurallar:
##  - Günde en fazla BİR hatırlatma: sabit kimlik, her zamanlamada önceki iptal edilir.
##    Uygulama arka plana gidince/kapanınca ~22 saat sonrası kurulur (gece 21:00-10:00 arası
##    düşerse 19:00'a ya da 10:00'a kaydırılır, en az ~17 sa). Oyuncu geri gelince bekleyen silinir.
##  - Yalnızca 2. bölüm bitirildikten sonra. İzin (Android 13+) ilk açılışta SORULMAZ:
##    3. bölüm bitince, haritaya dönüşte kısa bir açıklamayla bir kez sorulur. "Şimdi değil"
##    ya da sistem reddi saygıyla karşılanır (bir daha kendiliğinden sorulmaz, Ayarlar'dan açılabilir).
##  - Tam zamanlı alarm ya da pil iyileştirme izni İSTENMEZ (manifestten de çıkarılır).
##  - Masaüstünde / testte / eklenti yoksa hiçbir şey yapmaz (Engine.has_singleton).
## Eklentinin GDScript sınıflarına bağlı değildir: tekil nesneye ham sözlüklerle konuşur
## (eklenti dosyaları yalnızca CI derlemesinde projeye indirilir).

signal state_changed

const SINGLETON := "NotificationSchedulerPlugin"
const NOTIF_ID := 1907
const CHANNEL_ID := "ashbound_reminder"
const ICON := "ic_ashbound_notification"   # android: assets/NotificationSchedulerPlugin/android/drawable
const DELAY_SEC := 22 * 3600
const QUIET_FROM_H := 21    # bu saatten sonra düşerse 19:00'a çekilir
const QUIET_TO_H := 10      # bu saatten önce düşerse 10:00'a itilir
const EVENING_H := 19
## progress.notif_ask: 0 sorulmadı, 1 "Şimdi değil", 2 istendi/izinli, 3 sistem reddetti
enum Ask { NONE = 0, LATER = 1, ASKED = 2, DENIED = 3 }

var progress   # ProgressScript (main.gd verir)
## Testte sahte eklenti nesnesi verilebilir; boşsa _ready'de gerçek tekil nesne aranır
var plugin: Object = null
## Test için: sabit "şimdi" (unix sn) ve saat dilimi farkı (dk). -1 / null = sistem
var now_override := -1
var bias_override = null
var _ready_done := false
var _ask_box: Control = null


func _ready() -> void:
	setup()


## Eklentiyi bulur, başlatır, kanalı kurar. Tekrar çağrılması zararsızdır.
func setup() -> void:
	if _ready_done:
		return
	if plugin == null and Engine.has_singleton(SINGLETON):
		# Bildirim kanalları Android 8 (API 26) ile geldi; eklenti 7.x'te kanal API'sini çağırıp çöker: kapalı kalsın
		if OS.get_name() == "Android" and _android_sdk() > 0 and _android_sdk() < 26:
			return
		plugin = Engine.get_singleton(SINGLETON)
	if plugin == null:
		return
	_ready_done = true
	plugin.connect("post_notifications_permission_granted", _on_granted)
	plugin.connect("post_notifications_permission_denied", _on_denied)
	plugin.initialize()
	plugin.create_notification_channel({
		"channel_id": CHANNEL_ID,
		"channel_name": tr("Hatırlatmalar"),
		"channel_description": tr("Günde en fazla bir hatırlatma"),
		"channel_importance": 3,
		"badge_enabled": false,
	})


## OS.get_version() Android'de "SDK.artımlı" biçiminde (ör. "34.11234"); okunamazsa 0
static func _android_sdk() -> int:
	var head := OS.get_version().get_slice(".", 0)
	return head.to_int() if head.is_valid_int() else 0


func available() -> bool:
	return plugin != null and _ready_done


func has_permission() -> bool:
	return available() and bool(plugin.has_post_notifications_permission())


## 2. bölüm (g=1) bitirildi mi
func eligible() -> bool:
	return progress != null and progress.level_stars.size() > 1 and int(progress.level_stars[1]) > 0


func enabled() -> bool:
	return progress != null and bool(progress.settings.get("notify", true))


func can_schedule() -> bool:
	return available() and eligible() and enabled() and has_permission()


## Ayarlar düğmesinde görünen durum
func is_on() -> bool:
	return enabled() and has_permission()


## İzin açıklaması şimdi gösterilmeli mi (3. bölüm bitmiş, daha önce sorulmamış)
func should_ask() -> bool:
	if not available() or progress == null or int(progress.notif_ask) != Ask.NONE:
		return false
	if progress.level_stars.size() <= 2 or int(progress.level_stars[2]) <= 0:
		return false
	if has_permission():
		# Android 12 ve öncesi (ya da zaten izinli): sormaya gerek yok
		progress.notif_ask = Ask.ASKED
		progress.save()
		return false
	return true


# ---------------------------------------------------------------- zamanlama

func _now() -> int:
	return now_override if now_override >= 0 else int(Time.get_unix_time_from_system())


func _bias_sec() -> int:
	if bias_override != null:
		return int(bias_override) * 60
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


## Şimdiden kaç saniye sonra: +22 sa; gece sessiz saatine düşerse 19:00 / 10:00'a kaydırılır
static func delay_for(now_unix: int, bias_sec: int) -> int:
	var local := now_unix + bias_sec + DELAY_SEC
	var sod := posmod(local, 86400)
	var target := local
	if sod >= QUIET_FROM_H * 3600:
		target = local - sod + EVENING_H * 3600
	elif sod < QUIET_TO_H * 3600:
		target = local - sod + QUIET_TO_H * 3600
	return target - (now_unix + bias_sec)


## Kalpler 3. dünyada başlar: önce "sıradaki bölüm", kalpli oyuncuya "kalplerin doldu" (22 sa sonra hep dolu)
func reminder_text() -> String:
	if progress != null and progress.level_unlocked(progress.HEART_FREE_LEVELS):
		return tr("Kıvılcımın seni bekliyor! Kalplerin doldu 🔥")
	return tr("Kıvılcımın seni bekliyor! Sıradaki bölüm hazır 🔥")


## Arka plana gidince / kapanınca: öncekini sil, bir tane kur. true = kuruldu
func on_background() -> bool:
	if not can_schedule():
		return false
	plugin.cancel(NOTIF_ID)
	var delay := delay_for(_now(), _bias_sec())
	var err := int(plugin.schedule({
		"notification_id": NOTIF_ID,
		"channel_id": CHANNEL_ID,
		"title": "Ashbound",
		"content": reminder_text(),
		"small_icon_name": ICON,
		"delay": delay,
	}))
	return err == OK


## Oyuncu geri geldi: bekleyen hatırlatma gereksiz
func on_foreground() -> void:
	if available():
		plugin.cancel(NOTIF_ID)


# ---------------------------------------------------------------- izin

func request_permission() -> void:
	if not available():
		return
	progress.notif_ask = Ask.ASKED
	progress.settings["notify"] = true
	progress.save()
	if has_permission():
		state_changed.emit()
		return
	plugin.request_post_notifications_permission()


func decline() -> void:
	if progress == null:
		return
	progress.notif_ask = Ask.LATER
	progress.save()
	state_changed.emit()


## Ayarlar > Bildirimler düğmesi
func toggle() -> void:
	if not available() or progress == null:
		return
	if is_on():
		progress.settings["notify"] = false
		progress.save()
		plugin.cancel(NOTIF_ID)
		state_changed.emit()
		return
	progress.settings["notify"] = true
	progress.save()
	if not has_permission():
		if int(progress.notif_ask) == Ask.DENIED:
			# Sistem iki kez reddedince pencere çıkmaz: uygulama ayarlarını aç
			plugin.open_app_info_settings()
		else:
			request_permission()
			return
	state_changed.emit()


func _on_granted(_perm: String = "") -> void:
	if progress != null:
		progress.notif_ask = Ask.ASKED
		progress.settings["notify"] = true
		progress.save()
	state_changed.emit()


func _on_denied(_perm: String = "") -> void:
	if progress != null:
		progress.notif_ask = Ask.DENIED
		progress.settings["notify"] = false
		progress.save()
	state_changed.emit()


# ---------------------------------------------------------------- açıklama kutusu

func is_asking() -> bool:
	return _ask_box != null and is_instance_valid(_ask_box) and _ask_box.visible


## Sistem izin penceresinden önce kısa, dostça açıklama (bir kez)
func show_ask(parent: Node, theme: Theme, view: Vector2) -> void:
	if is_asking():
		return
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.03, 0.9)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.size = view
	parent.add_child(dim)
	_ask_box = dim
	var box := VBoxContainer.new()
	box.theme = theme
	box.add_theme_constant_override("separation", 18)
	box.size = Vector2(560, 0)
	box.position = Vector2((view.x - 560.0) * 0.5, view.y * 0.32)
	dim.add_child(box)
	var title := Label.new()
	title.text = tr("Bildirimler")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.5))
	box.add_child(title)
	var body := Label.new()
	body.text = tr("Ara verince kıvılcımın seni bekler: haber verelim mi? Günde en fazla bir bildirim; Ayarlar'dan istediğin zaman kapatabilirsin.")
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 28)
	body.add_theme_color_override("font_color", Color(1.0, 0.92, 0.82))
	box.add_child(body)
	var yes := Button.new()
	yes.name = "notify_yes"
	yes.text = tr("Evet, haber ver")
	yes.custom_minimum_size = Vector2(0, 88)
	yes.focus_mode = Control.FOCUS_NONE
	yes.pressed.connect(func() -> void:
		_close_ask()
		request_permission())
	box.add_child(yes)
	var no := Button.new()
	no.name = "notify_no"
	no.text = tr("Şimdi değil")
	no.custom_minimum_size = Vector2(0, 72)
	no.focus_mode = Control.FOCUS_NONE
	no.add_theme_font_size_override("font_size", 26)
	no.pressed.connect(func() -> void:
		_close_ask()
		decline())
	box.add_child(no)


func _close_ask() -> void:
	if _ask_box != null and is_instance_valid(_ask_box):
		_ask_box.queue_free()
	_ask_box = null
