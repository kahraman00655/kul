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

## Her yeni oyun biçimi ilk kez bu bölümde gelir ("YENİ!" yazısıyla tanıtılır).
## Böylece her dünya iki yeni şey getirir; sonraki dünyalar bunları yeni birleşimlerle sınar.
const NEW_AT := {
	1: "lanterns", 2: "gates", 3: "fireflies",
	5: "wind", 6: "updraft", 8: "blooms",
	11: "moving", 13: "zigzag",
	15: "rainband", 17: "moths",
	20: "icefall", 23: "orbs", 26: "vortex",
}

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
	"segs": [["rings"], ["lanterns"], ["gates", "rings"], ["fireflies", "chase"], ["fireflies", "gates"]],
	"len": [210, 270, 310, 340, 340],
	"goal3": [{"kind": "hits", "n": 1}, {"kind": "collect", "n": 24}, {"kind": "hits", "n": 1}, {"kind": "flow", "n": 10}, {"kind": "hits", "n": 1}]},
	{"intro": [
		"Orman bitti, açık bozkır başladı. Rüzgâr seni savurur, dikkat et.",
		"Yerden yükselen sıcak hava seni yukarı taşır. İçinden geçip ısın.",
		"Bozkırda terk edilmiş bir han var. Fenerlerini yak, yolunu aydınlat.",
		"Fırtına geliyor. Engeller sıklaşacak, dayan.",
		"Bozkırın bekçisi Toz Hortumu yolu kapattı. 12 saniye dayan.",
	], "outro": "Hanın duvarında küçük bir alev resmi vardı. Senden önceki kıvılcım burada da durmuş.",
	#   2-1 yeni biyom: rüzgâr  2-2 gizli rota: sıcak hava seni tepedeki altın rotaya taşır
	#   2-3 karışık: fener + geçit  2-4 zor: fırtına, hiç hasar alma  2-5 final: bekçi ve özel ödül
	"segs": [["wind", "rings"], ["updraft"], ["lanterns", "gates"], ["blooms", "wind"], ["updraft", "gates"]],
	"len": [310, 340, 360, 390, 360],
	"goal3": [{"kind": "hits", "n": 1}, {"kind": "collect", "n": 32}, {"kind": "flow", "n": 12}, {"kind": "nohit", "n": 0}, {"kind": "hits", "n": 1}]},
	{"intro": [
		"Çöle girdin. Burada odun az, bulduğun her parçayı yak.",
		"Kum taşından sütunlar yükseliyor. Aralarındaki parlayan boşluktan geç; aşağı hızlı kaydırırsan dalarsın.",
		"Kumun üstünde sönmüş ocakların halkaları parlıyor. İçlerinden geç, ısın.",
		"Kum fırtınası! Önünü zor görüyorsun, dikkatli ol.",
		"Çölün bekçisi Kum Solucanı uyandı. 12 saniye dayan.",
	], "outro": "Bir taşa oyulmuş resim buldun: bir kıvılcım büyük bir ocağa giriyor ve gökte güneş doğuyor.",
	"segs": [["updraft", "rings"], ["moving"], ["rings", "moving"], ["zigzag", "blooms"], ["moving", "zigzag"]],
	"len": [320, 350, 380, 400, 360]},
	{"intro": [
		"Bataklığa geldin. Yağmur seni hızla söndürür, altında oyalanma.",
		"Sis çöktü, önünü göremiyorsun. Ateş böceklerinin ışığını izle.",
		"Güveler ışığına üşüşüyor. Sütunların arasından geçerken onlardan kaç.",
		"Yağmur yine bastırdı ve geçitler kayıyor. Kuru boşlukları kolla.",
		"Bataklığın bekçisi Güve Kraliçesi ışığa aç. 12 saniye dayan.",
	], "outro": "Halkaların her biri sönmüş bir evin son sıcaklığıymış. Hepsi Güneş Ocağı'na doğru akıyor.",
	"segs": [["rainband", "rings"], ["fireflies", "lanterns"], ["moths", "gates"], ["rainband", "moving"], ["moths", "zigzag"]],
	"len": [340, 360, 390, 420, 380]},
	{"intro": [
		"Karlı dağlara çıktın. Burada çok daha hızlı soğursun.",
		"Buz sütunlarının arasında dar bir geçit var. Aşağı hızlı kaydırıp dal.",
		"Tepeden buz sarkıtları düşüyor. Yanıp sönen işaretin altından çekil.",
		"Soğuk yine arkanda, bu kez çok yakın. Durma!",
		"Dağın bekçisi Buz Devi zirvede bekliyor. 12 saniye dayan.",
	], "outro": "Zirveye çıktın. Uzakta, dağların ardında kırmızı bir ışık var: Güneş Ocağı! Artık çok uzak değil.",
	"segs": [["icefall", "rings"], ["zigzag", "updraft"], ["icefall", "moving"], ["chase", "orbs"], ["icefall", "chase"]],
	"len": [350, 380, 400, 430, 390]},
	{"intro": [
		"Eski bir kentin yıkıntılarındasın. Duvarlar hâlâ isli; burada da ocaklar yanmış.",
		"Harabede güveler uçuşuyor, taş kapılar kayıyor. Zamanlamana dikkat et.",
		"Tapınağın derinliğinde kor yumakları patlıyor. Hepsini kap, sonra zikzak geçitten geç.",
		"Yol daralıyor ve Soğuk arkanda. Durma!",
		"Harabenin bekçisi Taş Bekçi tapınağın kapısında. 12 saniye dayan.",
	], "outro": "Tapınağın duvarında yüzlerce küçük alev çizilmiş. Her biri ayrı bir Uzun Gece. Hepsinin yolu aynı yerde bitiyor: Güneş Ocağı.",
	"segs": [["lanterns", "icefall"], ["vortex", "moving"], ["orbs", "zigzag"], ["chase", "rainband", "icefall"], ["moving", "moths"]],
	"len": [360, 390, 420, 440, 400]},
	{"intro": [
		"Toprak ısınmaya başladı. Güneş Ocağı artık çok yakın.",
		"Güneş Ocağı'nın çevresinde bütün tehlikeler bir arada. Dikkatli ol.",
		"Güneş Ocağı'nın içinde çok zayıf bir ışık titriyor. Acele et!",
		"Soğuk son kez karşına çıktı. Ondan kaç!",
		"Ayaz, Güneş Ocağı'nın önünde seni bekliyor. Güneş parçalarıyla onu yen!",
	], "outro": "",
	"segs": [["wind", "moving", "icefall"], ["zigzag", "moths", "lanterns"], ["rainband", "vortex", "orbs"], ["chase", "icefall", "zigzag"], ["moving", "rings", "moths", "icefall"]],
	"len": [390, 420, 440, 470, 460]},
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
		"boss": i == PER_WORLD - 1,
		"calm": g == 0,          # 1-1: engel yok, yalnızca kontrolü öğren
		"secret": g == 6,        # 2-2: gizli yüksek rota
		"bonus": 100 if g == 9 else 0,  # 2-5: ilk 10 bölümün finali, özel ödül
		"final": g == COUNT - 1,
		"new": NEW_AT.get(g, ""),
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
		return {"kind": "collect", "n": 26 + w * 6}
	if i == 3:
		return {"kind": "flow", "n": 12 + w * 2}
	if i == 2 and w >= 3:
		return {"kind": "nohit", "n": 0}
	return {"kind": "hits", "n": 1}


static func title(g: int) -> String:
	return "%d-%d" % [world_of(g) + 1, index_in_world(g) + 1]
