extends RefCounted
## Macera: 7 dünya x 7 bölüm (1.85'te her dünyaya 2 yeni bölüm eklendi). Her bölümün uzunluğu, bölüm akışı (sırayla gelen bölüm türleri),
## açılış hikâye satırı var. Her dünyanın 7. bölümü Bekçi (patron) bölümüdür.
## Bölüm türleri: rings (ocak halkaları), gates (dar geçit), storm (fırtına), chase (Soğuk kovalar),
## lanterns (fener yakma). "boss" bayrağı bölümün ortasında dünyanın Bekçisini getirir.
## 1.88: bölümler uzadı (1. dünya ~40-60 sn, sonrakiler ~60-85 sn) ve akışlar 3-6 olaya çıktı; olaylar
## arasında sakin nefes payı korunur (main._update_level_pace). Bölümün yarısında kayıt alınır (main._check_halfway).

const PER_WORLD := 7
const COUNT := 49
const OLD_PER_WORLD := 5   # 1.84 ve öncesi kayıtlar (yeniden eşleme için)
const FIRST_KOR := 30     # bölümü ilk bitirişte
const STAR_KOR := 10      # her yeni yıldız
const SHARDS := 3         # her bölümde saklı hatıra sayısı

## Her yeni oyun biçimi ilk kez bu bölümde gelir ("YENİ!" yazısıyla tanıtılır).
## Böylece her dünya iki yeni şey getirir; sonraki dünyalar bunları yeni birleşimlerle sınar.
const NEW_AT := {
	1: "lanterns", 2: "gates", 3: "fireflies",
	7: "wind", 8: "updraft", 10: "blooms",
	15: "moving", 17: "zigzag",
	21: "rainband", 23: "moths",
	28: "icefall", 31: "orbs", 36: "vortex",
	# 1.88 yeni engeller (EXTRA_SEGS ile bölüm akışına eklenir)
	11: "mill", 24: "geyser", 32: "pendulum",
	# 1.93 dünyaya özgü engeller (her dünyanın 2. ya da 3. bölümünde; bölüm akışında yer değiştirerek)
	22: "fog", 29: "avalanche", 37: "doors", 38: "bat",
	# 2.02 dünya imzaları: her dünyanın kendi engeli (bölüm akışında ilk olay; sonra 2-3 bölümde yeniden)
	5: "vines", 12: "tumble", 18: "mirror", 25: "gas", 30: "crystal", 35: "saw", 45: "magma",
}

## 1.88: yeni engel bölümleri. Bölümün kendi akışının ("segs") sonuna eklenir; ayrı tutuldu ki
## bölüm uzunlukları ve akışlar ayrıca ayarlanabilsin.
##   mill     yel değirmeni (Bozkır'da tanıtılır)    geyser   su fıskiyesi (Bataklık'ta)
##   pendulum sallanan gülle (Karlı Dağ'da; Harabe'de taş)
const EXTRA_SEGS := {
	11: ["mill"],       # 2-5 rüzgâr ve geçitler + değirmen (YENİ)
	18: ["mill"],       # 3-5
	39: ["mill"],       # 6-5
	43: ["mill"],       # 7-2
	24: ["geyser"],     # 4-4 (YENİ)
	26: ["geyser"],     # 4-6
	30: ["geyser"],     # 5-3 sıcak su kaynakları
	44: ["geyser"],     # 7-3
	32: ["pendulum"],   # 5-5 (YENİ)
	33: ["pendulum"],   # 5-6
	37: ["pendulum"],   # 6-3 taş gülle
	45: ["pendulum"],   # 7-4
}

## Bölüm sürprizleri (1.87): bazı bölümlere tek bir özel kural gelir, bölüm farklı hissettirir.
## Dünya başına en fazla bir tane; 1. dünyada, dünyanın ilk bölümünde, Bekçi bölümünde ve yeni biçim
## tanıtan bölümlerde (NEW_AT) hiç yok.
##   night     : gece, ekran kararır, kor tozları daha çok parlar, bölüm sonu Kor +%20
##   tailwind  : arka rüzgâr, dünya %15 hızlı akar, odun biraz daha sık gelir
##   emberrain : birkaç saniyede bir kısa kor tozu yağmuru, bölüm sonu Kor +%25
##   golden    : altın odunlar daha çok ısıtır, bölüm sonu Kor x1.5
const TWISTS := {
	9: "golden",      # 2-3
	16: "tailwind",   # 3-3
	26: "night",      # 4-6 (1.93: 4-2 zehirli sisi tanıtıyor)
	33: "emberrain",  # 5-6 (1.93: 5-2 çığı tanıtıyor)
	40: "night",      # 6-6 (1.93: 6-3 taş kapıları tanıtıyor)
	44: "golden",     # 7-3
}
## 1.92: bölüm hedef türleri. Her bölüm "sona ulaş" demesin: yaklaşık yarısında bölümün kendi hedefi var.
## 1. dünyanın ilk iki bölümünde ve Bekçi bölümlerinde yok; her tür ilk geldiği bölümde tek satırla tanıtılır
## (bir bölüm en çok bir yeni tür getirir). Hedefler zincir botuyla ölçüldü (tests/tur_test.gd, lv2.gd).
##   survive : süre bölümü; bitiş kapısı yok, geri sayım 0 olunca bölüm biter ("t" saniye)
##   race    : bitişe "t" saniye içinde ulaş (bot süresi +%35); dünya biraz yavaş akar, temiz geçiş ve
##             kor zinciri hızlandırır, darbe yavaşlatır. Süre biterse bölüm geçilmez ("Süre doldu")
##   perfect : "n" temiz geçiş (halka, geçit, fener, engel). Bölüm yine biter; 3. yıldız bu hedefe bağlanır
##   collect : bitişe varmadan "n" kor tozu topla (botun topladığının ~%70'i); eksikse bölüm geçilmez
##   escape  : karanlık bütün bölüm boyunca arkanda; değersen ısın hızla gider
##   coldrun : odun yok, yolda yalnızca kömür ve kor tozu; tam ısıyla başlarsın
const TYPES := {
	4: {"kind": "survive", "t": 45.0},     # 1-5 (tanıtım)
	5: {"kind": "perfect", "n": 9},        # 1-6 (tanıtım)
	12: {"kind": "race", "t": 104.0},      # 2-6 (tanıtım)
	14: {"kind": "collect", "n": 50},      # 3-1 (tanıtım)
	18: {"kind": "perfect", "n": 9},       # 3-5
	19: {"kind": "survive", "t": 60.0},    # 3-6
	25: {"kind": "escape"},                # 4-5 (tanıtım)
	26: {"kind": "race", "t": 102.0},      # 4-6
	30: {"kind": "coldrun"},               # 5-3 (tanıtım)
	33: {"kind": "perfect", "n": 6},       # 5-6
	35: {"kind": "collect", "n": 29},      # 6-1
	38: {"kind": "race", "t": 125.0},      # 6-4
	39: {"kind": "escape"},                # 6-5
	40: {"kind": "survive", "t": 65.0},    # 6-6
	42: {"kind": "collect", "n": 37},      # 7-1
	43: {"kind": "coldrun"},               # 7-2
	45: {"kind": "perfect", "n": 6},       # 7-4
	46: {"kind": "escape"},                # 7-5
	47: {"kind": "race", "t": 119.0},      # 7-6
}
## 1.96: bölümler %20 kısa ("bir daha dene" hissi). Olay sayısı aynı, aralar sıkışır; süre hedefleri
## de aynı oranda kısalır, kor toplama hedefleri %15 azalır (yoğunluk biraz artar)
const LEN_SCALE := 0.8
const COLLECT_SCALE := 0.85
const TYPE_DEFAULTS := {"survive": {"t": 50.0}, "race": {"t": 90.0}, "perfect": {"n": 8}, "collect": {"n": 40}, "escape": {}, "coldrun": {}}
## Kısa ad (HUD satırı ve tanıtım yazısı)
const TYPE_NAMES := {"survive": "Hayatta kal", "race": "Zamana karşı", "perfect": "Kusursuz geçiş",
	"collect": "Kor topla", "escape": "Kaçış", "coldrun": "Sınırlı ısı"}

const TWIST_KOR := {"night": 0.2, "tailwind": 0.0, "emberrain": 0.25, "golden": 0.5}

const WORLDS := [
	{"intro": [
		"Sen son kıvılcımsın. Sönmemek için yoldaki odunları yak. Güneş Ocağı çok uzakta, yola çık.",
		"Ormanda eski fenerler var. Onlara değ, yansınlar; yanan her fener seni de ısıtır.",
		"Sönmüş evlerin son sıcaklığı havada halka olup kalmış. Halkaların içinden geç, ısın.",
		"Soğuk seni fark etti ve arkandan geliyor. Durma, ileri kaç!",
		"Fenerler ve halkalar bir arada. Önce fenerleri yak, sonra halkalardan geç.",
		"Ormanın derinliğinde sarmaşıklar sarkıyor. Aralarındaki boşluktan geç, fenerleri yak.",
		"Ormanın bekçisi Kara Baykuş yolunu kesiyor. 16 saniye dayan.",
	], "outro": "Ormanı geçtin. Bir ağacın kabuğunda yanık bir iz gördün: senden önce de bir kıvılcım buradan geçmiş.",
	# İlk 10 bölüm ayrı ayrı tasarlandı (her biri tek bir şey öğretir ya da sınar):
	#   1-1 kontrol (engel yok)  1-2 enerji: fenerlerle ısın  1-3 ilk engel: kaya geçidi
	#   1-4 hareketli tehlike: Soğuk kovalıyor  1-5 ustalık + bekçi
	"segs": [["rings", "rings"], ["lanterns", "rings", "lanterns"], ["gates", "rings", "gates"], ["fireflies", "chase", "rings"], ["lanterns", "rings", "gates"], ["vines", "lanterns", "vines"], ["fireflies", "gates"]],
	"len": [300, 400, 440, 480, 440, 470, 500],
	"goal3": [{"kind": "hits", "n": 1}, {"kind": "collect", "n": 32}, {"kind": "hits", "n": 1}, {"kind": "flow", "n": 10}, {"kind": "collect", "n": 35}, {"kind": "hits", "n": 1}, {"kind": "hits", "n": 1}]},
	{"intro": [
		"Orman bitti, açık bozkır başladı. Rüzgâr seni savurur, dikkat et.",
		"Yerden yükselen sıcak hava seni yukarı taşır. İçinden geçip ısın.",
		"Bozkırda terk edilmiş bir han var. Fenerlerini yak, yolunu aydınlat.",
		"Fırtına geliyor. Engeller sıklaşacak, dayan.",
		"Rüzgâr kaya geçitlerinin arasında esiyor. Savrulmadan boşluğu bul.",
		"Rüzgâr kuru ot yumaklarını yuvarlıyor. Onları yakala: tutuşur ve seni ısıtır.",
		"Bozkırın bekçisi Toz Hortumu yolu kapattı. 16 saniye dayan.",
	], "outro": "Hanın duvarında küçük bir alev resmi vardı. Senden önceki kıvılcım burada da durmuş.",
	#   2-1 yeni biyom: rüzgâr  2-2 gizli rota: sıcak hava seni tepedeki altın rotaya taşır
	#   2-3 karışık: fener + geçit  2-4 zor: fırtına, hiç hasar alma  2-5 final: bekçi ve özel ödül
	"segs": [["wind", "rings", "gates"], ["updraft", "lanterns", "updraft"], ["lanterns", "vines", "wind", "rings"], ["blooms", "wind", "gates", "blooms"], ["wind", "gates", "updraft", "gates"], ["tumble", "updraft", "tumble", "wind"], ["updraft", "gates", "wind"]],
	"len": [520, 560, 580, 620, 600, 610, 600],
	"goal3": [{"kind": "hits", "n": 1}, {"kind": "collect", "n": 50}, {"kind": "flow", "n": 12}, {"kind": "nohit", "n": 0}, {"kind": "skim", "n": 3}, {"kind": "collect", "n": 55}, {"kind": "hits", "n": 1}]},
	{"intro": [
		"Çöle girdin. Burada odun az, bulduğun her parçayı yak.",
		"Kum taşından sütunlar yükseliyor. Aralarındaki parlayan boşluktan geç; aşağı hızlı kaydırırsan dalarsın.",
		"Kumun üstünde sönmüş ocakların halkaları parlıyor. İçlerinden geç, ısın.",
		"Kum fırtınası! Önünü zor görüyorsun, dikkatli ol.",
		"Kumun üstünde eski bronz aynalar parlıyor. Işın düşen şeritten hemen çık.",
		"Sıcak hava seni yukarı atıyor, zikzak geçitler bekliyor. Ritmi bul.",
		"Çölün bekçisi Kum Solucanı uyandı. 16 saniye dayan.",
	], "outro": "Bir taşa oyulmuş resim buldun: bir kıvılcım büyük bir ocağa giriyor ve gökte güneş doğuyor.",
	"segs": [["tumble", "rings", "blooms", "gates"], ["moving", "rings", "updraft", "moving"], ["rings", "moving", "wind", "moving"], ["zigzag", "blooms", "moving", "rings", "zigzag"], ["mirror", "moving", "blooms", "mirror"], ["updraft", "zigzag", "mirror", "tumble"], ["moving", "rings", "zigzag"]],
	"len": [600, 630, 660, 690, 670, 680, 640]},
	{"intro": [
		"Bataklığa geldin. Yağmur seni hızla söndürür, altında oyalanma.",
		"Sis çöktü, önünü göremiyorsun. Ateş böceklerinin ışığını izle.",
		"Güveler ışığına üşüşüyor. Sütunların arasından geçerken onlardan kaç.",
		"Yağmur yine bastırdı ve geçitler kayıyor. Kuru boşlukları kolla.",
		"Bataklıktan gaz kabarcıkları yükseliyor. Yaklaşınca patlarlar, hizalarından uzak geç.",
		"Güveler halkaların çevresinde dolaşıyor. Halkalardan geç, güvelerden kaç.",
		"Bataklığın bekçisi Güve Kraliçesi ışığa aç. 16 saniye dayan.",
	], "outro": "Halkaların her biri sönmüş bir evin son sıcaklığıymış. Hepsi Güneş Ocağı'na doğru akıyor.",
	"segs": [["rainband", "rings", "fireflies", "rainband"], ["fog", "fireflies", "rainband", "gates"], ["moths", "gates", "rainband", "rings", "moths"], ["rainband", "moving", "fireflies", "zigzag", "rainband"], ["gas", "fireflies", "rainband", "gas", "lanterns"], ["moths", "rings", "gas", "fog", "zigzag"], ["moths", "rainband", "zigzag"]],
	"len": [640, 670, 700, 740, 720, 730, 680]},
	{"intro": [
		"Karlı dağlara çıktın. Burada çok daha hızlı soğursun.",
		"Buz sütunlarının arasında dar bir geçit var. Aşağı hızlı kaydırıp dal.",
		"Buz kristalleri havada süzülüyor. Parlayınca dalga yayar, çemberin dışından geç.",
		"Soğuk yine arkanda, bu kez çok yakın. Durma!",
		"Buz sarkıtları eski fenerlerin üstünde sallanıyor. Fenerleri yak, sarkıtlardan kaç.",
		"Sıcak hava seni zirveye taşıyor ama buz düşüyor ve geçitler zikzak.",
		"Dağın bekçisi Buz Devi zirvede bekliyor. 16 saniye dayan.",
	], "outro": "Zirveye çıktın. Uzakta, dağların ardında kırmızı bir ışık var: Güneş Ocağı! Artık çok uzak değil.",
	"segs": [["icefall", "rings", "gates", "updraft", "icefall"], ["avalanche", "updraft", "rings", "icefall", "gates"], ["crystal", "moving", "lanterns", "crystal", "zigzag"], ["orbs", "chase", "icefall", "orbs", "moving"], ["icefall", "lanterns", "orbs", "rings", "zigzag"], ["updraft", "icefall", "zigzag", "crystal", "avalanche"], ["icefall", "orbs", "chase"]],
	"len": [680, 710, 740, 780, 750, 770, 720]},
	{"intro": [
		"Eski bir kentin yıkıntılarındasın. Raylarda döner bıçaklar inip çıkıyor, boş kalan ucu bul.",
		"Harabede güveler uçuşuyor, taş kapılar kayıyor. Zamanlamana dikkat et.",
		"Tapınağın derinliğinde kor yumakları patlıyor. Hepsini kap, sonra zikzak geçitten geç.",
		"Yol daralıyor ve Soğuk arkanda. Durma!",
		"Harabenin ortasında kül girdabı dönüyor. Halkalardan geç, girdaba kapılma.",
		"Kor yumakları, kayan kapılar ve güveler. Harabenin en zor yolu.",
		"Harabenin bekçisi Taş Bekçi tapınağın kapısında. 16 saniye dayan.",
	], "outro": "Tapınağın duvarında yüzlerce küçük alev çizilmiş. Her biri ayrı bir Uzun Gece. Hepsinin yolu aynı yerde bitiyor: Güneş Ocağı.",
	"segs": [["saw", "lanterns", "orbs", "rings", "saw"], ["vortex", "moving", "rings", "vortex", "zigzag"], ["doors", "zigzag", "lanterns", "moths", "orbs"], ["bat", "chase", "vortex", "zigzag"], ["vortex", "rings", "orbs", "doors", "vortex"], ["orbs", "moving", "moths", "bat", "saw"], ["moving", "vortex", "moths"]],
	"len": [750, 780, 810, 840, 810, 830, 780]},
	{"intro": [
		"Toprak ısınmaya başladı. Güneş Ocağı artık çok yakın.",
		"Güneş Ocağı'nın çevresinde bütün tehlikeler bir arada. Dikkatli ol.",
		"Güneş Ocağı'nın içinde çok zayıf bir ışık titriyor. Acele et!",
		"Ocağın eteğinde toprak çatlıyor. Kızaran çatlaktan cüruf topu fırlar, yayından uzak dur.",
		"Güneş Ocağı'nın kapısında girdap ve buz bir arada. Halkalardan ısın.",
		"Soğuk son bir kez peşinde. Zikzak geçitlerden geç, kor yumaklarını kap.",
		"Ayaz, Güneş Ocağı'nın önünde seni bekliyor. Güneş parçalarıyla onu yen!",
	], "outro": "",
	"segs": [["wind", "vines", "saw", "orbs", "rainband"], ["zigzag", "tumble", "lanterns", "vortex", "gates"], ["rainband", "mirror", "orbs", "bat", "icefall"], ["magma", "avalanche", "zigzag", "orbs", "magma", "rainband"], ["vortex", "icefall", "rings", "doors", "gas", "magma"], ["chase", "zigzag", "orbs", "crystal", "magma", "fog"], ["moving", "rings", "moths", "icefall"]],
	"len": [810, 850, 880, 920, 890, 910, 900]},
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
		"segs": segs_of(g),
		"len": roundf(float(w["len"][i]) * LEN_SCALE),
		"boss": i == PER_WORLD - 1,
		"calm": g == 0,          # 1-1: engel yok, yalnızca kontrolü öğren
		"secret": g == 8,        # 2-2: gizli yüksek rota
		"bonus": 100 if g == 13 else 0,  # 2-7: ikinci dünyanın finali, özel ödül
		"final": g == COUNT - 1,
		"new": NEW_AT.get(g, ""),
		"twist": twist(g),
		"type": type_of(g),
	}


## Bölüm akışı: dünyanın kendi listesi + EXTRA_SEGS eklentileri (yeni bir dizi döner)
static func segs_of(g: int) -> Array:
	var lst: Array = (WORLDS[world_of(g)]["segs"][index_in_world(g)] as Array).duplicate()
	for k in EXTRA_SEGS.get(g, []):
		if not lst.has(k):
			# Tanıtıldığı bölümde yeni engel ilk olay olur (YENİ! afişi en başta)
			if str(NEW_AT.get(g, "")) == k:
				lst.push_front(k)
			else:
				lst.append(k)
	return lst


## 2.02: bölümün öne çıkan biçimleri (akıştaki farklı türler, sıralı). Her bölümün birleşimi ayrı;
## art arda iki bölüm aynı birleşimi taşımaz (tests/yeniengel_test.gd)
static func featured(g: int) -> Array:
	var out: Array = []
	for k in segs_of(g):
		if not out.has(k):
			out.append(k)
	out.sort()
	return out


## Bölümün hedef türü: {"kind": ..., hedef değerleri}; düz bölümde boş sözlük
static func type_of(g: int) -> Dictionary:
	if not TYPES.has(g):
		return {}
	var d: Dictionary = (TYPE_DEFAULTS.get(str(TYPES[g]["kind"]), {}) as Dictionary).duplicate()
	for k in TYPES[g]:
		var v = TYPES[g][k]
		if (v is float or v is int) and float(v) <= 0.0:
			continue   # 0: varsayılan
		d[k] = v
	if d.has("t"):
		d["t"] = roundf(float(d["t"]) * LEN_SCALE)
	if str(d.get("kind", "")) == "collect" and d.has("n"):
		d["n"] = int(roundf(float(d["n"]) * COLLECT_SCALE))
	return d


static func type_kind(g: int) -> String:
	return str(TYPES[g]["kind"]) if TYPES.has(g) else ""


## Türün tanıtıldığı (ilk geldiği) bölüm
static func type_first(kind: String) -> int:
	var best := -1
	for g in TYPES:
		if str(TYPES[g]["kind"]) == kind and (best < 0 or int(g) < best):
			best = int(g)
	return best


static func twist(g: int) -> String:
	return str(TWISTS.get(g, ""))


## Zorluk tabanı (metre karşılığı): dünyalar ve bölümler boyunca yavaşça artar
static func base_m(g: int) -> float:
	return float(world_of(g)) * 300.0 + float(index_in_world(g)) * 40.0


## Üçüncü yıldızın hedefi bölümden bölüme değişir:
##   hits    : en fazla 1 hasar (varsayılan)
##   collect : n kor tozu topla (her dünyanın 2. bölümü)
##   flow    : n'lik kor tozu zinciri yap (4. bölüm)
##   nohit   : hiç hasar alma (4. dünyadan sonra 3. bölüm)
##   skim    : n kıl payı (engeli değmeden sıyır; 3. bölüm, 2-5)
##   tier    : ALEV kademesinde (ısı %70+) toplam n sn kal (5. bölüm)
##   blaze   : Alev Koşusunda n kor tozu topla (6. bölüm)
## Kayıtlı yıldızların anlamı değişmez (bit 4 = üçüncü hedef); yalnız henüz kazanılmamış hedef değişebilir.
static func goal3(g: int) -> Dictionary:
	var w := world_of(g)
	var i := index_in_world(g)
	var wd: Dictionary = WORLDS[w]
	if wd.has("goal3"):
		var g3: Dictionary = (wd["goal3"][i] as Dictionary).duplicate()
		if str(g3.get("kind", "")) == "collect":
			g3["n"] = int(roundf(float(g3["n"]) * COLLECT_SCALE))
		return g3
	if i == 1:
		# Toplama hedefi bölüm uzunluğuyla ölçeklenir (1.88: bölümler uzadı)
		return {"kind": "collect", "n": int(roundf(float(wd["len"][i]) * (0.08 + 0.01 * float(w)) * COLLECT_SCALE))}
	if i == 2:
		return {"kind": "skim", "n": 3 + (w >> 1)}   # w 2..6 -> 4..6 (bot 0-3 sıyırdı; insan için ulaşılabilir)
	if i == 3:
		return {"kind": "flow", "n": 12 + w * 2}
	if i == 4:
		return {"kind": "tier", "n": 10 + w * 2}
	if i == 5:
		return {"kind": "blaze", "n": 14 + w * 2}
	return {"kind": "hits", "n": 1}


static func title(g: int) -> String:
	return "%d-%d" % [world_of(g) + 1, index_in_world(g) + 1]


## 1.84 ve öncesi kayıt dizini (dünya başına 5 bölüm) -> yeni dizin (dünya başına 7, Bekçi sonda)
static func remap_old(old_g: int) -> int:
	var w := old_g / OLD_PER_WORLD
	var i := old_g % OLD_PER_WORLD
	return w * PER_WORLD + (i if i < OLD_PER_WORLD - 1 else PER_WORLD - 1)
