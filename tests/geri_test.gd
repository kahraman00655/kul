extends SceneTree
## 2.13 Geri tuşu testi: oyun içinde Geri durdurur/devam ettirir (oyun kapanmaz), menü paneli
## açıkken paneli kapatır, ana ekranda ilk basış çıkmaz (uyarı), ayar quit_on_go_back kapalı.
## Çalıştırma: godot --headless --fixed-fps 60 -s res://tests/geri_test.gd  → "GERI PASS" / "GERI FAIL"

var m
var phase := 0
var t := 0.0
var ok := true


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _fail(msg: String) -> void:
	ok = false
	print("GERI FAIL: ", msg)


func _process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.5:
				if bool(ProjectSettings.get_setting("application/config/quit_on_go_back", true)):
					_fail("quit_on_go_back açık: Geri oyunu birden kapatır")
				# Ana ekran: ilk basış çıkmamalı
				m.menu.close()
				m._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
				m.progress.life["runs"] = 10
				m._start()
				m.autoplay = false
				phase = 1
				t = 0.0
		1:
			m.temp = 80.0
			if t > 1.0:
				m._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
				if not m.paused:
					_fail("oyunda Geri durdurmadı")
				m._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
				if m.paused:
					_fail("duraklatılmışken Geri devam ettirmedi")
				m._quit_run()
				phase = 2
				t = 0.0
		2:
			if t > 1.5:
				m.menu.open_panel("settings")
				m._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
				if m.menu.is_open():
					_fail("menü paneli Geri ile kapanmadı")
				print("GERI PASS" if ok else "GERI FAIL")
				quit(0 if ok else 1)
				phase = 3
	return false
