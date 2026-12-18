#!/bin/sh
# Crashlytics sürümü iki yerde yazılı: export_presets.cfg (Godot eklentisi) ve tools/patch_gradle.sh (gradle bağımlılığı).
# Farklı olurlarsa derleme başarılı görünüp çalışma anında çökebilir; bu yüzden CI burada durur.
set -eu
PRESET=$(grep -m1 '^firebase/crashlytics_version=' export_presets.cfg | sed 's/.*="\(.*\)"/\1/')
GRADLE=$(grep -m1 '^CRASH_VER=' tools/patch_gradle.sh | sed 's/.*="\(.*\)"/\1/')
echo "Crashlytics sürümü: export_presets=$PRESET patch_gradle=$GRADLE"
[ "$PRESET" = "$GRADLE" ] || { echo "::error::Crashlytics sürümleri farklı ($PRESET / $GRADLE)"; exit 1; }
