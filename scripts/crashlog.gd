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
	note("açıldı " + OS.get_model_name() + " Android " + OS.get_version() + " " + RenderingServer.get_video_adapter_name())


func note(event: String) -> void:
	var t := Time.get_time_string_from_system()
	_lines.append("%s %s" % [t, event])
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


func _flush(clean: bool) -> void:
	var f := FileAccess.open(CRUMB_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string("\n".join(_lines) + ("\nCLEAN" if clean else ""))
	f.close()


func _previous_engine_log() -> String:
	var dir := DirAccess.open("user://logs")
	if dir == null:
		return "(günlük yok)"
	var files := Array(dir.get_files())
	files = files.filter(func(f: String) -> bool: return f.ends_with(".log") and f != "godot.log")
	if files.is_empty():
		return "(günlük yok)"
	files.sort()
	var txt := FileAccess.get_file_as_string("user://logs/" + str(files[files.size() - 1]))
	var lines := txt.split("\n")
	var start := maxi(0, lines.size() - 40)
	return "\n".join(lines.slice(start))
