## Kusursuz zıplama: alev hızla düşerken, yere çok yakınken (ama değmeden) dokunursan
## küçük bir Kor ödülü. Yere değdikten sonraki kurtarış (kıl payı) sayılmaz.
## Kötüye kullanılmasın diye bekleme süresi ve tur başına üst sınır var.
extends RefCounted

const WINDOW_PX := 70.0      # zeminin bu kadar üstündeyken
const MIN_FALL := 260.0      # en az bu hızla düşüyorken (px/sn)
const COOLDOWN := 1.2        # iki ödül arası en az süre (sn)
const KOR := 2
const MAX_PER_RUN := 15      # tur başına en çok 30 Kor

var count := 0
var _cd := 0.0


func reset() -> void:
	count = 0
	_cd = 0.0


func tick(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)


## Dokunuş anında çağrılır. Kusursuzsa sayacı artırır ve verilecek Kor'u döndürür (yoksa 0).
func check(fire_y: float, floor_y: float, vel_y: float, grounded: bool) -> int:
	if grounded or _cd > 0.0 or count >= MAX_PER_RUN:
		return 0
	var gap := floor_y - fire_y
	if gap < 0.0 or gap > WINDOW_PX or vel_y < MIN_FALL:
		return 0
	count += 1
	_cd = COOLDOWN
	return KOR
