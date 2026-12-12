## Analitik olay katmanı (hazırlık).
## Oyun bu dosyadaki event() çağrılarıyla olay bildirir. Firebase Analytics eklentisi
## henüz projede YOK: google-services.json ve Android eklentisi eklenene kadar olaylar
## hiçbir yere gönderilmez, yalnızca bellekte tutulur (testler ve hata ayıklama için).
## Eklenti eklendiğinde BACKENDS listesindeki adla bir singleton bulunursa olaylar ona iletilir.
## Olay listesi ve parametreler: docs/analytics_plan.md
extends RefCounted

const BACKENDS := ["GodotFirebaseAnalytics", "FirebaseAnalytics", "Firebase"]
const KEEP := 50

## Olay adları (Firebase kuralı: küçük harf, alt çizgi, en çok 40 karakter)
const GAME_START := "game_start"
const FIRST_DEATH := "first_death"
const REPLAY := "replay"
const WORLD_ENTER := "world_enter"
const UPGRADE_PURCHASE := "upgrade_purchase"
const TASK_COMPLETE := "task_complete"
const AD_WATCH := "ad_watch"
const SESSION_END := "session_end"
const NEW_RECORD := "new_record"

static var recent: Array = []
static var _backend: Object = null
static var _looked := false
static var _session_start_ms := -1


static func _find_backend() -> Object:
	if not _looked:
		_looked = true
		for n: String in BACKENDS:
			if Engine.has_singleton(n):
				_backend = Engine.get_singleton(n)
				break
	return _backend


## Bağlı bir analitik eklentisi var mı? (Yoksa olaylar yalnızca yerelde tutulur)
static func is_connected_backend() -> bool:
	return _find_backend() != null


static func event(event_name: String, params: Dictionary = {}) -> void:
	if _session_start_ms < 0:
		_session_start_ms = Time.get_ticks_msec()
	recent.append([event_name, params])
	if recent.size() > KEEP:
		recent.pop_front()
	var b := _find_backend()
	if b == null:
		return
	if b.has_method("log_event"):
		b.call("log_event", event_name, params)
	elif b.has_method("logEvent"):
		b.call("logEvent", event_name, params)


static func session_seconds() -> int:
	if _session_start_ms < 0:
		return 0
	return int((Time.get_ticks_msec() - _session_start_ms) / 1000.0)


## Uygulama arka plana geçince/kapanınca oturum süresini bildir, sayacı sıfırla
static func end_session() -> void:
	if _session_start_ms < 0:
		return
	event(SESSION_END, {"seconds": session_seconds()})
	_session_start_ms = -1


static func count(event_name: String) -> int:
	var n := 0
	for e: Array in recent:
		if e[0] == event_name:
			n += 1
	return n
