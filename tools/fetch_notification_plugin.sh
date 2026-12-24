#!/bin/sh
# CI: "Notification Scheduler" Godot eklentisini (MIT, github.com/godot-sdk-integrations/godot-notification-scheduler)
# projeye kurar ve editör eklentisi olarak açar. Yerelde/masaüstünde gerekmez: oyun kodu (scripts/notify.gd)
# eklenti yoksa hiçbir şey yapmaz.
#
# 1) Resmî sürüm arşivi indirilir: <repo>/releases/download/v6.0/NotificationSchedulerPlugin-Android-v6.0.zip
#    (adı eklentinin android/android-build.gradle.kts createAndroidArchive görevinden: <pluginNodeName>Plugin-Android-v<sürüm>.zip,
#     içi res/addons/NotificationSchedulerPlugin + res/addons/GMPShared)
# 2) İndirilemezse aynı etiket kaynaktan derlenir (gradle buildAndroidDebug/buildAndroidRelease).
# 3) Sonuç sıkı denetlenir: plugin.cfg, dışa aktarma betiği, debug+release .aar, .aar içinde eklenti sınıfı ve v2 meta-data.
#    Herhangi biri eksikse derleme DURUR (hata kodu 1).
# v6.0 Godot 4.7 için (common/config/godot.properties: godotVersion=4.7); v6.1 Godot 4.8 ister, kullanma.
set -eu
VER="${NOTIF_PLUGIN_VERSION:-6.0}"
REPO="${NOTIF_PLUGIN_REPO:-https://github.com/godot-sdk-integrations/godot-notification-scheduler}"
NAME="NotificationSchedulerPlugin"
ZIP="${NAME}-Android-v${VER}.zip"
CLS="org/godotengine/plugin/notification/NotificationSchedulerPlugin"
ROOT="$(pwd)"
TMP="$(mktemp -d)"

fail() { echo "::error::fetch_notification_plugin: $1"; exit 1; }
[ -f "$ROOT/project.godot" ] || fail "proje kökünde çalıştır"

dl() {
	if command -v curl > /dev/null 2>&1; then curl -fsSL --retry 3 --retry-delay 5 -o "$1" "$2"; else wget -q --tries=3 -O "$1" "$2"; fi
}

SRC=""
if dl "$TMP/$ZIP" "$REPO/releases/download/v${VER}/${ZIP}"; then
	mkdir -p "$TMP/zip"
	unzip -q "$TMP/$ZIP" -d "$TMP/zip" || fail "$ZIP açılamadı"
	CFG=$(find "$TMP/zip" -path "*/addons/${NAME}/plugin.cfg" | head -1)
	[ -n "$CFG" ] && SRC=$(dirname "$(dirname "$(dirname "$CFG")")")
	[ -n "$SRC" ] && echo "Bildirim eklentisi sürüm arşivinden: $ZIP" || echo "::warning::$ZIP içinde addons/${NAME} yok; kaynaktan derlenecek"
else
	echo "::warning::$ZIP indirilemedi; v${VER} kaynaktan derlenecek"
fi

if [ -z "$SRC" ]; then
	git clone -q --depth 1 --branch "v${VER}" "$REPO.git" "$TMP/src" || fail "kaynak klonlanamadı (v${VER})"
	( cd "$TMP/src/common" && chmod +x gradlew && ./gradlew buildAndroidDebug buildAndroidRelease --no-daemon -q ) || fail "kaynaktan derleme başarısız"
	SRC="$TMP/src/common/build/plugin/android"
	[ -f "$SRC/addons/${NAME}/plugin.cfg" ] || fail "derleme çıktısında addons/${NAME}/plugin.cfg yok ($SRC)"
	echo "Bildirim eklentisi kaynaktan derlendi (v${VER})"
fi

# Kur: addons/NotificationSchedulerPlugin + addons/GMPShared (+ varsa eklentinin varsayılan simgeleri)
mkdir -p "$ROOT/addons"
rm -rf "$ROOT/addons/${NAME}" "$ROOT/addons/GMPShared"
cp -R "$SRC/addons/${NAME}" "$ROOT/addons/"
[ -d "$SRC/addons/GMPShared" ] && cp -R "$SRC/addons/GMPShared" "$ROOT/addons/"
if [ -d "$SRC/assets/${NAME}" ]; then
	mkdir -p "$ROOT/assets/${NAME}"
	cp -R "$SRC/assets/${NAME}/." "$ROOT/assets/${NAME}/"
fi
rm -rf "$TMP"

# Denetim
D="$ROOT/addons/${NAME}"
grep -q "^version=\"${VER}\"" "$D/plugin.cfg" || fail "plugin.cfg sürümü ${VER} değil: $(grep '^version' "$D/plugin.cfg" || true)"
[ -f "$D/${NAME}.gd" ] || fail "${NAME}.gd (dışa aktarma eklentisi) yok"
grep -q "_get_android_libraries" "$D/${NAME}.gd" || fail "${NAME}.gd Android kütüphanesi eklemiyor"
[ -f "$ROOT/addons/GMPShared/GmpLogger.gd" ] || fail "addons/GMPShared/GmpLogger.gd yok (eklenti betikleri derlenmez)"
for v in debug release; do
	AAR="$D/bin/$v/${NAME}-$v.aar"
	[ -s "$AAR" ] || fail "$AAR yok"
	X="$(mktemp -d)"
	unzip -q -o "$AAR" classes.jar AndroidManifest.xml -d "$X" || fail "$AAR açılamadı"
	unzip -l "$X/classes.jar" | grep -q "${CLS}.class" || fail "$AAR içinde ${CLS} sınıfı yok"
	grep -q "org.godotengine.plugin.v2" "$X/AndroidManifest.xml" || fail "$AAR manifestinde Godot v2 eklenti kaydı yok"
	rm -rf "$X"
done
[ -f "$ROOT/assets/${NAME}/android/drawable/ic_ashbound_notification.xml" ] || fail "oyunun bildirim simgesi (assets/${NAME}/android/drawable) yok"

# Editör eklentisini aç (dışa aktarmada .aar ve alıcılar eklensin). Yerel project.godot'ta açık değildir.
PCFG="res://addons/${NAME}/plugin.cfg"
if ! grep -q "$PCFG" "$ROOT/project.godot"; then
	grep -q '^enabled=PackedStringArray(' "$ROOT/project.godot" || fail "project.godot'ta [editor_plugins] enabled satırı yok"
	sed -i "s#^enabled=PackedStringArray(\(.*\))#enabled=PackedStringArray(\1, \"${PCFG}\")#" "$ROOT/project.godot"
fi
grep -q "$PCFG" "$ROOT/project.godot" || fail "eklenti project.godot'ta açılamadı"
echo "Bildirim eklentisi hazır: v${VER} ($(grep '^enabled=' "$ROOT/project.godot"))"
