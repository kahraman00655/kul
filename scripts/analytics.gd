## Analitik olay katmanı. Oyun bu dosyadaki event() çağrılarıyla olay bildirir.
## 1.91 (Ahmet onayladı): Android'de godotx_firebase "GodotxFirebaseAnalytics" eklentisi.
## crashlog.gd Firebase çekirdeği hazır olunca eklentiyi başlatır ve attach() ile bağlar;
## bağlanmadan önceki olaylar yalnızca bellekte tutulur (masaüstü ve testlerde de böyle).
## Kişisel veri gönderilmez: yalnızca oyun içi olay adları ve sayılar.
## Olay listesi ve parametreler: docs/analytics_plan.md
extends RefCounted

const BACKENDS := ["GodotxFirebaseAnalytics"]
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
const LEVEL_START := "level_start"
const LEVEL_COMPLETE := "level_complete"
const LEVEL_FAIL := "level_fail"
const BOSS_START := "boss_start"
const BOSS_DEFEAT := "boss_defeat"
## 1.93 huni olayları (bir kez): progress.an_once ile kalıcı işaretlenir
const FIRST_OPEN := "first_open"
const TUTORIAL_COMPLETE := "tutorial_complete"
const FIRST_LEVEL_COMPLETE := "first_level_complete"
const FIRST_FAIL := "first_fail"
const FIRST_UPGRADE := "first_upgrade"
const SPIRIT_UNLOCK := "spirit_unlock"
const WORLD_COMPLETE := "world_complete"

static var recent: Array = []
static var _backend: Object = null
static var _looked := false
static var _session_start_ms := -1


static func _find_backend() -> Object:
	return _backend


## crashlog.gd çağırır: eklenti başlatıldı, olaylar artık Firebase'e gider
static func attach(b: Object) -> void:
	_backend = b
	_looked = true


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
	# Firebase parametreleri metin ya da sayı olmalı: bool -> 0/1
	var p := {}
	for k in params.keys():
		var v = params[k]
		p[str(k)] = (1 if v else 0) if typeof(v) == TYPE_BOOL else v
	b.call("log_event", event_name, p)


## Oyuncu başına yalnızca bir kez gönderilen olay (key varsayılanı olay adı). Gönderildiyse true
static func once(progress: Object, event_name: String, params: Dictionary = {}, key: String = "") -> bool:
	if progress == null or not progress.once(key if key != "" else event_name):
		return false
	event(event_name, params)
	return true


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
