@tool
extends EditorPlugin
## Android dışa aktarımında birleşik manifestten istenmeyen izinleri çıkarır.
## Notification Scheduler eklentisinin .aar manifesti tam zamanlı alarm ve pil iyileştirme
## muafiyeti izinlerini ister; oyun ikisini de kullanmaz (Play politikası: gerekmeyen hassas izin olmasın).
## Bildirim yine çalışır: eklenti tam zamanlı alarm izni yoksa kendiliğinden yaklaşık alarm kurar.
## CI, APK/AAB içinde bu izinler kalırsa derlemeyi durdurur (.github/workflows/android.yml).

const REMOVED_PERMISSIONS := [
	"android.permission.SCHEDULE_EXACT_ALARM",
	"android.permission.USE_EXACT_ALARM",
	"android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS",
]

var _exp: AndroidManifestCleaner


func _enter_tree() -> void:
	_exp = AndroidManifestCleaner.new()
	add_export_plugin(_exp)


func _exit_tree() -> void:
	if _exp:
		remove_export_plugin(_exp)
		_exp = null


class AndroidManifestCleaner extends EditorExportPlugin:
	func _get_name() -> String:
		return "AshboundAndroid"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		var s := ""
		for p in REMOVED_PERMISSIONS:
			s += "\t<uses-permission android:name=\"%s\" tools:node=\"remove\" />\n" % p
		return s
