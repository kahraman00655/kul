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
		"Nine'nin evinden ilk kez uzaklaşıyorsun. Donmuş ağaçların arasında odun bul.",
		"Ormandaki fenerleri yak. Belki biri hâlâ bekliyordur.",
		"Ağaçların arasında sönmüş ocakların sıcaklığı dolaşıyor. Halkalardan geç.",
		"Orman kararıyor. Soğuk ilk kez peşine düştü.",
		"Kara Baykuş ormanın bekçisi. Ondan kaç, ormandan çık.",
	], "outro": "Orman geride kaldı. Rüzgâr, senden önce birinin buradan geçtiğini fısıldıyor.",
	"segs": [["lanterns"], ["lanterns", "rings"], ["rings", "lanterns"], ["chase", "rings"], ["rings", "lanterns"]],
	"len": [420, 480, 520, 560, 520]},
	{"intro": [
		"Ağaçlar bitti, rüzgâr başladı. Esintilere kapılma.",
		"Sıcak hava akımları seni yukarı taşır. Onları kullan.",
		"Bozkırda yıkık bir han var. Fenerlerini yak, yolunu aydınlat.",
		"Fırtına yaklaşıyor. Dayan.",
		"Toz Hortumu yolu kapatıyor. Onu atlatmanın bir yolu olmalı.",
	], "outro": "Hanın duvarında küçük bir alev resmi buldun. Biri buradan geçmiş.",
	"segs": [["rings"], ["rings", "lanterns"], ["lanterns", "storm"], ["storm", "rings"], ["storm", "lanterns"]],
	"len": [480, 520, 560, 600, 540]},
	{"intro": [
		"Gündüzün sıcağı geceye sızmış. Ama kum, odunu çabuk yutar.",
		"Kumtaşı sütunlar yükseliyor. Aralarındaki boşluktan geç.",
		"Kumun altında eski ocakların halkaları parlıyor.",
		"Kum fırtınası! Görüş azaldı, dikkatli ol.",
		"Kum Solucanı uyandı. Sütunların arasında ona yakalanma.",
	], "outro": "Kumun altında taşa oyulmuş bir resim var: bir kıvılcım Kaynak'a giriyor. Altında yalnızca bir güneş.",
	"segs": [["rings"], ["gates"], ["rings", "gates"], ["storm", "gates"], ["gates", "rings"]],
	"len": [500, 540, 580, 620, 560]},
	{"intro": [
		"Su her yerde. Yağmurun altında oyalanma.",
		"Sis çöktü. Ateş böceklerini izle.",
		"Bataklıkta batmış bir köy var. Fenerleri hâlâ yanabilir.",
		"Halkalar sisin içinde parlıyor. Hepsinden geç.",
		"Güve Kraliçesi ışığa aç. Seni yutmasına izin verme.",
	], "outro": "Halkalar sönmüş ocakların son nefesiymiş. Her birinde bir evin sıcaklığı var.",
	"segs": [["rings", "storm"], ["lanterns", "rings"], ["lanterns", "gates"], ["rings", "chase"], ["storm", "rings"]],
	"len": [520, 560, 600, 640, 580]},
	{"intro": [
		"Soğuk iliklerine işliyor. Burada daha hızlı soğursun.",
		"Buz sütunlarının arasında dar bir geçit var. Aşağı hızlı kaydırıp dal.",
		"Buz sarkıtları düşüyor. İşaretlerin altından çekil.",
		"Soğuk yine peşinde. Bu kez çok yakın.",
		"Buz Devi zirveyi bekliyor. Onu geçersen Kaynak'ın ışığını göreceksin.",
	], "outro": "Zirvedesin. Uzakta kalp gibi atan kırmızı bir ışık var. Soğuk fısıldadı: Ben de bir zamanlar senin gibiydim.",
	"segs": [["gates", "rings"], ["gates"], ["storm", "gates"], ["chase", "gates"], ["gates", "chase"]],
	"len": [540, 580, 620, 660, 600]},
	{"intro": [
		"Burada bir zamanlar insanlar yaşamış. Duvarlar hâlâ isli.",
		"Harabe çöküyor. Düşen taşlara dikkat.",
		"Tapınağın fenerlerini yak. Duvarlarda bir şey yazıyor olabilir.",
		"Yol daralıyor ve Soğuk arkanda. Durma.",
		"Taş Bekçi tapınağın kapısını tutuyor.",
	], "outro": "Tapınağın duvarında yüzlerce küçük alev çizilmiş. Her biri bir Uzun Gece. Hepsinin sonu aynı: Kaynak.",
	"segs": [["lanterns", "gates"], ["storm", "gates"], ["lanterns", "rings"], ["chase", "gates", "storm"], ["gates", "storm"]],
	"len": [560, 600, 640, 680, 620]},
	{"intro": [
		"Toprak sıcak. Kaynak çok yakın.",
		"Kaynak'ın çevresinde her şey bir arada. Dikkatli ol.",
		"Kırmızı ışık bir kalp gibi atıyor. Ama çok zayıf. Neden?",
		"Soğuk son kez karşında.",
		"Kaynak'a son adım. Sönme.",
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
		"final": g == COUNT - 1,
	}


## Zorluk tabanı (metre karşılığı): dünyalar ve bölümler boyunca yavaşça artar
static func base_m(g: int) -> float:
	return float(world_of(g)) * 300.0 + float(index_in_world(g)) * 50.0


static func title(g: int) -> String:
	return "%d-%d" % [world_of(g) + 1, index_in_world(g) + 1]
