# Ashbound: Son Kıvılcım

Tek dokunuşla oynanan, sönmemeye çalışan bir alevin bölüm bölüm macerası.
Google Play: `com.kahramangames.ashbound` (kapalı test "Alpha").

- Motor: Godot 4.7.2, GDScript, GL Compatibility, dikey 720x1280
- Sürüm bilgisi tek yerde değil: `export_presets.cfg` (version/code + version/name, iki ön ayar) ve `project.godot` (config/version) birlikte güncellenir
- Diller: Türkçe (kaynak), İngilizce (`scripts/lang.gd`), Almanca, İspanyolca, Portekizce, Rusça, Endonezce (`scripts/lang_*.gd`). Her yeni metin 6 çeviriye de eklenir.

## Klasörler
- `scripts/` oyunun bütün kodu. Sahne ağacı kodla kurulur (`scripts/main.gd` giriş noktası).
- `tests/` başsız (headless) testler, hepsi CI'da çalışır.
- `addons/admob` Poing Studios AdMob eklentisi (MIT). `addons/godotx_firebase` Firebase Crashlytics eklentisi.
- `android/` debug anahtarı (yalnızca test APK'sı için), Firebase .aar dosyaları, uyarlanabilir simgeler.
- `tools/patch_gradle.sh` CI'da Godot gradle şablonuna Firebase eklentilerini ekler ve şablonu denetler.
- `docs/` mağaza metinleri, gizlilik politikası, yayın notları, analitik planı.

## Derleme (GitHub Actions, `.github/workflows/android.yml`)
Her `main` gönderiminde:
1. Bütün testler ve otomatik oynanış (betik hatası olursa durur).
2. **Test APK'sı** (`Android` ön ayarı): yalnızca arm64, `testmode` özelliği açık = Google'ın TEST reklam birimleri.
   Depodaki sabit `android/debug.keystore` ile imzalanır ki yeni APK eskisinin üzerine kurulabilsin. Play'e GİTMEZ.
3. **Play paketi AAB** (`Android AAB` ön ayarı): arm64 + armeabi-v7a, `testmode` yok = gerçek reklam birimleri.
   Yükleme anahtarı depoda değil, GitHub sırlarında: `RELEASE_KEYSTORE_B64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEYSTORE_ALIAS`.
   CI şunları denetler, biri tutmazsa AAB yayınlanmaz: testmode kapalı, debug anahtarıyla imzalı değil, iki mimari var, Crashlytics var, Crashlytics sürümleri eşleşiyor.
4. İkisi de `build-N` ön sürümüne eklenir.

`export_presets.cfg` içindeki `exclude_filter` yalnızca oyun veri paketini (PCK) etkiler: `google-services.json` ve
`addons/godotx_firebase/*` PCK'ya girmez ama Firebase eklentisi onları dışa aktarım sırasında gradle tarafına koyar
(son AAB'de `libcrashlytics.so` var, CI bunu denetler).

## Yerelde test
```
godot --headless --fixed-fps 60 -s res://tests/kapi_test.gd      # "KAPI PASS"
godot --headless --fixed-fps 60 -- --autoplay --finale-test       # otomatik oynanış
```

## Lisanslar
- Godot Engine: MIT
- Outfit yazı tipi: SIL Open Font License 1.1 (`fonts/LICENSE_FONT`)
- Poing Studios AdMob eklentisi: MIT (`addons/admob/LICENSE`)
- godotx_firebase eklentisi: MIT (`addons/godotx_firebase/LICENSE`)
- Oyun kodu, çizimler (kodla çiziliyor) ve sesler (kodla üretiliyor): Kahraman Games
