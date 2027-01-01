extends Node2D
## Kül — ana oyun döngüsü. Sahne ağacı tamamen burada kuruluyor.

const FireScript := preload("res://scripts/fire.gd")
const WoodScript := preload("res://scripts/wood.gd")
const HudScript := preload("res://scripts/hud.gd")
const HazardScript := preload("res://scripts/hazard.gd")
const FieldScript := preload("res://scripts/field_obj.gd")
const ObstacleScript := preload("res://scripts/obstacle.gd")
const LaneScript := preload("res://scripts/lane_obj.gd")
const LaneGuide := preload("res://scripts/lane_guide.gd")
## Şerit koşusu (1.76 denemesi): macera bölümleri 3 şeritte oynanır, ısı barı can olur
const LANE_RUN := false
## Bölüm sürprizleri (Levels.TWISTS)
const TAILWIND_SPEED := 1.15
const GOLDEN_HEAT := 1.3
const TWIST_BANNERS := {
	"night": "Gece bölümü!\nIşığın etrafı aydınlatır, kor tozları daha çok parlar",
	"tailwind": "Arka rüzgâr!\nDünya daha hızlı akar, odun daha sık gelir",
	"emberrain": "Kor tozu yağmuru!\nGökten kor tozu iner, topla",
	"golden": "Altın odunlar!\nOdunlar daha çok ısıtır, Kor ödülü artar",
}
const LANE_HIT := 34.0        # 3 çarpma = sönme
const LANE_MOVE := 2600.0     # şerit değiştirme hızı (px/sn)
const AbilityBtn := preload("res://scripts/ability_btn.gd")
const BoostBtn := preload("res://scripts/boost_btn.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const BackdropScript := preload("res://scripts/backdrop.gd")
const PickerScript := preload("res://scripts/picker.gd")
const FontBold := preload("res://fonts/Outfit_800ExtraBold.ttf")
const ProgressScript := preload("res://scripts/progress.gd")
const MenuScript := preload("res://scripts/menu.gd")
const ShardScript := preload("res://scripts/shard.gd")
const ServicesScript := preload("res://scripts/services.gd")
const NotifyScript := preload("res://scripts/notify.gd")
const PowerupScript := preload("res://scripts/powerup.gd")
const CrashlogScript := preload("res://scripts/crashlog.gd")
const GustScript := preload("res://scripts/gust.gd")
const LangScript := preload("res://scripts/lang.gd")
const FinaleScript := preload("res://scripts/finale.gd")
const GhostScript := preload("res://scripts/ghost.gd")
const FINAL_M := 2400.0           # Güneş Ocağı'nın sonu: final sahnesi
const CampfireScript := preload("res://scripts/campfire.gd")
const RecordFlagScript := preload("res://scripts/recordflag.gd")
const TrailScript := preload("res://scripts/trail.gd")
const BeaconScript := preload("res://scripts/beacon.gd")
const ChaseScript := preload("res://scripts/chase.gd")
const BiomeRulesScript := preload("res://scripts/biome_rules.gd")
const SpiritScript := preload("res://scripts/spirit.gd")
const Analytics := preload("res://scripts/analytics.gd")
const PerfectTap := preload("res://scripts/perfect_tap.gd")
const RandomEvents := preload("res://scripts/random_events.gd")
const CompanionScript := preload("res://scripts/companion.gd")
const TitleScript := preload("res://scripts/title.gd")
const EmbersScript := preload("res://scripts/embers.gd")
const RareKorScript := preload("res://scripts/rare_kor.gd")
const Rewards := preload("res://scripts/rewards.gd")
const WorldCardScript := preload("res://scripts/worldcard.gd")
const GroundGlowScript := preload("res://scripts/groundglow.gd")
const JourneyScript := preload("res://scripts/journey.gd")
## Tempo ritmi (1.36): sakin -> yoğun -> ödül döngüsü. Engel sıklığı ve kor tozu buna göre değişir.
## Oyuncu sürekli aynı yoğunlukta değil; nefes, gerilim ve ödül anları sırayla gelir.
const PACE_LEN := [7.0, 18.0, 5.0]        # saniye: sakin, bölüm, ödül
const PACE_HAZARD := [0.45, 1.3, 0.0]     # engel sayacının akış hızı
## Bölümler (1.37): yoğun evre her seferinde başka bir oyun biçimi olur.
## Halkalar (nişan al, geç), geçit (boşluktan geç, dal), fırtına (engel yağmuru), kovalamaca.
const SegmentsScript := preload("res://scripts/segments.gd")
const Levels := preload("res://scripts/levels.gd")
const LevelToastScript := preload("res://scripts/level_toast.gd")
const GoalRowsScript := preload("res://scripts/goal_rows.gd")
const HeartRowScript := preload("res://scripts/heart_row.gd")
const SEG_KINDS := ["rings", "gates", "storm", "chase", "lanterns"]
const RING_HEAT := 6.0
const RING_SCORE := 12
const GATE_SCORE := 15
const GATE_HEAT := 3.0
const GATE_HIT := 12.0
const GATE_IFRAME := 0.6
const ROCK_R := 16.0      # alevin kayaya göre yarıçapı (katı çarpışma)
const DIVE_SPEED := 980.0
const PACE_EMBER := [1.0, 0.0, 0.7]      # bölüm (halka, geçit, fırtına...) sırasında kor tozu yok: tek olay
const GOLD_SCORE := 10
const WORLD_COLS := [Color(1.0, 0.72, 0.35), Color(1.0, 0.55, 0.3), Color(1.0, 0.82, 0.4), Color(0.6, 0.95, 0.5), Color(0.65, 0.85, 1.0), Color(0.8, 0.65, 1.0), Color(1.0, 0.95, 0.75)]
## Kor tozları: odunların arasında akan küçük ışıklar (sürekli küçük ödül, akış hissi)
const EMBER_HEAT := 0.45
const ORB_EMBERS := 14          # kor yumağı patlayınca alınan kıvılcım
const EMBER_SCORE := 2
const EMBER_START_M := 6.0
## Toz zinciri sürdükçe hız biraz artar (akış hissi); zincir kopunca yavaşça normale döner
const RUSH_PER := 0.012
const RUSH_MAX := 0.18
const SplashScript := preload("res://scripts/splash.gd")
const AfterimageScript := preload("res://scripts/afterimage.gd")
## OYNA'dan sonra kısa nefes: soğuma ve engel yok, ilk dokunuşla ya da süre dolunca başlar
const INTRO_GRACE := 2.2
const TrialScript := preload("res://scripts/world_trial.gd")
const ShareCardScript := preload("res://scripts/share_card.gd")
const SnowScript := preload("res://scripts/snow.gd")
const BuddyScript := preload("res://scripts/buddy.gd")
const RunCards := preload("res://scripts/run_cards.gd")
const FriendCode := preload("res://scripts/friend_code.gd")
const PassBar := preload("res://scripts/pass_bar.gd")
const FireAura := preload("res://scripts/fire_aura.gd")
const Foreground := preload("res://scripts/foreground.gd")
const Juice := preload("res://scripts/juice.gd")
const BossFx := preload("res://scripts/boss_fx.gd")
const BOSS_CLEAN_KOR := 20
const FRIEND_KOR := 25
const STORE_URL := "https://play.google.com/store/apps/details?id=com.kahramangames.ashbound"

const CAMP_FIRST_M := 300.0       # ilk kamp ateşi
const CAMP_EVERY_M := 400.0       # sonra her 400 m'de bir
const NEAR_MISS_SCORE := 15

## Gece olayları: bazı turlar özel bir kuralla başlar
const NIGHT_EVENTS := {
	"moon": {"name": "Dolunay", "desc": "Karanlık azaldı"},
	"storm": {"name": "Fırtına gecesi", "desc": "Daha çok engel, puan x1.3"},
	"sparks": {"name": "Kıvılcım gecesi", "desc": "Kömür ve reçine bol"},
	"frost": {"name": "Ayaz", "desc": "Hızlı soğursun, odun daha çok ısıtır"},
}

enum State { READY, PLAYING, DEAD, FINALE }

# --- Ayarlar (denge) ---
const GRAVITY := 1350.0
const TAP_IMPULSE := 560.0        # kısa dokunuş sıçraması
const TAP_PUSH_X := 70.0          # dokununca hafif yana itme
const HOLD_DELAY := 0.14          # bu süreden uzun basış = "basılı tutma"
const HOLD_THRUST := 1950.0       # basılı tutarken yukarı itiş
const HOLD_WOBBLE := 1100.0       # basılı tutarken yana savrulma (kontrol zorlaşır)
const MAX_RISE := 840.0
const MAX_FALL := 900.0           # düşüş hız sınırı: tepki verecek zaman kalsın
const APEX_HANG := 0.6            # tepe noktasında yerçekimi çarpanı (havada kısa süzülme)
const CENTER_PULL := 3.0          # ateşi yatayda merkeze çeken yay
const X_DAMP := 1.6
const HOLD_SWAY := 0.0            # basılı tutma salınımının gücü (eski rastgele savrulmaya yakın)
const PHYS_STEP := 1.0 / 120.0
## Kare sınırı: 20 fps'e kadar oyun gerçek hızda akar (altında yavaşlar). Fizik PHYS_STEP alt adımlarıyla kalır
const MAX_FRAME_DT := 1.0 / 20.0
const EDGE_WARN := 60.0          # tavana / zemine bu kadar yaklaşınca alevde ince uyarı
const LAST_SAVE_FRAC := 0.08     # "Son anda!": ısı bu oranın altındayken yakıt kurtarırsa
const LAST_SAVE_KOR := 5
const LAST_SAVE_CD := 10.0
const HOLD_RELEASE_VY := 420.0    # basılı tutup bırakınca bu hızın üstündeki yükseliş
const HOLD_RELEASE_KEEP := 0.5    # ... bu oranda korunur (kalan kırpılır)    # hareket fiziği en fazla bu kadarlık adımlarla
## Zemin (1.35): soğuk toprak ateşi anında söndürmez. Değince alev seker, ısı kaybeder,
## kısa süre korunur. Yalnızca ısı biterse söner: ölüm her zaman görünür bir sebebe bağlı.
const GROUND_HIT := 16.0          # zemine değmenin ısı bedeli (başta)
const GROUND_HIT_RANGE := 10.0    # zorluk eğrisi sonunda eklenen bedel
const GROUND_BOUNCE := 700.0      # zeminden sekme hızı
const GROUND_IFRAME := 0.7        # sekmeden sonra zemin bedeli alınmayan süre

const TEMP_START := 100.0
const START_TEMP_RATIO := 0.7     # tur, en yüksek sıcaklığın %60'ıyla başlar
const DECAY_BASE := 5.0           # saniyede sıcaklık kaybı (başta)
const DECAY_RANGE := 2.4          # zorluk eğrisi sonunda eklenen kayıp (1.88: 3.0 -> 2.4, uzun bölümlerde geç dünyalar)
## Tek zorluk eğrisi: D = (mesafe / 2400) ^ DIFF_POW, 7 dünyaya yayılır
const DIFF_POW := 1.4
const BREATHER_M := 40.0          # her yeni dünyanın ilk 40 m'si biraz rahat
const GROUND_DRAIN := 22.0        # yerdeyken ek kayıp
const TAP_COST := 0.6             # her parlama biraz ısı yakar
const DRY_HEAT := 17.0
const DRY_SCORE := 10
const WET_COLD := 14.0
const WET_SCORE := 30

const SPEED_START := 300.0
const SPEED_MAX := 500.0
const PX_PER_METER := 50.0
const FINAL_SPEED := 1.22     # son düzlükte hız çarpanı
const FINAL_AT := 0.82        # bölümün yüzde kaçında son düzlük başlar (kısa bölümlerde)
const FINAL_STRAIGHT_M := 90.0  # uzun bölümlerde son düzlük en fazla bu kadar (boş koşu uzamasın)
const BOSS_TAIL_M := 55.0     # Bekçi bitince son düzlüğe kadar sakin pay
const HIT_DIST := 52.0
const WET_CHANCE := 0.3

const HAZARD_START_M := 30.0      # engeller bu mesafeden sonra başlar
# 1.92: bölüm başında odun şansı (W4-W7'de ölümlerin yarısı bölümün ilk %10-30'unda, odunsuz)
const OPEN_WOOD_AT := 0.6          # bölümün bu saniyesinde ulaşılabilir kuru odun yoksa biri gelir
const OPEN_WOOD_UNTIL := 3.0       # açılış odunu en geç bu saniyede ekrana girer
const EARLY_WOOD_PART := 0.25      # bölümün ilk çeyreğinde...
const EARLY_WOOD_HEAT := 0.45      # ...ısı bu oranın altındaysa...
const EARLY_WOOD_WAIT := 2.5       # ...ulaşılabilir odun en geç bu kadar saniyede görünür
# 2.03: Karlı Dağ, Harabe, Güneş Ocağı (W5-W7) botlarda en çok soğuktan sönülüyordu (engel yoğun
# arkasında odunsuz kalış). Bu dünyalarda odun biraz sık gelir ve ısı düşükken önde odun yoksa kısa sürede biri gelir.
const LATE_WOOD_WORLD := 4         # bu dünyadan (0'dan sayılır: 4 = Karlı Dağ) itibaren
const LATE_WOOD_MULT := 0.88       # odun aralığı çarpanı
const LATE_WOOD_HEAT := 0.4        # ısı bu oranın altındaysa...
const LATE_WOOD_WAIT := 1.4        # ...ve bu kadar saniyedir önde odun yoksa bir odun gelir (ekran sakinse)
const LATE_WOOD_FORCE := 3.0       # ekran kalabalık olsa da en geç bu sürede
const LATE_WOOD_DY := 240.0        # önde sayılan odun alevin hizasına en çok bu kadar uzak
const LATE_BOSS_HEAT := 0.3        # Bekçi sınavında ısı bunun altındaysa odun alevin hizasına yakın gelir
const RAIN_DRAIN := 7.5           # yağmurda saniyede ek kayıp
const COLD_HIT := 20.0            # soğuk akıma çarpınca ani kayıp
const ICICLE_HIT := 16.0
const GAS_HEAT := 14.0             # bataklık gazı patlayınca ısıtır
const GAS_KICK := 760.0            # ve yukarı savurur
const THERMAL_LIFT := 900.0        # sıcak hava akımı yukarı iter (px/s²)
const THERMAL_HEAT := 9.0          # saniyede ısıtır
const MOTH_HIT := 14.0            # güve alevi kemirir
const MOTH_START_M := 150.0       # güveler bu mesafeden sonra gelir
const MOTH_PUSH := 130.0           # 1.92: güve alevi aşağı iter (170: zemine düşürüp ikinci darbe getiriyordu)
const GUST_START_M := 30.0        # genel esintiler bu mesafeden sonra başlar
const GUST_FORCE := 820.0         # esinti kuvveti (px/s²)
const WIND_MIN := 850.0
const WIND_MAX := 1350.0

var state: State = State.READY
var view: Vector2
var ground_y: float
var fire_home_x: float

var fire: FireScript
var world: Node2D
var vel := Vector2.ZERO
var pressing := false
var press_time := 0.0
var temp := TEMP_START
var meters := 0.0
var bonus := 0
var combo := 0           # art arda toplanan yakıt sayısı
var combo_timer := 0.0   # seri bu süre dolmadan sürdürülmeli
var best_combo := 0
var icicle_announced := false
var thermal_announced := false
var gust_announced := false
var spring_announced := false
var gas_announced := false
var lantern_announced := false
var dash_announced := false
## Kovalamaca: soldan gelen karanlık cephesi
var chase: ChaseScript
## Biyom kuralları (scripts/biome_rules.gd)
var biome_rules: BiomeRulesScript
## Eski ruh: turda bir kez, zaman durur ve iki armağandan biri seçilir
var spirit: SpiritScript = null
var spirit_at := -1.0
const SPIRIT_KOR := 60
const SPIRIT_POWER_T := 8.0
var chase_t := 0.0
var chase_timer := 45.0
var chase_hit := false
var chase_warn := 0.0
## Yol seçimi: dikenli dal yolu ikiye böler
var split_timer := 30.0
## Biyom olayları: her dünyada bir kez büyük bir an (kum fırtınası, çığ, sis…)
var event_overlay: ColorRect
var bev_name := ""
var bev_t := 0.0
var bev_at := -1.0
var firefly_announced := false
var bev_tick := 0.0
var bev_wind := Vector2.ZERO
const BEV_LEN := {"sand": 7.0, "avalanche": 6.0, "fog": 8.0, "sparkfall": 6.0, "twister": 6.0, "rubble": 6.0}
var split_announced := false
const SPLIT_START_M := 150.0
const LEDGE_HIT := 10.0
const CHASE_START_M := 250.0
const CHASE_LEN := 7.5
const CHASE_COLD := 9.0
const CHASE_WARN := 2.5
## Atılma: sağa kaydırınca kısa, hızlı hamle; ısı harcar, kısa süre engellerden etkilenmez
var _press_pos := Vector2.ZERO
var _press_ms := 0
var _swiped := false
var dash_t := 0.0
var dash_cd := 0.0
const DASH_COST := 5.0
const DASH_SPEED := 1150.0
## 1.95 "Isı = güç" denemesi: ısı harcanan bir güçtür. false = eski davranış (5° atılma, tam soğuma)
const HEAT_POWER := true
var heat_power := HEAT_POWER    # testler kapatabilsin diye örnek değişkeni
const POWER_HI := 0.70          # ALEV kademesi: x3 puan, büyük alev, küçük mıknatıs
const POWER_MID := 0.40         # x2 puan
const POWER_DECAY := 0.6        # kendiliğinden soğuma bu oranda (ısı artık bir sayaç değil)
const BOOST_COST := 0.18        # alev atılımı ısının bu oranını harcar
const BOOST_MIN := 0.25         # ısı bu oranın altındaysa atılım olmaz
const BOOST_TIME := 1.3
const BOOST_SPEED := 1.6
const BOOST_SCORE := 2.0
const BOOST_IFRAME := 0.35      # atılımın başında katı engellerden de korur
const OVERFLOW_AT := 0.95       # bu oranın üstünde odun ısı vermez: "Taşan ısı"
const SMASH_SCORE := 10
var boost_t := 0.0
var power_pts := 0.0            # kademe ve atılım çarpanının mesafe puanına eki
var overflow_n := 0
var overflow_hints := 0
var boost_no_t := 0.0
var power_hint_done := false
## 1.97 "Kıvılcım": engeli değmeden sıyırmak ısı verir (yakın bant %4, jilet bant %8; engel başına bir kez).
## Bantlar engelin çarpışma yarıçapına göre (skim_bands). false = eski kıl payı (yalnız buz/güve, puan)
const KINDLING := true
const SKIM_NEAR := 0.04         # yakın bant: en yüksek ısının %4'ü
const SKIM_RAZOR := 0.08        # jilet bant: %8
const SMASH_REFUND := 0.06      # atılımla parçalamak ısının %6'sını geri verir
const SKIM_SURGE := 0.15        # sıyırınca 0,4 sn küçük hız atağı
const SKIM_SURGE_T := 0.4
const PILLAR_SKIM_R := 50.0     # kaya geçidinin sıyırma yarıçapı
const SKIM_DIRS := [Vector2(1, 0), Vector2(0.7071, 0.7071), Vector2(0, 1), Vector2(-0.7071, 0.7071),
	Vector2(-1, 0), Vector2(-0.7071, -0.7071), Vector2(0, -1), Vector2(0.7071, -0.7071)]
var skim_surge_t := 0.0
var skim_step := 0              # art arda sıyırma: ses perdesi yükselir
var skim_step_t := 0.0
## 1.97 "Alev Koşusu": bitişten ~6 sn önce (patron bölümünde patron yenilince) şenlik: alev büyür,
## yumuşak engeller dokununca patlar, puan x2, yeni katı engel gelmez, kapıda patlamayla biter
const BLAZE_RUN := true
const BLAZE_SEC := 6.0
var blaze_on := false
var blaze_done := false         # bu denemede oynandı
var blaze_time := 0.0
var blaze_step := 0             # Koşuda toplanan kor: perde yükselir
var blaze_ember_t := 0.0
var moth_announced := false
var gust: GustScript
var campfires: Array[Node2D] = []
## Yakılabilir fener/meşale/çalılar
var beacons: Array[BeaconScript] = []
var beacon_timer := 8.0
var light_chain := 0
var light_chain_t := 0.0
const BEACON_START_M := 40.0
const LIGHT_HEAT := 8.0
const LIGHT_SCORE := 12
var next_camp_m := CAMP_FIRST_M
var camp_announced := false
var flag: RecordFlagScript
var trail: TrailScript
var death_cause := ""
var night_event := ""
var daily_run := false
var finale: FinaleScript
var ghost: GhostScript
var retry_btn: Button
var menu_btn: Button          # tur sonunda menüye dönüş (dokunmak hemen yeni tur başlatır)
## Tur sonu sonuç ekranı
var result_panel: PanelContainer
var death_scrim: ColorRect     # sonuç panelinin arkasında yumuşak karartma (yalnız görsel)
var res_title: Label
var res_cause: Label
var res_dist: Label
var res_record: Label
var res_stats: HBoxContainer
var res_extra: Label
var res_rewards: Label
var res_goal: Label
var res_share: Button
var res_rate: Button
var res_pass: PassBar
var pass_xp_start := 0
var aura: FireAura
var fg: Foreground
var juice: Juice
var boss_fx: BossFx
var zoom_kick := 0.0   # kamera yakınlaşması (rekor, alev seli); kendiliğinden söner
var snow: Node2D
## Sonsuz gece: hikâye bitince açılan, sonu olmayan mod
var endless := false
var endless_line := ""
## Kıvılcım yoldaşı
var buddy: Node2D
var buddy_cd := 4.0
## Patron anı: her dünyanın sonunda 16 saniyelik sınav
const BOSS_LEN := 16.0
const BOSS_HIT_SEC := 1.6     # 2.09: patron anında yutulan her odun patronun canından bu kadar sn götürür
const BOSS_KOR := 15
const AYAZ_KOR := 100
const AYAZ_LEN := 20.0
const BOSS_FIRST_KOR := 100   # bir patronu ilk kez yenince
var boss_hp_seen := 0
var boss_phase_seen := 1
const BOSS_NAMES := ["Kıvılcım fırtınası", "Hortum geçidi", "Kum duvarı", "Güve sürüsü", "Buz devi", "Çöken kule", "Karanlık dalgası"]
var boss_t := 0.0
var boss_next := 300.0
var boss_wood_t := 0.0
var lvl_play_t := 0.0        # bölümde geçen oyun süresi (açılış odunu için)
var open_wood_done := false
var early_dry_t := 0.0       # ilk çeyrekte, soğukken ulaşılabilir odunsuz geçen süre
var share_card: ShareCardScript = null
const RESULT_MAX_REWARDS := 4
const TUT_HINT_T := 15.0         # alttaki dokun/basılı tut ipucunun süresi (ilk tur)
const FIRST_RUNS_SIMPLE := 3     # bu kadar tur oynanana kadar ana ekran sade
const READY_FIRE_SCALE := 1.7    # ana ekranda ateşin büyüklüğü
var run_start_best_m := 0
var force_first_run := false      # `-- --first-run`: ilk tur deneyimini test et
var finale_test := false          # `-- --finale-test`: tura finale yakın başla (CI)
var next_mile := 100.0
var gust_timer := 8.0
var gust_time := 0.0      # kalan esinti süresi
var gust_len := 0.0
var gust_dir := 1.0       # 1 aşağı bastırır, -1 yukarı iter
var combo_label: Label
var best := 0
var speed := SPEED_START
var spawn_timer := 0.6
var dead_time := 0.0
var shake := 0.0
var ready_t := 0.0
var title_logo: Control
var launching := false
var run_intro_t := 0.0
var comp_talk_t := 3.0
var embers: EmbersScript
var world_card: Control
var ground_glow: Node2D
var journey: Control
var _upg_snap := {}
var low_fx := false
var fx_scale := 1.0     # grafik kalitesi: parçacık sayısı çarpanı (Düşük 0.5, Orta 0.75, Yüksek 1)
var tap_mult := 1.0     # dokunma hassasiyeti: dokunuş sıçraması çarpanı (0.9 / 1.0 / 1.1)
var _world_card_args: Array = []
var segments: SegmentsScript
## Macera bölümü
var level_mode := false
var pending_level := -1
var level_g := 0
var level_w := 0
var level_len := 500.0
var level_info: Dictionary = {}
var level_seg_i := 0
var level_seg_a1 := 0.0     # bölüm olaylarının bittiği mesafe (son düzlük ya da Bekçi'den önce)
var level_seg_open := false
var level_hits := 0
var level_t0 := 0.0                 # bölüm başlangıç zamanı (analitik: bölüm süresi)
var level_embers := 0       # bölümde toplanan kor tozu
var level_chain := 0        # bölümdeki en uzun kor tozu zinciri
var level_goal3 := {}
var level_skims := 0           # bölümde kıl payı (sıyırma) sayısı (hedef "skim")
var level_blaze_kor := 0       # Alev Koşusunda toplanan kor tozu (hedef "blaze")
var level_tier_t := 0.0        # ALEV kademesinde geçen süre (hedef "tier")
## Bölüm hedefleri (3 yıldız): bölüm başında 2 sn kısa satırlar (yalnız ilk denemede), sönüş ekranında ilerleme
var goals_hud: Control = null
var goals_intro_t := 0.0
const GOALS_INTRO_T := 2.0
var res_goals: Control = null
## "Son nefes": ısı soğumadan bitince 0,6 sn ağır çekim; bu arada yakıt ya da kıl payı turu kurtarır (denemede bir kez)
const LAST_BREATH := true
const LAST_BREATH_T := 0.6     # gerçek süre (ağır çekim ölçeğinden bağımsız)
const LAST_BREATH_SCALE := 0.45
const LAST_BREATH_HEAT := 0.12
var last_breath_on := LAST_BREATH   # testler kapatabilsin
var lb_used := false
var lb_t := 0.0
var lb_beat := 0.0
var _temp_frame0 := 0.0        # karenin başındaki ısı: dışarıdan sıfırlanan ısı (test, turu bitir) son nefes açmaz
var level_secret_done := false
## Son düzlük: bölümün son %18'inde (uzun bölümde son 90 m) hız artar, bitişte ışık kapısı görünür
var level_final := false
var level_twist := ""         # bölüm sürprizi (Levels.TWISTS): night, tailwind, emberrain, golden
var twist_timer := 0.0
## 1.92: bölüm hedef türü (Levels.TYPES): survive, race, perfect, collect, escape, coldrun
var level_type := ""
var level_tinfo := {}
var level_time := 0.0          # bölümde geçen süre (hayatta kal / zamana karşı)
var level_try_t := 0.0         # bu denemenin süresi (kayıttan geri gelmez): ilk 10 sn kalp almaz
var level_pseen := 0           # bölümde sayılan geçiş (halka, geçit, fener, engel)
var level_pgood := 0           # bunların temiz olanları
var race_boost := 0.0          # zamana karşı: temiz geçiş ve zincir hızlandırır, darbe yavaşlatır
var esc_t := 0.0               # kaçış: karanlığın bölümdeki süresi
var esc_touch := 0.0           # kaçış: karanlığa değilen toplam süre
var esc_gain := 0.0            # kaçış: darbelerle karanlığın kazandığı yol (px)
var obj_label: Label           # skorun altında hedef satırı (sayaç / geri sayım)
const RACE_SPEED := 0.78       # zamana karşı: dünya biraz yavaş akar
const RACE_PASS_BOOST := 0.08  # her temiz geçiş
const RACE_BOOST_MAX := 0.45
const RACE_HIT_SLOW := -0.2    # darbe: ~5 sn yavaşlık
const ESCAPE_COLD := 16.0      # kaçış: karanlığa değince saniyede ısı kaybı
const ESCAPE_HIT_GAIN := 38.0  # kaçış: her darbede karanlık bu kadar (px) yaklaşır
const ESCAPE_PASS_PUSH := 12.0 # temiz geçiş onu geri iter
const ESCAPE_RECOVER := 5.0    # saniyede kendiliğinden geri çekilme (px)
const COLDRUN_SPAWN := 1.45    # sınırlı ısı: yakıt aralığı çarpanı
var level_assist := 0          # yardım eli: 0 yok, 1 hafif, 2 güçlü (art arda sönmelerden)
var rescue_used := false       # "Son kıvılcım": bölümde bir kez, ısı kritikken önüne odun gelir
var rescue_at := -99.0         # Son kıvılcımın geldiği an (run_seconds); Kömürcük hemen üstüne binmesin
## Ateş ruhu yetenekleri (companion.gd, 1.90). comp_lv: seçili ruhun seviyesi (tur başında okunur)
var comp_lv := 1
var comp_fetch_cd := 4.0
var comp_rescue_used := false  # Kömürcük: bölümde (serbest uçuşta turda) bir kez
var comp_shield := 0           # İlk Alev: ruh kalkanı (0/1)
var comp_shield_cd := 0.0      # İlk Alev 2-3. seviye: yeniden dolma
var comp_guide_ref: Variant = null   # Fener: çizginin gösterdiği engel (Dictionary geçit ya da Node2D engel)
var last_pct := -1             # son sönmede bölümün yüzde kaçı geçildi
## Yarı yol kaydı (1.88): bölümün yarısı geçilince durum saklanır. Bu denemede sönersen kalp gitmez,
## sonuç ekranındaki düğme bölümü bir kez yarı yoldan sürdürür (ısı %60). İkinci sönüş normal sayılır.
const CHECKPOINT_AT := 0.5
const CHECKPOINT_HEAT := 0.6
var level_cp_hit := false      # bu denemede yarı yol geçildi
var level_cp_used := false     # bu deneme yarı yoldan başladı (kayıt denemede bir kez)
var level_cp_snap := {}        # yarı yoldaki durum: mesafe, parçalar, kor tozu, hasar
var cp_ready_g := -1           # sonuç ekranı: bu bölüm yarı yoldan sürdürülebilir
var entry_retry := false       # 1.97: sıradaki bölüm sonuç ekranındaki "Tekrar" ile başlıyor (kalp girişte)
var cp_pending := false        # sıradaki bölüm kurulumu yarı yoldan başlasın
var level_cp_msg := ""         # kayıt nasıl duyuruldu: banner ya da popup (test için)
var level_msg := ""            # bölüm açılışında kart kapanınca çıkacak yazı (sürpriz, yarıdan devam, yardım)
var last_pct_prev := 0
const RESCUE_AT := 0.16        # ısı / en yüksek ısı bu oranın altına inince kurtarma odunu
var finish_gate: Node2D = null
const FinishScript := preload("res://scripts/finishline.gd")
var level_shards := 0
var level_shard_next := 0
var level_end_ui: Control = null
var level_adv_t := 0.0
## 2.01 bölüm sonu "2x Kor (reklam)": şeritte isteğe bağlı düğme; dokunulmazsa akış bozulmaz
var double_btn: Button = null
var _double_kor := 0          # bu bölümde kazanılan (2 katı için) Kor
var _double_wait := false     # reklam izleniyor: sıradaki bölüme geçiş bekler
const DOUBLE_OFFER_T := 3.0   # düğme varken şeridin en kısa süresi
var hearts_box: Control = null
var ghosts: Node2D = null   # atılma/dalış izleri
var fields: Array[Node2D] = []   # kor çiçekleri ve kül girdapları
var obstacles: Array[Node2D] = []  # 1.88: su fıskiyesi, sallanan gülle, yel değirmeni (obstacle.gd)
var lane_mode := false
var lane := 1                 # 0 üst, 1 orta, 2 alt
var lane_y: Array[float] = [530.0, 760.0, 990.0]
var lane_objs: Array[Node2D] = []
var lane_dist := 0.0          # sıradaki engel sırasına kalan yol (px)
var lane_free := 1            # son sırada kesin boş olan şerit
var lane_prev := 1
var lane_switch_t := 9.0
var lane_rows := 0
var lane_log_told := false
var lane_guide: Node2D = null
var lane_fill := false       # ilk karede ısıyı (canı) doldur
const BLOOM_HEAT := 12.0
const BLOOM_LAUNCH := 560.0
const VORTEX_HIT := 14.0
## 1.88 yeni engeller: değince ısı kaybı (koruma ve atılma korur)
const GEYSER_HIT := 6.0            # fıskiye artık fırlatır: su ateşe az ısı kaybettirir (eski 15)
const GEYSER_LAUNCH := 1050.0      # fıskiyenin alevi yukarı fırlatma hızı
const GEYSER_LOCK := 0.15          # fırlatma anında kısa kontrol kilidi
const GEYSER_CEIL_PAD := 80.0      # fırlatmanın tepe noktası tavanın bu kadar altında kalır
var geyser_lock_t := 0.0
var geyser_rise := 0.0             # fırlatma sürerken MAX_RISE yerine geçen yükseliş sınırı
const PENDULUM_HIT := 16.0
const MILL_HIT := 13.0
## 1.93 dünya engelleri
const FOG_DRAIN := 7.0     # zehirli sisin en derininde saniyede ısı kaybı
const FOG_HURT := 4.0      # bir sisten bu kadar ısı kaybı darbe sayılır (derece/hedef)
const AV_HIT := 16.0
const DOOR_HIT := 14.0
const BAT_HIT := 12.0
## 2.02 dünya imzaları (obstacle.gd VINES..MAGMA)
const VINE_HIT := 5.0        # Orman: hafif (1. dünya zorlaşmasın)
const MIRROR_HIT := 12.0
const GAS_HIT := 12.0
const CRYSTAL_HIT := 10.0
const SAW_HIT := 13.0
const MAGMA_HIT := 12.0
const TUMBLE_HEAT := 14.0    # ot yumağı yakıttır
const VINE_BURN_HEAT := 4.0  # atılımla yakarak geçince
const NEW_OBS := ["vines", "tumble", "mirror", "gas", "crystal", "saw", "magma"]
## 2.03: serbest uçuşta dünya başına gelebilen engeller (backdrop teması -> bölüm türleri)
const FREE_OBS := {
	"Orman": ["vines"],
	"Bozkır": ["mill", "tumble"],
	"Çöl": ["mirror"],
	"Bataklık": ["geyser", "fog", "gas"],
	"Karlı Dağ": ["pendulum", "avalanche", "crystal"],
	"Harabe": ["doors", "bat", "saw"],
	"Güneş Ocağı": ["magma", "mill"],
}
const FREE_OBS_M := 300.0       # serbest uçuşta dünya engelleri bu mesafeden önce gelmez
const FREE_OBS_CHANCE := 0.45   # bölüm başına dünya engeli seçilme şansı
var heart_row: Control = null
var hearts_label: Label = null
var hearts_ad_btn: Button = null
var hearts_g := -1          # kalp bekleyen bölüm
var _hearts_tick := 0.0
const LEVEL_ADV_T := 1.8
const LV_MOTHS := 17
const LV_WIND := 5        # macerada güveler bu bölümde tanıtılır, öncesinde çıkmaz
var seg_kind := ""
var seg_flip := false      # zikzak geçitte sıradaki boşluk üstte mi
## Yeni bölüm türlerinin açılış yazıları (her biri ayrı bir oyun biçimi)
const SEG_BANNERS := {
	"fireflies": "Ateş böceği yolu!\nIşıklı yolu izle, her biri ısıtır",
	"wind": "Rüzgâr tüneli!\nRüzgâr seni yukarı aşağı savurur, boşlukta dur",
	"updraft": "Sıcak hava sütunları!\nİçine gir, yüksel, tepedeki altını topla",
	"moving": "Kayan geçit!\nBoşluk yukarı aşağı kayıyor, zamanla",
	"zigzag": "Zikzak geçit!\nBoşluk bir üstte bir altta, ritmi yakala",
	"rainband": "Yağmur bulutları!\nBulutların arasındaki kuru boşlukta kal",
	"moths": "Güve sürüsü!\nIşığına doğru uçuyorlar, kaç",
	"icefall": "Buz yağmuru!\nİşaretlerin altından çekil",
	"orbs": "Kor yağmuru!\nPatlayan kor yumaklarını kap",
	"blooms": "Kor çiçekleri!\nYere yakın uç, çiçeğe değ: ısıtır ve seni fırlatır",
	"vortex": "Kül girdabı!\nSeni içine çeker, merkezine değme. Atılırsan etkilenmezsin",
	"geyser": "Su fıskiyeleri!\nYer kabarınca işaretli çizginin üstüne çık",
	"pendulum": "Sallanan gülle!\nEn alçak noktasının altından geç ya da arkasından süzül",
	"mill": "Yel değirmeni!\nKanatların üstünden geç ya da arasından süzül",
	"fog": "Zehirli sis!\nSisin üstünden ya da altından uç, içinde ısın erir",
	"avalanche": "Çığ!\nGürültüyü duyunca parlayan şeride geç",
	"doors": "Taş kapılar!\nRünler dolunca açıklık değişir, açık olana geç",
	"bat": "Kül yarasası!\nÇığlık atınca peşine düşer, son anda yer değiştir",
	"vines": "Sarmaşık perdesi!\nSarkan dalların arasındaki boşluktan geç",
	"tumble": "Kuru ot yumakları!\nSekerek gelir, yakala: tutuşur ve ısıtır",
	"mirror": "Güneş aynası!\nParlayan şeritten çık, ışın boydan boya yakar",
	"gas": "Bataklık gazı!\nYaklaşınca kabarır ve patlar, hizasından uzak geç",
	"crystal": "Buz kristali!\nParlayınca buz dalgası yayar, çemberin dışından geç",
	"saw": "Döner bıçak!\nRayda inip çıkar, bıçağın olmadığı yerden geç",
	"magma": "Cüruf topları!\nÇatlak kızarınca top fırlar, yayın tepesinden uzak dur",
}
var seg_last := ""
var seg_spawn := 0.0
var seg_ring_i := 0
var seg_gap_y := 600.0
var seg_seen := 0
var seg_good := 0
## Bölüm derecesi: bölüm boyunca alınan darbe; bitişte MÜKEMMEL/HARİKA/İYİ yazısı
var seg_hits := 0
var grade_box: VBoxContainer
var grade_label: Label
var grade_sub: Label
var _grade_tw: Tween
## 0 İYİ, 1 HARİKA, 2 MÜKEMMEL, 3 KUSURSUZ (mükemmel + bölümde seri en az GRADE_COMBO),
## 4 EFSANEVİ (bölümde art arda 3. mükemmel-ya-da-üstü bölüm)
const GRADE_KOR := [0, 8, 15, 22, 35]
const GRADE_COMBO := 5          # Rewards.TIERS'te "Ateş fırtınası" kademesi: ekranda x2 çarpanı
const GRADE_STREAK_LEGEND := 3
const GRADE_SFX := ["chime", "shard", "star", "star", "star"]
const GRADE_PITCH := [0.9, 1.0, 1.0, 1.19, 1.5]
const GRADE_SIZE := [52, 62, 72, 76, 80]
## Bölüm sonu beceri ödülleri (yalnız kazanılınca, bir kez)
const SKILL_NOHIT_KOR := 20
const SKILL_STREAK_KOR := 15
var seg_combo := 0        # bu bölümde ulaşılan en yüksek seri
var grade_streak := 0     # art arda MÜKEMMEL+ bölüm sayısı
var level_legend := 0     # bu bölümdeki (seviye) EFSANEVİ sayısı
var level_skill_done := false
## Bölüm biterken önünde geçilmemiş engel/kaya/halka kaldıysa derece onlar geçilince verilir (en çok bu kadar sn)
const GRADE_WAIT_MAX := 3.5
var grade_wait := -1.0
const GRADE_COLS := [Color(1.0, 0.97, 0.92), Color(1.0, 0.62, 0.25), Color(1.0, 0.85, 0.3), Color(0.55, 0.93, 1.0), Color(1.0, 0.45, 0.92)]
var seg_chain := 0
var gate_iframe := 0.0
var dive_cd := 0.0
var dive_t := 0.0
var dive_told := false
var last_save_cd := 0.0
var _banner_tw: Tween
var pace_phase := 0
var pace_t := 0.0
var gold_got := 0
# Ödül hissi (rewards.gd): seri kademesi etiketi, nadir/efsanevi kor, riskli rota
var rare: Node2D = null
var tier_label: Label = null
var _tier_prev := 0          # bir önceki karedeki seri (kademe geçişini yakalar)
var _tier_tw: Tween = null
var rare_kind := 0           # sıradaki özel korun türü (Rewards.NONE/RARE/LEGEND)
var rare_next_d := 1.0e9     # tur başından bu kadar yol sonra yer aranır
var rare_wait := 0.0         # riskli yer beklenen süre; dolarsa yüksek tavana konur
## 2.13: bölümde toplanan nadir/efsanevi Kor bölüm bitince verilir (sönersen gider)
var rare_pending := 0
var risky_want := false      # bu bölümde riskli rota kurulacak
var risky_done := false
var ember_timer := 1.0
var ember_chain := 0
var ember_chain_t := 0.0
var rush := 0.0
var thrill_label: Label = null
var thrill := 0           # heyecan serisi: kıl payı geçişler, temiz geçitler, halkalar (en çok 5)
var thrill_t := 0.0       # seri bu süre içinde beslenmezse söner
const THRILL_KEEP := 3.2
const THRILL_SPEED := 0.05  # her basamak +%5 hız
const EDGE_NEAR := 42.0     # kayaya bu kadar yakından temiz geçiş = kıl payı
var orb_timer := 5.0
var _banner_until := 0.0
var _banner_next := ""
var woods: Array[WoodScript] = []
var hazards: Array[HazardScript] = []
var hazard_timer := 4.0
var hazard_layer: Node2D
var sfx: SfxScript
var in_rain := false
var wind_now := Vector2.ZERO
var steam_timer := 0.0
## Test için: `godot -- --autoplay` oyunu kendi kendine oynatır (CI duman testi)
var autoplay := false
## Ekran görüntüsü modu (`-- --shots`): CI'da mağaza görselleri ve düzen kontrolü için
var shots_mode := false
var _shot_t := 0.0
var _shot_i := 0
const SHOT_TIMES := [1.5, 7.0, 16.0, 26.0, 38.0, 52.0]
var _autoplay_runs := 0
var _result_shot := false

var hud: HudScript
var score_label: Label
var temp_label: Label
var center_label: Label
var hint_label: Label
var ui_layer: CanvasLayer
var backdrop: BackdropScript
var picker: PickerScript
var banner_label: Label
var vignette: Sprite2D
var top_inset := 0.0
var skin := 0
var unlocked_msg := ""
var progress: ProgressScript = ProgressScript.new()
var menu: MenuScript
var temp_max := TEMP_START
var stats := {}
var wet_taken := false
var memory_dropped := -1
var shard: ShardScript = null
var services: ServicesScript
var notify: NotifyScript   # günlük hatırlatma bildirimi (Android eklentisi yoksa hiçbir şey yapmaz)
var shield_hits := 0
## Acemi koruması: ilk 3 turda yere ilk değişte bir kez seker
var newbie_bounce := 0
var first_run := false
var welcome_line_done := false
## Zemin toleransı: zemine değeli kaç sn oldu (-1 = değmiyor)
var ground_t := -1.0
var ground_iframe := 0.0
var last_hit := ""                 # son hasarın kaynağı (ölüm ekranında sebep)
var last_hit_t := 0.0
var perfect := PerfectTap.new()
var revents := RandomEvents.new()
var companion: CompanionScript
var trial: TrialScript
## Kor kartları (run_cards.gd): bu turda seçilenler ve açık seçim ekranı
var cards := {}
var card_ui: Control = null
var breath_used := false
## Arkadaş hayaleti (friend_code.gd): rekor yolu kaydı ve arkadaşın alevi
var fghost: GhostScript
var ghost_rec := false
var friend_beaten := false
## Dünyadan başla: tur bu dünyanın başından başlar (0 = baştan)
var start_world := 0
var start_m := 0.0
var _pending_world := 0
## Dünya yıldızları: bu turda bulunulan dünya, hasar alındı mı, kazanılan yıldızlar
var cur_world := 0
var world_hit := false
var run_stars: Array = []
var calm := false
var revived := false
var free_revive_left := 0   # "Küllerden doğuş": bu bölümde kalan ücretsiz devam
var ad_revive_used := false
var run_seconds := 0.0      # turun süresi (kısa turlardan sonra ara reklam yok)
var _after_inter := ""      # ara reklamdan sonra: "retry" ya da "menu"
var awaiting_revive := false
var revive_timer := 0.0
var revive_box: VBoxContainer
var revive_bar: ProgressBar
const REVIVE_T := 6.0
var revive_label: Label
var revive_btn_item: Button
var revive_btn_ad: Button
## 1.96 "bir daha dene": sönünce kısa bir an (DEATH_BEAT), sonra sade sönüş ekranı. Ekrana dokunmak aynı
## bölümü hemen yeniden başlatır (hazır ekranı, dünya kartı, açılış yazıları yok). Devam teklifi geri
## sayım ekranı değil, ikincil düğme
const QUICK_RETRY := true
const DEATH_BEAT := 0.6
const RETRY_INTRO := 0.9      # yeniden denemede alevin süzüldüğü kısa nefes (tehlike bu sürede gelmez)
var quick_retry := false      # _retry kurdu: sıradaki _start aynı bölümün/modun yeniden denemesi
var lvl_retry := false        # bu tur aynı bölümün yeniden denemesi (görülmüş yazılar tekrar çıkmaz)
var lvl_seen := {}            # bu bölümde gösterilmiş yazılar (yeniden denemede tekrarlanmaz)
var lvl_prev_assist := 0      # önceki denemenin yardım eli seviyesi (artınca tek satır söylenir)
var qd_shown := false         # sade sönüş ekranı (devam teklifiyle) gösterildi
var qd_tap: Label             # "Dokun, hemen tekrar dene"
## Yeniden denemede de her seferinde söylenen oyun anı yazıları
const LVL_ALWAYS := ["Yarı yol! Kıvılcım kaydedildi", "Yarı yoldan devam! Bu şans bir kez"]
var paused := false
var pause_btn: Button
## Güneş Patlaması: yakıt toplandıkça dolar, dokununca yakındaki tehlikeleri siler
const SUN_CHARGE_NEED := 10.0
const SUN_BLAST_R := 420.0
var sun_btn: Control
var boost_btn: Control
var sun_charge := 0.0
var sun_hint_done := false
var pause_box: ColorRect
var tut_seen := {}
var powerups: Array[PowerupScript] = []
var powerup_timer := 25.0
var pw_time := {"shield": 0.0, "magnet": 0.0, "slow": 0.0}
var resin_timer := 0.0
## 1.88 yeni yakıtlar (wood.gd OIL/STRAW/FLINT). Dünya sırasıyla açılır: 2. dünya yağ testisi,
## 3. dünya saman dizisi, 4. dünya çakmaktaşı (serbest uçuşta biyom sırası = her 300 m).
const NEW_FUEL_WORLD := {WoodScript.Fuel.OIL: 1, WoodScript.Fuel.STRAW: 2, WoodScript.Fuel.FLINT: 3}
const NEW_FUEL_CHANCE := {WoodScript.Fuel.OIL: 0.05, WoodScript.Fuel.STRAW: 0.035, WoodScript.Fuel.FLINT: 0.035}
const NEW_FUEL_INTRO := 3.0       # henüz hiç görülmemiş yakıt tanınsın diye ilk kez 3 kat sık gelir
const NEW_FUEL_HINT := {
	WoodScript.Fuel.OIL: ["seen_oil", "Yağ testisi! Al: 5 saniye yakıtlar %50 fazla ısıtır"],
	WoodScript.Fuel.STRAW: ["seen_straw", "Saman dizisi! Hepsini sırayla topla, bonus ısı"],
	WoodScript.Fuel.FLINT: ["seen_flint", "Çakmaktaşı! İki kez vur: önce çatlar, sonra alev alır"],
}
const OIL_BOOST_T := 5.0          # yağ etkisi süresi
const OIL_BOOST := 1.5            # yağ etkisinde yakıt ısısı çarpanı
const STRAW_N := 5                # saman dizisindeki demet sayısı
const STRAW_BONUS_HEAT := 15.0    # dizinin hepsi sırayla alınırsa
const STRAW_BONUS_SCORE := 40
const FLINT_SPARK_HEAT := 6.0     # çakmaktaşı ilk vuruş (çatlama)
var oil_t := 0.0
var straw_seq := 0                # verilen son dizi numarası
var straw_id := -1                # şu an toplanan dizi
var straw_got := 0                # o dizide alınan demet sayısı (dizi tamamlanınca -1)
var straw_set := {}               # 2.13: alınan demet sıraları (aynı karede birkaç demet alınabilir)
var _straw_building := false
## Alev seli: 10'luk seride 5 saniye soğumazsın, puan iki kat, yakıt sana çekilir
var fever_t := 0.0
## Tur görevi: her turun başında küçük bir hedef, tamamlanınca Kor
const RUN_GOAL_KOR := 25
const RUN_GOALS := [
	{"stat": "fuel", "name": "yakıt", "t": [8, 12, 16]},
	{"stat": "coal", "name": "kömür", "t": [1, 2]},
	{"stat": "near", "name": "kıl payı", "t": [2, 3]},
	{"stat": "combo", "name": "seri", "t": [5, 7, 9]},
	{"stat": "lit", "name": "fener yak", "t": [4, 6, 8]},
	{"stat": "meters", "name": "m", "t": []},
]
var run_goal := {}
var _goal_last := -1
var _goal_show := 0.0
var run_goal_done := false
const FEVER_COMBO := 10
## İlk tur: oyuncu ilk 30 saniyede bir "vay" anı yaşasın
const FIRST_FEVER_COMBO := 5
const WELCOME_LINE_M := 16.0
const WELCOME_KOR := 40
const FIRST_CLEAR_EXTRA_T := 1.4   # ilk bölüm zaferinde şerit bu kadar uzun kalır
const FEVER_TIME := 5.0
var heart_timer := 0.0
var danger := 0.0
var red_vignette: Sprite2D
var power_label: Label
var tut_hint: Node2D
var crashlog: CrashlogScript
var tut_time := 0.0

const SAVE_PATH := "user://kul_save.cfg"


func _ready() -> void:
	randomize()
	crashlog = CrashlogScript.new()
	add_child(crashlog)
	crashlog.status_fn = _crash_status
	autoplay = OS.get_cmdline_user_args().has("--autoplay") or OS.get_cmdline_user_args().has("--shots")
	shots_mode = OS.get_cmdline_user_args().has("--shots")
	finale_test = OS.get_cmdline_user_args().has("--finale-test")
	force_first_run = OS.get_cmdline_user_args().has("--first-run")
	progress.load_data()
	# İlk açılış: oyuncu başına bir kez (kayda hemen yazılır, kapatılsa da tekrar gitmez)
	if Analytics.once(progress, Analytics.FIRST_OPEN) and not autoplay:
		progress.save()
	LangScript.apply(progress.lang)
	best = progress.best
	skin = progress.skin
	view = get_viewport_rect().size
	get_viewport().size_changed.connect(_on_resize)

	backdrop = BackdropScript.new()
	add_child(backdrop)
	backdrop.theme_changed.connect(_on_theme_changed)

	world = Node2D.new()
	add_child(world)
	if OS.get_cmdline_user_args().has("--xmas"):
		ProgressScript.force_xmas = true

	hazard_layer = Node2D.new()
	world.add_child(hazard_layer)

	lane_guide = LaneGuide.new()
	lane_guide.hide()
	world.add_child(lane_guide)
	ghosts = AfterimageScript.new()
	world.add_child(ghosts)
	fire = FireScript.new()
	aura = FireAura.new()
	fire.add_child(aura)
	world.add_child(fire)
	companion = CompanionScript.new()
	world.add_child(companion)
	embers = EmbersScript.new()
	world.add_child(embers)
	rare = RareKorScript.new()
	world.add_child(rare)
	segments = SegmentsScript.new()
	world.add_child(segments)
	ground_glow = GroundGlowScript.new()
	world.add_child(ground_glow)
	world.move_child(ground_glow, 0)  # arka planın önünde, her şeyin arkasında
	trial = TrialScript.new()
	world.add_child(trial)
	boss_fx = BossFx.new()
	world.add_child(boss_fx)
	fg = Foreground.new()
	world.add_child(fg)
	world.move_child(trial, 0)  # alevin arkasında
	companion.kind = progress.companion if CompanionScript.is_unlocked(progress, progress.companion) else 0
	fire.set_skin(skin)

	sfx = SfxScript.new()
	add_child(sfx)

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	# Kenarları karartan gölge: göz ateşe odaklansın
	vignette = Sprite2D.new()
	var vg := Gradient.new()
	vg.set_color(0, Color(0, 0, 0, 0.0))
	vg.set_color(1, Color(0, 0, 0, 0.75))
	vg.add_point(0.55, Color(0, 0, 0, 0.0))
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.05, 0.5)
	vt.width = 256
	vt.height = 256
	vignette.texture = vt
	ui_layer.add_child(vignette)
	juice = Juice.new()
	ui_layer.add_child(juice)
	# Biyom olayı renk katmanı (kum, sis…)
	event_overlay = ColorRect.new()
	event_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_overlay.color = Color(0, 0, 0, 0)
	ui_layer.add_child(event_overlay)
	biome_rules = BiomeRulesScript.new()
	add_child(biome_rules)
	biome_rules.setup(ui_layer, event_overlay.get_index())
	# Düşük sıcaklık uyarısı: kırmızı kenar
	red_vignette = Sprite2D.new()
	red_vignette.texture = vt
	red_vignette.modulate = Color(1.0, 0.1, 0.05, 0.0)
	ui_layer.add_child(red_vignette)
	hud = HudScript.new()
	ui_layer.add_child(hud)
	temp_label = _make_label(26, HORIZONTAL_ALIGNMENT_RIGHT)
	temp_label.position = Vector2(0, 66)
	score_label = _make_label(64, HORIZONTAL_ALIGNMENT_CENTER)
	score_label.position = Vector2(0, 90)
	score_label.add_theme_font_override("font", FontBold)
	score_label.add_theme_color_override("font_shadow_color", Color(0.35, 0.08, 0.0, 0.55))
	score_label.add_theme_constant_override("shadow_offset_x", 0)
	score_label.add_theme_constant_override("shadow_offset_y", 5)
	score_label.add_theme_constant_override("outline_size", 10)
	center_label = _make_label(64, HORIZONTAL_ALIGNMENT_CENTER)
	center_label.add_theme_font_override("font", FontBold)
	title_logo = TitleScript.new()
	title_logo.sub = tr("SON KIVILCIM")
	ui_layer.add_child(title_logo)
	world_card = WorldCardScript.new()
	ui_layer.add_child(world_card)
	world_card.hide()
	journey = JourneyScript.new()
	journey.title = tr("Güneş Ocağı'na yolculuk")
	ui_layer.add_child(journey)
	hint_label = _make_label(28, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.modulate = Color(1, 1, 1, 0.78)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Renkli arka planlarda da okunsun: koyu ince kontur
	hint_label.add_theme_constant_override("outline_size", 8)
	hint_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.06, 0.85))
	banner_label = _make_label(32, HORIZONTAL_ALIGNMENT_CENTER)
	banner_label.add_theme_font_override("font", FontBold)
	banner_label.modulate.a = 0.0
	banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # uzun duyurular ekrandan taşmasın
	power_label = _make_label(22, HORIZONTAL_ALIGNMENT_CENTER)
	power_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	obj_label = _make_label(24, HORIZONTAL_ALIGNMENT_CENTER)
	obj_label.add_theme_font_override("font", FontBold)
	obj_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	obj_label.add_theme_constant_override("outline_size", 7)
	obj_label.hide()
	goals_hud = GoalRowsScript.new()
	goals_hud.hide()
	ui_layer.add_child(goals_hud)
	thrill_label = _make_label(30, HORIZONTAL_ALIGNMENT_CENTER)
	thrill_label.add_theme_font_override("font", FontBold)
	thrill_label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.28))
	combo_label = _make_label(30, HORIZONTAL_ALIGNMENT_LEFT)
	combo_label.add_theme_font_override("font", FontBold)
	combo_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
	tier_label = _make_label(24, HORIZONTAL_ALIGNMENT_LEFT)
	tier_label.add_theme_font_override("font", FontBold)
	chase = ChaseScript.new()
	world.add_child(chase)
	chase.z_index = 5
	gust = GustScript.new()
	ui_layer.add_child(gust)
	trail = TrailScript.new()
	world.add_child(trail)
	world.move_child(trail, 0)  # alevin ve yakıtların arkasında, arka planın önünde
	trail.kind = progress.trail
	ghost = GhostScript.new()
	world.add_child(ghost)
	world.move_child(ghost, 0)  # alevin ve yakıtların arkasında, arka planın önünde
	ghost.load_best()
	ghost.hide()
	fghost = GhostScript.new()
	fghost.label = "Arkadaşın"
	fghost.tint = Color(1.0, 0.62, 0.35)
	world.add_child(fghost)
	world.move_child(fghost, 1)
	fghost.best = FriendCode.load_friend()
	fghost.hide()
	flag = RecordFlagScript.new()
	world.add_child(flag)
	world.move_child(flag, 0)  # alevin ve yakıtların arkasında, arka planın önünde
	flag.hide()
	tut_hint = load("res://scripts/tuthint.gd").new()
	ui_layer.add_child(tut_hint)
	tut_hint.hide()
	picker = PickerScript.new()
	ui_layer.add_child(picker)
	picker.owned = progress.skins_owned
	picker.selected = skin
	menu = MenuScript.new()
	ui_layer.add_child(menu)
	menu.progress = progress
	menu.sfx = sfx
	menu.ghost = ghost
	menu.friend_changed.connect(_on_friend_changed)
	menu.changed.connect(_refresh_ready_text)
	menu.changed.connect(menu.update_dots)
	menu.rate_pressed.connect(_open_store_page)
	menu.endless_pressed.connect(_start_endless)
	menu.daily_pressed.connect(_start_daily)
	menu.world_pressed.connect(_on_world_pressed)
	menu.play_pressed.connect(_on_play_pressed)
	# Her açılışta kısa açılış ekranı (dokununca geçilir)
	if not autoplay and not OS.get_cmdline_user_args().has("--no-intro"):
		_play_splash()
	menu.level_pressed.connect(_start_level)
	menu.free_pressed.connect(_on_free_pressed)
	menu.companion_changed.connect(func(i: int) -> void: companion.kind = i)
	menu.skin_pressed.connect(_pick_skin)
	menu.changed.connect(_apply_settings)
	services = ServicesScript.new()
	add_child(services)
	menu.services = services
	menu.crashlog = crashlog
	services.ad_finished.connect(_on_ad_finished)
	services.analytics_consent.connect(crashlog.set_analytics_consent)
	services.purchase_finished.connect(_on_purchase_finished)
	notify = NotifyScript.new()
	notify.progress = progress
	add_child(notify)
	menu.notify = notify
	notify.state_changed.connect(func() -> void:
		if menu.is_open() and menu._open == "settings":
			menu._rebuild())
	_build_revive_box()
	_build_pause()
	_build_menu_btn()
	_build_retry_btn()
	_build_result_panel()
	_apply_settings()

	_on_resize()
	if autoplay:
		# Duman testi: menüleri aç, bir yükseltme al, kapat
		progress.kor += 500
		menu.open_panel("upgrades")
		menu._buy("decay")
		menu.open_panel("tasks")
		progress.buy_power("shield")
		progress.toggle_equip("shield")
		menu.open_panel("shop")
		progress.kor += 200
		menu._use_trail(1)
		trail.kind = progress.trail
		print("AUTOPLAY trail=", progress.trail)
		menu.open_panel("pass")
		menu.open_panel("streak")
		if not shots_mode:
			menu._claim_streak()
			print("AUTOPLAY streak day=", progress.streak_day)
			menu.close()
		print("AUTOPLAY menus ok, decay level=", progress.level("decay"))
		LangScript.apply("tr")
		print("AUTOPLAY lang tr: ", TranslationServer.get_locale(), " ", tr("Mağaza"))
		if tr("Mağaza") != "Mağaza":
			push_error("Türkçe dil çalışmıyor")
		LangScript.apply("en")
		print("AUTOPLAY lang en: ", TranslationServer.get_locale(), " ", tr("Mağaza"))
		if tr("Mağaza") != "Shop":
			push_error("İngilizce dil çalışmıyor")
		LangScript.apply(progress.lang)
	_enter_ready()
	# Daha önce oynamış oyuncu: onay formu açılışta gelebilir (yeni oyuncu önce oyunu görür)
	_consent_gate()
	# Günün ilk açılışı: ateş serisi ödülü kendiliğinden gösterilir. Yeni oyuncuya ilk açılışta
	# hemen pencere açılmaz (önce oyunu görsün); başlık belirdikten sonra yumuşakça gelir.
	if not autoplay and progress.feature_open("streak") and progress.streak_pending() > 0 and int(progress.life["runs"]) >= 1:
		get_tree().create_timer(1.8).timeout.connect(func() -> void:
			if state == State.READY and not menu.is_open() and not launching and progress.feature_open("streak"):
				menu.open_panel("streak"))


func _make_label(font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.78))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.03))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(l)
	return l


func _on_resize() -> void:
	view = get_viewport_rect().size
	ground_y = view.y - 110.0
	fire_home_x = view.x * 0.42
	# Çentik / durum çubuğu için güvenli alan
	top_inset = 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var scr := DisplayServer.screen_get_size()
		if scr.y > 0:
			top_inset = float(safe.position.y) * view.y / float(scr.y)
	hud.top_inset = top_inset
	backdrop.view = view
	gust.view = view
	backdrop.ground_y = ground_y
	fg.view = view
	fg.ground_y = ground_y
	boss_fx.view = view
	boss_fx.ground_y = ground_y
	vignette.position = view * 0.5
	juice.view = view
	vignette.scale = Vector2(view.x / 256.0 * 1.5, view.y / 256.0 * 1.2)
	red_vignette.position = view * 0.5
	red_vignette.scale = Vector2(view.x / 256.0 * 1.25, view.y / 256.0 * 1.0)
	# Skorun altında ortalı: uzun metinler skorla çakışmasın
	power_label.position = Vector2(40, 168.0 + top_inset)
	power_label.size.x = view.x - 80.0
	combo_label.position = Vector2(124, 118.0 + top_inset)
	thrill_label.position = Vector2(40, 200.0 + top_inset)
	thrill_label.size.x = view.x - 80.0
	thrill_label.pivot_offset = Vector2(thrill_label.size.x * 0.5, 20.0)
	obj_label.size.x = view.x - 80.0
	obj_label.position = Vector2(40, 192.0 + top_inset)   # seri/derece yazılarının (sol üst) altında
	goals_hud.position = Vector2(60, 292.0 + top_inset)   # hedef satırı ve güç/heyecan yazılarının altında
	goals_hud.size = Vector2(view.x - 120.0, 120.0)
	_place_obj_line()
	combo_label.size.x = 300.0
	tier_label.position = Vector2(124, 156.0 + top_inset)
	tier_label.size.x = 360.0
	for l: Label in [temp_label, score_label, center_label, hint_label, banner_label]:
		l.size.x = view.x - 80.0
		l.position.x = 40.0
	temp_label.position.y = 66.0 + top_inset
	score_label.position.y = 92.0 + top_inset
	center_label.position.y = view.y * 0.2
	hint_label.position.y = view.y * 0.2 + 150.0
	if world_card != null:
		world_card.position = Vector2.ZERO
		world_card.size = view
	if journey != null:
		journey.position = Vector2(0, view.y - 420.0)
		journey.size = Vector2(view.x, 60)
	if title_logo != null:
		title_logo.position = Vector2(0, view.y * 0.2 - 90.0)
		title_logo.size = Vector2(view.x, 230)
		# 2.05: menüde ay ne başlığa ne üstteki dil / Günlük sandık düğmelerine değsin: iki düğmenin
		# arasında, ortada (r ~30); kısa ekranda başlık harflerinin üstünde kalacak kadar yukarı çekilir
		var letters_top := title_logo.position.y + 20.0
		backdrop.menu_moon_at = Vector2(view.x * 0.5, minf(120.0 + top_inset, letters_top - 40.0))
	banner_label.position.y = view.y * 0.3
	picker.position = Vector2(0, view.y - 470.0)
	if menu:
		menu.layout(view, top_inset)
	if pause_btn:
		_place_pause()
		pause_box.size = view
	# Tekrar öne çıkar: büyük ve dolu; Menü küçük ve ikincil
	if QUICK_RETRY:
		# Sade sönüş ekranı: üstte kısa özet, ortada büyük "Tekrar", altında devam teklifi, en altta küçük Menü
		if retry_btn != null:
			retry_btn.size = retry_btn.custom_minimum_size
			retry_btn.position = Vector2((view.x - retry_btn.size.x) * 0.5, view.y * 0.6)
		if qd_tap != null:
			qd_tap.size = Vector2(view.x, 36)
			qd_tap.position = Vector2(0, view.y * 0.6 + retry_btn.size.y + 10.0)
		if menu_btn != null:
			menu_btn.size = menu_btn.custom_minimum_size
			menu_btn.position = Vector2((view.x - menu_btn.size.x) * 0.5, view.y - 150.0)
		if result_panel != null:
			var pw := minf(view.x - 60.0, 640.0)
			result_panel.size = Vector2(pw, 0)
			result_panel.position = Vector2((view.x - pw) * 0.5, view.y * 0.14 + top_inset)
		if revive_box:
			revive_box.size = Vector2(460, 0)
			revive_box.position = Vector2((view.x - 460.0) * 0.5, view.y * 0.6 + 180.0)
	else:
		if menu_btn != null:
			menu_btn.position = Vector2(view.x * 0.5 - 260.0, view.y - 194.0)
		if retry_btn != null:
			retry_btn.position = Vector2(view.x * 0.5 - 40.0, view.y - 202.0)
		if result_panel != null:
			var pw := minf(view.x - 60.0, 640.0)
			result_panel.size = Vector2(pw, 0)
			result_panel.position = Vector2((view.x - pw) * 0.5, view.y * 0.1 + top_inset)
		if revive_box:
			revive_box.size = Vector2(520, 0)
			revive_box.position = Vector2((view.x - 520.0) * 0.5, view.y * 0.56)
	picker.size = Vector2(view.x, 170.0)


func _crash_status() -> String:
	return "%s %dm %d° %s odun=%d engel=%d güç=%d fps=%d" % [["hazır", "oyun", "söndü", "final"][state], int(meters), int(temp), backdrop.current_name(), woods.size(), hazards.size(), powerups.size(), Engine.get_frames_per_second()]


func _on_theme_changed(theme_name: String) -> void:
	crashlog.note("biyom " + theme_name)
	sfx.set_biome(backdrop.theme_index)
	biome_rules.set_theme(str(backdrop.current()["name"]))
	if state == State.PLAYING:
		sfx.play("world", -4.0, 0.0)
		Analytics.event(Analytics.WORLD_ENTER, {"world": str(backdrop.current()["name"]), "meters": int(meters)})
	if autoplay:
		print("AUTOPLAY theme: ", theme_name)
	if state != State.PLAYING:
		return
	if backdrop.theme_index > cur_world and not endless:
		_world_passed(cur_world)
		cur_world = backdrop.theme_index
	if backdrop.theme_index != backdrop.FINAL_THEME and not finale_test and meters - start_m > 50.0:
		_offer_cards.call_deferred()
	bev_at = floorf(meters / backdrop.THEME_LENGTH) * backdrop.THEME_LENGTH + randf_range(90.0, 200.0)
	# Dünya geçiş anı: büyük ad, "Dünya 3/7", kural. Yeni dünya sakin tempoyla başlar.
	var ti: int = backdrop.theme_index
	var rule := tr(biome_rules.rule_text()) if biome_rules.rule_text() != "" else ""
	if ti == backdrop.FINAL_THEME:
		rule = tr("Güneş Ocağı çok yakın. Dayan!")
	# Bu dünyaya ilk varış: hikâyenin bir parçası kartta okunur (+Kor)
	var story := ""
	if progress.unlock_page(ti):
		story = tr(ProgressScript.JOURNAL[ti])
		# Dünya kartı ekrandayken yazı üst üste binmesin: kart kapanınca göster
		get_tree().create_timer(4.2, false).timeout.connect(_journal_popup)
	_world_card_args = [tr(theme_name).to_upper(), tr("Dünya %d/%d") % [ti + 1, 7], rule, WORLD_COLS[clampi(ti, 0, 6)], story]
	# Kart seçimi açılacaksa dünya kartı seçimden sonra gelir; üst üste binmesin
	if card_ui == null and not (backdrop.theme_index != backdrop.FINAL_THEME and not finale_test and meters - start_m > 50.0):
		_flush_world_card()
	if seg_kind != "":
		_end_segment()
	pace_phase = 0
	pace_t = 0.0
	segments.tint = WORLD_COLS[clampi(ti, 0, 6)].lerp(Color(0.32, 0.28, 0.3), 0.72)


# ---------------------------------------------------------------- durumlar

func _enter_ready() -> void:
	lane_mode = false
	if lane_guide != null:
		lane_guide.hide()
	level_mode = false
	level_type = ""
	_place_obj_line()
	fire.shield_t = 0.0
	fire.magnet_t = 0.0
	level_adv_t = 0.0
	_clear_finish_gate()
	_close_level_end()
	state = State.READY
	endless = false
	boss_t = 0.0
	if buddy != null:
		buddy.hide()
	if menu_btn != null:
		menu_btn.hide()
		retry_btn.hide()
		qd_tap.hide()
	if result_panel != null:
		result_panel.hide()
		score_label.show()
		banner_label.show()
	if ghost != null:
		ghost.hide()
	if fghost != null:
		fghost.hide()
	if trail != null:
		trail.reset()
		trail.kind = progress.trail
	if sfx != null:
		sfx.set_biome(0)
	Engine.time_scale = 1.0
	if daily_run:
		randomize()
	daily_run = false
	awaiting_revive = false
	qd_shown = false
	revive_box.hide()
	if flag != null:
		flag.hide()
	for c in campfires:
		c.queue_free()
	campfires.clear()
	for b in beacons:
		b.queue_free()
	beacons.clear()
	beacon_timer = 8.0
	light_chain = 0
	if chase != null:
		chase.edge_x = -200.0
		chase_t = 0.0
		chase_warn = 0.0
	_end_biome_event()
	if gust != null:
		gust.strength = 0.0
	for w in woods:
		w.queue_free()
	woods.clear()
	for h in hazards:
		h.queue_free()
	hazards.clear()
	_clear_fields()
	hazard_timer = 4.0
	in_rain = false
	wind_now = Vector2.ZERO
	temp_max = progress.max_temp()
	temp = temp_max * START_TEMP_RATIO
	hud.max_temp = temp_max
	stats = {"meters": 0, "rain_m": 0.0, "nowet_score": 0, "fuel": 0, "coal": 0, "powers": 0, "cold_dodged": 0, "score": 0, "combo": 0, "camps": 0, "near": 0, "lit": 0, "record": false, "finale": false}
	seg_hits = 0
	seg_combo = 0
	grade_streak = 0
	grade_wait = -1.0
	# Önceki turdan sıraya girmiş yazı yeni turda çıkmasın
	_banner_next = ""
	# Yağ (ve alev seli) parıltısı ana ekrana taşınmasın
	oil_t = 0.0
	fire.modulate = Color.WHITE
	if grade_box != null and is_instance_valid(grade_box):
		if _grade_tw != null and _grade_tw.is_valid():
			_grade_tw.kill()
		grade_box.hide()
	wet_taken = false
	memory_dropped = -1
	if shard:
		shard.queue_free()
		shard = null
	backdrop.reset()
	# Sıradaki bölümün dünyası menüdeyken görünmez çizilir: bölüm başlarken takılma olmasın
	backdrop.prewarm(Levels.world_of(progress.level_next()) if progress.level_next() >= 0 else 0)
	picker.owned = progress.skins_owned
	picker.hide()  # alev seçimi artık Koleksiyon panelinde
	menu.show_buttons(true, _first_runs_simple())
	meters = 0.0
	bonus = 0
	power_pts = 0.0
	boost_t = 0.0
	_end_blaze(false)
	combo = 0
	combo_timer = 0.0
	gust_timer = 8.0
	gust_time = 0.0
	gust.strength = 0.0
	best_combo = 0
	speed = SPEED_START
	spawn_timer = 0.8
	vel = Vector2.ZERO
	pressing = false
	geyser_lock_t = 0.0
	geyser_rise = 0.0
	fire.position = Vector2(fire_home_x, view.y * 0.5)
	fire.reset()
	center_label.text = ""
	center_label.hide()
	title_logo.modulate.a = 1.0
	title_logo.show()
	# Yolculuk çubuğu: bitirilen bölümler (her dünya 5 bölüm)
	var lv_done := 0
	for m in progress.level_stars:
		if int(m) > 0:
			lv_done += 1
	journey.best_m = int(float(lv_done) / float(Levels.COUNT) * FINAL_M)
	journey.done = progress.finale_done
	journey.modulate.a = 1.0
	journey.visible = int(progress.life["runs"]) > 0
	title_logo.play_in()
	hint_label.modulate.a = 0.78
	_refresh_ready_text()
	hint_label.show()
	launching = false
	run_intro_t = 0.0
	companion.reset_run()
	embers.clear()
	segments.clear()
	seg_kind = ""
	rush = 0.0
	thrill = 0
	thrill_t = 0.0
	comp_talk_t = 2.5
	score_label.text = ""


## İlk birkaç tur: ana ekran sade, tek yol macera
func _first_runs_simple() -> bool:
	return int(progress.life["runs"]) < FIRST_RUNS_SIMPLE


func _refresh_ready_text() -> void:
	if state != State.READY:
		return
	# Sade ana ekran: Kor, ateş seviyesi, rekor ve unvan; ayrıntılar panellerde
	var top_line := tr("Kor: %d") % progress.kor + "  ·  " + tr("Ateş seviyesi %d") % progress.fire_level()
	_update_heart_row()
	if progress.best_m > 0:
		top_line += "\n" + tr("En iyi: %d m") % progress.best_m + "  ·  " + progress.rank_name()
	# Hikâye: Uzun Gece sürüyor, hedef Güneş Ocağı. Final görüldüyse sır açık, gece yine gelebilir
	var slogan := tr("Ayaz güneşi parçaladı. Parçaları topla, sakın sönme!")
	if progress.finale_done:
		slogan = tr("Güneşi yaktın. Ama Uzun Gece yine gelebilir...")
	elif progress.level_stars.size() > 0 and int(progress.level_stars[0]) > 0:
		var nx := progress.level_next()
		slogan = tr("Uzun Gece sürüyor. Sıradaki: Bölüm %s, %s") % [Levels.title(nx), tr(str(BackdropScript.THEMES[Levels.world_of(nx)]["name"]))]
	# Etkinlik satırı yeni oyuncunun ilk hedefini örtmesin: ilk turlarda gösterilmez
	if ProgressScript.xmas_on() and not _first_runs_simple():
		slogan = tr("Yılbaşı etkinliği: hediyeleri topla!") + "  %d/%d" % [mini(progress.xmas_gifts, ProgressScript.XMAS_GIFTS), ProgressScript.XMAS_GIFTS]
	if _first_runs_simple():
		# İlk açılışlar: sadece slogan ve iki kontrol; başlatmak için OYNA düğmesi yeter
		# (kısa metin alevin üstüne binmez). Ayrıntılar birkaç tur sonra gelir
		hint_label.text = slogan + "\n\n" + (tr("Kaydır: şerit değiştir · Sağa kaydır: atıl\nEngellerden kaç, kor tozlarını topla!\n\nBaşlamak için dokun") if LANE_RUN else tr("Dokun: sıçra · Basılı tut: yüksel\nOdun topla, sıcak kal!"))
	else:
		hint_label.text = slogan + "\n\n" + top_line
	fire.level = progress.fire_level()
	# Yükseltme sonrası sıcaklık sınırı değişebilir
	temp_max = progress.max_temp()
	temp = temp_max * START_TEMP_RATIO
	hud.max_temp = temp_max


## Sonsuz gece: Güneş Ocağı bitince açılır
func _start_endless() -> void:
	if state != State.READY or not progress.finale_done:
		return
	menu.close()
	endless = true
	_launch()


func _cold_mult() -> float:
	return (0.85 if skin == 8 else 1.0) * RunCards.mult(cards, "cold")


## Buzkıran: soğuk akım, buz sarkıtı ve buz güllesi hasarı %35/45/55 azalır (taş dünyada taşlar etkilenmez)
func _ice_mult() -> float:
	var v := CompanionScript.val_if(companion.kind, comp_lv, "ice")
	if v <= 0.0:
		return 1.0
	_comp_cue()
	return 1.0 - v / 100.0


func _dash_cost() -> float:
	if CompanionScript.val_if(companion.kind, comp_lv, "dash") > 0.0:
		return 0.0
	return DASH_COST - (2.0 if skin == 3 else 0.0)


## Bölüm (ya da tur) başında ruh yeteneklerini kur
func _comp_reset_level() -> void:
	comp_lv = progress.spirit_level(companion.kind)
	comp_fetch_cd = 4.0
	comp_rescue_used = false
	comp_shield = 1 if CompanionScript.ability(companion.kind) == "shield" else 0
	comp_shield_cd = 0.0
	comp_guide_ref = null
	rescue_at = -99.0


## Yetenek tetiklendi: ruh kısa bir an belirir ve kendi sesini çalar (en çok 3 sn'de bir)
func _comp_cue(force_sound := false) -> void:
	if companion.cue() or force_sound:
		var snd: Array = CompanionScript.SPIRITS[companion.kind]["snd"]
		sfx.play_pitch(str(snd[0]), -7.0, float(snd[1]))


## Her karede: Kıvılcım odun getirir, Kömürcük kurtarır, İlk Alev kalkanı dolar, Fener yolu çizer
func _update_comp(delta: float) -> void:
	if state != State.PLAYING or run_intro_t > 0.0:
		return
	var k := companion.kind
	match CompanionScript.ability(k):
		"fetch":
			comp_fetch_cd -= delta
			if comp_fetch_cd <= 0.0:
				comp_fetch_cd = 1.0   # odun yoksa kısa süre sonra yine bak
				var best_w: Node2D = null
				var best_d := 300.0
				for w in woods:
					if w.has_meta("buddy") or w.position.x < fire.position.x - 20.0 or w.fuel == WoodScript.Fuel.FLINT:
						continue
					var d := w.position.distance_to(fire.position)
					if d < best_d:
						best_d = d
						best_w = w
				if best_w != null:
					best_w.set_meta("buddy", true)   # _collide odunu aleve çeker
					comp_fetch_cd = CompanionScript.power(k, comp_lv)
					_comp_cue()
		"rescue":
			# Kömürcük: Son kıvılcım ile aynı anda gelmez (3 sn arayla), boss anında da çalışır
			if not comp_rescue_used and temp > 0.0 and temp < temp_max * CompanionScript.RESCUE_FRAC \
					and meters - start_m >= 20.0 and run_seconds - rescue_at >= 3.0:
				comp_rescue_used = true
				var heat := CompanionScript.power(k, comp_lv)
				temp = minf(temp_max, temp + heat)
				fire.pulse_ring(Color(1.0, 0.55, 0.2))
				_popup(fire.position + Vector2(-40, -90), "+%d°" % int(heat), Color(1.0, 0.7, 0.4))
				_comp_cue(true)
		"shield":
			if comp_shield == 0 and comp_shield_cd > 0.0:
				comp_shield_cd -= delta
				if comp_shield_cd <= 0.0:
					comp_shield = 1
					_comp_cue()
		"guide":
			_update_fener()


## Fener: yeni gelen geçidin/engelin güvenli hizasına soluk çizgi (engel daha ekrana girmeden)
func _update_fener() -> void:
	if lane_mode:
		return
	var fx := fire.position.x
	var best_x := INF
	var ref: Variant = null
	if segments != null:
		for p: Dictionary in segments.pillars:
			if not p["done"] and not p.has("fener") and float(p["x"]) > fx + 120.0 and float(p["x"]) < best_x:
				best_x = float(p["x"])
				ref = p
	for ob in obstacles:
		if is_instance_valid(ob) and not ob.has_meta("fener") and ob.position.x > fx + 120.0 and ob.position.x < best_x and ob.safe_y(170.0) > 0.0:
			best_x = ob.position.x
			ref = ob
	if ref != null and (comp_guide_ref == null or companion.guide_t <= 0.0):
		if ref is Dictionary:
			(ref as Dictionary)["fener"] = true
		else:
			(ref as Node2D).set_meta("fener", true)
		comp_guide_ref = ref
		companion.guide_t = CompanionScript.power(companion.kind, comp_lv)
		_comp_cue()
	if companion.guide_t > 0.0 and comp_guide_ref != null:
		var tx := -1.0
		var ty := -1.0
		if comp_guide_ref is Dictionary:
			tx = float(comp_guide_ref["x"])
			ty = float(comp_guide_ref["gap_y"])
		elif is_instance_valid(comp_guide_ref):
			tx = (comp_guide_ref as Node2D).position.x
			ty = comp_guide_ref.safe_y(170.0)
		if tx < fx + 20.0 or ty < 0.0:
			companion.guide_t = 0.0
		else:
			companion.show_guide(fire.position + Vector2(40.0, 0.0), Vector2(tx, ty), 0.0)


## Patron anı: dünyanın sonuna yaklaşınca 16 saniyelik sınav; dayanırsan bonus
func _update_boss(delta: float) -> void:
	if state != State.PLAYING or finale_test:
		return
	_boss_attacks(delta)
	if boss_t > 0.0:
		if boss_fx.max_hp > 0 and boss_fx.hp != boss_hp_seen:
			boss_hp_seen = boss_fx.hp
			_popup(boss_fx.boss_pos() + Vector2(-160, 40), tr("Işık isabet etti!"), Color(1.0, 0.9, 0.5))
			juice.flash(Color(1.0, 0.85, 0.4), 0.22, 0.3)
			shake = maxf(shake, 0.35)
			sfx.play("boss_hit", -2.0, 0.0)
			fire.cheer(1.0)
			_vibrate(40)
		if boss_fx.phase != boss_phase_seen:
			# 2. evre: patron öfkelenir, kısa parlama
			boss_phase_seen = boss_fx.phase
			juice.flash(Color(1.0, 0.35, 0.2), 0.25, 0.3)
			shake = maxf(shake, 0.3)
			sfx.play("rumble", -4.0, 0.05)
			_vibrate(40)
		if boss_fx.defeated:
			boss_t = minf(boss_t, 0.0001)
		boss_t -= delta
		# Patron saldırırken olağan engeller durur: sınav patronun kendisi
		hazard_timer = maxf(hazard_timer, 1.5)
		boss_wood_t -= delta
		if boss_wood_t <= 0.0:
			# Adil olsun: sınav boyunca düzenli yakıt gelir
			boss_wood_t = 1.4
			var by := randf_range(240.0, ground_y - 120.0)
			# 2.03: W5-W7 sınavında ısı düşükken odun alevin hizasına yakın gelir (soğuktan sönme azalsın)
			if level_mode and level_w >= LATE_WOOD_WORLD and temp < temp_max * LATE_BOSS_HEAT:
				by = clampf(fire.position.y + randf_range(-160.0, 160.0), 240.0, ground_y - 120.0)
			_add_wood(view.x + 60.0, by, WoodScript.Fuel.DRY)
		if boss_t <= 0.0:
			bonus += 100
			progress.kor += BOSS_KOR
			progress.kor_lifetime += BOSS_KOR
			_popup(fire.position + Vector2(-110, -150), tr("Sınavı geçtin! +100 · +%d Kor") % BOSS_KOR, Color(1.0, 0.85, 0.35))
			_burst(fire.position, Color(1.0, 0.8, 0.3, 1.0), 40, 340.0)
			sfx.play("fever", -4.0, 0.0)
			if boss_fx.active and boss_fx.hits == 0:
				progress.kor += BOSS_CLEAN_KOR
				progress.kor_lifetime += BOSS_CLEAN_KOR
				stats["boss_clean"] = int(stats.get("boss_clean", 0)) + 1
				_popup(fire.position + Vector2(-110, -200), tr("Kusursuz patron! +%d Kor") % BOSS_CLEAN_KOR, Color(1.0, 0.95, 0.6))
			if boss_fx.defeated and boss_fx.max_hp > 0:
				progress.kor += AYAZ_KOR
				progress.kor_lifetime += AYAZ_KOR
				stats["ayaz_down"] = int(stats.get("ayaz_down", 0)) + 1
				_show_banner(tr("Ayaz'ı yendin!") + "\n" + tr("+%d Kor") % AYAZ_KOR)
				_burst(boss_fx.boss_pos(), Color(0.7, 0.9, 1.0, 1.0), 60, 420.0)
			_boss_defeated()
			trial.show_guardian = true
		return
	var w_idx := level_w if level_mode else (int(fmod(meters, FINAL_M - 300.0) / 300.0) if endless else int(meters / 300.0))
	if not endless and w_idx >= 7:
		return
	# Sınav dünya sınırında bitsin: BOSS_LEN sn'de gidilecek yol kadar önce başlar
	var lead := BOSS_LEN * speed / PX_PER_METER + 5.0
	if meters < boss_next - lead:
		return
	if meters >= boss_next and not level_mode:
		boss_next += 300.0
		return
	if chase_t > 0.0 or chase_warn > 0.0 or bev_t > 0.0:
		return
	# Macerada her bölümde tek Bekçi: bitişte ikincisi doğmasın
	boss_next = 1.0e9 if level_mode else boss_next + 300.0
	boss_t = BOSS_LEN
	boss_wood_t = 0.5
	var nm: String = BOSS_NAMES[clampi(w_idx, 0, 6)]
	var bk := w_idx if not endless else (6 if randf() < 0.3 else w_idx)
	_clear_for_boss()
	boss_fx.start(bk, AYAZ_LEN if clampi(bk, 0, 6) == 6 else BOSS_LEN)
	boss_hp_seen = boss_fx.hp
	boss_phase_seen = 1
	trial.show_guardian = false
	shake = maxf(shake, 0.45)
	sfx.play("rumble", -2.0, 0.0)
	if boss_fx.max_hp > 0:
		boss_t = AYAZ_LEN
		_show_banner(tr("Güneş parçalarına dokun, Ayaz'a ışık fırlat!"))
	else:
		# Adı giriş kartı gösterir; yazı yalnızca ne yapılacağını söyler
		_show_banner(tr("Odun topla, Bekçi'ye ateş at!"))
	juice.flash(Color(1.0, 0.3, 0.25), 0.18, 0.4)
	sfx.play("boss", -3.0, 0.0)
	_start_trial(w_idx)
	crashlog.note("patron " + nm)
	Analytics.event(Analytics.BOSS_START, {"boss": bk + 1, "level": level_g + 1 if level_mode else 0})


## 2.09: patron gelince yoldaki engeller (çığ, kapı, sütun...) dağılır: ekranda yalnız patron kalsın
func _clear_for_boss() -> void:
	for ob in obstacles:
		if is_instance_valid(ob):
			_burst(Vector2(clampf(ob.position.x, 60.0, view.x - 60.0), ground_y * 0.5), Color(1.0, 0.85, 0.6, 0.8), 14, 220.0)
			ob.queue_free()
	obstacles.clear()
	var keep: Array = []
	for pl: Dictionary in segments.pillars:
		if float(pl["x"]) < fire.position.x - 60.0:
			keep.append(pl)
	segments.pillars = keep
	segments.queue_redraw()
	_end_segment()


## Patron süresi doldu (ya da Ayaz yenildi): yenilgi animasyonu; ilk kez yenilirse +100 Kor ve hikâye
func _boss_defeated() -> void:
	var k := boss_fx.kind
	if level_mode:
		_start_blaze()
	Analytics.event(Analytics.BOSS_DEFEAT, {"boss": k + 1, "first": not progress.bosses_beaten.has(k)})
	boss_fx.defeat()
	shake = maxf(shake, 0.6)
	juice.flash(Color(1.0, 0.85, 0.55), 0.35, 0.5)
	sfx.play("rumble", 0.0, 0.0)
	sfx.play("flare", -3.0, 0.1)
	_vibrate(60)
	if progress.boss_first_defeat(k):
		progress.kor += BOSS_FIRST_KOR
		progress.kor_lifetime += BOSS_FIRST_KOR
		progress.save()
		_show_banner(tr(boss_fx.story()) + "\n" + tr("İlk zafer! +%d Kor") % BOSS_FIRST_KOR, true)


## Patron yaratığının saldırıları: uyarıdan sonra gelir, çarparsa alev soğur
func _boss_attacks(delta: float) -> void:
	boss_fx.skim_on = KINDLING
	var dmg := boss_fx.update(delta, fire.position, 24.0)
	for sk: Array in boss_fx.skims:
		_kindle(sk[0], bool(sk[1]))
	boss_fx.skims.clear()
	if dmg <= 0.0:
		return
	if pw_time["shield"] > 0.0 or dash_t > 0.0:
		_popup(fire.position + Vector2(-50, -110), tr("Savuşturdun!"), Color(0.8, 0.95, 1.0))
		boss_fx.hits = maxi(0, boss_fx.hits - 1)
		return
	temp -= dmg * _cold_mult()
	world_hit = true
	shake = 0.4
	hud.flash = 1.0
	juice.flash(boss_fx.BOSSES[boss_fx.kind]["col"], 0.28, 0.25)
	_hitstop(0.07)
	_popup(fire.position, "-%d°" % int(dmg), Color(1.0, 0.6, 0.5))
	_burst(fire.position, Color(1.0, 0.6, 0.5, 0.9), 24, 240.0)
	sfx.play("hiss", -2.0)
	_vibrate(70)


## Kıvılcım yoldaşı: belli aralıklarla yakındaki bir odunu alevin yanına getirir
func _update_buddy(delta: float) -> void:
	if buddy == null or not buddy.visible:
		return
	buddy.home = fire.position
	var lv := progress.level("buddy")
	buddy_cd -= delta
	if buddy_cd > 0.0:
		return
	buddy_cd = 6.5 - lv * 0.8
	var radius := 200.0 + lv * 50.0
	var best_w: Node2D = null
	var best_d := radius
	for w in woods:
		if w.has_meta("buddy") or w.position.x < fire.position.x - 20.0:
			continue
		var d := w.position.distance_to(fire.position)
		if d < best_d:
			best_d = d
			best_w = w
	if best_w != null:
		best_w.set_meta("buddy", true)
		buddy.target = best_w


## Dünyalar panelinden: Kor ile ya da reklamla o dünyanın başından başla
func _on_world_pressed(w: int, by_ad: bool) -> void:
	if state != State.READY or not progress.can_start_world(w):
		return
	if by_ad:
		_pending_world = w
		services.show_rewarded_ad("world")
		return
	if not progress.pay_world_start(w):
		return
	_start_from_world(w)


func _start_from_world(w: int) -> void:
	menu.close()
	start_world = w
	_launch()


## Bir yıldız kazanıldı (turda bir kez gösterilir, tur sonunda kaydedilir)
func _earn_star(w: int, k: String) -> void:
	if endless or level_mode:
		return
	var key := "%d%s" % [w, k]
	if run_stars.has(key) or progress.stars.has(key):
		return
	run_stars.append(key)
	var what := {"a": tr("dünyayı geçtin"), "b": tr("10'lu seri"), "c": tr("hasarsız geçtin")}
	_popup(fire.position + Vector2(-110, -160), tr("Yıldız! %s") % what.get(k, ""), Color(1.0, 0.92, 0.45))
	_burst(fire.position, Color(1.0, 0.9, 0.4, 1.0), 30, 300.0)
	sfx.play("star", -2.0, 0.0)


func _world_passed(w: int) -> void:
	_earn_star(w, "a")
	if not world_hit:
		_earn_star(w, "c")
	world_hit = false


func _finalize_stars() -> PackedStringArray:
	var lines := progress.award_stars(run_stars)
	run_stars = []
	return lines


## Günün turu: tarihten gelen tohumla herkes aynı geceyi oynar
func _start_daily() -> void:
	if state != State.READY or menu.is_open():
		return
	daily_run = true
	seed(hash("kul-" + ProgressScript.today()))
	_launch()


## Ana ekrandaki büyük OYNA düğmesi: ekrana dokunmakla aynı
func _on_play_pressed() -> void:
	if state != State.READY or menu.is_open():
		return
	# OYNA: maceranın sıradaki bölümü
	_start_level(progress.level_next())


func _on_free_pressed() -> void:
	if state != State.READY:
		return
	daily_run = false
	_launch()


## OYNA: başlık ve düğmeler kaybolur, alev parlar, sonra tur yumuşakça başlar
func _launch() -> void:
	if launching or state != State.READY:
		return
	if autoplay:
		_start()
		_tap()
		return
	launching = true
	menu.show_buttons(false)
	menu.close()
	sfx.play("flare", -4.0, 0.0)
	_vibrate(20)
	companion.say(tr("Hadi, uçalım!"), true)
	companion.react(4, 0.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(title_logo, "modulate:a", 0.0, 0.35)
	tw.tween_property(journey, "modulate:a", 0.0, 0.3)
	tw.tween_property(hint_label, "modulate:a", 0.0, 0.3)
	tw.tween_property(fire, "scale", Vector2.ONE * READY_FIRE_SCALE * 1.3, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fire.pulse_ring(Color(1.0, 0.85, 0.5))
	_burst(fire.position, Color(1.0, 0.8, 0.4, 1.0), 26, 260.0)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if state != State.READY:
			launching = false
			return
		launching = false
		_start())


func _start() -> void:
	var rt := quick_retry
	quick_retry = false
	lvl_retry = rt and pending_level >= 0
	if not lvl_retry:
		lvl_seen = {}
	lane_mode = false
	lane_guide.hide()
	crashlog.note("tur başladı" + (" (günün turu)" if daily_run else ""))
	Analytics.event(Analytics.GAME_START, {"daily": daily_run, "runs": int(progress.life.get("runs", 0))})
	Engine.time_scale = 1.0
	next_mile = 100.0
	cards = {}
	_world_card_args = []
	breath_used = false
	lb_used = false
	lb_t = 0.0
	goals_intro_t = 0.0
	if goals_hud != null:
		goals_hud.hide()
	pass_xp_start = progress.pass_xp
	boss_fx.reset()
	trial.show_guardian = true
	zoom_kick = 0.0
	aura.reset()
	_close_cards()
	if finale_test:
		meters = FINAL_M - 70.0
		next_mile = FINAL_M + 100.0
		next_camp_m = FINAL_M + 1000.0
	state = State.PLAYING
	if heart_row != null:
		heart_row.hide()
	center_label.hide()
	hint_label.hide()
	title_logo.hide()
	journey.hide()
	companion.reset_run()
	_show_upgrade_gain()
	embers.clear()
	ember_timer = 0.8
	ember_chain = 0
	rush = 0.0
	thrill = 0
	thrill_t = 0.0
	pace_phase = 0
	pace_t = 0.0
	gold_got = 0
	_odul_reset()
	segments.clear()
	seg_kind = ""
	seg_last = ""
	gate_iframe = 0.0
	dive_cd = 0.0
	dive_t = 0.0
	last_save_cd = 0.0
	segments.ground_y = ground_y
	picker.hide()
	var tw_s := create_tween()
	tw_s.tween_property(fire, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	menu.show_buttons(false)
	menu.close()
	pause_btn.show()
	for pu in powerups:
		pu.queue_free()
	powerups.clear()
	powerup_timer = 25.0
	pw_time = {"shield": 0.0, "magnet": 0.0, "slow": 0.0}
	sun_charge = 0.0
	resin_timer = 0.0
	if oil_t > 0.0:
		fire.modulate = Color.WHITE
	oil_t = 0.0
	straw_id = -1
	straw_got = 0
	straw_set.clear()
	fever_t = 0.0
	chase_t = 0.0
	chase_warn = 0.0
	_end_biome_event()
	bev_at = randf_range(110.0, 200.0)
	split_timer = randf_range(20.0, 35.0)
	chase_timer = randf_range(35.0, 55.0)
	chase.edge_x = -200.0
	dash_t = 0.0
	dash_cd = 0.0
	boost_t = 0.0
	power_pts = 0.0
	overflow_n = 0
	_end_blaze(false)
	blaze_done = false
	_blaze_cut = false
	skim_surge_t = 0.0
	skim_step = 0
	skim_step_t = 0.0
	fire.modulate = Color.WHITE
	_pick_run_goal()
	biome_rules.reset()
	biome_rules.set_theme(str(backdrop.current()["name"]))
	spirit_at = -1.0 if finale_test else meters + (120.0 if shots_mode else randf_range(250.0, 1000.0))
	if spirit != null:
		spirit.queue_free()
		spirit = null
	progress.unlock_page(0)
	# Yeniden denemede görülmüş ipuçları tekrar çıkmaz
	if not rt:
		tut_seen = {}
	tut_time = 0.0
	death_cause = ""
	for c in campfires:
		c.queue_free()
	campfires.clear()
	for b in beacons:
		b.queue_free()
	beacons.clear()
	beacon_timer = 8.0
	light_chain = 0
	if chase != null:
		chase.edge_x = -200.0
		chase_t = 0.0
		chase_warn = 0.0
	_end_biome_event()
	next_camp_m = CAMP_FIRST_M
	run_start_best_m = progress.best_m
	# Rekor hayaleti kafa karıştırdığı için kapalı (Ahmet'in isteği)
	ghost.hide()
	if menu_btn != null:
		menu_btn.hide()
		retry_btn.hide()
		qd_tap.hide()
	if result_panel != null:
		result_panel.hide()
		score_label.show()
		banner_label.show()
	flag.meters = progress.best_m
	flag.passed = false
	flag.position = Vector2(-500, ground_y)
	flag.visible = progress.best_m >= 30
	night_event = ""
	# Bölümler elle tasarlandı: rastgele gece olayları yalnızca serbest uçuşta gelir
	if daily_run or (int(progress.life["runs"]) >= 2 and randf() < 0.35 and not autoplay and pending_level < 0):
		var keys := NIGHT_EVENTS.keys()
		night_event = keys[randi() % keys.size()]
		var ev: Dictionary = NIGHT_EVENTS[night_event]
		_show_banner((tr("Günün turu · ") if daily_run else tr("Bu gece: ")) + "%s\n%s" % [tr(ev["name"]), tr(ev["desc"])])
		crashlog.note("gece " + night_event)
	var active := progress.consume_equipped()
	shield_hits = 2 if active.has("shield") else 0
	_comp_reset_level()
	newbie_bounce = 1 if int(progress.life["runs"]) < 3 and not daily_run and not autoplay else 0
	first_run = (int(progress.life["runs"]) == 0 and not daily_run and not autoplay and start_m <= 0.0) or force_first_run
	welcome_line_done = false
	ground_t = -1.0
	ground_iframe = 0.0
	last_hit = ""
	last_hit_t = 99.0
	perfect.reset()
	revents.reset()
	trial.reset()
	trial.view = view
	trial.ground_y = ground_y
	run_stars = []
	world_hit = false
	cur_world = 0
	start_m = 0.0
	if daily_run:
		endless = false
	if skin == 6:
		temp = minf(temp_max, temp + temp_max * 0.1)
	boss_t = 0.0
	buddy_cd = 4.0
	if buddy == null:
		buddy = BuddyScript.new()
		world.add_child(buddy)
	buddy.visible = progress.level("buddy") > 0
	buddy.position = fire.position
	buddy.target = null
	if start_world > 0 and not daily_run and not finale_test:
		cur_world = start_world
		start_m = float(start_world) * backdrop.THEME_LENGTH
		meters = start_m
		next_mile = floorf(meters / 100.0) * 100.0 + 100.0
		next_camp_m = CAMP_FIRST_M
		while next_camp_m < meters + 60.0:
			next_camp_m += CAMP_EVERY_M
		speed = (SPEED_START + (SPEED_MAX - SPEED_START) * pow(_diff(), 0.8)) * ProgressScript.wk("speed")
		backdrop.update_meters(meters)
		crashlog.note("dünyadan başla %d" % start_world)
	start_world = 0
	boss_next = floorf(meters / 300.0) * 300.0 + 300.0
	level_mode = pending_level >= 0 and not daily_run and not finale_test
	level_twist = ""
	level_msg = ""
	embers.glow = 1.0
	if level_mode:
		_setup_level(pending_level)
		_odul_plan_level()
		# Bölümün kendi 3. yıldız hedefi var: serbest uçuş görevi araya girmesin
		run_goal = {}
	pending_level = -1
	# Rekor yolu yalnızca baştan başlayan normal turlarda kaydedilir (arkadaşa kod olarak gider)
	ghost_rec = start_m == 0.0 and not endless and not daily_run and not finale_test and not level_mode
	ghost.begin()
	ghost.hide()
	fghost.begin()
	fghost.visible = ghost_rec and fghost.best.size() > 20
	friend_beaten = false
	# Kart haftası: tura rastgele bir kor kartıyla başla
	if ProgressScript.wk("start_card") > 1.0 and not finale_test and not level_mode and not rt:
		var first: Array = RunCards.roll(cards)
		if not first.is_empty():
			var cd: Dictionary = RunCards.CARDS[first[0]]
			cards[cd["id"]] = true
			_show_banner(tr("Kart haftası") + "\n" + tr(cd["name"]) + ": " + tr(cd["desc"]))
	if fghost.visible and not rt:
		_show_banner(tr("Arkadaşının alevi seninle yarışıyor\nHedef: %d m") % FriendCode.distance(fghost.best))
	if endless and not rt:
		_show_banner(tr("Sonsuz gece\nSonu yok. Ne kadar dayanabilirsin?"))
	calm = active.has("calm")
	revived = false
	ad_revive_used = false
	run_seconds = 0.0
	var notes := PackedStringArray()
	if shield_hits > 0:
		notes.append(tr("Kalkan açık"))
	if comp_shield > 0:
		notes.append(tr("Ruh kalkanı"))
	if calm:
		notes.append(tr("Rüzgâr yavaş"))
	if notes.size() > 0:
		_popup(fire.position + Vector2(-90, -120), " · ".join(notes), Color(1.0, 0.85, 0.6))
	# Nefes anı: dünya adı görünür, alev süzülür; ilk dokunuşta oyun başlar
	run_intro_t = 0.0 if (autoplay or finale_test) else (RETRY_INTRO if rt else INTRO_GRACE)
	if run_intro_t > 0.0:
		hazard_timer = maxf(hazard_timer, run_intro_t + 2.5)
		spawn_timer = maxf(spawn_timer, 1.0)
		if night_event == "" and not endless and not fghost.visible and level_msg == "" and not rt:
			_show_banner(tr(backdrop.current_name()) + "\n" + tr("Dokun ve uç!"))


## Hasarın kaynağını kaydet: ısı biterse ölüm ekranı neden söndüğünü söyler
func _hurt(src: String, count := true) -> void:
	thrill = 0
	thrill_t = 0.0
	last_hit = src
	last_hit_t = 0.0
	fire.hurt()
	if src != "rain":
		_combo_break()   # yalnızca gerçek darbe seriyi koparır (yağmurun ısı emmesi koparmaz)
	seg_hits += 1
	if level_mode and count:
		level_hits += 1
		if level_type == "race":
			race_boost = maxf(RACE_HIT_SLOW, minf(race_boost, 0.0) + RACE_HIT_SLOW)
		if level_type == "escape" and src != "rain":
			esc_gain = minf(150.0, esc_gain + ESCAPE_HIT_GAIN)


func _die() -> void:
	lb_t = 0.0   # son nefes penceresi (açıksa) kapanır; ağır çekimi aşağısı devralır
	if autoplay and Engine.time_scale == LAST_BREATH_SCALE:
		Engine.time_scale = 1.0
	# Sönüş anı ağır çekim
	if not autoplay:
		Engine.time_scale = 0.3
		get_tree().create_timer(0.45, true, false, true).timeout.connect(_end_slowmo)
	if death_cause == "":
		death_cause = last_hit if (last_hit != "" and last_hit_t < 2.5) else ("rain" if in_rain else "cold")
	crashlog.note("söndü %d sıcaklık=%d y=%d" % [_score(), int(temp), int(fire.position.y)])
	state = State.DEAD
	_blaze_cut = blaze_on   # 2.13: devam edince Alev Koşusu geri gelsin
	_end_blaze(false)
	grade_wait = -1.0   # sönünce bekleyen bölüm derecesi verilmez
	pause_btn.hide()
	dead_time = 0.0
	pressing = false
	ground_t = -1.0
	ground_iframe = 0.0
	last_hit = ""
	last_hit_t = 99.0
	temp = 0.0
	combo_label.text = ""
	thrill_label.text = ""
	fire.extinguish()
	crashlog.note("kül")
	sfx.play("death", 0.0, 0.03)
	_vibrate(120)
	center_label.text = tr("Bölüm geçilemedi") if _obj_cause() else tr("Söndün")
	center_label.show()
	if QUICK_RETRY and world_card != null:
		world_card.hide()   # açılış kartı sönüş ekranının arkasında kalmasın
	var free_rv := level_mode and free_revive_left > 0
	var has_item := free_rv or int(progress.inventory["revive"]) > 0
	# Devam reklamı: 5. sönüşten itibaren, turda bir kez (ilk sönüşte asla)
	var can_ad := not ad_revive_used and services.ad_ready("revive") and progress.can_offer_revive_ad()
	if not autoplay and death_cause != "quit":
		progress.note_death()
	if not revived and (has_item or can_ad) and not _obj_cause():
		awaiting_revive = true
		revive_timer = REVIVE_T
		revive_bar.value = REVIVE_T
		revive_btn_item.visible = has_item
		revive_btn_item.text = tr("Ücretsiz devam (Küllerden doğuş)") if free_rv else tr("Koruma kullan (%d)") % int(progress.inventory["revive"])
		revive_btn_ad.visible = can_ad
		qd_shown = false
		crashlog.note("devam teklifi")
		if QUICK_RETRY:
			# Sade ekran DEATH_BEAT sonra _process'te açılır (_show_quick_death)
			revive_box.hide()
		else:
			revive_box.show()
			hint_label.text = tr("%s\nSkor: %d") % [_cause_text(), _score()]
			hint_label.show()
		if autoplay and has_item:
			_use_revive_item()
	else:
		_finalize_run()


## Kaynağa ulaşıldı: final sahnesi
func _start_finale() -> void:
	crashlog.note("final")
	_end_blaze(true)
	state = State.FINALE
	stats["finale"] = true
	_world_passed(cur_world)
	pause_btn.hide()
	pressing = false
	combo_label.text = ""
	thrill_label.text = ""
	gust.strength = 0.0
	for h in hazards:
		h.queue_free()
	hazards.clear()
	_clear_fields()
	finale = FinaleScript.new()
	finale.sfx = sfx
	finale.view = view
	finale.flame_col = Color(fire.SKINS[skin]["outer"])
	ui_layer.add_child(finale)
	finale.size = view
	finale.finished.connect(_end_finale)
	if autoplay:
		print("AUTOPLAY finale")


func _end_finale() -> void:
	if finale != null:
		finale.queue_free()
		finale = null
	death_cause = "finale"
	state = State.DEAD
	dead_time = 0.0
	awaiting_revive = false
	progress.finale_done = true
	_finalize_run()


func _end_slowmo() -> void:
	Engine.time_scale = 1.0


func _cause_text() -> String:
	match death_cause:
		"ground":
			return tr("Soğuk toprak ısını bitirdi. İpucu: alçalınca kısa dokunuşlarla havada kal.")
		"ice":
			return tr("Buz son ısını aldı. İpucu: hızlı sağa kaydırınca kısa süre buzdan etkilenmezsin.")
		"moth":
			return tr("Güve ateşini söndürdü. İpucu: güveler senin yüksekliğine gelir, son anda yer değiştir.")
		"ledge":
			return tr("Dikenli dala çarptın. İpucu: dalların arasındaki boşluğu hedefle.")
		"lane":
			return tr("Engellere çarptın. İpucu: yukarı/aşağı kaydırıp şerit değiştir, kütükleri sağa kaydırıp yak.")
		"vortex":
			return tr("Kül girdabı ısını çaldı. İpucu: girdabın kenarından geç, yaklaşınca sağa atıl.")
		"geyser":
			return tr("Fıskiyenin suyu seni söndürdü. İpucu: yer kabarınca yanıp sönen çizginin üstüne çık.")
		"pendulum":
			return tr("Sallanan gülle ısını aldı. İpucu: güllenin en alçak noktasının altından geç.")
		"mill":
			return tr("Yel değirmenine çarptın. İpucu: kanatların üstünden geç ya da arada boşluk açılınca süzül.")
		"fog":
			return tr("Zehirli sis ısını eritti. İpucu: sisin parlayan kenarının dışındaki açık şeritte uç.")
		"avalanche":
			return tr("Çığ seni gömdü. İpucu: gürültü başlayınca kesik çizgili şeride geç ve orada kal.")
		"doors":
			return tr("Taş kapı seni ezdi. İpucu: altın rünler dolan açıklığa geç; kırmızı rünlü olan kapanır.")
		"bat":
			return tr("Kül yarasası ısını çaldı. İpucu: yarasa gecikmeyle izler, yaklaşınca birden yükseklik değiştir.")
		"vines":
			return tr("Sarmaşıklar ısını aldı. İpucu: sarkan dallarla çalının arasındaki boşluğu hedefle.")
		"mirror":
			return tr("Güneş ışını alevini dağıttı. İpucu: parıltı düşen şeritten hemen çık.")
		"gas":
			return tr("Bataklık gazı patladı. İpucu: kabarcıkların hizasından uzak geç, kabaran gazdan kaç.")
		"crystal":
			return tr("Buz dalgası seni dondurdu. İpucu: kristal parlayınca kesik çemberin dışında kal.")
		"saw":
			return tr("Döner bıçak ısını kesti. İpucu: bıçağın gideceği yeri değil, boş kalan ucu hedefle.")
		"magma":
			return tr("Cüruf topu seni ezdi. İpucu: noktalı yayın tepesinin altından ya da üstünden geç.")
		"rock":
			return tr("Kaya sütununa çarptın. İpucu: parlayan boşluğu hedefle, aşağı hızlı kaydırırsan dalarsın.")
		"rain":
			return tr("Yağmur seni söndürdü. İpucu: yağmurun altında oyalanma, hızla geç.")
		"cold":
			return tr("Soğudun. İpucu: kuru odun ve kömür daha çok ısıtır.")
		"dark":
			return tr("Karanlık seni yakaladı. İpucu: ortada kal, sola savrulunca hızlı sağa kaydırıp atıl.")
		"timeup":
			return tr("Süre doldu! Bitişe %d m kaldı. İpucu: temiz geçişler ve kor zinciri seni hızlandırır.") % maxi(1, int(level_len - _lvl_done()))
		"collect":
			var need := int(level_tinfo.get("n", 0))
			return tr("Yeterli kor toplanmadı: %d/%d, %d eksik. İpucu: kor tozu dizilerini kaçırma, yumaklar çok sayar.") % [level_embers, need, maxi(0, need - level_embers)]
		"finale":
			return tr("Güneş Ocağı'na ulaştın! Güneş yeniden doğdu.")
	return ""


func _finalize_run() -> void:
	crashlog.note("tur sonucu")
	var kor_before := progress.kor
	awaiting_revive = false
	revive_box.hide()
	dead_time = minf(dead_time, 0.3)
	var score := _score()
	# Yarı yol kaydı: bu denemede ilk kez yarıdan sonra sönersen kalp gitmez, bölüm yarıdan sürer
	var cp_free := _cp_free_now()
	cp_ready_g = level_g if cp_free else -1
	retry_btn.text = tr("Yarıdan devam") if cp_free else tr("Tekrar")
	# Macerada sönmek 1 kalbe mal olur (ilk dünya ve final hariç)
	# Bölümün ilk 10 saniyesinde sönmek de kalp almaz (yarıdan dönülen denemede sayılmaz)
	if ProgressScript.HEART_ENTRY:
		# Kalp bölüme girerken gitti: sönmek kalp almaz, aynı bölümü 3 dk içinde yeniden denemek bedava
		if level_mode and death_cause != "finale":
			progress.note_level_death(level_g)
	else:
		var early_free := level_mode and not level_cp_used and level_try_t < ProgressScript.HEART_GRACE_SEC
		if level_mode and death_cause != "finale" and ProgressScript.heart_costs(level_g) and not autoplay and not cp_free and not early_free:
			progress.use_heart()
	# Yakın kayıp: bölümün yüzde kaçı geçildi, en iyisi neydi (sonuç ekranında gösterilir)
	if level_mode and death_cause != "finale" and death_cause != "quit":
		last_pct = clampi(int(_lvl_done() / maxf(level_len, 1.0) * 100.0), 0, 99)
		last_pct_prev = progress.record_level_fail(level_g, last_pct)
		Analytics.event(Analytics.LEVEL_FAIL, {"level": level_g + 1, "pct": last_pct, "cause": death_cause})
		Analytics.once(progress, Analytics.FIRST_FAIL, {"level": level_g + 1})
	else:
		last_pct = -1
	var new_best := score > best and not level_mode
	stats["meters"] = int(meters - start_m) if level_mode else int(meters)
	stats["combo"] = best_combo
	stats["score"] = score
	if not wet_taken:
		stats["nowet_score"] = score
	stats["rain_m"] = int(stats["rain_m"])
	if not progress.tutorial_done and tut_seen.size() >= 3:
		progress.tutorial_done = true
		Analytics.once(progress, Analytics.TUTORIAL_COMPLETE, {"via": "tips"})
	if int(meters) > run_start_best_m and not finale_test and ghost_rec:
		ghost.save_best()
	var star_lines := _finalize_stars()
	if not stats.has("lv_clear"):
		_level_quest_stats(false)
	var reward_lines := progress.finish_run(score, stats)
	_log_spirit_unlocks()
	# Eşlikçi ruhun Kor eki (mesafe ve skoru etkilemez)
	var sp_gain := progress.kor - kor_before
	var sp_bonus := ceili(sp_gain * CompanionScript.kor_bonus(companion.kind) / 100.0) if sp_gain > 0 else 0
	# Köz: turda kazanılan Kor'a ayrıca +%25/35/45
	var koz := CompanionScript.val_if(companion.kind, comp_lv, "kor")
	if koz > 0.0 and sp_gain > 0:
		sp_bonus += ceili(sp_gain * koz / 100.0)
		_comp_cue()
	# Kor kesesi kartı ve Kül Köyü feneri
	sp_bonus += ceili(sp_gain * (RunCards.mult(cards, "kor") - 1.0)) if sp_gain > 0 else 0
	sp_bonus += ceili(sp_gain * menu.village.kor_bonus_pct() / 100.0) if sp_gain > 0 else 0
	if sp_bonus > 0:
		progress.kor += sp_bonus
		progress.kor_lifetime += sp_bonus
		progress.save()
	if endless:
		var el := progress.finish_endless(int(meters))
		if el != "":
			reward_lines.append(el)
	_log_run_end(new_best, score, reward_lines)
	reward_lines.append_array(star_lines)
	# Tur sandığı aşamalı açılır: o zamana dek sayaç işlemez, yazı da çıkmaz
	var chest := progress.chest_tick() if progress.feature_open("chest") else ""
	if chest != "":
		reward_lines.append(tr("Tur sandığı açıldı: %s") % chest)
		sfx.play("fever", -6.0, 0.0)
	elif progress.feature_open("chest"):
		reward_lines.append(tr("Tur sandığına %d tur kaldı") % progress.chest_left())
	if daily_run:
		var dl := progress.finish_daily(score)
		if dl != "":
			reward_lines.append(dl)
	best = progress.best
	unlocked_msg = "\n" + "\n".join(reward_lines)
	# Sonuç ekranı: mesafe büyük, rekor durumu, kısa istatistikler, en çok 4 ödül satırı, sıradaki hedef
	var rewards := PackedStringArray()
	if run_goal_done:
		rewards.append(tr("Tur görevi tamam: +%d Kor") % RUN_GOAL_KOR)
	var rare_line := _odul_result_line()
	if rare_line != "" and not level_mode:
		rewards.append(rare_line)
	elif rare_line != "" and rare_pending > 0:
		rewards.append(tr("Nadir Kor bölüm bitince verilir"))
	if not progress.welcome_done and (first_run or int(progress.life["runs"]) > 1):
		progress.welcome_done = true
		progress.save()
	if first_run and not daily_run:
		progress.kor += WELCOME_KOR
		progress.kor_lifetime += WELCOME_KOR
		progress.save()
		# İlk turlarda menü sade (geliştirme düğmesi gizli): satır yalnızca hediyeyi söyler
		rewards.insert(0, tr("Hoş geldin hediyesi: +%d Kor") % WELCOME_KOR)
	# İlk satır "+N Kor": Kor zaten istatistikte görünüyor. Başarımlar öne alınır
	var achv_prefix := tr("Başarım: %s +%d Kor").split("%")[0]
	var others := PackedStringArray()
	for i in range(1, reward_lines.size()):
		var l: String = reward_lines[i]
		if l.strip_edges() == "":
			continue
		if achv_prefix != "" and l.begins_with(achv_prefix):
			rewards.append(l)
		else:
			others.append(l)
	rewards.append_array(others)
	var gap := (run_start_best_m - int(meters)) if not level_mode else 0
	var rec_text := ""
	var rec_col := Color(1.0, 0.9, 0.78, 0.85)
	if new_best and score > 0:
		rec_text = tr("Yeni rekor!")
		sfx.play("record", -3.0, 0.0)
		rec_col = Color(1.0, 0.85, 0.35)
	elif gap > 0 and gap <= 120 and death_cause != "quit":
		rec_text = tr("Rekora %d m kaldı!") % gap
		rec_col = Color(1.0, 0.72, 0.4)
	elif level_mode:
		rec_text = tr("Bölüm %s") % Levels.title(level_g)
		if ProgressScript.heart_costs(level_g) and death_cause != "finale":
			rec_text += "  ·  " + tr("Kalp: %d/%d") % [progress.hearts_now(), ProgressScript.HEART_MAX]
			if progress.free_retry(level_g):
				rec_text += "\n" + tr("Tekrar denemek bedava (3 dk)")
	else:
		rec_text = tr("En iyi: %d m") % progress.best_m
	var goal := progress.next_goal(score)
	if res_rate != null:
		res_rate.visible = progress.should_ask_rate(new_best and score > 0) and not autoplay
		if res_rate.visible and progress.rate_state == 0:
			# Bir sonraki sorma: 8 tur sonra (puan verilmezse)
			progress.rate_state = 1
			progress.rate_later_run = int(progress.life["runs"])
			progress.save()
	_show_result(score, maxi(0, progress.kor - kor_before) + (0 if level_mode else int(stats.get("rare_kor", 0))), rec_text, rec_col, rewards, goal)
	_show_death_buttons()
	center_label.hide()
	hint_label.hide()


func _rl(font_size: int, bold: bool, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.03))
	l.add_theme_constant_override("outline_size", 6)
	if bold:
		l.add_theme_font_override("font", FontBold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_result_panel() -> void:
	result_panel = PanelContainer.new()
	result_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.035, 0.03, 0.82)
	st.border_color = Color(1.0, 0.65, 0.35, 0.35)
	st.set_border_width_all(2)
	st.set_corner_radius_all(32)
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 26
	st.content_margin_bottom = 26
	result_panel.add_theme_stylebox_override("panel", st)
	ui_layer.add_child(result_panel)
	ui_layer.move_child(result_panel, menu_btn.get_index())  # butonların arkasında kalsın, üstünü örtmesin
	# Sönüş/sonuç ekranının arkası hafifçe kararır: geride kalan kütük ve engeller yazılara karışmaz
	death_scrim = ColorRect.new()
	death_scrim.color = Color(0.02, 0.01, 0.02, 0.42)
	death_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_scrim.hide()
	ui_layer.add_child(death_scrim)
	ui_layer.move_child(death_scrim, result_panel.get_index())
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	result_panel.add_child(box)
	res_title = _rl(48, true, Color(1.0, 0.9, 0.78))
	box.add_child(res_title)
	res_cause = _rl(22, false, Color(1.0, 0.9, 0.78, 0.7))
	box.add_child(res_cause)
	res_dist = _rl(96, true, Color(1.0, 0.78, 0.42))
	box.add_child(res_dist)
	res_record = _rl(30, true, Color(1.0, 0.9, 0.78))
	box.add_child(res_record)
	res_stats = HBoxContainer.new()
	res_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_stats.alignment = BoxContainer.ALIGNMENT_CENTER
	res_stats.add_theme_constant_override("separation", 8)
	box.add_child(res_stats)
	for i in 4:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_theme_constant_override("separation", 0)
		cell.add_child(_rl(34, true, Color(1.0, 0.92, 0.8)))
		cell.add_child(_rl(20, false, Color(1.0, 0.9, 0.78, 0.6)))
		res_stats.add_child(cell)
	# İkinci satır: bu turda yakılan fenerler ve toplanan güneş parçaları (tek satır, yer kaplamasın)
	res_extra = _rl(24, true, Color(1.0, 0.85, 0.45))
	res_extra.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(res_extra)
	res_goals = GoalRowsScript.new()
	res_goals.hide()
	box.add_child(res_goals)
	res_pass = PassBar.new()
	res_pass.tier_up.connect(func(_t: int) -> void: sfx.play("chime", -4.0, 0.0))
	box.add_child(res_pass)
	res_rewards = _rl(22, false, Color(1.0, 0.86, 0.6))
	box.add_child(res_rewards)
	res_goal = _rl(22, false, Color(0.75, 0.88, 1.0))
	box.add_child(res_goal)
	res_share = Button.new()
	res_share.theme = menu.theme
	res_share.text = tr("Rekor kartını paylaş")
	res_share.focus_mode = Control.FOCUS_NONE
	res_share.custom_minimum_size = Vector2(0, 64)
	res_share.add_theme_font_size_override("font_size", 24)
	res_share.pressed.connect(_open_share_card)
	box.add_child(res_share)
	res_rate = Button.new()
	res_rate.theme = menu.theme
	res_rate.text = tr("Oyunu beğendin mi? Puan ver")
	res_rate.focus_mode = Control.FOCUS_NONE
	res_rate.custom_minimum_size = Vector2(0, 64)
	res_rate.add_theme_font_size_override("font_size", 24)
	res_rate.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	res_rate.pressed.connect(_open_store_page)
	res_rate.hide()
	box.add_child(res_rate)
	result_panel.hide()


## Analitik: ilk ölüm, rekor, başarım (görev) olayları. Eklenti yoksa yalnızca yerelde tutulur
func _log_run_end(new_best: bool, score: int, reward_lines: PackedStringArray) -> void:
	var dist := maxi(0, int(meters - start_m))
	if int(progress.life.get("runs", 0)) <= 1:
		Analytics.event(Analytics.FIRST_DEATH, {"meters": dist, "cause": death_cause})
	if new_best and score > 0:
		Analytics.event(Analytics.NEW_RECORD, {"meters": dist, "score": score})
	var achv_prefix := tr("Başarım: %s +%d Kor").split("%")[0]
	for l: String in reward_lines:
		if achv_prefix != "" and l.begins_with(achv_prefix):
			Analytics.event(Analytics.TASK_COMPLETE, {"kind": "achievement"})


## Rekor yolunu kaydet, arkadaş hayaletini oynat; onu geçince ödül
func _update_ghosts(delta: float) -> void:
	if not ghost_rec:
		return
	ghost.step(delta, meters, fire.position.y, fire_home_x, PX_PER_METER)
	if not fghost.visible:
		return
	fghost.step(delta, meters, fire.position.y, fire_home_x, PX_PER_METER)
	if not friend_beaten and meters > float(FriendCode.distance(fghost.best)) + 1.0:
		friend_beaten = true
		stats["friend"] = 1
		# 2.13: aynı arkadaş koduna Kor bir kez verilir (kendi kısa kodunu girip her tur Kor toplanıyordu)
		var fkey := "friend_paid_%d" % int(FriendCode.distance(fghost.best))
		var pay := not progress.an_once.has(fkey)
		if pay:
			progress.an_once.append(fkey)
			progress.kor += FRIEND_KOR
			progress.kor_lifetime += FRIEND_KOR
		_popup(fire.position + Vector2(-130, -160), (tr("Arkadaşını geçtin! +%d Kor") % FRIEND_KOR) if pay else tr("Arkadaşını geçtin!"), Color(1.0, 0.7, 0.4))
		_burst(fire.position, Color(1.0, 0.65, 0.35, 1.0), 40, 340.0)
		sfx.play("record", -4.0, 0.0)
		if autoplay:
			print("AUTOPLAY friend beaten")


## Vuruş anı donması: çok kısa bir an zaman neredeyse durur, darbe hissedilir
func _hitstop(sec: float) -> void:
	# Çok kısa tutulur (en fazla 0,03 sn): uzun donma dokunmatik gecikme gibi hissediliyordu
	sec = minf(sec, 0.03)
	if Engine.time_scale < 0.99 or autoplay:
		return  # ağır çekim ya da test sırasında dokunma
	Engine.time_scale = 0.05
	get_tree().create_timer(sec, true, false, true).timeout.connect(func() -> void:
		if Engine.time_scale == 0.05:
			Engine.time_scale = 1.0)


## Rekor anı: kısa ağır çekim, altın parıltı, güçlü titreşim
func _record_moment() -> void:
	juice.flash(Color(1.0, 0.85, 0.4), 0.35, 0.5)
	juice.record_glow()
	zoom_kick = 0.08
	fire.pulse_ring(Color(1.0, 0.85, 0.4))
	fire.swell(1.2)
	_vibrate(120)
	if Engine.time_scale >= 0.99 and not autoplay:
		Engine.time_scale = 0.35
		get_tree().create_timer(0.7, true, false, true).timeout.connect(func() -> void:
			if Engine.time_scale == 0.35:
				Engine.time_scale = 1.0)


## Yazı zıplaması: değişen sayı bir an büyüyüp yerine oturur
func _bump(c: Control, k: float) -> void:
	if c == null or not c.visible:
		return
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(k, k), 0.06)
	tw.tween_property(c, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Alev tur içinde bir kademe büyüdü (fire_aura.gd)
func _on_aura_up() -> void:
	var names := ["", "Kıvılcım tacı", "Alev kanatları", "Altın hale", "Mavi çekirdek"]
	_popup(fire.position + Vector2(-110, -170), tr("Alevin büyüdü: %s") % tr(names[aura.stage]), Color(1.0, 0.85, 0.5))
	fire.pulse_ring(Color(1.0, 0.85, 0.5))
	fire.swell(0.8)
	sfx.play("chime", -4.0, 0.1)
	_vibrate(25)
	crashlog.note("alev kademesi %d" % aura.stage)


## Menüden arkadaş kodu yüklendi ya da silindi
func _on_friend_changed() -> void:
	fghost.best = FriendCode.load_friend()


## Kor kartları: yeni dünyaya girince zaman durur, üç karttan biri seçilir
func _journal_popup() -> void:
	if state == State.PLAYING:
		_popup(fire.position + Vector2(-120, -150), tr("Yeni günlük sayfası  +%d Kor") % ProgressScript.JOURNAL_KOR, Color(1.0, 0.85, 0.5))


func _flush_world_card() -> void:
	if _world_card_args.is_empty() or state != State.PLAYING:
		_world_card_args = []
		return
	var a := _world_card_args
	_world_card_args = []
	world_card.show_world(a[0], a[1], a[2], a[3], a[4] if a.size() > 4 else "")
	# Kart ekrandayken başka yazı çıkmasın: eldeki yazıyı söndür, yenileri sıraya girsin
	if _banner_tw != null and _banner_tw.is_valid():
		_banner_tw.kill()
	banner_label.modulate.a = 0.0
	_banner_until = Time.get_ticks_msec() / 1000.0 + 2.9


func _offer_cards() -> void:
	if state != State.PLAYING or card_ui != null or spirit != null:
		_flush_world_card()
		return
	var ui := RunCards.new()
	ui.view = view
	if not ui.build(cards):
		ui.free()
		_flush_world_card()
		return
	card_ui = ui
	pressing = false
	if _banner_tw != null and _banner_tw.is_valid():
		_banner_tw.kill()
	banner_label.modulate.a = 0.0
	pause_btn.hide()
	ui_layer.add_child(ui)
	ui.chosen.connect(_on_card_chosen)
	sfx.play("chime", -2.0, 0.0)
	_vibrate(30)
	crashlog.note("kor kartı seçimi")
	if autoplay:
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if card_ui == ui and is_instance_valid(ui):
				if shots_mode:
					_save_shot("cards")
				ui.pick(0))


func _on_card_chosen(id: String) -> void:
	card_ui = null
	_flush_world_card.call_deferred()
	cards[id] = true
	stats["cards"] = cards.size()
	if state == State.PLAYING:
		pause_btn.show()
	var d := RunCards.by_id(id)
	_popup(fire.position + Vector2(-100, -150), tr(d["name"]), d["col"])
	juice.flash(d["col"], 0.22, 0.35)
	fire.pulse_ring(d["col"])
	sfx.play("flare", -2.0, 0.0)
	crashlog.note("kart " + id)
	if autoplay:
		print("AUTOPLAY card ", id)


func _close_cards() -> void:
	if card_ui != null and is_instance_valid(card_ui):
		card_ui.queue_free()
	card_ui = null


## Dünya sonu sınavı (world_trial.gd): patron anında bekçi belirir, üç kor halkası
func _start_trial(w: int) -> void:
	if trial.active or w < 0 or w >= TrialScript.GUARDIANS.size() or spirit != null:
		return
	var gname := trial.start(w)
	_popup(fire.position + Vector2(-140, -190), tr("%s seni sınıyor!\nÜç kor halkasından geç") % tr(gname), Color(1.0, 0.85, 0.45))
	sfx.play("world", -6.0, 0.0)
	shake = maxf(shake, 0.4)
	if autoplay:
		print("AUTOPLAY trial start ", w)


func _update_trial(delta: float) -> void:
	# Sınav kendi başına başlamaz: patron anıyla birlikte açılır (_start_trial)
	match trial.update(delta, speed, fire.position):
		"ring":
			temp = minf(temp_max, temp + TrialScript.RING_HEAT)
			_popup(fire.position + Vector2(-60, -120), "%d/%d  +%d°" % [trial.passed, TrialScript.RINGS, int(TrialScript.RING_HEAT)], Color(1.0, 0.85, 0.45))
			fire.pulse_ring(Color(1.0, 0.8, 0.4))
			sfx.play_combo(trial.passed + 2, -6.0)
		"pass":
			temp = minf(temp_max, temp + TrialScript.RING_HEAT)
			progress.kor += TrialScript.KOR
			progress.kor_lifetime += TrialScript.KOR
			stats["trials"] = int(stats.get("trials", 0)) + 1
			_show_banner(tr("Sınavı geçtin! +%d Kor") % TrialScript.KOR)
			_burst(fire.position, Color(1.0, 0.85, 0.45, 1.0), 40, 320.0)
			sfx.play("record", -4.0, 0.0)
			_vibrate(60)
			if autoplay:
				print("AUTOPLAY trial pass")
		"end":
			_popup(fire.position + Vector2(-80, -120), tr("Bekçi çekildi (%d/%d)") % [trial.passed, TrialScript.RINGS], Color(0.9, 0.85, 0.8))


## Rastgele olay başladı (random_events.gd karar verir): duyur ve nesneleri üret
func _start_random_event(ev: String) -> void:
	crashlog.note("rastgele olay " + ev)
	stats["revents"] = int(stats.get("revents", 0)) + 1
	_show_banner(tr(RandomEvents.TITLES[ev]))
	match ev:
		"meteor":
			for i in 5:
				_add_wood(view.x * 0.55 + i * 150.0 + randf_range(-30.0, 30.0), -40.0 - i * 120.0, WoodScript.Fuel.METEOR)
			sfx.play("fever", -10.0, 0.0)
		"swarm":
			var cy := randf_range(320.0, ground_y - 320.0)
			for i in 9:
				_add_wood(view.x + 60.0 + i * 55.0, cy + sin(i * 1.1) * 110.0, WoodScript.Fuel.FIREFLY)
			pw_time["magnet"] = maxf(float(pw_time["magnet"]), 6.0)
			sfx.play("chime", -6.0, 0.0)
		"chest":
			_add_wood(view.x + 80.0, randf_range(360.0, ground_y - 260.0), WoodScript.Fuel.CHEST)
			sfx.play("chime", -6.0, 0.0)
		"darkness":
			sfx.play("cold", -6.0, 0.0)
	if autoplay:
		print("AUTOPLAY random event ", ev)


## Meteor yakıtı +1 Kor; gizemli sandık rastgele ödül
func _random_event_pickup(w: WoodScript) -> void:
	if w.fuel == WoodScript.Fuel.METEOR:
		progress.kor += 1
		progress.kor_lifetime += 1
		return
	var r := RandomEvents.pick_chest_reward()
	match r:
		"kor":
			var k := randi_range(25, 60)
			progress.kor += k
			progress.kor_lifetime += k
			_popup(fire.position + Vector2(-90, -160), tr("Sandıktan +%d Kor!") % k, Color(1.0, 0.85, 0.35))
		"fever":
			_start_fever()
		"shield":
			pw_time["shield"] = maxf(float(pw_time["shield"]), 6.0)
			_popup(fire.position + Vector2(-90, -160), tr("Sandıktan koruma!"), Color(0.7, 0.9, 1.0))
	sfx.play("fever", -6.0, 0.0)
	_vibrate(40)


## Rekor kartı: mesafe, en iyi, alev görünümü, dünya adı
func _open_share_card() -> void:
	if share_card != null and is_instance_valid(share_card):
		return
	share_card = ShareCardScript.new()
	share_card.view = view
	ui_layer.add_child(share_card)
	share_card.open({"meters": maxi(0, int(meters - start_m)), "best_m": progress.best_m, "skin": skin,
		"level": progress.fire_level(), "world": backdrop.current_name()}, menu.theme)


## Panel yüksekliğini içeriğe göre küçült (otomatik kaydırmalı yazılar bir kare sonra ölçülür)
func _fit_result_panel() -> void:
	result_panel.size = Vector2(result_panel.size.x, 0)


func _show_result(score: int, kor_gain: int, rec_text: String, rec_col: Color, rewards: PackedStringArray, goal: String) -> void:
	if spirit != null and is_instance_valid(spirit):
		spirit.queue_free()
	spirit = null
	_close_cards()
	res_title.text = tr("Güneşi yaktın") if death_cause == "finale" else (tr("Bölüm geçilemedi") if _obj_cause() else tr("Söndün"))
	res_cause.text = _cause_text()
	res_cause.visible = res_cause.text != ""
	res_dist.text = "%d m" % maxi(0, int(meters - start_m))
	res_record.text = rec_text
	res_record.add_theme_color_override("font_color", rec_col)
	var vals := [str(score), str(int(stats.get("fuel", 0))), "+%d" % kor_gain, str(best_combo)]
	var caps := [tr("Skor"), tr("Yakıt"), tr("Kor"), tr("En uzun seri")]
	for i in 4:
		var cell := res_stats.get_child(i)
		(cell.get_child(0) as Label).text = vals[i]
		(cell.get_child(1) as Label).text = caps[i]
	var extra := PackedStringArray()
	if int(stats.get("lit", 0)) > 0:
		extra.append("%s: %d" % [tr("Fener"), int(stats.get("lit", 0))])
	if level_mode and level_shards > 0:
		extra.append("%s: %d" % [tr("Güneş parçaları"), level_shards])
	if int(stats.get("perfect_segs", 0)) > 0:
		extra.append("%s: %d" % [tr("Mükemmel geçiş"), int(stats.get("perfect_segs", 0))])
	var pct_line := ""
	if last_pct >= 0:
		if last_pct > last_pct_prev and last_pct_prev > 0:
			pct_line = tr("Bölüm ilerlemesi: %%%d · yeni en iyi!") % last_pct
		else:
			pct_line = tr("Bölüm ilerlemesi: %%%d") % last_pct
		if cp_ready_g == level_g:
			res_record.text = tr("Yarı yol kaydı var: kalp gitmedi, yarıdan devam et") if (ProgressScript.heart_costs(level_g) and not ProgressScript.HEART_ENTRY) else tr("Yarı yol kaydı var: yarıdan devam et")
			res_record.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
		elif last_pct >= 75:
			res_record.text = tr("Bitişe çok az kaldı! Bir daha dene")
			res_record.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
		elif progress.assist_level(level_g) > level_assist:
			res_record.text = tr("Sonraki denemede yardım eli var")
			res_record.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	res_extra.text = "   ·   ".join(extra)
	# Hedef türü: hangi hedef tutmadı, ne kadar kaldı
	# (süre / kor eksikliği zaten sebep satırında yazıyor)
	var obj_fail := _obj_fail_line() if (level_mode and death_cause != "finale" and death_cause != "quit" and not _obj_cause()) else ""
	if obj_fail != "":
		pct_line = obj_fail + ("\n" + pct_line if pct_line != "" else "")
	if pct_line != "":
		res_extra.text = pct_line + ("\n" + res_extra.text if extra.size() > 0 else "")
	# Bölüm sonu beceri ödülleri: kendi kısa satırında (yalnız kazanıldıysa)
	var skl: PackedStringArray = stats.get("skill_lines", PackedStringArray())
	if not skl.is_empty():
		res_extra.text += ("\n" if res_extra.text != "" else "") + "  ·  ".join(skl)
	res_extra.visible = res_extra.text != ""
	_fill_death_goals()
	var shown := PackedStringArray()
	for i in mini(rewards.size(), RESULT_MAX_REWARDS):
		shown.append(rewards[i])
	if rewards.size() > RESULT_MAX_REWARDS:
		shown.append(tr("+%d ödül daha") % (rewards.size() - RESULT_MAX_REWARDS))
	res_rewards.text = "\n".join(shown)
	res_rewards.visible = shown.size() > 0
	res_goal.text = (tr("Hedef: ") + goal) if goal != "" else ""
	res_goal.visible = goal != ""
	res_pass.show_progress(pass_xp_start, progress.pass_xp, ProgressScript.PASS_XP, ProgressScript.PASS_TIERS, progress.pass_claimable())
	# İlk turların sonuç ekranı sade: Kor Yolu ve rekor paylaşma birkaç tur sonra gelir
	var simple_res := int(progress.life["runs"]) <= FIRST_RUNS_SIMPLE and not autoplay
	res_pass.visible = not simple_res and progress.feature_open("pass")
	res_share.visible = not simple_res
	if QUICK_RETRY:
		_compact_result(rec_text == tr("Yeni rekor!") and not simple_res)
	score_label.hide()  # skor zaten panelde
	banner_label.hide()  # yarıda kalan duyurular panelin arkasından görünmesin
	result_panel.show()
	_fade_in_after_beat(result_panel)


## Sade sönüş ekranı: yalnızca başlık, sebep/ipucu, ilerleme ve en çok iki ödül satırı.
## Kor Yolu çubuğu, istatistik ızgarası ve sıradaki hedef menüde zaten görünüyor
func _compact_result(share := false) -> void:
	res_stats.hide()
	res_pass.hide()
	res_goal.hide()
	res_share.visible = share
	res_dist.visible = not level_mode
	res_dist.add_theme_font_size_override("font_size", 72)
	if res_rewards.visible:
		var lines := res_rewards.text.split("\n")
		if lines.size() > 2:
			res_rewards.text = "\n".join(lines.slice(0, 2))


## Sönüş anı (DEATH_BEAT) bitince belirir: alevin sönüşü görünsün, ekran hemen dolmasın
func _fade_in_after_beat(c: CanvasItem) -> void:
	c.modulate.a = 0.0
	var tw := create_tween()
	var wait := maxf(0.0, DEATH_BEAT - dead_time) if (QUICK_RETRY and state == State.DEAD) else 0.0
	if wait > 0.0:
		tw.tween_interval(wait)
	tw.tween_property(c, "modulate:a", 1.0, 0.2 if QUICK_RETRY else 0.25)


func _show_death_buttons() -> void:
	menu_btn.show()
	retry_btn.show()
	if QUICK_RETRY:
		qd_tap.show()
		for c: CanvasItem in [menu_btn, retry_btn, qd_tap]:
			_fade_in_after_beat(c)


## Devam teklifi olan sönüş: aynı sade ekran, teklif yalnızca ikincil düğme (geri sayım yok).
## Tur sonucu (kalp, ilerleme kaydı) dokunulunca ya da Menü'de işlenir
func _show_quick_death() -> void:
	qd_shown = true
	center_label.hide()
	hint_label.hide()
	res_title.text = center_label.text
	res_cause.text = _cause_text()
	res_cause.visible = res_cause.text != ""
	res_dist.text = "%d m" % maxi(0, int(meters - start_m))
	res_record.add_theme_color_override("font_color", Color(1.0, 0.9, 0.78, 0.85))
	res_extra.text = ""
	if level_mode:
		var pct := clampi(int(_lvl_done() / maxf(level_len, 1.0) * 100.0), 0, 99)
		res_record.text = tr("Bölüm %s") % Levels.title(level_g)
		# İlerleme yüzdesi hedef satırlarında ("Sona ulaş · %40"); hedefler yoksa ayrı satır
		res_extra.text = tr("Bölüm ilerlemesi: %%%d") % pct if LANE_RUN else ""
	else:
		res_record.text = tr("En iyi: %d m") % progress.best_m
	res_extra.visible = res_extra.text != ""
	_fill_death_goals()
	res_rewards.hide()
	res_rate.hide()
	_compact_result()
	retry_btn.text = tr("Yarıdan devam") if _cp_free_now() else tr("Tekrar")
	score_label.hide()
	banner_label.hide()
	result_panel.show()
	_fade_in_after_beat(result_panel)
	revive_label.hide()
	revive_bar.hide()
	revive_box.show()
	_fade_in_after_beat(revive_box)
	_show_death_buttons()


func _cp_free_now() -> bool:
	return level_mode and level_cp_hit and not level_cp_used and not level_cp_snap.is_empty() \
		and death_cause != "finale" and death_cause != "quit"

func _build_revive_box() -> void:
	revive_box = VBoxContainer.new()
	revive_box.theme = menu.theme
	revive_box.add_theme_constant_override("separation", 16)
	ui_layer.add_child(revive_box)
	revive_label = Label.new()
	revive_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	revive_label.add_theme_font_size_override("font_size", 30)
	revive_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.78))
	revive_box.add_child(revive_label)
	# Geri sayım çubuğu: süre görsel olarak azalsın (karar baskısı)
	revive_bar = ProgressBar.new()
	revive_bar.show_percentage = false
	revive_bar.max_value = REVIVE_T
	revive_bar.custom_minimum_size = Vector2(0, 10)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.12)
	bg.set_corner_radius_all(5)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(1.0, 0.62, 0.25)
	fg.set_corner_radius_all(5)
	revive_bar.add_theme_stylebox_override("background", bg)
	revive_bar.add_theme_stylebox_override("fill", fg)
	revive_box.add_child(revive_bar)
	revive_btn_item = Button.new()
	revive_btn_item.custom_minimum_size = Vector2(0, 72 if QUICK_RETRY else 84)
	if QUICK_RETRY:
		revive_btn_item.add_theme_font_size_override("font_size", 26)
	revive_btn_item.focus_mode = Control.FOCUS_NONE
	revive_btn_item.pressed.connect(_use_revive_item)
	revive_box.add_child(revive_btn_item)
	revive_btn_ad = Button.new()
	revive_btn_ad.text = tr("Reklam izle, devam et")
	revive_btn_ad.custom_minimum_size = Vector2(0, 72 if QUICK_RETRY else 84)
	if QUICK_RETRY:
		revive_btn_ad.add_theme_font_size_override("font_size", 26)
	revive_btn_ad.focus_mode = Control.FOCUS_NONE
	revive_btn_ad.pressed.connect(_revive_with_ad)
	revive_box.add_child(revive_btn_ad)
	revive_box.hide()
	_build_hearts_box()


## Kalpler bitti kutusu: sıradaki kalbe kalan süre, reklamla +1, serbest uçuş
func _build_hearts_box() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.03, 0.93)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.size = view
	ui_layer.add_child(dim)
	hearts_box = dim
	var box := VBoxContainer.new()
	box.theme = menu.theme
	box.add_theme_constant_override("separation", 18)
	box.size = Vector2(560, 0)
	box.position = Vector2((view.x - 560.0) * 0.5, view.y * 0.3)
	dim.add_child(box)
	var title := Label.new()
	title.text = tr("Kalplerin bitti")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.5))
	box.add_child(title)
	hearts_label = Label.new()
	hearts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hearts_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hearts_label.add_theme_font_size_override("font_size", 28)
	hearts_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.82))
	box.add_child(hearts_label)
	hearts_ad_btn = Button.new()
	hearts_ad_btn.text = tr("Reklam izle: +1 kalp")
	hearts_ad_btn.custom_minimum_size = Vector2(0, 88)
	hearts_ad_btn.focus_mode = Control.FOCUS_NONE
	hearts_ad_btn.pressed.connect(func() -> void:
		if not services.is_busy():
			services.show_rewarded_ad("heart"))
	box.add_child(hearts_ad_btn)
	var free_btn := Button.new()
	free_btn.text = tr("Serbest uçuş (kalp harcamaz)")
	free_btn.custom_minimum_size = Vector2(0, 80)
	free_btn.focus_mode = Control.FOCUS_NONE
	free_btn.add_theme_font_size_override("font_size", 26)
	free_btn.pressed.connect(func() -> void:
		_hide_hearts_box()
		_on_free_pressed())
	box.add_child(free_btn)
	var close_btn := Button.new()
	close_btn.text = tr("Tamam")
	close_btn.custom_minimum_size = Vector2(0, 72)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 26)
	close_btn.pressed.connect(_hide_hearts_box)
	box.add_child(close_btn)
	dim.hide()


func _show_hearts_box(g: int) -> void:
	hearts_g = g
	_update_hearts_box()
	hearts_box.show()
	menu.show_buttons(false)
	sfx.play("cold", -8.0, 0.0)


func _hide_hearts_box() -> void:
	if hearts_box == null or not hearts_box.visible:
		return
	hearts_box.hide()
	hearts_g = -1
	if state == State.READY:
		menu.show_buttons(true, _first_runs_simple())
		_refresh_ready_text()


func _update_hearts_box() -> void:
	var n := progress.hearts_now()
	hearts_label.text = tr("Kalp: %d/%d") % [n, ProgressScript.HEART_MAX] + "\n" + tr("Yeni kalp: %s") % ProgressScript.mmss(progress.heart_wait()) + "\n\n" + (tr("Bölüme girmek 1 kalp, bitirirsen geri gelir. Sönersen 3 dakika içinde tekrar denemek bedava. Kalpler 20 dakikada bir dolar.") if ProgressScript.HEART_ENTRY else tr("Bölümde sönünce 1 kalp gider. Kalpler zamanla kendiliğinden dolar.") + "\n" + tr("İlk 10 saniyede sönmek kalp almaz."))
	var ad_left := progress.heart_ads_left()
	hearts_ad_btn.visible = services.ads_on() and ad_left > 0 and n < ProgressScript.HEART_MAX
	if services.ads_on() and n < ProgressScript.HEART_MAX:
		hearts_label.text += "\n\n" + (tr("Bugün reklamla %d kalp daha alabilirsin") % ad_left if ad_left > 0 else tr("Bugünkü reklam kalpleri bitti, yarın yine gel"))
	# Kalp dolduysa bekleyen bölüm hemen başlar
	if n > 0 and hearts_g >= 0 and hearts_box.visible:
		var g := hearts_g
		_hide_hearts_box()
		_start_level(g)


## Ana ekrandaki kalp sırası: ilk dünya bitince görünür
func _update_heart_row() -> void:
	if heart_row == null:
		heart_row = HeartRowScript.new()
		heart_row.size = Vector2(view.x, 44.0)
		ui_layer.add_child(heart_row)
	heart_row.position = Vector2(0.0, view.y - 478.0)
	var on := state == State.READY and not launching and not menu.is_open() and progress.level_unlocked(ProgressScript.HEART_FREE_LEVELS) and not (hearts_box != null and hearts_box.visible)
	heart_row.visible = on
	if on:
		heart_row.n = progress.hearts_now()
		var wt := progress.heart_wait()
		heart_row.wait_text = (tr("Yeni kalp: %s") % ProgressScript.mmss(wt)) if wt > 0 else ""
		heart_row.queue_redraw()


## Bu bölüm kalp ister mi, kalp var mı
func _hearts_block(g: int) -> bool:
	return ProgressScript.heart_costs(g) and not autoplay and progress.hearts_now() <= 0


## Karanlık (derinlik, biyom, görüş yükseltmesi) ve düşük sıcaklık aciliyeti
func _update_atmosphere(delta: float) -> void:
	var dark := 0.55
	if state != State.READY:
		var th_dark: float = backdrop.current()["dark"]
		dark += 0.3 * _diff() + th_dark - progress.sight_bonus() - (0.25 if night_event == "moon" else 0.0)
		if level_mode and level_twist == "night":
			dark += 0.22
	dark += revents.dark_add()
	dark = clampf(dark, 0.3, 1.0)
	vignette.modulate.a = lerpf(vignette.modulate.a, dark, minf(1.0, delta * 2.0))
	var sc := lerpf(1.75, 1.05, vignette.modulate.a)
	vignette.scale = Vector2(view.x / 256.0 * sc, view.y / 256.0 * sc * 0.8)
	var f := temp / maxf(temp_max, 1.0)
	danger = clampf(1.0 - f / 0.25, 0.0, 1.0) if state == State.PLAYING and not paused else 0.0
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * (5.0 + danger * 5.0))
	red_vignette.modulate.a = danger * (0.25 + 0.35 * beat)
	if danger > 0.0:
		shake = maxf(shake, danger * 0.12)
		heart_timer -= delta
		if heart_timer <= 0.0:
			heart_timer = lerpf(0.95, 0.5, danger)
			sfx.play("heart", lerpf(-8.0, 0.0, danger), 0.0)
	var parts := PackedStringArray()
	for k: String in ["shield", "magnet", "slow"]:
		if float(pw_time[k]) > 0.0 and state == State.PLAYING:
			parts.append("%s %d" % [{"shield": tr("Koruma"), "magnet": tr("Mıknatıs"), "slow": tr("Yavaş")}[k], int(ceilf(pw_time[k]))])
	if meters >= FINAL_M - 600.0 and state == State.PLAYING and not level_mode:
		parts.append(tr("Güneş Ocağı'na %d m") % int(FINAL_M - meters))
	if night_event != "" and state == State.PLAYING:
		parts.append(tr(NIGHT_EVENTS[night_event]["name"]))
	if state == State.PLAYING and not run_goal_done and not run_goal.is_empty():
		# Görev yazısı kart kapanınca 3 sn, sonra yalnızca ilerleme olunca 2.5 sn görünür
		var gv := _run_goal_value()
		if world_card != null and world_card.visible:
			_goal_show = 3.0
		else:
			if gv != _goal_last:
				_goal_show = maxf(_goal_show, 2.5)
			_goal_show -= delta
			if _goal_show > 0.0:
				parts.append(_run_goal_text())
		_goal_last = gv
	if fever_t > 0.0 and state == State.PLAYING:
		parts.append(tr("Alev seli %d") % int(ceilf(fever_t)))
	elif resin_timer > 0.0 and state == State.PLAYING:
		parts.append(tr("Reçine"))
	if oil_t > 0.0 and state == State.PLAYING:
		parts.append(tr("Yağ %d") % int(ceilf(oil_t)))
	power_label.text = "  ·  ".join(parts)
	var show_hint := state == State.PLAYING and not progress.tutorial_done and tut_time < TUT_HINT_T
	tut_hint.visible = show_hint
	if show_hint:
		tut_hint.set("target", fire.position)
		tut_hint.set("view", view)
		tut_hint.set("holding", pressing)
		tut_hint.set("phase", (2 if tut_time < 6.0 else 3) if lane_mode else (0 if tut_time < 7.0 else 1))


func _apply_settings() -> void:
	sfx.apply_settings(bool(progress.settings["sound"]), bool(progress.settings["music"]))
	Engine.max_fps = 30 if bool(progress.settings["battery"]) else 0
	# Orta ve düşük kalitede ön plandaki odak dışı kor bokehleri çizilmez
	fg.low_power = bool(progress.settings["battery"]) or progress.gfx_quality < 2
	juice.soft = not bool(progress.settings["shake"])
	WoodScript.contrast = bool(progress.settings["contrast"])
	low_fx = bool(progress.settings.get("lowfx", false))
	fx_scale = [0.5, 0.75, 1.0][clampi(progress.gfx_quality, 0, 2)]
	tap_mult = progress.tap_mult()
	hazard_layer.modulate = Color(1.3, 1.3, 1.3) if WoodScript.contrast else Color.WHITE
	_place_pause()
	if ProgressScript.xmas_on() and snow == null:
		snow = SnowScript.new()
		snow.view = get_viewport_rect().size
		add_child(snow)
	if snow != null:
		snow.count = [30, 45, 70][clampi(progress.gfx_quality, 0, 2)]
	_apply_render_scale()


## Düşük grafik kalitesi: sahne mantıksal çözünürlükte (720 genişlik) çizilip ekrana büyütülür.
## Yüksek çözünürlüklü telefonda doldurulan piksel sayısı ~2 kat azalır (görüntü biraz yumuşar).
func _apply_render_scale() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var w := get_tree().root
	var want := Window.CONTENT_SCALE_MODE_VIEWPORT if progress.gfx_quality == 0 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if w.content_scale_mode != want:
		w.content_scale_mode = want


## Otomatik grafik: oyun sırasında kare hızı birkaç saniye boyunca belirgin düşükse kalite
## Yüksek'ten Orta'ya bir kez iner (Düşük'e kendiliğinden inmez). Ayarlardan kapatılabilir.
## Hedef: bu oturumda görülen en iyi 1 sn'lik kare hızı (ekran 60'a kilitliyse 60 alınır).
var _af_t := 0.0
var _af_frames := 0
var _af_peak := 0.0
var _af_slow := 0
var _af_last := 0


func _auto_gfx_tick() -> void:
	var now := Time.get_ticks_msec()
	if _af_last == 0:
		_af_last = now
		return
	var dt := (now - _af_last) / 1000.0
	_af_last = now
	if dt > 0.5 or get_tree().paused:
		_af_t = 0.0
		_af_frames = 0
		return
	_af_t += dt
	_af_frames += 1
	if _af_t < 1.0:
		return
	var fps := _af_frames / _af_t
	_af_t = 0.0
	_af_frames = 0
	_af_peak = maxf(_af_peak, minf(fps, 144.0))
	# 2.13: pil modu (30 fps sınırı) açılınca eski tepe değer yüzünden grafik yanlışlıkla düşmesin
	if Engine.max_fps > 0:
		_af_peak = minf(_af_peak, float(Engine.max_fps))
	if autoplay or DisplayServer.get_name() == "headless" or not bool(progress.settings.get("autogfx", true)):
		return
	if state != State.PLAYING or progress.gfx_quality < 2 or _af_peak < 30.0:
		_af_slow = 0
		return
	_af_slow = _af_slow + 1 if fps < _af_peak * 0.72 else 0
	if _af_slow >= 6:
		_af_slow = 0
		progress.set_gfx_quality(1)
		progress.save()
		_apply_settings()
		crashlog.note("otomatik grafik: orta (%d/%d fps)" % [int(fps), int(_af_peak)])


## Sol el modunda duraklat düğmesi sağ üste geçer
func _place_pause() -> void:
	if pause_btn == null:
		return
	var x := 34.0
	if bool(progress.settings["left"]):
		x = view.x - 34.0 - 64.0
	pause_btn.position = Vector2(x, 100.0 + top_inset)
	if sun_btn != null:
		var sx := view.x - 30.0 - 104.0
		if bool(progress.settings["left"]):
			sx = 30.0
		sun_btn.position = Vector2(sx, view.y - 190.0)
	if boost_btn != null:
		# Alev atılımı güneş düğmesinin karşı köşesinde (sol el modunda yer değiştirirler)
		var bx := 30.0
		if bool(progress.settings["left"]):
			bx = view.x - 30.0 - 104.0
		boost_btn.position = Vector2(bx, view.y - 190.0)


## Play Store sayfasını aç (puan ve yorum için)
func _open_store_page() -> void:
	progress.rate_state = 2
	progress.save()
	Analytics.event("rate_open", {})
	if res_rate != null:
		res_rate.hide()
	SfxScript.apply_volumes(progress.vol_music, progress.vol_sfx)
	if OS.get_name() == "Android":
		if OS.shell_open("market://details?id=com.kahramangames.ashbound") == OK:
			return
	OS.shell_open(STORE_URL)


func _build_menu_btn() -> void:
	menu_btn = Button.new()
	menu_btn.theme = menu.theme
	menu_btn.text = tr("Menü")
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.custom_minimum_size = Vector2(180, 68) if QUICK_RETRY else Vector2(200, 80)
	menu_btn.add_theme_font_size_override("font_size", 24 if QUICK_RETRY else 26)
	menu_btn.pressed.connect(_go_menu)
	menu_btn.hide()
	ui_layer.add_child(menu_btn)


func _build_retry_btn() -> void:
	retry_btn = Button.new()
	retry_btn.theme = menu.theme
	retry_btn.text = tr("Tekrar")
	retry_btn.focus_mode = Control.FOCUS_NONE
	retry_btn.custom_minimum_size = Vector2(440, 132) if QUICK_RETRY else Vector2(300, 96)
	retry_btn.add_theme_font_size_override("font_size", 56 if QUICK_RETRY else 36)
	if QUICK_RETRY:
		retry_btn.add_theme_font_override("font", FontBold)
	retry_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	retry_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.85))
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(1.0, 0.45, 0.12, 0.55)
	rs.border_color = Color(1.0, 0.75, 0.45, 0.9)
	rs.set_border_width_all(3)
	rs.set_corner_radius_all(48)
	var rs_p := rs.duplicate() as StyleBoxFlat
	rs_p.bg_color = Color(1.0, 0.5, 0.15, 0.8)
	retry_btn.add_theme_stylebox_override("normal", rs)
	retry_btn.add_theme_stylebox_override("hover", rs)
	retry_btn.add_theme_stylebox_override("pressed", rs_p)
	retry_btn.pressed.connect(_retry)
	retry_btn.hide()
	ui_layer.add_child(retry_btn)
	qd_tap = _rl(24, false, Color(1.0, 0.9, 0.78, 0.7))
	qd_tap.text = tr("Ekrana dokun, hemen tekrar dene")
	qd_tap.hide()
	ui_layer.add_child(qd_tap)


func _go_menu() -> void:
	# 2.13: reklam açıkken (devam reklamı) menüye dönülmez; yoksa tur sonucu hiç işlenmiyordu
	if services.is_busy():
		return
	if state == State.DEAD and awaiting_revive and QUICK_RETRY and not services.is_busy():
		_finalize_run()
	if state == State.DEAD and not awaiting_revive:
		# Haritaya dönen oyuncunun bedava yeniden deneme hakkı biter
		progress.clear_free_retry()
		if _maybe_interstitial("menu"):
			return
		_enter_ready()
		_consent_gate()
		_maybe_ask_notify()


## Bildirim izni: 3. bölüm bitince haritaya dönüşte bir kez, kısa açıklamayla (ilk açılışta asla)
func _maybe_ask_notify() -> void:
	if notify == null or autoplay or state != State.READY or services.is_busy():
		return
	if hearts_box != null and hearts_box.visible:
		return
	if notify.should_ask():
		notify.show_ask(ui_layer, menu.theme, view)


## Tur arası reklam: kurallar progress.should_show_interstitial içinde
func _maybe_interstitial(next: String) -> bool:
	if services.is_busy() or not progress.should_show_interstitial(run_seconds):
		return false
	if not services.ad_ready("inter"):
		return false   # reklam yüklenmediyse sayaç sıfırlanmaz, bir sonraki turda tekrar denenir
	progress.ad_shown()
	_after_inter = next
	services.show_interstitial()
	return true


func _build_pause() -> void:
	pause_btn = Button.new()
	pause_btn.theme = menu.theme
	pause_btn.text = "II"
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.custom_minimum_size = Vector2(64, 64)
	pause_btn.add_theme_font_size_override("font_size", 24)
	pause_btn.pressed.connect(_set_paused.bind(true))
	pause_btn.hide()
	ui_layer.add_child(pause_btn)
	sun_btn = AbilityBtn.new()
	sun_btn.hide()
	sun_btn.used.connect(_sun_blast)
	ui_layer.add_child(sun_btn)
	boost_btn = BoostBtn.new()
	boost_btn.hide()
	boost_btn.min_frac = BOOST_MIN
	boost_btn.used.connect(_boost)
	ui_layer.add_child(boost_btn)
	if progress != null:
		_place_pause()
	pause_box = ColorRect.new()
	pause_box.color = Color(0.02, 0.015, 0.02, 0.8)
	pause_box.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_box.theme = menu.theme
	pause_box.hide()
	ui_layer.add_child(pause_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.custom_minimum_size = Vector2(440, 0)
	v.position = Vector2(-220, -150)
	pause_box.add_child(v)
	var l := Label.new()
	l.text = tr("Duraklatıldı")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FontBold)
	l.add_theme_font_size_override("font_size", 56)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.78))
	v.add_child(l)
	for pair: Array in [[tr("Devam"), _set_paused.bind(false)], [tr("Turu bitir"), _quit_run]]:
		var b := Button.new()
		b.text = pair[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 84)
		b.pressed.connect(pair[1])
		v.add_child(b)


func _set_paused(on: bool) -> void:
	if on and state != State.PLAYING:
		return
	crashlog.note("duraklat" if on else "devam et")
	paused = on
	pressing = false
	# Duraklatınca dünya donar: güveler, sarkıtlar, odunlar yerinde kalır
	world.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	pause_box.visible = on
	pause_btn.visible = not on and state == State.PLAYING and card_ui == null and spirit == null


func _quit_run() -> void:
	crashlog.note("turu bitir")
	death_cause = "quit"
	_set_paused(false)
	revived = true  # devam teklifi çıkmasın
	temp = 0.0
	_die()


func _tutorial(key: String, text: String) -> void:
	if progress.tutorial_done or tut_seen.has(key):
		return
	# İlk tur sade: yalnızca temel dört ipucu. Gerisi sonraki turlarda yeri gelince
	if int(progress.life["runs"]) == 0 and not key in ["tap", "hold", "cold", "dry", "lane", "dashl"]:
		return
	# Alttaki ipucu ya da oyuncunun kendisi bunu zaten gösterdi: görüldü say, ikinci yazı koyma
	if _tutorial_redundant(key):
		tut_seen[key] = true
		return
	# Yazı alanı boş değilse bu ipucu sonraki karelerde yeniden denenir
	if Time.get_ticks_msec() / 1000.0 < _banner_until + 4.0:
		return
	tut_seen[key] = true
	_show_banner(text)


func _lvl_always(text: String) -> bool:
	for k: String in LVL_ALWAYS:
		if tr(k) == text:
			return true
	return false


## "+12 Kor" gibi ödül yazıları her denemede yeniden kazanılır: süzgece takılmaz
func _reward_text(text: String) -> bool:
	for i in text.length() - 1:
		if text[i] == "+" and text.unicode_at(i + 1) >= 48 and text.unicode_at(i + 1) <= 57:
			return true
	return false


## Aynı şeyi iki kez söyleme: dokun/basılı tut ipucu alttaki el ipucunda yazıyor;
## birkaç odun toplamış oyuncuya "odun topla" demeye gerek yok
func _tutorial_redundant(key: String) -> bool:
	if key in ["tap", "hold"]:
		return tut_time < TUT_HINT_T and not lane_mode
	if key == "dry":
		return int(stats.get("fuel", 0)) >= 2
	return false


func _show_banner(text: String, important := false) -> void:
	# Bölümün yeniden denemesinde aynı tanıtım/ipucu yazısı ikinci kez çıkmaz (ödül yazıları hariç)
	if level_mode and text != "" and not _reward_text(text) and not _lvl_always(text):
		if lvl_retry and lvl_seen.has(text):
			return
		lvl_seen[text] = true
	# Aynı anda tek yazı: biri ekrandayken yenisi sıraya girer (en yenisi kalır)
	var now := Time.get_ticks_msec() / 1000.0
	# Dünya/bölüm kartı ekrandayken yazı üstüne binmesin: kart bitene kadar bekle
	if world_card != null and world_card.visible:
		var left: float = maxf(float(world_card._dur) - float(world_card._t), 0.0) + 0.1
		_banner_until = maxf(_banner_until, now + left)
	# Ekranda tek yazı: bir yazıdan sonra 4 sn boyunca yenisi gösterilmez (sıraya girmez, düşer)
	if not important and now < _banner_until + 4.0 and now >= _banner_until and banner_label.text != text:
		return
	if now < _banner_until and banner_label.text != text:
		if _banner_next == "":
			get_tree().create_timer(_banner_until - now + 0.05, true, false, true).timeout.connect(func() -> void:
				var nx := _banner_next
				_banner_next = ""
				if nx != "" and state == State.PLAYING:
					_show_banner(nx, true))
		_banner_next = text
		return
	_banner_until = now + 2.6
	banner_label.text = text
	banner_label.position.y = banner_y_for(fire.position.y if fire != null and state == State.PLAYING else -1000.0, view.y)
	_banner_below_goals()
	if _banner_tw != null and _banner_tw.is_valid():
		_banner_tw.kill()
	var tw := create_tween()
	_banner_tw = tw
	# Yazı hafifçe büyüyerek yerine oturur (geri yaylanma)
	banner_label.pivot_offset = banner_label.size * 0.5
	banner_label.scale = Vector2(0.82, 0.82)
	tw.set_parallel(true)
	tw.tween_property(banner_label, "modulate:a", 1.0, 0.25)
	tw.tween_property(banner_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_interval(2.0)
	tw.tween_property(banner_label, "modulate:a", 0.0, 0.5)
	_relayout_notes()


func _update_tutorial(delta: float) -> void:
	if progress.tutorial_done:
		return
	tut_time += delta
	if lane_mode:
		# Şerit koşusu: iki hamle öğretilir, ısı/odun ipuçları yok
		if tut_time > 0.3:
			_tutorial("lane", tr("Yukarı ya da aşağı kaydır: şerit değiştir"))
		if tut_time > 6.0:
			_tutorial("dashl", tr("Sağa kaydır: atıl, kütükleri yak"))
		return
	if tut_time > 0.3:
		_tutorial("tap", tr("Dokun: küçük sıçrama"))
	if tut_time > 4.5:
		_tutorial("hold", tr("Basılı tut: güçlü yükseliş"))
	if temp < temp_max * 0.45:
		_tutorial("cold", tr("Sıcaklık düşüyor! Kuru odun topla"))
	for w in woods:
		if w.position.x < view.x - 40.0:
			if w.wet:
				_tutorial("wet", tr("Islak odun az ısıtır ama çok puan verir"))
			elif w.fuel == WoodScript.Fuel.COAL or w.fuel == WoodScript.Fuel.RESIN:
				_tutorial("rare", tr("Nadir yakıt! Kömür ve reçine çok ısıtır"))
			else:
				_tutorial("dry", tr("Odunları topla, ısın"))
	for pu in powerups:
		if pu.position.x < view.x - 40.0:
			_tutorial("power", tr("Güçlendirici! Topla"))
	for h in hazards:
		if h.position.x < view.x:
			match h.kind:
				HazardScript.Kind.RAIN:
					_tutorial("rain", tr("Yağmur seni hızla soğutur, çabuk geç"))
				HazardScript.Kind.WIND:
					_tutorial("wind", tr("Rüzgâr seni okun yönüne savurur"))
				HazardScript.Kind.COLD:
					_tutorial("ice", tr("Buz kristalinden uzak dur!"))
				HazardScript.Kind.MOTH:
					pass


func _revive_with_ad() -> void:
	ad_revive_used = true
	progress.ad_shown()
	awaiting_revive = false
	revive_box.hide()
	services.show_rewarded_ad("revive")


func _use_revive_item() -> void:
	if level_mode and free_revive_left > 0:
		free_revive_left -= 1
		_revive()
		temp = minf(progress.free_revive_heat(), temp_max)
		return
	if progress.use_revive():
		_revive()


var _blaze_cut := false


func _revive() -> void:
	Engine.time_scale = 1.0
	crashlog.note("devam etti")
	pause_btn.show()
	# 2.13: önceki sönüşün nedeni sonraki sönüşe taşınmasın; kesilen Alev Koşusu yeniden başlasın
	death_cause = ""
	last_hit = ""
	last_hit_t = 99.0
	if _blaze_cut:
		blaze_done = false
		_blaze_cut = false
	revived = true
	awaiting_revive = false
	revive_box.hide()
	center_label.hide()
	hint_label.hide()
	if qd_shown:
		# Sade sönüş ekranından devam: ekranı kapat, skor ve duyurular geri gelsin
		qd_shown = false
		result_panel.hide()
		menu_btn.hide()
		retry_btn.hide()
		qd_tap.hide()
		score_label.show()
		banner_label.show()
	for h in hazards:
		h.queue_free()
	hazards.clear()
	_clear_fields()
	hazard_timer = 3.0
	# Devam edince ekrandaki kayalar ve halkalar da temizlenir (güneş parçaları kalır)
	if segments != null:
		segments.pillars.clear()
		segments.rings.clear()
		segments.queue_redraw()
	gate_iframe = 1.0
	state = State.PLAYING
	fire.reset()
	fire.set_skin(skin)
	fire.reignite()
	fire.position = Vector2(fire_home_x, view.y * 0.45)
	vel = Vector2.ZERO
	temp = minf(60.0, temp_max)
	fire.do_flare()
	sfx.play("pickup", 0.0, 0.0)
	_popup(fire.position + Vector2(-60, -110), tr("Yeniden alevlendin!"), Color(1.0, 0.85, 0.5))


func _on_ad_finished(placement: String, rewarded: bool) -> void:
	Analytics.event(Analytics.AD_WATCH, {"placement": placement, "rewarded": rewarded})
	if placement == "revive":
		if rewarded and state == State.DEAD:
			_revive()
		elif state == State.DEAD:
			_finalize_run()
	elif placement == "inter":
		var nxt := _after_inter
		_after_inter = ""
		if state == State.DEAD:
			if nxt == "retry":
				_retry()
			else:
				_enter_ready()
				_consent_gate()
				_maybe_ask_notify()
	elif placement == "world":
		if rewarded and state == State.READY and _pending_world > 0:
			_start_from_world(_pending_world)
		_pending_world = 0
	elif placement == "heart":
		if rewarded and progress.reward_heart_ad():
			sfx.play("pickup", 0.0, 0.0)
		if hearts_box.visible:
			_update_hearts_box()
		_refresh_ready_text()
	elif placement == "double":
		_finish_double(rewarded)
	elif placement == "dchest":
		if rewarded:
			var line := progress.double_dchest()
			if line != "":
				sfx.play("pickup", 0.0, 0.0)
				menu.dchest_msg = tr("Sandık 2 kat açıldı: %s") % line
		menu.refresh()
		menu.update_dots()
		_refresh_ready_text()
	elif placement == "kor" and rewarded:
		progress.reward_kor_ad()
		menu.refresh()
		_refresh_ready_text()


func _on_purchase_finished(product_id: String, ok: bool) -> void:
	if ok:
		progress.grant_iap(product_id)
		sfx.play("pickup", 0.0, 0.0)
	menu.refresh()
	_refresh_ready_text()


## Seri çarpanı: 5 toplamada bir artar, en çok x4
func combo_mult() -> int:
	return mini(4, 1 + combo / 5)


func _score() -> int:
	return maxi(0, int(meters - start_m)) + bonus + int(power_pts)


## Isı kademesi: 3 = ALEV (%70+), 2 = %40-70, 1 = altı. Isı = güç kapalıysa 0
func power_tier() -> int:
	if not heat_power or lane_mode:
		return 0
	var f := temp / maxf(temp_max, 1.0)
	return 3 if f >= POWER_HI else (2 if f >= POWER_MID else 1)


## Mesafe puanı çarpanı: kademe x1/x2/x3, atılımda ayrıca x2
func score_mult() -> float:
	var t := power_tier()
	if t == 0:
		return _blaze_mult()
	return float(t) * (BOOST_SCORE if boost_t > 0.0 else 1.0) * _blaze_mult()


## Alev Koşusunda puan x2
func _blaze_mult() -> float:
	return 2.0 if blaze_on else 1.0


## Atılım dünya hızını artırır (sonda yumuşak biter)
func _boost_k() -> float:
	var surge := 1.0 + SKIM_SURGE * clampf(skim_surge_t / SKIM_SURGE_T, 0.0, 1.0)
	if boost_t <= 0.0:
		return surge
	return surge * lerpf(1.0, BOOST_SPEED, clampf(boost_t / 0.3, 0.0, 1.0))


## Isı = güç modunda kendiliğinden soğuma azalır (sınırlı ısı bölümü hariç: orada soğuma bölümün kendisi)
func _power_decay() -> float:
	if not heat_power or lane_mode or (level_mode and level_type == "coldrun"):
		return 1.0
	return POWER_DECAY


func boost_cost() -> float:
	var c := temp_max * BOOST_COST
	if CompanionScript.val_if(companion.kind, comp_lv, "dash") > 0.0:
		c *= 0.5
	return maxf(0.0, c - (2.0 if skin == 3 else 0.0))


func can_boost() -> bool:
	return heat_power and not lane_mode and boost_t <= 0.0 and dash_cd <= 0.0 and temp > temp_max * BOOST_MIN


# ---------------------------------------------------------------- girdi

func _unhandled_input(event: InputEvent) -> void:
	# Çoklu dokunuş: ilk parmak fare olayı olarak gelir; ikinci parmakla dokunmak da sıçratır
	# (iki başparmakla hızlı dokunanlar dokunuş kaçırmasın)
	var st := event as InputEventScreenTouch
	if st != null and st.index > 0 and st.pressed and state == State.PLAYING and not paused and not _on_hud_button(st.position):
		_tap()
		pressing = false
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			if state == State.READY:
				var slot := picker.slot_at(mb.position)
				if slot >= 0:
					_pick_skin(slot)
					return
			_on_press()
			_press_pos = mb.position
			_press_ms = Time.get_ticks_msec()
			_swiped = false
		else:
			# Şerit koşusunda kısa dokunuş: alevin üstüne dokunursan yukarı, altına dokunursan aşağı
			if lane_mode and state == State.PLAYING and not paused and not _swiped and pressing and Time.get_ticks_msec() - _press_ms < 300 and not _on_hud_button(mb.position):
				_lane_move(-1 if mb.position.y < fire.position.y else 1)
			_on_release()
		return
	# Sağa hızlı kaydırma: atılma
	var mm := event as InputEventMouseMotion
	if mm != null and pressing and not _swiped and state == State.PLAYING and lane_mode and not paused:
		var dy := mm.position.y - _press_pos.y
		if mm.position.x - _press_pos.x > 70.0 and Time.get_ticks_msec() - _press_ms < 350:
			_swiped = true
			_dash()
		elif absf(dy) > 55.0 and Time.get_ticks_msec() - _press_ms < 400:
			_swiped = true
			_lane_move(-1 if dy < 0.0 else 1)
		return
	if mm != null and pressing and not _swiped and state == State.PLAYING:
		if mm.position.x - _press_pos.x > 80.0 and Time.get_ticks_msec() - _press_ms < 350:
			_swiped = true
			_dash()
		elif mm.position.y - _press_pos.y > 80.0 and Time.get_ticks_msec() - _press_ms < 350:
			_swiped = true
			_dive()
		return
	var key := event as InputEventKey
	if key != null and lane_mode and key.pressed and not key.echo and state == State.PLAYING and (key.keycode == KEY_UP or key.keycode == KEY_DOWN):
		_lane_move(-1 if key.keycode == KEY_UP else 1)
		return
	if key != null and key.keycode == KEY_D and key.pressed and not key.echo and state == State.PLAYING:
		_dash()
		return
	if key != null and key.keycode == KEY_S and key.pressed and not key.echo and state == State.PLAYING:
		_dive()
		return
	if key != null and key.keycode == KEY_SPACE and not key.echo:
		if key.pressed:
			_on_press()
		else:
			_on_release()


func _on_press() -> void:
	if (hearts_box != null and hearts_box.visible) or menu.is_open() or paused or spirit != null or (share_card != null and is_instance_valid(share_card)):
		return
	match state:
		State.READY:
			daily_run = false
			# Şerit koşusu: ekrana dokunmak da sıradaki macera bölümünü başlatır
			if LANE_RUN and pending_level < 0 and not autoplay:
				_start_level(progress.level_next())
				return
			# İlk turlarda ekrana dokunmak da OYNA ile aynı: maceranın sıradaki bölümü.
			# Yeni oyuncu hedefsiz serbest uçuşa düşmesin (serbest uçuş düğmesi o sırada gizli)
			if (_first_runs_simple() or not progress.feature_open("free")) and pending_level < 0 and not autoplay:
				_start_level(progress.level_next())
				return
			_launch()
		State.PLAYING:
			_tap()
		State.DEAD:
			if level_adv_t > 0.0:
				if dead_time > 0.6 and not _double_wait:
					_advance_level()
			elif awaiting_revive:
				if QUICK_RETRY:
					if dead_time > DEATH_BEAT and not services.is_busy():
						_retry()   # devam teklifini geç, hemen yeniden dene
				elif dead_time > 0.8 and not services.is_busy():
					_finalize_run()
			elif dead_time > (DEATH_BEAT if QUICK_RETRY else 0.8):
				_retry()


## Anında yeni tur: menüye uğramadan
func _retry() -> void:
	if state != State.DEAD or services.is_busy():
		return
	if awaiting_revive:
		if not QUICK_RETRY:
			return
		_finalize_run()   # devam teklifi geçildi: tur sonucu (kalp, ilerleme) şimdi işlenir
	# "retry" ayrı olay değil: replay olayı bölüm numarasını da taşır (serbest uçuşta 0)
	Analytics.event(Analytics.REPLAY, {"meters": maxi(0, int(meters - start_m)), "level": level_g + 1 if level_mode else 0})
	if _maybe_interstitial("retry"):
		return
	var was_daily := daily_run
	var was_endless := endless
	var was_level := level_g if level_mode else -1
	var from_cp := was_level >= 0 and cp_ready_g == was_level
	_enter_ready()
	if was_level >= 0 and not from_cp and not progress.free_retry(was_level) and _hearts_block(was_level):
		_show_hearts_box(was_level)
	elif was_level >= 0:
		pending_level = was_level
		cp_pending = from_cp
		entry_retry = true
		quick_retry = QUICK_RETRY
		_start()
	elif was_daily:
		_start_daily()
	elif was_endless:
		# Sonsuz gece: kalkış animasyonu beklenmez, hemen yeniden
		endless = true
		menu.close()
		quick_retry = QUICK_RETRY
		_start()
	else:
		quick_retry = QUICK_RETRY
		_start()


func _pick_skin(i: int) -> void:
	if not picker.is_unlocked(i):
		_vibrate(30)
		if i == ProgressScript.STREAK_SKIN:
			menu.open_panel("streak")
		elif i == ProgressScript.STAR_SKIN:
			menu.open_panel("worlds")
		return
	skin = i
	picker.selected = i
	fire.set_skin(i)
	fire.do_flare()
	sfx.play("flare", -8.0)
	progress.skin = i
	progress.save()


func _on_release() -> void:
	# Basılı tutup bırakınca fazla yükselme kırpılır: yükseklik parmakla hassas ayarlanır
	if pressing and press_time > HOLD_DELAY and vel.y < -HOLD_RELEASE_VY:
		vel.y = -HOLD_RELEASE_VY + (vel.y + HOLD_RELEASE_VY) * HOLD_RELEASE_KEEP
	pressing = false


## Duraklat ve güneş patlaması düğmelerinin üstüne yapılan dokunuş oyunu sıçratmaz
func _on_hud_button(p: Vector2) -> bool:
	for b: Control in [pause_btn, sun_btn, boost_btn]:
		if b != null and b.visible and b.get_global_rect().grow(12.0).has_point(p):
			return true
	return false


func _tap() -> void:
	run_intro_t = 0.0
	if lane_mode:
		pressing = true
		press_time = 0.0
		return
	if state == State.PLAYING:
		var pk := perfect.check(fire.position.y, ground_y - 30.0, vel.y, ground_t >= 0.0) * int(ProgressScript.wk("perfect"))
		if pk > 0:
			progress.kor += pk
			progress.kor_lifetime += pk
			stats["perfect"] = perfect.count
			_popup(fire.position + Vector2(-80, -120), tr("Kusursuz! +%d Kor") % pk, Color(1.0, 0.9, 0.45))
			_burst(fire.position + Vector2(0, 24), Color(1.0, 0.85, 0.4, 0.9), 14, 180.0)
			sfx.play("chime", -8.0, 0.05)
	pressing = true
	press_time = 0.0
	# Fıskiye fırlatması: kısa kontrol kilidi (dokunuş ne frenler ne iter)
	if geyser_lock_t > 0.0 and state == State.PLAYING:
		return
	# Zaten daha hızlı yükseliyorsa dokunuş frenlemez
	vel.y = minf(vel.y, -TAP_IMPULSE * tap_mult)
	vel.x += TAP_PUSH_X
	temp = maxf(0.0, temp - TAP_COST)
	fire.do_flare()
	fire.kick(5.5)
	sfx.play("tap", -8.0, 0.15)


func _take_shots(delta: float) -> void:
	_shot_t += delta
	if _shot_i < SHOT_TIMES.size() and _shot_t >= float(SHOT_TIMES[_shot_i]):
		var img := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute("user://shots")
		var name := ("fin_%d.png" if finale_test else ("tab_%d.png" if OS.get_cmdline_user_args().has("--tab") else "kul_%d.png")) % _shot_i
		img.save_png("user://shots/" + name)
		print("SHOT ", name)
		_shot_i += 1
	if _shot_t > 60.0:
		get_tree().quit()


func _autoplay_step() -> void:
	if shots_mode and menu.is_open():
		# Ateş serisi paneli: ayrı bir görüntü al, sonra kapat
		_shot_t += get_process_delta_time()
		if _shot_t > 0.8:
			var img := get_viewport().get_texture().get_image()
			DirAccess.make_dir_recursive_absolute("user://shots")
			img.save_png("user://shots/streak_f.png" if finale_test else ("user://shots/streak_tab.png" if OS.get_cmdline_user_args().has("--tab") else "user://shots/streak.png"))
			print("SHOT streak.png")
			menu.close()
			_shot_t = 0.0
		return
	if shots_mode:
		_take_shots(get_process_delta_time())
	if state == State.FINALE:
		if finale != null and finale._t > FinaleScript.END_T + 1.5:
			finale._finish()
		return
	match state:
		State.READY:
			if shots_mode and _shot_t < 2.0:
				return
			_on_press()
			_on_release()
		State.PLAYING:
			if sun_charge >= SUN_CHARGE_NEED and (hazards.size() > 0 or boss_t > 0.0):
				_sun_blast()
			if heat_power and not lane_mode:
				if (temp > temp_max * 0.8 and _bot_path_clear()) or (chase_t > 0.0 and fire.position.x < chase.edge_x + 90.0 and can_boost()):
					_boost()
			elif randf() < 0.01 or (chase_t > 0.0 and fire.position.x < chase.edge_x + 90.0):
				_dash()
			if lane_mode:
				_lane_bot()
				return
			var ty := _obstacle_target_y()
			if boss_t > 0.0 or boss_fx.active:
				var bty := boss_fx.bot_target_y(fire.position)
				if bty > 0.0:
					ty = bty
			if ty <= 0.0:
				ty = segments.next_target_y(fire.position.x)
			if ty <= 0.0:
				ty = _field_target_y()
			if ty <= 0.0 and level_mode and (level_type == "collect" or level_type == "coldrun"):
				ty = _ember_target_y()
			if ty > 0.0:
				if fire.position.y > ty + 20.0 and vel.y > -60.0:
					_on_press()
					_on_release()
			elif fire.position.y > view.y * 0.55 and vel.y > 0.0:
				_on_press()
				_on_release()
			# 2. turdan sonra 1000 m'ye kadar sönmez: temaların hepsi denenmiş olur
			# Test oyuncusu 1000 m'ye kadar sönmez: biyomlar, kamp ateşleri, bayrak denenmiş olur
			if (meters < 1000.0 or finale_test) and temp < 25.0:
				temp = 60.0
			if (meters < 1000.0 or finale_test) and fire.position.y > ground_y - 120.0:
				vel.y = -400.0
			# Görüntü modu: son görüntüden sonra sön, sonuç ekranı da çekilsin
			if shots_mode and not finale_test and _shot_i >= SHOT_TIMES.size() and _shot_t > 53.0:
				revived = true
				death_cause = "cold"
				temp = 0.0
		State.DEAD:
			if shots_mode and not _result_shot and dead_time > 0.9 and not awaiting_revive:
				# Sonuç ekranının görüntüsü (düzen kontrolü)
				_result_shot = true
				var img := get_viewport().get_texture().get_image()
				DirAccess.make_dir_recursive_absolute("user://shots")
				var rname := "result_f.png" if finale_test else ("result_tab.png" if OS.get_cmdline_user_args().has("--tab") else "result.png")
				img.save_png("user://shots/" + rname)
				print("SHOT ", rname)
			if dead_time > 1.0 and not awaiting_revive and level_adv_t <= 0.0:
				_autoplay_runs += 1
				print("AUTOPLAY run over: score=%d meters=%d theme=%s" % [_score(), int(meters), backdrop.current_name()])
				_on_press()


## 2.13: Android Geri tuşu oyunu artık birden kapatmaz (project.godot quit_on_go_back=false).
## Oyunda: durdurur / devam ettirir. Menü paneli açıksa: kapatır. Değilse: 2 sn içinde ikinci basış çıkar.
var _back_quit_ms := -100000


func _on_back() -> void:
	if state == State.PLAYING:
		_set_paused(not paused)
		return
	if menu != null and menu.is_open():
		menu.close()
		return
	var now := Time.get_ticks_msec()
	if now - _back_quit_ms < 2000:
		crashlog.note("geri: çıkış")
		if progress != null and not autoplay:
			progress.save()
		get_tree().quit()
		return
	_back_quit_ms = now
	_popup(Vector2(view.x * 0.5, view.y * 0.5), tr("Çıkmak için tekrar Geri'ye bas"), Color(1.0, 0.92, 0.8))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		Analytics.end_session()
		# Uygulama arka plana giderse ya da kapanırsa tur içinde kazanılan Kor kaybolmasın
		if progress != null and not autoplay:
			progress.save()
			# Günde en fazla bir hatırlatma: öncekini sil, ~22 saat sonrasına bir tane kur
			if notify != null:
				notify.on_background()
	# 2.08: geri dönüşte bildirim eklentisi çağrılmaz (Vivo/Android 16'da geri dönüşten hemen sonra
	# SIGABRT çökmesi vardı). Bekleyen hatırlatma bir sonraki arka plana çıkışta zaten silinip yeniden kurulur.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pressing = false
		if crashlog != null:
			crashlog.note("odak kaybı %d" % what)
		if state == State.PLAYING and pause_btn != null and not autoplay:
			_set_paused(true)


# ---------------------------------------------------------------- döngü

func _process(delta: float) -> void:
	_auto_gfx_tick()
	backdrop.menu_moon = title_logo != null and title_logo.visible and title_logo.modulate.a > 0.5
	delta = minf(delta, MAX_FRAME_DT)
	if state != State.PLAYING and thrill_label != null and thrill_label.text != "":
		thrill_label.text = ""
	if autoplay:
		_autoplay_step()
	match state:
		State.READY:
			ready_t += delta
			# Kalp sayacı saniyede bir yenilenir
			_hearts_tick -= delta
			if _hearts_tick <= 0.0:
				_hearts_tick = 1.0
				if hearts_box.visible:
					_update_hearts_box()
			_update_heart_row()
			# Ana ekranda ateş büyük ve ortada, yavaşça süzülür
			fire.position = Vector2(view.x * 0.5, view.y * 0.56 + sin(ready_t * 2.0) * 14.0)
			fire.scale = fire.scale.lerp(Vector2.ONE * READY_FIRE_SCALE, minf(1.0, delta * 4.0))
			fire.heat = 1.0
			fire.fear = 0.0
			# Ana ekranda alev etrafına bakınır
			fire.look = Vector2(sin(ready_t * 0.7) * 0.9 + sin(ready_t * 1.9) * 0.3, sin(ready_t * 0.45) * 0.6)
			backdrop.scroll(50.0 * delta)
			comp_talk_t -= delta
			# İlk açılışlarda ekranda "Başlamak için dokun" yazısı var: balon onun üstüne binmesin
			if comp_talk_t <= 0.0 and not menu.is_open() and not launching and int(progress.life["runs"]) >= FIRST_RUNS_SIMPLE:
				comp_talk_t = randf_range(10.0, 14.0)
				var lines := [tr("Güneş Ocağı'na ulaşırsak gece biter."), tr("Nine'nin ocağı bizi bekliyor."), tr("Sönme, seni bekliyorum.")]
				companion.say(lines[randi() % lines.size()])
				companion.react(1, 0.8)
		State.PLAYING:
			if not paused and spirit == null and card_ui == null:
				_update_play(delta)
				if run_intro_t <= 0.0:
					_update_tutorial(delta)
		State.DEAD:
			dead_time += delta
			if level_adv_t > 0.0:
				# Bölüm bitti: alev süzülerek uçmaya devam eder, kart kapanınca sıradaki bölüm
				if not _double_wait:
					level_adv_t -= delta
				_scroll(delta, speed * 0.45)
				fire.position.y = lerpf(fire.position.y, view.y * 0.46 + sin(dead_time * 2.4) * 18.0, minf(1.0, delta * 2.5))
				if level_adv_t <= 0.0:
					_advance_level()
			else:
				if awaiting_revive and QUICK_RETRY:
					if not qd_shown and dead_time >= DEATH_BEAT:
						_show_quick_death()
					# Geri sayım yok; yalnızca otomatik oyuncu (testler) bekleyip devam eder
					if autoplay and not services.is_busy():
						revive_timer -= delta
						if revive_timer <= 0.0:
							_finalize_run()
				elif awaiting_revive and not services.is_busy():
					revive_timer -= delta
					revive_label.text = tr("Devam etmek ister misin? %d") % int(ceilf(revive_timer))
					revive_bar.value = maxf(revive_timer, 0.0)
					if revive_timer <= 0.0:
						_finalize_run()
				_scroll(delta, speed * maxf(0.0, 1.0 - dead_time * 1.5))

	if state != State.PLAYING:
		fire.dive = false
		fire.edge_top = 0.0
		fire.edge_bot = 0.0
	if result_panel.visible and result_panel.size.y > result_panel.get_combined_minimum_size().y + 1.0:
		_fit_result_panel()
	shake = maxf(0.0, shake - delta * 3.0)
	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * (14.0 if bool(progress.settings["shake"]) else 0.0)
	# Kamera yakınlaşması: alevin çevresine doğru hafifçe büyür, sonra geri döner
	zoom_kick = maxf(0.0, zoom_kick - delta * 0.12)
	var z := 1.0 + zoom_kick
	world.scale = Vector2(z, z)
	world.position += fire.position * (1.0 - z)
	backdrop.position = world.position * 0.5
	backdrop.light_pos = fire.position
	backdrop.light_heat = fire.heat * fire.shrink
	fg.light_x = fire.position.x
	var sk := 0.0
	if state == State.PLAYING and not paused and card_ui == null and spirit == null:
		sk = maxf(1.0 if (dash_t > 0.0 or boost_t > 0.0) else 0.0, maxf(0.6 if fever_t > 0.0 else 0.0, clampf((speed - 400.0) / 150.0, 0.0, 0.45)))
	if blaze_on and state == State.PLAYING:
		sk = maxf(sk, 0.85)
	juice.speed_k = lerpf(juice.speed_k, sk, minf(1.0, delta * 6.0))
	fg.light_y = fire.position.y
	fg.heat = fire.heat * fire.shrink if state != State.READY else 0.6
	fg.tint = backdrop._col("ground")
	hud.temp = temp
	hud.playing = state == State.PLAYING
	if sun_btn != null:
		sun_btn.visible = state == State.PLAYING and pause_btn.visible and not paused and _sun_unlocked()
		sun_btn.charge = sun_charge / SUN_CHARGE_NEED
	if boost_btn != null:
		boost_btn.visible = heat_power and not lane_mode and state == State.PLAYING and pause_btn.visible and not paused
		boost_btn.heat = temp / maxf(temp_max, 1.0)
		boost_btn.ready_ok = can_boost()
		boost_btn.active = clampf(boost_t / BOOST_TIME, 0.0, 1.0)
	hud.power_tier = power_tier()
	hud.boost_k = clampf(boost_t / BOOST_TIME, 0.0, 1.0)
	hud.level = fire.level
	if level_mode and state == State.PLAYING and level_len > 0.0:
		hud.prog = (meters - start_m) / level_len
		hud.marks = [[0.25, level_shards >= 1], [0.55, level_shards >= 2], [0.85, level_shards >= 3]]
	else:
		hud.prog = -1.0
	# Patron çubuğu: kalan süre patronun canı gibi azalır
	if state == State.PLAYING and boss_t > 0.0 and boss_fx.active:
		var bl := AYAZ_LEN if boss_fx.max_hp > 0 else BOSS_LEN
		hud.boss_frac = clampf(boss_t / bl, 0.0, 1.0) if boss_fx.max_hp <= 0 else float(boss_fx.hp) / float(maxi(boss_fx.max_hp, 1))
		hud.boss_name = tr(str(boss_fx.BOSSES[boss_fx.kind]["name"]))
		hud.boss_col = boss_fx.BOSSES[boss_fx.kind]["col"]
		hud.boss_phase = boss_fx.phase
		hud.boss_intro = boss_fx.in_intro()
	else:
		hud.boss_frac = -1.0
	companion.target = fire.position
	ground_glow.active = state == State.PLAYING
	ground_glow.fire_pos = fire.position
	ground_glow.ground_y = ground_y
	ground_glow.heat = fire.heat
	companion.on_menu = state == State.READY
	# Ruh turda görünmez (ana ekranın maskotu); yalnızca yeteneği tetiklenince kısa bir an belirir
	companion.visible = state == State.READY or (state == State.PLAYING and companion.run_visible())
	# Ana menüde ısı çubuğu ve derece görünmez; sadece oyunda
	# Sönünce (dirilme sorusu ve sonuç ekranı) çubuk yumuşakça kaybolur, yeniden denemede geri gelir
	var hud_a := 0.0 if state == State.DEAD else 1.0
	hud.modulate.a = move_toward(hud.modulate.a, hud_a, minf(1.0, delta * 3.0))
	hud.visible = state != State.READY and hud.modulate.a > 0.01
	temp_label.visible = false  # derece artık enerji çubuğunun içinde
	_update_atmosphere(delta)
	var camp_near := 0.0
	for c in campfires:
		camp_near = maxf(camp_near, 1.0 - clampf(absf(c.position.x - fire.position.x) / 500.0, 0.0, 1.0))
	sfx.crackle_level = 0.0 if state == State.DEAD else clampf(0.35 + fire.heat * 0.65 + camp_near * 0.8, 0.0, 1.4)
	sfx.wind_level = clampf(wind_now.length() / WIND_MAX, 0.0, 1.0) if state == State.PLAYING else 0.0
	sfx.rain_level = 1.0 if in_rain and state == State.PLAYING else 0.0
	temp_label.text = "%d°" % int(ceilf(temp))
	if state != State.READY:
		score_label.text = str(_score())
	_update_obj_line()
	_update_goals_hud(delta)
	_hud_avoid_flame(delta)
	_sync_scrim(delta)


## Sonuç paneli açıkken arka plan yumuşakça kararır (panel kapanınca hemen kalkar)
func _sync_scrim(delta: float) -> void:
	if death_scrim == null or result_panel == null:
		return
	var on := result_panel.visible and state == State.DEAD
	if not on:
		death_scrim.hide()
		death_scrim.modulate.a = 0.0
		return
	death_scrim.size = view
	if not death_scrim.visible:
		# Panelin ve tüm sonuç düğmelerinin arkasında kalsın
		var lo := result_panel.get_index()
		for n: Node in [revive_box, retry_btn, menu_btn]:
			if n != null and n.get_parent() == ui_layer:
				lo = mini(lo, n.get_index())
		if death_scrim.get_index() > lo:
			ui_layer.move_child(death_scrim, lo)
	death_scrim.show()
	death_scrim.modulate.a = move_toward(death_scrim.modulate.a, 1.0, delta * 3.0)


func _update_play(delta: float) -> void:
	if lane_mode:
		_lane_update(delta)
		return
	_temp_frame0 = temp
	# Hız ve zorluk mesafeyle artar
	speed = (SPEED_START + (SPEED_MAX - SPEED_START) * pow(_diff(), 0.8)) * ProgressScript.wk("speed")
	if level_mode:
		# Bölüm içinde tempo yükselir: başta +%10, bitişe doğru +%25
		speed *= 1.1 + 0.15 * clampf((meters - start_m) / maxf(level_len, 1.0), 0.0, 1.0)
		if level_twist == "tailwind":
			speed *= TAILWIND_SPEED
		if level_type == "race":
			race_boost = move_toward(race_boost, 0.0, 0.04 * delta)
			speed *= RACE_SPEED + race_boost
		if run_intro_t <= 0.0 and state == State.PLAYING:
			level_time += delta
			level_try_t += delta
	if level_mode and level_final:
		speed *= FINAL_SPEED
	_update_rescue()
	if pw_time["slow"] > 0.0:
		speed *= 0.55
	for k in pw_time.keys():
		pw_time[k] = maxf(0.0, float(pw_time[k]) - delta)
	resin_timer = maxf(0.0, resin_timer - delta)
	_update_new_fuels(delta)
	dash_t = maxf(0.0, dash_t - delta)
	boost_t = maxf(0.0, boost_t - delta)
	boost_no_t = maxf(0.0, boost_no_t - delta)
	skim_surge_t = maxf(0.0, skim_surge_t - delta)
	skim_step_t = maxf(0.0, skim_step_t - delta)
	# Güçlendirici ve hareket görselleri
	fire.shield_t = float(pw_time["shield"])
	fire.magnet_t = float(pw_time["magnet"])
	fire.tier = power_tier()
	fire.boost = clampf(boost_t / 0.3, 0.0, 1.0)
	ghosts.feed(delta, dash_t > 0.0 or dive_t > 0.0 or boost_t > 0.0, fire.position, fire.scale.x, Color(fire.SKINS[skin]["outer"]))
	perfect.tick(delta)
	run_seconds += delta
	dash_cd = maxf(0.0, dash_cd - delta)
	dive_cd = maxf(0.0, dive_cd - delta)
	dive_t = maxf(0.0, dive_t - delta)
	last_save_cd = maxf(0.0, last_save_cd - delta)
	gate_iframe = maxf(0.0, gate_iframe - delta)
	if not dash_announced and level_mode and level_g > 3:
		dash_announced = true   # hamle ilk bölümlerde öğretildi, her bölüm başında tekrar etmez
	if heat_power and not lane_mode:
		dash_announced = true   # eski atılma yazısı yerine alev atılımı ipucu
		_power_hint()
	if not dash_announced and meters - start_m > 70.0:
		dash_announced = true
		_show_banner(tr("Yeni hamle: sağa hızlı kaydır, atıl!\nIsı harcar, kısa süre buzdan etkilenmezsin"))
	if fever_t > 0.0:
		fever_t = maxf(0.0, fever_t - delta)
		var fk := clampf(fever_t, 0.0, 1.0)
		fire.modulate = Color(1.0 + 0.45 * fk, 1.0 + 0.3 * fk, 1.0 + 0.15 * fk)
		if fever_t <= 0.0:
			fire.modulate = Color.WHITE
	if combo >= 10:
		_earn_star(cur_world, "b")
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
	combo_label.text = (tr("Seri %d  x%d") % [combo, combo_mult()]) if combo >= 3 else ""
	# Heyecan serisi skorun altında ortalı: ortadaki duyurularla çakışmaz
	if thrill >= 3:
		var tl := [tr("Hızlanıyorsun!"), tr("Alev gibi!"), tr("DURDURULAMAZ!")]
		thrill_label.text = "%s  x%d" % [tl[thrill - 3], thrill]
		thrill_label.modulate.a = clampf(thrill_t / 0.8, 0.0, 1.0)
	else:
		thrill_label.text = ""
	combo_label.modulate.a = clampf(combo_timer / 0.8, 0.3, 1.0)
	var decay := DECAY_BASE + DECAY_RANGE * _diff()
	var theme_decay: float = backdrop.current()["decay"]
	if run_intro_t > 0.0:
		run_intro_t = maxf(0.0, run_intro_t - delta)
	elif resin_timer <= 0.0:
		temp -= decay * ProgressScript.wk("decay") * progress.decay_mult() * theme_decay * biome_rules.decay_mult() * _newbie_mult() * _assist_decay() * _early_mult() * RunCards.mult(cards, "decay") * delta * (1.15 if night_event == "frost" else 1.0) * _power_decay()

	_update_fields(delta)
	_update_obstacles()
	# Engel bölgeleri
	in_rain = false
	var wind_target := Vector2.ZERO
	var smashed: Array = []
	for h in hazards:
		if h.kind == HazardScript.Kind.MOTH:
			h.target_y = fire.position.y
		_check_near_miss(h)
		if not h.contains(fire.position):
			continue
		if (boost_t > 0.0 or blaze_on) and _soft_hazard(h):
			if not h.get_meta("smashed", false):
				h.set_meta("smashed", true)
				h.used = true
				smashed.append(h)
			continue
		if dash_t > 0.0 and (h.kind == HazardScript.Kind.COLD or h.kind == HazardScript.Kind.MOTH or h.kind == HazardScript.Kind.ICICLE):
			continue
		match h.kind:
			HazardScript.Kind.RAIN:
				in_rain = true
				if last_hit_t > 1.0:
					# Bir yağmur bandı yıldız hedefinde tek hasar sayılır
					_hurt("rain", false)
					h.set_meta("hurt", true)
			HazardScript.Kind.LEDGE:
				# Dikenli dala çarpınca geri seker
				if h.used:
					continue
				h.used = true
				temp -= LEDGE_HIT
				world_hit = true
				_hurt("ledge")
				vel.y = -420.0 if fire.position.y < h.position.y else 380.0
				shake = 0.35
				hud.flash = 1.0
				_popup(fire.position, "-%d°" % int(LEDGE_HIT), Color(1.0, 0.6, 0.5))
				_burst(fire.position, Color(0.6, 0.4, 0.3, 0.9), 18, 200.0)
				sfx.play("hiss", -4.0)
				_vibrate(50)
			HazardScript.Kind.GAS:
				h.used = true
				temp = minf(temp_max, temp + GAS_HEAT)
				bonus += 20
				vel = Vector2(randf_range(-260.0, 260.0), -GAS_KICK)
				shake = 0.4
				fire.do_flare()
				fire.pulse_ring(Color(0.6, 1.0, 0.45))
				_popup(fire.position, "+%d°" % int(GAS_HEAT), Color(0.7, 1.0, 0.55))
				_burst(h.position, Color(0.6, 1.0, 0.45, 0.95), 34, 340.0)
				sfx.play("flare", 0.0, 0.0)
				_vibrate(50)
			HazardScript.Kind.THERMAL:
				wind_target += Vector2(0, -1) * THERMAL_LIFT
				temp = minf(temp_max, temp + THERMAL_HEAT * delta)
			HazardScript.Kind.WIND:
				wind_target += h.dir * h.strength * progress.wind_mult() * (0.5 if calm else 1.0)
			HazardScript.Kind.COLD:
				h.used = true
				if _shield_blocks(h.position):
					continue
				var cold_dmg := COLD_HIT * _cold_mult() * _ice_mult()
				temp -= cold_dmg
				world_hit = true
				_hurt("ice")
				shake = 0.45
				juice.flash(Color(0.6, 0.85, 1.0), 0.3, 0.25)
				_hitstop(0.07)
				fire.chill()
				hud.flash = 1.0
				_popup(fire.position, "-%d°" % int(cold_dmg), Color(0.65, 0.85, 1.0))
				_burst(fire.position, Color(0.8, 0.92, 1.0, 0.9))
				sfx.play("cold", -2.0)
				_vibrate(70)
			HazardScript.Kind.ICICLE:
				h.used = true
				if _shield_blocks(h.position):
					continue
				var ice_dmg := ICICLE_HIT * _cold_mult() * (1.0 if h.stone else _ice_mult())
				temp -= ice_dmg
				world_hit = true
				_hurt("ice")
				vel.y += 320.0
				shake = 0.45
				juice.flash(Color(0.75, 0.9, 1.0), 0.3, 0.25)
				_hitstop(0.08)
				hud.flash = 1.0
				if h.stone:
					_popup(fire.position, "-%d°" % int(ice_dmg), Color(0.95, 0.75, 0.6))
					_burst(fire.position, Color(0.45, 0.35, 0.3, 0.95), 26, 260.0)
					sfx.play("hiss", 0.0)
				else:
					fire.chill()
					_popup(fire.position, "-%d°" % int(ice_dmg), Color(0.75, 0.9, 1.0))
					_burst(fire.position, Color(0.85, 0.95, 1.0, 0.95), 26, 260.0)
					sfx.play("cold", 0.0)
				_vibrate(80)
			HazardScript.Kind.MOTH:
				h.used = true
				if _shield_blocks(h.position):
					continue
				temp -= MOTH_HIT * _cold_mult()
				world_hit = true
				_hurt("moth")
				vel.y += MOTH_PUSH
				shake = 0.35
				juice.flash(Color(0.8, 0.65, 0.5), 0.2, 0.2)
				_hitstop(0.05)
				hud.flash = 1.0
				_popup(fire.position, "-%d°" % int(MOTH_HIT), Color(0.95, 0.8, 0.6))
				_burst(h.position, Color(0.7, 0.6, 0.5, 0.9), 24, 200.0)
				sfx.play("hiss", -4.0)
				_vibrate(60)
	for h in smashed:
		_smash_hazard(h)
	# Rüzgâr aniden değil, birkaç karede bastırır
	wind_target += _update_gust(delta) + bev_wind
	wind_now = wind_now.lerp(wind_target, minf(1.0, delta * 5.0))
	vel += wind_now * delta
	fire.wind = wind_now
	fire.wet = in_rain
	if in_rain and pw_time["shield"] <= 0.0:
		temp -= RAIN_DRAIN * delta * (0.7 if skin == 2 else 1.0) * RunCards.mult(cards, "rain")
		stats["rain_m"] = float(stats["rain_m"]) + speed * delta / PX_PER_METER
		steam_timer -= delta
		if steam_timer <= 0.0:
			steam_timer = 0.12
			_burst(fire.position + Vector2(0, -20), Color(0.75, 0.75, 0.8, 0.35), 4)

	# Hareket: düşük FPS'te de aynı zıplama için küçük alt adımlarla
	var hold := 0.0
	if pressing and press_time + delta > HOLD_DELAY:
		fire.flare = maxf(fire.flare, 0.5)
	var top := 170.0
	var touched_ground := false
	var impact_vy := 0.0
	var steps := maxi(1, ceili(delta / PHYS_STEP))
	var dt := delta / float(steps)
	for _i in steps:
		# Basılı tutma alt adımda ilerler: her kare hızında aynı yükseliş
		hold = 0.0
		if pressing:
			press_time += dt
			if press_time > HOLD_DELAY:
				hold = minf(1.0, (press_time - HOLD_DELAY) * 2.5)
		if geyser_lock_t > 0.0:
			hold = 0.0
		if hold > 0.0:
			vel.y -= HOLD_THRUST * hold * dt
			# Basılı tutunca yana savrulma: rastgele değil, öngörülebilir yumuşak salınım
			var sway := sin(press_time * 7.0) * 0.7 + sin(press_time * 12.3 + 1.3) * 0.3
			vel.x += sway * HOLD_SWAY * HOLD_WOBBLE * dt
		if run_intro_t > 0.0:
			# Nefes anı: alev ekranın ortasında süzülür
			vel.y = lerpf(vel.y, (view.y * 0.45 + sin(run_seconds * 3.0) * 12.0 - fire.position.y) * 3.0, minf(1.0, dt * 6.0))
		else:
			var g := GRAVITY * (APEX_HANG if (hold <= 0.0 and absf(vel.y) < 150.0) else 1.0)
			vel.y += g * dt
		vel.y = clampf(vel.y, -maxf(MAX_RISE, geyser_rise), MAX_FALL)
		if vel.y > -MAX_RISE:
			geyser_rise = 0.0
		vel.x += ((fire_home_x - fire.position.x) * CENTER_PULL - vel.x * X_DAMP) * dt
		fire.position += vel * dt
		fire.position.x = clampf(fire.position.x, 50.0, view.x - 50.0)
		# Tavan ve zemin
		if fire.position.y < top:
			fire.position.y = top
			vel.y = maxf(vel.y, 0.0)
		if fire.position.y > ground_y - 30.0:
			fire.position.y = ground_y - 30.0
			touched_ground = true
			impact_vy = maxf(impact_vy, vel.y)
			vel.y = minf(vel.y, 0.0)

	ground_iframe = maxf(0.0, ground_iframe - delta)
	geyser_lock_t = maxf(0.0, geyser_lock_t - delta)
	last_hit_t += delta
	if touched_ground:
		if pw_time["shield"] > 0.0:
			# Koruma açıkken yerden seker
			vel.y = -absf(impact_vy) * 0.6 - 300.0
		elif newbie_bounce > 0:
			# Acemi koruması: ilk turlarda bir kez bedelsiz seker
			newbie_bounce -= 1
			vel.y = -760.0
			ground_iframe = GROUND_IFRAME
			world_hit = true
			_popup(fire.position + Vector2(-120, -110), tr("Acemi koruması: bir kez sektin!\nBir daha yere değme"), Color(1.0, 0.85, 0.5))
			_burst(fire.position + Vector2(0, 20), Color(1.0, 0.8, 0.4, 0.9), 26, 260.0)
			sfx.play("flare", -4.0, 0.0)
			shake = maxf(shake, 0.4)
			_vibrate(40)
		elif ground_iframe > 0.0:
			vel.y = -GROUND_BOUNCE * 0.7
		else:
			# Soğuk toprak: alev seker, ısı kaybeder; ısı biterse söner
			var cost := GROUND_HIT + GROUND_HIT_RANGE * _diff()
			temp -= cost
			vel.y = -GROUND_BOUNCE
			ground_iframe = GROUND_IFRAME
			fire.kick(-7.0)
			world_hit = true
			_hurt("ground")
			shake = maxf(shake, 0.4)
			hud.flash = 1.0
			juice.flash(Color(0.55, 0.45, 0.4), 0.25, 0.22)
			_hitstop(0.06)
			_popup(fire.position + Vector2(-90, -110), tr("Soğuk toprak! -%d°") % int(cost), Color(1.0, 0.6, 0.45))
			_burst(fire.position + Vector2(0, 24), Color(0.7, 0.68, 0.7, 0.7), 22, 200.0)
			_burst(fire.position + Vector2(0, 24), Color(1.0, 0.6, 0.25, 0.95), 14, 260.0)
			sfx.play("hiss", 0.0)
			_vibrate(60)
			crashlog.note("zemine değdi -%d" % int(cost))

	_update_pace(delta)
	_update_segment(delta)
	_update_embers(delta)
	_odul_update(delta)
	_scroll(delta, speed * (1.0 + rush) * _boost_k())
	_spawn(delta)
	_early_wood(delta)
	_spawn_hazard(delta)
	_update_powerups(delta)
	_update_memory()
	_collide()
	_update_landmarks()
	_update_beacons(delta)
	_update_chase(delta)
	_update_split(delta)
	_update_biome_event(delta)
	_biome_rule_tick(delta)
	_update_spirit()
	_update_trial(delta)
	_update_ghosts(delta)
	if aura.update_stage(meters - start_m):
		_on_aura_up()
	var rev := revents.update(delta, meters, level_mode or finale_test or trial.active or chase_t > 0.0 or bev_name != "" or spirit != null or meters > FINAL_M - 250.0)
	if rev != "":
		_start_random_event(rev)
	_update_run_goal()
	_update_boss(delta)
	_update_buddy(delta)
	_update_comp(delta)
	trail.feed(delta, fire.position)
	if level_mode:
		_update_level()
	elif meters >= FINAL_M and not endless:
		_start_finale()
		return
	if meters >= next_mile:
		# Bölümde ilerleme alttaki çubukta: metre yazısı yalnız serbest uçuşta (bölüm başlığına binmesin)
		if not level_mode:
			_popup(Vector2(view.x * 0.5 - 60.0, 260.0), "%d m" % int(next_mile), Color(1.0, 0.92, 0.75))
		sfx.play("flare", -6.0, 0.0)
		next_mile += 100.0

	fire.heat = clampf(temp / 100.0, 0.0, 1.0)
	_update_face()
	_update_fire_pose()
	if temp <= 0.0 and cards.has("nefes") and not breath_used:
		breath_used = true
		temp = RunCards.mult(cards, "breath")
		_popup(fire.position + Vector2(-90, -140), tr("İkinci nefes!"), Color(0.6, 1.0, 0.6))
		_burst(fire.position, Color(0.6, 1.0, 0.6, 1.0), 36, 320.0)
		fire.pulse_ring(Color(0.6, 1.0, 0.6))
		sfx.play("fever", -4.0, 0.0)
	if _last_breath_tick(delta):
		return
	if temp <= 0.0:
		crashlog.note("sıcaklık bitti")
		_die()


## Son nefes: ısı bu karede soğuyarak bittiyse (ölümcül çarpışma değil) kısa ağır çekim; bu arada
## yakıt ya da kıl payı ısıyı geri getirirse tur kurtulur (%12 ısı). Denemede bir kez.
## true: pencere açık (bu kare sönme yok)
func _last_breath_tick(delta: float) -> bool:
	if lb_t > 0.0:
		if state != State.PLAYING or death_cause != "":
			_end_last_breath()
			return false
		if temp > 0.0:
			_last_breath_save()
			return true
		temp = 0.0
		# Gerçek süre: ağır çekim ölçeğinden bağımsız (testler ve bot için de sonlu)
		lb_t -= delta / maxf(Engine.time_scale, 0.01)
		lb_beat -= delta / maxf(Engine.time_scale, 0.01)
		if lb_beat <= 0.0:
			lb_beat = 0.3
			sfx.play("heart", 0.0, 0.0)
			fire.pulse_ring(Color(1.0, 0.25, 0.15))
			_vibrate(25)
		red_vignette.modulate.a = 0.55 + 0.35 * clampf(lb_beat / 0.3, 0.0, 1.0)
		if lb_t > 0.0:
			return true
		_end_last_breath()
		crashlog.note("son nefes geçti")
		return false
	if not last_breath_on or lb_used or temp > 0.0 or _temp_frame0 <= 0.0 or death_cause != "" or state != State.PLAYING:
		return false
	# Ölümcül çarpışmada (son ısıyı bir darbe aldıysa) yok; yağmur emmesi soğuma sayılır
	if last_hit != "" and last_hit != "rain" and last_hit_t < 0.25:
		return false
	lb_used = true
	lb_t = LAST_BREATH_T
	lb_beat = 0.0
	temp = 0.0
	stats["last_breath"] = int(stats.get("last_breath", 0)) + 1
	crashlog.note("son nefes")
	if not autoplay and Engine.time_scale >= 0.99:
		Engine.time_scale = LAST_BREATH_SCALE
	return true


func _end_last_breath() -> void:
	lb_t = 0.0
	if Engine.time_scale == LAST_BREATH_SCALE:
		Engine.time_scale = 1.0


func _last_breath_save() -> void:
	_end_last_breath()
	temp = maxf(temp, temp_max * LAST_BREATH_HEAT)
	stats["last_breath_save"] = int(stats.get("last_breath_save", 0)) + 1
	crashlog.note("son nefes kurtardı")
	_popup(fire.position + Vector2(-90, -170), tr("Son nefes!"), Color(1.0, 0.95, 0.6))
	fire.pulse_ring(Color(1.0, 0.85, 0.4))
	fire.do_flare()
	_burst(fire.position, Color(1.0, 0.8, 0.35, 1.0), 16 if low_fx else 30, 300.0)
	sfx.play("fever", -4.0, 0.0)
	_vibrate(40)


## Yükseltme hissi: son turdan beri seviye atlayan yükseltmeleri tur başında göster
func _show_upgrade_gain() -> void:
	var gained := PackedStringArray()
	for u: Dictionary in ProgressScript.UPGRADES:
		var id: String = u["id"]
		var lv := progress.level(id)
		if _upg_snap.has(id) and lv > int(_upg_snap[id]):
			gained.append("%s %d" % [tr(u["name"]), lv])
		_upg_snap[id] = lv
	if gained.is_empty() or autoplay:
		return
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if state != State.PLAYING:
			return
		_popup(fire.position + Vector2(-140, -170), tr("Güçlendin: %s") % ", ".join(gained), Color(0.75, 1.0, 0.6))
		fire.pulse_ring(Color(0.75, 1.0, 0.6))
		_burst(fire.position, Color(0.75, 1.0, 0.6, 1.0), 24, 240.0)
		sfx.play("star", -6.0, 0.0))


## Tempo: sakin (az engel) -> yoğun (sık engel) -> ödül (engel yok, altın rota)
func _update_pace(delta: float) -> void:
	if level_mode:
		_update_level_pace(delta)
		return
	if meters - start_m < HAZARD_START_M + 10.0 or boss_t > 0.0 or trial.active or chase_t > 0.0 or finale_test:
		return
	pace_t += delta
	if pace_t < float(PACE_LEN[pace_phase]):
		return
	pace_t = 0.0
	if pace_phase == 1:
		_end_segment()
	pace_phase = (pace_phase + 1) % 3
	if pace_phase == 1:
		_begin_segment()
	elif pace_phase == 2:
		_spawn_gold_route()


## Macera bölümü: bölümün kendi olay listesi yola eşit dilimlerle yayılır, her olay
## sırası gelince bir kez çalar. Aralarda kısa sakin nefes; serbest uçuşun dönen döngüsü yok.
func _update_level_pace(delta: float) -> void:
	pace_t += delta
	var lst: Array = level_info["segs"]
	var n := maxi(1, lst.size())
	var a0 := HAZARD_START_M + 6.0
	var slice := maxf(20.0, (level_seg_a1 - a0) / float(n))
	var x := (_lvl_done() - a0) / slice
	var k := int(floorf(x))
	var f := x - float(k)
	var want := x >= 0.0 and k < n and f >= 0.06 and f < 0.9 and boss_t <= 0.0 and not trial.active and not finale_test
	if pace_phase == 1:
		level_seg_open = f < 0.8 and want
		if not want:
			_end_segment()
			pace_phase = 0
			pace_t = 0.0
	elif want and level_seg_i <= k and f < 0.6:
		level_seg_i = k
		pace_phase = 1
		pace_t = 0.0
		level_seg_open = true
		_begin_segment()


func _seg_open() -> bool:
	if level_mode:
		return level_seg_open
	return pace_t < float(PACE_LEN[1]) - 1.5


func _pace_hazard() -> float:
	if run_intro_t > 0.0:
		return 0.0
	if level_mode and bool(level_info.get("calm", false)):
		return 0.0
	if boss_t > 0.0 or trial.active or meters - start_m < HAZARD_START_M + 10.0:
		return 1.0
	if pace_phase == 1:
		match seg_kind:
			"rings", "gates":
				return 0.0
			"storm":
				return 1.6
			"chase":
				return 0.0
			"lanterns":
				return 0.0
			_:
				return 0.0
	return float(PACE_HAZARD[pace_phase])


## Altın rota: ekranın riskli bir kenarında (çok yüksekte ya da zemine yakın) parlayan uzun dizi
func _spawn_gold_route() -> void:
	var low := randf() < 0.5
	var y := (ground_y - 105.0) if low else 250.0
	var shape := 3 if randf() < 0.5 else (1 if low else 0)
	embers.add_line(Vector2(view.x + 40.0, y), 12, 42.0, shape, 40.0 if shape != 3 else 0.0, true)
	ember_timer = maxf(ember_timer, 2.2)
	_popup(Vector2(view.x - 260.0, y - 70.0 if low else y + 40.0), tr("Altın rota!"), Color(1.0, 0.88, 0.4))
	sfx.play("chime", -6.0, 0.0)


## Kor tozları: üretim, toplama, zincir ve hız akışı
func _update_embers(delta: float) -> void:
	ember_chain_t -= delta
	if ember_chain_t <= 0.0 and ember_chain > 0:
		ember_chain = 0
	var want := clampf(ember_chain * RUSH_PER, 0.0, RUSH_MAX)
	thrill_t -= delta
	if thrill_t <= 0.0 and thrill > 0:
		thrill = 0
	want = maxf(want, float(thrill) * THRILL_SPEED)
	rush = lerpf(rush, want, minf(1.0, delta * (2.0 if want > rush else 0.8)))
	if meters - start_m >= EMBER_START_M and run_intro_t <= 0.0 and boss_t <= 0.0:
		ember_timer -= delta * float(PACE_EMBER[pace_phase])
		if ember_timer <= 0.0:
			ember_timer = randf_range(1.8, 2.8) * (0.75 if level_mode and (level_type == "coldrun" or level_type == "collect") else 1.0)
			var n := randi_range(6, 9)
			var y := clampf(fire.position.y + randf_range(-170.0, 170.0), 260.0, ground_y - 150.0)
			embers.add_line(Vector2(view.x + 40.0, y), n, 40.0, randi() % 4, randf_range(50.0, 110.0))
		# Kor yağmuru: birkaç saniyede bir yukarıdan aşağı inen kısa, eğik bir toz dizisi
		if level_mode and level_twist == "emberrain" and pace_phase != 1:
			twist_timer -= delta
			if twist_timer <= 0.0:
				twist_timer = randf_range(2.5, 4.0)
				embers.add_line(Vector2(view.x + 40.0, randf_range(260.0, 420.0)), 5, 38.0, 2, -110.0)
	embers.target = fire.position
	embers.rush = rush
	embers.view = view
	# Kor yumağı: birkaç saniyede bir parlayan top; dokununca patlar, kıvılcımlar aleve akar
	if meters - start_m >= 20.0 and run_intro_t <= 0.0 and boss_t <= 0.0 and pace_phase != 1 and hazards.size() == 0:
		orb_timer -= delta
		if orb_timer <= 0.0:
			orb_timer = randf_range(11.0, 16.0)
			var oy := clampf(fire.position.y + randf_range(-220.0, 220.0), 280.0, ground_y - 170.0)
			embers.add_orb(Vector2(view.x + 60.0, oy))
	for i in range(embers.orbs.size() - 1, -1, -1):
		var op: Vector2 = embers.orbs[i][0]
		if op.distance_to(fire.position) < HIT_DIST * 1.25 * progress.reach_mult():
			embers.orbs.remove_at(i)
			embers.burst(op, ORB_EMBERS)
			ember_chain += ORB_EMBERS
			ember_chain_t = 1.6
			if level_mode:
				level_embers += ORB_EMBERS
				level_chain = maxi(level_chain, ember_chain)
			temp = minf(temp_max, temp + EMBER_HEAT * ORB_EMBERS)
			bonus += EMBER_SCORE * ORB_EMBERS * 2 * combo_mult()
			shake = maxf(shake, 0.25)
			fire.pulse_ring(Color(1.0, 0.8, 0.4))
			sfx.play("star", -4.0, 0.0)
			_popup(op + Vector2(-70, -90), tr("Patlama! +%d") % ORB_EMBERS, Color(1.0, 0.85, 0.45))
	var reach := HIT_DIST * 0.85 * progress.reach_mult() * (1.8 if (pw_time["magnet"] > 0.0 or fever_t > 0.0 or lb_t > 0.0) else (1.35 if power_tier() == 3 else 1.0))
	var got := 0
	for i in range(embers.dots.size() - 1, -1, -1):
		var p: Vector2 = embers.dots[i][0]
		if p.distance_to(fire.position) < reach:
			if embers.dots[i][2]:
				# Riskli rota tozu iki kat değerli (puan ve Kor sayacı)
				var worth := 2 if embers.dots[i].size() > 3 else 1
				if worth > 1:
					bonus += EMBER_SCORE * combo_mult()
					stats["risky"] = int(stats.get("risky", 0)) + 1
				for _w in worth:
					gold_got += 1
					bonus += GOLD_SCORE * combo_mult()
					if gold_got % 4 == 0:
						progress.kor += 1
						progress.kor_lifetime += 1
				sfx.play("star", -10.0, 0.05)
			embers.pop(p)
			embers.dots.remove_at(i)
			got += 1
	if got > 0:
		ember_chain += got
		if level_mode:
			level_embers += got
			level_chain = maxi(level_chain, ember_chain)
			if blaze_on:
				level_blaze_kor += got
		ember_chain_t = 1.1
		fire.energy_burst()
		temp = minf(temp_max, temp + EMBER_HEAT * got)
		bonus += EMBER_SCORE * got * combo_mult() * int(_blaze_mult())
		if combo_timer > 0.0:
			combo_timer = maxf(combo_timer, 0.9)  # tozlar seriyi canlı tutar ama büyütmez
		if blaze_on:
			# Alev Koşusu: her kor bir öncekinden tiz
			blaze_step += got
			sfx.play_pitch("ember", -10.0, 1.0 + 0.04 * minf(float(blaze_step), 40.0))
		else:
			sfx.play_combo(clampi(2 + ember_chain % 12, 2, 13), -16.0)
		if ember_chain >= 10 and (ember_chain - got) / 10 != ember_chain / 10:
			_popup(fire.position + Vector2(-80, -130), tr("Akış x%d!") % ((ember_chain / 10) * 10), Color(1.0, 0.88, 0.5))
			fire.pulse_ring(Color(1.0, 0.9, 0.55))


func _scroll(delta: float, spd: float) -> void:
	if state == State.PLAYING:
		meters += spd * delta / PX_PER_METER
		if heat_power or blaze_on:
			power_pts += spd * delta / PX_PER_METER * (score_mult() - 1.0)
		# Sonsuz gecede dünyalar sırayla döner
		if level_mode:
			backdrop.update_meters(level_w * backdrop.THEME_LENGTH + 150.0)
		else:
			backdrop.update_meters(fmod(meters, FINAL_M - 300.0) if endless else meters)
	backdrop.scroll(spd * delta)
	fg.scroll(spd * delta)
	if ghosts != null:
		ghosts.scroll(spd * delta)
	if embers != null:
		embers.scroll(spd * delta)
	if rare != null:
		rare.scroll(spd * delta)
	if segments != null:
		segments.scroll(spd * delta)
	if trail != null:
		trail.shift(spd * delta)
	for i in range(woods.size() - 1, -1, -1):
		var w := woods[i]
		w.position.x -= spd * delta
		if w.position.x < -80.0:
			w.queue_free()
			woods.remove_at(i)
	for i in range(campfires.size() - 1, -1, -1):
		var c := campfires[i]
		c.position.x -= spd * delta
		if c.position.x < -250.0:
			c.queue_free()
			campfires.remove_at(i)
	for i in range(beacons.size() - 1, -1, -1):
		var b := beacons[i]
		b.position.x -= spd * delta
		if b.position.x < -120.0:
			b.queue_free()
			beacons.remove_at(i)
	for i in range(hazards.size() - 1, -1, -1):
		var h := hazards[i]
		h.position.x -= spd * delta
		if h.right_edge() < -80.0:
			if h.kind == HazardScript.Kind.COLD and not h.used and state == State.PLAYING:
				stats["cold_dodged"] = int(stats["cold_dodged"]) + 1
			h.queue_free()
			hazards.remove_at(i)

	if lane_mode:
		lane_guide.active = lane
		lane_guide.scroll(spd * delta)
	for i in range(lane_objs.size() - 1, -1, -1):
		var o := lane_objs[i]
		o.position.x -= spd * delta
		if o.position.x < -120.0:
			o.queue_free()
			lane_objs.remove_at(i)
	for i in range(fields.size() - 1, -1, -1):
		var f := fields[i]
		f.position.x -= spd * delta
		if f.position.x < -FieldScript.VORTEX_PULL_R - 40.0:
			f.queue_free()
			fields.remove_at(i)
	for i in range(obstacles.size() - 1, -1, -1):
		var ob := obstacles[i]
		# Çığ ve yarasa ekran uzayında kendi hızıyla gider
		if ob.screen_space():
			if ob.finished():
				ob.queue_free()
				obstacles.remove_at(i)
			continue
		ob.position.x -= spd * delta
		if ob.right_edge() < -60.0:
			ob.queue_free()
			obstacles.remove_at(i)


## Ekrandaki etkileşimli nesne sayısı (odun, engel, fener, güçlendirici, kor yumağı).
## Ekran boğulmasın diye yeni nesneler bu sayıya bakarak bekler.
func _screen_busy(for_wood := false) -> int:
	var n := 0
	for w in woods:
		if w.position.x < view.x + 40.0:
			n += 1
	for h in hazards:
		if h.position.x < view.x + 40.0 and h.kind != HazardScript.Kind.RAIN and h.kind != HazardScript.Kind.WIND and h.kind != HazardScript.Kind.THERMAL:
			# 1.86: odun sayımında uçan engeller (güve/sarkıt) yakıtı aç bırakmasın
			if for_wood and (h.kind == HazardScript.Kind.MOTH or h.kind == HazardScript.Kind.ICICLE):
				continue
			n += 1
	var late := for_wood and level_mode and level_w >= LATE_WOOD_WORLD
	for ob in obstacles:
		if ob.position.x < view.x + 40.0 and not ob.passed:
			# 2.03: W5-W7'de küçük gaz kabarcıkları / cüruf topları odunu aç bırakmasın (güve gibi)
			if late and (ob.kind == ObstacleScript.Kind.GAS or ob.kind == ObstacleScript.Kind.MAGMA):
				continue
			n += 1
	if for_wood:
		return n + powerups.size()
	for b in beacons:
		if is_instance_valid(b) and b.position.x < view.x + 40.0 and b.position.x > 0.0:
			n += 1
	n += powerups.size() + embers.orbs.size()
	return n


func _spawn(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	# Halka ve geçit bölümünde ısı halkalardan ve boşluklardaki odunlardan gelir
	if seg_kind == "rings" or seg_kind == "gates":
		spawn_timer = 0.5
		return
	# Ekranda zaten 2 odun ya da toplam 3 nesne varsa yeni odun biraz bekler
	var wood_on := 0
	for w in woods:
		if w.position.x > 0.0:
			wood_on += 1
	if wood_on >= 2 or _screen_busy(true) >= 3:
		spawn_timer = 0.4
		return
	# 1.86: macerada ileri dünyalarda odun seyrelmesin, biraz sıklaşsın (ısı kaybı arttıkça)
	var wd := (1.0 - 0.2 * _diff()) if level_mode else (1.0 + 0.15 * _diff())
	spawn_timer = randf_range(1.85, 3.1) * wd * biome_rules.wood_interval_mult()
	if biome_rules.take_fireflies() and boss_t <= 0.0:
		_spawn_firefly_path()
		spawn_timer += 1.5
		return
	# Başlangıçta odun biraz daha sık gelir
	spawn_timer *= lerpf(0.88, 1.0, clampf((meters - 200.0) / 100.0, 0.0, 1.0))
	if level_mode and level_twist == "tailwind":
		spawn_timer *= 0.88
	if level_mode and level_w >= LATE_WOOD_WORLD:
		spawn_timer *= LATE_WOOD_MULT
	# Sınırlı ısı: odun yok; yolda yalnızca kömür ya da kısa kor tozu dizisi
	if level_mode and level_type == "coldrun":
		spawn_timer *= COLDRUN_SPAWN
		var cy := clampf(fire.position.y + randf_range(-170.0, 170.0), 240.0, ground_y - 120.0)
		if randf() < 0.6:
			_add_wood(view.x + 60.0, cy, WoodScript.Fuel.COAL)
		else:
			embers.add_line(Vector2(view.x + 40.0, cy), 7, 40.0, randi() % 4, 60.0)
		return
	# Ara sıra odunlar dizilim halinde gelir: yay, merdiven ya da düz sıra
	if first_run and not welcome_line_done and meters >= WELCOME_LINE_M:
		welcome_line_done = true
		_spawn_welcome_line()
		return
	if meters > 60.0 and randf() < 0.05 and wood_on == 0:
		_spawn_formation()
		return
	# Hareketli yakıtlar: ateş böceği sürüsü, yuvarlanan kozalak, savrulan yapraklar
	if meters > 50.0 and randf() < 0.12:
		_spawn_moving()
		return
	_add_wood(view.x + 60.0, randf_range(220.0, ground_y - 60.0), _pick_fuel(view.x + 60.0, true))


## 1.92: bölüm başında odun güvencesi. Açılışta alevin hizasında bir kuru odun; bölümün ilk
## çeyreğinde ısı düşükken ekranda ulaşılabilir odun yoksa kısa sürede bir odun. Ekran kalabalıksa
## (_screen_busy) bekler; halka/geçit bölümünde ve Bekçi'de karışmaz.
func _early_wood(delta: float) -> void:
	if not level_mode or lane_mode or finale_test or run_intro_t > 0.0:
		return
	lvl_play_t += delta
	if boss_t > 0.0 or boss_fx.active or seg_kind == "rings" or seg_kind == "gates":
		early_dry_t = 0.0
		return
	var calm := _screen_busy(true) < 3
	if not open_wood_done:
		if _wood_ahead(true):
			open_wood_done = true
		elif lvl_play_t >= OPEN_WOOD_AT and (calm or lvl_play_t >= OPEN_WOOD_UNTIL):
			open_wood_done = _guard_wood(WoodScript.Fuel.DRY)
		return
	var part := (meters - start_m) / maxf(level_len, 1.0)
	var early := part < EARLY_WOOD_PART and temp < temp_max * EARLY_WOOD_HEAT
	var late := level_w >= LATE_WOOD_WORLD and temp < temp_max * LATE_WOOD_HEAT
	# W5-W7: önde odun olsa da alevin hizasından çok uzaksa (engel arasında) sayılmaz
	if not (early or late) or _wood_ahead(false, 420.0 if early else LATE_WOOD_DY):
		early_dry_t = 0.0
		return
	early_dry_t += delta
	# Normal odun çıkışına biraz süre tanı; 2,5 sn dolmadan ekrana bir odun girsin
	var wait := EARLY_WOOD_WAIT - 1.0 if early else LATE_WOOD_WAIT
	if early_dry_t >= wait and (calm or (late and early_dry_t >= LATE_WOOD_FORCE)):
		if _guard_wood(WoodScript.Fuel.NORMAL):
			early_dry_t = 0.0
			spawn_timer = maxf(spawn_timer, 0.8)


## Önde (alevin sağında, ekranda ya da girmek üzere) alınabilir bir odun var mı?
func _wood_ahead(dry_only: bool, max_dy := 420.0) -> bool:
	for w in woods:
		if w.position.x < fire.position.x + 30.0 or w.position.x > view.x + 90.0:
			continue
		if w.fuel == WoodScript.Fuel.FIREFLY or w.fuel == WoodScript.Fuel.WET:
			continue
		if dry_only and w.heat() < WoodScript.INFO[WoodScript.Fuel.DRY]["heat"]:
			continue
		if absf(w.position.y - fire.position.y) < max_dy:
			return true
	return false


## Alevin hizasında, engelin içine düşmeyen bir yere odun koy. Yer yoksa false.
func _guard_wood(kind: WoodScript.Fuel) -> bool:
	var x := view.x + 60.0
	var y0 := clampf(fire.position.y, 260.0, ground_y - 170.0)
	for dy: float in [0.0, -90.0, 90.0, -180.0, 180.0]:
		var y := clampf(y0 + dy, 240.0, ground_y - 150.0)
		if _wood_spot_ok(Vector2(x, y)):
			_add_wood(x, y, kind)
			return true
	return false


func _wood_spot_ok(p: Vector2) -> bool:
	for h in hazards:
		if absf(h.position.x - p.x) > 260.0:
			continue
		if h.kind == HazardScript.Kind.WIND or h.kind == HazardScript.Kind.THERMAL:
			continue
		if h.contains(p) or h.contains(p + Vector2(-120.0, 0.0)):
			return false
		if (h.kind == HazardScript.Kind.MOTH or h.kind == HazardScript.Kind.COLD) and h.position.distance_to(p) < 130.0:
			return false
	for ob in obstacles:
		# Güneş aynası yalnız kendi şeridini kapatır: şeridin dışına odun gelebilir (yoksa yakıt kesilir)
		if ob.kind == ObstacleScript.Kind.MIRROR:
			if absf(p.y - ob.gap_y) < ObstacleScript.MIRROR_H * 0.5 + 70.0:
				return false
			continue
		# 2.03: W5-W7'de gaz kabarcığı yalnız çevresini kapatır (dizi halinde gelince yakıt kesilmesin)
		if ob.kind == ObstacleScript.Kind.GAS and level_mode and level_w >= LATE_WOOD_WORLD:
			if ob.position.distance_to(p) < ObstacleScript.GAS_BLAST + 50.0:
				return false
			continue
		if ob.right_edge() > p.x - 140.0 and ob.left_edge() < p.x + 140.0:
			return false
	for pl in segments.pillars:
		if absf(float(pl["x"]) - p.x) < 140.0 and absf(float(pl["gap_y"]) - p.y) > float(pl["gap"]) * 0.5 - 40.0:
			return false
	for w in woods:
		if w.position.distance_to(p) < 110.0:
			return false
	return true


func _add_wood(x: float, y: float, kind: WoodScript.Fuel) -> void:
	if level_mode and level_type == "coldrun" and kind != WoodScript.Fuel.COAL and kind != WoodScript.Fuel.FIREFLY:
		# Sınırlı ısı: ödül/kurtarma odunu kömüre döner, diğer odunlar hiç gelmez
		if kind != WoodScript.Fuel.DRY:
			return
		kind = WoodScript.Fuel.COAL
	if kind == WoodScript.Fuel.STRAW and not _straw_building:
		_spawn_straw_chain(x, y)
		return
	if NEW_FUEL_HINT.has(kind):
		_new_fuel_hint(kind)
	var w: WoodScript = WoodScript.new()
	w.ground_y = ground_y
	w.position.x = x
	w.setup(kind, y)
	if (kind == WoodScript.Fuel.NORMAL or kind == WoodScript.Fuel.DRY) and ProgressScript.xmas_on() and randf() < 0.08:
		w.gift = true
	if level_mode and level_twist == "golden" and kind != WoodScript.Fuel.FIREFLY:
		w.modulate = Color(1.0, 0.86, 0.45)
	world.add_child(w)
	woods.append(w)


func _spawn_moving() -> void:
	var roll := randf()
	var x := view.x + 60.0
	if roll < 0.45:
		var cy := randf_range(300.0, ground_y - 300.0)
		for i in randi_range(4, 6):
			_add_wood(x + randf_range(-40.0, 40.0), cy + randf_range(-50.0, 50.0), WoodScript.Fuel.FIREFLY)
	elif roll < 0.75:
		_add_wood(x + 40.0, ground_y - 55.0, WoodScript.Fuel.CONE)
	else:
		for i in 3:
			_add_wood(x + i * 120.0, randf_range(190.0, 320.0), WoodScript.Fuel.LEAF)


## İlk turda ateşin hizasında uzun, kolay bir odun yolu: seri 5'e ulaşınca ilk alev seli başlar
func _spawn_welcome_line() -> void:
	var n := 7
	var gap := 74.0
	var y0 := clampf(fire.position.y, 360.0, ground_y - 240.0)
	for i in n:
		var t := float(i) / float(n - 1)
		var y := y0 - sin(t * PI) * 70.0
		var kind := WoodScript.Fuel.DRY if i % 3 == 2 else WoodScript.Fuel.NORMAL
		_add_wood(view.x + 60.0 + i * gap, clampf(y, 200.0, ground_y - 60.0), kind)
	spawn_timer += n * gap / speed + 0.6
	_show_banner(tr("Odun yolu! Hepsini art arda topla"))


func _spawn_formation() -> void:
	var n := randi_range(3, 5)
	var gap := 78.0
	var y0 := randf_range(320.0, ground_y - 260.0)
	var shape := randi() % 3
	var dir := 1.0 if randf() < 0.5 else -1.0
	for i in n:
		var t := float(i) / float(n - 1)
		var y := y0
		match shape:
			0:  # yay
				y = y0 - sin(t * PI) * 150.0
			1:  # merdiven (yukarı ya da aşağı)
				y = y0 + (t - 0.5) * 220.0 * dir
			_:  # düz sıra
				y = y0
		var kind := WoodScript.Fuel.NORMAL
		if i == n - 1:
			kind = WoodScript.Fuel.DRY if randf() < 0.8 else WoodScript.Fuel.COAL
		_add_wood(view.x + 60.0 + i * gap, clampf(y, 200.0, ground_y - 60.0), kind)
	spawn_timer += n * gap / speed


## Kamp ateşleri ve rekor bayrağı
func _update_landmarks() -> void:
	var ahead_m := meters + (view.x + 120.0 - fire_home_x) / PX_PER_METER
	if ahead_m >= next_camp_m:
		var c: Node2D = CampfireScript.new()
		world.add_child(c)
		world.move_child(c, 0)
		c.position = Vector2(fire_home_x + (next_camp_m - meters) * PX_PER_METER, ground_y)
		campfires.append(c)
		next_camp_m += CAMP_EVERY_M
		if not camp_announced:
			camp_announced = true
			_show_banner(tr("Kamp ateşi geliyor!\nAlçaktan geç, tam ısın. Ama yere değme!"))
	for c in campfires:
		if c.used:
			continue
		if absf(fire.position.x - c.position.x) < 100.0 and fire.position.y > ground_y - 270.0:
			c.used = true
			var gain := temp_max - temp
			temp = temp_max
			stats["camps"] = int(stats["camps"]) + 1
			fire.swell(1.4)
			fire.pulse_ring(Color(1.0, 0.7, 0.3))
			_popup(fire.position + Vector2(-80, -130), tr("Kamp ateşi! +%d°") % int(gain), Color(1.0, 0.8, 0.4))
			_burst(c.position + Vector2(0, -60), Color(1.0, 0.6, 0.2, 1.0), 50, 360.0)
			shake = maxf(shake, 0.5)
			sfx.play("pickup", 0.0, 0.0)
			sfx.play("flare", -2.0, 0.0)
			_vibrate(50)
			crashlog.note("kamp ateşi")
	# Rekor bayrağı
	if flag.visible:
		flag.position = Vector2(fire_home_x + (flag.meters - meters) * PX_PER_METER, ground_y)
		if not flag.passed and meters > flag.meters:
			flag.passed = true
			stats["record"] = true
			_popup(Vector2(view.x * 0.5 - 120.0, 250.0), tr("Rekor mesafeyi geçtin!"), Color(1.0, 0.85, 0.45))
			_record_moment()
			sfx.play("record", -2.0, 0.0)
			_burst(fire.position, Color(1.0, 0.9, 0.4, 1.0), 40, 320.0)


## Kıl payı: buz ya da güveyi çok yakından atlatınca ödül
func _check_near_miss(h: HazardScript) -> void:
	if KINDLING:
		_skim_hazard(h)
		return
	if h.used or (h.kind != HazardScript.Kind.COLD and h.kind != HazardScript.Kind.MOTH):
		return
	if h.position.distance_to(fire.position) < h.radius + 75.0:
		h.set_meta("near", true)
	if h.position.x < fire.position.x - 50.0 and h.get_meta("near", false) and not h.get_meta("near_done", false):
		h.set_meta("near_done", true)
		combo = combo + 1 if combo_timer > 0.0 else 1
		if combo >= 3:
			_bump(combo_label, 1.25)
		combo_timer = 2.4 + (0.4 if skin == 4 else 0.0) + RunCards.mult(cards, "combo")
		best_combo = maxi(best_combo, combo)
		seg_combo = maxi(seg_combo, combo)
		var pts := NEAR_MISS_SCORE * combo_mult()
		bonus += pts
		stats["near"] = int(stats["near"]) + 1
		_popup(fire.position + Vector2(-70, -120), tr("Kıl payı! +%d") % pts, Color(0.85, 0.95, 1.0))
		sfx.play("flare", -4.0, 0.0)
		_add_thrill(Vector2.ZERO)


## ---- 1.97 Kıvılcım: sıyırma ısısı ----

## Sıyırma bantları (alevin merkezinden çarpışma sınırına uzaklık, px). x: yakın, y: jilet.
## r: engelin çarpışma yarıçapı; büyük engelde bant biraz geniş
static func skim_bands(r: float) -> Vector2:
	return Vector2(30.0 + 0.5 * r, 8.0 + 0.25 * r)


## Engelin çarpışma yarıçapı (0 = sıyırma yok: yağmur, rüzgâr, gaz gibi bölgeler)
func _hazard_skim_r(h: HazardScript) -> float:
	match h.kind:
		HazardScript.Kind.COLD, HazardScript.Kind.MOTH:
			return h.radius + 8.0
		HazardScript.Kind.ICICLE:
			return h.radius + 6.0
		HazardScript.Kind.LEDGE:
			return 22.0
	return 0.0


func _obstacle_skim_r(ob: Node2D) -> float:
	match ob.kind:
		ObstacleScript.Kind.GEYSER:
			return ObstacleScript.GEYSER_W * 0.5
		ObstacleScript.Kind.PENDULUM:
			return ObstacleScript.BALL_R + 12.0
		ObstacleScript.Kind.MILL:
			return ObstacleScript.BLADE_HW + 8.0
		ObstacleScript.Kind.BAT:
			return ObstacleScript.BAT_R + 18.0
		ObstacleScript.Kind.SAW:
			return ObstacleScript.SAW_R + 8.0
		ObstacleScript.Kind.MAGMA:
			return ObstacleScript.MAG_R + 12.0
		ObstacleScript.Kind.GAS, ObstacleScript.Kind.CRYSTAL:
			return 40.0
	return 30.0   # çığ sığınağı kenarı, kapı açıklığı kenarı


## Alevin çevresini yoklar: 2 = jilet bandında engel var, 1 = yakın bantta, 0 = yok.
## Bulunan noktayı (engele göre) "skim_o" olarak saklar: kıvılcım izi oradan aleve akar
func _skim_track(n: Node2D, hit: Callable, r: float) -> void:
	if n.get_meta("skim_void", false):
		return
	var fp := fire.position
	if hit.call(fp):
		# İçinden geçti (darbe, atılım ya da dokunulmazlık): bu engelden kıl payı yok
		n.set_meta("skim_void", true)
		return
	var b := skim_bands(r)
	var lv := int(n.get_meta("skim", 0))
	for d: Vector2 in SKIM_DIRS:
		if hit.call(fp + d * b.y):
			n.set_meta("skim", 2)
			n.set_meta("skim_o", fp + d * b.y - n.position)
			return
	if lv >= 1:
		return
	for d: Vector2 in SKIM_DIRS:
		if hit.call(fp + d * b.x):
			n.set_meta("skim", 1)
			n.set_meta("skim_o", fp + d * b.x - n.position)
			return


## Engel geride kaldı: yakın geçtiyse bir kez ödül
func _skim_pass(n: Node2D) -> void:
	var lv := int(n.get_meta("skim", 0))
	if lv <= 0 or n.get_meta("skim_void", false) or n.get_meta("skim_done", false):
		return
	n.set_meta("skim_done", true)
	_kindle(n.position + Vector2(n.get_meta("skim_o", Vector2.ZERO)), lv == 2)


func _skim_hazard(h: HazardScript) -> void:
	var r := _hazard_skim_r(h)
	if r <= 0.0 or h.used or state != State.PLAYING:
		return
	var fx := fire.position.x
	var right := h.position.x + (h.width if h.kind == HazardScript.Kind.LEDGE else h.radius)
	if right < fx - 50.0:
		_skim_pass(h)
		return
	if h.position.x - r - 120.0 > fx:
		return
	_skim_track(h, h.contains, r)


func _skim_obstacle(ob: Node2D) -> void:
	if ob.used or ob.get_meta("hurt", false) or state != State.PLAYING:
		return
	var fx := fire.position.x
	if ob.left_edge() - 120.0 > fx or ob.right_edge() + 120.0 < fx:
		return
	_skim_track(ob, ob.hits, _obstacle_skim_r(ob))


## Kıl payı ödülü: ısı, kısa hız atağı, seri +1, kıvılcım izi, yükselen kor sesi
func _kindle(src: Vector2, razor: bool) -> void:
	if state != State.PLAYING:
		return
	temp = minf(temp_max, temp + temp_max * (SKIM_RAZOR if razor else SKIM_NEAR))
	skim_surge_t = SKIM_SURGE_T
	skim_step = skim_step + 1 if skim_step_t > 0.0 else 0
	skim_step_t = 3.0
	combo = combo + 1 if combo_timer > 0.0 else 1
	combo_timer = 2.4 + (0.4 if skin == 4 else 0.0) + RunCards.mult(cards, "combo")
	best_combo = maxi(best_combo, combo)
	seg_combo = maxi(seg_combo, combo)
	if combo >= 3:
		_bump(combo_label, 1.25)
	bonus += NEAR_MISS_SCORE * (2 if razor else 1) * combo_mult() * int(_blaze_mult())
	stats["near"] = int(stats.get("near", 0)) + 1
	stats["skim"] = int(stats.get("skim", 0)) + 1
	if level_mode:
		level_skims += 1
	if razor:
		stats["razor"] = int(stats.get("razor", 0)) + 1
	_popup(fire.position + Vector2(-70, -120), tr("Jilet gibi!") if razor else tr("Kıl payı! +ısı"), Color(1.0, 0.9, 0.45) if razor else Color(0.85, 0.95, 1.0))
	_skim_streak(src, razor)
	sfx.play_skim(skim_step, razor)
	fire.swell(0.5 if razor else 0.3)
	if razor:
		fire.pulse_ring(Color(1.0, 0.85, 0.4))
		_vibrate(15)
	_add_thrill(Vector2.ZERO)


## Engelden aleve akan kısa kıvılcım çizgisi
func _skim_streak(src: Vector2, razor: bool) -> void:
	if world == null or fire == null:
		return
	var ln := Line2D.new()
	ln.add_to_group("skim_streak")
	ln.width = 7.0 if razor else 4.5
	ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ln.end_cap_mode = Line2D.LINE_CAP_ROUND
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.6, 0.2, 0.0))
	g.set_color(1, Color(1.0, 0.95, 0.6, 1.0) if razor else Color(1.0, 0.8, 0.4, 0.95))
	ln.gradient = g
	ln.points = PackedVector2Array([src, src.lerp(fire.position, 0.5), fire.position])
	world.add_child(ln)
	_burst(src, Color(1.0, 0.8, 0.35, 0.95), 6 if low_fx else 10, 160.0)
	var tw := ln.create_tween()
	tw.tween_property(ln, "modulate:a", 0.0, 0.35)
	tw.tween_callback(ln.queue_free)


## ---- 1.97 Alev Koşusu ----

## Bitişe kalan süre (sn)
func _blaze_left() -> float:
	if level_type == "survive":
		return float(level_tinfo.get("t", 50.0)) - level_time
	return (level_len - _lvl_done()) * PX_PER_METER / maxf(speed * _boost_k(), 1.0)


func _start_blaze() -> void:
	if not BLAZE_RUN or blaze_on or blaze_done or not level_mode or state != State.PLAYING:
		return
	blaze_on = true
	blaze_done = true
	blaze_time = 0.0
	blaze_step = 0
	blaze_ember_t = 0.0
	stats["blaze"] = int(stats.get("blaze", 0)) + 1
	# Şenlik yazısı sıraya girmez: ekrandaki yazının yerine hemen çıkar
	_banner_until = 0.0
	_banner_next = ""
	_show_banner(tr("ALEV KOŞUSU!"), true)
	if banner_label.text == tr("ALEV KOŞUSU!") and _banner_tw != null and _banner_tw.is_valid():
		# Kısa şenlik yazısı: 1,2 sn kalır
		_banner_tw.kill()
		_banner_until = Time.get_ticks_msec() / 1000.0 + 1.5
		banner_label.modulate.a = 1.0
		banner_label.scale = Vector2(1.15, 1.15)
		var tw := create_tween()
		_banner_tw = tw
		tw.tween_property(banner_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.9)
		tw.tween_property(banner_label, "modulate:a", 0.0, 0.35)
	fire.blaze = true
	trail.gold = true
	sfx.blaze = 1.0
	sfx.play("riser", -4.0, 0.0)
	fire.do_flare()
	fire.pulse_ring(Color(1.0, 0.85, 0.3))
	juice.flash(Color(1.0, 0.8, 0.35), 0.22, 0.35)
	zoom_kick = maxf(zoom_kick, 0.06)
	_burst(fire.position, Color(1.0, 0.85, 0.35, 1.0), 20 if low_fx else 36, 360.0)
	_vibrate(30)
	crashlog.note("alev koşusu")


func _update_blaze(delta: float) -> void:
	blaze_time += delta
	zoom_kick = maxf(zoom_kick, 0.035)
	# Kapıya doğru kor akışı
	blaze_ember_t -= delta
	if blaze_ember_t <= 0.0:
		blaze_ember_t = 0.45
		var y := clampf(fire.position.y + randf_range(-50.0, 50.0), 260.0, ground_y - 150.0)
		embers.add_line(Vector2(view.x + 40.0, y), 4, 40.0, 0, 0.0)


## ok: kapıdan geçti (büyük patlama); false: söndü, yeni tur
func _end_blaze(ok: bool) -> void:
	if not blaze_on:
		return
	blaze_on = false
	if fire != null:
		fire.blaze = false
	if trail != null:
		trail.gold = false
	if sfx != null:
		sfx.blaze = 0.0
	if ok and fire != null:
		_burst(fire.position, Color(1.0, 0.85, 0.35, 1.0), 30 if low_fx else 60, 480.0)
		_burst(fire.position, Color(1.0, 1.0, 0.8, 1.0), 16 if low_fx else 30, 300.0)
		juice.flash(Color(1.0, 0.9, 0.55), 0.3, 0.4)
		zoom_kick = maxf(zoom_kick, 0.08)
		sfx.play("flare", -2.0, 0.0)


## Genel esinti: ara sıra tüm ekranda rüzgâr eser, ateşi aşağı bastırır ya da yukarı iter
func _update_gust(delta: float) -> Vector2:
	# Macerada esinti, rüzgâr bölümüyle tanıtıldıktan sonra gelir
	if meters < GUST_START_M or (level_mode and level_g < LV_WIND):
		gust.strength = 0.0
		return Vector2.ZERO
	if gust_time <= 0.0:
		gust.strength = maxf(0.0, gust.strength - delta * 2.0)
		gust_timer -= delta
		if gust_timer <= 0.0:
			gust_len = randf_range(2.2, 3.6)
			gust_time = gust_len
			gust_dir = 1.0 if randf() < 0.6 else -1.0
			gust_timer = randf_range(9.0, 16.0) * lerpf(1.0, 0.7, _diff()) * biome_rules.gust_interval_mult()
			# Rüzgâr çizgileri zaten görünüyor: yazı yalnızca ilk esintide
			if not gust_announced:
				gust_announced = true
				_show_banner(tr("Rüzgâr aşağı bastırıyor!") if gust_dir > 0.0 else tr("Rüzgâr yukarı itiyor!"))
			crashlog.note("esinti %d" % int(gust_dir))
		return Vector2.ZERO
	gust_time -= delta
	# yumuşak başlayıp biten güç eğrisi
	var k := gust_len - gust_time
	var amt := clampf(minf(k / 0.5, gust_time / 0.5), 0.0, 1.0)
	gust.strength = amt
	gust.dir = gust_dir
	var f := GUST_FORCE * ProgressScript.wk("gust") * amt * progress.wind_mult() * (0.5 if calm else 1.0)
	return Vector2(-f * 0.25, f * gust_dir)


## Ağırlıklı güç seçimi: anlık ısı en sık, mıknatıs en seyrek
func _pick_power() -> int:
	var roll := randf()
	if roll < 0.4:
		return PowerupScript.Kind.HEAT
	if roll < 0.65:
		return PowerupScript.Kind.SHIELD
	if roll < 0.85:
		return PowerupScript.Kind.SLOW
	return PowerupScript.Kind.MAGNET


## Yakıt türü seçimi: yağmur bölgesinde çoğunlukla ıslak odun, nadiren kömür/reçine
func _pick_fuel(x: float, special := false) -> WoodScript.Fuel:
	# 1.88: yeni yakıtlar yalnızca serbest odun akışında (geçit boşluklarında değil), ekran sakinken
	if special:
		var nf := _roll_new_fuel()
		if nf >= 0:
			return nf as WoodScript.Fuel
	var raining := false
	for h in hazards:
		if h.kind == HazardScript.Kind.RAIN and x > h.position.x and x < h.right_edge():
			raining = true
	var wet_p := (0.6 if raining else 0.08) + progress.wet_chance_delta()
	var dry_p := 0.22 + progress.level("wood") * 0.03 + (0.12 if temp < 30.0 else 0.0)
	var roll := randf()
	var rare := 0.03 * ProgressScript.wk("rare") * (3.0 if night_event == "sparks" else 1.0) * biome_rules.rare_mult()
	if roll < rare:
		return WoodScript.Fuel.COAL
	if roll < rare * 2.0:
		return WoodScript.Fuel.RESIN
	roll = randf()
	if roll < maxf(0.03, wet_p):
		return WoodScript.Fuel.WET
	if roll < maxf(0.03, wet_p) + dry_p:
		return WoodScript.Fuel.DRY
	return WoodScript.Fuel.NORMAL


func _spawn_hazard(delta: float) -> void:
	if meters < HAZARD_START_M or blaze_on:
		return
	hazard_timer -= delta * _pace_hazard()
	if hazard_timer > 0.0:
		return
	if _screen_busy() >= 3 and boss_t <= 0.0:
		hazard_timer = 0.5
		return
	var prog := _diff()
	var th := backdrop.current()
	var wts: Array = th["hazards"]
	hazard_timer = randf_range(3.2, 5.5) * lerpf(1.0, 0.6, prog) * float(th["freq"]) * ProgressScript.wk("hazard") * (0.7 if night_event == "storm" else 1.0) * trial.hazard_mult()
	var h: HazardScript = HazardScript.new()
	hazard_layer.add_child(h)
	h.position.x = view.x + 40.0
	var roll := randf()
	var th_name: String = th["name"]
	if th_name == "Bataklık" and randf() < 0.3:
		h.setup_gas(ground_y)
		if not gas_announced:
			gas_announced = true
			_show_banner(tr("Bataklık gazı! Değersen patlar: ısıtır ama savurur"))
	elif (th_name == "Çöl" or th_name == "Bozkır") and randf() < 0.22:
		h.setup_band(HazardScript.Kind.THERMAL, randf_range(170.0, 230.0), 170.0, ground_y)
		if not thermal_announced:
			thermal_announced = true
			_show_banner(tr("Sıcak hava akımı! İçinden geç, ısın ve yüksel"))
	elif th_name == "Karlı Dağ" and randf() < 0.2:
		# Gizli sıcak kaynak: Karlı Dağ'ın hızlı soğumasına karşı tek kurtuluş
		h.setup_band(HazardScript.Kind.THERMAL, randf_range(120.0, 160.0), 170.0, ground_y)
		if not spring_announced:
			spring_announced = true
			_show_banner(tr("Sıcak su kaynağı! Buharın içinden geç, ısın"))
	elif (th_name == "Karlı Dağ" or th_name == "Harabe" or th_name == "Güneş Ocağı") and randf() < 0.3:
		# Buz sarkıtı: alevin bulunduğu sütuna yakın bir yere düşer
		h.position.x = fire_home_x + speed * (HazardScript.ICICLE_WARN + 0.35) * randf_range(0.7, 1.3) + randf_range(-60.0, 60.0)
		h.setup_icicle(150.0, ground_y)
		h.stone = biome_rules.is_stone_world()
		sfx.play("cold", -14.0)
		if not icicle_announced:
			icicle_announced = true
			_show_banner(tr("Düşen taş! İşaretin altından çekil") if h.stone else tr("Buz sarkıtı! İşaretin altından çekil"))
	elif meters > MOTH_START_M and (not level_mode or level_g >= LV_MOTHS) and randf() < 0.22 + prog * 0.13:
		h.setup_moth(randf_range(280.0, ground_y - 160.0))
		h.target_y = fire.position.y
		if not moth_announced:
			moth_announced = true
			_show_banner(tr("Güve! Alevine doğru gelir, kaç"))
	elif roll < float(wts[0]):
		h.setup_band(HazardScript.Kind.RAIN, randf_range(300.0, 480.0) + prog * 200.0, 170.0, ground_y)
	elif roll < float(wts[0]) + float(wts[1]):
		h.setup_band(HazardScript.Kind.WIND, randf_range(320.0, 440.0), 170.0, ground_y)
		var up := -1.0 if randf() < 0.5 else 1.0
		h.dir = Vector2(randf_range(-0.6, 0.25), up).normalized()
		h.strength = randf_range(WIND_MIN, WIND_MAX) * lerpf(1.0, 1.15, prog)
	else:
		h.position.x = view.x + 80.0
		h.setup_cold(randf_range(300.0, ground_y - 160.0))
	hazards.append(h)
	crashlog.note("engel %d" % h.kind)
	# Bant tipindeki bölgeler üst üste binmesin
	hazard_timer += h.width / maxf(speed, 1.0) if h.kind == HazardScript.Kind.RAIN or h.kind == HazardScript.Kind.WIND or h.kind == HazardScript.Kind.THERMAL else 0.0


## Skor eşiğine ulaşınca anı parçası düşer; kaçırılırsa bir sonraki turda yine gelir
func _shield_blocks(pos: Vector2) -> bool:
	if pw_time["shield"] > 0.0:
		_burst(fire.position, Color(0.6, 0.85, 1.0, 0.9), 20)
		return true
	if comp_shield > 0:
		# İlk Alev: ruh kalkanı önce harcanır (eşya kalkanı saklı kalır)
		comp_shield = 0
		comp_shield_cd = CompanionScript.val_if(companion.kind, comp_lv, "shield")
		_popup(pos + Vector2(-50, -60), tr("Kalkan!"), Color(1.0, 0.95, 0.7))
		_burst(fire.position, Color(1.0, 0.95, 0.7, 0.9), 24)
		_comp_cue(true)
		return true
	if shield_hits <= 0:
		return false
	shield_hits -= 1
	_popup(pos + Vector2(-50, -60), tr("Kalkan!"), Color(1.0, 0.9, 0.5))
	_burst(fire.position, Color(1.0, 0.85, 0.4, 0.9), 24)
	sfx.play("flare", -4.0, 0.0)
	return true


func _update_memory() -> void:
	if shard == null:
		var mi := progress.next_memory(_score(), memory_dropped)
		if mi < 0:
			return
		memory_dropped = mi
		shard = ShardScript.new()
		world.add_child(shard)
		shard.position.x = view.x + 70.0
		var sk: Dictionary = FireScript.SKINS[int(ProgressScript.MEMORIES[mi]["skin"])]
		shard.setup(mi, randf_range(320.0, ground_y - 220.0), sk["mid"])
		_popup(Vector2(view.x - 330.0, 260.0), tr("Bir anı belirdi!"), Color(1.0, 0.9, 0.6))
		sfx.play("cold", -8.0, 0.0)
		return
	shard.position.x -= speed * _boost_k() * get_process_delta_time()
	if shard.position.distance_to(fire.position) < 60.0:
		var m: Dictionary = ProgressScript.MEMORIES[shard.memory_index]
		progress.collect_memory(shard.memory_index)
		picker.owned = progress.skins_owned
		_popup(shard.position + Vector2(-80, 0), tr("Anı: %s!") % tr(m["name"]), Color(1.0, 0.92, 0.65))
		_burst(shard.position, Color(1.0, 0.95, 0.7, 1.0), 40)
		fire.do_flare()
		hud.flash = 1.0
		sfx.play("pickup", 0.0, 0.0)
		_vibrate(60)
		shard.queue_free()
		shard = null
	elif shard.position.x < -80.0:
		shard.queue_free()
		shard = null


## Mıknatıs / alev seli çekim yarıçapı; Kıvılcım'ın getirdiği odun bu kadar uzaktaysa bırakılır
const PULL_R := 300.0
const BUDDY_PULL_R := 520.0


func _collide() -> void:
	var reach := HIT_DIST * progress.reach_mult() * (2.2 if pw_time["magnet"] > 0.0 else 1.0) * RunCards.mult(cards, "reach")
	# 2.02 odun takılması: çekim saniye başına ve dünya kaymasını telafi eder (düşük FPS'te de yetişir);
	# çekilen yakıt PULL_FORCE_T içinde mutlaka alınır, çekim biterse bırakılır ve geride kayar.
	var dt := get_process_delta_time()
	var scroll_px := speed * (1.0 + rush) * _boost_k()
	var tier3 := power_tier() == 3
	var pull_on: bool = float(pw_time["magnet"]) > 0.0 or fever_t > 0.0
	for i in range(woods.size() - 1, -1, -1):
		var w := woods[i]
		var d := w.position.distance_to(fire.position)
		w.pulled = false
		if pull_on and d < PULL_R:
			w.pull_toward(fire.position, 4.8, dt, scroll_px)
		elif w.has_meta("buddy"):
			if d < BUDDY_PULL_R:
				w.pull_toward(fire.position, 7.2, dt, scroll_px)
			else:
				w.remove_meta("buddy")   # alev çok uzaklaştı: bırak, kayıp gitsin
		elif d < 130.0 and tier3:
			# ALEV kademesi: küçük mıknatıs
			w.pull_toward(fire.position, 3.0, dt, scroll_px)
			# çekilen odun alevin yanında asılı kalmasın: çekim alanına girdiyse alınır
			if w.position.distance_to(fire.position) < reach * 1.6:
				d = 0.0
		var forced := false
		if w.pulled:
			d = w.position.distance_to(fire.position) if d > 0.0 else 0.0
			if w.pull_t >= WoodScript.PULL_FORCE_T:
				forced = true
				d = 0.0
		else:
			w.pull_t = 0.0
		if d >= reach:
			continue
		if w.fuel == WoodScript.Fuel.FLINT and w.hits == 0:
			_flint_crack(w)
			if not forced:
				continue
		if w.fuel == WoodScript.Fuel.FLINT and w.hit_cd > 0.0 and not forced:
			continue
		var heat_gain := w.heat() * ProgressScript.wk("heat") * (1.3 if night_event == "frost" else 1.0) * (GOLDEN_HEAT if level_mode and level_twist == "golden" else 1.0) * (1.08 if skin == 7 else 1.0) * RunCards.mult(cards, "heat")
		if w.fuel == WoodScript.Fuel.DRY or w.fuel == WoodScript.Fuel.NORMAL:
			heat_gain += progress.dry_heat_bonus()
		if oil_t > 0.0 and w.fuel != WoodScript.Fuel.OIL:
			heat_gain *= OIL_BOOST
		var pre_temp := temp
		if heat_power and not lane_mode and heat_gain > 0.0 and temp >= temp_max * OVERFLOW_AT:
			_overflow(w)
			heat_gain = 0.0
		temp = minf(temp_max, temp + heat_gain)
		combo = combo + 1 if combo_timer > 0.0 else 1
		if combo >= 3:
			_bump(combo_label, 1.25)
		combo_timer = 2.4 + (0.4 if skin == 4 else 0.0) + RunCards.mult(cards, "combo")
		best_combo = maxi(best_combo, combo)
		seg_combo = maxi(seg_combo, combo)
		var mult := combo_mult()
		bonus += int(w.score() * mult * (1.3 if night_event == "storm" else 1.0) * (2.0 if fever_t > 0.0 else 1.0))
		if combo >= 2:
			sfx.play_combo(combo)
		if first_run and int(stats.get("fever", 0)) == 0 and combo == FIRST_FEVER_COMBO:
			_start_fever()
			_popup(fire.position + Vector2(-120, -200), tr("İlk turuna özel!"), Color(1.0, 0.9, 0.5))
		elif combo >= FEVER_COMBO and combo % FEVER_COMBO == 0:
			# Güneş öfkesi kademesi alev seliyle aynı an: tek yazı, seli o ad duyurur
			_start_fever(tr("GÜNEŞ ÖFKESİ!"))
		elif combo >= 10 and combo % 5 == 0:
			_popup(fire.position + Vector2(-70, -150), tr("Seri x%d!") % mult, Color(1.0, 0.8, 0.35))
			sfx.play("flare", -2.0, 0.0)
		stats["fuel"] = int(stats["fuel"]) + 1
		if w.wet and not wet_taken:
			wet_taken = true
			stats["nowet_score"] = _score() - w.score()
		if w.fuel == WoodScript.Fuel.COAL:
			stats["coal"] = int(stats["coal"]) + 1
		if w.fuel == WoodScript.Fuel.RESIN:
			resin_timer = 2.5
		if w.fuel == WoodScript.Fuel.METEOR or w.fuel == WoodScript.Fuel.CHEST:
			_random_event_pickup(w)
		if NEW_FUEL_WORLD.has(w.fuel):
			_new_fuel_pickup(w)
		if w.gift:
			var gl := progress.add_gift()
			sfx.play("gift", -4.0, 0.05)
			_popup(w.position + Vector2(-60, -90), tr("Hediye! +%d Kor") % ProgressScript.GIFT_KOR, Color(1.0, 0.45, 0.45))
			if gl != "":
				_show_banner(gl)
		crashlog.note("yakıt " + w.fuel_name())
		_pickup_feedback(w.position, heat_gain, w.score(), w.glow_color(), w.fuel)
		_last_second_check(pre_temp)
		woods.remove_at(i)
		_suck_into_fire(w)


## Fener dizileri, tek meşaleler ve yere yakın kuru çalılar gelir; değince tutuşur
func _update_beacons(delta: float) -> void:
	light_chain_t -= delta
	if light_chain_t <= 0.0:
		light_chain = 0
	if meters > BEACON_START_M and pace_phase != 1 and boss_t <= 0.0 and not level_mode:
		beacon_timer -= delta
		if beacon_timer <= 0.0 and _screen_busy() >= 2:
			beacon_timer = 1.0
		elif beacon_timer <= 0.0:
			beacon_timer = randf_range(12.0, 20.0)
			_spawn_beacons()
	# Fener bölümünün derecesi: yakılan ya da yakılmadan geride kalan her fener bir kez sayılır
	if seg_kind == "lanterns":
		for b in beacons:
			if b.has_meta("seg_n") or not (b.lit or b.position.x < fire.position.x - 90.0):
				continue
			b.set_meta("seg_n", true)
			seg_seen += 1
			level_pseen += 1
			if b.lit:
				seg_good += 1
				_obj_clean_pass()
	var reach := 52.0 * progress.reach_mult()
	for b in beacons:
		if b.lit or fire.position.distance_to(b.hit_point()) > reach:
			continue
		b.light()
		light_chain = light_chain + 1 if light_chain_t > 0.0 else 1
		light_chain_t = 3.5
		stats["lit"] = int(stats["lit"]) + 1
		_add_thrill(Vector2.ZERO)
		var pts := LIGHT_SCORE * light_chain
		bonus += pts
		temp = minf(temp_max, temp + LIGHT_HEAT)
		fire.pulse_ring(Color(1.0, 0.8, 0.4))
		_burst(b.position, Color(1.0, 0.75, 0.35, 1.0), 26, 240.0)
		var txt := "+%d" % pts
		if light_chain >= 2:
			txt = tr("Zincir x%d  +%d") % [light_chain, pts]
		_popup(b.position + Vector2(-40, -60), txt, Color(1.0, 0.85, 0.45))
		sfx.play_combo(light_chain + 2, -6.0)
		sfx.play("flare", -6.0, 0.1)
		_vibrate(20)
		if not lantern_announced:
			lantern_announced = true
			_show_banner(tr("Değdiğin her şeyi tutuştur! Art arda yakarsan zincir"))


func _spawn_beacons() -> void:
	var x0 := view.x + 80.0
	var roll := randf()
	if roll < 0.55:
		# Hafif kavisli fener dizisi
		var n := randi_range(3, 5)
		var y0 := randf_range(300.0, ground_y - 420.0)
		var amp := randf_range(-140.0, 140.0)
		for i in n:
			var k := float(i) / float(maxi(n - 1, 1))
			_add_beacon(BeaconScript.Kind.LANTERN, Vector2(x0 + i * 210.0, y0 + sin(k * PI) * amp))
	elif roll < 0.8:
		var n2 := randi_range(2, 3)
		for i in n2:
			_add_beacon(BeaconScript.Kind.TORCH, Vector2(x0 + i * 300.0, randf_range(ground_y - 420.0, ground_y - 220.0)))
	else:
		# Kuru çalı: alçaktan geçmek gerekir, yere değme!
		_add_beacon(BeaconScript.Kind.BUSH, Vector2(x0, ground_y - 95.0))


func _add_beacon(k: BeaconScript.Kind, p: Vector2) -> void:
	var b := BeaconScript.new()
	world.add_child(b)
	world.move_child(b, 0)
	b.position.x = p.x
	b.setup(k, p.y, ground_y)
	beacons.append(b)


func _pick_run_goal() -> void:
	run_goal_done = false
	var g: Dictionary = RUN_GOALS[randi() % RUN_GOALS.size()]
	var target := 0
	if str(g["stat"]) == "meters":
		target = clampi(int(roundf(progress.best_m * 0.5 / 50.0)) * 50, 100, 600)
	else:
		var ts: Array = g["t"]
		target = int(ts[randi() % ts.size()])
	run_goal = {"stat": g["stat"], "name": g["name"], "target": target}
	_goal_show = 3.0
	_goal_last = -1


func _run_goal_value() -> int:
	match str(run_goal.get("stat", "")):
		"fuel":
			return int(stats["fuel"])
		"coal":
			return int(stats["coal"])
		"near":
			return int(stats["near"])
		"combo":
			return best_combo
		"lit":
			return int(stats["lit"])
		"meters":
			return int(meters - start_m)
	return 0


func _update_run_goal() -> void:
	if run_goal.is_empty() or run_goal_done:
		return
	if _run_goal_value() >= int(run_goal["target"]):
		run_goal_done = true
		Analytics.event(Analytics.TASK_COMPLETE, {"kind": "run_goal", "stat": str(run_goal.get("stat", ""))})
		progress.kor += RUN_GOAL_KOR
		progress.kor_lifetime += RUN_GOAL_KOR
		_goal_toast(tr("Görev tamamlandı!"), tr(run_goal["name"]) + "   " + tr("+%d Kor") % RUN_GOAL_KOR)
		_burst(fire.position, Color(1.0, 0.85, 0.4, 1.0), 30, 300.0)
		sfx.play("chime", -2.0, 0.0)
		_vibrate(40)


## Görev tamamlanınca ekranın üst-ortasında kısa, parlak bir kart: büyüyerek gelir, 1,8 sn kalır, kaybolur
func _goal_toast(title: String, sub: String) -> void:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.12, 0.06, 0.03, 0.9)
	st.border_color = Color(1.0, 0.8, 0.4, 0.9)
	st.set_border_width_all(3)
	st.set_corner_radius_all(26)
	st.content_margin_left = 34
	st.content_margin_right = 34
	st.content_margin_top = 14
	st.content_margin_bottom = 16
	st.shadow_color = Color(1.0, 0.6, 0.2, 0.35)
	st.shadow_size = 18
	pc.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	pc.add_child(v)
	v.add_child(_rl(34, true, Color(1.0, 0.88, 0.45)))
	v.add_child(_rl(22, false, Color(1.0, 0.95, 0.88)))
	for l in v.get_children():
		(l as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	(v.get_child(0) as Label).text = title
	(v.get_child(1) as Label).text = sub
	ui_layer.add_child(pc)
	pc.reset_size()
	var gy := free_slot(view.y * 0.24, pc.size.y, _note_rects(pc), top_inset + 140.0, ground_y - 40.0)
	pc.position = Vector2((view.x - pc.size.x) * 0.5, gy)
	pc.set_meta("slot_y", gy)
	pc.add_to_group("goal_toast")
	pc.pivot_offset = pc.size * 0.5
	pc.scale = Vector2(0.6, 0.6)
	pc.modulate.a = 0.0
	var tw := pc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pc, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pc, "modulate:a", 1.0, 0.18)
	tw.chain().tween_interval(1.8)
	tw.chain().tween_property(pc, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(pc.queue_free)


func _run_goal_text() -> String:
	if run_goal.is_empty():
		return ""
	return tr("Görev: %d/%d %s") % [mini(_run_goal_value(), int(run_goal["target"])), int(run_goal["target"]), tr(run_goal["name"])]


## Her turun ilk 200 m'si daha yumuşak: önce öğren, sonra zorlaşsın
## Zorluk 0..1: başta yavaş, sonda hızlı yükselir. Her dünyanın başında kısa bir nefes payı.
func _diff() -> float:
	if level_mode:
		# Bölümde zorluk tabanı bölümün yerine bağlı; bölüm içinde hafifçe artar
		return clampf(pow(clampf((start_m + (meters - start_m) * 0.12) / FINAL_M, 0.0, 1.0), DIFF_POW), 0.0, 1.0)
	var d := pow(clampf(meters / FINAL_M, 0.0, 1.0), DIFF_POW)
	var into := fmod(meters, 300.0)
	if meters >= 300.0 and into < BREATHER_M:
		d -= 0.05 * (1.0 - into / BREATHER_M)
	return clampf(d, 0.0, 1.0)


func _early_mult() -> float:
	# İlk 200 m'de soğuma %15 yavaş, 300 m'ye doğru normale döner
	return lerpf(0.85, 1.0, clampf((meters - 200.0) / 100.0, 0.0, 1.0))


## Yardım eli: art arda sönülen bölümde ısı kaybı ve geçit boşlukları yumuşar
func _assist_decay() -> float:
	return [1.0, 0.9, 0.8][level_assist] if level_mode else 1.0


func _assist_gap() -> float:
	return [1.0, 1.08, 1.16][level_assist] if level_mode else 1.0


## "Son kıvılcım": ısı kritikken bölümde bir kez alevin önüne kuru odun gelir (kıl payı kurtuluş anı).
## Geçit varsa odun boşluğun hizasına konur ki kayaya gömülmesin.
func _update_rescue() -> void:
	if not level_mode or rescue_used or state != State.PLAYING or boss_t > 0.0:
		return
	if temp > temp_max * RESCUE_AT or meters - start_m < 20.0:
		return
	rescue_used = true
	rescue_at = run_seconds
	var y := fire.position.y
	var ty := segments.next_target_y(fire.position.x) if segments != null else -1.0
	if ty > 0.0:
		y = ty
	y = clampf(y, 260.0, ground_y - 140.0)
	_add_wood(fire.position.x + 300.0, y, WoodScript.Fuel.DRY)
	fire.pulse_ring(Color(1.0, 0.8, 0.4))
	_show_banner(tr("Son kıvılcım! Önündeki odunu yakala"), true)
	sfx.play("flare", -6.0, 0.0)


## İlk 3 tur biraz daha yavaş soğur: yeni oyuncu oyunu öğrenirken hemen sönmesin
func _newbie_mult() -> float:
	var runs := int(progress.life["runs"])
	# İlk dünyada ısı kaybı yumuşak: odun toplamak zorunlu iş değil, hızlanmanın ödülü olsun.
	# 1.88: yalnızca ilk üç bölümde (1-4..1-7 uzun bölümlerde bile çok kolaydı)
	var w1 := 0.85 if level_mode and level_g < 3 else 1.0
	if runs >= 3 or daily_run:
		return w1
	return (0.7 + runs * 0.1) * w1


func _update_biome_event(delta: float) -> void:
	event_overlay.size = view
	if bev_name == "":
		if bev_at > 0.0 and meters >= bev_at and chase_t <= 0.0 and not (level_mode and (pace_phase == 1 or boss_t > 0.0)) and backdrop.theme_index != backdrop.FINAL_THEME:
			bev_at = -1.0
			_start_biome_event()
		return
	bev_t -= delta
	bev_tick -= delta
	var total: float = BEV_LEN[bev_name]
	var k := 1.0 - bev_t / total
	var fade := clampf(minf(k * 5.0, (1.0 - k) * 5.0), 0.0, 1.0)
	match bev_name:
		"sand":
			event_overlay.color = Color(0.62, 0.45, 0.25, 0.38 * fade)
			bev_wind = Vector2(-520.0, sin(k * 20.0) * 160.0) * fade
		"fog":
			event_overlay.color = Color(0.55, 0.6, 0.6, 0.5 * fade)
		"twister":
			bev_wind = Vector2(0.0, sin(k * 16.0) * 900.0) * fade
		"avalanche", "rubble":
			event_overlay.color = Color(0.8, 0.88, 1.0, 0.12 * fade) if bev_name == "avalanche" else Color(0.3, 0.2, 0.15, 0.15 * fade)
			if bev_tick <= 0.0 and bev_t > 1.2 and not blaze_on:
				bev_tick = 0.9
				var h: HazardScript = HazardScript.new()
				hazard_layer.add_child(h)
				h.position.x = fire_home_x + speed * (HazardScript.ICICLE_WARN + 0.35) * randf_range(0.6, 1.4) + randf_range(-80.0, 80.0)
				h.setup_icicle(150.0, ground_y)
				h.stone = biome_rules.is_stone_world()
				hazards.append(h)
				shake = maxf(shake, 0.3)
		"sparkfall":
			event_overlay.color = Color(1.0, 0.5, 0.2, 0.08 * fade)
			if bev_tick <= 0.0:
				bev_tick = 0.45
				_add_wood(randf_range(view.x * 0.4, view.x + 60.0), randf_range(170.0, 260.0), WoodScript.Fuel.LEAF)
	if bev_t <= 0.0:
		_end_biome_event()
		stats["events"] = int(stats.get("events", 0)) + 1
		bonus += 40
		_popup(fire.position + Vector2(-70, -150), tr("Atlattın! +40"), Color(1.0, 0.9, 0.6))


func _update_spirit() -> void:
	if state != State.PLAYING or spirit_at < 0.0 or meters < spirit_at or spirit != null:
		return
	if chase_t > 0.0 or bev_name != "" or meters > FINAL_M - 200.0:
		spirit_at = meters + 60.0  # uygun bir ana ertele
		return
	spirit_at = -1.0
	pressing = false
	pause_btn.hide()
	spirit = SpiritScript.new()
	spirit.view = view
	ui_layer.add_child(spirit)
	spirit.build(menu.theme)
	spirit.chosen.connect(_on_spirit_chosen)
	sfx.play("chime", -2.0, 0.0)
	_vibrate(40)
	crashlog.note("eski ruh")
	if autoplay:
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if spirit != null:
				if shots_mode:
					_save_shot("spirit")
				spirit.pick("power"))


## Görüntü modu: anlık ekran görüntüsü (telefon / tablet / final adıyla)
func _save_shot(base: String) -> void:
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("user://shots")
	var n := base + ("_f" if finale_test else ("_tab" if OS.get_cmdline_user_args().has("--tab") else "")) + ".png"
	img.save_png("user://shots/" + n)
	print("SHOT ", n)


func _on_spirit_chosen(id: String) -> void:
	spirit = null
	if state == State.PLAYING:
		pause_btn.visible = not paused
		if paused:
			pause_box.move_to_front()
	stats["spirit"] = int(stats.get("spirit", 0)) + 1
	match id:
		"power":
			_start_fever()
			fever_t = SPIRIT_POWER_T
			resin_timer = maxf(resin_timer, SPIRIT_POWER_T)
		"kor":
			progress.kor += SPIRIT_KOR
			progress.save()
			_popup(fire.position + Vector2(-80, -150), tr("+%d Kor") % SPIRIT_KOR, Color(0.8, 0.92, 1.0))
			sfx.play("pickup", 0.0, 0.0)
		_:
			_popup(fire.position + Vector2(-90, -150), tr("Ruh kayboldu"), Color(0.75, 0.85, 1.0, 0.8))
	if autoplay:
		print("AUTOPLAY spirit ", id)


## Biyom kuralının zamanlı olayları (sıcak hava dalgası, gaz kabarcığı)
func _biome_rule_tick(delta: float) -> void:
	match biome_rules.update(delta, view):
		"heatwave":
			_show_banner(tr("Sıcak hava dalgası!\nBirkaç saniye neredeyse soğumazsın"))
			fire.do_flare()
			fire.pulse_ring(Color(1.0, 0.6, 0.25))
			sfx.play("flare", -4.0, 0.0)
		"gas":
			var h: HazardScript = HazardScript.new()
			hazard_layer.add_child(h)
			h.position.x = view.x + randf_range(40.0, 160.0)
			h.setup_gas(ground_y)
			hazards.append(h)


## Orman kuralı: arada bir normal odun yerine 5 ateş böceği alevin hizasından dalgalı bir yol çizer.
## Odunla aynı sırayı bekler, bu yüzden ekranı kalabalıklaştırmaz.
func _spawn_firefly_path() -> void:
	var y0 := clampf(fire.position.y, 300.0, ground_y - 260.0)
	var dir := -1.0 if y0 > ground_y * 0.55 else 1.0
	for i in 5:
		_add_wood(view.x + 60.0 + i * 80.0, y0 + dir * sin(i * 0.8) * 120.0, WoodScript.Fuel.FIREFLY)
	if not firefly_announced:
		firefly_announced = true
		_show_banner(tr("Ateş böcekleri! Yollarını izle, ısın"))


func _start_biome_event() -> void:
	var names := {"Orman": "sparkfall", "Bozkır": "twister", "Çöl": "sand", "Bataklık": "fog", "Karlı Dağ": "avalanche", "Harabe": "rubble"}
	var th_name: String = backdrop.current()["name"]
	if not names.has(th_name):
		return
	bev_name = names[th_name]
	bev_t = BEV_LEN[bev_name]
	bev_tick = 0.5
	var titles := {"sparkfall": tr("Kıvılcım yağmuru!\nDüşen yaprakları kap"), "twister": tr("Hortum!\nRüzgâr seni aşağı yukarı savuruyor"), "sand": tr("Kum fırtınası!\nGörüş azaldı, rüzgâr seni geri itiyor"), "fog": tr("Sis çöktü!\nAteş böceklerini izle"), "avalanche": tr("Çığ!\nBuz sarkıtları peş peşe düşüyor"), "rubble": tr("Harabe çöküyor!\nTaşların altından çekil")}
	_show_banner(titles[bev_name])
	sfx.play("die", -10.0, 0.0)
	_vibrate(80)
	shake = maxf(shake, 0.6)
	if bev_name == "fog":
		var cy := randf_range(320.0, ground_y - 320.0)
		for i in 6:
			_add_wood(view.x + 60.0 + i * 70.0, cy + sin(i * 1.3) * 90.0, WoodScript.Fuel.FIREFLY)
	crashlog.note("biyom olayı " + bev_name)


func _end_biome_event() -> void:
	bev_name = ""
	bev_t = 0.0
	bev_wind = Vector2.ZERO
	if event_overlay != null:
		event_overlay.color = Color(0, 0, 0, 0)


func _update_split(delta: float) -> void:
	# Dikenli dal yalnızca serbest uçuşta: bölümlerin her biri kendi olaylarıyla gelir
	if level_mode or meters < SPLIT_START_M or chase_t > 0.0:
		return
	split_timer -= delta
	if split_timer > 0.0:
		return
	if pace_phase == 1 or boss_t > 0.0 or _screen_busy() > 0:
		split_timer = 1.0
		return
	split_timer = randf_range(50.0, 80.0)
	var w := 640.0
	var y := randf_range(view.y * 0.42, view.y * 0.55)
	var x := view.x + 60.0
	var h: HazardScript = HazardScript.new()
	hazard_layer.add_child(h)
	h.position.x = x
	h.setup_ledge(y, w)
	hazards.append(h)
	# Üst: kömür ve kuru odun, ama buz kristali; alt: sıradan odun, güvenli
	_add_wood(x + 300.0, y - 160.0, WoodScript.Fuel.COAL)
	var c: HazardScript = HazardScript.new()
	hazard_layer.add_child(c)
	c.position.x = x + 450.0
	c.setup_cold(y - 230.0)
	hazards.append(c)
	_add_wood(x + 300.0, y + 165.0, WoodScript.Fuel.NORMAL)
	spawn_timer = maxf(spawn_timer, w / maxf(speed, 1.0))
	hazard_timer = maxf(hazard_timer, w / maxf(speed, 1.0))
	if not split_announced:
		split_announced = true
		_show_banner(tr("Yol ikiye ayrılıyor!\nÜstü zengin ama tehlikeli, altı güvenli"))


func _update_chase(delta: float) -> void:
	chase.height = view.y
	if level_mode and level_type == "escape":
		_update_escape(delta)
		return
	if chase_warn > 0.0:
		# Önce uyarı: sol kenarda karanlık kıpırdar, sonra gelir
		chase_warn -= delta
		chase.edge_x = -200.0 + 60.0 * (1.0 - chase_warn / CHASE_WARN) + sin(chase_warn * 14.0) * 12.0
		if chase_warn <= 0.0:
			chase_t = CHASE_LEN
			chase_hit = false
		return
	if chase_t <= 0.0:
		if meters > CHASE_START_M:
			chase_timer -= delta
			if chase_timer <= 0.0:
				chase_warn = CHASE_WARN
				_show_banner(tr("Soğuk geliyor!\nAlevin ortada kalsın, sola kayma. Hızlı sağa kaydırırsan atılırsın"))
				sfx.play("die", -14.0, 0.0)
				_vibrate(40)
		return
	chase_t -= delta
	var k := 1.0 - chase_t / CHASE_LEN
	# Karanlık alevin hemen arkasında durur: ortada kalan alev değmez,
	# rüzgârla ya da sola savrulursan üşütür; sağa atılmak ekstra güvenlik ve puan verir.
	var peak := fire_home_x - 80.0
	if k < 0.4:
		chase.edge_x = lerpf(-200.0, peak, k / 0.4)
	elif k < 0.75:
		chase.edge_x = peak + sin((k - 0.4) * 30.0) * 18.0
	else:
		chase.edge_x = lerpf(peak, -260.0, (k - 0.75) / 0.25)
	if fire.position.x < chase.edge_x + 30.0:
		chase_hit = true
		world_hit = true
		temp -= CHASE_COLD * delta
		hud.flash = maxf(hud.flash, 0.4)
		shake = maxf(shake, 0.25)
	if chase_t <= 0.0:
		chase.edge_x = -200.0
		chase_timer = randf_range(55.0, 85.0)
		stats["chase"] = int(stats.get("chase", 0)) + 1
		var pts := 30 if chase_hit else 80
		bonus += pts
		_popup(fire.position + Vector2(-80, -150), (tr("Kaçtın! +%d") if not chase_hit else tr("Kurtuldun +%d")) % pts, Color(0.85, 0.75, 1.0))
		sfx.play("fever", -6.0, 0.0)


func _dash() -> void:
	if heat_power and not lane_mode:
		_boost()
		return
	if dash_cd > 0.0 or paused:
		return
	dash_cd = 1.0 * RunCards.mult(cards, "dash_cd")
	var golge := CompanionScript.val_if(companion.kind, comp_lv, "dash")
	# Gölge: atılma ısı harcamaz, koruma süresi uzar
	dash_t = 0.3 * (1.0 + maxf(golge, 0.0) / 100.0)
	pressing = false
	if golge > 0.0:
		_comp_cue()
	if not lane_mode:
		temp = maxf(0.0, temp - _dash_cost())
		vel = Vector2(DASH_SPEED, minf(vel.y, 0.0) * 0.3 - 120.0)
	fire.do_flare()
	fire.swell(0.6)
	_burst(fire.position, Color(1.0, 0.75, 0.35, 1.0), 22, 260.0)
	sfx.play("boost", -2.0, 0.1)
	_vibrate(25)
	stats["dash"] = int(stats.get("dash", 0)) + 1


## Atılımda parçalanan yumuşak engeller: güve, yağmur, soğuk akım, buz sarkıtı, dikenli sarmaşık (taş değil)
func _soft_hazard(h: Node2D) -> bool:
	match h.kind:
		HazardScript.Kind.MOTH, HazardScript.Kind.RAIN, HazardScript.Kind.COLD, HazardScript.Kind.LEDGE:
			return true
		HazardScript.Kind.ICICLE:
			return not h.stone
	return false


func _smash_hazard(h: Node2D) -> void:
	var zone: bool = h.kind == HazardScript.Kind.RAIN or h.kind == HazardScript.Kind.COLD
	var p := fire.position if zone else h.position
	_smash_fx(p, Color(0.8, 0.9, 1.0, 0.95) if h.kind != HazardScript.Kind.MOTH and h.kind != HazardScript.Kind.LEDGE else Color(0.7, 0.55, 0.4, 0.95))
	if zone:
		# Bölge engeli: atılım içinden geçerken etkilemez, alev buhar çıkarır
		return
	var i := hazards.find(h)
	if i >= 0:
		hazards.remove_at(i)
	h.queue_free()


## Alev atılımı: ısının %18'ini harcar, 1,3 sn hızlanır, puan x2, yumuşak engelleri parçalar
func _boost() -> bool:
	if paused or state != State.PLAYING:
		return false
	if not can_boost():
		if boost_t <= 0.0 and dash_cd <= 0.0 and boost_no_t <= 0.0:
			boost_no_t = 1.2
			_popup(fire.position + Vector2(-70, -120), tr("Isı az!"), Color(0.7, 0.85, 1.0))
			sfx.play("sizzle", -12.0, 0.1)
		return false
	var golge := CompanionScript.val_if(companion.kind, comp_lv, "dash")
	if golge > 0.0:
		_comp_cue()
	temp = maxf(1.0, temp - boost_cost())
	boost_t = BOOST_TIME
	dash_t = maxf(dash_t, BOOST_IFRAME * (1.0 + maxf(golge, 0.0) / 100.0))
	dash_cd = (BOOST_TIME + 0.2) * RunCards.mult(cards, "dash_cd")
	pressing = false
	vel = Vector2(DASH_SPEED * 0.5, minf(vel.y, 0.0) * 0.3 - 120.0)
	power_hint_done = true
	run_intro_t = 0.0
	fire.do_flare()
	fire.swell(0.8)
	fire.pulse_ring(Color(1.0, 0.75, 0.35))
	_burst(fire.position, Color(1.0, 0.75, 0.35, 1.0), 30, 320.0)
	zoom_kick = maxf(zoom_kick, 0.03)
	shake = maxf(shake, 0.25)
	sfx.play("boost", 0.0, 0.1)
	_vibrate(35)
	stats["dash"] = int(stats.get("dash", 0)) + 1
	stats["boost"] = int(stats.get("boost", 0)) + 1
	return true


## Isı doluyken odun: ısı taşar, yalnız küçük Kor (iki taşmada 1). İlk iki kez atılım ipucu
func _overflow(w: Node2D) -> void:
	overflow_n += 1
	stats["overflow"] = int(stats.get("overflow", 0)) + 1
	var txt := tr("Taşan ısı")
	if overflow_n % 2 == 0:
		progress.kor += 1
		progress.kor_lifetime += 1
		txt += "  " + tr("+%d Kor") % 1
	if overflow_hints < 2:
		overflow_hints += 1
		txt += "\n" + tr("Isı doluyken atıl, boşa gitmesin")
	_popup(w.position + Vector2(-80, -90), txt, Color(1.0, 0.7, 0.45))


## Isın dolu ipucu: ilk bölümlerde ilk kez %70'e çıkınca bir kez
func _power_hint() -> void:
	if power_hint_done or state != State.PLAYING or run_intro_t > 0.0:
		return
	if progress.feat_seen.has("boost_hint"):
		power_hint_done = true
		return
	if level_mode and level_g >= 14:
		power_hint_done = true
		return
	if power_tier() == 3 and meters - start_m > 25.0:
		power_hint_done = true
		progress.feat_seen.append("boost_hint")
		progress.save()
		_show_banner(tr("Isın dolu! Sağa kaydır ya da düğmeye bas: alev atılımı"), true)
		if boost_btn != null:
			boost_btn.hint_t = 4.0


## Test oyuncusu: önümüzde atılım boyunca katı engel (kaya geçidi, kapı, fıskiye...) ya da patron yoksa
func _bot_path_clear() -> bool:
	if not can_boost() or boss_t > 0.0 or boss_fx.active or run_intro_t > 0.0:
		return false
	var fx := fire.position.x
	var reach := fx + speed * BOOST_SPEED * BOOST_TIME + 260.0
	for pl: Dictionary in segments.pillars:
		if not pl["done"] and float(pl["x"]) > fx - 60.0 and float(pl["x"]) < reach:
			return false
	for ob in obstacles:
		if ob.passed or ob.kind == ObstacleScript.Kind.FOG or ob.kind == ObstacleScript.Kind.BAT or ob.kind == ObstacleScript.Kind.TUMBLE:
			continue
		if ob.screen_space() or (ob.position.x > fx - 120.0 and ob.position.x < reach):
			return false
	for f in fields:
		if f.kind == FieldScript.Kind.VORTEX and f.position.x > fx - 100.0 and f.position.x < reach:
			return false
	for h in hazards:
		if h.kind == HazardScript.Kind.ICICLE and h.stone and h.position.x > fx - 60.0 and h.position.x < reach:
			return false
	return true


## Seri +1 (atılımla parçalama ya da atılımda geçit)
func _combo_up() -> void:
	combo = combo + 1 if combo_timer > 0.0 else 1
	combo_timer = 2.4 + (0.4 if skin == 4 else 0.0) + RunCards.mult(cards, "combo")
	best_combo = maxi(best_combo, combo)
	seg_combo = maxi(seg_combo, combo)
	if combo >= 3:
		_bump(combo_label, 1.25)
	if combo >= 2:
		sfx.play_combo(combo)


## Atılımla yumuşak engel parçalandı: patlama, küçük sabit ödül, seri +1
func _smash_fx(p: Vector2, col: Color) -> void:
	bonus += SMASH_SCORE
	if KINDLING:
		temp = minf(temp_max, temp + temp_max * SMASH_REFUND)
	stats["smash"] = int(stats.get("smash", 0)) + 1
	_combo_up()
	_burst(p, col, 28, 360.0)
	_burst(p, Color(1.0, 0.75, 0.35, 1.0), 16, 280.0)
	_popup(p + Vector2(-50, -80), tr("Parçaladın!"), Color(1.0, 0.85, 0.5))
	shake = maxf(shake, 0.3)
	sfx.play("smash", -4.0, 0.15)
	_vibrate(30)


func _start_fever(title := "") -> void:
	juice.flash(Color(1.0, 0.95, 0.7), 0.35, 0.4)
	zoom_kick = maxf(zoom_kick, 0.05)
	fever_t = FEVER_TIME
	resin_timer = maxf(resin_timer, FEVER_TIME)
	stats["fever"] = int(stats.get("fever", 0)) + 1
	_show_banner(title if title != "" else tr("ALEV SELİ!"))
	sfx.play("fever", -2.0, 0.0)
	_burst(fire.position, Color(1.0, 0.95, 0.6, 1.0), 50, 380.0)
	fire.pulse_ring(Color(1.0, 0.9, 0.5))
	sfx.play("flare", 0.0, 0.0)
	shake = maxf(shake, 0.5)
	_vibrate(60)
	crashlog.note("alev seli")


## Toplanan yakıt ateşe doğru çekilip küçülerek yok olur
func _suck_into_fire(w: Node2D) -> void:
	w.set_process(false)
	var tw := w.create_tween()
	tw.set_parallel(true)
	tw.tween_property(w, "position", fire.position + Vector2(0, -10), 0.14).set_ease(Tween.EASE_IN)
	tw.tween_property(w, "scale", Vector2(0.15, 0.15), 0.14)
	tw.tween_property(w, "modulate", Color(2.0, 1.6, 1.0, 0.0), 0.14)
	tw.chain().tween_callback(w.queue_free)


## Toplama hissi: sarsıntı, kıvılcım patlaması, alevin şişmesi, katmanlı ses
func _pickup_feedback(pos: Vector2, heat_gain: float, pts: int, col: Color, kind: int) -> void:
	var big := kind == WoodScript.Fuel.COAL or kind == WoodScript.Fuel.RESIN or kind == WoodScript.Fuel.FLINT
	if big:
		shake = maxf(shake, 0.45)
		fire.pulse_ring(Color(col.lightened(0.3), 1.0))
	fire.do_flare()
	fire.swell(1.0 if big else 0.6)
	fire.kick(-4.0 if big else -2.5)   # yutarken alev bir an basılıp yaylanır
	if big:
		_hitstop(0.035)
		juice.flash(Color(1.0, 0.75, 0.4), 0.12, 0.2)
	_bump(score_label, 1.12)
	_burst(pos, Color(col, 1.0), 36 if big else 14, 300.0 if big else 200.0)
	embers.suck(pos, 10 if big else 6)
	_popup(pos, "+%d°" % int(heat_gain), Color(col.lightened(0.25), 1.0))
	sfx.play("wood", -1.0 if big else -3.0)
	if not sfx.has_sample("wood"):
		sfx.play("flare", -6.0, 0.2)
	if kind == WoodScript.Fuel.WET:
		sfx.play("sizzle", -10.0)
	_vibrate(45 if big else 25)
	_add_sun_charge(2.0 if big else 1.0)
	# 2.09: patron varken her odun patrona ateş topu fırlatır, can çubuğu düşer
	if boss_t > 0.0 and boss_fx.active and boss_fx.max_hp <= 0 and not boss_fx.in_intro() and state == State.PLAYING:
		boss_fx.wood_hit(fire.position)
		boss_t = maxf(0.0001, boss_t - BOSS_HIT_SEC)
		_popup(boss_fx.boss_pos() + Vector2(-150, 60), tr("İsabet!"), Color(1.0, 0.75, 0.35))
		sfx.play("boss_hit", -4.0, 0.1)
		shake = maxf(shake, 0.25)


func _update_powerups(delta: float) -> void:
	# Güçlendiriciler seyrek: biri etkinken ya da ekrandayken yenisi gelmez
	var active := false
	for k: String in pw_time.keys():
		if float(pw_time[k]) > 0.0:
			active = true
	if meters > 8.0 and not active and powerups.is_empty() and pace_phase != 1 and boss_t <= 0.0:
		powerup_timer -= delta
	if powerup_timer <= 0.0:
		powerup_timer = randf_range(30.0, 45.0)
		var pu: PowerupScript = PowerupScript.new()
		world.add_child(pu)
		pu.position.x = view.x + 60.0
		pu.setup(_pick_power(), randf_range(260.0, ground_y - 160.0))
		powerups.append(pu)
	var reach := 58.0 * progress.reach_mult()
	for i in range(powerups.size() - 1, -1, -1):
		var pu := powerups[i]
		pu.position.x -= speed * _boost_k() * delta
		if pu.position.distance_to(fire.position) < reach:
			stats["powers"] = int(stats["powers"]) + 1
			crashlog.note("güç " + pu.label())
			match pu.kind:
				PowerupScript.Kind.SHIELD:
					pw_time["shield"] = pu.duration() * progress.power_mult()
				PowerupScript.Kind.MAGNET:
					pw_time["magnet"] = pu.duration() * progress.power_mult()
				PowerupScript.Kind.SLOW:
					pw_time["slow"] = pu.duration() * progress.power_mult()
				PowerupScript.Kind.HEAT:
					temp = minf(temp_max, temp + 40.0)
					fire.swell(1.2)
			_popup(pu.position + Vector2(-60, -50), tr(pu.label()) + "!", pu.color())
			_burst(pu.position, Color(pu.color(), 1.0), 36, 300.0)
			shake = maxf(shake, 0.4)
			sfx.play("cold", -6.0, 0.0)
			sfx.play("pickup", -4.0)
			_vibrate(40)
			pu.queue_free()
			powerups.remove_at(i)
		elif pu.position.x < -80.0:
			pu.queue_free()
			powerups.remove_at(i)


# ---------------------------------------------------------------- efektler

## Alevin durum animasyonları: dalış duruşu, hız izi, kenar uyarısı (fire.gd yumuşakça geçirir)
func _update_fire_pose() -> void:
	fire.dive = dive_t > 0.0
	fire.motion = Vector2(speed * (1.0 + rush) * _boost_k() + vel.x, vel.y)
	var top := 170.0
	var floor_y := ground_y - 30.0
	fire.edge_top_dy = top - 40.0 - fire.position.y
	fire.edge_bot_dy = ground_y - fire.position.y
	var on := run_intro_t <= 0.0
	fire.edge_top = clampf(1.0 - (fire.position.y - top) / EDGE_WARN, 0.0, 1.0) if on and vel.y < 200.0 else 0.0
	fire.edge_bot = clampf(1.0 - (floor_y - fire.position.y) / EDGE_WARN, 0.0, 1.0) if on and vel.y > -200.0 else 0.0


## Son anda: ısı neredeyse bitmişken yakıt kurtarırsa kısa övgü, küçük Kor ödülü, seriye sayılır
func _last_second_check(pre_temp: float) -> void:
	if last_save_cd > 0.0 or state != State.PLAYING or pre_temp >= temp_max * LAST_SAVE_FRAC or temp <= pre_temp or lb_t > 0.0:
		return
	last_save_cd = LAST_SAVE_CD
	stats["last_save"] = int(stats.get("last_save", 0)) + 1
	progress.kor += LAST_SAVE_KOR
	progress.kor_lifetime += LAST_SAVE_KOR
	combo += 1
	combo_timer = maxf(combo_timer, 2.4)
	best_combo = maxi(best_combo, combo)
	seg_combo = maxi(seg_combo, combo)
	_popup(fire.position + Vector2(-90, -170), tr("Son anda! +%d Kor") % LAST_SAVE_KOR, Color(1.0, 0.9, 0.55))
	fire.pulse_ring(Color(1.0, 0.9, 0.55))
	sfx.play("chime", -6.0, 0.05)
	_vibrate(30)


## Alevin bakışı: yakındaki tehlikeye döner ve korkar, yoksa gidiş yönüne bakar
func _update_face() -> void:
	var look := Vector2(1.0, clampf(vel.y / 700.0, -1.0, 1.0))
	var fear := 0.0
	for h in hazards:
		if h.kind != HazardScript.Kind.MOTH and h.kind != HazardScript.Kind.ICICLE and h.kind != HazardScript.Kind.COLD:
			continue
		var d: Vector2 = h.position - fire.position
		var dl := d.length()
		if d.x > -40.0 and dl < 340.0:
			var f := 1.0 - dl / 340.0
			if f > fear:
				fear = f
				look = d / maxf(dl, 1.0)
	fire.look = look
	fire.fear = fear
	_update_face_moods()


## Yüz ifadesi girdileri: kum/toz (kısık göz), zehirli sis (sersem), soğuk (titreme)
func _update_face_moods() -> void:
	var dust := 0.0
	var fogk := 0.0
	var coldk := 0.0
	if bev_name != "" and BEV_LEN.has(bev_name):
		var bk := 1.0 - bev_t / float(BEV_LEN[bev_name])
		var bf := clampf(minf(bk * 5.0, (1.0 - bk) * 5.0), 0.0, 1.0)
		match bev_name:
			"sand":
				dust = bf
			"fog":
				fogk = bf * 0.8
			"avalanche":
				coldk = bf
	var th := biome_rules.theme_name
	if th == "Çöl" and biome_rules.heatwave_t > 0.0:
		var hw: float = biome_rules.heatwave_t
		dust = maxf(dust, clampf(minf((BiomeRulesScript.HEATWAVE_LEN - hw) * 2.0, hw * 2.0), 0.0, 1.0))
	if (th == "Çöl" or th == "Bozkır") and gust != null:
		dust = maxf(dust, gust.strength * 0.9)
	if th == "Çöl" and boss_t > 0.0:
		dust = maxf(dust, 0.6)   # Kum duvarı
	if th == "Karlı Dağ":
		coldk = maxf(coldk, 0.6)
	if night_event == "frost":
		coldk = maxf(coldk, 0.5)
	for ob in obstacles:
		if ob.kind == ObstacleScript.Kind.FOG:
			fogk = maxf(fogk, ob.inside_k)
	fire.face_dust = dust
	fire.face_fog = fogk
	fire.face_cold = coldk


func _popup(pos: Vector2, text: String, col: Color) -> void:
	# Yazı alevi ve önündeki engelleri kapatmasın: alevin üstüne, kenara itilir; en fazla 3 yazı
	# "+0°" gibi boş geri bildirim gösterilmez
	if text == "+0°" or text == "-0°":
		return
	var live := get_tree().get_nodes_in_group("popup")
	if live.size() >= 2:
		(live[0] as Node).queue_free()
		live.remove_at(0)
	if fire != null and absf(pos.y - fire.position.y) < 150.0 and absf(pos.x - fire.position.x) < 260.0:
		pos.y = maxf(fire.position.y - 190.0 - 46.0 * live.size(), 230.0)
		pos.x = clampf(fire.position.x - 60.0, 40.0, view.x - 300.0)
	# Skorun ve ısı barının altında kalmasın
	pos.y = maxf(pos.y, 300.0)
	pos.y = _popup_free_y(pos, text, live)
	var l := Label.new()
	l.add_to_group("popup")
	l.text = text
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.position = pos + Vector2(-40, -70)
	# Ekranın sağ/sol kenarından taşmasın
	l.position.x = clampf(l.position.x, 12.0, maxf(12.0, view.x - l.get_minimum_size().x - 12.0))
	world.add_child(l)
	l.pivot_offset = Vector2(l.size.x * 0.5, l.size.y)
	l.scale = Vector2(0.55, 0.55)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 70.0, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.2)
	tw.chain().tween_callback(l.queue_free)


## Yüzen yazı başka yazının üstüne binmesin: duyuru, dünya kartı, hedef satırları ve canlı yazılar
## dolu sayılır; yazı ömrü boyunca (70 px yükselir) en yakın boş dikey yere kayar
func _popup_free_y(pos: Vector2, text: String, live: Array) -> float:
	var h := 40.0 * float(text.count("\n") + 1) + 70.0
	var w := 30.0 + 15.0 * float(text.length())
	var rects: Array = _note_rects()
	if goals_hud != null and goals_hud.visible:
		rects.append(Rect2(0, goals_hud.position.y, view.x, float(goals_hud.call("total_h"))))
	for n in live:
		var pl := n as Label
		if pl == null or pl.is_queued_for_deletion():
			continue
		if pl.position.x < pos.x - 40.0 + w and pl.position.x + pl.size.x > pos.x - 40.0:
			rects.append(Rect2(0, pl.position.y, view.x, pl.size.y))
	if rects.is_empty():
		return pos.y
	# Kayarken alevin üstüne de inmesin
	if fire != null and absf(pos.x + w * 0.5 - fire.position.x) < w * 0.5 + 90.0:
		rects.append(Rect2(0, fire.position.y - 110.0, view.x, 200.0))
	# rects ekran üstünden ölçülür; yazının kapladığı alan pos.y - 140 .. pos.y - 70 + satırlar
	var y := free_slot(pos.y - 140.0, h, rects, 230.0 + top_inset, ground_y - 20.0)
	return y + 140.0


func _burst(pos: Vector2, col: Color, amount: int = 18, vmax: float = 220.0) -> void:
	if fx_scale < 1.0:
		amount = maxi(4, int(amount * fx_scale))
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 0.6
	p.spread = 180.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = vmax
	p.gravity = Vector2(-200, 0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = col
	world.add_child(p)
	p.position = pos
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _vibrate(ms: int) -> void:
	if OS.has_feature("mobile") and bool(progress.settings["vibration"]):
		crashlog.note("titreşim %d" % ms)
		# Güç açıkça verilir (varsayılan -1 bazı cihazlarda Android hatasına yol açabiliyor)
		Input.vibrate_handheld(ms, 0.6)


## Bölüm başlar: son bölüm tekrar etmez. İlk turda yalnızca halkalar ve fırtına (kolay)
func _begin_segment() -> void:
	var pool: Array = []
	for k in SEG_KINDS:
		if k == seg_last:
			continue
		if k == "chase" and (meters < CHASE_START_M or chase_t > 0.0 or chase_warn > 0.0):
			continue
		if k == "gates" and first_run:
			continue
		pool.append(k)
	if pool.is_empty():
		pool = ["rings"]
	seg_kind = str(pool[randi() % pool.size()])
	# Henüz görmediği bölümü öne al: ilk turlarda çeşit hemen hissedilsin
	if seg_last == "" and not first_run:
		seg_kind = "gates" if randf() < 0.5 else "rings"
	# 2.03: serbest uçuşta da dünyanın kendi engelleri (yalnız o dünyada, ilk 300 m'den sonra)
	if not level_mode and seg_last != "" and not first_run and meters - start_m >= FREE_OBS_M and randf() < FREE_OBS_CHANCE:
		var own: Array = []
		for k in FREE_OBS.get(backdrop.current_name(), []):
			if k != seg_last:
				own.append(k)
		if not own.is_empty():
			seg_kind = str(own[randi() % own.size()])
	# Macerada bölüm akışı sabittir
	if level_mode:
		var lst: Array = level_info["segs"]
		seg_kind = str(lst[level_seg_i % lst.size()])
		level_seg_i += 1
		if seg_kind == "chase" and (chase_t > 0.0 or chase_warn > 0.0):
			seg_kind = "storm"
	seg_last = seg_kind
	# Önceki bölümün derecesi hâlâ bekliyorsa sayaçlar sıfırlanmadan önce verilir
	if grade_wait >= 0.0:
		grade_wait = -1.0
		if state == State.PLAYING:
			_grade_segment(seg_grade(seg_seen, seg_good, seg_hits))
	seg_seen = 0
	seg_good = 0
	seg_hits = 0
	seg_combo = 0
	seg_chain = 0
	seg_ring_i = 0
	seg_spawn = 0.4
	seg_gap_y = clampf(fire.position.y, 320.0, ground_y - 260.0)
	stats["segments"] = int(stats.get("segments", 0)) + 1
	crashlog.note("bölüm " + seg_kind)
	match seg_kind:
		"rings":
			_show_banner(tr("Sönmüş ocakların sıcaklığı!\nHalkaların ortasından geç, ısın"), true)
		"gates":
			if not dive_told:
				dive_told = true
				_show_banner(tr("Dar geçit!\nBoşluktan geç. Aşağı hızlı kaydır: dalış"), true)
			else:
				_show_banner(tr("Dar geçit!\nParlayan boşluktan geç"), true)
		"storm":
			_show_banner(tr("Fırtına!\nEngeller sıklaşıyor, dayan"), true)
		"chase":
			chase_timer = 0.0
		"lanterns":
			_show_banner(tr("Fenerleri yak!\nDeğdiğin her şey tutuşur, art arda yakarsan zincir"), true)
			lantern_announced = true
		_:
			var txt: String = SEG_BANNERS.get(seg_kind, "")
			if txt != "":
				var fresh := level_mode and str(level_info.get("new", "")) == seg_kind
				_show_banner((tr("YENİ!") + " " if fresh else "") + tr(txt), true)
	seg_flip = false
	sfx.play("world", -10.0, 0.1)


func _end_segment() -> void:
	var kind := seg_kind
	seg_kind = ""
	if kind == "":
		return
	# Engelden sağ çıkma puanı yerinde kalır; yazı yerine tek bir derece anı gösterilir
	match kind:
		"storm":
			bonus += 40
		"icefall", "moths", "rainband", "wind", "vortex", "blooms", "geyser", "pendulum", "mill", "fog", "avalanche", "doors", "bat", \
		"vines", "tumble", "mirror", "gas", "crystal", "saw", "magma":
			bonus += 30
	# Kovalamaca kendi sonucunu verir; sönmüşken ya da final sahnesinde derece yok
	if kind == "chase" or state != State.PLAYING:
		return
	# Bölümün son engeli (geniş değirmen/gülle, son kaya) henüz geçilmediyse derece beklesin:
	# yoksa alev engelin içindeyken MÜKEMMEL çıkar ve o engel dereceye hiç sayılmaz
	if _seg_objs_ahead() > 0:
		grade_wait = GRADE_WAIT_MAX
		return
	_grade_segment(seg_grade(seg_seen, seg_good, seg_hits))


## Bölümden kalan, alevin henüz geçmediği engel, kaya ve halka sayısı
func _seg_objs_ahead() -> int:
	var n := 0
	for ob in obstacles:
		if not ob.passed:
			n += 1
	if segments != null:
		for p in segments.pillars:
			if not p["done"]:
				n += 1
		for r in segments.rings:
			if not r["done"]:
				n += 1
	return n


## Bekleyen derece: son engel geçilince (ya da süre dolunca) verilir
func _update_grade_wait(delta: float) -> void:
	if grade_wait < 0.0:
		return
	if state != State.PLAYING:
		grade_wait = -1.0
		return
	grade_wait -= delta
	if grade_wait <= 0.0 or _seg_objs_ahead() == 0:
		grade_wait = -1.0
		_grade_segment(seg_grade(seg_seen, seg_good, seg_hits))


## Bölüm derecesi: 2 = MÜKEMMEL (hepsi temiz, hiç darbe yok), 1 = HARİKA (en az %70 temiz
## ve en çok 1 darbe), 0 = İYİ (sağ çıktın). Sayılacak geçit yoksa yalnız darbeye bakılır.
static func seg_grade(seen: int, good: int, hits: int) -> int:
	if seen > 0:
		if good >= seen and hits == 0:
			return 2
		if float(good) / float(seen) >= 0.7 and hits <= 1:
			return 1
		return 0
	if hits == 0:
		return 2
	return 1 if hits == 1 else 0


## Derece kademesi: temel derece (seg_grade) + bölümdeki en yüksek seri + art arda mükemmel sayısı
## (bu bölüm dahil). Her 3. art arda mükemmel EFSANEVİ; seri GRADE_COMBO'ya ulaştıysa KUSURSUZ.
static func grade_tier(base: int, combo_peak: int, streak: int) -> int:
	if base < 2:
		return base
	if streak >= GRADE_STREAK_LEGEND and streak % GRADE_STREAK_LEGEND == 0:
		return 4
	if combo_peak >= GRADE_COMBO:
		return 3
	return 2


func _grade_segment(base: int) -> void:
	# Seri sessizce kopar: yazı yok, yalnız sayaç sıfırlanır
	grade_streak = grade_streak + 1 if base >= 2 else 0
	var g := grade_tier(base, seg_combo, grade_streak)
	var kor: int = GRADE_KOR[g]
	if kor > 0:
		progress.kor += kor
		progress.kor_lifetime += kor
	var col: Color = GRADE_COLS[g]
	sfx.play_pitch(GRADE_SFX[g], -2.0 if g >= 2 else (-5.0 if g == 1 else -8.0), GRADE_PITCH[g])
	if g >= 2:
		stats["perfect_segs"] = int(stats.get("perfect_segs", 0)) + 1
		if g == 3:
			stats["flawless_segs"] = int(stats.get("flawless_segs", 0)) + 1
		# Kısa nefes: alevin hizasında bir kor dizisi ve hemen ardından kuru odun
		var y := clampf(fire.position.y, 300.0, ground_y - 160.0)
		embers.add_line(Vector2(view.x + 40.0, y), 8, 42.0, 0, 0.0)
		_add_wood(view.x + 420.0, y, WoodScript.Fuel.DRY)
		fire.pulse_ring(col)
		_vibrate(25 if g < 4 else 45)
	if g == 4:
		stats["legend_segs"] = int(stats.get("legend_segs", 0)) + 1
		if level_mode:
			level_legend += 1
		# EFSANEVİ anı: 0,2 sn ağır çekim (gerçek zaman), patlama, kısa parlama; yine ~1,2 sn
		_burst(fire.position, Color(col, 1.0), 46, 380.0)
		juice.flash(col, 0.16, 0.3)
		zoom_kick = maxf(zoom_kick, 0.04)
		sfx.play("fever", -9.0, 0.0)
		if Engine.time_scale >= 0.99 and not autoplay:
			Engine.time_scale = 0.2
			get_tree().create_timer(0.2, true, false, true).timeout.connect(func() -> void:
				if Engine.time_scale == 0.2:
					Engine.time_scale = 1.0)
	crashlog.note("derece %d (%d/%d, darbe %d, seri %d, art arda %d)" % [g, seg_good, seg_seen, seg_hits, seg_combo, grade_streak])
	var names := [tr("İYİ"), tr("HARİKA"), tr("MÜKEMMEL"), tr("KUSURSUZ"), tr("EFSANEVİ")]
	var sub := (tr("+%d Kor") % kor) if kor > 0 else ""
	if grade_streak >= 2:
		sub += ("   " if sub != "" else "") + tr("Seri x%d!") % grade_streak
	_show_grade(names[g], sub, col, g)


## Duyuru yazısı şu an ekranda mı (ya da görünmek üzere)
func _banner_active() -> bool:
	return banner_label.visible and banner_label.text != "" and (banner_label.modulate.a > 0.05 or Time.get_ticks_msec() / 1000.0 < _banner_until)


## Duyuru yazısının yeri: normalde ekranın %30'unda; alev tam o hizadaysa yazı alevin altına iner
## (öğretici/duyuru yazısı alevi kapatmasın)
static func banner_y_for(fire_y: float, view_h: float) -> float:
	var y := view_h * 0.3
	if absf(fire_y - (y + 24.0)) < 110.0:
		y = fire_y + 120.0
	return y


## Alev üstteki skor/görev yazılarının altına girince yazılar soluklaşır (alev hep görünür)
func _hud_avoid_flame(delta: float) -> void:
	if fire == null or score_label == null:
		return
	var near := state == State.PLAYING and fire.position.y < score_label.position.y + 170.0 \
		and absf(fire.position.x - view.x * 0.5) < 230.0
	var a := move_toward(score_label.self_modulate.a, 0.35 if near else 1.0, delta * 4.0)
	for l: Label in [score_label, power_label, obj_label]:
		if l != null:
			l.self_modulate.a = a


## Ortadaki duyuru yazısının kapladığı alan (yeni yazıda boyu bir kare sonra güncellenir: satırdan da tahmin)
func _banner_rect() -> Rect2:
	var lines := banner_label.text.count("\n") + 1
	var h := maxf(banner_label.size.y, 46.0 * lines)
	return Rect2(0, banner_label.position.y, view.x, h)


## Ekrandaki kısa bildirimler (duyuru, derece, nadir kor kartı, görev kartı, bölüm şeridi):
## yeni gelen bunların boş kalan yerine yerleşir, hiçbiri üst üste binmez
func _note_rects(skip: Node = null) -> Array:
	var r: Array = []
	if banner_label != null and _banner_active():
		r.append(_banner_rect())
	if world_card != null and world_card != skip:
		var wr: Rect2 = world_card.rect()
		if wr.size.y > 0.0:
			r.append(wr)
	if grade_box != null and is_instance_valid(grade_box) and grade_box.visible and grade_box != skip:
		r.append(Rect2(0, grade_box.position.y, view.x, grade_box.size.y))
	for grp in ["reward_card", "goal_toast"]:
		for c in get_tree().get_nodes_in_group(grp):
			var cc := c as Control
			if cc == null or cc == skip or cc.is_queued_for_deletion():
				continue
			r.append(Rect2(0, float(cc.get_meta("slot_y", cc.position.y)), view.x, cc.size.y))
	if level_end_ui != null and is_instance_valid(level_end_ui) and level_end_ui != skip:
		r.append(level_end_ui.rect())
	return r


## İstenen yere en yakın, hiçbir alanla çakışmayan dikey konum (lo..hi içinde). Yer yoksa istenen yer
static func free_slot(prefer: float, h: float, rects: Array, lo: float, hi: float) -> float:
	var cands: Array = [prefer]
	for q in rects:
		cands.append((q as Rect2).end.y + 12.0)
		cands.append((q as Rect2).position.y - h - 12.0)
	cands.sort_custom(func(a: float, b: float) -> bool: return absf(a - prefer) < absf(b - prefer))
	for y in cands:
		if y < lo or y + h > hi:
			continue
		var clear := true
		for q in rects:
			if y < (q as Rect2).end.y + 8.0 and y + h > (q as Rect2).position.y - 8.0:
				clear = false
				break
		if clear:
			return y
	return clampf(prefer, lo, maxf(lo, hi - h))


## Yeni duyuru yazısı geldi: altında kalan derece/kart/görev kartı boş bir yere kayar
func _relayout_notes() -> void:
	var br := _banner_rect()
	var movers: Array = []
	if grade_box != null and is_instance_valid(grade_box) and grade_box.visible:
		movers.append(grade_box)
	for grp in ["reward_card", "goal_toast"]:
		for c in get_tree().get_nodes_in_group(grp):
			if not (c as Node).is_queued_for_deletion():
				movers.append(c)
	for c in movers:
		var cc := c as Control
		var y0 := float(cc.get_meta("slot_y", cc.position.y))
		if not (y0 < br.end.y + 8.0 and y0 + cc.size.y > br.position.y - 8.0):
			continue
		var rects := _note_rects(cc)
		if cc == grade_box and fire != null:
			rects.append(Rect2(0, fire.position.y - 130.0, view.x, 260.0))
		var y := free_slot(y0, cc.size.y, rects, top_inset + 140.0, ground_y - 40.0)
		if cc.is_in_group("reward_card"):
			RareKorScript.move_card(cc, y)
		else:
			cc.position.y = y
			cc.set_meta("slot_y", y)


## Ekranın üst üçte birinde büyüyerek gelen tek derece yazısı (alevi kapatmaz), ~1,1 sn
func _show_grade(title: String, sub: String, col: Color, g: int) -> void:
	if grade_box == null or not is_instance_valid(grade_box):
		grade_box = VBoxContainer.new()
		grade_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grade_box.add_theme_constant_override("separation", -4)
		for i in 2:
			var gl := Label.new()
			gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			gl.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.0, 0.9))
			gl.add_theme_constant_override("outline_size", 12 if i == 0 else 8)
			grade_box.add_child(gl)
		grade_label = grade_box.get_child(0)
		grade_sub = grade_box.get_child(1)
		ui_layer.add_child(grade_box)
	if _grade_tw != null and _grade_tw.is_valid():
		_grade_tw.kill()
	var box := grade_box
	grade_label.text = title
	grade_label.add_theme_font_size_override("font_size", GRADE_SIZE[clampi(g, 0, GRADE_SIZE.size() - 1)])
	grade_label.add_theme_color_override("font_color", col)
	grade_sub.text = sub
	grade_sub.visible = sub != ""
	grade_sub.add_theme_font_size_override("font_size", 30)
	grade_sub.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	box.size = Vector2(view.x, 0)
	box.reset_size()
	box.size.x = view.x
	# Alevin hizası, ortadaki duyuru yazısı, nadir kor kartı, görev kartı ve bölüm şeridi boş kalır
	var rects := _note_rects(box)
	if fire != null:
		rects.append(Rect2(0, fire.position.y - 130.0, view.x, 260.0))
	var y := free_slot(view.y * 0.22 + top_inset, box.size.y, rects, top_inset + 140.0, ground_y - 40.0)
	box.position = Vector2(0, y)
	box.set_meta("slot_y", y)
	box.pivot_offset = Vector2(view.x * 0.5, box.size.y * 0.5)
	box.scale = Vector2(0.4, 0.4)
	box.modulate.a = 0.0
	box.visible = true
	var tw := box.create_tween()
	_grade_tw = tw
	tw.set_ignore_time_scale(true)   # EFSANEVİ ağır çekiminde de ~1,2 sn
	tw.set_parallel(true)
	var pop := 1.12 + 0.06 * maxi(g - 2, 0)
	tw.tween_property(box, "scale", Vector2(pop, pop) if g >= 2 else Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "modulate:a", 1.0, 0.12)
	tw.chain().tween_property(box, "scale", Vector2.ONE, 0.16)
	tw.chain().tween_interval(0.5)
	tw.chain().tween_property(box, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(box.hide)


func _update_segment(delta: float) -> void:
	if segments == null:
		return
	_update_grade_wait(delta)
	# Halka ve geçitte kor tozu dizisi yok: ekran sade, hedef net
	if seg_kind in ["rings", "gates", "moving", "zigzag", "blooms", "vortex", "geyser", "pendulum", "mill", "fog", "avalanche", "doors", "bat"] or NEW_OBS.has(seg_kind):
		ember_timer = maxf(ember_timer, 0.5)
	# Üretim: bölüm sürerken (son 1.5 sn hariç, ekran temiz kapansın)
	if pace_phase == 1 and _seg_open() and state == State.PLAYING:
		seg_spawn -= delta
		if seg_spawn <= 0.0:
			match seg_kind:
				"rings":
					var y := view.y * 0.46 + sin(seg_ring_i * 0.85) * minf(260.0, ground_y * 0.22)
					segments.add_ring(Vector2(view.x + 60.0, y))
					seg_ring_i += 1
					seg_spawn = 220.0 / maxf(speed, 1.0)
					ember_timer = maxf(ember_timer, 1.0)
				"gates":
					var gap := lerpf(380.0, 290.0, _diff()) * _assist_gap()
					# Ardışık boşluklar arası en çok ~200 px (uzun ekranlarda da yetişilebilsin)
					var shift := randf_range(-1.0, 1.0) * lerpf(130.0, 200.0, _diff())
					seg_gap_y = clampf(seg_gap_y + shift, 300.0, ground_y - 240.0)
					segments.add_pillar(view.x + 80.0, seg_gap_y, gap)
					if randf() < 0.55:
						_add_wood(view.x + 80.0 + randf_range(170.0, 230.0), seg_gap_y + randf_range(-60.0, 60.0), _pick_fuel(view.x + 300.0))
					seg_spawn = (470.0 + speed * 0.35) / maxf(speed, 1.0)
					ember_timer = maxf(ember_timer, 1.0)
				"lanterns":
					_spawn_beacons()
					seg_spawn = 3.0
				_:
					# 2.03: serbest uçuşta dünya engeli ekran kalabalıkken beklesin (tek olay kuralı)
					if not level_mode and _is_obs_kind(seg_kind) and _screen_busy() >= 3:
						seg_spawn = 0.4
					else:
						seg_spawn = _spawn_new_segment()
	_check_segment_hits()


func _is_obs_kind(k: String) -> bool:
	return k in ["geyser", "pendulum", "mill", "fog", "avalanche", "doors", "bat"] or NEW_OBS.has(k)


func _check_segment_hits() -> void:
	var fx := fire.position.x
	var fy := fire.position.y
	for sh in segments.shards:
		if sh["got"]:
			continue
		if fire.position.distance_to(sh["pos"]) < 58.0 * progress.reach_mult():
			sh["got"] = true
			level_shards += 1
			if level_shards >= Levels.SHARDS:
				# Üçüncü parça: gerçek bir başarı anı
				_popup(sh["pos"] + Vector2(-90, -90), tr("Bütün parçalar!"), Color(1.0, 0.88, 0.45))
				_burst(sh["pos"], Color(1.0, 0.85, 0.4, 1.0), 40, 380.0)
				fire.pulse_ring(Color(1.0, 0.85, 0.45))
				juice.flash(Color(1.0, 0.85, 0.5), 0.25, 0.3)
				sfx.play("star", 0.0, 0.0)
			else:
				_popup(sh["pos"] + Vector2(-60, -80), tr("Güneş parçası %d/%d") % [level_shards, Levels.SHARDS], Color(0.75, 0.9, 1.0))
			_burst(sh["pos"], Color(1.0, 0.85, 0.4, 1.0), 12 if low_fx else 22, 260.0)
			sfx.play("shard", -2.0, 0.0)
			_vibrate(25)
	for r in segments.rings:
		if r["done"]:
			continue
		var c: Vector2 = r["pos"]
		if c.x <= fx:
			r["done"] = true
			seg_seen += 1
			level_pseen += 1
			if absf(fy - c.y) < SegmentsScript.RING_RY - 4.0:
				r["hit"] = true
				seg_good += 1
				_obj_clean_pass()
				seg_chain += 1
				temp = minf(temp + RING_HEAT, temp_max)
				bonus += RING_SCORE * mini(seg_chain, 5) * combo_mult()
				fire.swell(0.4)
				_burst(c, Color(1.0, 0.8, 0.35, 0.95), 10 if low_fx else 18, 200.0)
				sfx.play("chime", -6.0, 0.0)
				_add_thrill(Vector2.ZERO)
				if seg_chain >= 3:
					_popup(c + Vector2(-30, -90), "x%d" % mini(seg_chain, 5), Color(1.0, 0.9, 0.5))
				_vibrate(12)
			else:
				seg_chain = 0
	var hw := SegmentsScript.PILLAR_W * 0.5 + 14.0
	for p in segments.pillars:
		if p["done"]:
			continue
		var px: float = p["x"]
		var top: float = p["gap_y"] - p["gap"] * 0.5
		var bot: float = p["gap_y"] + p["gap"] * 0.5
		# Kaya katıdır: alev içine giremez. Önden çarparsa kaya onu geri iter,
		# boşluğun içindeyken tavana/tabana değerse kenarda kayar.
		var touching := false
		if absf(fx - px) < hw:
			p["edge"] = minf(float(p.get("edge", 999.0)), minf(fy - top, bot - fy))
		if absf(fx - px) < hw and (fy < top + 6.0 or fy > bot - 6.0):
			touching = true
			var rr := ROCK_R
			if fx < px - SegmentsScript.PILLAR_W * 0.5 + 4.0:
				# Ön yüz: alevi kayanın önünde tut, boşluğa doğru hafifçe kaydır
				fire.position.x = minf(fire.position.x, px - SegmentsScript.PILLAR_W * 0.5 - rr)
				vel.x = minf(vel.x, -60.0)
				var to_gap := clampf(p["gap_y"] - fy, -1.0, 1.0)
				fire.position.y += to_gap * 220.0 * get_process_delta_time()
				# Ekranın soluna sıkıştıysa (kaçış yok): boşluğa doğru hızla çek
				if fire.position.x < 70.0:
					fire.position.y = lerpf(fire.position.y, p["gap_y"], 0.25)
			else:
				# Geçidin içi: kayanın yüzeyinde kal
				if fy < p["gap_y"]:
					fire.position.y = maxf(fire.position.y, top + rr)
					vel.y = maxf(vel.y, 80.0)
				else:
					fire.position.y = minf(fire.position.y, bot - rr)
					vel.y = minf(vel.y, -80.0)
		if touching and gate_iframe <= 0.0:
			p["hit"] = true
			gate_iframe = GATE_IFRAME
			# Kaya seni boşluğa doğru geri iter
			vel.y = 320.0 if fy < p["gap_y"] else -380.0
			# 2.13: kalkan kayaya çarpınca da korur (itme kalır, ısı gitmez)
			if _shield_blocks(fire.position):
				continue
			# Soğukken kaya tek başına öldürmesin: düşük ısıda darbe yarıya iner
			var gh := GATE_HIT if temp > 25.0 else GATE_HIT * 0.5
			temp -= gh
			world_hit = true
			_hurt("rock")
			seg_chain = 0
			shake = maxf(shake, 0.5)
			hud.flash = maxf(hud.flash, 0.7)
			_popup(fire.position + Vector2(-60, -110), "-%d°" % int(gh), Color(1.0, 0.6, 0.5))
			_burst(fire.position, Color(0.6, 0.55, 0.55, 0.8), 14, 220.0)
			sfx.play("hiss", -4.0)
			_vibrate(45)
		elif px < fx - hw:
			p["done"] = true
			seg_seen += 1
			level_pseen += 1
			if not p["hit"]:
				seg_good += 1
				_obj_clean_pass()
				seg_chain += 1
				if boost_t > 0.0:
					_combo_up()
					_popup(Vector2(px - 40.0, float(p["gap_y"]) - 90.0), tr("Atılımla geçtin!"), Color(1.0, 0.85, 0.5))
				temp = minf(temp + GATE_HEAT, temp_max)
				bonus += GATE_SCORE * mini(seg_chain, 5) * combo_mult()
				sfx.play("chime", -9.0, 0.0)
				if KINDLING:
					# Kıvılcım: kayanın yüzeyine ne kadar yakın geçtiyse o kadar ısı
					var gap := float(p.get("edge", 999.0)) - 6.0
					var b := skim_bands(PILLAR_SKIM_R)
					if gap < b.x:
						var ey: float = top if absf(fy - top) < absf(fy - bot) else bot
						_kindle(Vector2(px, ey), gap < b.y)
					else:
						_add_thrill(Vector2.ZERO)
				elif float(p.get("edge", 999.0)) < EDGE_NEAR:
					# Kayaya sürtünür gibi geçti: kıl payı ödülü + heyecan serisi
					bonus += GATE_SCORE * 2 * combo_mult()
					temp = minf(temp + 4.0, temp_max)
					stats["near"] = int(stats["near"]) + 1
					_add_thrill(Vector2(px, p["gap_y"]))
				else:
					_add_thrill(Vector2.ZERO)
				if seg_chain >= 2:
					_popup(Vector2(px - 20.0, p["gap_y"] - 60.0), tr("Temiz x%d") % mini(seg_chain, 5), Color(0.95, 0.9, 1.0))


## Dalış: aşağı hızlı kaydır. Alev hızla aşağı iner (geçitlerde ve alçak odunlarda işe yarar)
func _dive() -> void:
	if dive_cd > 0.0 or paused or state != State.PLAYING:
		return
	dive_cd = 0.5
	dive_t = 0.25
	pressing = false
	vel.y = DIVE_SPEED
	fire.do_flare()
	_burst(fire.position + Vector2(0, -20), Color(1.0, 0.7, 0.3, 0.9), 10 if low_fx else 16, 180.0)
	sfx.play("flare", -6.0, 0.1)
	_vibrate(15)
	stats["dive"] = int(stats.get("dive", 0)) + 1


## Açılış ekranı: kıvılcım yükselir, alev olur, ASHBOUND yazısı gelir, ana ekrana açılır
func _play_splash() -> void:
	var il := CanvasLayer.new()
	il.layer = 100
	add_child(il)
	var sp := SplashScript.new()
	sp.sfx = sfx
	il.add_child(sp)
	sp.position = Vector2.ZERO
	sp.size = view
	# Açılışta iki başlık üst üste görünmesin: ana ekran başlığı açılış bitince düşer
	(func() -> void: title_logo.modulate.a = 0.0).call_deferred()
	sp.finished.connect(func() -> void:
		title_logo.modulate.a = 1.0
		title_logo.play_in()
		il.queue_free())


## --- Macera ---
func _start_level(g: int) -> void:
	if state != State.READY or not progress.level_unlocked(g):
		return
	if _hearts_block(g):
		_show_hearts_box(g)
		return
	menu.close()
	daily_run = false
	endless = false
	pending_level = g
	_launch()


func _setup_level(g: int) -> void:
	level_g = g
	level_info = Levels.data(g)
	level_w = int(level_info["world"])
	level_t0 = Time.get_ticks_msec() / 1000.0
	Analytics.event(Analytics.LEVEL_START, {"level": g + 1, "world": level_w + 1, "fails": int(progress.level_fails[g]) if g < progress.level_fails.size() else 0})
	level_len = float(level_info["len"])
	level_seg_i = 0
	level_hits = 0
	free_revive_left = progress.free_revives()
	level_legend = 0
	level_skill_done = false
	level_shards = 0
	level_shard_next = 0
	lvl_play_t = 0.0
	open_wood_done = false
	early_dry_t = 0.0
	level_embers = 0
	level_chain = 0
	level_goal3 = Levels.goal3(g)
	level_skims = 0
	level_blaze_kor = 0
	level_tier_t = 0.0
	level_secret_done = false
	level_final = false
	rescue_used = false
	_comp_reset_level()
	last_pct = -1
	var resume := cp_pending and cp_ready_g == g and not level_cp_snap.is_empty()
	# 1.97 kalp girişte: haritadan/OYNA'dan girerken 1 kalp; Tekrar 3 dk içinde ve yarı yoldan sürdürmek bedava
	if not resume and not autoplay:
		progress.enter_level(g, entry_retry)
	entry_retry = false
	cp_pending = false
	cp_ready_g = -1
	level_cp_hit = resume
	level_cp_used = resume
	if not resume:
		level_cp_snap = {}
	level_assist = progress.assist_level(g)
	level_twist = str(level_info.get("twist", "")) if not LANE_RUN else ""
	twist_timer = 2.0
	embers.glow = 1.7 if level_twist == "night" else 1.0
	if level_twist != "":
		crashlog.note("sürpriz " + level_twist)
	level_tinfo = {} if LANE_RUN else Levels.type_of(g)
	level_type = str(level_tinfo.get("kind", ""))
	level_time = 0.0
	level_try_t = 0.0
	level_pseen = 0
	level_pgood = 0
	race_boost = 0.0
	esc_t = 0.0
	esc_touch = 0.0
	esc_gain = 0.0
	if level_type == "perfect":
		level_goal3 = {"kind": "perfect", "n": int(level_tinfo.get("n", 8))}
	if level_type != "":
		crashlog.note("hedef " + level_type)
	_place_obj_line()
	_clear_finish_gate()
	cur_world = level_w
	start_m = Levels.base_m(g)
	meters = start_m
	next_mile = floorf(meters / 100.0) * 100.0 + 100.0
	next_camp_m = CAMP_FIRST_M
	while next_camp_m < meters + 120.0:
		next_camp_m += CAMP_EVERY_M
	speed = (SPEED_START + (SPEED_MAX - SPEED_START) * pow(_diff(), 0.8)) * ProgressScript.wk("speed")
	backdrop.update_meters(level_w * backdrop.THEME_LENGTH + 150.0)
	# Dünya değişimi (kart sunma, mesafeye bakar) bölümün başında olur; sürdürme ondan sonra
	if resume:
		_resume_checkpoint()
	if level_type == "coldrun":
		temp = temp_max   # sınırlı ısı: odun yok, tam ısıyla başla
	# Bekçi bölümün sonlarına doğru: önce bölümün olayları, sonra Bekçi, sonra bitiş
	boss_next = start_m + level_len * _boss_at() if level_info["boss"] else 1.0e9
	level_seg_a1 = level_len * _final_at()
	if level_info["boss"]:
		level_seg_a1 = minf(level_seg_a1, level_len * _boss_at() - (BOSS_LEN * speed / PX_PER_METER + 5.0) - 8.0)
	level_seg_open = false
	bev_at = start_m + level_len * 0.6 if int(level_info["index"]) == 2 else -1.0
	chase_timer = 1.0e9
	spirit_at = -1.0
	_world_card_args = []
	var wname := tr(str(backdrop.current()["name"])).to_upper()
	var goal := tr("Hedef: sona ulaş · 3 güneş parçası · %s") % _goal3_text()
	if level_type != "" and level_type != "perfect":
		goal = tr("Hedef: %s · 3 güneş parçası · %s") % [_obj_goal_text(), _goal3_text()]
	var intro := tr(str(level_info["intro"]))
	if LANE_RUN:
		intro = tr("Yukarı ya da aşağı kaydır: şerit değiştir. Sağa kaydır: atıl, kütükleri yakıp geç.") if g < 3 else ""
	# Hedefler: ilk denemede, kart kapanınca 2 sn (yeniden denemede ve yarıdan devamda yok)
	goals_intro_t = GOALS_INTRO_T if (not lvl_retry and not resume and not LANE_RUN) else 0.0
	if goals_hud != null:
		goals_hud.hide()
	if lvl_retry:
		# Yeniden deneme: kart yok, hedef satırı (obj_label) hemen görünür
		world_card.hide()
	else:
		world_card.show_world(wname, tr("Bölüm %s") % Levels.title(g), goal, WORLD_COLS[clampi(level_w, 0, 6)], intro)
	# Bölüm açılış yazısı (yarıdan devam > sürpriz > yardım eli): kart görünürken sıraya girer, kart
	# kapanınca çıkar. Önceden kart açılmadan gösteriliyordu: dünya değişimi (backdrop.update_meters ->
	# _flush_world_card) onu hemen söndürüyor ya da _start'taki "Dokun ve uç!" sıradan atıyordu.
	level_msg = ""
	var assist_up := level_assist > lvl_prev_assist
	lvl_prev_assist = level_assist
	if not autoplay:
		if resume:
			level_msg = tr("Yarı yoldan devam! Bu şans bir kez")
		elif lvl_retry:
			# Yeniden denemede açılış yazıları tekrar çıkmaz; yalnızca yeni bir yardım eli söylenir
			if assist_up:
				level_msg = tr("Yardım eli: bu deneme biraz daha kolay") if level_assist == 1 else tr("Güçlü yardım: alev daha yavaş soğur, geçitler geniş")
		elif level_type != "" and Levels.type_first(level_type) == g:
			level_msg = _obj_intro()
		elif level_twist != "":
			level_msg = tr(TWIST_BANNERS[level_twist])
		elif level_assist > 0:
			level_msg = tr("Yardım eli: bu deneme biraz daha kolay") if level_assist == 1 else tr("Güçlü yardım: alev daha yavaş soğur, geçitler geniş")
	if level_msg != "":
		# Yeniden denemede eski yazı etikette kalıyor; aynı metin sıraya girmeden kartın altında çıkmasın
		banner_label.text = ""
		lvl_seen.erase(level_msg)   # açılış yazısını kural zaten seçti: süzgece takılmasın
		_show_banner(level_msg, true)
	crashlog.note("bölüm " + Levels.title(g))
	if LANE_RUN:
		_lane_begin()


## Son düzlüğün başladığı oran: kısa bölümde %82, uzun bölümde son FINAL_STRAIGHT_M metre
func _final_at() -> float:
	return 1.0 - minf(1.0 - FINAL_AT, FINAL_STRAIGHT_M / maxf(level_len, 1.0))


## Bekçi'nin bittiği oran: en az %72; uzun bölümde bitişe aşağı yukarı sabit uzaklıkta kalır,
## böylece Bekçi'den sonra uzun boş bir koşu olmaz (Ayaz 20 sn sürdüğü için biraz daha erken)
func _boss_at() -> float:
	var tail := BOSS_TAIL_M + (50.0 if bool(level_info.get("final", false)) else 0.0)
	return clampf(_final_at() - tail / maxf(level_len, 1.0), 0.72, 0.85)


## Yarı yol kaydından sürdür: alev yarı yolda, o ana kadarki parçalar ve hedef sayaçları geri gelir.
## Bölüm akışı (_update_level_pace) mesafeden hesaplandığı için kalan olaylar kendiliğinden sırayla gelir.
func _resume_checkpoint() -> void:
	var sn := level_cp_snap
	meters = start_m + float(sn.get("m", level_len * CHECKPOINT_AT))
	next_mile = floorf(meters / 100.0) * 100.0 + 100.0
	while next_camp_m < meters + 120.0:
		next_camp_m += CAMP_EVERY_M
	level_shards = int(sn.get("shards", 0))
	level_shard_next = int(sn.get("shard_next", 0))
	level_embers = int(sn.get("embers", 0))
	level_chain = int(sn.get("chain", 0))
	level_hits = int(sn.get("hits", 0))
	level_time = float(sn.get("t", 0.0))
	level_pseen = int(sn.get("ps", 0))
	level_pgood = int(sn.get("pg", 0))
	level_skims = int(sn.get("skims", 0))
	level_blaze_kor = int(sn.get("bk", 0))
	level_tier_t = float(sn.get("tier", 0.0))
	level_legend = int(sn.get("legend", 0))
	level_secret_done = bool(sn.get("secret", false))
	rescue_used = bool(sn.get("rescue", false))
	temp = temp_max * CHECKPOINT_HEAT
	crashlog.note("yarı yoldan devam %d" % int(sn.get("m", 0.0)))


## Bölümün yarısı: durumu sakla, oyuncuya kısa bir işaret ver
func _check_halfway(done: float) -> void:
	if level_cp_hit or level_cp_used or done < level_len * CHECKPOINT_AT or boss_t > 0.0:
		return
	level_cp_hit = true
	level_cp_snap = {"m": done, "shards": level_shards, "shard_next": level_shard_next, "embers": level_embers,
		"chain": level_chain, "hits": level_hits, "legend": level_legend, "secret": level_secret_done, "rescue": rescue_used,
		"t": level_time, "ps": level_pseen, "pg": level_pgood,
		"skims": level_skims, "bk": level_blaze_kor, "tier": level_tier_t}
	crashlog.note("yarı yol %d" % int(done))
	# Ortadaki yazı doluysa (olay duyurusu, sürpriz) kayıt kaybolmasın: alevin üstünde kısa yazı
	var now := Time.get_ticks_msec() / 1000.0
	if now < _banner_until or _banner_next != "":
		_popup(fire.position + Vector2(-150, -150), tr("Yarı yol! Kıvılcım kaydedildi"), Color(1.0, 0.82, 0.45))
		level_cp_msg = "popup"
	else:
		_show_banner(tr("Yarı yol! Kıvılcım kaydedildi"), true)
		level_cp_msg = "banner"
	fire.pulse_ring(Color(1.0, 0.75, 0.4))
	sfx.play("pickup", -6.0, 0.0)


## Üçüncü yıldız hedefinin yazısı ve tutup tutmadığı
func _goal3_text() -> String:
	var n := int(level_goal3.get("n", 1))
	match str(level_goal3.get("kind", "hits")):
		"collect":
			return tr("%d kor tozu topla") % n
		"flow":
			return tr("%d'lik akış zinciri yap") % n
		"nohit":
			return tr("Hiç hasar alma")
		"perfect":
			return tr("%d kusursuz geçiş yap") % n
		"skim":
			return tr("%d kıl payı yap") % n
		"blaze":
			return tr("Alev Koşusunda %d kor tozu topla") % n
		"tier":
			return tr("ALEV kademesinde %d sn kal") % n
	return tr("En fazla 1 hasar al")


func _goal3_done() -> bool:
	var n := int(level_goal3.get("n", 1))
	match str(level_goal3.get("kind", "hits")):
		"collect":
			return level_embers >= n
		"flow":
			return level_chain >= n
		"nohit":
			return level_hits == 0
		"perfect":
			return level_pgood >= n
		"skim", "blaze", "tier":
			return _goal3_value() >= n
	return level_hits <= 1


## Sayılan üçüncü hedeflerin bu denemedeki değeri (hasar hedeflerinde -1)
func _goal3_value() -> int:
	match str(level_goal3.get("kind", "hits")):
		"collect":
			return level_embers
		"flow":
			return level_chain
		"perfect":
			return level_pgood
		"skim":
			return level_skims
		"blaze":
			return level_blaze_kor
		"tier":
			return int(level_tier_t)
	return -1


func _goal3_result() -> String:
	var n := int(level_goal3.get("n", 1))
	match str(level_goal3.get("kind", "hits")):
		"collect":
			return tr("Kor tozu %d/%d") % [mini(level_embers, n), n]
		"flow":
			return tr("En uzun akış %d/%d") % [mini(level_chain, n), n]
		"nohit":
			return tr("Hiç hasar alma") if level_hits == 0 else tr("Hasar: %d") % level_hits
		"perfect":
			return tr("Kusursuz geçiş %d/%d") % [mini(level_pgood, n), n]
		"skim":
			return tr("Kıl payı %d/%d") % [mini(level_skims, n), n]
		"blaze":
			return tr("Alev Koşusu koru %d/%d") % [mini(level_blaze_kor, n), n]
		"tier":
			return tr("ALEV kademesi %d/%d sn") % [mini(int(level_tier_t), n), n]
	return tr("En fazla 1 hasar al") if level_hits <= 1 else tr("Hasar: %d (en fazla 1)") % level_hits


## ---- Bölüm hedefleri: 3 yıldızın kısa satırları ----

## Bölümün 3 hedefi. live=false: bölüm başı (yalnız hedef), true: bu denemedeki ilerleme.
## Her öğe: {"text", "on" (bu denemede tuttu), "earned" (kayıtta yıldız var), "rem" (kalan oran, 0..1; -1 aday değil), "next"}
func level_goals(live: bool) -> Array:
	var earned := int(progress.level_stars[level_g]) if level_g >= 0 and level_g < progress.level_stars.size() else 0
	var out: Array = []
	# 1) bitiş (hedef türü varsa onun koşulu)
	var g1 := tr("Sona ulaş")
	if level_type != "" and level_type != "perfect":
		var ot := _obj_goal_text()
		g1 = ot.substr(0, 1).to_upper() + ot.substr(1)
	var pct := clampi(int(_lvl_done() / maxf(level_len, 1.0) * 100.0), 0, 100)
	var done1 := state != State.DEAD or death_cause == "finale"
	done1 = done1 and pct >= 100
	out.append({"text": (tr("%s · %%%d") % [g1, pct]) if live else g1, "on": live and done1, "earned": (earned & 1) != 0,
		"rem": 1.0 - float(pct) / 100.0, "next": tr("Bitişe %%%d kaldı") % maxi(1, 100 - pct)})
	# 2) güneş parçaları
	var sh := mini(level_shards, Levels.SHARDS)
	var left := Levels.SHARDS - sh
	out.append({"text": (tr("Güneş parçası %d/%d") % [sh, Levels.SHARDS]) if live else (tr("%d güneş parçası bul") % Levels.SHARDS),
		"on": live and left <= 0, "earned": (earned & 2) != 0, "rem": float(left) / float(Levels.SHARDS),
		"next": tr("1 parça daha!") if left == 1 else tr("%d parça daha") % left})
	# 3) bölüme özgü hedef
	var n := int(level_goal3.get("n", 1))
	var v := _goal3_value()
	var kind := str(level_goal3.get("kind", "hits"))
	var g3 := {"text": _goal3_result() if live else _goal3_text(), "on": live and v >= 0 and v >= n,
		"earned": (earned & 4) != 0, "rem": -1.0, "next": ""}
	if v >= 0:
		var lft := maxi(0, n - v)
		g3["rem"] = float(lft) / maxf(float(n), 1.0)
		match kind:
			"collect":
				g3["next"] = tr("%d kor tozu daha") % lft
			"flow":
				g3["next"] = tr("%d'lik akış zinciri: %d kor daha") % [n, lft]
			"perfect":
				g3["next"] = tr("%d kusursuz geçiş daha") % lft
			"skim":
				g3["next"] = tr("%d kıl payı daha") % lft
			"blaze":
				g3["next"] = tr("Alev Koşusunda %d kor tozu daha") % lft
			"tier":
				g3["next"] = tr("ALEV kademesinde %d sn daha") % lft
	out.append(g3)
	return out


## Sönüş ekranındaki "sıradaki hedef": en az kalan, henüz tutmamış hedef (kayıtta yıldızı olmayan önce)
func goal_next_line(goals: Array) -> String:
	for pass_i in 2:
		var best := -1
		var best_rem := 2.0
		for i in goals.size():
			var gd: Dictionary = goals[i]
			var rem := float(gd["rem"])
			if bool(gd["on"]) or rem <= 0.0 or str(gd["next"]) == "":
				continue
			if pass_i == 0 and bool(gd["earned"]):
				continue
			if rem < best_rem:
				best_rem = rem
				best = i
		if best >= 0:
			return str(goals[best]["next"])
	return ""


## Satır listesine çevir (GoalRows): bölüm başında yıldızlar kayıttan, canlıda bu denemeden
func _goal_rows(goals: Array, live: bool, next: String) -> Array:
	var rows: Array = []
	for gd: Dictionary in goals:
		rows.append({"text": str(gd["text"]), "on": bool(gd["on"]) if live else bool(gd["earned"])})
	if next != "":
		rows.append({"text": next, "hi": true})
	return rows


## Sönüş ekranı: hedefler ve sıradaki hedef (yalnız macerada, bölüm bitmediyse)
func _fill_death_goals() -> void:
	if res_goals == null:
		return
	var on := level_mode and not LANE_RUN and death_cause != "finale" and death_cause != "quit" and level_g >= 0
	res_goals.visible = on
	if not on:
		return
	var gl := level_goals(true)
	res_goals.call("set_rows", _goal_rows(gl, true, goal_next_line(gl)))


## Bölüm başı hedef satırları ekrandayken duyuru yazısı onların altına iner (üst üste binmesin);
## alev o hizadaysa yazı alevin altına geçer
func _banner_below_goals() -> void:
	if goals_hud == null or not goals_hud.visible:
		return
	var g_end := goals_hud.position.y + float(goals_hud.call("total_h")) + 28.0
	var y := banner_label.position.y
	var lines := banner_label.text.count("\n") + 1
	if y >= g_end or y + 46.0 * lines < goals_hud.position.y:
		return
	y = g_end
	if fire != null and state == State.PLAYING and absf(fire.position.y - (y + 24.0)) < 110.0:
		y = fire.position.y + 120.0
	banner_label.position.y = y


## Bölüm başı hedef satırları (2 sn) ve ALEV kademesi süresi
func _update_goals_hud(delta: float) -> void:
	if level_mode and state == State.PLAYING and not paused and power_tier() == 3:
		level_tier_t += delta
	if goals_hud == null:
		return
	if goals_intro_t <= 0.0 or not level_mode or state != State.PLAYING or world_card.visible:
		if goals_intro_t <= 0.0 or not level_mode or state == State.DEAD:
			goals_hud.hide()
		return
	if not goals_hud.visible:
		goals_hud.call("set_rows", _goal_rows(level_goals(false), false, ""))
		goals_hud.show()
		if _banner_active():
			_banner_below_goals()
	goals_intro_t -= delta
	goals_hud.modulate.a = clampf(goals_intro_t / 0.4, 0.0, 1.0) * clampf((GOALS_INTRO_T - goals_intro_t) / 0.25, 0.0, 1.0)
	if goals_intro_t <= 0.0:
		goals_hud.hide()


## ---- 1.92: bölüm hedef türleri (Levels.TYPES) ----

## Bölümün geçilen kısmı (metre). Hayatta kal bölümünde süreden gelir: olaylar, parçalar ve
## yarı yol kaydı süreye göre yayılır, bitiş kapısı yoktur.
func _lvl_done() -> float:
	if level_type == "survive":
		return level_len * clampf(level_time / maxf(1.0, float(level_tinfo.get("t", 50.0))), 0.0, 1.0)
	return meters - start_m


## Hedef yüzünden geçilemeyen bölüm (alev sönmedi)
func _obj_cause() -> bool:
	return death_cause == "timeup" or death_cause == "collect"


func _obj_fail(cause: String) -> void:
	death_cause = cause
	crashlog.note("hedef tutmadı " + cause)
	_die()


func _obj_left_s() -> int:
	return maxi(0, ceili(float(level_tinfo.get("t", 0.0)) - level_time))


## Temiz geçiş: bölüm sayacı; zamana karşı bölümünde kısa hız artışı
func _obj_clean_pass() -> void:
	if not level_mode:
		return
	level_pgood += 1
	if level_type == "race":
		race_boost = minf(RACE_BOOST_MAX, maxf(race_boost, 0.0) + RACE_PASS_BOOST)
	elif level_type == "escape":
		esc_gain = maxf(0.0, esc_gain - ESCAPE_PASS_PUSH)


## Açılış kartındaki hedef yazısı
func _obj_goal_text() -> String:
	match level_type:
		"survive":
			return tr("%d sn hayatta kal") % int(level_tinfo.get("t", 0.0))
		"race":
			return tr("%d sn içinde sona ulaş") % int(level_tinfo.get("t", 0.0))
		"collect":
			return tr("%d kor tozu toplayıp sona ulaş") % int(level_tinfo.get("n", 0))
		"escape":
			return tr("karanlıktan kaçıp sona ulaş")
		"coldrun":
			return tr("odunsuz sona ulaş")
	return tr("sona ulaş")


## Türün ilk geldiği bölümde tek satırlık tanıtım
func _obj_intro() -> String:
	match level_type:
		"survive":
			return tr("Yeni hedef: Hayatta kal! %d saniye dayan, bitiş kapısı yok") % int(level_tinfo.get("t", 0.0))
		"race":
			return tr("Yeni hedef: Zamana karşı! Bitişe %d saniyede ulaş, temiz geçişler hızlandırır") % int(level_tinfo.get("t", 0.0))
		"perfect":
			return tr("Yeni hedef: Kusursuz geçiş! %d geçişi hiç değmeden geç") % int(level_tinfo.get("n", 0))
		"collect":
			return tr("Yeni hedef: Kor topla! Bitişten önce %d kor tozu topla") % int(level_tinfo.get("n", 0))
		"escape":
			return tr("Yeni hedef: Kaçış! Karanlık bölüm boyunca arkanda, ona değme")
		"coldrun":
			return tr("Yeni hedef: Sınırlı ısı! Odun yok, kömür ve kor tozuyla idare et")
	return ""


## Skorun altındaki tek satır: canlı sayaç ya da geri sayım
func _obj_hud_text() -> String:
	var nm := tr(str(Levels.TYPE_NAMES.get(level_type, "")))
	match level_type:
		"survive", "race":
			var left := _obj_left_s()
			return "%s  %d:%02d" % [nm, left / 60, left % 60]
		"perfect":
			return "%s  %d/%d" % [nm, mini(level_pgood, int(level_tinfo.get("n", 0))), int(level_tinfo.get("n", 0))]
		"collect":
			return "%s  %d/%d" % [nm, mini(level_embers, int(level_tinfo.get("n", 0))), int(level_tinfo.get("n", 0))]
		"escape":
			return "%s  ·  %s" % [nm, tr("karanlığa değme")]
		"coldrun":
			return "%s  ·  %s" % [nm, tr("odun yok")]
	return ""


func _update_obj_line() -> void:
	if obj_label == null:
		return
	# Bölüm açılış kartı ekrandayken gizli (kart hedefi zaten yazıyor)
	var on := level_mode and level_type != "" and state == State.PLAYING and not world_card.visible
	obj_label.visible = on
	if not on:
		return
	obj_label.text = _obj_hud_text()
	var warn := false
	match level_type:
		"race":
			warn = _obj_left_s() <= 10
		"escape":
			warn = chase.edge_x > -100.0 and fire.position.x < chase.edge_x + 70.0
		"coldrun":
			warn = temp < temp_max * 0.3
	var done := (level_type == "perfect" and level_pgood >= int(level_tinfo.get("n", 0))) \
		or (level_type == "collect" and level_embers >= int(level_tinfo.get("n", 0)))
	var col := Color(1.0, 0.86, 0.55)
	if warn:
		col = Color(1.0, 0.5 + 0.2 * sin(run_seconds * 10.0), 0.4)
	elif done:
		col = Color(0.7, 1.0, 0.6)
	obj_label.add_theme_color_override("font_color", col)


## Hedef satırı açıkken güç ve heyecan yazıları biraz aşağı iner (çakışmasın)
func _place_obj_line() -> void:
	if obj_label == null:
		return
	var on := level_mode and level_type != ""
	power_label.position.y = (222.0 if on else 168.0) + top_inset
	thrill_label.position.y = (250.0 if on else 200.0) + top_inset


## Bölüm sonu şeridindeki hedef satırı: [yazı, tuttu mu]
func _obj_done_line() -> Array:
	match level_type:
		"survive":
			return [tr("Hayatta kaldın %d sn") % int(level_tinfo.get("t", 0.0)), true]
		"race":
			return [tr("Zamanında vardın: %d sn kala") % _obj_left_s(), true]
		"perfect":
			var n := int(level_tinfo.get("n", 0))
			return [tr("Kusursuz geçiş %d/%d") % [mini(level_pgood, n), n], level_pgood >= n]
		"collect":
			return [tr("Kor toplandı %d/%d") % [level_embers, int(level_tinfo.get("n", 0))], true]
		"escape":
			return [tr("Karanlıktan kaçtın"), true]
		"coldrun":
			return [tr("Odunsuz geçtin"), true]
	return ["", false]


## Sonuç ekranı (bölüm geçilemedi): hangi hedef, ne kadar kaldı
func _obj_fail_line() -> String:
	var left_m := maxi(1, int(level_len - _lvl_done()))
	match level_type:
		"survive":
			return tr("Hayatta kal: %d sn daha dayanman gerekiyordu") % maxi(1, _obj_left_s())
		"race":
			if death_cause == "timeup":
				return tr("Zamana karşı: süre doldu, bitişe %d m kaldı") % left_m
			return tr("Zamana karşı: %d sn kalmıştı, bitişe %d m") % [_obj_left_s(), left_m]
		"perfect":
			return tr("Kusursuz geçiş %d/%d") % [mini(level_pgood, int(level_tinfo.get("n", 0))), int(level_tinfo.get("n", 0))]
		"collect":
			var need := int(level_tinfo.get("n", 0))
			return tr("Kor topla: %d/%d, %d eksik") % [level_embers, need, maxi(0, need - level_embers)]
		"escape":
			return tr("Kaçış: bitişe %d m kaldı") % left_m
		"coldrun":
			return tr("Sınırlı ısı: bitişe %d m kaldı") % left_m
	return ""


## Kaçış: karanlık bölüm boyunca alevin arkasında durur, ara sıra öne atılır. Her darbe onu
## yaklaştırır (esc_gain), temiz geçişler geri iter, zamanla kendiliğinden geri çekilir.
## Değersen ısın hızla gider; sağa atılmak kısa süre kurtarır.
func _update_escape(delta: float) -> void:
	if state != State.PLAYING or run_intro_t > 0.0 or meters - start_m < 12.0:
		chase.edge_x = -200.0
		return
	esc_t += delta
	chase_t = 1.0   # diğer sistemler (olaylar, bot) kovalamaca sürüyor bilsin
	esc_gain = maxf(0.0, esc_gain - ESCAPE_RECOVER * delta)
	var peak := fire_home_x - 110.0 + esc_gain + sin(esc_t * 0.9) * 14.0
	# Her 13 sn'de bir kısa öne atılma (kenar kıpırdar, önceden belli olur)
	var ph := fmod(esc_t, 13.0)
	if ph > 10.0:
		peak += 34.0 * sin(clampf((ph - 10.0) / 3.0, 0.0, 1.0) * PI)
	chase.edge_x = lerpf(-200.0, peak, clampf(esc_t / 3.0, 0.0, 1.0))
	if fire.position.x < chase.edge_x + 30.0:
		esc_touch += delta
		temp -= ESCAPE_COLD * delta
		last_hit = "dark"
		last_hit_t = 0.0
		world_hit = true
		hud.flash = maxf(hud.flash, 0.5)
		shake = maxf(shake, 0.25)


## Bot: kor topla bölümünde öndeki en yakın kor tozunun yüksekliği (yoksa -1)
func _ember_target_y() -> float:
	var best := -1.0
	var bx := 1.0e9
	if level_type == "coldrun":
		for w in woods:
			if w.position.x > fire.position.x + 10.0 and w.position.x < fire.position.x + 520.0 and w.position.x < bx:
				bx = w.position.x
				best = w.position.y
		if best > 0.0:
			return best
	for d in embers.dots:
		var p: Vector2 = d[0]
		if p.x > fire.position.x + 10.0 and p.x < fire.position.x + 420.0 and p.x < bx:
			bx = p.x
			best = p.y
	return best


func _update_level() -> void:
	if state != State.PLAYING:
		return
	var done := _lvl_done()
	# Zamana karşı: süre biterse bölüm geçilmez
	if level_type == "race" and level_time >= float(level_tinfo.get("t", 90.0)) and done < level_len:
		_obj_fail("timeup")
		return
	# Güneş parçaları: 1. kolay (alevin hizasında), 2. beceri ister (tavana yakın),
	# 3. gizli ve riskli (zemine çok yakın, soğuk toprağın hemen üstünde)
	var marks := [0.25, 0.55, 0.85]
	_check_halfway(done)
	# Hareketli kayaların arasında parça taşın içine düşebilir: o geçit bitince gelir
	var rocky := (seg_kind == "moving" or seg_kind == "zigzag") and pace_phase == 1
	if level_shard_next < marks.size() and done >= level_len * float(marks[level_shard_next]) - 14.0 and not rocky:
		var y := 0.0
		match level_shard_next:
			0:
				y = clampf(fire.position.y, 320.0, ground_y - 220.0)
			1:
				y = 215.0
			_:
				y = ground_y - 70.0
		if seg_kind == "gates":
			y = seg_gap_y
		if lane_mode:
			# Parça, son sıranın boş şeridinin bir sonrakine: biraz şerit değiştirmek ister
			y = lane_y[(lane_free + 1 + level_shard_next) % 3]
			lane_dist = maxf(lane_dist, 260.0)
		segments.add_shard(Vector2(view.x + 60.0, y))
		if level_g == 0 and level_shard_next == 0:
			_show_banner(tr("Güneş parçası! Eski güneşten kopmuş bir parça.\nHer bölümde 3 tane var, topla."))
		level_shard_next += 1
	# Gizli rota: bölümün ortasında sıcak hava akımı alevi tepedeki altın kor tozlarına taşır
	if bool(level_info.get("secret", false)) and not level_secret_done and not lane_mode and done >= level_len * 0.45 and pace_phase != 1:
		level_secret_done = true
		var th: HazardScript = HazardScript.new()
		hazard_layer.add_child(th)
		th.position.x = view.x + 40.0
		th.setup_band(HazardScript.Kind.THERMAL, 200.0, 170.0, ground_y)
		hazards.append(th)
		embers.add_line(Vector2(view.x + 260.0, 215.0), 16, 40.0, 3, 0.0, true)
		_show_banner(tr("Gizli rota! Sıcak havaya gir, seni tepeye taşısın"))
	# Son düzlük: hızlan, bitiş kapısına koş
	if not level_final and done >= level_len * _final_at() and boss_t <= 0.0:
		level_final = true
		if not BLAZE_RUN:
			_show_banner(tr("Son saniyeler! Dayan") if level_type == "survive" else tr("Son düzlük! Bitişe koş"))
		fire.do_flare()
		fire.pulse_ring(Color(1.0, 0.85, 0.45))
		sfx.play("flare", -4.0, 0.0)
		embers.add_line(Vector2(view.x + 120.0, clampf(fire.position.y, 300.0, ground_y - 250.0)), 12, 46.0, 2, 0.0, false)
	# Alev Koşusu: bitişe ~6 sn kala (patron bölümünde patron yenilince zaten başlar)
	if BLAZE_RUN and not blaze_done and boss_t <= 0.0 and _blaze_left() <= BLAZE_SEC:
		_start_blaze()
	if blaze_on:
		_update_blaze(get_process_delta_time())
	# Bitiş kapısı ekrana girince görünür, dünyayla birlikte yaklaşır
	var left_px := (level_len - done) * PX_PER_METER
	if left_px < view.x + 120.0 and finish_gate == null and level_type != "survive":
		finish_gate = FinishScript.new()
		finish_gate.top = 150.0
		finish_gate.bottom = ground_y
		world.add_child(finish_gate)
	if finish_gate != null:
		finish_gate.position = Vector2(fire_home_x + left_px, 0.0)
		finish_gate.near = clampf(1.0 - left_px / 420.0, 0.0, 1.0)
		# 1.93: ekrana girdiği andan girişe dek büyür ve parlar
		finish_gate.approach = clampf(1.0 - (left_px - 60.0) / maxf(view.x, 1.0), 0.0, 1.0)
		finish_gate.low_fx = low_fx
	if done >= level_len and boss_t <= 0.0:
		# Kor topla: hedefe ulaşmadan bitişe gelmek bölümü geçirmez
		if level_type == "collect" and level_embers < int(level_tinfo.get("n", 0)):
			_obj_fail("collect")
			return
		if finish_gate != null:
			# Kapı yalnızca bir kez tamamlatır; giriş efektini oynatıp kendini siler
			if not finish_gate.enter():
				return
			finish_gate = null
			sfx.play("gate", -1.0, 0.0)
			juice.flash(Color(1.0, 0.9, 0.6), 0.35, 0.4)
			shake = maxf(shake, 0.3)
		_complete_level()


func _clear_finish_gate() -> void:
	if finish_gate != null:
		finish_gate.queue_free()
		finish_gate = null


## Bölüm görevlerinin istatistikleri. cleared: bölüm bitti (sönünce yalnız kor tozu sayılır)
func _level_quest_stats(cleared: bool) -> void:
	if not level_mode:
		return
	stats["lv_embers"] = level_embers
	# Riskli rota "seçildi": rotanın çift değerli tozlarından en az biri toplandı
	stats["lv_risky"] = 1 if int(stats.get("risky", 0)) > 0 else 0
	if not cleared:
		return
	stats["lv_clear"] = 1
	stats["lv_nohit"] = 1 if level_hits == 0 else 0
	stats["boss_win"] = 1 if bool(level_info.get("boss", false)) else 0
	stats["lv_special"] = 1 if level_type != "" else 0


func _complete_level() -> void:
	_end_blaze(true)
	progress.refund_entry(level_g)   # bitiren oyuncu giriş kalbini geri alır
	fire.cheer(4.0)
	fire.kick(6.0)
	# Bir bölüm bitiren oyuncu kontrolleri öğrenmiştir: ipuçları bir daha çıkmaz
	if not progress.tutorial_done:
		progress.tutorial_done = true
		Analytics.once(progress, Analytics.TUTORIAL_COMPLETE, {"via": "level"})
	var mask := 1
	if level_shards >= Levels.SHARDS:
		mask |= 2
	if _goal3_done():
		mask |= 4
	var res: Array = progress.finish_level(level_g, mask)
	progress.clear_level_fail(level_g)
	var shard_res: Array = progress.record_shards(level_g, level_shards)
	if int(shard_res[0]) > 0:
		res[1] = int(res[1]) + int(shard_res[0])
	var bonus_kor := int(level_info.get("bonus", 0))
	if bonus_kor > 0 and bool(res[2]):
		progress.kor += bonus_kor
		progress.kor_lifetime += bonus_kor
		res[1] = int(res[1]) + bonus_kor
	crashlog.note("bölüm bitti %s maske=%d" % [Levels.title(level_g), mask])
	Analytics.event(Analytics.LEVEL_COMPLETE, {"level": level_g + 1, "stars": ProgressScript.star_bits(mask), "hits": level_hits, "seconds": int(Time.get_ticks_msec() / 1000.0 - level_t0)})
	if autoplay:
		print("AUTOPLAY level done ", Levels.title(level_g), " mask=", mask)
	# Macera görevleri: finish_run bu sayaçları günlük/haftalık göreve ve lv_life'a yazar
	_level_quest_stats(true)
	# Beceri ödülleri (hasarsız, boss ustası, seri ustası): bir kez verilir, şeritte/sonuçta satır olur
	var skill: Array = _grant_level_skill()
	# 2.13: bölümde toplanan nadir Kor şimdi verilir
	var rare_got := rare_pending
	if rare_pending > 0:
		progress.kor += rare_pending
		progress.kor_lifetime += rare_pending
		rare_pending = 0
	if level_info["final"]:
		# 2.13: final bölümü de sandık ve alev puanı verir (önceden atlanıyordu)
		var fst := ProgressScript.star_bits(mask)
		progress.level_chest(level_g, fst, bool(res[2]))
		progress.add_flame_xp((20 + 10 * fst) if bool(res[2]) else (8 + 4 * fst))
		progress.save()
		# level_mode açık kalır: sonuçta bölüm mesafesi sayılır, serbest uçuş rekoruna 2400 m yazılmaz
		_start_finale()
		return
	state = State.DEAD
	dead_time = 0.0
	pressing = false
	pause_btn.hide()
	stats["meters"] = int(meters - start_m)
	progress.finish_run(_score(), stats)
	_log_spirit_unlocks()
	if bool(res[2]):
		Analytics.once(progress, Analytics.FIRST_LEVEL_COMPLETE, {"level": level_g + 1})
		if (level_g + 1) % Levels.PER_WORLD == 0:
			Analytics.once(progress, Analytics.WORLD_COMPLETE, {"world": level_w + 1}, "world_%d" % (level_w + 1))
	sfx.play("level", -3.0, 0.0)
	fire.do_flare()
	_burst(fire.position, Color(1.0, 0.85, 0.4, 1.0), 40, 320.0)
	# Bölüm sonu ekranının arkasında eski ipucu yazısı kalmasın
	if _banner_tw != null and _banner_tw.is_valid():
		_banner_tw.kill()
	banner_label.modulate.a = 0.0
	var lscore := _score()
	progress.level_score(level_g, lscore)
	var unlock := ""
	if bool(res[2]) and level_g + 1 < Levels.COUNT and (level_g + 1) % Levels.PER_WORLD == 0:
		var nw := Levels.world_of(level_g + 1)
		unlock = tr("Yeni dünya açıldı: %s") % tr(str(backdrop.THEMES[clampi(nw, 0, backdrop.THEMES.size() - 1)]["name"]))
	# Bölüm ödülü (eski sandık): Kor tek satırda toplanır, ayrıca ekran yok
	var nst := ProgressScript.star_bits(mask)
	var ch: Dictionary = progress.level_chest(level_g, nst, bool(res[2]))
	var kor_total := int(res[1]) + int(ch["kor"]) + int(skill[1]) + rare_got
	# "Kor bereketi": bölüm ödülüne +%8/seviye
	var kor_up := progress.kor_bonus(kor_total)
	if kor_up > 0:
		progress.kor += kor_up
		progress.kor_lifetime += kor_up
		kor_total += kor_up
	# Bölüm sürprizi: gece, kor yağmuru ve altın odun bölümlerinde Kor ödülü artar
	var twist_kor := 0
	if kor_total > 0 and level_twist != "":
		twist_kor = int(roundf(float(kor_total) * float(Levels.TWIST_KOR.get(level_twist, 0.0))))
		if twist_kor > 0:
			progress.kor += twist_kor
			progress.kor_lifetime += twist_kor
			kor_total += twist_kor
	# İlk bölümü ilk denemede geçen oyuncu da hoş geldin hediyesini alır (önceden yalnızca
	# sönünce sonuç ekranında veriliyordu) ve şerit biraz daha uzun kalır: ilk zafer anı
	var welcome_gift := _grant_first_clear_gift()
	kor_total += welcome_gift
	# Alev büyümesi: her bölüm puan verir, eşikte alev seviye atlar (+Kor)
	var up: int = progress.add_flame_xp((20 + 10 * nst) if bool(res[2]) else (8 + 4 * nst))
	# Kısa şerit, sonra kendiliğinden sıradaki bölüm
	level_adv_t = LEVEL_ADV_T + (FIRST_CLEAR_EXTRA_T if welcome_gift > 0 else 0.0)
	var offer_double := _double_offer_ok(kor_total)
	if offer_double:
		level_adv_t = maxf(level_adv_t, DOUBLE_OFFER_T)
	var ui := LevelToastScript.new()
	ui.view = view
	ui.top_y = 175.0 + top_inset
	ui.skills = skill[0]
	ui_layer.add_child(ui)
	var gift_line := (tr("Hoş geldin hediyesi: +%d Kor") % welcome_gift) if welcome_gift > 0 else ""
	if level_type == "escape":
		chase.edge_x = -200.0
		chase_t = 0.0
	var od := _obj_done_line()
	ui.obj_line = str(od[0])
	ui.obj_ok = bool(od[1])
	ui.stat_line = level_stat_line(int(stats.get("perfect_segs", 0)), best_combo)
	ui.goal_items = level_end_goal_items(mask)
	ui.setup(Levels.title(level_g), int(progress.level_stars[level_g]), mask, (tr("+%d Kor") % kor_total) if kor_total > 0 else "", gift_line, "", level_adv_t)
	ui.star_pop.connect(func(i: int) -> void:
		sfx.play("star", -4.0 + i * 1.5, 0.0)
		_vibrate(20 + i * 10))
	level_end_ui = ui
	# Şerit tek başına konuşur: derece yazısı ve nadir kor kartı kapanır, görev kartı şeridin altına kayar
	_clear_notes_for_strip()
	# Önemli olaylar alevin üstünde kısa yazı olarak çıkar
	var notes: Array = []
	if up > 0:
		fire.level = progress.fire_level()
		fire.pulse_ring(Color(1.0, 0.85, 0.45))
		notes.append(tr("Alevin büyüdü! Seviye %d") % progress.fire_level())
	for e in ch["extra"]:
		notes.append(str(e))
	if twist_kor > 0:
		notes.append(tr("Bölüm sürprizi: +%d Kor") % twist_kor)
	if unlock != "":
		notes.append(unlock)
	var notes_y := maxf(440.0 + top_inset, ui.rect().end.y + 60.0)
	_double_kor = kor_total if offer_double else 0
	if offer_double:
		_show_double_btn(ui)
		notes_y = maxf(notes_y, double_btn.position.y + double_btn.size.y + 60.0)
	for i in notes.size():
		_popup(Vector2(view.x * 0.5 - 150.0, notes_y + 50.0 * i), str(notes[i]), Color(1.0, 0.88, 0.5))
	progress.save()
	level_end_ui = ui


## Bölüm sonu şeridi için tek kısa satır: mükemmel geçiş ve en uzun seri (yalnız 0'dan büyükse)
## Bölüm sonu şeridi: hangi yıldız hangi hedeften geldi (kısa yazı + bu turda tuttu mu)
func level_end_goal_items(mask: int) -> Array:
	var sh := mini(level_shards, Levels.SHARDS)
	return [{"text": tr("Bitiş"), "on": (mask & 1) != 0},
		{"text": tr("%d/%d parça") % [sh, Levels.SHARDS], "on": (mask & 2) != 0},
		{"text": _goal3_result(), "on": (mask & 4) != 0}]


func level_stat_line(perfect_segs: int, combo_best: int) -> String:
	var parts := PackedStringArray()
	if perfect_segs > 0:
		parts.append("%s %d" % [tr("Mükemmel geçiş"), perfect_segs])
	if combo_best > 0:
		parts.append("%s %d" % [tr("En uzun seri"), combo_best])
	return "  ·  ".join(parts)


## Yeni açılan ateş ruhları (bir kez): tur ya da bölüm sonunda
func _log_spirit_unlocks() -> void:
	if autoplay:
		return
	for i in CompanionScript.SPIRITS.size():
		if str(CompanionScript.SPIRITS[i]["need"][0]) == "" or not CompanionScript.is_unlocked(progress, i):
			continue
		Analytics.once(progress, Analytics.SPIRIT_UNLOCK, {"spirit": i}, "spirit_%d" % i)


## Reklam onay formu (UMP) açılışta değil, ilk bölüm/tur bittikten sonra menüye ilk dönüşte açılır;
## yalnızca reklam gösterilecekse (satın alma yapmamış oyuncu)
func _consent_gate() -> void:
	if services == null or autoplay:
		return
	if int(progress.life.get("runs", 0)) >= 1 and not progress.paid and services.ads_on():
		services.allow_consent_form()


## Bölüm sonu beceri ödülleri: [anahtar, Kor, eklenecek mi]. "Boss ustası" Kusursuz patron ödülünün
## kendisidir (sınav sonunda zaten verildi): şeritte satır olarak görünür, Kor ikinci kez eklenmez
static func level_skill_list(hits: int, boss_level: bool, boss_clean: bool, legend: int) -> Array:
	var out: Array = []
	if hits == 0:
		out.append(["Hasarsız bölüm +%d Kor", SKILL_NOHIT_KOR, true])
	if boss_level and boss_clean:
		out.append(["Boss ustası +%d Kor", BOSS_CLEAN_KOR, false])
	if legend > 0:
		out.append(["Seri ustası +%d Kor", SKILL_STREAK_KOR, true])
	return out


## Beceri ödüllerini bir kez verir: [satırlar, eklenen Kor]. Satırlar sonuç ekranı için stats'a da yazılır
func _grant_level_skill() -> Array:
	if not level_mode or level_skill_done:
		return [PackedStringArray(), 0]
	level_skill_done = true
	var lines := PackedStringArray()
	var add := 0
	for e in level_skill_list(level_hits, bool(level_info.get("boss", false)), int(stats.get("boss_clean", 0)) > 0, level_legend):
		lines.append(tr(str(e[0])) % int(e[1]))
		if bool(e[2]):
			add += int(e[1])
	if add > 0:
		progress.kor += add
		progress.kor_lifetime += add
	stats["skill_kor"] = add
	stats["skill_lines"] = lines
	if not lines.is_empty():
		crashlog.note("beceri ödülü +%d (%s)" % [add, ", ".join(lines)])
	return [lines, add]


## Bölüm şeridi açılınca: derece yazısı ve kartlar kapanır, görev kartı şeridin altına iner
func _clear_notes_for_strip() -> void:
	if _grade_tw != null and _grade_tw.is_valid():
		_grade_tw.kill()
	if grade_box != null and is_instance_valid(grade_box):
		grade_box.hide()
	for c in get_tree().get_nodes_in_group("reward_card"):
		(c as Node).queue_free()
	for c in get_tree().get_nodes_in_group("goal_toast"):
		var cc := c as Control
		if cc == null or cc.is_queued_for_deletion():
			continue
		var y := free_slot(float(cc.get_meta("slot_y", cc.position.y)), cc.size.y, _note_rects(cc), top_inset + 140.0, ground_y - 40.0)
		cc.position.y = y
		cc.set_meta("slot_y", y)


## İlk turda bölüm bitiren yeni oyuncuya hoş geldin hediyesi (bir kez). Verilen Kor'u döndürür
func _grant_first_clear_gift() -> int:
	if not first_run or daily_run or progress.welcome_done:
		return 0
	progress.welcome_done = true
	progress.kor += WELCOME_KOR
	progress.kor_lifetime += WELCOME_KOR
	return WELCOME_KOR


## Bölüm bitti kartından sonra (ya da dokununca) sıradaki bölüm hemen başlar
func _advance_level() -> void:
	level_adv_t = 0.0
	_close_level_end()
	var nx := level_g + 1
	_enter_ready()
	if nx >= Levels.COUNT:
		return
	# Kalp yoksa bir sonraki bölüme zorla girmesin, kalp kutusu açılsın
	if _hearts_block(nx):
		_show_hearts_box(nx)
		return
	pending_level = nx
	_start()


func _close_level_end() -> void:
	if level_end_ui != null and is_instance_valid(level_end_ui):
		level_end_ui.queue_free()
	level_end_ui = null
	double_btn = null   # şeridin çocuğu: onunla birlikte silinir
	_double_kor = 0
	_double_wait = false


## Bölüm sonu 2x Kor teklifi: yeni oyuncuya yok, reklam hazırsa, günlük sınır içinde
func _double_offer_ok(kor_earned: int) -> bool:
	if autoplay or daily_run or not level_mode or services == null or not services.ads_on():
		return false
	return progress.can_double(level_g, kor_earned) and services.ad_ready("double")


## Şeridin altında küçük düğme; şerit silinince o da gider
func _show_double_btn(ui: Control) -> void:
	var b := Button.new()
	b.theme = menu.theme
	b.text = tr("2x Kor (reklam)")
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	for st_name in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.3, 0.13, 0.05, 0.94) if st_name != "pressed" else Color(0.5, 0.22, 0.08, 0.96)
		sb.border_color = Color(1.0, 0.7, 0.32, 0.95)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(34)
		b.add_theme_stylebox_override(st_name, sb)
	b.size = Vector2(300, 68)
	b.position = Vector2((view.x - b.size.x) * 0.5, ui.rect().end.y + 16.0)
	b.pivot_offset = b.size * 0.5
	b.pressed.connect(_on_double_pressed)
	ui.add_child(b)
	double_btn = b
	# Hafif nabız: dikkat çeker ama bağırmaz
	var tw := b.create_tween().set_loops(4)
	tw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.35)
	tw.tween_property(b, "scale", Vector2.ONE, 0.35)


func _on_double_pressed() -> void:
	if _double_wait or _double_kor <= 0 or services.is_busy() or level_adv_t <= 0.0:
		return
	_double_wait = true
	if double_btn != null and is_instance_valid(double_btn):
		double_btn.disabled = true
		double_btn.hide()
	if level_end_ui != null and is_instance_valid(level_end_ui):
		level_end_ui.hold = true
	services.show_rewarded_ad("double")


## Reklam bitti: izlediyse bölüm Kor'u bir kez daha; her durumda kısa süre sonra akış sürer
func _finish_double(rewarded: bool) -> void:
	var was := _double_wait
	_double_wait = false
	var on_strip := level_end_ui != null and is_instance_valid(level_end_ui)
	if on_strip:
		level_end_ui.hold = false
	if not was or state != State.DEAD or level_adv_t <= 0.0:
		return
	var add := progress.reward_double(_double_kor) if rewarded else 0
	if add > 0:
		sfx.play("pickup", 0.0, 0.0)
		fire.pulse_ring(Color(1.0, 0.85, 0.45))
		if on_strip:
			level_end_ui.set_line(tr("+%d Kor") % (_double_kor + add) + "  ·  2x")
		_popup(Vector2(view.x * 0.5 - 150.0, view.y * 0.36), tr("2x Kor! +%d") % add, Color(1.0, 0.88, 0.5))
	_double_kor = 0
	level_adv_t = maxf(level_adv_t, 1.4 if add > 0 else 0.8)
	if on_strip:
		level_end_ui.extend(level_adv_t)


## İlk turlarda kontrol sade kalsın: yetenek eğitim bitince açılır
func _sun_unlocked() -> bool:
	return progress.tutorial_done or autoplay


func _add_sun_charge(n: float) -> void:
	if not _sun_unlocked() or state != State.PLAYING:
		return
	var was := sun_charge >= SUN_CHARGE_NEED
	var cira := CompanionScript.val_if(companion.kind, comp_lv, "sun")
	if cira > 0.0:
		n *= 1.0 + cira / 100.0
	n *= progress.ability_mult()   # "Güneş ateşi" yükseltmesi
	sun_charge = minf(sun_charge + n, SUN_CHARGE_NEED)
	if not was and sun_charge >= SUN_CHARGE_NEED:
		sfx.play("star", -6.0)
		if cira > 0.0:
			_comp_cue()
		if not sun_hint_done:
			sun_hint_done = true
			_show_banner(tr("Güneş Patlaması hazır! Güneş düğmesine dokun"))


## Güneş Patlaması: yakındaki engelleri yakar, biraz ısı verir, kısa koruma sağlar
func _sun_blast() -> void:
	if state != State.PLAYING or paused or sun_charge < SUN_CHARGE_NEED:
		return
	sun_charge = 0.0
	var cleared := 0
	for i in range(hazards.size() - 1, -1, -1):
		var h := hazards[i]
		if h.kind == HazardScript.Kind.THERMAL:
			continue
		# Ekrandaki (ve hemen gelecek) tehlikeler yanar
		if h.position.x > view.x + 60.0 and h.position.distance_to(fire.position) > SUN_BLAST_R:
			continue
		_burst(h.position, Color(1.0, 0.85, 0.4), 16, 260.0)
		h.queue_free()
		hazards.remove_at(i)
		cleared += 1
	for i in range(fields.size() - 1, -1, -1):
		var f := fields[i]
		if f.kind != FieldScript.Kind.VORTEX or f.position.x > view.x + FieldScript.VORTEX_PULL_R:
			continue
		_burst(f.position, Color(1.0, 0.85, 0.4), 20, 300.0)
		f.queue_free()
		fields.remove_at(i)
		cleared += 1
	for i in range(obstacles.size() - 1, -1, -1):
		var ob := obstacles[i]
		if ob.position.x > view.x + 120.0:
			continue
		_burst(ob.position, Color(1.0, 0.85, 0.4), 20, 300.0)
		ob.queue_free()
		obstacles.remove_at(i)
		cleared += 1
	cleared += boss_fx.clear_shots()
	temp = minf(temp + temp_max * 0.12, temp_max)
	ground_iframe = maxf(ground_iframe, 1.0)
	gate_iframe = maxf(gate_iframe, 1.0)
	stats["sun_blast"] = int(stats.get("sun_blast", 0)) + 1
	fire.cheer(1.5)
	fire.grand(1.2)
	fire.swell(1.0)
	fire.pulse_ring(Color(1.0, 0.9, 0.5, 1.0))
	juice.flash(Color(1.0, 0.85, 0.5), 0.35, 0.35)
	shake = maxf(shake, 0.5)
	_hitstop(0.03)
	_burst(fire.position, Color(1.0, 0.85, 0.4), 48, 420.0)
	_popup(fire.position + Vector2(0, -70), tr("Güneş Patlaması!"), Color(1.0, 0.88, 0.5))
	sfx.play("flare", 0.0)
	sfx.play("boss", -8.0, 0.1)
	_vibrate(70)
	if crashlog != null:
		crashlog.note("güneş patlaması %d" % cleared)


## Yeni bölüm türlerinin üretimi. Bir sonraki üretime kalan süreyi döndürür.
func _seg_hazard() -> HazardScript:
	var h: HazardScript = HazardScript.new()
	hazard_layer.add_child(h)
	h.position.x = view.x + 40.0
	hazards.append(h)
	return h


func _spawn_new_segment() -> float:
	var spd := maxf(speed, 1.0)
	var d := _diff()
	match seg_kind:
		"fireflies":
			_spawn_firefly_path()
			return 2.6
		"wind":
			var h := _seg_hazard()
			h.setup_band(HazardScript.Kind.WIND, 300.0, 170.0, ground_y)
			seg_flip = not seg_flip
			h.dir = Vector2(-0.2, -1.0 if seg_flip else 1.0).normalized()
			h.strength = lerpf(WIND_MIN, WIND_MAX, 0.5 + 0.3 * d)
			return (300.0 + 300.0) / spd
		"updraft":
			var h := _seg_hazard()
			h.setup_band(HazardScript.Kind.THERMAL, 180.0, 170.0, ground_y)
			embers.add_line(Vector2(view.x + 190.0, 230.0), 7, 40.0, 0, 0.0, true)
			return (180.0 + 560.0) / spd
		"moving":
			var gap := lerpf(410.0, 350.0, d) * _assist_gap()
			# Kayan geçidin merkezi bir öncekine yakın (alevin hizasından başlar), salınım ölçülü
			seg_gap_y = clampf(seg_gap_y + randf_range(-110.0, 110.0), 380.0, ground_y - 340.0)
			var base := seg_gap_y
			segments.add_moving_pillar(view.x + 80.0, base, gap, lerpf(80.0, 120.0, d), lerpf(1.2, 1.7, d))
			if randf() < 0.5:
				_add_wood(view.x + 80.0 + 200.0, base, _pick_fuel(view.x + 300.0))
			return (520.0 + spd * 0.35) / spd
		"zigzag":
			seg_flip = not seg_flip
			# Ahmet 1.82: üst-alt farkı çok büyüktü (~490 px her geçitte), soğukken kurtulunmuyordu.
			# Boşluklar ekran ortasının biraz üstü/altı, aralık daha uzun.
			var gap := lerpf(430.0, 380.0, d) * _assist_gap()
			# Zikzak alevin girdiği yükseklik çevresinde salınır; iki boşluk arası 220-300 px
			var mid := clampf(seg_gap_y, 420.0, ground_y - 380.0)
			var amp := lerpf(110.0, 150.0, d)
			var gy := mid - amp if seg_flip else mid + amp
			segments.add_pillar(view.x + 80.0, gy, gap)
			# 1.86: zikzakta ısı tükenmesin, boşluğun ortasında yarı yarıya odun
			if randf() < 0.5:
				_add_wood(view.x + 80.0 + 40.0, gy, _pick_fuel(view.x + 200.0))
			return (520.0 + spd * 0.4) / spd
		"rainband":
			var h := _seg_hazard()
			h.setup_band(HazardScript.Kind.RAIN, 260.0, 170.0, ground_y)
			# Kuru boşlukta bir odun: ödül ama dikkat ister
			_add_wood(view.x + 40.0 + 260.0 + 150.0, randf_range(360.0, ground_y - 260.0), _pick_fuel(view.x + 450.0))
			return (260.0 + 330.0) / spd
		"moths":
			var h := _seg_hazard()
			h.position.x = view.x + 60.0
			h.setup_moth(randf_range(300.0, ground_y - 180.0))
			h.target_y = fire.position.y
			# 1.92: güve bölümünde biraz daha seyrek (W4'ün en sert basamağı güveler)
			return lerpf(2.15, 1.7, d)
		"icefall":
			var h := _seg_hazard()
			h.position.x = fire_home_x + spd * (HazardScript.ICICLE_WARN + 0.35) * randf_range(0.7, 1.3) + randf_range(-60.0, 60.0)
			h.setup_icicle(150.0, ground_y)
			h.stone = biome_rules.is_stone_world()
			sfx.play("cold", -14.0)
			return lerpf(1.6, 1.15, d)
		"orbs":
			embers.add_orb(Vector2(view.x + 60.0, randf_range(320.0, ground_y - 260.0)))
			return 1.6
		"blooms":
			# Zemine yakın kor çiçekleri: alçalmayı ödüllendirir
			_add_field(FieldScript.Kind.BLOOM, Vector2(view.x + 60.0, ground_y - 55.0))
			return lerpf(440.0, 520.0, d) / spd
		"vortex":
			var vy := randf_range(380.0, ground_y - 320.0)
			_add_field(FieldScript.Kind.VORTEX, Vector2(view.x + FieldScript.VORTEX_PULL_R, vy))
			# Girdabın kenarından geçen yaya kor tozu: güvenli yolu gösterir
			var side := -1.0 if vy > view.y * 0.5 else 1.0
			embers.add_line(Vector2(view.x + FieldScript.VORTEX_PULL_R - 120.0, vy + side * (FieldScript.VORTEX_PULL_R - 30.0)), 6, 48.0, 0, 0.0, false)
			return lerpf(2.4, 1.9, d)
		"geyser", "pendulum", "mill", "fog", "avalanche", "doors", "bat", "vines", "tumble", "mirror", "gas", "crystal", "saw", "magma":
			return _spawn_obstacle(seg_kind, spd, d)
	return 99.0


## 1.88 yeni engeller. Her biri tek başına gelir (ekran sade), güvenli yolu görünür ve
## güvenli yolda bazen bir odun bekler (doğru yolu öğretir). Sonraki üretime kalan süreyi döndürür.
func _spawn_obstacle(k: String, spd: float, d: float) -> float:
	var ob: Node2D = ObstacleScript.new()
	var play_h := ground_y - 170.0
	match k:
		"geyser":
			# Su sütunu alt %55-%72'yi kaplar; üstte en az ~250 px kuru yol kalır
			var top := ground_y - play_h * randf_range(0.55, lerpf(0.66, 0.72, d))
			var x := view.x + 120.0
			# İlk fışkırma: sütun alevin hizasına gelirken (biraz önce ya da sonra)
			var reach := (x - fire_home_x) / spd
			ob.setup_geyser(x, ground_y, top, reach - ObstacleScript.GEYSER_RISE - 0.3 + randf_range(-0.25, 0.2))
			if randf() < 0.5:
				_add_wood(x + 40.0, clampf(top - 120.0, 250.0, ground_y - 300.0), _pick_fuel(x + 200.0))
			hazard_layer.add_child(ob)
			obstacles.append(ob)
			return (ObstacleScript.GEYSER_W + lerpf(560.0, 470.0, d)) / spd
		"pendulum":
			# Asma noktası tavanda; en alçak nokta ekranın ortası ile alt üçte biri arasında
			var anchor := 150.0
			var low := ground_y - play_h * randf_range(0.3, 0.4)
			var L := low - ObstacleScript.BALL_R - anchor
			var reach := L * sin(ObstacleScript.SWING_A) + ObstacleScript.BALL_R
			var x := view.x + reach + 20.0
			ob.setup_pendulum(x, anchor, L, lerpf(2.0, 2.4, d), randf() * TAU, biome_rules.is_stone_world())
			if randf() < 0.5:
				_add_wood(x, minf(ground_y - 150.0, low + 110.0), _pick_fuel(x + 200.0))
			hazard_layer.add_child(ob)
			obstacles.append(ob)
			return (reach * 2.0 + lerpf(460.0, 380.0, d)) / spd
		"mill":
			# 1.93: kısa ekranda (ground_y < 1046) kanat küçülür; yoksa clamp alt sınırı üst sınırı aşıyordu
			var blade := minf(lerpf(200.0, 240.0, d), maxf(140.0, (ground_y - 120.0 - 170.0 - 250.0 - ObstacleScript.BLADE_HW) * 0.5))
			# Göbek alçakta: kanatların üstünde en az ~250 px açık yol kalır
			var hub_hi := ground_y - blade - 120.0
			var hub_lo := minf(170.0 + 250.0 + blade + ObstacleScript.BLADE_HW, hub_hi)
			var hub_y := clampf(ground_y - blade - randf_range(150.0, 260.0), hub_lo, hub_hi)
			var x := view.x + blade + 40.0
			ob.setup_mill(x, hub_y, ground_y, blade, lerpf(0.9, 1.25, d) * (1.0 if randf() < 0.5 else -1.0))
			if randf() < 0.5:
				_add_wood(x, maxf(250.0, hub_y - blade - 110.0), _pick_fuel(x + 200.0))
			hazard_layer.add_child(ob)
			obstacles.append(ob)
			sfx.play("creak", -8.0, 0.1)
			return (blade * 2.0 + lerpf(560.0, 460.0, d)) / spd
		"fog":
			# Sis ekranın üst ya da alt ~%55'ini kaplar; açık şerit en az ~330 px, sıra değişir
			seg_flip = not seg_flip
			var cover := play_h * lerpf(0.5, 0.58, d)
			var top := 150.0 if seg_flip else ground_y - cover
			var bot := 150.0 + cover if seg_flip else ground_y + 40.0
			var x := view.x + ObstacleScript.FOG_W * 0.5 + 40.0
			ob.setup_fog(x, top, bot, ground_y, 170.0)
			ob.view_w = view.x
			if randf() < 0.6:
				var cy := (bot + ground_y) * 0.5 if seg_flip else (170.0 + top) * 0.5
				_add_wood(x + 60.0, clampf(cy, 250.0, ground_y - 200.0), _pick_fuel(x + 260.0))
			hazard_layer.add_child(ob)
			obstacles.append(ob)
			return (ObstacleScript.FOG_W + lerpf(420.0, 340.0, d)) / spd
		"avalanche":
			# Sığınak şeridi ~250 px; alevin yakınında (uyarıda yetişilebilsin)
			var band := lerpf(270.0, 240.0, d)
			var cy := clampf(fire.position.y + randf_range(-260.0, 260.0), 170.0 + band * 0.5 + 40.0, ground_y - band * 0.5 - 60.0)
			ob.setup_avalanche(view.x, cy - band * 0.5, cy + band * 0.5, ground_y, 170.0)
			hazard_layer.add_child(ob)
			obstacles.append(ob)
			sfx.play("rumble", -2.0, 0.05)
			shake = maxf(shake, 0.25)
			return ObstacleScript.AV_WARN + (view.x + ObstacleScript.AV_THICK + 200.0) / ObstacleScript.AV_SPEED + lerpf(1.6, 1.1, d)
		"doors":
			var gap := lerpf(270.0, 240.0, d) * _assist_gap()
			var sep := gap + 70.0
			seg_gap_y = clampf(seg_gap_y + randf_range(-80.0, 80.0), 170.0 + sep * 0.5 + gap * 0.5 + 30.0, ground_y - sep * 0.5 - gap * 0.5 - 30.0)
			var x := view.x + 80.0
			ob.setup_doors(x, seg_gap_y, gap, ground_y, 170.0, randf() * 4.0)
			hazard_layer.add_child(ob)
			obstacles.append(ob)
			sfx.play("rumble", -12.0, 0.1)
			return (ObstacleScript.DOOR_W + lerpf(560.0, 480.0, d)) / spd
		"bat":
			ob.setup_bat(view.x, randf_range(260.0, ground_y - 260.0), ground_y, 170.0)
			hazard_layer.add_child(ob)
			obstacles.append(ob)
			sfx.play("swish", -4.0, 0.0)
			sfx.play_pitch("crack", -10.0, 1.8)
			return lerpf(4.6, 4.0, d)
		_:
			if NEW_OBS.has(k):
				return _spawn_signature(ob, k, spd, d, play_h)
	ob.free()
	return 99.0


## 2.02 dünya imzaları: tek tek gelir, güvenli yol her zaman açık. Sonraki üretime kalan süre.
func _spawn_signature(ob: Node2D, k: String, spd: float, d: float, play_h: float) -> float:
	var top := 170.0
	var next := 2.0
	match k:
		"vines":
			# Orman (1. dünya): geniş boşluk, perde ile çalı arası; boşluk alevin hizası çevresinde
			var gap := lerpf(440.0, 380.0, d) * _assist_gap()
			seg_gap_y = clampf(seg_gap_y + randf_range(-120.0, 120.0), top + 90.0 + gap * 0.5, ground_y - 110.0 - gap * 0.5)
			var x := view.x + 80.0
			ob.setup_vines(x, seg_gap_y - gap * 0.5, seg_gap_y + gap * 0.5, ground_y, top)
			if randf() < 0.5:
				_add_wood(x + 220.0, seg_gap_y, _pick_fuel(x + 300.0))
			sfx.play("swish", -10.0, 0.15)
			next = (ObstacleScript.VINE_W + lerpf(560.0, 460.0, d)) / spd
		"tumble":
			# Seken yay: tepe noktası oynanan alanın orta bandında
			var apex := randf_range(top + 220.0, ground_y - 330.0)
			ob.setup_tumble(view.x + 40.0, ground_y, apex, top)
			sfx.play("creak", -12.0, 0.2)
			next = lerpf(2.5, 2.0, d)
		"mirror":
			var hh := ObstacleScript.MIRROR_H * 0.5
			var cy := clampf(fire.position.y + randf_range(-70.0, 70.0), top + hh + 70.0, ground_y - hh - 90.0)
			ob.setup_mirror(view.x, cy, ground_y, top)
			sfx.play_pitch("chime", -8.0, 1.6)
			next = ObstacleScript.MIRROR_WARN + ObstacleScript.MIRROR_ON + lerpf(1.7, 1.25, d)
		"gas":
			# Üst ve alt bant sırayla: kabarcıklar üst üste binmez
			seg_flip = not seg_flip
			var mid := (top + ground_y) * 0.5
			var y := randf_range(top + 200.0, mid - 60.0) if seg_flip else randf_range(mid + 60.0, ground_y - 200.0)
			ob.setup_gas(view.x + 60.0, y, ground_y, top)
			sfx.play("glug", -10.0, 0.15)
			next = lerpf(1.9, 1.5, d)
		"crystal":
			seg_flip = not seg_flip
			var y := randf_range(top + 110.0, top + 200.0) if seg_flip else randf_range(ground_y - 220.0, ground_y - 130.0)
			var x := view.x + ObstacleScript.CRY_R * 0.5 + 40.0
			var reach := (x - fire_home_x) / spd
			ob.setup_crystal(x, y, reach - 0.2 + randf_range(-0.35, 0.3), ground_y, top)
			sfx.play_pitch("chime", -12.0, 0.7)
			next = (ObstacleScript.CRY_R * 2.0 + lerpf(440.0, 360.0, d)) / spd
		"saw":
			# Ray oynanan alanın yarısından biraz fazlası: üst ya da alt uçta hep geniş bir boş şerit kalır
			seg_flip = not seg_flip
			var span := play_h * lerpf(0.42, 0.5, d)
			var a := top + randf_range(40.0, 110.0) if seg_flip else ground_y - 90.0 - span - randf_range(0.0, 60.0)
			var x := view.x + ObstacleScript.SAW_R + 60.0
			ob.setup_saw(x, a, a + span, TAU / lerpf(3.4, 2.8, d), randf() * TAU, ground_y, top)
			sfx.play("creak", -9.0, 0.1)
			next = (ObstacleScript.SAW_R * 2.0 + lerpf(560.0, 460.0, d)) / spd
		"magma":
			var apex := ground_y - play_h * randf_range(0.42, 0.66)
			var x := view.x + 100.0
			var reach := (x - fire_home_x) / spd
			var vy0 := sqrt(2.0 * ObstacleScript.MAG_G * (ground_y - apex))
			# Top alevin hizasına geldiğinde yayın tepesine yakın olsun
			ob.setup_magma(x, ground_y, apex, reach - vy0 / ObstacleScript.MAG_G + randf_range(-0.3, 0.3), top)
			next = lerpf(660.0, 540.0, d) / spd
	hazard_layer.add_child(ob)
	obstacles.append(ob)
	return next


## Dünya imzalarının sesi ve küçük tepkileri (evre değişince bir kez)
func _new_obs_tick(ob: Node2D, fp: Vector2) -> void:
	if ob.kind == ObstacleScript.Kind.GAS:
		ob.target = fp
	var ph: int = ob.new_phase()
	var last: int = ob.get_meta("ph", 0)
	if ph == last:
		return
	ob.set_meta("ph", ph)
	if not ob.screen_space() and ob.position.x > view.x + 60.0:
		return
	match ob.kind:
		ObstacleScript.Kind.TUMBLE:
			sfx.play("swish", -12.0, 0.2)
		ObstacleScript.Kind.MIRROR:
			if ph == 1:
				sfx.play("flare", -4.0, 0.05)
				sfx.play("hiss", -10.0)
				shake = maxf(shake, 0.15)
		ObstacleScript.Kind.GAS:
			if ph == 1:
				sfx.play("glug", -6.0, 0.1)
				sfx.play("hiss", -14.0)
			elif ph == 2:
				sfx.play("rumble", -6.0, 0.1)
				sfx.play("flare", -6.0, 0.1)
				if ob.position.distance_to(fp) < 400.0:
					shake = maxf(shake, 0.2)
		ObstacleScript.Kind.CRYSTAL:
			if ph == 1:
				sfx.play("cold", -14.0, 0.1)
			elif ph == 2:
				sfx.play_pitch("crack", -10.0, 1.5)
		ObstacleScript.Kind.SAW:
			sfx.play("swish", -8.0, 0.1)
		ObstacleScript.Kind.MAGMA:
			if ph == 1:
				sfx.play("rumble", -10.0, 0.1)
			elif ph == 2:
				sfx.play_pitch("gush", -6.0, 0.7)
				sfx.play("flare", -10.0, 0.1)


## Ot yumağını yakaladı: tutuşur, yakıt gibi ısıtır ve temiz geçiş sayılır
func _tumble_catch(ob: Node2D, fp: Vector2) -> void:
	ob.used = true
	ob.passed = true
	ob.hide()
	temp = minf(temp_max, temp + TUMBLE_HEAT)
	seg_seen += 1
	seg_good += 1
	level_pseen += 1
	_obj_clean_pass()
	seg_chain += 1
	bonus += GATE_SCORE * mini(seg_chain, 5) * combo_mult()
	fire.swell(0.4)
	fire.pulse_ring(Color(1.0, 0.75, 0.35))
	_burst(ob.position, Color(1.0, 0.65, 0.25, 0.95), 14 if low_fx else 26, 280.0)
	_popup(ob.position + Vector2(-70, -90), tr("Tutuştu! +ısı"), Color(1.0, 0.82, 0.4))
	sfx.play("wood", -2.0, 0.08)
	sfx.play("flare", -8.0, 0.1)
	_add_thrill(Vector2.ZERO)


## Dünya imzasına çarpma: ısı kaybı ve alevi güvenli yöne iten tepki
func _new_obs_hit(ob: Node2D, fp: Vector2) -> void:
	match ob.kind:
		ObstacleScript.Kind.VINES:
			# Orman: hafif ceza, itme yok; sarmaşık tutuşur
			temp -= VINE_HIT * _cold_mult()
			_hurt("vines")
			shake = 0.2
			_popup(fp, "-%d°" % int(VINE_HIT), Color(0.75, 1.0, 0.55))
			_burst(fp, Color(1.0, 0.55, 0.2, 0.9), 16, 200.0)
			sfx.play("flint", -4.0, 0.08)
		ObstacleScript.Kind.MIRROR:
			temp -= MIRROR_HIT * _cold_mult()
			_hurt("mirror")
			vel.y = signf(fp.y - ob.gap_y + 0.01) * 460.0
			juice.flash(Color(1.0, 0.95, 0.8), 0.35, 0.25)
			_popup(fp, "-%d°" % int(MIRROR_HIT), Color(1.0, 0.92, 0.6))
			_burst(fp, Color(1.0, 0.95, 0.75, 0.95), 22, 260.0)
			sfx.play("hiss", -2.0)
		ObstacleScript.Kind.GAS:
			temp -= GAS_HIT * _cold_mult()
			_hurt("gas")
			if ob.armed_t < ObstacleScript.GAS_FUSE:
				ob.armed_t = ObstacleScript.GAS_FUSE   # doğrudan değince hemen patlar
			vel = ((fp - ob.position).normalized() * 480.0).limit_length(600.0)
			_popup(fp, "-%d°" % int(GAS_HIT), Color(0.75, 1.0, 0.45))
			_burst(fp, Color(0.55, 0.75, 0.3, 0.9), 24, 260.0)
			sfx.play("rumble", -2.0, 0.05)
		ObstacleScript.Kind.CRYSTAL:
			var dmg := CRYSTAL_HIT * _cold_mult() * _ice_mult()
			temp -= dmg
			_hurt("crystal")
			vel = ((fp - ob.position).normalized() * 420.0).limit_length(560.0)
			fire.chill()
			juice.flash(Color(0.75, 0.9, 1.0), 0.3, 0.25)
			_popup(fp, "-%d°" % int(dmg), Color(0.75, 0.9, 1.0))
			_burst(fp, Color(0.85, 0.95, 1.0, 0.95), 24, 260.0)
			sfx.play("cold", 0.0)
		ObstacleScript.Kind.SAW:
			temp -= SAW_HIT * _cold_mult()
			_hurt("saw")
			vel = Vector2(-160.0, signf(fp.y - ob.saw_pos().y + 0.01) * 460.0)
			_popup(fp, "-%d°" % int(SAW_HIT), Color(1.0, 0.75, 0.6))
			_burst(fp, Color(1.0, 0.85, 0.5, 0.95), 24, 300.0)
			sfx.play("crack", -3.0, 0.05)
		ObstacleScript.Kind.MAGMA:
			temp -= MAGMA_HIT * _cold_mult()
			_hurt("magma")
			vel = ((fp - ob.magma_pos()).normalized() * 440.0).limit_length(560.0)
			_popup(fp, "-%d°" % int(MAGMA_HIT), Color(1.0, 0.6, 0.35))
			_burst(fp, Color(0.35, 0.2, 0.15, 0.95), 24, 260.0)
			sfx.play("hiss", -2.0)


## Yeni engellerle etkileşim: değince ısı kaybı, geçince bölüm derecesi
func _update_obstacles() -> void:
	var fp := fire.position
	var dt := minf(get_process_delta_time(), 1.0 / 30.0)
	for ob in obstacles:
		# 1.93 dünya engelleri: yarasa alevi izler, sis yavaşça ısı eritir
		if ob.kind == ObstacleScript.Kind.BAT:
			ob.target = fp
		elif ob.kind >= ObstacleScript.Kind.VINES:
			_new_obs_tick(ob, fp)
		elif ob.kind == ObstacleScript.Kind.AVALANCHE and ob._t >= ObstacleScript.AV_WARN and not ob.get_meta("roar", false):
			ob.set_meta("roar", true)
			sfx.play("rumble", 0.0, 0.05)
			shake = maxf(shake, 0.5)
		elif ob.kind == ObstacleScript.Kind.DOORS and ob.position.x < view.x + 40.0:
			var nx: int = ob.door_next()
			if nx != int(ob.get_meta("nx", nx)):
				sfx.play("rumble", -10.0, 0.15)
			ob.set_meta("nx", nx)
		elif ob.kind == ObstacleScript.Kind.FOG:
			var depth: float = 0.0 if (dash_t > 0.0 or boost_t > 0.0 or blaze_on) else ob.fog_depth(fp)
			if (boost_t > 0.0 or blaze_on) and not ob.get_meta("smashed", false) and ob.fog_depth(fp) > 0.0:
				ob.set_meta("smashed", true)
				_smash_fx(fp, Color(0.7, 1.0, 0.45, 0.9))
			ob.inside_k = lerpf(ob.inside_k, depth, minf(1.0, dt * 6.0))
			if depth > 0.0 and state == State.PLAYING:
				var loss := FOG_DRAIN * depth * _cold_mult() * dt
				temp -= loss
				last_hit = "fog"
				last_hit_t = 0.0
				var lost: float = float(ob.get_meta("lost", 0.0)) + loss
				ob.set_meta("lost", lost)
				if lost >= FOG_HURT and not ob.get_meta("hurt", false):
					ob.set_meta("hurt", true)
					ob.used = true
					seg_chain = 0
					_hurt("fog")
					_popup(fp, "-%d°" % int(lost), Color(0.7, 1.0, 0.4))
	for ob in obstacles:
		# Ses: fıskiye kabarırken uğultu, fışkırınca su sesi; gülle dipten geçerken vınlama
		if ob.kind == ObstacleScript.Kind.GEYSER and ob.position.x < view.x + 40.0:
			var st: int = ob.geyser_state()[0]
			var last: int = ob.get_meta("st", 0)
			if st != last:
				ob.set_meta("st", st)
				if st == 1:
					sfx.play("rumble", -6.0, 0.1)
				elif st == 2:
					sfx.play("gush", -3.0, 0.08)
		elif ob.kind == ObstacleScript.Kind.PENDULUM and absf(ob.position.x - fp.x) < 520.0:
			var side := signf(ob.swing_angle())
			if side != float(ob.get_meta("side", side)):
				sfx.play("swish", -9.0, 0.1)
			ob.set_meta("side", side)
		if ob.kind == ObstacleScript.Kind.MILL and not ob.used and fp.distance_to(ob.position) < ob.length:
			ob.near = true
		if ob.kind == ObstacleScript.Kind.TUMBLE:
			# Ot yumağı tehlike değil, yakıttır: değince tutuşur
			if not ob.used and not ob.passed and state == State.PLAYING and ob.hits(fp):
				_tumble_catch(ob, fp)
			elif not ob.passed and ob.behind(fp.x):
				ob.passed = true
			continue
		if KINDLING and not ob.passed and ob.kind != ObstacleScript.Kind.FOG:
			_skim_obstacle(ob)
		if not ob.passed and ob.behind(fp.x):
			ob.passed = true
			if KINDLING and not ob.get_meta("hurt", false) and not ob.used:
				_skim_pass(ob)
			seg_seen += 1
			level_pseen += 1
			# Koruma ya da kalkanla savuşturulan engel de temiz geçiş sayılır
			if not ob.get_meta("hurt", false):
				seg_good += 1
				_obj_clean_pass()
				seg_chain += 1
				if boost_t > 0.0 and not ob.get_meta("smashed", false):
					_combo_up()
				bonus += GATE_SCORE * mini(seg_chain, 5) * combo_mult()
				if ob.near and not ob.used and not KINDLING:
					# Dönen kanatların arasından süzüldü: kıl payı
					bonus += GATE_SCORE * 2 * combo_mult()
					temp = minf(temp + 4.0, temp_max)
					stats["near"] = int(stats["near"]) + 1
					_add_thrill(fp)
			continue
		if ob.passed or ob.kind == ObstacleScript.Kind.FOG or not ob.hits(fp):
			continue
		# Dünya engelleri tek darbe verir (itiş alevi güvenli yere taşırken tekrar vurmaz)
		if ob.kind >= ObstacleScript.Kind.AVALANCHE and ob.get_meta("hurt", false):
			continue
		if ob.kind == ObstacleScript.Kind.VINES and (dash_t > 0.0 or boost_t > 0.0 or blaze_on):
			# Atılımla sarmaşığı yakarak geçersin: ısı kazanırsın
			ob.used = true
			ob.set_meta("smashed", true)
			temp = minf(temp_max, temp + VINE_BURN_HEAT)
			_burst(fp, Color(1.0, 0.6, 0.2, 0.95), 20, 240.0)
			_popup(fp + Vector2(-60, -90), tr("Yaktın! +ısı"), Color(1.0, 0.8, 0.4))
			sfx.play("flint", -4.0, 0.08)
			continue
		if dash_t > 0.0:
			continue
		if (boost_t > 0.0 or blaze_on) and ob.kind == ObstacleScript.Kind.BAT:
			# Yarasa yumuşak engeldir: atılım içinden geçer
			if not ob.get_meta("smashed", false):
				ob.set_meta("smashed", true)
				_smash_fx(fp, Color(0.6, 0.5, 0.7, 0.95))
			continue
		ob.used = true
		seg_chain = 0
		if _shield_blocks(fp):
			continue
		ob.set_meta("hurt", true)
		ob.flash_hit()
		world_hit = true
		shake = 0.45
		hud.flash = 1.0
		_hitstop(0.07)
		match ob.kind:
			ObstacleScript.Kind.GEYSER:
				temp -= GEYSER_HIT * _cold_mult()
				_hurt("geyser")
				_geyser_launch(fp)
			ObstacleScript.Kind.PENDULUM:
				var pend_dmg := PENDULUM_HIT * _cold_mult() * (1.0 if ob.stone else _ice_mult())
				temp -= pend_dmg
				_hurt("pendulum")
				# Gülle alevi kendi gidiş yönüne savurur
				vel = (ob.ball_vel() * 0.5 + (fp - ob.ball_pos()).normalized() * 380.0).limit_length(700.0)
				if ob.stone:
					_burst(fp, Color(0.45, 0.35, 0.3, 0.95), 26, 260.0)
					sfx.play("hiss", 0.0)
				else:
					fire.chill()
					juice.flash(Color(0.75, 0.9, 1.0), 0.3, 0.25)
					_burst(fp, Color(0.85, 0.95, 1.0, 0.95), 26, 260.0)
					sfx.play("cold", 0.0)
				_popup(fp, "-%d°" % int(pend_dmg), Color(0.75, 0.9, 1.0) if not ob.stone else Color(0.95, 0.75, 0.6))
			ObstacleScript.Kind.MILL:
				temp -= MILL_HIT * _cold_mult()
				_hurt("mill")
				# Kanat alevi göbekten dışarı ve yukarı iter (kanatların üstündeki güvenli yola)
				var out := (fp - ob.position).normalized()
				vel = Vector2(out.x * 260.0, minf(-420.0, out.y * 420.0))
				_popup(fp, "-%d°" % int(MILL_HIT), Color(1.0, 0.75, 0.55))
				_burst(fp, Color(0.75, 0.65, 0.5, 0.9), 22, 240.0)
				sfx.play("creak", -2.0, 0.05)
			ObstacleScript.Kind.AVALANCHE:
				var av_dmg := AV_HIT * _cold_mult() * _ice_mult()
				temp -= av_dmg
				_hurt("avalanche")
				# Kar alevi sığınak şeridine doğru iter
				vel = Vector2(-120.0, signf((ob.band_top + ob.band_bot) * 0.5 - fp.y) * 520.0)
				fire.chill()
				juice.flash(Color(0.9, 0.95, 1.0), 0.35, 0.3)
				_popup(fp, "-%d°" % int(av_dmg), Color(0.85, 0.95, 1.0))
				_burst(fp, Color(0.95, 0.98, 1.0, 0.95), 30, 280.0)
				sfx.play("cold", 0.0)
			ObstacleScript.Kind.DOORS:
				temp -= DOOR_HIT * _cold_mult()
				_hurt("doors")
				# Taş alevi açık açıklığa doğru iter
				vel = Vector2(-200.0, signf(ob.door_center(ob.door_next()) - fp.y) * 460.0)
				_popup(fp, "-%d°" % int(DOOR_HIT), Color(1.0, 0.6, 0.45))
				_burst(fp, Color(1.0, 0.5, 0.3, 0.9), 24, 260.0)
				sfx.play("crack", -3.0, 0.05)
			ObstacleScript.Kind.BAT:
				temp -= BAT_HIT * _cold_mult()
				_hurt("bat")
				ob.gave_up = true
				vel.y = 380.0 if ob.position.y < fp.y else -380.0
				_popup(fp, "-%d°" % int(BAT_HIT), Color(0.85, 0.7, 0.7))
				_burst(fp, Color(0.4, 0.36, 0.36, 0.9), 22, 240.0)
				sfx.play("hiss", -2.0)
			_:
				_new_obs_hit(ob, fp)
		_vibrate(60)


## Fıskiye fırlatması: su sütunu alevi güçlü biçimde yukarı atar.
## Tepe noktası tavanın GEYSER_CEIL_PAD altında kalır (v² = 2·g·yol); kısa kontrol kilidi, buhar ve vınlama.
func _geyser_launch(fp: Vector2) -> void:
	var room := maxf(0.0, fp.y - (170.0 + GEYSER_CEIL_PAD))
	var v := clampf(sqrt(2.0 * GRAVITY * room), 260.0, GEYSER_LAUNCH)
	vel.y = -v
	vel.x = minf(vel.x, 40.0)
	geyser_rise = v
	geyser_lock_t = GEYSER_LOCK
	fire.chill()
	fire.kick(0.35)
	shake = 0.3
	juice.flash(Color(0.55, 0.78, 1.0), 0.25, 0.2)
	_popup(fp, "-%d°" % int(GEYSER_HIT), Color(0.65, 0.85, 1.0))
	# Buhar patlaması: alevin altından yukarı fışkıran bulut ve damlalar
	_burst(fp + Vector2(0, 26), Color(0.92, 0.96, 1.0, 0.85), 34, 320.0)
	_burst(fp + Vector2(0, 40), Color(0.55, 0.8, 1.0, 0.9), 18, 420.0)
	sfx.play("gush", -2.0, 0.08)
	sfx.play("swish", -3.0, 0.05)
	sfx.play("hiss", -6.0)


## Test oyuncusu için: önündeki yeni engelin güvenli yüksekliği
func _obstacle_target_y() -> float:
	var best := INF
	var y := -1.0
	for ob in obstacles:
		if ob.passed or ob.used:
			continue
		# Engelin sol (ilk tehlikeli) kenarına uzaklık: uzun gülle ve kanatlarda erken hazırlan
		var dx: float = ob.left_edge() - fire.position.x
		if dx > 560.0 or dx >= best:
			continue
		best = dx
		y = ob.safe_y(170.0)
		# Taş kapı: geçiş anında açık olacak açıklığa önceden yerleş
		if ob.kind == ObstacleScript.Kind.DOORS:
			var spd := maxf(speed, 1.0)
			y = ob.door_center(ob.door_best(maxf(0.0, dx) / spd, (ObstacleScript.DOOR_W + 60.0) / spd))
		elif ob.kind >= ObstacleScript.Kind.VINES:
			y = ob.bot_y(fire.position, maxf(speed, 1.0))
	return y


func _add_field(kind: int, pos: Vector2) -> void:
	var f: Node2D = FieldScript.new()
	f.kind = kind
	f.position = pos
	hazard_layer.add_child(f)
	fields.append(f)


func _clear_fields() -> void:
	for f in fields:
		f.queue_free()
	fields.clear()
	for ob in obstacles:
		ob.queue_free()
	obstacles.clear()
	# Şerit engelleri: devam edince alevin önü temizlenir
	for o in lane_objs:
		o.queue_free()
	lane_objs.clear()
	lane_dist = 360.0


## Kor çiçeği ve kül girdabı etkileşimi (gerçek çarpışma + ödül/ceza)
func _update_fields(delta: float) -> void:
	var fp := fire.position
	for f in fields:
		if f.kind == FieldScript.Kind.BLOOM:
			if f.used or fp.distance_to(f.position) > FieldScript.BLOOM_R:
				continue
			f.pop()
			temp = minf(temp_max, temp + BLOOM_HEAT)
			bonus += 20
			vel.y = minf(vel.y, -BLOOM_LAUNCH)
			stats["blooms"] = int(stats.get("blooms", 0)) + 1
			fire.kick(-4.0)
			_burst(f.position, Color(1.0, 0.7, 0.3), 20, 280.0)
			_popup(fp + Vector2(-40, -120), "+%d°" % int(BLOOM_HEAT), Color(1.0, 0.8, 0.4))
			sfx.play("pickup", -2.0)
			combo = combo + 1 if combo_timer > 0.0 else 1
			combo_timer = 2.4 + (0.4 if skin == 4 else 0.0) + RunCards.mult(cards, "combo")
			best_combo = maxi(best_combo, combo)
			seg_combo = maxi(seg_combo, combo)
			if combo >= 2:
				sfx.play_combo(combo)
		else:
			if dash_t > 0.0 or gate_iframe > 0.0:
				continue
			vel += f.pull_at(fp) * delta
			if f.hit_cd <= 0.0 and fp.distance_to(f.position) < FieldScript.VORTEX_CORE_R + 18.0:
				f.hit_cd = 0.8
				# Merkezden dışarı it
				var out := (fp - f.position).normalized()
				if out == Vector2.ZERO:
					out = Vector2.UP
				vel = out * 520.0
				# 2.13: kalkan girdapta da korur
				if _shield_blocks(fp):
					continue
				temp -= VORTEX_HIT
				_hurt("vortex")
				world_hit = true
				shake = 0.3
				hud.flash = 1.0
				_popup(fp, "-%d°" % int(VORTEX_HIT), Color(0.8, 0.7, 1.0))
				_burst(fp, Color(0.5, 0.45, 0.55, 0.9), 16, 220.0)
				sfx.play("hiss", -4.0)


## Test oyuncusu için: önündeki çiçeğe in, girdabın kenarından geç
# ---------------------------------------------------------------- 1.88 yeni yakıtlar

## Bu dünyada açılmış yeni yakıtlardan biri gelir mi? (-1: hayır). Toplam şans 2. dünyada %5,
## 3. dünyada %8,5, 4. dünyadan sonra %12 (serbest odun akışında). Hiç görülmemiş olan ilk kez 3 kat sık gelir.
## Patron, şerit koşusu ve kalabalık ekranda hiç gelmez.
func _roll_new_fuel() -> int:
	if boss_t > 0.0 or lane_mode or _screen_busy(true) > 1:
		return -1
	var roll := randf()
	var acc := 0.0
	for k: int in NEW_FUEL_WORLD.keys():
		if not new_fuel_open(k):
			continue
		var seen := bool(progress.settings.get(NEW_FUEL_HINT[k][0], false))
		acc += float(NEW_FUEL_CHANCE[k]) * (1.0 if seen else NEW_FUEL_INTRO)
		if roll < acc:
			return k
	return -1


## Yeni yakıt bu dünyada açık mı (macera: bölümün dünyası, serbest uçuş: biyom = her 300 m)
func new_fuel_open(kind: int) -> bool:
	return cur_world >= int(NEW_FUEL_WORLD.get(kind, 99))


## İlk görüşte tek seferlik tanıtım (ayarlara kaydedilir, bir daha çıkmaz)
func _new_fuel_hint(kind: int) -> void:
	var h: Array = NEW_FUEL_HINT[kind]
	if bool(progress.settings.get(h[0], false)):
		return
	progress.settings[h[0]] = true
	if not autoplay:
		progress.save()
	_show_banner(tr(h[1]))


## Saman dizisi: hafif yay çizen 5 demet; hepsi sırayla alınırsa bonus (Alto tarzı "ritim çizgisi")
func _spawn_straw_chain(x: float, y: float) -> void:
	straw_seq += 1
	var y0 := clampf(y, 320.0, ground_y - 200.0)
	var amp := randf_range(70.0, 110.0) * (1.0 if y0 > view.y * 0.5 else -1.0)
	var gap := 66.0
	_straw_building = true
	for i in STRAW_N:
		var t := float(i) / float(STRAW_N - 1)
		_add_wood(x + i * gap, clampf(y0 - sin(t * PI) * amp, 220.0, ground_y - 90.0), WoodScript.Fuel.STRAW)
		var w: WoodScript = woods[woods.size() - 1]
		w.set_meta("chain", straw_seq)
		w.set_meta("chain_i", i)
	_straw_building = false
	spawn_timer += STRAW_N * gap / maxf(speed, 1.0)


## Çakmaktaşı ilk vuruş: çatlar, kıvılcım saçar ve ileri sıçrar; ikinci vuruşta büyük ısı
func _flint_crack(w: WoodScript) -> void:
	w.crack()
	temp = minf(temp_max, temp + FLINT_SPARK_HEAT)
	_burst(w.position, Color(1.0, 0.85, 0.45, 1.0), 22, 340.0)
	_popup(w.position + Vector2(-80, -80), tr("Çatladı! Bir daha vur"), Color(1.0, 0.8, 0.4))
	sfx.play("flint", -3.0, 0.1)
	fire.kick(-2.0)
	shake = maxf(shake, 0.25)
	_vibrate(30)


## Yeni yakıtın kendine özgü etkisi (_collide ısıyı ve puanı zaten verdi)
func _new_fuel_pickup(w: WoodScript) -> void:
	match w.fuel:
		WoodScript.Fuel.OIL:
			oil_t = OIL_BOOST_T
			fire.pulse_ring(Color(1.0, 0.8, 0.25))
			sfx.play("glug", -3.0, 0.05)
			_popup(w.position + Vector2(-90, -120), tr("Yağ! Yakıtlar +%50"), Color(1.0, 0.85, 0.3))
		WoodScript.Fuel.STRAW:
			var id := int(w.get_meta("chain", -1))
			var i := int(w.get_meta("chain_i", 0))
			if id != straw_id:
				straw_id = id
				straw_got = 0
				straw_set.clear()
			if straw_got >= 0:
				straw_set[i] = true
				straw_got = straw_set.size()
			if straw_got == STRAW_N:
				straw_got = -1
				temp = minf(temp_max, temp + STRAW_BONUS_HEAT)
				bonus += STRAW_BONUS_SCORE
				fire.pulse_ring(Color(1.0, 0.9, 0.5))
				fire.swell(1.0)
				_burst(w.position, Color(1.0, 0.9, 0.5, 1.0), 34, 320.0)
				_popup(w.position + Vector2(-110, -150), tr("Saman dizisi! +%d°") % int(STRAW_BONUS_HEAT), Color(1.0, 0.92, 0.55))
				sfx.play("record", -6.0, 0.0)
				_vibrate(40)
			elif straw_got > 1:
				_popup(w.position + Vector2(-40, -110), "%d/%d" % [straw_got, STRAW_N], Color(1.0, 0.9, 0.6))
		WoodScript.Fuel.FLINT:
			sfx.play("flint", 0.0, 0.05)
			_burst(w.position, Color(1.0, 0.6, 0.2, 1.0), 30, 380.0)


## Yağ etkisi süresi ve alevin parlaklığı (alev selinin rengine dokunmaz)
func _update_new_fuels(delta: float) -> void:
	if oil_t <= 0.0:
		return
	oil_t = maxf(0.0, oil_t - delta)
	if fever_t <= 0.0:
		var k := clampf(oil_t / 0.6, 0.0, 1.0)
		fire.modulate = Color(1.0 + 0.3 * k, 1.0 + 0.18 * k, 1.0 - 0.05 * k)


func _field_target_y() -> float:
	for f in fields:
		var dx: float = f.position.x - fire.position.x
		if dx < -40.0 or dx > 420.0:
			continue
		if f.kind == FieldScript.Kind.BLOOM:
			if not f.used:
				return f.position.y - 10.0
		else:
			var up: bool = f.position.y > view.y * 0.5
			return f.position.y + (-1.0 if up else 1.0) * (FieldScript.VORTEX_PULL_R - 20.0)
	return -1.0


## Heyecan serisi: art arda iyi hamleler hızı ve ödülü büyütür; hasar alınca söner.
## near_pos verilirse kayaya kıl payı geçiş yazısı orada çıkar.
func _add_thrill(near_pos: Vector2) -> void:
	thrill = mini(thrill + 1, 5)
	thrill_t = THRILL_KEEP
	if near_pos != Vector2.ZERO:
		_popup(near_pos + Vector2(-70, -100), tr("Kıl payı!"), Color(0.85, 0.95, 1.0))
		sfx.play("flare", -5.0, 0.0)
		fire.swell(0.5)
	if thrill >= 3:
		_bump(thrill_label, 1.3)
		if thrill == 5:
			juice.flash(Color(1.0, 0.7, 0.3), 0.18, 0.25)
			_vibrate(20)


# ---------------------------------------------------------------- şerit koşusu

## Bölüm başı: 3 şeridi zemine göre yerleştir, alevi orta şeride koy
func _lane_begin() -> void:
	lane_mode = true
	lane_y = [ground_y - 640.0, ground_y - 410.0, ground_y - 180.0]
	lane = 1
	lane_prev = 1
	lane_free = 1
	lane_switch_t = 9.0
	lane_rows = 0
	lane_dist = 420.0
	for o in lane_objs:
		o.queue_free()
	lane_objs.clear()
	fire.position = Vector2(fire_home_x, lane_y[1])
	vel = Vector2.ZERO
	lane_fill = true
	lane_guide.ys = lane_y
	lane_guide.width = view.x
	lane_guide.show()


func _lane_move(dir: int) -> void:
	var nl := clampi(lane + dir, 0, 2)
	if nl == lane:
		fire.kick(-3.0)
		return
	lane_prev = lane
	lane = nl
	lane_switch_t = 0.0
	run_intro_t = 0.0
	fire.kick(4.0)
	sfx.play("flare", -14.0, 0.15)


## Alevin şu an bulunduğu şerit (geçiş sırasında en yakın olan)
func _lane_at() -> int:
	var best := 0
	for i in 3:
		if absf(fire.position.y - lane_y[i]) < absf(fire.position.y - lane_y[best]):
			best = i
	return best


func _lane_diff() -> float:
	return clampf(float(level_g) / 34.0, 0.0, 1.0)


func _add_lane_obj(kind: int, ln: int, x: float) -> void:
	var o: Node2D = LaneScript.new()
	o.kind = kind
	o.lane = ln
	o.position = Vector2(x, lane_y[ln])
	hazard_layer.add_child(o)
	lane_objs.append(o)


## Yeni bir engel sırası: her sırada en az bir şerit boş, boş şerit bir öncekinin yanında
func _lane_spawn_row() -> void:
	var d := _lane_diff()
	var x := view.x + 90.0
	lane_rows += 1
	var choices := [lane_free]
	if lane_free > 0:
		choices.append(lane_free - 1)
	if lane_free < 2:
		choices.append(lane_free + 1)
	var free: int = choices[randi() % choices.size()]
	var kinds := [LaneScript.Kind.ICE, LaneScript.Kind.ICE]
	if level_g >= 1:
		kinds.append(LaneScript.Kind.LOG)
	if level_g >= 4:
		kinds.append(LaneScript.Kind.CLOUD)
	# Kütük barikatı: üç şerit de kütük, sağa kaydırıp yakmak gerek
	if level_g >= 2 and lane_rows > 3 and randf() < 0.12 + 0.1 * d:
		for i in 3:
			_add_lane_obj(LaneScript.Kind.LOG, i, x)
		if not lane_log_told:
			lane_log_told = true
			_show_banner(tr("Kütük barikatı!\nSağa kaydır, atıl ve yakıp geç"), true)
		lane_free = lane
		embers.add_line(Vector2(x + 140.0, lane_y[lane_free]), 5, 44.0, 0, 0.0, false)
		return
	var two := lane_rows > 2 and randf() < 0.25 + 0.45 * d
	var others: Array = []
	for i in 3:
		if i != free:
			others.append(i)
	if two:
		for i in others:
			_add_lane_obj(kinds[randi() % kinds.size()], i, x)
	else:
		_add_lane_obj(kinds[randi() % kinds.size()], others[randi() % 2], x)
	lane_free = free
	# Kor tozları sıranın hemen arkasında, boş şeritte: doğru yolu ödüllendirir
	embers.add_line(Vector2(x + 120.0, lane_y[free]), randi_range(4, 6), 44.0, 0, 0.0, randf() < 0.1)


func _lane_update(delta: float) -> void:
	if lane_fill:
		lane_fill = false
		temp = temp_max
	# Hız: bölüm ilerledikçe ve heyecan serisiyle artar
	speed = (SPEED_START + (SPEED_MAX - SPEED_START) * pow(_diff(), 0.8)) * ProgressScript.wk("speed")
	speed *= 1.1 + 0.15 * clampf((meters - start_m) / maxf(level_len, 1.0), 0.0, 1.0)
	if level_twist == "tailwind":
		speed *= TAILWIND_SPEED
	if level_final:
		speed *= FINAL_SPEED
	for k in pw_time.keys():
		pw_time[k] = maxf(0.0, float(pw_time[k]) - delta)
	dash_t = maxf(0.0, dash_t - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	gate_iframe = maxf(0.0, gate_iframe - delta)
	lane_switch_t += delta
	run_seconds += delta
	if run_intro_t > 0.0:
		run_intro_t = maxf(0.0, run_intro_t - delta)
	fire.shield_t = float(pw_time["shield"])
	fire.magnet_t = float(pw_time["magnet"])
	ghosts.feed(delta, dash_t > 0.0, fire.position, fire.scale.x, Color(fire.SKINS[skin]["outer"]))
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
	combo_label.text = (tr("Seri %d  x%d") % [combo, combo_mult()]) if combo >= 3 else ""
	combo_label.modulate.a = clampf(combo_timer / 0.8, 0.3, 1.0)
	if thrill >= 3:
		var tl := [tr("Hızlanıyorsun!"), tr("Alev gibi!"), tr("DURDURULAMAZ!")]
		thrill_label.text = "%s  x%d" % [tl[thrill - 3], thrill]
		thrill_label.modulate.a = clampf(thrill_t / 0.8, 0.0, 1.0)
	else:
		thrill_label.text = ""
	# Alev şeride hızla kayar (yaylı his: kısa taşma yok, net)
	var old_y := fire.position.y
	fire.position.y = move_toward(fire.position.y, lane_y[lane], LANE_MOVE * delta)
	fire.position.x = lerpf(fire.position.x, fire_home_x + (60.0 if dash_t > 0.0 else 0.0), minf(1.0, delta * 10.0))
	vel = Vector2(0.0, (fire.position.y - old_y) / maxf(delta, 0.0001))
	fire.look = Vector2(0.6, clampf(vel.y / 1500.0, -1.0, 1.0))
	# Engel sıraları yol boyunca gelir; bitiş çizgisine yakın kesilir
	var spd := speed * (1.0 + rush)
	var left := level_len - (meters - start_m)
	if run_intro_t <= 0.0 and left * PX_PER_METER > view.x * 0.8:
		lane_dist -= spd * delta
		if lane_dist <= 0.0:
			_lane_spawn_row()
			var d := _lane_diff()
			lane_dist = lerpf(620.0, 430.0, d) * randf_range(0.9, 1.15)
	# Rastgele kor tozu ve yumak üretimi kapalı: kor tozları sıralarla gelir
	ember_timer = 99.0
	orb_timer = 99.0
	_update_embers(delta)
	_odul_update(delta)
	_scroll(delta, spd)
	_lane_collide()
	_check_segment_hits()
	trail.feed(delta, fire.position)
	_update_level()
	if state != State.PLAYING:
		return
	if meters >= next_mile:
		next_mile += 100.0
	fire.heat = clampf(temp / 100.0, 0.0, 1.0)
	if temp <= 0.0:
		death_cause = "lane"
		_die()


func _lane_collide() -> void:
	var fl := _lane_at()
	var on_lane := absf(fire.position.y - lane_y[fl]) < 80.0
	for o in lane_objs:
		if o.done:
			continue
		var dx: float = o.position.x - fire.position.x
		if dx < -LaneScript.HALF_W - 40.0:
			# Engel geçti: az önce bu şeritten kaçtıysan kıl payı
			o.done = true
			if o.lane == lane_prev and lane != lane_prev and lane_switch_t < 0.45:
				bonus += NEAR_MISS_SCORE * combo_mult()
				stats["near"] = int(stats["near"]) + 1
				_add_thrill(fire.position + Vector2(40, 0))
			else:
				_add_thrill(Vector2.ZERO)
			continue
		if absf(dx) > LaneScript.HALF_W + 34.0 or o.lane != fl or not on_lane:
			continue
		if o.kind == LaneScript.Kind.LOG and dash_t > 0.0:
			o.burn()
			var pts := 25 * combo_mult()
			bonus += pts
			stats["lit"] = int(stats["lit"]) + 1
			_add_thrill(Vector2.ZERO)
			_burst(o.position, Color(1.0, 0.65, 0.25), 24, 300.0)
			_popup(o.position + Vector2(-50, -110), tr("Yandı! +%d") % pts, Color(1.0, 0.8, 0.4))
			sfx.play("pickup", -2.0)
			fire.swell(0.6)
			_vibrate(15)
			continue
		if gate_iframe > 0.0:
			continue
		o.done = true
		if pw_time["shield"] > 0.0:
			pw_time["shield"] = 0.0
			_popup(fire.position + Vector2(-60, -120), tr("Kalkan!"), Color(0.7, 0.9, 1.0))
			gate_iframe = 0.8
			continue
		temp -= LANE_HIT
		gate_iframe = 1.0
		world_hit = true
		_hurt("lane")
		combo = 0
		shake = maxf(shake, 0.5)
		hud.flash = 1.0
		_popup(fire.position + Vector2(-50, -120), "-1", Color(1.0, 0.55, 0.45))
		_burst(fire.position, Color(0.6, 0.8, 1.0, 0.9) if o.kind != LaneScript.Kind.LOG else Color(0.5, 0.35, 0.2), 18, 240.0)
		sfx.play("hiss", -2.0)
		_vibrate(60)


## Test oyuncusu: önündeki en yakın sırada kendi şeridi kapalıysa boş şeride geçer
func _lane_bot() -> void:
	var ahead: Array = []
	var nearest := 9999.0
	for o in lane_objs:
		var dx: float = o.position.x - fire.position.x
		if o.done or dx < -20.0:
			continue
		nearest = minf(nearest, dx)
	if nearest > 420.0:
		return
	var blocked := [false, false, false]
	var logs := 0
	for o in lane_objs:
		var dx: float = o.position.x - fire.position.x
		if o.done or absf(dx - nearest) > 30.0:
			continue
		blocked[o.lane] = true
		if o.kind == LaneScript.Kind.LOG:
			logs += 1
	if logs == 3:
		if nearest < 160.0 and dash_cd <= 0.0:
			_dash()
		return
	if not blocked[lane]:
		return
	var best := -1
	for i in 3:
		if not blocked[i] and (best < 0 or absf(i - lane) < absf(best - lane)):
			best = i
	if best >= 0 and lane_switch_t > 0.12:
		_lane_move(signi(best - lane))


# ---------------------------------------------------------------------------
# Ödül hissi (rewards.gd, rare_kor.gd): seri kademeleri, nadir/efsanevi kor, riskli rota
# ---------------------------------------------------------------------------

## Tur başı: ödül durumunu sıfırla, serbest uçuşta ilk özel kor zarını at
func _odul_reset() -> void:
	if rare != null:
		rare.clear()
	_tier_prev = 0
	if tier_label != null:
		tier_label.text = ""
	stats["rare"] = 0
	stats["legend"] = 0
	stats["rare_kor"] = 0
	rare_pending = 0
	stats["risky"] = 0
	risky_want = false
	risky_done = false
	rare_wait = 0.0
	rare_kind = Rewards.roll_special(randf())
	rare_next_d = randf_range(Rewards.FREE_GAP_MIN, Rewards.FREE_GAP_MAX)


## Bölüm başı: bölüm başına bir zar (çoğunlukla nadir, 8'de bir efsanevi), riskli rota kararı
func _odul_plan_level() -> void:
	rare_kind = Rewards.roll_special(randf())
	rare_next_d = level_len * randf_range(0.3, 0.75)
	risky_want = Rewards.risky_roll(level_mode, level_w, bool(level_info.get("boss", false)), randf())
	risky_done = false


## Seri kopar: yalnızca gerçek darbede çağrılır (_hurt, yağmur hariç)
func _combo_break() -> void:
	var had := combo
	combo = 0
	combo_timer = 0.0
	_tier_prev = 0
	if had < 2 or tier_label == null or state != State.PLAYING:
		return
	sfx.play("crack", -4.0, 0.05)
	tier_label.text = tr("Zincir koptu")
	tier_label.add_theme_color_override("font_color", Color(0.78, 0.78, 0.8))
	_tier_anim(Color(2.0, 2.0, 2.0, 1.0), 0.7, true)


## Kademe etiketi: kısa büyüyüp oturur, sonra söner (kopunca gri parlayıp titrer)
func _tier_anim(start_mod: Color, hold: float, shake_x: bool) -> void:
	if _tier_tw != null and _tier_tw.is_valid():
		_tier_tw.kill()
	tier_label.modulate = start_mod
	tier_label.pivot_offset = Vector2(0.0, tier_label.size.y * 0.5)
	tier_label.scale = Vector2(1.35, 1.35) if not shake_x else Vector2.ONE
	tier_label.position.x = 124.0
	_tier_tw = tier_label.create_tween()
	if shake_x:
		for k in 3:
			_tier_tw.tween_property(tier_label, "position:x", 124.0 + (8.0 if k % 2 == 0 else -8.0), 0.04)
		_tier_tw.tween_property(tier_label, "position:x", 124.0, 0.04)
	else:
		_tier_tw.tween_property(tier_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tier_tw.parallel().tween_property(tier_label, "modulate", Color(1, 1, 1, 1), 0.25)
	_tier_tw.tween_interval(hold)
	_tier_tw.tween_property(tier_label, "modulate:a", 0.0, 0.35)


func _odul_update(delta: float) -> void:
	if state != State.PLAYING or rare == null:
		return
	# Seri kademesi: yeni kademeye girilince ad etiketi ve bir perde tiz çan
	var up := Rewards.tier_up(_tier_prev, combo)
	_tier_prev = combo
	if up >= 0:
		sfx.play_combo(Rewards.TIER_STEP[up], -4.0)
		if up >= 2:
			sfx.play("flare", -5.0, 0.0)
		# Alev seli aynı anda başladıysa adı zaten büyük yazıyla duyurulur: ikinci yazı yok
		if fever_t < FEVER_TIME - 0.05:
			tier_label.text = tr(Rewards.tier_name(up))
			tier_label.add_theme_color_override("font_color", Rewards.TIER_COLS[up])
			_tier_anim(Color(1.6, 1.5, 1.2, 1.0), 0.9, false)
	_odul_risky()
	_odul_spawn_rare(delta)
	# Toplama
	var got: Dictionary = rare.take(fire.position, HIT_DIST * 1.1 * progress.reach_mult())
	if not got.is_empty():
		_rare_collect(int(got["kind"]), got["pos"])


## Nadir/efsanevi kor alındı: Kor hemen eklenir ve kaydedilir, kısa ağır çekim, patlama, ses, kart
func _rare_collect(kind: int, at: Vector2) -> void:
	var v := Rewards.value(kind)
	if level_mode:
		rare_pending += v
	else:
		progress.kor += v
		progress.kor_lifetime += v
		progress.save()
	stats["rare_kor"] = int(stats.get("rare_kor", 0)) + v
	if kind == Rewards.LEGEND:
		stats["legend"] = int(stats.get("legend", 0)) + 1
	else:
		stats["rare"] = int(stats.get("rare", 0)) + 1
	var col := RareKorScript.color(kind)
	_burst(at, Color(col, 1.0), 40 if kind == Rewards.LEGEND else 28, 360.0)
	fire.pulse_ring(col)
	juice.flash(col, 0.22 if kind == Rewards.LEGEND else 0.14, 0.35)
	sfx.play("rare", -1.0 if kind == Rewards.LEGEND else -3.0, 0.0)
	if kind == Rewards.LEGEND:
		sfx.play("fever", -8.0, 0.0)
		zoom_kick = maxf(zoom_kick, 0.05)
	_vibrate(50)
	# 0,35 sn ağır çekim (gerçek zaman), testte ve başka ağır çekim sürerken yok
	if Engine.time_scale >= 0.99 and not autoplay:
		Engine.time_scale = 0.3
		get_tree().create_timer(0.35, true, false, true).timeout.connect(func() -> void:
			if Engine.time_scale == 0.3:
				Engine.time_scale = 1.0)
	for c in get_tree().get_nodes_in_group("reward_card"):
		(c as Node).queue_free()
	# Kart derece yazısı, duyuru ve görev kartıyla çakışmaz: boş bir yere iner
	var card_y := free_slot(236.0 + top_inset, RareKorScript.CARD_H, _note_rects(), top_inset + 140.0, ground_y - 40.0)
	RareKorScript.show_card(ui_layer, "%s +%d" % [tr(Rewards.card_name(kind)), v], col, card_y, view.x, FontBold)
	crashlog.note("nadir kor %d" % v)


## Riskli bir yer: sabit geçidin kenarı ya da dikenli dalın altı (yoksa INF)
func _risky_spot() -> Dictionary:
	for p in segments.pillars:
		if p.has("rr") or float(p["x"]) < view.x - 10.0:
			continue
		p["rr"] = true
		if p.has("amp"):
			# Kayan geçit: boşluğun salındığı orta çizgi (boşluk her an kayıp gidebilir)
			return {"x": float(p["x"]), "y": float(p["base"]), "w": 0.0}
		var top: float = float(p["gap_y"]) - float(p["gap"]) * 0.5
		var bot: float = float(p["gap_y"]) + float(p["gap"]) * 0.5
		var hi := randf() < 0.5
		var y := (top + 50.0) if hi else (bot - 50.0)
		return {"x": float(p["x"]), "y": y, "w": 0.0}
	for h in hazards:
		if h.kind != HazardScript.Kind.LEDGE or h.has_meta("rr") or h.position.x < view.x - 10.0:
			continue
		h.set_meta("rr", true)
		if h.position.y + 70.0 > ground_y - 90.0:
			continue
		return {"x": h.position.x, "y": h.position.y + 66.0, "w": float(h.width)}
	return {}


## Riskli rota: bölüm başına en çok bir kez, 2. dünyadan itibaren, tehlikeli kenardan geçen 5-7 altın toz
func _odul_risky() -> void:
	if not risky_want or risky_done or not level_mode or boss_t > 0.0:
		return
	var frac := (meters - start_m) / maxf(level_len, 1.0)
	if frac < 0.15 or frac > 0.85:
		return
	var sp := _risky_spot()
	if sp.is_empty():
		return
	risky_done = true
	var n := randi_range(Rewards.RISKY_DOTS_MIN, Rewards.RISKY_DOTS_MAX)
	var gap := 44.0
	var span := gap * (n - 1)
	var x0: float = float(sp["x"]) + float(sp["w"]) * 0.5 - span * 0.5
	for i in n:
		embers.dots.append([Vector2(x0 + i * gap, float(sp["y"])), randf() * TAU, true, true])
	rare.add(Vector2(x0 + span + 62.0, float(sp["y"])), Rewards.RARE)
	ember_timer = maxf(ember_timer, 2.0)
	stats["risky_routes"] = int(stats.get("risky_routes", 0)) + 1
	_popup(Vector2(clampf(x0, 300.0, view.x - 280.0), float(sp["y"]) - 60.0), tr("Riskli rota!"), Color(1.0, 0.7, 0.35))
	sfx.play("chime", -7.0, 0.0)


## Planlanan özel kor: önce riskli bir yer aranır, birkaç saniye bulunamazsa yüksek tavana konur
func _odul_spawn_rare(delta: float) -> void:
	if boss_t > 0.0 or run_intro_t > 0.0 or finale_test:
		return
	var d := meters - start_m
	if d < rare_next_d:
		return
	if rare_kind == Rewards.NONE:
		_odul_next_rare()
		return
	rare_wait += delta
	var sp := _risky_spot()
	var at := Vector2.INF
	if not sp.is_empty():
		at = Vector2(float(sp["x"]) + float(sp["w"]) * 0.5, float(sp["y"]))
	elif rare_wait > 5.0:
		# Yüksek tavan: önünde geçit sütunu yoksa
		var x := view.x + 60.0
		for p in segments.pillars:
			if absf(float(p["x"]) - x) < 140.0:
				return
		at = Vector2(x, 230.0 + top_inset * 0.5)
	if at == Vector2.INF:
		return
	rare.add(at, rare_kind)
	_odul_next_rare()


func _odul_next_rare() -> void:
	rare_wait = 0.0
	if level_mode:
		rare_kind = Rewards.NONE
		rare_next_d = 1.0e9   # bölümde tek zar
	else:
		rare_kind = Rewards.roll_special(randf())
		rare_next_d = meters - start_m + randf_range(Rewards.FREE_GAP_MIN, Rewards.FREE_GAP_MAX)


## Sonuç satırı: bu turda alınan nadir/efsanevi korlar (yoksa boş)
func _odul_result_line() -> String:
	var r := int(stats.get("rare", 0))
	var l := int(stats.get("legend", 0))
	if r + l <= 0:
		return ""
	var parts := PackedStringArray()
	if l > 0:
		parts.append(tr("Efsanevi kor x%d") % l)
	if r > 0:
		parts.append(tr("Nadir kor x%d") % r)
	return tr("%s: +%d Kor") % [", ".join(parts), int(stats.get("rare_kor", 0))]
