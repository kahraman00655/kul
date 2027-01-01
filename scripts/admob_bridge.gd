extends Node
## Gerçek AdMob bağlantısı (Poing Studios eklentisi). Yalnızca Android'de services.gd yükler;
## masaüstünde ve CI'da bu dosya hiç yüklenmez.
##
## Test derlemeleri (APK, "testmode") Google'ın TEST birimlerini kullanır: kendi telefonunda
## gerçek reklama tıklamak AdMob hesabını kapatabilir. Play'e giden AAB gerçek birimleri kullanır.

signal finished(placement: String, rewarded: bool)
## 2.13: onay durumu belli olunca (analitik izni için): true = izin var ya da gerekmiyor
signal consent_known(granted: bool)

const APP_ID := "ca-app-pub-5211518223864057~6886683292"
const REAL_UNITS := {
	"revive": "ca-app-pub-5211518223864057/6935105551",
	"kor": "ca-app-pub-5211518223864057/7132039960",  # 2.12: AdMob "Kor" birimi (eski kimlik HTTP 400 veriyordu)
	"inter": "ca-app-pub-5211518223864057/3001223260",  # tur-arasi (geçiş)
}
const TEST_UNITS := {
	"revive": "ca-app-pub-3940256099942544/5224354917",
	"kor": "ca-app-pub-3940256099942544/5224354917",
	"inter": "ca-app-pub-3940256099942544/1033173712",
}

var use_test_ids := OS.is_debug_build() or OS.has_feature("testmode")
var initialized := false
var _rewarded := {}  # placement -> RewardedAd
var _loading := {}  # placement -> true
var _inter: InterstitialAd
var _inter_loading := false
var _earned := false
var _retry := {}  # placement -> yeniden deneme zamanı (ms, Time.get_ticks_msec)
var _fails := {}  # placement -> art arda yükleme hatası (geri çekilme için)
var _loaded_at := {}  # placement -> yüklenme zamanı (ms); reklamlar ~1 saatte bayatlar
var _form_shown := false  # onay formu oturumda bir kez (yeniden denemede oyun ortasında açılmasın)
var _showing := false  # tam ekran reklam açıkken ikinci gösterim engellenir
var _consent_retry_ms := -1
## Onay formu açılışta açılmaz: services.allow_consent_form() izin verene kadar yüklenen form bekler.
## (Onay bilgisi yine açılışta güncellenir; önceki oturumda onay alınmışsa reklamlar hemen başlar.)
var form_allowed := false
var _pending_form: ConsentForm = null

const RETRY_BASE := 30.0       # ilk yeniden deneme (sn), her hatada ikiye katlanır
const RETRY_MAX := 300.0
const AD_MAX_AGE_MS := 55 * 60 * 1000
const CONSENT_RETRY_MS := 60 * 1000

## Hata raporunda görünen reklam durumu (Ayarlar > Hata raporu): onay, başlatma, son yükleme sonucu
var diag := {}


func _d(key: String, val: String) -> void:
	diag[key] = "%s %s" % [Time.get_time_string_from_system(), val]


func diag_text() -> String:
	var st := "?"
	match UserMessagingPlatform.consent_information.get_consent_status():
		ConsentInformation.ConsentStatus.OBTAINED: st = "obtained"
		ConsentInformation.ConsentStatus.NOT_REQUIRED: st = "not_required"
		ConsentInformation.ConsentStatus.REQUIRED: st = "required"
		_: st = "unknown"
	var lines := ["Reklam: onay=%s, başladı=%s, test=%s" % [st, str(initialized), str(use_test_ids)]]
	for k: String in diag.keys():
		lines.append("  %s: %s" % [k, diag[k]])
	return "\n".join(lines)


## Kapanışta eklentinin statik değişkenlerinde bizim geri çağrılarımız kalmasın
func _exit_tree() -> void:
	MobileAds._current_on_initialization_complete_listener = null
	MobileAds._current_on_ad_inspector_closed_listener = null
	UserMessagingPlatform._on_consent_form_load_success_listener_callback = null
	UserMessagingPlatform._on_consent_form_load_failure_listener_callback = null
	UserMessagingPlatform._on_privacy_options_form_dismissed_callback = null
	UserMessagingPlatform.active_consent_form = null
	_pending_form = null
	_rewarded.clear()
	_inter = null


func _ready() -> void:
	# Oyun duraklatılınca da (get_tree().paused) yeniden denemeler ve onay işlemeye devam etsin
	process_mode = Node.PROCESS_MODE_ALWAYS
	_request_consent()


func unit(placement: String) -> String:
	var u: String = (TEST_UNITS if use_test_ids else REAL_UNITS).get(placement, "")
	return u


# --- Onay (AB/İngiltere'de GDPR formu; başka yerlerde form çıkmaz) ---
func _request_consent() -> void:
	var params := ConsentRequestParameters.new()
	UserMessagingPlatform.consent_information.update(params, _on_consent_updated, _on_consent_failed)


func _on_consent_updated() -> void:
	_d("onay", "güncellendi, form=%s" % str(UserMessagingPlatform.consent_information.get_is_consent_form_available()))
	if UserMessagingPlatform.consent_information.get_is_consent_form_available():
		UserMessagingPlatform.load_consent_form(_on_form_loaded, _on_consent_failed)
	else:
		_init_ads()


func _on_form_loaded(form: ConsentForm) -> void:
	var st := UserMessagingPlatform.consent_information.get_consent_status()
	if st == ConsentInformation.ConsentStatus.REQUIRED and not _form_shown:
		if not form_allowed:
			_pending_form = form
			return
		_form_shown = true
		_pending_form = null
		form.show(_on_form_dismissed)
	else:
		_init_ads()


## services.allow_consent_form(): bekleyen form varsa şimdi gösterilir
func allow_form() -> void:
	form_allowed = true
	if _pending_form != null and not _form_shown:
		_on_form_loaded(_pending_form)


func _on_consent_failed(_e: FormError) -> void:
	_d("onay", "hata %d %s" % [_e.error_code, _e.message] if _e != null else "hata")
	# Ağ yoksa ya da form yüklenemediyse: önceki oturumdaki onay geçerliyse reklam başlar,
	# değilse bir dakika sonra onay yeniden istenir.
	_init_ads()


## Google UMP kuralı: onay "gerekli" durumda bekliyorsa ya da hiç bilinmiyorsa reklam istenmez
func can_request_ads() -> bool:
	var st := UserMessagingPlatform.consent_information.get_consent_status()
	return st == ConsentInformation.ConsentStatus.OBTAINED or st == ConsentInformation.ConsentStatus.NOT_REQUIRED


func privacy_options_required() -> bool:
	return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
		== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_privacy_options() -> void:
	UserMessagingPlatform.show_privacy_options_form(_on_privacy_dismissed)


## 2.11: eklentiye verilen geri çağrılar lambda DEĞİL, yöntemdir. Godot 4.7.2'de bir lambda kendi
## betiğinden uzun yaşarsa (eklentinin statik değişkenlerinde kalırsa) uygulama kapanırken
## "destroyed mutex" SIGABRT çökmesi oluyordu (Godot 4.8'de motor tarafında düzeltildi).
func _on_form_dismissed(_e: FormError) -> void:
	# 2.13: form hata verip onay hâlâ gerekliyse, bir sonraki denemede form yeniden gösterilebilsin
	if UserMessagingPlatform.consent_information.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		_form_shown = false
	_init_ads()


func _on_privacy_dismissed(_e: FormError) -> void:
	pass


func _init_ads() -> void:
	if initialized:
		return
	consent_known.emit(can_request_ads())
	if not can_request_ads():
		_d("başlat", "onay bekleniyor")
		_consent_retry_ms = Time.get_ticks_msec() + CONSENT_RETRY_MS
		return
	_consent_retry_ms = -1
	initialized = true
	var cfg := RequestConfiguration.new()
	cfg.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_T
	MobileAds.set_request_configuration(cfg)
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = _on_ads_ready
	MobileAds.initialize(listener)


func _on_ads_ready(_s: InitializationStatus) -> void:
	_d("başlat", "tamam")
	_load_rewarded("revive")
	_load_rewarded("kor")
	_load_inter()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if not initialized:
		if _consent_retry_ms > 0 and now >= _consent_retry_ms:
			_consent_retry_ms = -1
			_request_consent()
		return
	# Gerçek saate göre (kare hızından bağımsız) yeniden deneme
	for p: String in _retry.keys():
		if now >= int(_retry[p]):
			_retry.erase(p)
			if p == "inter":
				_load_inter()
			else:
				_load_rewarded(p)


func _schedule_retry(placement: String) -> void:
	var n: int = int(_fails.get(placement, 0)) + 1
	_fails[placement] = n
	var sec := minf(RETRY_MAX, RETRY_BASE * pow(2.0, n - 1))
	_retry[placement] = Time.get_ticks_msec() + int(sec * 1000.0)


func _fresh(placement: String) -> bool:
	return Time.get_ticks_msec() - int(_loaded_at.get(placement, 0)) < AD_MAX_AGE_MS


## Bayatlamış (1 saate yakın bekleyen) reklamı at, yenisini yükle
func _drop_stale(placement: String) -> void:
	if placement == "inter":
		if _inter != null and not _fresh("inter"):
			_inter.destroy()
			_inter = null
			_load_inter()
	elif _rewarded.has(placement) and not _fresh(placement):
		(_rewarded[placement] as RewardedAd).destroy()
		_rewarded.erase(placement)
		_load_rewarded(placement)


# --- Ödüllü ---
func is_ready(placement: String) -> bool:
	if not initialized or _showing:
		return false
	_drop_stale(placement)
	if placement == "inter":
		return _inter != null
	return _rewarded.has(placement)


func _load_rewarded(placement: String) -> void:
	var u := unit(placement)
	if not initialized or u == "" or _rewarded.has(placement) or _loading.has(placement):
		return
	_loading[placement] = true
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = _on_rw_loaded.bind(placement)
	cb.on_ad_failed_to_load = _on_rw_load_failed.bind(placement)
	RewardedAdLoader.new().load(u, AdRequest.new(), cb)


func _on_rw_loaded(ad: RewardedAd, placement: String) -> void:
	_loading.erase(placement)
	_fails.erase(placement)
	_loaded_at[placement] = Time.get_ticks_msec()
	_rewarded[placement] = ad
	_d(placement, "yüklendi")
	var fs := FullScreenContentCallback.new()
	fs.on_ad_dismissed_full_screen_content = _done_rewarded.bind(placement)
	fs.on_ad_failed_to_show_full_screen_content = _on_rw_show_failed.bind(placement)
	ad.full_screen_content_callback = fs


func _on_rw_show_failed(_e: AdError, placement: String) -> void:
	_earned = false
	_done_rewarded(placement)


func _on_rw_load_failed(_e: LoadAdError, placement: String) -> void:
	_d(placement, "yüklenemedi %d %s" % [_e.code, _e.message] if _e != null else "yüklenemedi")
	_loading.erase(placement)
	_schedule_retry(placement)


func show_rewarded(placement: String) -> bool:
	if not initialized or _showing:
		return false
	_drop_stale(placement)
	if not _rewarded.has(placement):
		_load_rewarded(placement)
		return false
	_showing = true
	_earned = false
	var rl := OnUserEarnedRewardListener.new()
	rl.on_user_earned_reward = _on_earned
	(_rewarded[placement] as RewardedAd).show(rl)
	return true


func _on_earned(_item: RewardedItem) -> void:
	_earned = true


func _done_rewarded(placement: String) -> void:
	var ad: RewardedAd = _rewarded.get(placement)
	_rewarded.erase(placement)
	if ad:
		ad.destroy()
	var got := _earned
	_earned = false
	_showing = false
	finished.emit.call_deferred(placement, got)
	_load_rewarded(placement)


# --- Geçiş (tur arası) ---
func _load_inter() -> void:
	var u := unit("inter")
	if not initialized or u == "" or _inter != null or _inter_loading:
		return
	_inter_loading = true
	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = _on_inter_loaded
	cb.on_ad_failed_to_load = _on_inter_load_failed
	InterstitialAdLoader.new().load(u, AdRequest.new(), cb)


func _on_inter_loaded(ad: InterstitialAd) -> void:
	_inter_loading = false
	_fails.erase("inter")
	_loaded_at["inter"] = Time.get_ticks_msec()
	_inter = ad
	_d("inter", "yüklendi")
	var fs := FullScreenContentCallback.new()
	fs.on_ad_dismissed_full_screen_content = _done_inter
	fs.on_ad_failed_to_show_full_screen_content = _on_inter_show_failed
	ad.full_screen_content_callback = fs


func _on_inter_show_failed(_e: AdError) -> void:
	_done_inter()


func _on_inter_load_failed(_e: LoadAdError) -> void:
	_d("inter", "yüklenemedi %d %s" % [_e.code, _e.message] if _e != null else "yüklenemedi")
	_inter_loading = false
	_schedule_retry("inter")


func show_inter() -> bool:
	if not initialized or _showing:
		return false
	_drop_stale("inter")
	if _inter == null:
		_load_inter()
		return false
	_showing = true
	_inter.show()
	return true


func _done_inter() -> void:
	_showing = false
	if _inter:
		_inter.destroy()
	_inter = null
	finished.emit.call_deferred("inter", true)
	_load_inter()
