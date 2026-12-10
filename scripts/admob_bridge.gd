extends Node
## Gerçek AdMob bağlantısı (Poing Studios eklentisi). Yalnızca Android'de services.gd yükler;
## masaüstünde ve CI'da bu dosya hiç yüklenmez.
##
## Test derlemeleri (APK, "testmode") Google'ın TEST birimlerini kullanır: kendi telefonunda
## gerçek reklama tıklamak AdMob hesabını kapatabilir. Play'e giden AAB gerçek birimleri kullanır.

signal finished(placement: String, rewarded: bool)

const APP_ID := "ca-app-pub-5211518223864057~6886683292"
const REAL_UNITS := {
	"revive": "ca-app-pub-5211518223864057/6935105551",
	"kor": "ca-app-pub-5211518223864057/6210674686",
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
var _retry := {}  # placement -> saniye


func _ready() -> void:
	_request_consent()


func unit(placement: String) -> String:
	var u: String = (TEST_UNITS if use_test_ids else REAL_UNITS).get(placement, "")
	return u


# --- Onay (AB/İngiltere'de GDPR formu; başka yerlerde form çıkmaz) ---
func _request_consent() -> void:
	var params := ConsentRequestParameters.new()
	UserMessagingPlatform.consent_information.update(params, _on_consent_updated, _on_consent_failed)


func _on_consent_updated() -> void:
	if UserMessagingPlatform.consent_information.get_is_consent_form_available():
		UserMessagingPlatform.load_consent_form(_on_form_loaded, _on_consent_failed)
	else:
		_init_ads()


func _on_form_loaded(form: ConsentForm) -> void:
	var st := UserMessagingPlatform.consent_information.get_consent_status()
	if st == ConsentInformation.ConsentStatus.REQUIRED:
		form.show(func(_e: FormError) -> void: _init_ads())
	else:
		_init_ads()


func _on_consent_failed(_e: FormError) -> void:
	_init_ads()


func privacy_options_required() -> bool:
	return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
		== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_privacy_options() -> void:
	UserMessagingPlatform.show_privacy_options_form(func(_e: FormError) -> void: pass)


func _init_ads() -> void:
	if initialized:
		return
	initialized = true
	var cfg := RequestConfiguration.new()
	cfg.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_T
	MobileAds.set_request_configuration(cfg)
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_s: InitializationStatus) -> void:
		_load_rewarded("revive")
		_load_rewarded("kor")
		_load_inter()
	MobileAds.initialize(listener)


func _process(delta: float) -> void:
	if not initialized:
		return
	for p: String in _retry.keys():
		_retry[p] -= delta
		if _retry[p] <= 0.0:
			_retry.erase(p)
			if p == "inter":
				_load_inter()
			else:
				_load_rewarded(p)


# --- Ödüllü ---
func is_ready(placement: String) -> bool:
	if placement == "inter":
		return _inter != null
	return _rewarded.has(placement)


func _load_rewarded(placement: String) -> void:
	var u := unit(placement)
	if u == "" or _rewarded.has(placement) or _loading.has(placement):
		return
	_loading[placement] = true
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd) -> void:
		_loading.erase(placement)
		_rewarded[placement] = ad
		var fs := FullScreenContentCallback.new()
		fs.on_ad_dismissed_full_screen_content = func() -> void:
			_done_rewarded(placement)
		fs.on_ad_failed_to_show_full_screen_content = func(_e: AdError) -> void:
			_earned = false
			_done_rewarded(placement)
		ad.full_screen_content_callback = fs
	cb.on_ad_failed_to_load = func(_e: LoadAdError) -> void:
		_loading.erase(placement)
		_retry[placement] = 30.0
	RewardedAdLoader.new().load(u, AdRequest.new(), cb)


func show_rewarded(placement: String) -> bool:
	if not _rewarded.has(placement):
		_load_rewarded(placement)
		return false
	_earned = false
	var rl := OnUserEarnedRewardListener.new()
	rl.on_user_earned_reward = func(_item: RewardedItem) -> void:
		_earned = true
	(_rewarded[placement] as RewardedAd).show(rl)
	return true


func _done_rewarded(placement: String) -> void:
	var ad: RewardedAd = _rewarded.get(placement)
	_rewarded.erase(placement)
	if ad:
		ad.destroy()
	var got := _earned
	_earned = false
	finished.emit.call_deferred(placement, got)
	_load_rewarded(placement)


# --- Geçiş (tur arası) ---
func _load_inter() -> void:
	var u := unit("inter")
	if u == "" or _inter != null or _inter_loading:
		return
	_inter_loading = true
	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: InterstitialAd) -> void:
		_inter_loading = false
		_inter = ad
		var fs := FullScreenContentCallback.new()
		fs.on_ad_dismissed_full_screen_content = func() -> void:
			_done_inter()
		fs.on_ad_failed_to_show_full_screen_content = func(_e: AdError) -> void:
			_done_inter()
		ad.full_screen_content_callback = fs
	cb.on_ad_failed_to_load = func(_e: LoadAdError) -> void:
		_inter_loading = false
		_retry["inter"] = 45.0
	InterstitialAdLoader.new().load(u, AdRequest.new(), cb)


func show_inter() -> bool:
	if _inter == null:
		_load_inter()
		return false
	_inter.show()
	return true


func _done_inter() -> void:
	if _inter:
		_inter.destroy()
	_inter = null
	finished.emit.call_deferred("inter", true)
	_load_inter()
