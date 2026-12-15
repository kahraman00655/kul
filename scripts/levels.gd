extends RefCounted
## Macera: 7 dünya x 5 bölüm. Her bölümün uzunluğu, bölüm akışı (sırayla gelen bölüm türleri),
## açılış hikâye satırı var. Her dünyanın 5. bölümü Bekçi (patron) bölümüdür.
## Bölüm türleri: rings (ocak halkaları), gates (dar geçit), storm (fırtına), chase (Soğuk kovalar),
## lanterns (fener yakma). "boss" bayrağı bölümün ortasında dünyanın Bekçisini getirir.

const PER_WORLD := 5
const COUNT := 35
const FIRST_KOR := 30     # bölümü ilk bitirişte
const STAR_KOR := 10      # her yeni yıldız
const SHARDS := 3         # her bölümde saklı hatıra sayısı

const WORLDS := [
	{"intro": [
		"Sen son kıvılcımsın. Sönmemek için yoldaki odunları yak. Güneş Ocağı çok uzakta, yola çık.",
		"Ormanda eski fenerler var. Onlara değ, yansınlar; yanan her fener seni de ısıtır.",
		"Sönmüş evlerin son sıcaklığı havada halka olup kalmış. Halkaların içinden geç, ısın.",
		"Soğuk seni fark etti ve arkandan geliyor. Durma, ileri kaç!",
		"Ormanın bekçisi Kara Baykuş yolunu kesiyor. 12 saniye dayan.",
	], "outro": "Ormanı geçtin. Bir ağacın kabuğunda yanık bir iz gördün: senden önce de bir kıvılcım buradan geçmiş.",
	# İlk 10 bölüm ayrı ayrı tasarlandı (her biri tek bir şey öğretir ya da sınar):
	#   1-1 kontrol (engel yok)  1-2 enerji: fenerlerle ısın  1-3 ilk engel: kaya geçidi
	#   1-4 hareketli tehlike: Soğuk kovalıyor  1-5 ustalık + bekçi
	"segs": [["rings"], ["lanterns"], ["gates", "rings"], ["chase", "gates"], ["gates", "rings"]],
	"len": [320, 420, 480, 520, 520],
	"goal3": [{"kind": "hits", "n": 1}, {"kind": "collect", "n": 35}, {"kind": "hits", "n": 1}, {"kind": "flow", "n": 12}, {"kind": "hits", "n": 1}]},
	{"intro": [
		"Orman bitti, açık bozkır başladı. Rüzgâr seni savurur, dikkat et.",
		"Yerden yükselen sıcak hava seni yukarı taşır. İçinden geçip ısın.",
		"Bozkırda terk edilmiş bir han var. Fenerlerini yak, yolunu aydınlat.",
		"Fırtına geliyor. Engeller sıklaşacak, dayan.",
		"Bozkırın bekçisi Toz Hortumu yolu kapattı. 12 saniye dayan.",
	], "outro": "Hanın duvarında küçük bir alev resmi vardı. Senden önceki kıvılcım burada da durmuş.",
	#   2-1 yeni biyom: rüzgâr  2-2 gizli rota: sıcak hava seni tepedeki altın rotaya taşır
	#   2-3 karışık: fener + geçit  2-4 zor: fırtına, hiç hasar alma  2-5 final: bekçi ve özel ödül
	"segs": [["rings", "gates"], ["rings"], ["lanterns", "gates"], ["storm", "gates"], ["gates", "storm"]],
	"len": [480, 520, 560, 600, 560],
	"goal3": [{"kind": "hits", "n": 1}, {"kind": "collect", "n": 50}, {"kind": "flow", "n": 16}, {"kind": "nohit", "n": 0}, {"kind": "hits", "n": 1}]},
	{"intro": [
		"Çöle girdin. Burada odun az, bulduğun her parçayı yak.",
		"Kum taşından sütunlar yükseliyor. Aralarındaki parlayan boşluktan geç; aşağı hızlı kaydırırsan dalarsın.",
		"Kumun üstünde sönmüş ocakların halkaları parlıyor. İçlerinden geç, ısın.",
		"Kum fırtınası! Önünü zor görüyorsun, dikkatli ol.",
		"Çölün bekçisi Kum Solucanı uyandı. 12 saniye dayan.",
	], "outro": "Bir taşa oyulmuş resim buldun: bir kıvılcım büyük bir ocağa giriyor ve gökte güneş doğuyor.",
	"segs": [["rings"], ["gates"], ["rings", "gates"], ["storm", "gates"], ["gates", "rings"]],
	"len": [500, 540, 580, 620, 560]},
	{"intro": [
		"Bataklığa geldin. Yağmur seni hızla söndürür, altında oyalanma.",
		"Sis çöktü, önünü göremiyorsun. Ateş böceklerinin ışığını izle.",
		"Bataklığa gömülmüş bir köy var. Fenerleri hâlâ yanabilir.",
		"Sisin içinde halkalar parlıyor. Hepsinden geçmeye çalış.",
		"Bataklığın bekçisi Güve Kraliçesi ışığa aç. 12 saniye dayan.",
	], "outro": "Halkaların her biri sönmüş bir evin son sıcaklığıymış. Hepsi Güneş Ocağı'na doğru akıyor.",
	"segs": [["rings", "gates"], ["gates", "lanterns"], ["lanterns", "gates"], ["rings", "gates"], ["storm", "gates"]],
	"len": [520, 560, 600, 640, 580]},
	{"intro": [
		"Karlı dağlara çıktın. Burada çok daha hızlı soğursun.",
		"Buz sütunlarının arasında dar bir geçit var. Aşağı hızlı kaydırıp dal.",
		"Tepeden buz sarkıtları düşüyor. Yanıp sönen işaretin altından çekil.",
		"Soğuk yine arkanda, bu kez çok yakın. Durma!",
		"Dağın bekçisi Buz Devi zirvede bekliyor. 12 saniye dayan.",
	], "outro": "Zirveye çıktın. Uzakta, dağların ardında kırmızı bir ışık var: Güneş Ocağı! Artık çok uzak değil.",
	"segs": [["gates", "rings"], ["gates"], ["storm", "gates"], ["chase", "gates"], ["gates", "chase"]],
	"len": [540, 580, 620, 660, 600]},
	{"intro": [
		"Eski bir kentin yıkıntılarındasın. Duvarlar hâlâ isli; burada da ocaklar yanmış.",
		"Yıkıntılar çöküyor. Düşen taşların altından çekil.",
		"Tapınağın fenerlerini yak. Duvarlarda bir şey yazıyor olabilir.",
		"Yol daralıyor ve Soğuk arkanda. Durma!",
		"Harabenin bekçisi Taş Bekçi tapınağın kapısında. 12 saniye dayan.",
	], "outro": "Tapınağın duvarında yüzlerce küçük alev çizilmiş. Her biri ayrı bir Uzun Gece. Hepsinin yolu aynı yerde bitiyor: Güneş Ocağı.",
	"segs": [["lanterns", "gates"], ["storm", "gates"], ["lanterns", "rings"], ["chase", "gates", "storm"], ["gates", "storm"]],
	"len": [560, 600, 640, 680, 620]},
	{"intro": [
		"Toprak ısınmaya başladı. Güneş Ocağı artık çok yakın.",
		"Güneş Ocağı'nın çevresinde bütün tehlikeler bir arada. Dikkatli ol.",
		"Güneş Ocağı'nın içinde çok zayıf bir ışık titriyor. Acele et!",
		"Soğuk son kez karşına çıktı. Ondan kaç!",
		"Güneş Ocağı'na son birkaç adım kaldı. Sakın sönme.",
	], "outro": "",
	"segs": [["rings", "gates", "storm"], ["gates", "lanterns", "chase"], ["storm", "rings", "gates"], ["chase", "gates", "storm"], ["gates", "rings", "chase", "storm"]],
	"len": [600, 640, 680, 720, 700]},
]


static func world_of(g: int) -> int:
	return g / PER_WORLD


static func index_in_world(g: int) -> int:
	return g % PER_WORLD


static func data(g: int) -> Dictionary:
	var w: Dictionary = WORLDS[world_of(g)]
	var i := index_in_world(g)
	return {
		"world": world_of(g),
		"index": i,
		"intro": w["intro"][i],
		"outro": w["outro"] if i == PER_WORLD - 1 else "",
		"segs": w["segs"][i],
		"len": float(w["len"][i]),
		"boss": i == PER_WORLD - 1 and world_of(g) < 6,
		"calm": g == 0,          # 1-1: engel yok, yalnızca kontrolü öğren
		"secret": g == 6,        # 2-2: gizli yüksek rota
		"bonus": 100 if g == 9 else 0,  # 2-5: ilk 10 bölümün finali, özel ödül
		"final": g == COUNT - 1,
	}


## Zorluk tabanı (metre karşılığı): dünyalar ve bölümler boyunca yavaşça artar
static func base_m(g: int) -> float:
	return float(world_of(g)) * 300.0 + float(index_in_world(g)) * 50.0


## Üçüncü yıldızın hedefi bölümden bölüme değişir:
##   hits    : en fazla 1 hasar (varsayılan)
##   collect : n kor tozu topla (her dünyanın 2. bölümü)
##   flow    : n'lik kor tozu zinciri yap (4. bölüm)
##   nohit   : hiç hasar alma (4. dünyadan sonra 3. bölüm)
static func goal3(g: int) -> Dictionary:
	var w := world_of(g)
	var i := index_in_world(g)
	var wd: Dictionary = WORLDS[w]
	if wd.has("goal3"):
		return wd["goal3"][i]
	if i == 1:
		return {"kind": "collect", "n": 40 + w * 10}
	if i == 3:
		return {"kind": "flow", "n": 15 + w * 3}
	if i == 2 and w >= 3:
		return {"kind": "nohit", "n": 0}
	return {"kind": "hits", "n": 1}


static func title(g: int) -> String:
	return "%d-%d" % [world_of(g) + 1, index_in_world(g) + 1]
