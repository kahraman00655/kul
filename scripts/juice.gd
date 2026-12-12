extends Node2D
## Oyun hissi katmanı (arayüzün altında, oyunun üstünde):
## - tam ekran renk parlaması (buz çarpınca mavi, rekorda altın, alev selinde beyaz-altın)
## - hız çizgileri (atılım, alev seli, yüksek hız)
## - rekor anı için altın kenar parıltısı
## Oynanışı değiştirmez; ekran sarsıntısı kapalıysa parlamalar da yumuşatılır.

var view := Vector2(720, 1280)
var soft := false               # ayarlarda sarsıntı kapalı: parlamalar daha hafif
var speed_k := 0.0              # 0..1 hız çizgisi yoğunluğu (main her karede verir)
var _flash_col := Color(1, 1, 1, 0)
var _flash := 0.0
var _flash_dur := 0.3
var _gold := 0.0                # rekor anı kenar parıltısı
var _lines: Array = []          # {y, x, len, v, a}
var _t := 0.0


func _ready() -> void:
	for i in 22:
		_lines.append(_new_line(randf() * view.x))


func flash(col: Color, strength := 0.35, dur := 0.3) -> void:
	_flash_col = col
	_flash = strength * (0.5 if soft else 1.0)
	_flash_dur = maxf(0.05, dur)


func record_glow() -> void:
	_gold = 1.0


func _new_line(x: float) -> Dictionary:
	return {"x": x, "y": randf_range(80.0, view.y - 140.0), "len": randf_range(60.0, 180.0), "v": randf_range(1400.0, 2400.0), "a": randf_range(0.25, 0.6)}


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta / _flash_dur * maxf(_flash, 0.15))
	_gold = maxf(0.0, _gold - delta * 0.6)
	if speed_k > 0.01:
		for i in _lines.size():
			var l: Dictionary = _lines[i]
			l["x"] = float(l["x"]) - float(l["v"]) * delta
			if float(l["x"]) + float(l["len"]) < 0.0:
				_lines[i] = _new_line(view.x + randf_range(0.0, 200.0))
	if _flash > 0.0 or _gold > 0.0 or speed_k > 0.01:
		queue_redraw()
	elif visible:
		queue_redraw()


func _draw() -> void:
	if speed_k > 0.01:
		for l: Dictionary in _lines:
			var a: float = float(l["a"]) * speed_k
			var p := Vector2(float(l["x"]), float(l["y"]))
			draw_line(p, p + Vector2(float(l["len"]), 0.0), Color(1.0, 0.92, 0.8, a * 0.5), 2.0, true)
	if _gold > 0.0:
		var g := Color(1.0, 0.8, 0.3)
		for i in 6:
			var w := 18.0 + i * 16.0
			var a := 0.09 * _gold * (1.0 - i / 6.0)
			draw_rect(Rect2(0, 0, view.x, w), Color(g, a))
			draw_rect(Rect2(0, view.y - w, view.x, w), Color(g, a))
			draw_rect(Rect2(0, 0, w, view.y), Color(g, a))
			draw_rect(Rect2(view.x - w, 0, w, view.y), Color(g, a))
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, view), Color(_flash_col, _flash))
