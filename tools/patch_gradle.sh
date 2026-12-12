#!/bin/sh
# CI: Godot'nun kurduğu android/build/build.gradle dosyasına Firebase (google-services + Crashlytics) eklentilerini ekler.
set -e
P="${1:-android/build/build.gradle}"
if grep -q "firebase-crashlytics-gradle" "$P"; then echo "build.gradle zaten yamalı"; exit 0; fi
{
cat <<'HEAD'
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath 'com.google.gms:google-services:4.4.4'
        classpath 'com.google.firebase:firebase-crashlytics-gradle:3.0.6'
    }
}

HEAD
cat "$P"
cat <<'TAIL'

// Firebase: yerel .aar dosyalarının bağımlılıkları geçişli gelmez; motor (NDK) çökmeleri için ekle
dependencies {
    implementation 'com.google.firebase:firebase-crashlytics:20.1.0'
    implementation 'com.google.firebase:firebase-crashlytics-ndk:20.1.0'
}
apply plugin: 'com.google.gms.google-services'
apply plugin: 'com.google.firebase.crashlytics'
TAIL
} > "$P.new"
mv "$P.new" "$P"
echo "build.gradle Firebase için yamalandı"
