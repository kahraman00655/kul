## Eşlikçi ateş ruhları: alevi izleyen küçük, gözlü alev karakterleri.
## Her biri oynayarak açılır (satın alınmaz). Ana ekranda maskot; turda görünmez ama kendi yeteneğiyle yardım eder
## (ruhlar 1.90): her ruhun ayrı bir yeteneği, nadirliği, 1-3 seviyesi (Kor ile) ve kendi sesi var.
## Yetenek tetiklenince ruh alevin yanında kısa bir an belirir (en çok 3 sn'de bir). Küçük tur sonu Kor eki korunur.
extends Node2D

const FontSay := preload("res://fonts/Outfit_800ExtraBold.ttf")

## name: ad, col: dış renk, core: iç renk, kor: tur sonu Kor eki (%), need: [ölçüt, değer]
## rar: nadirlik (RARITY), ab: yetenek, snd: [ses, perde] yetenek tetiklenince
const SPIRITS := [
	{"name": "Kıvılcım", "col": Color(1.0, 0.55, 0.15), "core": Color(1.0, 0.9, 0.55), "kor": 3, "need": ["", 0], "rar": 0, "ab": "fetch", "snd": ["spirit", 1.0]},
	{"name": "Köz", "col": Color(0.95, 0.3, 0.1), "core": Color(1.0, 0.7, 0.35), "kor": 4, "need": ["best_m", 500], "rar": 0, "ab": "kor", "snd": ["spirit", 0.75]},
	{"name": "Fener", "col": Color(1.0, 0.8, 0.25), "core": Color(1.0, 1.0, 0.8), "kor": 5, "need": ["runs", 25], "rar": 0, "ab": "guide", "snd": ["spirit", 1.5]},
	{"name": "Çıra", "col": Color(1.0, 0.65, 0.3), "core": Color(1.0, 0.95, 0.7), "kor": 5, "need": ["fuel", 500], "rar": 1, "ab": "sun", "snd": ["spirit", 1.25]},
	{"name": "Kömürcük", "col": Color(0.55, 0.2, 0.15), "core": Color(1.0, 0.45, 0.15), "kor": 6, "need": ["coal", 60], "rar": 1, "ab": "rescue", "snd": ["spirit_guard", 0.8]},
	{"name": "Buzkıran", "col": Color(0.4, 0.7, 1.0), "core": Color(0.85, 0.95, 1.0), "kor": 7, "need": ["best_m", 1500], "rar": 1, "ab": "ice", "snd": ["spirit", 1.9]},
	{"name": "Gölge", "col": Color(0.55, 0.3, 0.8), "core": Color(0.9, 0.75, 1.0), "kor": 8, "need": ["best_m", 1900], "rar": 2, "ab": "dash", "snd": ["spirit_guard", 1.3]},
	{"name": "İlk Alev", "col": Color(1.0, 0.95, 0.6), "core": Color(1.0, 1.0, 1.0), "kor": 10, "need": ["finale", 1], "rar": 2, "ab": "shield", "snd": ["spirit_guard", 1.0]},
]

const RARITY := ["Yaygın", "Nadir", "Efsanevi"]
const RARITY_COL := [Color(0.85, 0.82, 0.75), Color(0.45, 0.75, 1.0), Color(1.0, 0.75, 0.25)]
const MAX_LV := 3
## Yetenek değerleri, seviye 1/2/3 (2 ve 3 ≈ %40 / %80 daha güçlü)
const VALS := {
	"fetch": [9.0, 6.5, 5.0],    # odun getirme aralığı (sn), kısalır
	"kor": [25.0, 35.0, 45.0],   # tur sonu ek Kor (%)
	"guide": [1.5, 2.1, 2.7],    # güvenli yol çizgisi süresi (sn)
	"sun": [25.0, 35.0, 45.0],   # Güneş Patlaması dolma hızı (+%)
	"rescue": [25.0, 35.0, 45.0],  # kurtarma ısısı (°)
	"ice": [35.0, 45.0, 55.0],   # soğuk/buz hasarı azaltma (%)
	"dash": [33.0, 47.0, 60.0],  # atılma koruma süresi (+%); atılma ısı harcamaz
	"shield": [0.0, 60.0, 40.0], # kalkan yeniden dolma (sn); 0 = bölümde bir kez
}
## Yükseltme fiyatı: seviye 1→2, 2→3; nadirlik çarpanı
const UP_COST := [150, 400]
const RAR_COST := [1.0, 1.25, 1.5]
const RESCUE_FRAC := 0.15   # Kömürcük: ısı en yüksek ısının bu oranının altına inince
const CUE_GAP := 3.0        # yetenek belirişi en çok bu kadar saniyede bir
var kind := 0
var target := Vector2.ZERO          # alevin konumu (main.gd her karede verir)
var on_menu := false                # ana ekranda: alevin çevresinde oynar
var _t := 0.0
var _blink := 0.0

## Davranış: 0 izle, 1 odun getir, 2 uyar
var _mode := 0
var _wood: Node2D = null
var _warn_at := Vector2.ZERO
var _mode_t := 0.0
## Duygu: 0 normal, 1 mutlu, 2 endişeli, 3 üzgün, 4 coşkulu
var mood := 0
var _mood_t := 0.0
var _hop := 0.0
var _spin := 0.0
var _say := ""
var _say_t := 0.0
var _say_cd := 0.0
var _trail: Array = []
var _hearts: Array = []   # [pos, vel, life]
## Turda yetenek belirişi ve Fener çizgisi
var cue_t := 0.0
var cue_cd := 0.0
var guide_t := 0.0
var guide_a := Vector2.ZERO   # dünya koordinatı: alevin önü
var guide_b := Vector2.ZERO   # dünya koordinatı: engelin güvenli noktası


## Yakındaki odunu alevin yanına getir. true: görevi aldı
func fetch(w: Node2D) -> bool:
	if _mode != 0 or w == null:
		return false
	_mode = 1
	_wood = w
	_mode_t = 0.0
	return true


func busy() -> bool:
	return _mode != 0


## Gelen tehlikeye doğru atılıp "!" gösterir
func warn(at: Vector2) -> void:
	if _mode == 2:
		return
	_mode = 2
	_wood = null
	_warn_at = at
	_mode_t = 0.0
	react(2, 1.0)


func react(m: int, dur: float = 1.2) -> void:
	mood = m
	_mood_t = dur
	if m == 1 or m == 4:
		_hop = 1.0
		for i in (8 if m == 4 else 4):
			_hearts.append([Vector2(randf_range(-10, 10), -20), Vector2(randf_range(-60, 60), randf_range(-140, -80)), 0.9])
	if m == 4:
		_spin = 1.0


## Konuşma balonu (sık konuşmasın diye bekleme süresi var). force: beklemeyi aş
func say(text: String, force := false) -> void:
	if _say_cd > 0.0 and not force:
		return
	_say = text
	_say_t = 1.9
	_say_cd = 4.5


func reset_run() -> void:
	cue_t = 0.0
	cue_cd = 0.0
	guide_t = 0.0
	_mode = 0
	_wood = null
	mood = 0
	_mood_t = 0.0
	_say_t = 0.0
	_say_cd = 0.0
	_trail.clear()


static func value_of(progress: Object, key: String) -> int:
	match key:
		"best_m":
			return int(progress.best_m)
		"runs", "fuel", "coal":
			return int(progress.life.get(key, 0))
		"finale":
			return 1 if progress.finale_done else 0
	return 1


static func is_unlocked(progress: Object, i: int) -> bool:
	var need: Array = SPIRITS[i]["need"]
	return need[0] == "" or value_of(progress, need[0]) >= int(need[1])


static func unlocked_count(progress: Object) -> int:
	var n := 0
	for i in SPIRITS.size():
		if is_unlocked(progress, i):
			n += 1
	return n


## Kilitli ruhun altında yazacak açılma koşulu
static func need_text(i: int) -> String:
	var need: Array = SPIRITS[i]["need"]
	match need[0]:
		"best_m":
			return TranslationServer.translate("%d m'ye ulaş") % int(need[1])
		"runs":
			return TranslationServer.translate("%d tur oyna") % int(need[1])
		"fuel":
			return TranslationServer.translate("%d yakıt topla") % int(need[1])
		"coal":
			return TranslationServer.translate("%d kömür topla") % int(need[1])
		"finale":
			return TranslationServer.translate("Güneş Ocağı'na ulaş")
	return ""


static func kor_bonus(i: int) -> int:
	return int(SPIRITS[clampi(i, 0, SPIRITS.size() - 1)]["kor"])


static func ability(i: int) -> String:
	return str(SPIRITS[clampi(i, 0, SPIRITS.size() - 1)]["ab"])


## Yetenek değeri (VALS) bu ruh ve seviye için
static func power(i: int, lv: int) -> float:
	return float(VALS[ability(i)][clampi(lv, 1, MAX_LV) - 1])


## Ruh i bu yeteneğe sahipse değeri, değilse -1
static func val_if(i: int, lv: int, ab: String) -> float:
	return power(i, lv) if ability(i) == ab else -1.0


## Bir sonraki seviyenin fiyatı (Kor); en üst seviyede -1
static func upgrade_cost(i: int, lv: int) -> int:
	if lv >= MAX_LV:
		return -1
	var r := int(SPIRITS[clampi(i, 0, SPIRITS.size() - 1)]["rar"])
	return int(roundf(UP_COST[clampi(lv, 1, MAX_LV - 1) - 1] * RAR_COST[r] / 10.0)) * 10


static func rarity_name(i: int) -> String:
	return TranslationServer.translate(RARITY[int(SPIRITS[clampi(i, 0, SPIRITS.size() - 1)]["rar"])])


## Seçim panelindeki kısa yetenek satırı (çevrilmiş)
static func desc(i: int, lv: int) -> String:
	var v := power(i, lv)
	var T := func(s: String) -> String: return TranslationServer.translate(s)
	match ability(i):
		"fetch":
			return T.call("Yakındaki odunu her %d sn'de sana getirir") % int(v)
		"kor":
			return T.call("Turda kazandığın Kor'a +%%%d ekler") % int(v)
		"guide":
			return T.call("Sıradaki engelin güvenli yolunu %s sn gösterir") % String.num(v, 1)
		"sun":
			return T.call("Güneş Patlaması %%%d daha hızlı dolar") % int(v)
		"rescue":
			return T.call("Isı %%15'in altına inince bölümde bir kez +%d°") % int(v)
		"ice":
			return T.call("Soğuk ve buz hasarını %%%d azaltır") % int(v)
		"dash":
			if _heat_power():
				return T.call("Alev atılımı yarı ısı harcar, %%%d daha uzun korur") % int(v)
			return T.call("Atılma ısı harcamaz, %%%d daha uzun korur") % int(v)
		"shield":
			if v <= 0.0:
				return T.call("Her bölümde ilk darbeyi emer")
			return T.call("Her bölümde ilk darbeyi emer, %d sn sonra yeniden dolar") % int(v)
	return ""


## Ruh bilgi satırı: ad · nadirlik · seviye, yetenek, tur sonu Kor eki
static func info_text(p: Object, i: int) -> String:
	var lv: int = p.spirit_level(i)
	var d: Dictionary = SPIRITS[i]
	return "%s · %s · %s\n%s" % [TranslationServer.translate(d["name"]), rarity_name(i),
		TranslationServer.translate("Sv %d") % lv,
		TranslationServer.translate("%s · tur sonunda +%d%% Kor") % [desc(i, lv), int(d["kor"])]]


## Yetenek tetiklendi: ruh alevin yanında kısa bir an belirir. true: belirdi (ses çalınabilir)
func cue() -> bool:
	if cue_cd > 0.0:
		return false
	cue_cd = CUE_GAP
	cue_t = 1.1
	position = target + Vector2(-70.0, -70.0)
	react(4 if ability(kind) == "kor" else 1, 0.8)
	return true


## Fener: alevin önünden engelin güvenli noktasına soluk çizgi
func show_guide(a: Vector2, b: Vector2, dur: float) -> void:
	guide_a = a
	guide_b = b
	guide_t = maxf(guide_t, dur)


## Turda görünür mü (yalnızca beliriş ya da Fener çizgisi varken)
func run_visible() -> bool:
	return cue_t > 0.0 or guide_t > 0.0


func _process(delta: float) -> void:
	_t += delta
	_blink = maxf(0.0, _blink - delta)
	if randf() < delta * 0.25:
		_blink = 0.15
	_mode_t += delta
	cue_t = maxf(0.0, cue_t - delta)
	cue_cd = maxf(0.0, cue_cd - delta)
	guide_t = maxf(0.0, guide_t - delta)
	_say_t = maxf(0.0, _say_t - delta)
	_say_cd = maxf(0.0, _say_cd - delta)
	_hop = maxf(0.0, _hop - delta * 2.2)
	_spin = maxf(0.0, _spin - delta * 1.6)
	if _mood_t > 0.0:
		_mood_t -= delta
		if _mood_t <= 0.0:
			mood = 0
	var goal := target + Vector2(-95.0, 22.0 + sin(_t * 2.4) * 8.0)  # Kıvılcım yoldaşının yörüngesinin dışında
	var spd := 4.0
	if not on_menu and cue_t > 0.0:
		# Turda beliriş: alevin sol üstünde süzülür
		goal = target + Vector2(-70.0, -70.0 + sin(_t * 5.0) * 5.0)
		spd = 8.0
	if on_menu:
		# Ana ekran: alevin çevresinde oyunbaz bir sekiz çizer
		goal = target + Vector2(sin(_t * 0.9) * 150.0, sin(_t * 1.8) * 46.0 - 40.0)
		spd = 3.0
	elif _mode == 1:
		if _wood == null or not is_instance_valid(_wood) or _mode_t > 3.0:
			_mode = 0
		elif not _wood.has_meta("buddy"):
			goal = _wood.position + Vector2(0, -18)
			spd = 9.0
			if position.distance_to(_wood.position) < 34.0:
				_wood.set_meta("buddy", true)   # main.gd odunu aleve çeker
				react(1, 0.8)
		else:
			# Odunu iterek aleve eşlik eder
			goal = _wood.position.lerp(target, 0.15) + Vector2(-26, -8)
			spd = 10.0
	elif _mode == 2:
		goal = target.lerp(_warn_at, 0.4) + Vector2(0, -50)
		spd = 7.0
		if _mode_t > 1.3:
			_mode = 0
	position = position.lerp(goal, minf(1.0, delta * spd))
	if _mode == 1:
		_trail.append(position)
	if _trail.size() > 10 or (_mode != 1 and _trail.size() > 0):
		_trail.pop_front()
	for h in _hearts:
		h[2] -= delta
		h[0] += h[1] * delta
		h[1].y += 120.0 * delta
	_hearts = _hearts.filter(func(h: Array) -> bool: return h[2] > 0.0)
	queue_redraw()


func _draw() -> void:
	if not on_menu:
		_draw_run()
		return
	for i in _trail.size():
		var f := float(i + 1) / _trail.size()
		var col: Color = SPIRITS[kind]["col"]
		draw_circle(_trail[i] - position, 5.0 * f, Color(col, 0.35 * f))
	var shake := Vector2(sin(_t * 40.0) * 1.6, 0.0) if mood == 2 else Vector2.ZERO
	var at := Vector2(0, -sin(_hop * PI) * 18.0) + shake
	if mood == 3:
		at.y += 6.0
	var sc := 1.0 + 0.12 * sin(_hop * PI)
	if _spin > 0.0:
		draw_set_transform(at, (1.0 - _spin) * TAU, Vector2.ONE)
		draw_spirit(self, Vector2.ZERO, sc, kind, _t, _blink > 0.0, mood)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_spirit(self, at, sc, kind, _t, _blink > 0.0, mood)
	for h in _hearts:
		var f: float = clampf(h[2] / 0.9, 0.0, 1.0)
		draw_circle(h[0], 3.0, Color(1.0, 0.85, 0.4, f))
	# Uyarı işareti
	if _mode == 2:
		var p := Vector2(0, -50 + sin(_t * 12.0) * 3.0)
		draw_circle(p, 15.0, Color(1.0, 0.25, 0.15, 0.95))
		draw_rect(Rect2(p + Vector2(-2.5, -9), Vector2(5, 11)), Color.WHITE)
		draw_circle(p + Vector2(0, 6.5), 2.6, Color.WHITE)
	# Konuşma balonu
	if _say_t > 0.0 and _say != "":
		var a := clampf(_say_t / 0.3, 0.0, 1.0) * clampf((1.9 - _say_t) / 0.15, 0.0, 1.0)
		var font: Font = FontSay
		var fs := 22
		var tw := font.get_string_size(_say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var box := Rect2(Vector2(-tw * 0.5 - 14, -96), Vector2(tw + 28, 38))
		# ekran dışına taşmasın
		var gx := global_position.x
		if gx + box.position.x < 8.0:
			box.position.x = 8.0 - gx
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.97, 0.9, 0.95 * a)
		sb.set_corner_radius_all(16)
		draw_style_box(sb, box)
		draw_colored_polygon(PackedVector2Array([Vector2(-8, box.end.y - 1), Vector2(8, box.end.y - 1), Vector2(0, box.end.y + 10)]), Color(1.0, 0.97, 0.9, 0.95 * a))
		draw_string(font, Vector2(box.position.x + 14, box.position.y + 27), _say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.25, 0.1, 0.04, a))


## Turda: Fener çizgisi ve kısa beliriş (dolan halka + küçük ruh), yazı yok
func _draw_run() -> void:
	var col: Color = SPIRITS[kind]["col"]
	if guide_t > 0.0:
		var a := clampf(guide_t / 0.4, 0.0, 1.0)
		var p0 := to_local(guide_a)
		var p1 := to_local(guide_b)
		var n := maxi(2, int(p0.distance_to(p1) / 26.0))
		for k in n:
			if k % 2 == 1:
				continue
			draw_line(p0.lerp(p1, float(k) / n), p0.lerp(p1, float(k + 1) / n), Color(1.0, 0.9, 0.5, 0.45 * a), 4.0, true)
		draw_circle(p1, 10.0 + sin(_t * 8.0) * 2.0, Color(1.0, 0.9, 0.5, 0.35 * a))
		draw_circle(p1, 4.0, Color(1.0, 0.97, 0.8, 0.8 * a))
	if cue_t > 0.0:
		var a2 := clampf(cue_t / 0.3, 0.0, 1.0) * clampf((1.1 - cue_t) / 0.12, 0.0, 1.0)
		var grow := 1.0 - cue_t / 1.1
		draw_arc(Vector2.ZERO, 22.0 + grow * 26.0, 0.0, TAU, 32, Color(col, 0.7 * (1.0 - grow) * a2), 3.0, true)
		if a2 > 0.1:
			draw_spirit(self, Vector2.ZERO, maxf(0.35, a2 * (0.8 + 0.15 * sin(grow * PI))), kind, _t, false, mood)


## Ruhu çizer (koleksiyon panelinde de kullanılır)
static func draw_spirit(ci: CanvasItem, at: Vector2, s: float, i: int, t: float, blink: bool = false, mood: int = 0) -> void:
	var d: Dictionary = SPIRITS[i]
	var col: Color = d["col"]
	var core: Color = d["core"]
	for k in 3:
		ci.draw_circle(at, (26.0 + k * 9.0) * s, Color(col, 0.08))
	var wob := sin(t * 6.0) * 2.5 * s
	var body := PackedVector2Array()
	for k in 20:
		var a := TAU * k / 20.0
		var r := 15.0 * s
		var p := Vector2(cos(a) * r, sin(a) * r * 0.95 + 4.0 * s)
		if p.y < 0.0:
			# üst kısım alev ucu gibi sivrilir
			p.y *= 1.0 + 0.9 * pow(absf(cos(a * 0.5)), 3.0)
			p.x += wob * (-p.y / (28.0 * s))
		body.append(at + p)
	ci.draw_colored_polygon(body, col)
	ci.draw_circle(at + Vector2(0, 6.0 * s), 9.0 * s, core)
	# gözler
	var ink := Color(0.15, 0.06, 0.04)
	for side in [-1.0, 1.0]:
		var e := at + Vector2(side * 5.0 * s, 4.0 * s)
		if mood == 1 or mood == 4:
			# mutlu: ^ ^
			ci.draw_polyline(PackedVector2Array([e + Vector2(-2.2, 1.2) * s, e + Vector2(0, -1.6) * s, e + Vector2(2.2, 1.2) * s]), ink, 1.6 * s, true)
		elif mood == 2:
			# endişeli: kocaman gözler
			ci.draw_circle(e, 2.8 * s, Color(1, 1, 1))
			ci.draw_circle(e + Vector2(0, 0.4) * s, 1.6 * s, ink)
		elif mood == 3:
			# üzgün: aşağı eğik çizgi
			ci.draw_line(e + Vector2(-2.2, side * -0.8) * s, e + Vector2(2.2, side * 0.8) * s, ink, 1.6 * s, true)
		else:
			var eh := 1.0 if blink else 4.0
			ci.draw_rect(Rect2(e + Vector2(-1.8 * s, -eh * 0.5 * s), Vector2(3.6 * s, eh * s)), ink)
	if mood == 1 or mood == 4:
		ci.draw_arc(at + Vector2(0, 9.0 * s), 3.0 * s, 0.2, PI - 0.2, 8, ink, 1.4 * s, true)
	elif mood == 2:
		ci.draw_circle(at + Vector2(0, 10.0 * s), 1.6 * s, ink)
		ci.draw_circle(at + Vector2(11.0 * s, -4.0 * s), 2.2 * s, Color(0.6, 0.8, 1.0, 0.9))  # ter damlası
	# İlk Alev: taç gibi üç kıvılcım
	if i == SPIRITS.size() - 1:
		for k in 3:
			var p2 := at + Vector2((k - 1) * 9.0 * s, -30.0 * s - absf(k - 1) * -4.0 * s + sin(t * 4.0 + k) * 2.0 * s)
			ci.draw_circle(p2, 2.5 * s, Color(1.0, 0.95, 0.7, 0.9))


## 1.95 Isı = güç denemesi açık mı (main.gd'yi önceden yüklemeden okunur: döngüsel yükleme olmasın)
static func _heat_power() -> bool:
	var ms := load("res://scripts/main.gd") as GDScript
	return ms != null and bool(ms.get_script_constant_map().get("HEAT_POWER", false))
