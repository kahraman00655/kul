extends Node
## Basit kapanma takibi: oyun her saniye ne yaptığını kısa bir dosyaya yazar.
## Oyun düzgün kapanmazsa bir sonraki açılışta bu satırlar ve motorun son günlüğü
## Ayarlar > Hata raporu ekranında gösterilir, oyuncu kopyalayıp gönderebilir.

const CRUMB_PATH := "user://crumbs.txt"
const MAX_LINES := 25
const TRACE_PATH := "user://trace.txt"

## Ayrıntılı iz: tur başından itibaren birkaç saniye, her adım dosyaya yazılır.
## Böylece çökme anında oyunun hangi adımda olduğu görülür.
static var tracing := false
static var _trace: PackedStringArray = []
static var _frame := 0

var previous_report := ""   # önceki oturum beklenmedik kapandıysa dolu
var _lines: PackedStringArray = []
var _timer := 0.0
var status_fn: Callable      # main.gd verir: o anki durumu tek satır döndürür
var _fb_core: Object = null  # Firebase Core (yalnızca Android, eklenti varsa)
const AnalyticsRef := preload("res://scripts/analytics.gd")

var _crash: Object = null    # Firebase Crashlytics: hazır olunca dolar


static func mark(step: String) -> void:
	if not tracing:
		return
	_trace.append("%d %s" % [_frame, step])
	if _trace.size() > 40:
		_trace = _trace.slice(_trace.size() - 40)
	var f := FileAccess.open(TRACE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_trace))
		f.close()


static func next_frame() -> void:
	_frame += 1


func _ready() -> void:
	if FileAccess.file_exists(CRUMB_PATH):
		var txt := FileAccess.get_file_as_string(CRUMB_PATH)
		if not txt.strip_edges().ends_with("CLEAN"):
			var tr := FileAccess.get_file_as_string(TRACE_PATH) if FileAccess.file_exists(TRACE_PATH) else "(yok)"
			previous_report = "Son olaylar:\n" + txt + "\n\nSon adımlar:\n" + tr + "\n\nMotor günlüğü:\n" + _previous_engine_log()
	_init_firebase()
	note("açıldı " + OS.get_model_name() + " Android " + OS.get_version() + " " + RenderingServer.get_video_adapter_name())


## Firebase Crashlytics: çökmeler (motor çökmeleri dahil) otomatik raporlanır,
## note() satırları da rapora iz olarak eklenir.
func _init_firebase() -> void:
	if OS.get_name() != "Android" or not Engine.has_singleton("GodotxFirebaseCore"):
		return
	_fb_core = Engine.get_singleton("GodotxFirebaseCore")
	_fb_core.connect("core_initialized", _on_core_ready)
	_fb_core.call("initialize")


func _on_core_ready(ok: bool) -> void:
	if ok:
		_init_analytics()
	if not ok or not Engine.has_singleton("GodotxFirebaseCrashlytics"):
		return
	var c: Object = Engine.get_singleton("GodotxFirebaseCrashlytics")
	# 2.11: tekil (eklenti) nesnelerinin sinyallerine lambda DEĞİL yöntem bağlanır: tekil nesne
	# betiklerden sonra silinir, Godot 4.7.2'de lambda kendi betiğinden uzun yaşarsa kapanışta çöküyordu.
	c.connect("crashlytics_initialized", _on_crash_ready.bind(c))
	c.call("initialize")


func _on_crash_ready(ok2: bool, c: Object) -> void:
	if not ok2:
		return
	_crash = c
	c.call("set_crashlytics_collection_enabled", true)
	c.call("set_custom_value_string", "surum", str(ProjectSettings.get_setting("application/config/version", "")))
	for l in _lines:
		c.call("log_message", l)


## Firebase Analytics (1.91): yalnızca analitik depolama izni; reklam kimliği/kişiselleştirme izni verilmez
func _init_analytics() -> void:
	if not Engine.has_singleton("GodotxFirebaseAnalytics"):
		return
	var a: Object = Engine.get_singleton("GodotxFirebaseAnalytics")
	a.connect("analytics_initialized", _on_analytics_ready.bind(a))
	a.call("initialize")


## 2.13: veri toplama, reklam onayı (UMP) belli olana kadar kapalı; AB'de izin yoksa kapalı kalır
var _an: Object = null
var _an_consent := -1   # -1 bilinmiyor, 0 izin yok, 1 izin var / gerekmiyor


func _on_analytics_ready(ok2: bool, a: Object) -> void:
	if not ok2:
		return
	_an = a
	a.call("set_analytics_collection_enabled", false)
	AnalyticsRef.attach(a)
	_apply_analytics_consent()


func set_analytics_consent(granted: bool) -> void:
	_an_consent = 1 if granted else 0
	_apply_analytics_consent()


func _apply_analytics_consent() -> void:
	if _an == null or _an_consent < 0:
		return
	var on := _an_consent == 1
	_an.call("set_consent", {"analytics_storage": on, "ad_storage": false, "ad_user_data": false, "ad_personalization": false})
	_an.call("set_analytics_collection_enabled", on)


func note(event: String) -> void:
	var t := Time.get_time_string_from_system()
	_lines.append("%s %s" % [t, event])
	if _crash != null:
		_crash.call("log_message", event)
	if _lines.size() > MAX_LINES:
		_lines = _lines.slice(_lines.size() - MAX_LINES)
	_flush(false)


func mark_clean() -> void:
	_flush(true)


func _exit_tree() -> void:
	# Düzgün kapanış (oyun kendi çıktı) temiz sayılır
	mark_clean()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 1.0
		if status_fn.is_valid():
			var st: String = status_fn.call()
			if _lines.size() > 0 and _lines[_lines.size() - 1].ends_with(st):
				return
			note(st)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		mark_clean()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		note("devam")


## Dosyaya yazma ana iş parçacığında değil, arka planda yapılır: her saniyelik not ve olay
## notları oyunda takılma (kare düşmesi) yapmasın. Kapanışta (temiz) yazım beklenerek yapılır.
var _bg_mutex := Mutex.new()
var _bg_text := ""
var _bg_busy := false
var _bg_task := -1


func _flush(clean: bool) -> void:
	var txt := "\n".join(_lines) + ("\nCLEAN" if clean else "")
	if clean or not is_inside_tree():
		_wait_bg()
		_write(txt)
		return
	var start := false
	_bg_mutex.lock()
	_bg_text = txt
	if not _bg_busy:
		_bg_busy = true
		start = true
	_bg_mutex.unlock()
	if start:
		if _bg_task >= 0:
			WorkerThreadPool.wait_for_task_completion(_bg_task)   # bitmiş görev: yalnızca temizlik
		_bg_task = WorkerThreadPool.add_task(_bg_write, false, "crumbs")


func _bg_write() -> void:
	while true:
		_bg_mutex.lock()
		var t := _bg_text
		_bg_text = ""
		if t == "":
			_bg_busy = false
			_bg_mutex.unlock()
			return
		_bg_mutex.unlock()
		_write(t)


func _wait_bg() -> void:
	if _bg_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_bg_task)
		_bg_task = -1
	_bg_mutex.lock()
	_bg_text = ""
	_bg_busy = false
	_bg_mutex.unlock()


static func _write(txt: String) -> void:
	var f := FileAccess.open(CRUMB_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(txt)
	f.close()


func _previous_engine_log() -> String:
	var dir := DirAccess.open("user://logs")
	if dir == null:
		return "(günlük yok)"
	var files := []
	for f: String in dir.get_files():
		if f.ends_with(".log") and f != "godot.log":
			files.append(f)
	if files.is_empty():
		return "(günlük yok)"
	files.sort()
	var txt := FileAccess.get_file_as_string("user://logs/" + str(files[files.size() - 1]))
	var lines := txt.split("\n")
	var start := maxi(0, lines.size() - 40)
	return "\n".join(lines.slice(start))
