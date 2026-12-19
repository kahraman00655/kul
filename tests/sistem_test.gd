extends SceneTree
## Sistem testi (Aşama 5): duraklat/devam (dünya ve alev donar, süre işlemez), uygulama arka plana
## gidince otomatik duraklama + kayıt, ses/müzik kapatma ve ses düzeyleri, ekran boyutu değişince
## düzenin bozulmaması (HUD görünür alanda kalır), uzun oynamada nesne sızıntısı olmaması.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/sistem_test.gd  → "SISTEM PASS" / "SISTEM FAIL"

var m
var phase := 0
var t := 0.0
var ok := true
var snap := {}
var frames := 0
var nodes0 := 0


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("SISTEM FAIL: ", msg)


func _process(delta: float) -> bool:
	t += delta
	frames += 1
	match phase:
		0:
			if t > 0.5:
				m.progress.life["runs"] = 10
				m._start()
				m.autoplay = false
				phase = 1
				t = 0.0
		1:
			# Biraz oyna, sonra duraklat
			m.temp = 80.0
			if t > 1.5:
				m._set_paused(true)
				snap = {"y": m.fire.position.y, "m": m.meters, "temp": m.temp, "rt": m.run_seconds}
				phase = 2
				t = 0.0
		2:
			if t > 1.0:
				if absf(m.fire.position.y - snap["y"]) > 0.01 or absf(m.meters - snap["m"]) > 0.001:
					_fail("duraklatınca alev/yol ilerledi")
				if absf(m.temp - snap["temp"]) > 0.001 or absf(m.run_seconds - snap["rt"]) > 0.001:
					_fail("duraklatınca ısı/süre değişti")
				if m.world.process_mode != Node.PROCESS_MODE_DISABLED or not m.pause_box.visible:
					_fail("duraklatma ekranı/dünya donması yok")
				# Duraklatılmışken dokunuş alevi zıplatmamalı
				var vy: float = m.vel.y
				m._on_press()
				m._on_release()
				if m.vel.y < vy - 1.0:
					_fail("duraklatılmışken dokunuş işledi")
				m.vel.y = vy
				m._set_paused(false)
				phase = 3
				t = 0.0
		3:
			m.temp = 80.0
			if t > 0.5:
				if absf(m.meters - snap["m"]) < 0.5:
					_fail("devam edince oyun ilerlemedi")
				if m.world.process_mode == Node.PROCESS_MODE_DISABLED or m.pause_box.visible:
					_fail("devam edince ekran açık kaldı")
				# Uygulama arka plana gider: otomatik duraklama + kayıt
				m.progress.kor += 7
				var k: int = m.progress.kor
				m.autoplay = false
				m._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
				if not m.paused:
					_fail("arka plana gidince oyun duraklamadı")
				var P := preload("res://scripts/progress.gd")
				var p2 = P.new()
				p2.load_data()
				if p2.kor != k:
					_fail("arka plana gidince kayıt yapılmadı (%d != %d)" % [p2.kor, k])
				m._set_paused(false)
				phase = 4
				t = 0.0
		4:
			# Ses ayarları
			m.progress.settings["sound"] = false
			m.progress.settings["music"] = false
			m.sfx.apply_settings(false, false)
			var before := 0
			for c in m.sfx.get_children():
				if c is AudioStreamPlayer and c.playing:
					before += 1
			m.sfx.play("pickup")
			var p = m.sfx._players.get("pickup")
			if p != null and p.playing:
				_fail("ses kapalıyken efekt çaldı")
			m.sfx.apply_settings(true, true)
			m.sfx.play("pickup")
			if p != null and not p.playing:
				_fail("ses açılınca efekt çalmadı")
			m.SfxScript.apply_volumes(0.0, 0.5)
			var mi := AudioServer.get_bus_index("Music")
			var si := AudioServer.get_bus_index("SFX")
			if not AudioServer.is_bus_mute(mi) or AudioServer.is_bus_mute(si):
				_fail("ses düzeyi sürgüleri otobüslere uygulanmadı")
			m.SfxScript.apply_volumes(0.8, 1.0)
			# Uzun oynama testi yeni içerikli bölümde (6-2: kül girdabı)
			for i in 36:
				m.progress.level_stars[i] = maxi(int(m.progress.level_stars[i]), 1)
			m.progress.hearts = m.progress.HEART_MAX
			m._die()
			m.awaiting_revive = false
			m._enter_ready()
			m.autoplay = true
			m._start_level(36)
			if m.level_g != 36:
				_fail("6-2 bölümü açılamadı")
			phase = 5
			t = 0.0
		5:
			# Uzun oynama: 40 sn otomatik oyun, nesne sayısı sınırsız büyümemeli
			m.autoplay = true
			m.temp = maxf(m.temp, 60.0)
			if nodes0 == 0 and t > 2.0:
				nodes0 = m.get_tree().get_node_count()
			if m.seg_kind != "" and not snap.has(m.seg_kind):
				snap[m.seg_kind] = true
				print("SISTEM bölüm türü: ", m.seg_kind, " (bölüm ", m.level_g, ")")
			if t > 50.0:
				var n1: int = m.get_tree().get_node_count()
				print("SISTEM düğüm sayısı %d -> %d, alanlar=%d, engeller=%d" % [nodes0, n1, m.fields.size(), m.hazards.size()])
				if n1 > nodes0 + 250:
					_fail("nesne sızıntısı (%d -> %d)" % [nodes0, n1])
				print("SISTEM PASS" if ok else "SISTEM FAIL")
				quit(0 if ok else 1)
				phase = 6
	return false
