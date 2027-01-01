extends RefCounted
## Kül Köyü: sönmüş bir köyü Kor ile yeniden yakarsın. Kayıt ayrı dosyada (user://village.cfg),
## ana kayda dokunmaz. Binalar skor ya da mesafe vermez (sıralama adil kalsın), yalnızca Kor ekonomisi
## ve görünüş: ocak zamanla Kor üretir, geri gelince toplarsın.

const PATH := "user://village.cfg"
const MAX_LV := 3
const BUILDINGS := [
	{"id": "ocak", "name": "Köy ocağı", "desc": "Sen yokken saatte %d Kor üretir", "cost": [200, 800, 2000], "v": [15, 30, 50]},
	{"id": "ambar", "name": "Odun ambarı", "desc": "Ocak %d saate kadar biriktirir", "cost": [300, 900, 2200], "v": [12, 16, 24]},
	{"id": "fener", "name": "Fener kulesi", "desc": "Tur sonunda +%%%d Kor", "cost": [400, 1200, 2600], "v": [3, 6, 10]},
	{"id": "kulube", "name": "Kulübeler", "desc": "Köylüler her gün %d Kor armağan eder", "cost": [250, 750, 1800], "v": [30, 60, 100]},
	{"id": "anit", "name": "İlk Ateş anıtı", "desc": "Köyün kalbi. Tamamlanınca +%d Kor", "cost": [500, 1500, 3000], "v": [100, 250, 500]},
]
const BASE_CAP_H := 8

var levels := {}
var last_collect := 0      # unix sn: ocak birikiminin başladığı an
var gift_day := -1         # kulübe armağanının alındığı gün


func load_state() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		levels = cfg.get_value("v", "levels", {})
		last_collect = int(cfg.get_value("v", "last", 0))
		gift_day = int(cfg.get_value("v", "gift", -1))
	if last_collect <= 0:
		last_collect = _now()


func save_state() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("v", "levels", levels)
	cfg.set_value("v", "last", last_collect)
	cfg.set_value("v", "gift", gift_day)
	cfg.save(PATH)


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


static func _today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


static func def(id: String) -> Dictionary:
	for b: Dictionary in BUILDINGS:
		if b["id"] == id:
			return b
	return {}


func level(id: String) -> int:
	return int(levels.get(id, 0))


func total_level() -> int:
	var n := 0
	for b: Dictionary in BUILDINGS:
		n += level(b["id"])
	return n


func value(id: String) -> int:
	var lv := level(id)
	if lv <= 0:
		return 0
	return int(def(id)["v"][lv - 1])


func cost(id: String) -> int:
	var lv := level(id)
	if lv >= MAX_LV:
		return 0
	return int(def(id)["cost"][lv])


func can_build(id: String, kor: int) -> bool:
	return level(id) < MAX_LV and kor >= cost(id)


## Binayı yükseltir; ödenen Kor'u döndürür (0 = olmadı). Anıt ödülü ayrıca bonus_kor'da.
func build(id: String, kor: int) -> int:
	if not can_build(id, kor):
		return 0
	var c := cost(id)
	if id == "ocak" and level("ocak") == 0:
		last_collect = _now()  # üretim ilk ocakla başlar
	levels[id] = level(id) + 1
	save_state()
	return c


func cap_hours() -> int:
	var a := value("ambar")
	return a if a > 0 else BASE_CAP_H


## Ocakta biriken Kor (henüz toplanmamış)
func pending(now := -1) -> int:
	if level("ocak") <= 0:
		return 0
	var t := _now() if now < 0 else now
	var hours := clampf((t - last_collect) / 3600.0, 0.0, float(cap_hours()))
	return int(hours * value("ocak"))


func gift_ready(today := -1) -> bool:
	var d := _today() if today < 0 else today
	# 2.13: saat geri/ileri alınarak armağan tekrar alınmasın
	if today < 0 and not preload("res://scripts/progress.gd").clock_ok():
		return false
	return level("kulube") > 0 and d > gift_day


## Ocak birikimini ve günlük armağanı toplar; toplanan Kor'u döndürür
func collect(now := -1) -> int:
	var t := _now() if now < 0 else now
	var got := pending(t)
	if got > 0:
		last_collect = t
	if gift_ready():
		got += value("kulube")
		gift_day = _today()
	if got > 0:
		save_state()
	return got


func has_something() -> bool:
	return pending() >= maxi(1, value("ocak") * 2) or gift_ready()


func kor_bonus_pct() -> int:
	return value("fener")


func complete() -> bool:
	return total_level() >= BUILDINGS.size() * MAX_LV
