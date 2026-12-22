extends RefCounted
## Ödül hissi kuralları (yalnızca hesap; çizim rare_kor.gd'de, bağlantılar main.gd'de):
## - seri kademeleri: 2/3/5/10'luk seride kısa adlı bir etiket ve yükselen çan
## - nadir kor (+25) ve efsanevi kor (+100): bölüm başına yaklaşık bir nadir, 8 bölümde bir efsanevi
## - riskli rota: 2. dünyadan itibaren bölüm başına en çok bir kez, tehlikeli bir kenardan geçen kısa altın dizi

const TIERS := [[2, "Alev zinciri"], [3, "Kor ustası"], [5, "Ateş fırtınası"], [10, "Güneş öfkesi"]]
const TIER_COLS := [Color(1.0, 0.8, 0.45), Color(1.0, 0.66, 0.3), Color(1.0, 0.5, 0.22), Color(1.0, 0.93, 0.5)]
## play_combo adımı: kademe yükseldikçe çan bir perde daha tizleşir
const TIER_STEP := [4, 6, 8, 10]

const NONE := 0
const RARE := 1
const LEGEND := 2
const RARE_KOR := 25
const LEGEND_KOR := 100
const LEGEND_CHANCE := 0.125   # ~8 bölümde bir
const RARE_CHANCE := 0.8       # bölümlerin çoğunda bir nadir kor
## Serbest uçuşta "bir bölüm" kadar yol: bu aralıkla bir kez zar atılır
const FREE_GAP_MIN := 380.0
const FREE_GAP_MAX := 560.0

const RISKY_MIN_WORLD := 1     # 0 tabanlı dünya sırası: 2. dünyadan itibaren
const RISKY_CHANCE := 0.5      # uygun bölümlerin yarısında, tek bir riskli rota
const RISKY_DOTS_MIN := 5
const RISKY_DOTS_MAX := 7


## Seriye denk gelen kademe (yoksa -1)
static func tier_of(combo: int) -> int:
	var t := -1
	for i in TIERS.size():
		if combo >= int(TIERS[i][0]):
			t = i
	return t


static func tier_name(i: int) -> String:
	return str(TIERS[i][1]) if i >= 0 and i < TIERS.size() else ""


## Seri prev'den combo'ya çıkarken yeni bir kademeye girildiyse o kademe, değilse -1
static func tier_up(prev: int, combo: int) -> int:
	var a := tier_of(prev)
	var b := tier_of(combo)
	return b if b > a else -1


## Bir bölüm (ya da serbest uçuşta bir aralık) için özel kor: r in [0, 1)
static func roll_special(r: float) -> int:
	if r < LEGEND_CHANCE:
		return LEGEND
	if r < LEGEND_CHANCE + RARE_CHANCE:
		return RARE
	return NONE


static func value(kind: int) -> int:
	return LEGEND_KOR if kind == LEGEND else (RARE_KOR if kind == RARE else 0)


static func card_name(kind: int) -> String:
	return "Efsanevi kor" if kind == LEGEND else "Nadir kor"


## Riskli rota bu bölümde kurulabilir mi (bölüm başında bir kez sorulur)
static func risky_allowed(level_mode: bool, world: int, boss: bool) -> bool:
	return level_mode and world >= RISKY_MIN_WORLD and not boss


## Bölüm başı kararı: riskli rota istenecek mi
static func risky_roll(level_mode: bool, world: int, boss: bool, r: float) -> bool:
	return risky_allowed(level_mode, world, boss) and r < RISKY_CHANCE
