extends SceneTree
## Performans değişiklikleri testi (2.02):
## - tris2d: çizgi / çoklu çizgi / yay / daire / çokgen geçerli üçgen dizisi üretir (indeksler sınır içinde)
## - backdrop: her dünyanın önbellek katmanları hatasız çizilir, bekleyen tampon boşalır, gizlenen
##   katman yeniden çizilmez (saydamlık 0 ile atlanır), prewarm sıradaki dünyayı önceden çizer
## - segments: geçidin durağan öğeleri kalite başına tek diziye pişirilir; ekran dışındaki geçit üretilmez
## - snow: tane sayısı kaliteye uyar; crashlog: arka plan yazımı ve temiz kapanış dosyaya düşer
## - ayarlar: "autogfx" varsayılan açık
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/performans_test.gd → "PERFORMANS PASS" / "PERFORMANS FAIL"

const Tris := preload("res://scripts/tris2d.gd")
var m
var phase := 0
var t := 0.0
var ok := true
var f := 0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("PERFORMANS FAIL: ", msg)


func _check_tris(tr: Tris, what: String) -> void:
	if tr.pts.size() != tr.cols.size():
		_fail(what + ": nokta/renk sayısı farklı")
	if tr.idx.size() % 3 != 0:
		_fail(what + ": indeks sayısı 3'ün katı değil")
	for i in tr.idx:
		if i < 0 or i >= tr.pts.size():
			_fail(what + ": indeks sınır dışında")
			return


func _process(delta: float) -> bool:
	t += delta
	f += 1
	match phase:
		0:
			if t < 0.5:
				return false
			var tr := Tris.new()
			tr.line(Vector2(0, 0), Vector2(30, 10), Color.WHITE, 2.0, true)
			tr.line(Vector2(0, 0), Vector2(30, 10), Color.WHITE, 3.0)
			tr.line(Vector2(5, 5), Vector2(5, 5), Color.WHITE, 2.0, true)   # sıfır uzunluk: atlanır
			tr.polyline(PackedVector2Array([Vector2(0, 0), Vector2(10, 20), Vector2(30, 25)]), Color.RED, 1.5, true)
			tr.arc(Vector2(50, 50), 20.0, 0.0, TAU, 16, Color.BLUE, 4.0, true)
			tr.circle(Vector2(10, 10), 3.0, Color.GREEN)
			tr.circle(Vector2(10, 10), 80.0, Color.GREEN)
			tr.polygon(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10)]), PackedColorArray([Color.WHITE]))
			tr.colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(5, 8)]), Color.WHITE)
			_check_tris(tr, "tris")
			if tr.is_empty():
				_fail("tris boş")
			if not bool(m.progress.settings.get("autogfx", false)):
				_fail("autogfx varsayılan açık değil")
			# backdrop: tüm dünyaların önbellek katmanlarını sırayla göster
			phase = 1
			t = 0.0
		1:
			# her 0.2 sn bir dünya
			var w := int(t / 0.2)
			var bd = m.backdrop
			if w < 7:
				bd.theme_index = w
				bd._prev_index = w
				bd._blend = 1.0
				if Tris.pending != null:
					_fail("bekleyen tampon çizim dışında dolu")
				return false
			# görülmüş katmanlar gizlenmemeli (saydamlık 0): yeniden çizim takılması olmasın
			var drawn := 0
			for row in bd._layer_nodes:
				for n in row:
					if n.has_meta("drawn"):
						drawn += 1
						if not n.visible:
							_fail("çizilmiş katman gizlendi")
			if drawn < 7 * 5 - 7:
				_fail("katmanlar çizilmedi: %d" % drawn)
			# prewarm: henüz çizilmemiş bir katmanı sıraya alır
			var probe: Node2D = bd._ground_nodes[6]
			probe.remove_meta("drawn")
			probe.visible = false
			bd.theme_index = 0
			bd._prev_index = 0
			bd.prewarm(6)
			phase = 2
			t = 0.0
		2:
			if t < 0.4:
				return false
			var probe: Node2D = m.backdrop._ground_nodes[6]
			if not probe.has_meta("drawn") or not probe.visible or probe.modulate.a > 0.001:
				_fail("prewarm katmanı görünmez çizmedi")
			# segments: pişirme ve ekran dışı
			var sg = m.segments
			sg.clear()
			sg.world_override = 1
			sg.add_pillar(300.0, 600.0, 280.0)
			sg.add_pillar(5000.0, 600.0, 280.0)
			sg.queue_redraw()
			phase = 3
			t = 0.0
		3:
			if t < 0.2:
				return false
			var sg = m.segments
			var near: Dictionary = sg.pillars[0]
			var far: Dictionary = sg.pillars[1]
			if not near.has("gfx"):
				_fail("görünen geçit üretilmedi")
			else:
				var baked := false
				for half in near["gfx"]:
					for k in ["bake0", "bake1", "bake2"]:
						if half.has(k):
							baked = true
							_check_tris(half[k], "geçit " + k)
				if not baked:
					_fail("geçit pişirilmedi")
			if far.has("gfx"):
				_fail("ekran dışındaki geçit üretildi")
			sg.clear()
			sg.world_override = -1
			# kar: tane sayısı
			if m.snow != null:
				m.snow.count = 30
			# crashlog arka plan yazımı
			m.crashlog.note("performans testi")
			phase = 4
			t = 0.0
		4:
			if t < 0.3:
				return false
			if m.snow != null and m.snow._flakes.size() != 30:
				_fail("kar tane sayısı uymadı")
			m.crashlog._wait_bg()
			var txt := FileAccess.get_file_as_string("user://crumbs.txt")
			if not txt.contains("performans testi"):
				_fail("crashlog arka planda yazmadı")
			m.crashlog.mark_clean()
			txt = FileAccess.get_file_as_string("user://crumbs.txt")
			if not txt.strip_edges().ends_with("CLEAN"):
				_fail("temiz kapanış yazılmadı")
			print("PERFORMANS PASS" if ok else "PERFORMANS FAIL")
			return true
	return false
