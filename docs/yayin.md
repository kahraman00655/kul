# Kül — Play Store yayın kontrol listesi

Bu liste, oyunu Google Play'e çıkarmak için kalan işleri sırayla gösterir.
"Ahmet" yazan maddeler hesap ve karar gerektirdiği için senin elinde.

## 1. Hesaplar ve kararlar (Ahmet)
- [ ] **Google Play Console** geliştirici hesabı (tek seferlik 25 USD). Kişisel hesaplarda yayından önce 12 test kullanıcısıyla 14 gün kapalı test şartı olabilir; Console'da kontrol et.
- [ ] **Paket adı**: şu an geçici `com.kuloyun.kul`. Yayından sonra değiştirilemez. Örnek: `com.<senin-adın>.kul`.
- [ ] **AdMob** hesabı (ödüllü reklam için). Uygulama kimliği ve ödüllü reklam birimi kimliği gerekir.
- [ ] **Gizlilik politikası** için herkese açık bir adres (taslak: `docs/gizlilik.md`; GitHub Pages veya Google Sites'ta yayınlanabilir).

## 2. Teknik (Claude yapabilir, hesap bilgileri gelince)
- [ ] **Godot sürümünü yükselt** (4.5 veya üstü) ve **gradle derlemeye** geç. Google Play yeni uygulamalarda güncel hedef API seviyesini (Android 16 / API 36) istiyor; Godot 4.3'ün hazır şablonu bunu karşılamıyor.
- [ ] **Release imza anahtarı** oluştur, GitHub Secrets'a koy; CI'da `.aab` (App Bundle) üret.
- [ ] **Google Play Billing** eklentisini ekle (godot-sdk-integrations/godot-google-play-billing). `scripts/services.gd` içindeki "GERÇEK" satırlarını bağla. Ürün kimlikleri `scripts/progress.gd` → `IAP` ile Console'dakiler aynı olmalı:
  - `kor_500`, `kor_1500`, `kor_4000` (tüketilebilir)
  - `pass_premium` (tek seferlik)
- [ ] **AdMob** eklentisini ekle, ödüllü reklamı `services.gd` → `show_rewarded_ad` içinde göster.
- [ ] Test modunun release'te kapalı olduğunu doğrula (`OS.is_debug_build()`).

## 3. Play Console formları (Ahmet, metinler hazır)
- [ ] Mağaza sayfası metinleri: `docs/play-store.md`
- [ ] Ekran görüntüleri (en az 2, telefon dikey 1080×1920 önerilir) ve 512×512 simge, 1024×500 öne çıkan görsel
- [ ] İçerik derecelendirmesi anketi (şiddet yok, kumar yok → PEGI 3 / Herkes beklenir)
- [ ] Veri güvenliği formu: AdMob reklam kimliği topluyor; uygulama kendi sunucusuna veri göndermiyor
- [ ] Hedef kitle: 13 yaş altı hedeflenmiyorsa "13+" seç (çocuk hedefli olursa reklam kuralları ağırlaşır)
- [ ] Uygulama içi satın alma ve reklam içerir işaretleri

## 4. Çıkış sırası
1. İç test (sadece sen) → 2. Kapalı test (arkadaşlar) → 3. Üretim
