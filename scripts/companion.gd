## Eşlikçi ateş ruhları: alevi arkadan izleyen küçük, gözlü alev karakterleri.
## Her biri oynayarak açılır (satın alınmaz). Etkisi yalnızca tur sonu Kor'una küçük
## bir ek: mesafeyi ve skoru değiştirmez, sıralamayı bozmaz.
extends Node2D

## name: ad, col: dış renk, core: iç renk, kor: tur sonu Kor eki (%), need: [ölçüt, değer]
const SPIRITS := [
	{"name": "Kıvılcım", "col": Color(1.0, 0.55, 0.15), "core": Color(1.0, 0.9, 0.55), "kor": 3, "need": ["", 0]},
	{"name": "Köz", "col": Color(0.95, 0.3, 0.1), "core": Color(1.0, 0.7, 0.35), "kor": 4, "need": ["best_m", 500]},
	{"name": "Fener", "col": Color(1.0, 0.8, 0.25), "core": Color(1.0, 1.0, 0.8), "kor": 5, "need": ["runs", 25]},
	{"name": "Çıra", "col": Color(1.0, 0.65, 0.3), "core": Color(1.0, 0.95, 0.7), "kor": 5, "need": ["fuel", 500]},
	{"name": "Kömürcük", "col": Color(0.55, 0.2, 0.15), "core": Color(1.0, 0.45, 0.15), "kor": 6, "need": ["coal", 60]},
	{"name": "Buzkıran", "col": Color(0.4, 0.7, 1.0), "core": Color(0.85, 0.95, 1.0), "kor": 7, "need": ["best_m", 1500]},
	{"name": "Gölge", "col": Color(0.55, 0.3, 0.8), "core": Color(0.9, 0.75, 1.0), "kor": 8, "need": ["best_m", 1900]},
	{"name": "İlk Alev", "col": Color(1.0, 0.95, 0.6), "core": Color(1.0, 1.0, 1.0), "kor": 10, "need": ["finale", 1]},
]

var kind := 0
var target := Vector2.ZERO
var _t := 0.0
var _blink := 0.0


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
			return TranslationServer.translate("Kaynağa ulaş")
	return ""


static func kor_bonus(i: int) -> int:
	return int(SPIRITS[clampi(i, 0, SPIRITS.size() - 1)]["kor"])


func _process(delta: float) -> void:
	_t += delta
	_blink = maxf(0.0, _blink - delta)
	if randf() < delta * 0.25:
		_blink = 0.15
	# Hafif gecikmeyle izler, yukarı aşağı süzülür
	var goal := target + Vector2(-95.0, 22.0 + sin(_t * 2.4) * 8.0)  # Kıvılcım yoldaşının yörüngesinin dışında
	position = position.lerp(goal, minf(1.0, delta * 4.0))
	queue_redraw()


func _draw() -> void:
	draw_spirit(self, Vector2.ZERO, 1.0, kind, _t, _blink > 0.0)


## Ruhu çizer (koleksiyon panelinde de kullanılır)
static func draw_spirit(ci: CanvasItem, at: Vector2, s: float, i: int, t: float, blink: bool = false) -> void:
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
	var eh := 1.0 if blink else 4.0
	for side in [-1.0, 1.0]:
		ci.draw_rect(Rect2(at + Vector2(side * 5.0 * s - 1.8 * s, (4.0 - eh * 0.5) * s), Vector2(3.6 * s, eh * s)), Color(0.15, 0.06, 0.04))
	# İlk Alev: taç gibi üç kıvılcım
	if i == SPIRITS.size() - 1:
		for k in 3:
			var p2 := at + Vector2((k - 1) * 9.0 * s, -30.0 * s - absf(k - 1) * -4.0 * s + sin(t * 4.0 + k) * 2.0 * s)
			ci.draw_circle(p2, 2.5 * s, Color(1.0, 0.95, 0.7, 0.9))
