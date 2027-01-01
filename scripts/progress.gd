extends RefCounted
## Kalıcı ilerleme: Kor Puanı, yükseltmeler, anılar, görevler ve kayıt.

const SAVE_PATH := "user://kul_save.cfg"
const BACKUP_PATH := "user://kul_save.bak"
const TrailScript := preload("res://scripts/trail.gd")
const FireScript := preload("res://scripts/fire.gd")
const LevelsScript := preload("res://scripts/levels.gd")
const CompanionScript := preload("res://scripts/companion.gd")

## Yükseltmeler: her biri 5 seviye ("max" varsa o kadar). "cat": yükseltme panelindeki bölüm
const UPGRADES := [
	{"id": "start", "name": "Sıcak başlangıç", "desc": "Her seviye en yüksek sıcaklığı +10° artırır", "base": 40, "cat": "isi"},
	{"id": "decay", "name": "Yavaş soğuma", "desc": "Her seviye sıcaklık kaybını %6 azaltır", "base": 60, "cat": "isi"},
	{"id": "wood", "name": "İyi odun", "desc": "Islak odun azalır, kuru odun daha çok ısıtır", "base": 50, "cat": "isi"},
	{"id": "reach", "name": "Toplama alanı", "desc": "Her seviye yakıt toplama mesafesini %12 büyütür", "base": 50, "cat": "toplama"},
	{"id": "kor", "name": "Kor bereketi", "desc": "Her seviye kazandığın Kor'u %8 artırır", "base": 65, "cat": "toplama"},
	{"id": "wind", "name": "Rüzgâr direnci", "desc": "Her seviye rüzgârın itişini %10 azaltır", "base": 45, "cat": "ucus"},
	{"id": "sight", "name": "Karanlıkta görüş", "desc": "Her seviye karanlığın çevreni daraltmasını azaltır", "base": 55, "cat": "ucus"},
	{"id": "ability", "name": "Güneş ateşi", "desc": "Her seviye Güneş Patlaması %10 daha hızlı dolar", "base": 55, "cat": "ucus"},
	{"id": "power", "name": "Uzun güç", "desc": "Her seviye güçlendiricilerin süresini %15 uzatır", "base": 55, "cat": "destek"},
	{"id": "buddy", "name": "Kıvılcım yoldaşı", "desc": "Yanında uçan kıvılcım yakındaki odunu sana getirir. Her seviye daha sık ve daha uzaktan", "base": 70, "cat": "destek"},
	{"id": "revive", "name": "Küllerden doğuş", "desc": "Her bölümde bir kez reklamsız, ücretsiz devam (75° ile dön)", "base": 70, "cat": "destek", "max": 1},
]
## Yükseltme paneli bölümleri: [anahtar, başlık]
const UPGRADE_CATS := [["isi", "Isı"], ["toplama", "Toplama"], ["ucus", "Uçuş"], ["destek", "Destek"]]
## Alev seviyesi hesabı eski 8 yükseltmenin tavanıyla kalır: yeni yükseltmeler eski oyuncunun alevini küçültmez
const UPG_FIRE_CAP := 40
## Kayıt sürümü: 2 = görevlerde "id", bölüm sayaçları (lv_life), yeni yükseltmeler
const SAVE_VER := 2
const MAX_LEVEL := 5

## Anılar: bu skora ulaşınca turda bir anı parçası düşer, toplayınca alev görünümü açılır
const MEMORIES := [
	{"score": 250, "skin": 1, "name": "Altın alev"},
	{"score": 600, "skin": 2, "name": "Mavi alev"},
	{"score": 1000, "skin": 3, "name": "Mor alev"},
	{"score": 1500, "skin": 4, "name": "Kıvılcım yağmuru"},
]

## Görev şablonları. "run": tek turda, "sum": turlar boyunca toplam
## "mode": "level" olanlar macera (bölüm) görevleridir; istatistikleri main._complete_level yazar
const CHALLENGES := [
	{"id": "dist", "fmt": "Bir turda %d m git", "stat": "meters", "kind": "run", "day": 250, "week": 700},
	{"id": "rain", "fmt": "Bir turda yağmurda %d m git", "stat": "rain_m", "kind": "run", "day": 40, "week": 120},
	{"id": "nowet", "fmt": "Hiç ıslak odun almadan %d skor yap", "stat": "nowet_score", "kind": "run", "day": 200, "week": 550},
	{"id": "fuel", "fmt": "Toplam %d yakıt topla", "stat": "fuel", "kind": "sum", "day": 30, "week": 150},
	{"id": "cold", "fmt": "Bir turda %d buz akımından kaç", "stat": "cold_dodged", "kind": "run", "day": 3, "week": 8},
	{"id": "score", "fmt": "Bir turda %d skor yap", "stat": "score", "kind": "run", "day": 300, "week": 900},
	{"id": "lv_clear", "fmt": "%d bölüm bitir", "stat": "lv_clear", "kind": "sum", "day": 3, "week": 12, "mode": "level"},
	{"id": "lv_perfect", "fmt": "%d kez MÜKEMMEL ya da daha iyi derece al", "stat": "perfect_segs", "kind": "sum", "day": 6, "week": 30, "mode": "level"},
	{"id": "lv_nohit", "fmt": "%d bölümü hiç hasar almadan bitir", "stat": "lv_nohit", "kind": "sum", "day": 1, "week": 4, "mode": "level"},
	{"id": "lv_boss", "fmt": "%d Bekçi yen", "stat": "boss_win", "kind": "sum", "day": 1, "week": 3, "mode": "level", "need": 6},
	{"id": "lv_embers", "fmt": "Bölümlerde %d kor tozu topla", "stat": "lv_embers", "kind": "sum", "day": 60, "week": 300, "mode": "level"},
	{"id": "lv_risky", "fmt": "Riskli rotayı %d kez seç", "stat": "lv_risky", "kind": "sum", "day": 2, "week": 8, "mode": "level", "need": 7},
	{"id": "lv_special", "fmt": "%d özel bölüm bitir (hayatta kal, yarış, kusursuz...)", "stat": "lv_special", "kind": "sum", "day": 1, "week": 4, "mode": "level", "need": 4},
]
## Tek kullanımlık güçler (Kor ile alınır)
const POWERS := [
	{"id": "shield", "name": "Sıcaklık kalkanı", "desc": "Turun ilk 2 soğuk darbesini (ıslak odun, buz) engeller", "price": 80, "equip": true},
	{"id": "calm", "name": "Rüzgâr yavaşlatma", "desc": "Bu turda rüzgâr yarı güçte eser", "price": 60, "equip": true},
	{"id": "revive", "name": "Sönmeme koruması", "desc": "Sönünce bir kez 60° ile devam et", "price": 150, "equip": false},
]

## Gerçek parayla satılacak ürünler. "id"ler Play Console'daki ürün kimlikleriyle aynı olmalı.
const IAP := [
	{"id": "kor_500", "name": "500 Kor", "kor": 500, "price_hint": "29,99 TL"},
	{"id": "kor_1500", "name": "1500 Kor", "kor": 1500, "price_hint": "69,99 TL"},
	{"id": "kor_4000", "name": "4000 Kor", "kor": 4000, "price_hint": "149,99 TL"},
	{"id": "pass_premium", "name": "Kor Yolu Premium", "kor": 0, "price_hint": "99,99 TL"},
]

const PASS_TIERS := 25
const PASS_XP := 300        # bir kademe için gereken skor
const PREMIUM_SKIN := 5     # Kor Yolu premium son ödülü
const AD_KOR := 30          # ödüllü reklam başına Kor
const ADS_PER_DAY := 3
const HEART_ADS_PER_DAY := 5   # reklamla bedava kalp, günde
const DOUBLE_PER_DAY := 10     # bölüm sonu 2x Kor, günde
const DOUBLE_FROM_G := 4       # 2x düğmesi 5. bölümden (g=4) itibaren; ilk bölümlerde reklam düğmesi yok
const DCHEST_KOR_MIN := 20
const DCHEST_KOR_MAX := 40
const DCHEST_ITEM_P := 0.25    # sandıktan güçlendirici çıkma olasılığı

## Başarımlar: bir kez kazanılır, Kor verir
const ACHIEVEMENTS := [
	{"id": "first", "name": "İlk kıvılcım", "desc": "İlk turunu bitir", "kor": 20},
	{"id": "m100", "name": "Yüz metre", "desc": "Bir turda 100 m git", "kor": 30},
	{"id": "m500", "name": "Uzun yol", "desc": "Bir turda 500 m git", "kor": 80},
	{"id": "m1000", "name": "Sönmeyen", "desc": "Bir turda 1000 m git", "kor": 150},
	{"id": "worlds", "name": "Dünyaları gör", "desc": "Bir turda Harabe'ye ulaş (1500 m)", "kor": 200},
	{"id": "fuel100", "name": "Oduncu", "desc": "Toplam 100 yakıt topla", "kor": 60},
	{"id": "coal10", "name": "Kömür avcısı", "desc": "Toplam 10 kömür topla", "kor": 60},
	{"id": "rain60", "name": "Yağmur yürüyüşü", "desc": "Bir turda yağmurda 60 m git", "kor": 60},
	{"id": "ice5", "name": "Buzdan kaçan", "desc": "Bir turda 5 buz akımından kaç", "kor": 60},
	{"id": "dry400", "name": "Kuru kalmak", "desc": "Islak odun almadan 400 skor yap", "kor": 80},
	{"id": "mem2", "name": "Anı toplayıcı", "desc": "2 anı topla", "kor": 80},
	{"id": "power10", "name": "Güç avcısı", "desc": "Toplam 6 güçlendirici topla", "kor": 60},
	{"id": "combo10", "name": "Seri", "desc": "Bir turda 10 yakıtı art arda topla", "kor": 50},
	{"id": "combo25", "name": "Seri ustası", "desc": "Bir turda 25 yakıtı art arda topla", "kor": 120},
	{"id": "camp2", "name": "Kamp ateşi", "desc": "Bir turda 2 kamp ateşinde ısın", "kor": 80},
	{"id": "near5", "name": "Kıl payı", "desc": "Bir turda 5 kez kıl payı kaç", "kor": 70},
	{"id": "lit15", "name": "Fenerci", "desc": "Bir turda 15 şey tutuştur", "kor": 80},
	{"id": "fever2", "name": "Sel", "desc": "Bir turda 2 kez Alev seli başlat", "kor": 100},
	{"id": "record", "name": "Kendini geç", "desc": "Rekor bayrağını geç", "kor": 40},
	{"id": "source", "name": "Güneşin dönüşü", "desc": "Güneş Ocağı'na ulaş (2400 m)", "kor": 500},
]

const DAILY_REWARD := 60
## Haftanın olayı: her hafta herkes için aynı, turlara küçük bir değişiklik ve Kor bonusu getirir
const WEEK_EVENTS := [
	{"name": "Rüzgâr haftası", "desc": "Esintiler daha sert. Kor x1.5", "gust": 1.4, "kor": 1.5},
	{"name": "Kömür haftası", "desc": "Kömür ve reçine iki kat sık. Kor x1.25", "rare": 2.0, "kor": 1.25},
	{"name": "Ayaz haftası", "desc": "Daha hızlı soğursun ama yakıt daha çok ısıtır. Kor x1.5", "decay": 1.12, "heat": 1.15, "kor": 1.5},
	{"name": "Güve haftası", "desc": "Engeller daha sık gelir. Kor x1.5", "hazard": 0.8, "kor": 1.5},
	{"name": "Kart haftası", "desc": "Her tura bir kor kartıyla başlarsın. Kor x1.25", "start_card": 2.0, "kor": 1.25},
	{"name": "Hız haftası", "desc": "Oyun %12 daha hızlı akar. Kor x1.5", "speed": 1.12, "kor": 1.5},
	{"name": "Kusursuz haftası", "desc": "Kusursuz dokunuşlar iki kat Kor verir. Kor x1.25", "perfect": 2.0, "kor": 1.25},
]
## Kül'ün günlüğü: her dünyaya ilk varışta bir sayfa açılır (+30 Kor)
const JOURNAL_KOR := 30
const JOURNAL := [
	"Donmuş ağaçlarda hâlâ biraz sıcaklık var. Onları yakarak ilerliyorum. Nine'nin sözü aklımda: sönersen gece hiç bitmez.",
	"Rüzgâr bir ses taşıdı: Senden önce de biri geçti buradan. Kimdi o?",
	"Taşa oyulmuş bir resim buldum: bir kıvılcım büyük bir ocağa giriyor, gökte güneş doğuyor.",
	"Halkalar sönmüş ocakların son nefesi. Her birinde bir evin sıcaklığı var. Beni bekliyorlar.",
	"Soğuk peşimde. Durursam beni yakalar.",
	"Harabede bir duvar: yüzlerce küçük alev çizilmiş. Her biri bir Uzun Gece. Hepsinin sonu aynı: Güneş Ocağı.",
	"Güneş Ocağı'nın içinde zayıf bir ışık var. Daha sönmemiş!",
]
## Unvanlar: en uzun mesafeye göre. Yeni unvan bir kez Kor verir.
const RANKS := [
	{"m": 0, "name": "Kıvılcım", "kor": 0},
	{"m": 100, "name": "Köz", "kor": 30},
	{"m": 300, "name": "Alev", "kor": 50},
	{"m": 600, "name": "Ocak", "kor": 80},
	{"m": 1000, "name": "Meşale", "kor": 120},
	{"m": 1500, "name": "Yangın", "kor": 160},
	{"m": 2000, "name": "Orman yakan", "kor": 200},
	{"m": 2400, "name": "Güneş Ocağı bekçisi", "kor": 300},
]
## 7 günlük giriş serisi: 7. gün yeni alev "Şafak"
## 7. gün ödülü önceki 6 günün toplamından (330) büyük: bir gün kaçırmanın bedeli hissedilsin
const STREAK_KOR := [20, 30, 40, 60, 80, 100, 400]
const STREAK_D7_POWERS := ["shield", "revive"]  # 7. günde birer tane
const STREAK_SKIN := 6
## Dünya yıldızları: her dünyada 3 yıldız (a: geç, b: 10'lu seri, c: hasarsız geç)
const STAR_WORLDS := 7
const STAR_TOTAL := 21
const STAR_KOR := 20
const STAR_SKIN := 7        # "Yıldız" alevi
const STAR_SKIN_AT := 12
const STAR_TRAIL := 5       # "Yıldız yolu" izi
const STAR_TRAIL_AT := 18
const WORLD_START_KOR := 50 # dünyadan başlama: dünya sırası x 50 Kor
const CHEST_EVERY := 3      # her 3 turda bir ücretsiz sandık
## Alev yetenekleri: her alevin küçük bir özelliği (FireScript.SKINS sırasıyla)
const PERKS := [
	"Dengeli alev, özel yeteneği yok",
	"Turdan %10 fazla Kor",
	"Yağmurda %30 daha az söner",
	"Atılma 2° daha ucuz",
	"Seri süresi 0,4 sn daha uzun",
	"Güçlendiriciler %25 daha uzun sürer",
	"Tura %10 daha sıcak başlar",
	"Yakıtlar %8 daha fazla ısıtır",
	"Soğuk darbeler %15 daha hafif",
]
## Yılbaşı etkinliği: 20 Aralık - 6 Ocak
const XMAS_SKIN := 8
const XMAS_GIFTS := 25
const GIFT_KOR := 3
static var force_xmas := false
const WEEKLY_REWARD := 200

var best := 0
var best_m := 0   # en uzun mesafe (rekor bayrağı için)
var daily_date := ""  # günün turu: hangi gün
var daily_best := 0   # o günün en iyi skoru
const DAILY_RUN_REWARD := 50
var skin := 0
var kor := 0
var kor_lifetime := 0
var levels := {"start": 0, "decay": 0, "wood": 0, "wind": 0, "reach": 0, "sight": 0, "power": 0, "buddy": 0, "kor": 0, "ability": 0, "revive": 0}
var save_ver := SAVE_VER   # yüklenen kaydın sürümü (kaydederken en az SAVE_VER yazılır)
## Macera sayaçları (yaşam boyu): bölüm bitirme, mükemmel derece, hasarsız, Bekçi, kor tozu, riskli rota, özel bölüm
var lv_life := {"clears": 0, "perfect": 0, "nohit": 0, "boss": 0, "embers": 0, "risky": 0, "special": 0}
var skins_owned: Array = [0]
var companion := 0          # seçili eşlikçi ateş ruhu (companion.gd)
## Ruh seviyeleri 1..3 (ruh sırası → seviye). Eski kayıtta yoksa hepsi 1.
var spirit_lv := {0: 1, 1: 1, 2: 1, 3: 1, 4: 1, 5: 1, 6: 1, 7: 1}
var daily := {"key": "", "progress": 0, "done": false}
var weekly := {"key": "", "progress": 0, "done": false}
var inventory := {"shield": 0, "calm": 0, "revive": 1}
var equipped := {"shield": false, "calm": false}
var pass_xp := 0
var pass_premium := false
var pass_claimed_free: Array = []
var pass_claimed_prem: Array = []
var ad_day := ""
var settings := {"sound": true, "music": true, "vibration": true, "shake": true, "battery": false, "contrast": false, "left": false, "lowfx": false, "seen_oil": false, "seen_straw": false, "seen_flint": false, "notify": true, "autogfx": true}
## Bildirim izni akışı (notify.gd Ask): 0 sorulmadı, 1 "Şimdi değil", 2 istendi/izinli, 3 sistem reddetti
var notif_ask := 0
## Ses seviyeleri (0..1): müzik ve efektler ayrı
var vol_music := 0.8
var vol_sfx := 1.0
## Grafik kalitesi: 0 Düşük (az efekt), 1 Orta, 2 Yüksek (varsayılan)
var gfx_quality := 2
## Dokunma hassasiyeti: 0 düşük, 1 normal, 2 yüksek (dokunuş sıçraması x0.9 / x1.0 / x1.1)
var tap_sens := 1
const TAP_SENS_MULT := [0.9, 1.0, 1.1]
## Bir kez gönderilen analitik olayları (first_open, first_upgrade, spirit_unlock_N ...)
var an_once: Array = []
var lang := "auto"
var level_best: Array = []    # macera: bölüm başına en iyi skor
var level_shard_best: Array = []   # bölüm başına toplanan en çok güneş parçası (0..3)
var shard_claimed := 0             # alınmış güneş parçası ödülü sayısı
## Güneş parçası ödülleri: [toplam parça, Kor]. Hepsi toplanınca güneş tamamlanır.
const SHARD_REWARDS := [[15, 100], [30, 150], [45, 200], [60, 250], [75, 300], [90, 400], [105, 500], [126, 600], [147, 1500]]
var level_fails: Array = []   # macera: bölüm başına art arda sönme (bitirince sıfırlanır) -> yardım eli
var level_pct: Array = []     # macera: bölüm başına ulaşılan en iyi yüzde (0-100)
var level_stars: Array = []   # macera: bölüm başına yıldız bit maskesi (1 bitir, 2 hatıralar, 4 hasarsız)
var finale_done := false   # Kaynağa en az bir kez ulaşıldı   # "auto", "tr" ya da "en"
var tutorial_done := false
var journal: Array = []   # açılan günlük sayfaları (dünya sırası)
## Reklam dengesi: oyuncuyu bıktırmadan gelir
var runs_since_ad := 0     # son reklamdan bu yana biten tur
var last_ad_unix := 0      # son reklamın zamanı
var paid := false          # bir şey satın aldıysa ara reklam gösterilmez
var trail := 0             # seçili alev izi
var trails_owned: Array = [0]
## Kalpler: macerada sönünce 1 gider, zamanla dolar (ilk dünya ücretsiz)
const HEART_MAX := 5
const HEART_SEC := 1200        # 20 dakikada 1 kalp
const HEART_FREE_LEVELS := 14  # ilk iki dünya (1-1..2-7) kalp harcamaz
const HEART_GRACE_SEC := 10.0  # bölümün ilk 10 saniyesinde sönmek kalp almaz
## 1.97 Kalp girişte: haritadan/OYNA'dan bölüm başlatmak 1 kalp. Sönünce aynı bölümü 3 dk içinde
## (haritaya dönmeden) yeniden denemek bedava; sönmek kalp almaz. false = eski kural (sönünce 1 kalp)
const HEART_ENTRY := true
const HEART_RETRY_SEC := 180
var retry_g := -1              # (kaydedilmez) bedava yeniden deneme hakkı olan bölüm
var retry_until := 0           # o hakkın bittiği an (unix sn)

## Aşamalı açılım: ana ekrandaki her sistem bu kadar bölüm bitirilince görünür (yeni oyuncu boğulmasın).
## Burada olmayan kimlikler (Bölümler, OYNA, ayarlar, dil) hep açıktır.
const UNLOCK_AT := {
	"upgrades": 2,
	"tasks": 4,
	"spirits": 7, "streak": 7, "shop": 7, "rate": 7,
	"village": 10, "pass": 10, "collection": 10,
	"free": 14, "daily": 14, "endless": 14, "worlds": 14, "chest": 14, "friend": 14,
	"dchest": 4,
}
var feat_seen: Array = []     # "YENİ!" rozeti bir kez açılınca söner
var hearts := HEART_MAX
var hearts_t := 0              # son dolum zamanı (unix sn)
var streak_day := 0        # serinin kaçıncı günü alındı (1..7)
var streak_last := ""      # son ödül alınan gün
var achieved: Array = []
var life := {"runs": 0, "fuel": 0, "coal": 0, "powers": 0, "deaths": 0}   # deaths: gerçek sönüşler (bölüm bitirmek sayılmaz)
var top_scores: Array = []   # [{"score": int, "meters": int, "date": String}]
var ads_today := 0
## Ödüllü reklam düğmeleri (2.01): günlük sınırlar, gün anahtarı _day_key()
var heart_ad_day := ""     # reklamla kalp: sayacın günü
var heart_ads := 0         # o gün reklamla alınan kalp
var double_day := ""       # bölüm sonu 2x Kor: sayacın günü
var double_n := 0          # o gün kaç kez 2x alındı
var dchest_day := ""       # günlük sandığın açıldığı gün
## 2.13 saat hilesi koruması: görülen en geç saat (unix sn). Saat bunun 2 saatten fazla gerisindeyse
## (saat geri alınmış ya da ileri alınıp ödül alındıktan sonra düzeltilmiş) günlük ödüller beklenir.
static var max_seen_unix := 0
const CLOCK_SLACK := 7200
var dchest_x2 := false     # o günün sandığı reklamla bir kez daha verildi mi
var dchest_last := {}      # son sandığın ödülü {"kor": n} ya da {"item": id} (2 kat için)
var stars: Array = []      # "2a", "2b", "2c" ...
var intro_seen := false    # ilk açılış sahnesi izlendi
var welcome_done := false  # ilk tur hediyesi verildi mi
var rate_state := 0        # 0: puan istenmedi, 1: "sonra" dendi, 2: puan sayfası açıldı
var xmas_gifts := 0        # Yılbaşı etkinliğinde toplanan hediye
var endless_best := 0      # Sonsuz gece: tüm zamanların en iyisi (m)
var endless_week := -1     # haftalık rekorun haftası
var endless_week_best := 0
var flame_xp := 0         # alev büyüme puanı: bölüm bitirdikçe artar, alev seviyesi yükselir
var chest_runs := 0        # son sandıktan bu yana biten tur
var bosses_beaten: Array = []   # ilk kez yenilen patronlar (dünya sırası): ödül ve hikâye bir kez


func load_data() -> void:
	var cfg := ConfigFile.new()
	level_stars = []
	level_best = []
	level_shard_best = []
	level_fails = []
	level_pct = []
	for i in LevelsScript.COUNT:
		level_fails.append(0)
		level_pct.append(0)
		level_stars.append(0)
		level_best.append(0)
		level_shard_best.append(0)
	if cfg.load(SAVE_PATH) != OK and cfg.load(BACKUP_PATH) != OK:
		_refresh_challenges()
		return
	best = int(cfg.get_value("score", "best", 0))
	best_m = int(cfg.get_value("score", "best_m", 0))
	daily_date = str(cfg.get_value("daily_run", "date", ""))
	daily_best = int(cfg.get_value("daily_run", "best", 0))
	if daily_date != today():
		daily_best = 0
	skin = int(cfg.get_value("look", "skin", 0))
	kor = int(cfg.get_value("kor", "total", 0))
	kor_lifetime = int(cfg.get_value("kor", "lifetime", 0))
	var lv: Dictionary = cfg.get_value("kor", "levels", {})
	for k in levels.keys():
		levels[k] = int(lv.get(k, 0))
	skins_owned = cfg.get_value("look", "owned", [0])
	companion = int(cfg.get_value("look", "companion", 0))
	var slv: Dictionary = cfg.get_value("look", "spirit_lv", {})
	for k in spirit_lv.keys():
		spirit_lv[k] = clampi(int(slv.get(k, 1)), 1, CompanionScript.MAX_LV)
	# Eski sürümde rekorla açılan alevler korunur
	var legacy := [0, 200, 400, 700]
	for i in legacy.size():
		if best >= legacy[i] and not skins_owned.has(i):
			skins_owned.append(i)
	var inv: Dictionary = cfg.get_value("shop", "inventory", inventory)
	for k in inventory.keys():
		inventory[k] = int(inv.get(k, inventory[k]))
	var eq: Dictionary = cfg.get_value("shop", "equipped", equipped)
	for k in equipped.keys():
		equipped[k] = bool(eq.get(k, false))
	pass_xp = int(cfg.get_value("pass", "xp", 0))
	pass_premium = bool(cfg.get_value("pass", "premium", false))
	pass_claimed_free = cfg.get_value("pass", "free", [])
	pass_claimed_prem = cfg.get_value("pass", "prem", [])
	ad_day = str(cfg.get_value("shop", "ad_day", ""))
	ads_today = int(cfg.get_value("shop", "ads_today", 0))
	heart_ad_day = str(cfg.get_value("ads", "heart_day", ""))
	heart_ads = int(cfg.get_value("ads", "heart_n", 0))
	double_day = str(cfg.get_value("ads", "double_day", ""))
	double_n = int(cfg.get_value("ads", "double_n", 0))
	dchest_day = str(cfg.get_value("ads", "dchest_day", ""))
	max_seen_unix = maxi(max_seen_unix, int(cfg.get_value("stats", "max_seen", 0)))
	dchest_x2 = bool(cfg.get_value("ads", "dchest_x2", false))
	var dl = cfg.get_value("ads", "dchest_last", {})
	dchest_last = dl if dl is Dictionary else {}
	if pass_premium and not skins_owned.has(PREMIUM_SKIN) and pass_claimed_prem.has(PASS_TIERS):
		skins_owned.append(PREMIUM_SKIN)
	var st: Dictionary = cfg.get_value("settings", "values", settings)
	for k in settings.keys():
		settings[k] = bool(st.get(k, settings[k]))
	tutorial_done = bool(cfg.get_value("settings", "tutorial_done", false))
	notif_ask = clampi(int(cfg.get_value("notify", "ask", 0)), 0, 3)
	vol_music = clampf(float(cfg.get_value("settings", "vol_music", 0.8)), 0.0, 1.0)
	vol_sfx = clampf(float(cfg.get_value("settings", "vol_sfx", 1.0)), 0.0, 1.0)
	# Eski kayıtta "Az efekt" açıksa grafik kalitesi Düşük başlar
	gfx_quality = clampi(int(cfg.get_value("settings", "gfx", 0 if bool(settings["lowfx"]) else 2)), 0, 2)
	settings["lowfx"] = gfx_quality == 0
	tap_sens = clampi(int(cfg.get_value("settings", "tap_sens", 1)), 0, 2)
	journal = cfg.get_value("stats", "journal", [])
	runs_since_ad = int(cfg.get_value("ads", "since", 0))
	last_ad_unix = int(cfg.get_value("ads", "last", 0))
	paid = bool(cfg.get_value("ads", "paid", false))
	trail = int(cfg.get_value("look", "trail", 0))
	trails_owned = cfg.get_value("look", "trails", [0])
	if not trails_owned.has(trail):
		trail = 0
	hearts = clampi(int(cfg.get_value("hearts", "n", HEART_MAX)), 0, HEART_MAX)
	feat_seen = (cfg.get_value("stats", "feat_seen", []) as Array).duplicate()
	hearts_t = int(cfg.get_value("hearts", "t", 0))
	streak_day = int(cfg.get_value("streak", "day", 0))
	streak_last = str(cfg.get_value("streak", "last", ""))
	lang = str(cfg.get_value("settings", "lang", "auto"))
	finale_done = bool(cfg.get_value("score", "finale_done", false))
	stars = cfg.get_value("stats", "stars", [])
	rate_state = int(cfg.get_value("stats", "rate", 0))
	welcome_done = bool(cfg.get_value("stats", "welcome", false))
	level_stars = (cfg.get_value("stats", "levels", []) as Array).duplicate()
	while level_stars.size() < LevelsScript.COUNT:
		level_stars.append(0)
	level_best = (cfg.get_value("stats", "level_best", []) as Array).duplicate()
	while level_best.size() < LevelsScript.COUNT:
		level_best.append(0)
	level_shard_best = (cfg.get_value("stats", "level_shard_best", []) as Array).duplicate()
	while level_shard_best.size() < LevelsScript.COUNT:
		level_shard_best.append(0)
	level_fails = (cfg.get_value("stats", "level_fails", []) as Array).duplicate()
	while level_fails.size() < LevelsScript.COUNT:
		level_fails.append(0)
	level_pct = (cfg.get_value("stats", "level_pct", []) as Array).duplicate()
	while level_pct.size() < LevelsScript.COUNT:
		level_pct.append(0)
	# 1.84 ve öncesi: dünya başına 5 bölüm. Yeni düzende (7 bölüm, Bekçi sonda) yerlerine taşı.
	if int(cfg.get_value("stats", "lv_per_world", LevelsScript.OLD_PER_WORLD)) == LevelsScript.OLD_PER_WORLD:
		level_stars = _remap_levels(level_stars)
		level_best = _remap_levels(level_best)
		level_shard_best = _remap_levels(level_shard_best)
		level_fails = _remap_levels(level_fails)
		level_pct = _remap_levels(level_pct)
	# Eski kayıtlar: tüm parçaları alınmış bölümler 3 sayılır
	for i in LevelsScript.COUNT:
		if int(level_stars[i]) & 2:
			level_shard_best[i] = maxi(int(level_shard_best[i]), 3)
	shard_claimed = int(cfg.get_value("stats", "shard_claimed", 0))
	intro_seen = bool(cfg.get_value("stats", "intro4", false))  # 1.67: yeni sinematik giriş herkese bir kez
	rate_later_run = int(cfg.get_value("stats", "rate_later", 0))
	xmas_gifts = int(cfg.get_value("event", "xmas_gifts", 0))
	endless_best = int(cfg.get_value("endless", "best", 0))
	endless_week = int(cfg.get_value("endless", "week", -1))
	endless_week_best = int(cfg.get_value("endless", "week_best", 0))
	chest_runs = int(cfg.get_value("chest", "runs", 0))
	bosses_beaten = cfg.get_value("boss", "beaten", [])
	flame_xp = int(cfg.get_value("stats", "flame_xp", 0))
	achieved = cfg.get_value("stats", "achieved", [])
	var lf: Dictionary = cfg.get_value("stats", "life", life)
	for k in life.keys():
		# Eski kayıtta ölüm sayacı yok: tur sayısı en yakın tahmin
		life[k] = int(lf.get(k, lf.get("runs", 0) if k == "deaths" else 0))
	an_once = (cfg.get_value("stats", "an_once", []) as Array).duplicate()
	if not cfg.has_section_key("stats", "an_once") and int(life["runs"]) > 0:
		_seed_an_once()
	top_scores = cfg.get_value("stats", "top", [])
	daily = cfg.get_value("tasks", "daily", daily)
	weekly = cfg.get_value("tasks", "weekly", weekly)
	var ll: Dictionary = cfg.get_value("stats", "lv_life", {})
	for k in lv_life.keys():
		lv_life[k] = int(ll.get(k, 0))
	save_ver = int(cfg.get_value("meta", "save_ver", 1))
	if save_ver < 2:
		# 1 -> 2: görevler artık seçildiği gün "id" ile saklanır. Eski görevin ilerlemesi yeni seçilen
		# göreve taşınmaz (başka bir istatistik olabilir); tamamlanmışsa tamam kalır.
		for t: Dictionary in [daily, weekly]:
			if not t.has("id") and not bool(t.get("done", false)):
				t["progress"] = 0
	save_ver = maxi(save_ver, SAVE_VER)
	# Aşamalı açılımdan önceki kayıt: zaten açık olan sistemler için "YENİ!" rozeti çıkmaz
	if not cfg.has_section_key("stats", "feat_seen"):
		for id: String in UNLOCK_AT.keys():
			if feature_open(id) and not feat_seen.has(id):
				feat_seen.append(id)
	if not skins_owned.has(skin):
		skin = 0
	_refresh_challenges()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("score", "best", best)
	cfg.set_value("score", "best_m", best_m)
	cfg.set_value("daily_run", "date", daily_date)
	cfg.set_value("daily_run", "best", daily_best)
	cfg.set_value("look", "skin", skin)
	cfg.set_value("look", "owned", skins_owned)
	cfg.set_value("look", "companion", companion)
	cfg.set_value("look", "spirit_lv", spirit_lv)
	cfg.set_value("kor", "total", kor)
	cfg.set_value("kor", "lifetime", kor_lifetime)
	cfg.set_value("kor", "levels", levels)
	cfg.set_value("meta", "save_ver", maxi(save_ver, SAVE_VER))
	cfg.set_value("stats", "lv_life", lv_life)
	cfg.set_value("tasks", "daily", daily)
	cfg.set_value("tasks", "weekly", weekly)
	cfg.set_value("settings", "values", settings)
	cfg.set_value("settings", "tutorial_done", tutorial_done)
	cfg.set_value("notify", "ask", notif_ask)
	cfg.set_value("settings", "vol_music", vol_music)
	cfg.set_value("settings", "vol_sfx", vol_sfx)
	cfg.set_value("settings", "gfx", gfx_quality)
	cfg.set_value("settings", "tap_sens", tap_sens)
	cfg.set_value("stats", "an_once", an_once)
	cfg.set_value("stats", "journal", journal)
	cfg.set_value("ads", "since", runs_since_ad)
	cfg.set_value("ads", "last", last_ad_unix)
	cfg.set_value("ads", "paid", paid)
	cfg.set_value("look", "trail", trail)
	cfg.set_value("look", "trails", trails_owned)
	cfg.set_value("hearts", "n", hearts)
	cfg.set_value("stats", "feat_seen", feat_seen)
	cfg.set_value("hearts", "t", hearts_t)
	cfg.set_value("streak", "day", streak_day)
	cfg.set_value("streak", "last", streak_last)
	cfg.set_value("settings", "lang", lang)
	cfg.set_value("score", "finale_done", finale_done)
	cfg.set_value("stats", "stars", stars)
	cfg.set_value("stats", "rate", rate_state)
	cfg.set_value("stats", "welcome", welcome_done)
	cfg.set_value("stats", "levels", level_stars)
	cfg.set_value("stats", "level_best", level_best)
	cfg.set_value("stats", "level_shard_best", level_shard_best)
	cfg.set_value("stats", "level_fails", level_fails)
	cfg.set_value("stats", "lv_per_world", LevelsScript.PER_WORLD)
	cfg.set_value("stats", "level_pct", level_pct)
	cfg.set_value("stats", "shard_claimed", shard_claimed)
	cfg.set_value("stats", "intro4", intro_seen)
	cfg.set_value("stats", "rate_later", rate_later_run)
	cfg.set_value("event", "xmas_gifts", xmas_gifts)
	cfg.set_value("endless", "best", endless_best)
	cfg.set_value("endless", "week", endless_week)
	cfg.set_value("endless", "week_best", endless_week_best)
	cfg.set_value("chest", "runs", chest_runs)
	cfg.set_value("boss", "beaten", bosses_beaten)
	cfg.set_value("stats", "flame_xp", flame_xp)
	cfg.set_value("stats", "achieved", achieved)
	cfg.set_value("stats", "life", life)
	cfg.set_value("stats", "top", top_scores)
	cfg.set_value("shop", "inventory", inventory)
	cfg.set_value("shop", "equipped", equipped)
	cfg.set_value("shop", "ad_day", ad_day)
	cfg.set_value("shop", "ads_today", ads_today)
	cfg.set_value("ads", "heart_day", heart_ad_day)
	cfg.set_value("ads", "heart_n", heart_ads)
	cfg.set_value("ads", "double_day", double_day)
	cfg.set_value("ads", "double_n", double_n)
	cfg.set_value("ads", "dchest_day", dchest_day)
	clock_ok()
	cfg.set_value("stats", "max_seen", max_seen_unix)
	cfg.set_value("ads", "dchest_x2", dchest_x2)
	cfg.set_value("ads", "dchest_last", dchest_last)
	cfg.set_value("pass", "xp", pass_xp)
	cfg.set_value("pass", "premium", pass_premium)
	cfg.set_value("pass", "free", pass_claimed_free)
	cfg.set_value("pass", "prem", pass_claimed_prem)
	# Güvenli kayıt: önce geçici dosyaya yaz, sonra eskisini yedekle ve yerine koy.
	# Uygulama yazma sırasında kapanırsa kayıt bozulmaz (yedekten açılır).
	var tmp := SAVE_PATH + ".tmp"
	if cfg.save(tmp) != OK:
		cfg.save(SAVE_PATH)
		return
	var d := DirAccess.open("user://")
	if d == null:
		cfg.save(SAVE_PATH)
		return
	if d.file_exists(SAVE_PATH.get_file()):
		d.remove(BACKUP_PATH.get_file())
		d.rename(SAVE_PATH.get_file(), BACKUP_PATH.get_file())
	if d.rename(tmp.get_file(), SAVE_PATH.get_file()) != OK:
		cfg.save(SAVE_PATH)


# ------------------------------------------------------------ Kor ve seviye

func kor_level() -> int:
	return int(floorf(sqrt(kor_lifetime / 40.0))) + 1


func kor_for_run(score: int) -> int:
	return int(score / 8.0 * float(week_event().get("kor", 1.0)) * (1.1 if skin == 1 else 1.0) * kor_mult())


static func week_index() -> int:
	# 1970-01-01 Perşembe; +3 ile haftalar Pazartesi başlar
	return floori(float(_day_num(today()) + 3) / 7.0)


static func week_event() -> Dictionary:
	return WEEK_EVENTS[week_index() % WEEK_EVENTS.size()]


## Haftanın bitmesine kaç gün kaldı (1-7)
static func week_days_left() -> int:
	return 7 - posmod(_day_num(today()) + 3, 7)


## Haftanın olayının bir değeri (yoksa 1.0)
static func wk(key: String) -> float:
	return float(week_event().get(key, 1.0))


func level(id: String) -> int:
	return int(levels.get(id, 0))


## Ateş seviyesi 1..10: tüm yükseltme seviyelerinin toplamından. Alev görünümü buna göre büyür.
const FIRE_LEVEL_MAX := 10


## Alev büyümesi: seviye eşikleri (1..10)
const FLAME_XP := [0, 60, 150, 270, 420, 600, 810, 1050, 1320, 1620]


func xp_level() -> int:
	var lv := 1
	for i in FLAME_XP.size():
		if flame_xp >= int(FLAME_XP[i]):
			lv = i + 1
	return lv


## Bu seviyede ne kadar ilerlendi (0..1); en üst seviyede 1
func xp_frac() -> float:
	var lv := xp_level()
	if lv >= FLAME_XP.size():
		return 1.0
	var a := float(FLAME_XP[lv - 1])
	var b := float(FLAME_XP[lv])
	return clampf((flame_xp - a) / (b - a), 0.0, 1.0)


## Puan ekle. Dönüş: kaç seviye atlandı (her seviyede +40×seviye Kor)
func add_flame_xp(n: int) -> int:
	var before := xp_level()
	flame_xp += n
	var gained := xp_level() - before
	for i in gained:
		var k := 40 * (before + i + 1)
		kor += k
		kor_lifetime += k
	return gained


## Alev seviyesi = yükseltmeler + bölüm bitirerek büyüme (en çok 10)
func fire_level() -> int:
	return clampi(_upgrade_level() + xp_level() - 1, 1, FIRE_LEVEL_MAX)


func _upgrade_level() -> int:
	var total := 0
	for u: Dictionary in UPGRADES:
		total += level(str(u["id"]))
	var cap := UPG_FIRE_CAP
	return clampi(1 + int(floorf(float(total) * float(FIRE_LEVEL_MAX - 1) / float(cap))), 1, FIRE_LEVEL_MAX)


## Yükseltmenin en üst seviyesi (çoğu 5)
static func max_level(id: String) -> int:
	for u: Dictionary in UPGRADES:
		if u["id"] == id:
			return int(u.get("max", MAX_LEVEL))
	return MAX_LEVEL


static func upgrade_def(id: String) -> Dictionary:
	for u: Dictionary in UPGRADES:
		if u["id"] == id:
			return u
	return {}


func cost(id: String) -> int:
	for u: Dictionary in UPGRADES:
		if u["id"] == id:
			return int(u["base"] * pow(level(id) + 1, 1.6))
	return 999999


func can_buy(id: String) -> bool:
	return level(id) < max_level(id) and kor >= cost(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	kor -= cost(id)
	levels[id] = level(id) + 1
	save()
	return true


func spirit_level(i: int) -> int:
	return clampi(int(spirit_lv.get(i, 1)), 1, CompanionScript.MAX_LV)


## Ruhu bir seviye yükselt (açık olmalı, Kor yetmeli). true: alındı
func buy_spirit(i: int) -> bool:
	if i < 0 or i >= CompanionScript.SPIRITS.size() or not CompanionScript.is_unlocked(self, i):
		return false
	var c := CompanionScript.upgrade_cost(i, spirit_level(i))
	if c < 0 or kor < c:
		return false
	kor -= c
	spirit_lv[i] = spirit_level(i) + 1
	save()
	return true


# Oyun değerlerine etkileri
func max_temp() -> float:
	return 100.0 + level("start") * 10.0


func power_mult() -> float:
	return (1.0 + level("power") * 0.15) * (1.25 if skin == 5 else 1.0)


func decay_mult() -> float:
	return 1.0 - level("decay") * 0.06


func wet_chance_delta() -> float:
	return -level("wood") * 0.035


func dry_heat_bonus() -> float:
	return level("wood") * 1.5


func wind_mult() -> float:
	return 1.0 - level("wind") * 0.1


func reach_mult() -> float:
	return 1.0 + level("reach") * 0.12


## 0..1: karanlığın ne kadar azaldığı
func sight_bonus() -> float:
	return level("sight") * 0.07


## "Kor bereketi": kazanılan Kor çarpanı (+%8/seviye)
func kor_mult() -> float:
	return 1.0 + level("kor") * 0.08


## Çarpanın Kor'a eklediği pay (bölüm sonu ödülü gibi topluca verilen Kor için)
func kor_bonus(n: int) -> int:
	return int(roundf(float(n) * (kor_mult() - 1.0))) if n > 0 else 0


## "Güneş ateşi": Güneş Patlaması dolum hızı (+%10/seviye)
func ability_mult() -> float:
	return 1.0 + level("ability") * 0.1


## "Küllerden doğuş": bölüm başına ücretsiz devam sayısı (0 ya da 1)
func free_revives() -> int:
	return 1 if level("revive") > 0 else 0


## Ücretsiz devamda alevin döndüğü sıcaklık
func free_revive_heat() -> float:
	return 75.0


# ------------------------------------------------------------ anılar

## Bu turda düşmesi gereken bir sonraki anı (yoksa -1)
func next_memory(run_score: int, already_dropped: int) -> int:
	for i in MEMORIES.size():
		var m: Dictionary = MEMORIES[i]
		if skins_owned.has(int(m["skin"])) or i <= already_dropped:
			continue
		if run_score >= int(m["score"]):
			return i
		return -1
	return -1


func collect_memory(i: int) -> void:
	var s := int(MEMORIES[i]["skin"])
	if not skins_owned.has(s):
		skins_owned.append(s)
	save()


# ------------------------------------------------------------ görevler

func _day_key() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


## 2.13: gün ve hafta yerel tarihten (UTC değil): gece 00-03 arası dünkü görev tekrar gelmesin
func _week_key() -> String:
	return "w%d" % week_index()  # 1970-01-01 perşembe; hafta pazartesi başlar


func _day_index() -> int:
	return _day_num(today())


func _refresh_challenges() -> void:
	if daily.get("key", "") != _day_key():
		daily = {"key": _day_key(), "progress": 0, "done": false}
	if weekly.get("key", "") != _week_key():
		weekly = {"key": _week_key(), "progress": 0, "done": false}
	# Görev seçildiği anda kaydedilir: gün içinde bölüm açılınca görev değişmez
	if not daily.has("id") or challenge_def(str(daily["id"])).is_empty():
		daily["id"] = str(roll_challenge(_day_index(), _day_index() % 2 == 0)["id"])
	if not weekly.has("id") or challenge_def(str(weekly["id"])).is_empty():
		var w := int(String(_week_key()).substr(1).to_int())
		weekly["id"] = str(roll_challenge(w * 3 + 2, w % 2 == 0)["id"])


static func challenge_def(id: String) -> Dictionary:
	for c: Dictionary in CHALLENGES:
		if c["id"] == id:
			return c
	return {}


## Görev bu oyuncu için yapılabilir mi ("need": o bölüm açık olmalı; ör. Bekçi için 1-7)
func challenge_ok(def: Dictionary) -> bool:
	return not def.has("need") or level_unlocked(int(def["need"]))


## Günlük/haftalık seçim: serbest uçuş ve macera görevleri sırayla gelir. level: macera görevi mi
func roll_challenge(seed_i: int, level_pick: bool) -> Dictionary:
	var pool: Array = []
	for c: Dictionary in CHALLENGES:
		if (str(c.get("mode", "")) == "level") == level_pick and challenge_ok(c):
			pool.append(c)
	if pool.is_empty():
		return CHALLENGES[0]
	return pool[posmod(seed_i, pool.size())]


func daily_def() -> Dictionary:
	var d := challenge_def(str(daily.get("id", "")))
	return d if not d.is_empty() else CHALLENGES[0]


func weekly_def() -> Dictionary:
	var d := challenge_def(str(weekly.get("id", "")))
	return d if not d.is_empty() else CHALLENGES[0]


func describe(def: Dictionary, which: String) -> String:
	return tr(String(def["fmt"])) % int(def[which])


## Tur bitince çağrılır. Dönüş: ekranda gösterilecek satırlar
func finish_run(score: int, stats: Dictionary) -> PackedStringArray:
	_refresh_challenges()
	var old_rank := rank_index()
	best_m = maxi(best_m, int(stats.get("meters", 0)))
	var lines := PackedStringArray()
	var new_rank := rank_index()
	if new_rank > old_rank:
		var rk := 0
		for r in range(old_rank + 1, new_rank + 1):
			rk += int(RANKS[r]["kor"])
		kor += rk
		kor_lifetime += rk
		lines.append(tr("Yeni unvan: %s  (+%d Kor)") % [tr(RANKS[new_rank]["name"]), rk])
	var earned := kor_for_run(score)
	var pairs := [[daily, daily_def(), "day", DAILY_REWARD, tr("Günlük")], [weekly, weekly_def(), "week", WEEKLY_REWARD, tr("Haftalık")]]
	for p: Array in pairs:
		var st: Dictionary = p[0]
		var def: Dictionary = p[1]
		if st["done"]:
			continue
		var v := int(stats.get(def["stat"], 0))
		if def["kind"] == "sum":
			st["progress"] = int(st["progress"]) + v
		else:
			st["progress"] = maxi(int(st["progress"]), v)
		if int(st["progress"]) >= int(def[p[2]]):
			st["done"] = true
			earned += int(p[3])
			# Görevler henüz açılmadıysa ödül sessizce gelir (görünmeyen sistemden yazı çıkmasın)
			if feature_open("tasks"):
				lines.append(tr("%s görev tamam! +%d Kor") % [p[4], p[3]])
	# yaşam boyu sayaçlar, skor tablosu, başarımlar
	for pair: Array in [["clears", "lv_clear"], ["perfect", "perfect_segs"], ["nohit", "lv_nohit"], ["boss", "boss_win"], ["embers", "lv_embers"], ["risky", "lv_risky"], ["special", "lv_special"]]:
		lv_life[pair[0]] = int(lv_life[pair[0]]) + int(stats.get(pair[1], 0))
	life["runs"] = int(life["runs"]) + 1
	runs_since_ad += 1
	life["fuel"] = int(life["fuel"]) + int(stats.get("fuel", 0))
	life["coal"] = int(life["coal"]) + int(stats.get("coal", 0))
	life["powers"] = int(life["powers"]) + int(stats.get("powers", 0))
	top_scores.append({"score": score, "meters": int(stats.get("meters", 0)), "date": _day_key()})
	top_scores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	if top_scores.size() > 10:
		top_scores.resize(10)
	for a: Dictionary in ACHIEVEMENTS:
		var id: String = a["id"]
		if achieved.has(id) or not _achieved_now(id, stats):
			continue
		achieved.append(id)
		earned += int(a["kor"])
		lines.append(tr("Başarım: %s +%d Kor") % [tr(a["name"]), a["kor"]])
	kor += earned
	kor_lifetime += earned
	pass_xp += score
	if score > best:
		best = score
	save()
	lines.insert(0, tr("+%d Kor") % earned)
	return lines


# ------------------------------------------------------------ güçler

func power_def(id: String) -> Dictionary:
	for p: Dictionary in POWERS:
		if p["id"] == id:
			return p
	return {}


func buy_power(id: String) -> bool:
	var price := int(power_def(id).get("price", 999999))
	if kor < price:
		return false
	kor -= price
	inventory[id] = int(inventory[id]) + 1
	save()
	return true


func toggle_equip(id: String) -> void:
	if not equipped.has(id):
		return
	equipped[id] = not bool(equipped[id]) and int(inventory[id]) > 0
	save()


## Tur başında takılı güçleri harcar. Dönüş: bu turda etkin olanlar
func consume_equipped() -> Dictionary:
	var active := {}
	for id in equipped.keys():
		if bool(equipped[id]) and int(inventory[id]) > 0:
			inventory[id] = int(inventory[id]) - 1
			active[id] = true
			if int(inventory[id]) == 0:
				equipped[id] = false
	save()
	return active


func use_revive() -> bool:
	if int(inventory["revive"]) <= 0:
		return false
	inventory["revive"] = int(inventory["revive"]) - 1
	save()
	return true


# ------------------------------------------------------------ reklam ve satın alma

func can_watch_kor_ad() -> bool:
	if ad_day != _day_key():
		ad_day = _day_key()
		ads_today = 0
	return ads_today < ADS_PER_DAY


func reward_kor_ad() -> void:
	can_watch_kor_ad()
	ads_today += 1
	kor += AD_KOR
	save()


## --- 2.01 ödüllü reklam düğmeleri (hepsi isteğe bağlı; ödül yalnız reklam tamamlanınca)

## Reklamla bedava kalp: günde en çok HEART_ADS_PER_DAY, kalpler doluysa yok
func heart_ads_left() -> int:
	if heart_ad_day != _day_key():
		heart_ad_day = _day_key()
		heart_ads = 0
	return maxi(0, HEART_ADS_PER_DAY - heart_ads)


func can_heart_ad() -> bool:
	return heart_ads_left() > 0 and hearts_now() < HEART_MAX


func reward_heart_ad() -> bool:
	if not can_heart_ad():
		return false
	heart_ads += 1
	add_heart(1)   # kaydeder
	return true


## Bölüm sonu "2x Kor": yeni oyuncuya yok (ilk DOUBLE_FROM_G bölüm), günde en çok DOUBLE_PER_DAY
func can_double(g: int, kor_earned: int) -> bool:
	if double_day != _day_key():
		double_day = _day_key()
		double_n = 0
	return kor_earned > 0 and g >= DOUBLE_FROM_G and cleared_count() >= DOUBLE_FROM_G and double_n < DOUBLE_PER_DAY


## Bölümde kazanılan Kor bir kez daha verilir; verilen ek Kor döner
func reward_double(kor_earned: int) -> int:
	if kor_earned <= 0:
		return 0
	if double_day != _day_key():
		double_day = _day_key()
		double_n = 0
	if double_n >= DOUBLE_PER_DAY:
		return 0
	double_n += 1
	kor += kor_earned
	kor_lifetime += kor_earned
	save()
	return kor_earned


## Günlük sandık: günde bir bedava; açınca reklamla bir kez daha (2 kat)
## Saat güvenilir mi: şimdiki zaman görülen en geç zamanın çok gerisinde değil
static func clock_ok() -> bool:
	var now := int(Time.get_unix_time_from_system())
	if now > max_seen_unix:
		max_seen_unix = now
	return now >= max_seen_unix - CLOCK_SLACK


func dchest_claimable() -> bool:
	return feature_open("dchest") and dchest_day != _day_key() and clock_ok()


func dchest_can_double() -> bool:
	return feature_open("dchest") and dchest_day == _day_key() and not dchest_x2 and not dchest_last.is_empty()


## Sandığın içinden çıkan: çoğunlukla 20-40 Kor, bazen bir güçlendirici
static func roll_dchest(r: float, k: int) -> Dictionary:
	if r < DCHEST_ITEM_P:
		return {"item": "shield" if r < DCHEST_ITEM_P * 0.5 else "calm"}
	return {"kor": clampi(k, DCHEST_KOR_MIN, DCHEST_KOR_MAX)}


func dchest_text(rw: Dictionary) -> String:
	if rw.has("item"):
		return tr("%s  (Mağaza'da)") % tr(power_def(str(rw["item"]))["name"])
	return tr("+%d Kor") % int(rw.get("kor", 0))


func _grant_dchest(rw: Dictionary) -> String:
	if rw.has("item"):
		var id := str(rw["item"])
		inventory[id] = int(inventory.get(id, 0)) + 1
	else:
		var k := int(rw.get("kor", 0))
		kor += k
		kor_lifetime += k
	return dchest_text(rw)


## Bugünün sandığını açar; ödül yazısı döner ("" = bugün zaten açıldı / kilitli)
func open_dchest() -> String:
	if not dchest_claimable():
		return ""
	dchest_last = roll_dchest(randf(), randi_range(DCHEST_KOR_MIN, DCHEST_KOR_MAX))
	dchest_day = _day_key()
	dchest_x2 = false
	var line := _grant_dchest(dchest_last)
	save()
	return line


## Reklam izlendi: bugünkü sandığın ödülü bir kez daha
func double_dchest() -> String:
	if not dchest_can_double():
		return ""
	dchest_x2 = true
	var line := _grant_dchest(dchest_last)
	save()
	return line


func grant_iap(id: String) -> void:
	for p: Dictionary in IAP:
		if p["id"] == id:
			kor += int(p["kor"])
	if id == "pass_premium":
		pass_premium = true
	paid = true
	save()


# ------------------------------------------------------------ Kor Yolu

func pass_tier() -> int:
	return mini(PASS_TIERS, int(pass_xp / PASS_XP))


func pass_reward(tier: int, premium: bool) -> Dictionary:
	if premium:
		if tier == PASS_TIERS:
			return {"type": "skin", "skin": PREMIUM_SKIN, "label": tr("Zümrüt alev")}
		if tier % 3 == 0:
			var pid: String = ["shield", "calm", "revive"][(tier / 3) % 3]
			return {"type": "power", "id": pid, "count": 2, "label": "2 × " + tr(str(power_def(pid)["name"]))}
		return {"type": "kor", "amount": 40 + tier * 8, "label": tr("%d Kor") % (40 + tier * 8)}
	if tier % 5 == 0:
		var pid: String = ["shield", "calm", "revive"][(tier / 5) % 3]
		return {"type": "power", "id": pid, "count": 1, "label": str(power_def(pid)["name"])}
	return {"type": "kor", "amount": 20 + tier * 4, "label": tr("%d Kor") % (20 + tier * 4)}


## Ana menüdeki kırmızı noktalar için
func any_upgrade_affordable() -> bool:
	for u: Dictionary in UPGRADES:
		if can_buy(str(u["id"])):
			return true
	return false


func pass_claimable() -> bool:
	for t in range(1, pass_tier() + 1):
		if can_claim(t, false) or can_claim(t, true):
			return true
	return false


func can_claim(tier: int, premium: bool) -> bool:
	if tier > pass_tier():
		return false
	if premium:
		return pass_premium and not pass_claimed_prem.has(tier)
	return not pass_claimed_free.has(tier)


func claim(tier: int, premium: bool) -> bool:
	if not can_claim(tier, premium):
		return false
	var rw := pass_reward(tier, premium)
	match rw["type"]:
		"kor":
			kor += int(rw["amount"])
		"power":
			inventory[rw["id"]] = int(inventory[rw["id"]]) + int(rw["count"])
		"skin":
			if not skins_owned.has(int(rw["skin"])):
				skins_owned.append(int(rw["skin"]))
	if premium:
		pass_claimed_prem.append(tier)
	else:
		pass_claimed_free.append(tier)
	save()
	return true


func _achieved_now(id: String, st: Dictionary) -> bool:
	var m := int(st.get("meters", 0))
	match id:
		"first":
			return int(life["runs"]) >= 1
		"m100":
			return m >= 100
		"m500":
			return m >= 500
		"m1000":
			return m >= 1000
		"worlds":
			return m >= 1500
		"fuel100":
			return int(life["fuel"]) >= 100
		"coal10":
			return int(life["coal"]) >= 10
		"rain60":
			return int(st.get("rain_m", 0)) >= 60
		"ice5":
			return int(st.get("cold_dodged", 0)) >= 5
		"dry400":
			return int(st.get("nowet_score", 0)) >= 400
		"mem2":
			return skins_owned.filter(func(x: Variant) -> bool: return int(x) >= 1 and int(x) <= 4).size() >= 2
		"power10":
			return int(life["powers"]) >= 6
		"combo10":
			return int(st.get("combo", 0)) >= 10
		"combo25":
			return int(st.get("combo", 0)) >= 25
		"camp2":
			return int(st.get("camps", 0)) >= 2
		"near5":
			return int(st.get("near", 0)) >= 5
		"lit15":
			return int(st.get("lit", 0)) >= 15
		"fever2":
			return int(st.get("fever", 0)) >= 2
		"record":
			return bool(st.get("record", false))
		"source":
			return bool(st.get("finale", false))
	return false


## Yeni günlük sayfası açıldıysa true (Kor verir)
func unlock_page(i: int) -> bool:
	if i < 0 or i >= JOURNAL.size() or journal.has(i):
		return false
	journal.append(i)
	kor += JOURNAL_KOR
	kor_lifetime += JOURNAL_KOR
	save()
	return true


# ------------------------------------------------------------ reklam dengesi
## Kurallar (Ahmet, 2026-12-10):
## - İlk 4 ölümde hiç reklam yok.
## - Sonra her 2-3 ölümde bir ara reklam (2 ve 3 sırayla), iki reklam arası en az 30 sn.
## - Satın alma yapan oyuncuya ara reklam yok.
## - "Reklam izle, devam et" isteğe bağlı; 5. ölümden itibaren her turda bir kez sunulur.
const AD_FREE_DEATHS := 4   # ilk 4 ölümde hiç reklam yok (Ahmet)
const INTER_MIN_SEC := 30   # iki reklam arası en az 30 sn
## Ara reklam açık (Ahmet 12-28): ilk 4 ölümden sonra 2-3 turda bir, en az 30 sn arayla.
const INTERSTITIALS_ENABLED := true
var inter_gap := 2          # sonraki ara reklama kaç ölüm var: 2 ya da 3, sırayla değişir


func can_offer_revive_ad() -> bool:
	# Bu ölüm 5. ya da sonraki ölümse (life.deaths henüz bu ölümü saymadı). Bölüm bitirmek
	# ölüm sayılmaz: yalnız tur sayısına bakılsaydı ilk sönüşte bile teklif çıkabilirdi.
	return int(life.get("deaths", 0)) >= AD_FREE_DEATHS and int(life["runs"]) >= AD_FREE_DEATHS


## Gerçek sönüş: devam teklifi kararından SONRA çağrılır
func note_death() -> void:
	life["deaths"] = int(life.get("deaths", 0)) + 1


## Grafik kalitesi (0..2). Düşük = eski "Az efekt" ayarı
func set_gfx_quality(q: int) -> void:
	gfx_quality = clampi(q, 0, 2)
	settings["lowfx"] = gfx_quality == 0


func tap_mult() -> float:
	return float(TAP_SENS_MULT[clampi(tap_sens, 0, 2)])


## "Rehberi tekrar göster": kontrol ipuçları ve yeni yakıt tanıtımları yeniden çıkar.
## İlerleme, Kor, hoş geldin hediyesi ve analitik bayraklarına dokunmaz.
func reset_tutorial() -> void:
	tutorial_done = false
	for k in ["seen_oil", "seen_straw", "seen_flint"]:
		settings[k] = false


## Bir kez gönderilecek analitik olayı: ilk çağrıda true döner ve işaretlenir
func once(key: String) -> bool:
	if an_once.has(key):
		return false
	an_once.append(key)
	return true


## Eski kayıt (bu sürümden önce oynanmış): "ilk" olaylar yeniden gönderilmesin
func _seed_an_once() -> void:
	for k in ["first_open", "first_death", "tutorial_complete", "first_upgrade"]:
		if not an_once.has(k):
			an_once.append(k)
	if level_stars.size() > 0 and int(level_stars[0]) > 0:
		an_once.append("first_level_complete")
	var failed := false
	for f in level_fails:
		failed = failed or int(f) > 0
	for p in level_pct:
		failed = failed or int(p) > 0
	if failed:
		an_once.append("first_fail")
	for i in CompanionScript.SPIRITS.size():
		if CompanionScript.is_unlocked(self, i):
			an_once.append("spirit_%d" % i)
	for w in LevelsScript.COUNT / LevelsScript.PER_WORLD:
		var g := (w + 1) * LevelsScript.PER_WORLD - 1
		if g < level_stars.size() and int(level_stars[g]) > 0:
			an_once.append("world_%d" % (w + 1))


func should_show_interstitial(_run_seconds: float) -> bool:
	if not INTERSTITIALS_ENABLED:
		return false
	if paid or int(life["runs"]) <= AD_FREE_DEATHS:
		return false
	if runs_since_ad < inter_gap:
		return false
	return int(Time.get_unix_time_from_system()) - last_ad_unix >= INTER_MIN_SEC


func ad_shown() -> void:
	runs_since_ad = 0
	inter_gap = 3 if inter_gap == 2 else 2
	last_ad_unix = int(Time.get_unix_time_from_system())
	save()


## Alev izi al ya da seç
func use_trail(i: int, price: int) -> bool:
	if not trails_owned.has(i):
		if TrailScript.TRAILS[i].has("stars"):
			return false
		if kor < price:
			return false
		kor -= price
		trails_owned.append(i)
	trail = i
	save()
	return true


func rank_index() -> int:
	var r := 0
	for i in RANKS.size():
		if best_m >= int(RANKS[i]["m"]):
			r = i
	return r


func rank_name() -> String:
	return tr(RANKS[rank_index()]["name"])


## Bir sonraki hedef: en yakın ulaşılabilir amaç (ölüm ekranında gösterilir)
func next_goal(score_now: int) -> String:
	var opts: Array = []   # [kalan oran, metin]
	var ri := rank_index()
	if ri < RANKS.size() - 1:
		var nm := int(RANKS[ri + 1]["m"])
		opts.append([float(nm - best_m) / float(maxi(nm, 1)), tr("Sonraki unvan %s: %d m (%d m kaldı)") % [tr(RANKS[ri + 1]["name"]), nm, nm - best_m]])
	for m: Dictionary in MEMORIES:
		if not skins_owned.has(int(m["skin"])):
			var sc := int(m["score"])
			opts.append([float(sc - maxi(best, score_now)) / float(sc), tr("%s için bir turda %d skor") % [tr(m["name"]), sc]])
			break
	if opts.is_empty():
		return ""
	opts.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return str(opts[0][1])


## Bugün alınabilecek seri günü (1..7); bugün alındıysa 0
func streak_pending() -> int:
	var t := today()
	if streak_last == t or not clock_ok() or (streak_last != "" and _day_num(t) < _day_num(streak_last)):
		return 0
	if streak_last == "" or _day_num(t) - _day_num(streak_last) != 1 or streak_day >= 7:
		return 1
	return streak_day + 1


## Ekranda gösterilecek gün (alındıysa bugünkü, alınmadıysa alınacak)
func streak_display() -> int:
	var p := streak_pending()
	return streak_day if p == 0 else p


func claim_streak() -> String:
	var d := streak_pending()
	if d == 0:
		return ""
	streak_day = d
	streak_last = today()
	var k: int = STREAK_KOR[d - 1]
	kor += k
	kor_lifetime += k
	var line := tr("+%d Kor") % k
	if d == 7:
		for pid: String in STREAK_D7_POWERS:
			inventory[pid] = int(inventory.get(pid, 0)) + 1
			line += "  ·  " + tr(str(power_def(pid)["name"]))
		if not skins_owned.has(STREAK_SKIN):
			skins_owned.append(STREAK_SKIN)
			line += "  ·  " + tr("Yeni alev: Şafak")
	save()
	return line


static func _day_num(date: String) -> int:
	var parts := date.split("-")
	if parts.size() < 3:
		return 0
	var dt := {"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]), "hour": 12, "minute": 0, "second": 0}
	return int(Time.get_unix_time_from_datetime_dict(dt) / 86400)


static func today() -> String:
	return Time.get_date_string_from_system()


## Günün turu bitti: günün ilk turu Kor verir, en iyi skor saklanır
func finish_daily(score: int) -> String:
	var line := ""
	if daily_date != today() and clock_ok():
		daily_date = today()
		daily_best = 0
		kor += DAILY_RUN_REWARD
		kor_lifetime += DAILY_RUN_REWARD
		line = tr("Günün turu ödülü: +%d Kor") % DAILY_RUN_REWARD
	if score > daily_best:
		daily_best = score
		line += ("\n" if line != "" else "") + tr("Günün turunda yeni en iyi: %d") % score
	save()
	return line


# ------------------------------------------------------------ dünya yıldızları

func has_star(w: int, k: String) -> bool:
	return stars.has("%d%s" % [w, k])


func world_stars(w: int) -> int:
	var n := 0
	for k in ["a", "b", "c"]:
		if has_star(w, k):
			n += 1
	return n


## Turda kazanılan yıldızları kaydeder, ödülleri verir
func award_stars(keys: Array) -> PackedStringArray:
	var lines := PackedStringArray()
	var got := 0
	for key: String in keys:
		if stars.has(key):
			continue
		stars.append(key)
		got += 1
	if got == 0:
		return lines
	var k := got * STAR_KOR
	kor += k
	kor_lifetime += k
	lines.append(tr("+%d yıldız  (+%d Kor)") % [got, k])
	if stars.size() >= STAR_SKIN_AT and not skins_owned.has(STAR_SKIN):
		skins_owned.append(STAR_SKIN)
		lines.append(tr("Yeni alev açıldı: Yıldız"))
	if stars.size() >= STAR_TRAIL_AT and not trails_owned.has(STAR_TRAIL):
		trails_owned.append(STAR_TRAIL)
		lines.append(tr("Yeni iz açıldı: Yıldız yolu"))
	save()
	return lines


# ------------------------------------------------------------ dünyadan başla

func can_start_world(w: int) -> bool:
	return w > 0 and w < STAR_WORLDS and journal.has(w)


func world_start_price(w: int) -> int:
	return w * WORLD_START_KOR


func pay_world_start(w: int) -> bool:
	var price := world_start_price(w)
	if not can_start_world(w) or kor < price:
		return false
	kor -= price
	save()
	return true


# ------------------------------------------------------------ tur sandığı

func chest_left() -> int:
	return maxi(1, CHEST_EVERY - chest_runs)


## Her tur sonunda çağrılır; sandık açıldıysa ödülün adını döner
func chest_tick() -> String:
	chest_runs += 1
	if chest_runs < CHEST_EVERY:
		save()
		return ""
	chest_runs = 0
	var out := ""
	var r := randf()
	var rare: Array = []
	for i in range(1, STAR_TRAIL):
		if not trails_owned.has(i):
			rare.append(i)
	if r < 0.1 and rare.size() > 0:
		var ti: int = rare[randi() % rare.size()]
		trails_owned.append(ti)
		out = tr("Nadir iz! %s") % tr(TrailScript.TRAILS[ti]["name"])
	elif r < 0.45:
		var ids := ["shield", "calm", "revive"]
		var id: String = ids[randi() % ids.size()]
		inventory[id] = int(inventory[id]) + 1
		out = tr("%s  (Mağaza'da)") % tr(power_def(id)["name"])
	else:
		var k := randi_range(40, 90)
		kor += k
		kor_lifetime += k
		out = tr("+%d Kor") % k
	save()
	return out


## Bölüm sandığı: her bölüm sonunda açılır. Dönüş: {"text": ödül yazısı, "rare": nadir mi}
## İlk bitirişte cömert; tekrar oynayınca küçük Kor. Her dünyanın son bölümü (Bekçi) ilk seferde
## yeni bir alev rengi ya da iz garanti eder.
func level_chest(g: int, stars: int, first: bool) -> Dictionary:
	var lines: Array = []
	var rare := false
	if first and (g + 1) % LevelsScript.PER_WORLD == 0:
		var skins_left: Array = []
		for i in [1, 2, 3, 4]:
			if not skins_owned.has(i):
				skins_left.append(i)
		var trails_left: Array = []
		for i in range(1, STAR_TRAIL):
			if not trails_owned.has(i):
				trails_left.append(i)
		if skins_left.size() > 0:
			var si: int = skins_left[0]
			skins_owned.append(si)
			lines.append(tr("Yeni alev: %s!") % tr(FireScript.SKINS[si]["name"]))
			rare = true
		elif trails_left.size() > 0:
			var ti: int = trails_left[randi() % trails_left.size()]
			trails_owned.append(ti)
			lines.append(tr("Nadir iz! %s") % tr(TrailScript.TRAILS[ti]["name"]))
			rare = true
		else:
			kor += 150
			kor_lifetime += 150
			lines.append(tr("+%d Kor") % 150)
	var k := (15 + 8 * stars) if first else (4 + 3 * stars)
	kor += k
	kor_lifetime += k
	var extra := lines.duplicate()   # Kor dışındaki ödüller (yeni alev, iz, güçlendirici)
	lines.append(tr("+%d Kor") % k)
	if first and randf() < 0.3:
		var ids := ["shield", "calm", "revive"]
		var id: String = ids[randi() % ids.size()]
		inventory[id] = int(inventory[id]) + 1
		lines.append(tr(power_def(id)["name"]))
		extra.append(tr(power_def(id)["name"]))
	save()
	return {"text": "  ·  ".join(lines), "rare": rare, "kor": k + (150 if first and (g + 1) % LevelsScript.PER_WORLD == 0 and not rare else 0), "extra": extra}


# ------------------------------------------------------------ Yılbaşı etkinliği

static func xmas_on() -> bool:
	if force_xmas:
		return true
	var d := Time.get_date_dict_from_system()
	return (int(d["month"]) == 12 and int(d["day"]) >= 20) or (int(d["month"]) == 1 and int(d["day"]) <= 6)


## Hediye toplandı: Kor verir, 25'te Yılbaşı alevini açar (açıldıysa satırı döner)
func add_gift() -> String:
	xmas_gifts += 1
	kor += GIFT_KOR
	kor_lifetime += GIFT_KOR
	var line := ""
	if xmas_gifts >= XMAS_GIFTS and not skins_owned.has(XMAS_SKIN):
		skins_owned.append(XMAS_SKIN)
		line = tr("Yılbaşı alevi açıldı!")
	save()
	return line


# ------------------------------------------------------------ puanlama

## Rekor kırınca bir kez puan iste; "sonra" denirse 8 tur sonra bir kez daha
func should_ask_rate(new_best: bool) -> bool:
	if not new_best or not feature_open("rate") or int(life["runs"]) < 5:
		return false
	if rate_state == 0:
		return true
	return rate_state == 1 and int(life["runs"]) >= rate_later_run + 8


var rate_later_run := 0


# ------------------------------------------------------------ Sonsuz gece

func endless_week_value() -> int:
	return endless_week_best if endless_week == week_index() else 0


## Sonsuz gece turu bitti: rekor satırını döner
func finish_endless(m: int) -> String:
	var line := ""
	if endless_week != week_index():
		endless_week = week_index()
		endless_week_best = 0
	if m > endless_week_best:
		endless_week_best = m
		line = tr("Haftanın Sonsuz gece rekoru: %d m") % m
	if m > endless_best:
		endless_best = m
		line = tr("Sonsuz gece rekoru: %d m!") % m
	save()
	return line


## --- Macera bölümleri ---
func level_unlocked(g: int) -> bool:
	return g == 0 or (g > 0 and g < level_stars.size() and int(level_stars[g - 1]) > 0)


## Sıradaki oynanacak bölüm: ilk bitirilmemiş bölüm (hepsi bittiyse sonuncusu)
func level_next() -> int:
	for g in level_stars.size():
		if int(level_stars[g]) == 0:
			return g
	return maxi(0, level_stars.size() - 1)


static func star_bits(mask: int) -> int:
	return (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)


func level_total_stars() -> int:
	var n := 0
	for m in level_stars:
		n += star_bits(int(m))
	return n


## Bölüm bitti: yeni yıldızları kaydet, Kor ver. Dönüş: [yeni yıldız sayısı, kazanılan Kor, ilk kez mi]
## Bölüm skoru: önceki en iyiyi döndürür, yeni rekorsa kaydeder (finish_level kaydeder)
func level_score(g: int, score: int) -> int:
	if g < 0 or g >= level_best.size():
		return 0
	var prev := int(level_best[g])
	if score > prev:
		level_best[g] = score
	return prev


func total_shards() -> int:
	var n := 0
	for v in level_shard_best:
		n += int(v)
	return n


## Bölümde toplanan parçaları kaydet; yeni ulaşılan ödülleri ver. Dönüş: [kazanılan Kor, ulaşılan eşik sayısı]
func record_shards(g: int, n: int) -> Array:
	if g >= 0 and g < level_shard_best.size():
		level_shard_best[g] = maxi(int(level_shard_best[g]), clampi(n, 0, 3))
	var total := total_shards()
	var kor_gain := 0
	var reached := 0
	while shard_claimed < SHARD_REWARDS.size() and total >= int(SHARD_REWARDS[shard_claimed][0]):
		kor_gain += int(SHARD_REWARDS[shard_claimed][1])
		shard_claimed += 1
		reached += 1
	kor += kor_gain
	kor_lifetime += kor_gain
	return [kor_gain, reached]


func next_shard_reward() -> Array:
	if shard_claimed >= SHARD_REWARDS.size():
		return []
	return SHARD_REWARDS[shard_claimed]


func finish_level(g: int, mask: int) -> Array:
	var old := int(level_stars[g])
	var first := old == 0
	var merged := old | mask
	var new_stars := star_bits(merged) - star_bits(old)
	level_stars[g] = merged
	var gain := (30 if first else 0) + 10 * new_stars
	kor += gain
	kor_lifetime += gain
	save()
	return [new_stars, gain, first]


## Bitirilen bölüm sayısı (aşamalı açılım bununla ölçülür)
func cleared_count() -> int:
	var n := 0
	for m in level_stars:
		if int(m) > 0:
			n += 1
	return n


func feature_open(id: String) -> bool:
	return cleared_count() >= int(UNLOCK_AT.get(id, 0))


## Açıldı ama oyuncu henüz bir kez açmadı: düğmede "YENİ!" rozeti
func feature_new(id: String) -> bool:
	if not UNLOCK_AT.has(id) or feat_seen.has(id) or not feature_open(id):
		return false
	return id != "endless" or finale_done


func mark_seen(id: String) -> void:
	if UNLOCK_AT.has(id) and feature_open(id) and not feat_seen.has(id):
		feat_seen.append(id)
		save()


static func heart_costs(g: int) -> bool:
	return g >= HEART_FREE_LEVELS


func _now_unix() -> int:
	return int(Time.get_unix_time_from_system())


## Geçen süreye göre kalpleri doldurur, güncel sayıyı verir
func hearts_now() -> int:
	var now := _now_unix()
	if hearts >= HEART_MAX:
		hearts_t = now
		return hearts
	if hearts_t <= 0 or hearts_t > now + 60:
		hearts_t = now   # saat geri alınırsa sayaç baştan başlar
	var gained := (now - hearts_t) / HEART_SEC
	if gained > 0:
		hearts = mini(HEART_MAX, hearts + gained)
		hearts_t += gained * HEART_SEC
		if hearts >= HEART_MAX:
			hearts_t = now
	return hearts


## Sıradaki kalbe kalan saniye (kalpler doluysa 0)
func heart_wait() -> int:
	if hearts_now() >= HEART_MAX:
		return 0
	return maxi(0, HEART_SEC - (_now_unix() - hearts_t))


func use_heart() -> void:
	hearts_now()
	if hearts >= HEART_MAX:
		hearts_t = _now_unix()
	hearts = maxi(0, hearts - 1)
	save()


## Bu bölümü şimdi yeniden denemek bedava mı (son sönüşten beri 3 dk geçmedi, haritaya dönülmedi)
func free_retry(g: int) -> bool:
	return HEART_ENTRY and g >= 0 and g == retry_g and _now_unix() <= retry_until


func note_level_death(g: int) -> void:
	retry_g = g
	retry_until = _now_unix() + HEART_RETRY_SEC


func clear_free_retry() -> void:
	retry_g = -1
	retry_until = 0


## Bölüm başlıyor. retry: sonuç ekranından "Tekrar". Kalp harcandıysa true.
## Yarıda çıkmak kalbi geri vermez; yeniden deneme hakkı yalnız aynı bölüm için geçerli.
func enter_level(g: int, retry: bool) -> bool:
	if not HEART_ENTRY or not heart_costs(g):
		return false
	if retry and free_retry(g):
		return false
	clear_free_retry()
	use_heart()
	entry_paid_g = g
	return true


## Bölümü bitiren kalbini geri alır: kalp yalnızca vazgeçilen başarısız denemelerde gider
var entry_paid_g := -1   # oturumluk: girişte kalp ödenen bölüm


func refund_entry(g: int) -> bool:
	if not HEART_ENTRY or entry_paid_g != g:
		return false
	entry_paid_g = -1
	add_heart(1)
	return true


func add_heart(n: int) -> void:
	hearts_now()
	hearts = mini(HEART_MAX, hearts + n)
	save()


static func mmss(sec: int) -> String:
	return "%d:%02d" % [sec / 60, sec % 60]


## Yardım eli: aynı bölümde art arda sönen oyuncu "kara delikte" kalmasın (oyun yeniden denemeye değsin).
## 2 sönme: hafif yardım, 4 sönme: güçlü yardım. Bölüm bitince sıfırlanır.
const ASSIST_AT := [2, 4]


func assist_level(g: int) -> int:
	if g < 0 or g >= level_fails.size():
		return 0
	var f := int(level_fails[g])
	return 2 if f >= ASSIST_AT[1] else (1 if f >= ASSIST_AT[0] else 0)


## Bölümde sönünce: sönme sayısı +1, en iyi yüzde güncellenir. Dönen değer: önceki en iyi yüzde.
func record_level_fail(g: int, pct: int) -> int:
	if g < 0 or g >= level_fails.size():
		return 0
	var prev := int(level_pct[g])
	level_fails[g] = int(level_fails[g]) + 1
	level_pct[g] = maxi(prev, clampi(pct, 0, 99))
	return prev


func clear_level_fail(g: int) -> void:
	if g < 0 or g >= level_fails.size():
		return
	level_fails[g] = 0
	level_pct[g] = 100


## Eski (dünya başına 5) dizi -> yeni (dünya başına 7). Yeni eklenen 5. ve 6. bölümler boş başlar.
func _remap_levels(old: Array) -> Array:
	var out: Array = []
	for i in LevelsScript.COUNT:
		out.append(0)
	for g in mini(old.size(), LevelsScript.OLD_PER_WORLD * 7):
		out[LevelsScript.remap_old(g)] = old[g]
	return out


## Patron ilk kez mi yenildi? Evetse kaydeder ve true döner (ödül + hikâye bir kez)
func boss_first_defeat(w: int) -> bool:
	if bosses_beaten.has(w):
		return false
	bosses_beaten.append(w)
	return true
