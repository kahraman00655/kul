# Kül (Ash) — prototip v0.6

Karanlık ve rüzgârlı bir dünyada sönmemeye çalışan küçük bir ateş. Godot 4.3+ (GDScript), Android hedefli, dikey ekran.

## Bu sürümde olanlar (1. adım)
- Sıcaklık sistemi (0–100): sürekli düşer, mesafe arttıkça daha hızlı düşer. 0 olunca sönersin.
- Kısa dokunuş: küçük sıçrama. Basılı tutma: güçlü ama yana savuran yükseliş.
- Kuru odun: +17° ve +10 puan. Islak odun: -14° ama +30 puan.
- Yere düşersen ıslak zemin seni hızla soğutur.
- Alev sıcaklığa göre büyür, parlar, soğuyunca küçülüp titrer. Sönünce kül parçacıkları.
- Skor = mesafe (m) + odun bonusu. En iyi skor cihaza kaydedilir. Titreşim geri bildirimi.

## 2. adımda eklenenler
- **Yağmur bölgesi:** içindeyken saniyede ek 9° kayıp, alev cızırdar ve buhar çıkar.
- **Güçlü rüzgâr:** bölge içinde seni yukarı ya da aşağı (biraz da geriye) savurur. Yön, bölgenin tepesindeki okla gösterilir. Alev ve kıvılcımlar rüzgâra eğilir.
- **Soğuk hava akımı:** inip çıkan buz kristali. Çarparsan ani -20°, alev bir an mavileşip büzülür.
- Engeller 12 m'den sonra başlar, mesafe arttıkça sıklaşır ve güçlenir.
- **Sönme:** küller savrulur, ince duman yükselir, geride yavaşça kararan küçük bir kor kalır.
- **Sesler** (hepsi kodla üretiliyor, dosya yok): sürekli çıtırtı (sıcaklığa göre), rüzgâr uğultusu, yağmur, parlama, odun tutuşması, ıslak tıslama, buz çınlaması, sönme. İleride gerçek kayıtlarla değiştirilebilir (`scripts/sfx.gd`).

## v0.3: görünüm
- Katmanlı arka plan: gökyüzü, ay, yıldızlar, üç kat kayan siluet, sis, kenar gölgesi (`scripts/backdrop.gd`).
- Her 300 m'de değişen 4 dünya: **Orman** (ateş böcekleri), **Bozkır** (toz), **Karlı Dağ** (kar), **Harabe** (kor parçaları).
- Alev renkleri: Klasik, Altın (200), Mavi (400), Mor (700). Başlangıç ekranından seçilir (`scripts/picker.gd`).
- Outfit yazı tipi (`fonts/`, SIL Open Font License), uzun yazılar satır kaydırıyor, çentikli ekranlarda üst bilgi güvenli alana iniyor.

## v0.4: ilerleme (3. adım)
- **Kor Puanı:** her tur sonunda skor/8 kadar Kor kazanılır. Toplam kazanca göre Kor seviyesi yükselir.
- **Yükseltmeler** (5'er seviye): Sıcak başlangıç (+10° en yüksek sıcaklık), Yavaş soğuma (-%6 kayıp), İyi odun (daha az ıslak odun, kuru odun +1.5°), Rüzgâr direnci (-%10 itiş).
- **Anılar:** 250 / 600 / 1000 / 1500 skora ulaşınca turda parlayan bir anı parçası düşer. Toplayınca Altın, Mavi, Mor alev ve Kıvılcım yağmuru açılır. Kaçırırsan sonraki turda yine çıkar.
- **Görevler:** her gün ve her hafta değişen görev (+60 / +200 Kor). İlerleme `scripts/progress.gd` içinde.
- Kayıt dosyası: `user://kul_save.cfg` (eski rekor ve açılmış alevler korunur).

## v0.5: mağaza ve yayın hazırlığı (4. adım)
- **Güçler** (Kor ile): Sıcaklık kalkanı (ilk 2 soğuk darbeyi engeller), Rüzgâr yavaşlatma, Sönmeme koruması (sönünce 60° ile devam). İlk koruma hediye.
- **Sönünce devam:** koruma kullan ya da ödüllü reklam izle (turda bir kez).
- **Mağaza:** güçler, günde 3 kez reklamla +30 Kor, Kor paketleri.
- **Kor Yolu:** 25 kademe, her turun skoru ilerletir; ücretsiz ve premium ödüller, son premium ödül Zümrüt alev.
- Reklam ve satın alma şimdilik **test modunda** (`scripts/services.gd`): ödeme alınmaz. Gerçek bağlantı için `docs/yayin.md`.
- Play Store metinleri `docs/play-store.md`, gizlilik politikası taslağı `docs/gizlilik.md`.

## v0.6: his ve derinlik
- Toplama hissi (sarsıntı, kıvılcım, alev şişmesi), düşük sıcaklıkta kırmızı uyarı ve kalp atışı.
- Yakıtlar (`scripts/wood.gd`): Odun +17°, Kuru +27°, Islak +9° (yağmurda), Kömür +45°, Reçine +35° ve 2.5 sn soğumama.
- Güçlendiriciler (`scripts/powerup.gd`): Koruma, Mıknatıs, Yavaşlatma, Anlık ısı.
- Yeni yükseltmeler: Toplama alanı, Karanlıkta görüş. İlerledikçe ekran kararıyor.
- 6 biyom: Orman, Bozkır, Çöl, Bataklık, Karlı Dağ, Harabe; her birinin tehlike ağırlıkları `scripts/backdrop.gd` → THEMES.
- 12 başarım, kişisel en iyi 10 skor, ilk turda oklu öğretici (`scripts/tuthint.gd`).

Tüm denge değerleri `scripts/main.gd` dosyasının başında (`GRAVITY`, `DECAY_BASE`, `DRY_HEAT` ...).

## Bilgisayarda çalıştırma
1. https://godotengine.org/download adresinden Godot 4.3 veya üstünü indir (Standard sürüm).
2. Godot'yu aç → **Import** → bu klasördeki `project.godot` dosyasını seç.
3. **F5** ile oyna. Fare tıklaması = dokunuş, boşluk tuşu da çalışır.

## APK alma
**Yol A — GitHub (önerilen, kurulum yok):** Proje bir GitHub deposuna konursa `.github/workflows/android.yml` her push'ta APK derler. Actions sekmesinde son çalıştırmayı aç, en altta **kul-apk** dosyasını indir, telefona at ve kur ("bilinmeyen kaynaklar" izni gerekir).

**Yol B — Kendi bilgisayarında:**
1. Godot'da **Editor → Manage Export Templates → Download and Install**.
2. Android Studio'yu kur (Android SDK için). Godot'da **Editor Settings → Export → Android** altında SDK yolunu ver; debug keystore'u Godot kendisi oluşturur.
3. **Project → Export → Android → Export Project** ile `kul.apk` oluştur.

Play Store'a yüklemek için ileride AAB + kendi imza anahtarın gerekecek (4. adım). Paket adı şimdilik `com.kuloyun.kul`; yayından önce kalıcı bir ad seçmelisin, sonradan değiştirilemez.

## Dosyalar
- `scripts/main.gd` — oyun döngüsü, fizik, sıcaklık, odun üretimi, arayüz
- `scripts/fire.gd` — alevin çizimi, parıltı, kıvılcımlar, külleşme
- `scripts/wood.gd` — kuru/ıslak odun
- `scripts/hud.gd` — sıcaklık çubuğu
- `scripts/hazard.gd` — yağmur, rüzgâr ve soğuk akım bölgeleri
- `scripts/sfx.gd` — kodla üretilen sesler
- `scripts/progress.gd` — Kor, yükseltmeler, anılar, görevler, kayıt
- `scripts/menu.gd` — Yükseltmeler ve Görevler ekranları
- `scripts/shard.gd` — anı parçası
- `scripts/services.gd` — reklam ve satın alma (test modu)
