#!/bin/sh
# CI: Godot'nun kurduğu android/build/build.gradle dosyasına Firebase (google-services + Crashlytics) eklentilerini ekler.
# Godot'nun gradle şablonu değişirse sessizce bozuk bir paket çıkmasın diye her adım denetlenir:
#  - dosya yoksa ya da beklenen Android uygulama yapısı yoksa derleme DURUR (hata kodu 1)
#  - şablon kendi buildscript bloğunda bu eklentileri zaten taşıyorsa tekrar eklenmez
#  - yazdıktan sonra sonuç yeniden denetlenir
# Sürümler tek yerde: Firebase eklentisini güncellerken export_presets.cfg içindeki crashlytics_version ile aynı tut.
set -eu
P="${1:-android/build/build.gradle}"
GMS_VER="4.4.4"
CRASH_GRADLE_VER="3.0.6"
CRASH_VER="20.1.0"

fail() { echo "::error::patch_gradle: $1"; exit 1; }

[ -f "$P" ] || fail "$P bulunamadı (önce --install-android-build-template çalışmalı)"
if grep -q "firebase-crashlytics-gradle" "$P"; then echo "build.gradle zaten yamalı"; exit 0; fi
# Beklenen şablon yapısı: Android uygulama eklentisi ve android { } bloğu
grep -qE "com\.android\.application" "$P" || fail "şablonda com.android.application yok; Godot gradle şablonu değişmiş, yamayı gözden geçir"
grep -qE "^android[[:space:]]*\{" "$P" || fail "şablonda 'android {' bloğu yok; yamayı gözden geçir"
# Şablon plugins { } kullanıyorsa buildscript dosyanın en başında olmalı (Gradle kuralı) — biz başa ekliyoruz.
if grep -qE "^buildscript[[:space:]]*\{" "$P"; then
	echo "::warning::patch_gradle: şablonda zaten bir buildscript bloğu var; ikinci blok başa ekleniyor (Gradle ikisini birleştirir)"
fi

{
cat <<HEAD
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath 'com.google.gms:google-services:${GMS_VER}'
        classpath 'com.google.firebase:firebase-crashlytics-gradle:${CRASH_GRADLE_VER}'
    }
}

HEAD
cat "$P"
cat <<TAIL

// Firebase: yerel .aar dosyalarının bağımlılıkları geçişli gelmez; motor (NDK) çökmeleri için ekle
dependencies {
    implementation 'com.google.firebase:firebase-crashlytics:${CRASH_VER}'
    implementation 'com.google.firebase:firebase-crashlytics-ndk:${CRASH_VER}'
}
apply plugin: 'com.google.gms.google-services'
apply plugin: 'com.google.firebase.crashlytics'
TAIL
} > "$P.new"
mv "$P.new" "$P"
# Sonuç denetimi
for k in "com.google.gms:google-services" "firebase-crashlytics-gradle" "apply plugin: 'com.google.firebase.crashlytics'" "firebase-crashlytics-ndk"; do
	grep -q "$k" "$P" || fail "yama sonrası '$k' bulunamadı"
done
echo "build.gradle Firebase için yamalandı (google-services $GMS_VER, crashlytics $CRASH_VER)"
