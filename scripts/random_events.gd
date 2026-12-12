## Rastgele tur olayları: her turda farklı bir şey olsun diye 150 m'den sonra,
## 35-55 saniyede bir aşağıdakilerden biri (art arda aynısı gelmez):
##  meteor   - gökten 5 meteor yakıtı düşer (bol ısı, her biri +1 Kor)
##  swarm    - ateş böceği sürüsü gelir, 6 sn mıknatıs: böcekler sana akar
##  chest    - gizemli sandık: Kor, alev seli ya da koruma çıkar
##  darkness - karanlık dalgası: 7 sn görüş azalır
## Ne zaman olacağına bu dosya karar verir; nesneleri main.gd üretir (_start_random_event).
extends RefCounted

const START_M := 150.0
const EVENTS := ["meteor", "swarm", "chest", "darkness"]
const TITLES := {
	"meteor": "Meteor yağmuru!\nMavi taşları yakala: bol ısı ve Kor",
	"swarm": "Ateş böceği sürüsü!\nKısa süre hepsi sana akıyor",
	"chest": "Gizemli sandık!\nİçinden ne çıkacağı belli olmaz",
	"darkness": "Karanlık dalgası!\nGörüş azaldı, ateşine güven",
}
const DARK_LEN := 7.0
const CHEST_REWARDS := ["kor", "fever", "shield"]

var timer := 40.0
var last := ""
var dark_t := 0.0
var count := 0


func reset() -> void:
	timer = randf_range(30.0, 45.0)
	last = ""
	dark_t = 0.0
	count = 0


## Her karede çağrılır. Olay zamanı geldiyse adını döndürür, yoksa "".
## busy: başka bir olay (biyom olayı, kovalamaca, ruh, final) sürüyorsa true
func update(delta: float, meters: float, busy: bool) -> String:
	dark_t = maxf(0.0, dark_t - delta)
	if meters < START_M:
		return ""
	timer -= delta
	if timer > 0.0:
		return ""
	if busy:
		timer = 5.0  # uygun ana ertele
		return ""
	timer = randf_range(35.0, 55.0)
	var pool: Array = EVENTS.duplicate()
	pool.erase(last)
	last = pool[randi() % pool.size()]
	count += 1
	if last == "darkness":
		dark_t = DARK_LEN
	return last


## Karanlık dalgası sırasında ekrana eklenecek karanlık (0..0.35), başta ve sonda yumuşak
func dark_add() -> float:
	if dark_t <= 0.0:
		return 0.0
	var k := minf(1.0, minf(DARK_LEN - dark_t, dark_t) / 0.8)
	return 0.35 * k


static func pick_chest_reward() -> String:
	return CHEST_REWARDS[randi() % CHEST_REWARDS.size()]
