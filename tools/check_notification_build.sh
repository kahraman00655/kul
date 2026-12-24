#!/bin/sh
# CI: derlenen APK/AAB içinde bildirim eklentisi gerçekten var mı, istenmeyen izinler çıkarıldı mı?
# Kullanım: sh tools/check_notification_build.sh build/kul.apk [aapt2 yolu]
#           sh tools/check_notification_build.sh build/kul.aab
# Eksik/fazla bir şey varsa ::error:: yazar ve 1 ile çıkar (derleme durur).
set -eu
F="$1"
AAPT="${2:-}"
fail() { echo "::error::check_notification_build ($F): $1"; exit 1; }
[ -s "$F" ] || fail "dosya yok"

case "$F" in
	*.aab) PRE="base/"; MAN="base/manifest/AndroidManifest.xml"; RES="base/resources.pb" ;;
	*) PRE=""; MAN="AndroidManifest.xml"; RES="resources.arsc" ;;
esac
LIST=$(unzip -Z1 "$F")

# 1) Eklentinin Java sınıfları dex içinde (R8/proguard sınıfı silmiş ya da .aar eklenmemişse burada yakalanır)
DEX=$(echo "$LIST" | grep -E "^${PRE}(dex/)?classes[0-9]*\.dex$" || true)
[ -n "$DEX" ] || fail "dex dosyası bulunamadı"
for c in NotificationSchedulerPlugin NotificationReceiver BootReceiver; do
	found=0
	for d in $DEX; do
		if unzip -p "$F" "$d" | grep -a -q "Lorg/godotengine/plugin/notification/${c};"; then found=1; break; fi
	done
	[ "$found" = 1 ] || fail "dex içinde org.godotengine.plugin.notification.${c} yok (bildirim eklentisi pakete girmemiş)"
done

# 2) Manifest: v2 eklenti kaydı, alıcı, POST_NOTIFICATIONS var; tam zamanlı alarm / pil muafiyeti YOK
MTXT=$( {
	if [ -n "$AAPT" ]; then "$AAPT" dump xmltree --file "$MAN" "$F" 2> /dev/null || true; fi
	unzip -p "$F" "$MAN" | iconv -f UTF-16LE -t UTF-8 -c 2> /dev/null || true
	unzip -p "$F" "$MAN" | tr -c '[:print:]' '\n'
} )
for k in "org.godotengine.plugin.v2.NotificationSchedulerPlugin" "org.godotengine.plugin.notification.NotificationReceiver" "android.permission.POST_NOTIFICATIONS"; do
	echo "$MTXT" | grep -q "$k" || fail "manifestte '$k' yok"
done
for k in "android.permission.SCHEDULE_EXACT_ALARM" "android.permission.USE_EXACT_ALARM" "android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"; do
	if echo "$MTXT" | grep -q "$k"; then fail "manifestte istenmeyen izin var: $k (addons/ashbound_android açık mı?)"; fi
done

# 3) Oyunun bildirim simgesi kaynak tablosunda (yol kısaltılsa da ad tabloda kalır)
unzip -p "$F" "$RES" | grep -a -q "ic_ashbound_notification" || fail "kaynaklarda ic_ashbound_notification simgesi yok"
echo "Bildirim eklentisi paketi doğrulandı: $F"
