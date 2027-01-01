extends SceneTree
## 2.11 kapanış çökmesi testi (Crashlytics SIGABRT "pthread_mutex_lock called on a destroyed mutex").
## Godot 4.7.2'de bir GDScript lambda'sı kendi betiğinden uzun yaşarsa (ör. reklam eklentisinin
## statik değişkeninde ya da bir eklenti tekil nesnesinin sinyalinde kalırsa) uygulama kapanırken
## motor silinmiş bir kilidi kullanıp çöküyordu. Bu test:
##  1) admob_bridge.gd ve crashlog.gd içinde lambda (func( ... ) kalmadığını,
##  2) köprünün eklentiye verdiği geri çağrıların yöntem (lambda değil) olduğunu,
##  3) _exit_tree sonrası eklenti statiklerinde bizim geri çağrımız kalmadığını denetler.
## Çalıştırma: godot --headless -s res://tests/kapanis_test.gd  → "KAPANIS PASS" / "KAPANIS FAIL"

var ok := true


func _fail(msg: String) -> void:
	ok = false
	print("KAPANIS FAIL: ", msg)


func _no_lambda(path: String) -> void:
	var src := FileAccess.get_file_as_string(path)
	var rx := RegEx.create_from_string("\\bfunc\\s*\\(")
	for m in rx.search_all(src):
		var line := src.substr(0, m.get_start()).count("\n") + 1
		_fail("%s:%d lambda var (eklentiye/tekil nesneye verilmemeli)" % [path, line])


func _initialize() -> void:
	_no_lambda("res://scripts/admob_bridge.gd")
	_no_lambda("res://scripts/crashlog.gd")
	var b: Node = load("res://scripts/admob_bridge.gd").new()
	# Başlatma dinleyicisi: MobileAds statiğine konan geri çağrı yöntem olmalı
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = b._on_ads_ready
	if listener.on_initialization_complete.get_method() != &"_on_ads_ready":
		_fail("başlatma geri çağrısı yöntem değil")
	MobileAds._current_on_initialization_complete_listener = listener
	UserMessagingPlatform._on_privacy_options_form_dismissed_callback = b._on_privacy_dismissed
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = b._on_rw_loaded.bind("kor")
	if cb.on_ad_loaded.get_method() != &"_on_rw_loaded":
		_fail("ödüllü yükleme geri çağrısı yöntem değil")
	b._exit_tree()   # ağaçtan çıkış: eklenti statikleri temizlenmeli
	if MobileAds._current_on_initialization_complete_listener != null:
		_fail("MobileAds dinleyicisi kapanışta temizlenmedi")
	if UserMessagingPlatform._on_privacy_options_form_dismissed_callback != null:
		_fail("UMP geri çağrısı kapanışta temizlenmedi")
	b.free()
	print("KAPANIS PASS" if ok else "KAPANIS FAIL")
	quit(0 if ok else 1)
