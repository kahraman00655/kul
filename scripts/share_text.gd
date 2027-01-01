extends RefCounted
## 2.13: Android'in kendi "Paylaş" menüsü (ACTION_SEND, düz metin). Ek eklenti yok:
## Godot 4.4+ JavaClassWrapper + yerleşik AndroidRuntime eklentisi. Lambda kullanılmaz
## (4.7.2 kapanış çökmesi, bkz. kapanis_test).

const STORE_URL := "https://play.google.com/store/apps/details?id=com.kahramangames.ashbound"


## Paylaşım menüsünü açar; açılamazsa false döner (masaüstü, eski cihaz)
static func share(text: String, title := "ASHBOUND") -> bool:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return false
	var rt: Object = Engine.get_singleton("AndroidRuntime")
	if rt == null:
		return false
	var activity: Object = rt.call("getActivity")
	var intent_cls: Object = JavaClassWrapper.wrap("android.content.Intent")
	if activity == null or intent_cls == null:
		return false
	var intent: Object = intent_cls.call("Intent")
	if intent == null:
		return false
	intent.call("setAction", intent_cls.get("ACTION_SEND"))
	intent.call("putExtra", intent_cls.get("EXTRA_TEXT"), text)
	intent.call("setType", "text/plain")
	var chooser: Object = intent_cls.call("createChooser", intent, title)
	activity.call("startActivity", chooser if chooser != null else intent)
	return true


## Mesajın sonuna mağaza bağlantısı ekler
static func with_link(text: String) -> String:
	return text + "\n" + STORE_URL
