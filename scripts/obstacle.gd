extends Node2D
## 1.88 yeni engeller (bölüm türleri). Hepsi önceden haber verir, ritimlidir ve her birinin
## görünen bir güvenli yolu vardır:
##  GEYSER   su fıskiyesi: yer kabarır, çizgi suyun çıkacağı yüksekliği gösterir (0,8 sn), sonra
##           yerden su sütunu fışkırır. Güvenli yol: çizginin üstü ya da su inmişken altı.
##  PENDULUM sallanan gülle (buz; Harabe'de taş): tavana zincirli, sabit ritimle sallanır. Yolu
##           noktalı yay olarak görünür. Güvenli yol: en alçak noktanın altı ya da gülle uzaktayken.
##  MILL     yel değirmeni: kulesi yere oturur, dört kanadı yavaşça döner. Güvenli yol: kanatların
##           üstü; cesur olan dönen kanatların arasından süzülür (kıl payı ödülü).
## 1.93 dünyaya özgü engeller (her biri kendi dünyasında tanıtılır):
##  FOG       zehirli sis kümesi (Bataklık): ekranın üst ya da alt yarısını kaplayan yeşil sis. İçindeyken
##            görüş kararır ve ısı yavaşça erir; sisin dışındaki açık şeritte uçan etkilenmez.
##  AVALANCHE çığ (Karlı Dağ): sağ üstte gürültü ve kar tozu (1,5 sn), işaretli sığınak şeridi parlar;
##            sonra kar dalgası ekranı sağdan sola süpürür. Sığınak şeridinde kalan etkilenmez.
##  DOORS     taş kapılar (Harabe): sütunda üst ve alt iki açıklık; ritimle biri kapanır, öbürü açılır (hep
##            biri açık). Değişmeden önce rünler dolar (görünür yüklenme); kapalı açıklığı enerji ışını doldurur.
##  BAT       kül yarasası (4. dünyadan sonra): sağ kenarda çığlık atar (0,9 sn), sonra alevin
##            yüksekliğini gecikmeyle izleyerek yaklaşır; 4 sn sonra ya da alevi geçince vazgeçer.
## main.gd kaydırır, çarpışmada ısı düşer; bu düğüm yalnızca konum, zaman ve çizimi tutar.
## Çığ ve yarasa ekran uzayında kendi hızıyla hareket eder (main kaydırmaz, bkz. screen_space()).

enum Kind { GEYSER, PENDULUM, MILL, FOG, AVALANCHE, DOORS, BAT }

# --- Fıskiye
const GEYSER_W := 76.0       # su sütunu genişliği
const GEYSER_WARN := 0.8     # kabarma (uyarı) süresi
const GEYSER_RISE := 0.12    # su bu sürede tepeye çıkar
const GEYSER_UP := 0.85      # tepede kalma
const GEYSER_FALL := 0.35    # geri çekilme (hâlâ ıslatır)
const GEYSER_REST := 1.1     # iki fışkırma arası sessizlik
# --- Gülle
const BALL_R := 40.0
const SWING_A := 0.52        # en büyük açı (radyan)
# --- Değirmen
const BLADE_HW := 26.0       # yelken yarı genişliği (çizim)
const HUB_R := 30.0

const MAX_DT := 1.0 / 20.0   # main._process ile aynı kare sınırı
# --- Zehirli sis
const FOG_W := 520.0         # sis kümesinin genişliği
# --- Çığ
const AV_WARN := 1.5         # gürültü + sığınak işareti
const AV_SPEED := 1050.0     # kar dalgasının ekrandaki hızı (px/sn)
const AV_THICK := 280.0      # dalga gövdesinin kalınlığı (çarpışma)
# --- Taş kapılar: sütunda iki açıklık (üst/alt); ritimle biri kapanır, diğeri açılır. Hep biri açık.
const DOOR_W := 74.0
const DOOR_HOLD := 1.25      # bir açıklık açık, diğeri kapalı bekler
const DOOR_CHARGE := 0.8     # rünler dolar: kapanacak açıklıkta kırmızı ışın yüklenir, açılacakta altın
const DOOR_SWITCH := 0.5     # yer değiştirme (önce kapalı olan açılır, sonra açık olan kapanır)
# --- Kül yarasası
const BAT_SCREECH := 0.9
const BAT_CHASE := 4.0
const BAT_VX := 170.0        # ekranda sola yaklaşma hızı
const BAT_VY := 240.0        # dikey izleme hız sınırı (alev bundan hızlı kaçabilir)
const BAT_LAG := 2.2         # dikey izleme yumuşaklığı (1/sn)
const BAT_R := 26.0


var kind: Kind = Kind.GEYSER
var used := false            # bu engel alevi bir kez vurdu
var passed := false          # alev geçti (bölüm derecesi için bir kez sayılır)
var near := false            # değirmen: alev kanat çemberinin içinden geçti
var stone := false           # gülle taş görünümlü (Harabe)
var ground := 1170.0
var top_y := 600.0           # fıskiye: suyun ulaşacağı yükseklik (dünya y)
var erupt_at := 1.0          # fıskiye: ilk fışkırma (doğuştan saniye)
var length := 600.0          # gülle zinciri / değirmen kanat boyu
var omega := 2.2             # gülle açısal hızı ya da değirmen dönüş hızı
var phase := 0.0
var _t := 0.0
var _hit_fx := 0.0
var _seeds := PackedFloat32Array()
# 1.93 dünya engelleri
var band_top := 0.0          # sis / çığ sığınağı / kapı boşluğu üst kenarı (dünya y)
var band_bot := 0.0          # alt kenarı
var play_top := 150.0
var view_w := 720.0
var inside_k := 0.0          # sis: alev içinde (yumuşatılmış, çizim ve karartma)
var open_h := 360.0          # kapı: açıkken boşluk
var gap_y := 600.0           # kapı: boşluk merkezi
var target := Vector2.ZERO   # yarasa: alevin konumu (main her kare verir)
var bat_y := 0.0
var gave_up := false
var _chase_t := 0.0
var _screeched := false
const FxTex := preload("res://scripts/fx_tex.gd")
## Grafik kalitesi (0 düşük: süs ayrıntıları azalır)
var _q := 2


func _ready() -> void:
	_q = FxTex.quality(self)


func setup_fog(x: float, top: float, bot: float, ground_y: float, ptop: float) -> void:
	kind = Kind.FOG
	position = Vector2(x, 0.0)
	band_top = top
	band_bot = bot
	ground = ground_y
	play_top = ptop
	_make_seeds(40)


## Çığ: ekran uzayında. gap: sığınak şeridi (üst, alt; dünya y). vw: ekran genişliği
func setup_avalanche(vw: float, gtop: float, gbot: float, ground_y: float, ptop: float) -> void:
	kind = Kind.AVALANCHE
	view_w = vw
	band_top = gtop
	band_bot = gbot
	ground = ground_y
	play_top = ptop
	position = Vector2(vw + 40.0, 0.0)
	_make_seeds(40)


## Taş kapı: gy = iki açıklığın ortası, gap = açıklık yüksekliği, cyc0 = doğuşta döngünün neresinde (sn)
func setup_doors(x: float, gy: float, gap: float, ground_y: float, ptop: float, cyc0: float) -> void:
	kind = Kind.DOORS
	position = Vector2(x, 0.0)
	gap_y = gy
	open_h = gap
	ground = ground_y
	play_top = ptop
	phase = cyc0
	_make_seeds(16)


## Yarasa: ekran uzayında; sağ kenarda belirir
func setup_bat(vw: float, y: float, ground_y: float, ptop: float) -> void:
	kind = Kind.BAT
	view_w = vw
	ground = ground_y
	play_top = ptop
	bat_y = y
	position = Vector2(vw - 90.0, y)
	_make_seeds(12)


func setup_geyser(x: float, ground_y: float, top: float, first_erupt: float) -> void:
	kind = Kind.GEYSER
	position = Vector2(x, ground_y)
	ground = ground_y
	top_y = top
	erupt_at = maxf(GEYSER_WARN + 0.1, first_erupt)
	_make_seeds(24)


## Gülle: düğümün yeri asma noktasıdır (tavanda)
func setup_pendulum(x: float, anchor_y: float, len_px: float, w: float, ph: float, is_stone: bool) -> void:
	kind = Kind.PENDULUM
	position = Vector2(x, anchor_y)
	length = len_px
	omega = w
	phase = ph
	stone = is_stone
	_make_seeds(12)


## Değirmen: düğümün yeri göbektir; kule göbekten yere iner
func setup_mill(x: float, hub_y: float, ground_y: float, blade: float, w: float) -> void:
	kind = Kind.MILL
	position = Vector2(x, hub_y)
	ground = ground_y
	length = blade
	omega = w
	phase = randf() * TAU
	_make_seeds(16)


func _make_seeds(n: int) -> void:
	_seeds.clear()
	for i in n:
		_seeds.append(randf())


func _process(delta: float) -> void:
	# 1.92: ana döngüyle aynı kare sınırı. Yoksa düşük fps'te ya da takılan karede engelin saati
	# dünyadan hızlı akar (fıskiye uyarısı kısalır, gülle zıplar)
	delta = minf(delta, MAX_DT)
	_t += delta
	_hit_fx = maxf(0.0, _hit_fx - delta * 2.0)
	step(delta)
	queue_redraw()


## Ekran uzayındaki engellerin kendi hareketi (çığ, yarasa). _process çağırır; test elle çağırabilir.
func step(delta: float) -> void:
	match kind:
		Kind.AVALANCHE:
			position.x = av_front()
		Kind.BAT:
			_step_bat(delta)


## main bu engeli dünyayla birlikte kaydırmaz
func screen_space() -> bool:
	return kind == Kind.AVALANCHE or kind == Kind.BAT


## Engel işini bitirdi, silinebilir (ekran uzayındakiler için)
func finished() -> bool:
	match kind:
		Kind.AVALANCHE:
			return av_front() + AV_THICK + 160.0 < -60.0
		Kind.BAT:
			return gave_up and (position.y < -80.0 or position.x > view_w + 120.0)
	return false


func flash_hit() -> void:
	_hit_fx = 1.0


# ------------------------------------------------------------ fıskiye zamanı

func _cycle() -> float:
	return GEYSER_WARN + GEYSER_RISE + GEYSER_UP + GEYSER_FALL + GEYSER_REST


## Döngüdeki yer: 0 = sessiz, 1 = uyarı, 2 = fışkırma (yükselme + tepe + çekilme)
## İkinci değer evrenin içindeki saniye.
func geyser_state() -> Array:
	var first_warn := erupt_at - GEYSER_WARN
	if _t < first_warn:
		return [0, _t]
	var c := fposmod(_t - first_warn, _cycle())
	if c < GEYSER_WARN:
		return [1, c]
	c -= GEYSER_WARN
	if c < GEYSER_RISE + GEYSER_UP + GEYSER_FALL:
		return [2, c]
	return [0, c]


## Su sütununun şu anki tepe yüksekliği (dünya y). Su yoksa zemin.
func water_top() -> float:
	var st := geyser_state()
	if int(st[0]) != 2:
		return ground
	var c: float = st[1]
	var full := ground - top_y
	var k := 1.0
	if c < GEYSER_RISE:
		k = c / GEYSER_RISE
		k = 1.0 - (1.0 - k) * (1.0 - k)
	elif c > GEYSER_RISE + GEYSER_UP:
		k = 1.0 - (c - GEYSER_RISE - GEYSER_UP) / GEYSER_FALL
	return ground - full * clampf(k, 0.0, 1.0)


## Uyarı ilerlemesi 0..1 (çizim ve ses için)
func warn_k() -> float:
	var st := geyser_state()
	return float(st[1]) / GEYSER_WARN if int(st[0]) == 1 else 0.0


# ------------------------------------------------------------ gülle

func swing_angle() -> float:
	return SWING_A * sin(_t * omega + phase)


## Güllenin yeri (dünya koordinatı)
func ball_pos() -> Vector2:
	var a := swing_angle()
	return position + Vector2(sin(a), cos(a)) * length


func ball_vel() -> Vector2:
	var a := swing_angle()
	var da := SWING_A * omega * cos(_t * omega + phase)
	return Vector2(cos(a), -sin(a)) * length * da


## Güllenin ulaşabildiği en alçak nokta (gülle altı, dünya y)
func lowest_y() -> float:
	return position.y + length + BALL_R


func reach_x() -> float:
	return length * sin(SWING_A) + BALL_R


# ------------------------------------------------------------ değirmen

func blade_angle(i: int) -> float:
	return phase + _t * omega + TAU * i / 4.0


## Kanatların en üst noktası (dünya y)
func mill_top() -> float:
	return position.y - length - BLADE_HW


# ------------------------------------------------------------ sis

## Alevin sise girme derinliği 0..1 (kenarda 0, 40 px içeride 1). Isı kaybı buna göre.
func fog_depth(p: Vector2) -> float:
	var dx := FOG_W * 0.5 - absf(p.x - position.x)
	var dy := minf(p.y - band_top, band_bot - p.y)
	return clampf(minf(dx, dy) / 40.0, 0.0, 1.0)


# ------------------------------------------------------------ çığ

## Kar dalgasının ön kenarı (ekran x). Uyarıda sağ kenarın dışında bekler.
func av_front() -> float:
	if _t < AV_WARN:
		return view_w + 40.0
	return view_w + 40.0 - (_t - AV_WARN) * AV_SPEED


func av_warn_k() -> float:
	return clampf(_t / AV_WARN, 0.0, 1.0)


# ------------------------------------------------------------ taş kapılar

func door_cycle() -> float:
	return 2.0 * (DOOR_HOLD + DOOR_CHARGE + DOOR_SWITCH)


## [hangi açıklık şimdi açık (0 üst, 1 alt), yarım döngü içindeki sn]
func _door_half() -> Array:
	var c := fposmod(_t + phase, door_cycle())
	var half := door_cycle() * 0.5
	return [0 if c < half else 1, fposmod(c, half)]


## Açıklığın açıklık oranı 0..1 (i: 0 üst, 1 alt)
func door_open_k(i: int) -> float:
	var h := _door_half()
	var cur: int = h[0]
	var c: float = h[1] - DOOR_HOLD - DOOR_CHARGE
	var k := 1.0
	if c > 0.0:
		var u := c / DOOR_SWITCH
		# Kapalı olan önce açılır (0..0.6), açık olan sonra kapanır (0.4..1): her an biri açık
		if i == cur:
			k = 1.0 - smoothstep(0.4, 1.0, u)
		else:
			k = smoothstep(0.0, 0.6, u)
		return k
	return 1.0 if i == cur else 0.0


## Rün yüklenmesi 0..1 (yükleme evresinde dolar; yer değiştirmede 1)
func door_charge() -> float:
	var c: float = float(_door_half()[1]) - DOOR_HOLD
	if c < 0.0:
		return 0.0
	return clampf(c / DOOR_CHARGE, 0.0, 1.0)


## Sıradaki açık açıklık (yükleme başlayınca diğeri)
func door_next() -> int:
	var h := _door_half()
	return (1 - int(h[0])) if float(h[1]) >= DOOR_HOLD else int(h[0])


func door_center(i: int) -> float:
	return gap_y - door_sep() * 0.5 if i == 0 else gap_y + door_sep() * 0.5


func door_sep() -> float:
	return open_h + 70.0


## eta sn sonra başlayıp span sn süren geçiş boyunca en açık kalan açıklık (bot ve ipucu için)
func door_best(eta: float, span: float) -> int:
	var t0 := _t
	var best := 0
	var best_k := -1.0
	for i in 2:
		var mn := 1.0
		for k in 7:
			_t = t0 + eta + span * k / 6.0
			mn = minf(mn, door_open_k(i))
		if mn > best_k:
			best_k = mn
			best = i
	_t = t0
	return best


## Açıklığın şu anki yarı yüksekliği (px)
func door_half_h(i: int) -> float:
	return open_h * 0.5 * door_open_k(i)


## Kapalı açıklıktaki enerji ışını yanıyor mu
func beam_on(i: int) -> bool:
	return door_open_k(i) < 0.25


# ------------------------------------------------------------ yarasa

func _step_bat(delta: float) -> void:
	if gave_up:
		# Vazgeçti: yukarı sağa uçup gider (zararsız)
		position += Vector2(160.0, -420.0) * delta
		return
	if _t < BAT_SCREECH:
		# Çığlık: sağ kenarda kanat çırparak bekler, yüksekliğini hafifçe aleve çevirir
		position.y = bat_y + sin(_t * 9.0) * 6.0
		return
	_chase_t += delta
	position.x -= BAT_VX * delta
	var want := clampf(target.y, play_top + 30.0, ground - 60.0)
	var vy := clampf((want - bat_y) * BAT_LAG, -BAT_VY, BAT_VY)
	bat_y += vy * delta
	position.y = bat_y + sin(_t * 12.0) * 5.0
	if _chase_t >= BAT_CHASE or position.x < target.x - 90.0:
		gave_up = true


func bat_screech_k() -> float:
	return clampf(_t / BAT_SCREECH, 0.0, 1.0)


func bat_chasing() -> bool:
	return kind == Kind.BAT and not gave_up and _t >= BAT_SCREECH


# ------------------------------------------------------------ ortak

## Alev bu engelin tehlikeli kısmına değiyor mu? (p: dünya koordinatı)
## Çarpışma çizimden biraz küçük: alev kenara sürtünürse affedilir.
func hits(p: Vector2) -> bool:
	if used:
		return false
	match kind:
		Kind.GEYSER:
			var wt := water_top()
			return wt < ground - 10.0 and absf(p.x - position.x) < GEYSER_W * 0.5 and p.y > wt + 14.0
		Kind.PENDULUM:
			return p.distance_to(ball_pos()) < BALL_R + 12.0
		Kind.MILL:
			var d := p - position
			if d.length() < HUB_R + 10.0:
				return true
			# Kule: göbekten yere inen, aşağı doğru genişleyen gövde
			if d.y > HUB_R and p.y < ground:
				var k := clampf(d.y / maxf(ground - position.y, 1.0), 0.0, 1.0)
				if absf(d.x) < lerpf(26.0, 56.0, k):
					return true
			if d.length() > length + 4.0:
				return false
			for i in 4:
				var a := blade_angle(i)
				var dir := Vector2(cos(a), sin(a))
				var along := d.dot(dir)
				if along < length * 0.12 or along > length:
					continue
				# 1.92: yelken göbeğe doğru daralır (çizimde 0,7 genişlik); çarpışma da daralsın
				var k := clampf((along - length * 0.16) / (length * 0.84), 0.0, 1.0)
				if absf(d.dot(dir.orthogonal())) < BLADE_HW * lerpf(0.7, 1.0, k) + 8.0:
					return true
		Kind.FOG:
			# Sis tek seferlik değil: main içinde kalınan süreye göre ısı alır (fog_depth)
			return fog_depth(p) > 0.0
		Kind.AVALANCHE:
			if _t < AV_WARN:
				return false
			var f := av_front()
			if p.x < f + 14.0 or p.x > f + AV_THICK - 10.0:
				return false
			# Sığınak şeridi: alevin merkezi kara 14 px girmedikçe affedilir
			return p.y < band_top - 14.0 or p.y > band_bot + 14.0
		Kind.DOORS:
			if absf(p.x - position.x) > DOOR_W * 0.5 + 8.0:
				return false
			# Açık bir açıklığın içindeyse güvende (kenarda 12 px affedilir)
			for i in 2:
				var hh := door_half_h(i)
				if hh > 20.0 and absf(p.y - door_center(i)) < hh + 12.0:
					return false
			return true
		Kind.BAT:
			return bat_chasing() and p.distance_to(position) < BAT_R + 18.0
	return false


## Bu engel alevin arkasında kaldı mı (bir daha tehlike yok)
func behind(fx: float) -> bool:
	match kind:
		Kind.GEYSER:
			return position.x + GEYSER_W * 0.5 < fx - 30.0
		Kind.PENDULUM:
			return position.x + reach_x() < fx - 30.0
		Kind.MILL:
			return position.x + length + BLADE_HW < fx - 30.0
		Kind.FOG:
			return position.x + FOG_W * 0.5 < fx - 30.0
		Kind.AVALANCHE:
			return _t >= AV_WARN and av_front() + AV_THICK < fx - 30.0
		Kind.DOORS:
			return position.x + DOOR_W * 0.5 < fx - 30.0
		Kind.BAT:
			return gave_up or position.x < fx - 60.0
	return true


func left_edge() -> float:
	match kind:
		Kind.PENDULUM:
			return position.x - reach_x()
		Kind.MILL:
			return position.x - length - BLADE_HW
		Kind.FOG:
			return position.x - FOG_W * 0.5
		Kind.AVALANCHE:
			# Uyarı başlar başlamaz bot sığınağa geçsin
			return minf(av_front(), view_w * 0.5)
		Kind.DOORS:
			return position.x - DOOR_W * 0.5
		Kind.BAT:
			return position.x - BAT_R
	return position.x - GEYSER_W * 0.5


func right_edge() -> float:
	match kind:
		Kind.PENDULUM:
			return position.x + reach_x()
		Kind.MILL:
			return position.x + length + BLADE_HW
		Kind.FOG:
			return position.x + FOG_W * 0.5
		Kind.AVALANCHE:
			return av_front() + AV_THICK + 160.0
		Kind.DOORS:
			return position.x + DOOR_W * 0.5
		Kind.BAT:
			return position.x + BAT_R
	return position.x + GEYSER_W * 0.5


## Test oyuncusu için güvenli yükseklik (dünya y). -1 = karışma.
func safe_y(play_top: float) -> float:
	match kind:
		Kind.GEYSER:
			return maxf(play_top + 70.0, top_y - 110.0)
		Kind.PENDULUM:
			return minf(ground - 150.0, lowest_y() + 120.0)
		Kind.MILL:
			return maxf(play_top + 60.0, mill_top() - 95.0)
		Kind.FOG:
			# Açık şeridin ortası (sis üstte ise altı, altta ise üstü)
			if band_top - play_top > ground - band_bot:
				return (play_top + band_top) * 0.5
			return (band_bot + ground) * 0.5
		Kind.AVALANCHE:
			return (band_top + band_bot) * 0.5
		Kind.DOORS:
			return door_center(door_next())
		Kind.BAT:
			if not bat_chasing():
				return -1.0
			# Son anda yüksekliği değiştir: yarasa gecikmeli izler
			return clampf(position.y + (230.0 if position.y < (play_top + ground) * 0.5 else -230.0), play_top + 60.0, ground - 120.0)
	return -1.0


func _draw() -> void:
	match kind:
		Kind.GEYSER:
			_draw_geyser()
		Kind.PENDULUM:
			_draw_pendulum()
		Kind.MILL:
			_draw_mill()
		Kind.FOG:
			_draw_fog()
		Kind.AVALANCHE:
			_draw_avalanche()
		Kind.DOORS:
			_draw_doors()
		Kind.BAT:
			_draw_bat()


# ------------------------------------------------------------ çizim: fıskiye
# Yerel koordinat: (0,0) zeminde, fıskiyenin ağzı.

func _draw_geyser() -> void:
	var st := geyser_state()
	var ph: int = st[0]
	var wk := warn_k()
	var shake := (sin(_t * 70.0) * 2.5 * wk) if ph == 1 else 0.0
	var h := ground - top_y
	# Uyarı: suyun çıkacağı yer ve yükseklik. Hayalet sütun + yanıp sönen yükseklik çizgisi.
	if ph == 1:
		var blink := 0.5 + 0.5 * sin(_t * (14.0 + 20.0 * wk))
		draw_rect(Rect2(-GEYSER_W * 0.5, -h, GEYSER_W, h), Color(0.55, 0.8, 1.0, 0.05 + 0.1 * wk))
		var my := -h
		var mc := Color(0.75, 0.92, 1.0, 0.45 + 0.5 * blink)
		# Kesik çizgi
		var x0 := -GEYSER_W * 0.5 - 34.0
		while x0 < GEYSER_W * 0.5 + 34.0:
			draw_line(Vector2(x0, my), Vector2(minf(x0 + 12.0, GEYSER_W * 0.5 + 34.0), my), mc, 3.0)
			x0 += 20.0
		# Yukarı bakan iki ok: su buraya kadar çıkar
		for sx: float in [-GEYSER_W * 0.5 - 18.0, GEYSER_W * 0.5 + 18.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(sx - 9, my + 16), Vector2(sx, my + 4), Vector2(sx + 9, my + 16)]), mc)
		# Ağızdan fışkıran damlacıklar, uyarı ilerledikçe yükselir
		for i in 6:
			var s := _seeds[i]
			var k := fposmod(_t * (2.2 + s) + s * 3.0, 1.0)
			var hy := -(20.0 + 90.0 * wk) * k
			draw_circle(Vector2((s - 0.5) * 40.0 + shake, hy), 3.5 * (1.0 - k) + 1.0, Color(0.75, 0.9, 1.0, 0.8 * (1.0 - k)))
	elif ph == 2:
		_draw_water_column(ground - water_top())
	# Buhar: her zaman hafif, uyarıda yoğun
	for i in 5:
		var s := _seeds[i + 6]
		var k := fposmod(_t * (0.35 + s * 0.2) + s, 1.0)
		var r := 10.0 + 22.0 * k + 14.0 * wk
		var a := (0.12 + 0.2 * wk) * (1.0 - k)
		FxTex.puff(self, Vector2((s - 0.5) * 50.0 + sin(_t + i) * 8.0, -20.0 - 110.0 * k), r * 1.5, Color(0.88, 0.92, 0.95, a * 1.6))
	_draw_vent(shake, wk)


func _draw_vent(shake: float, wk: float) -> void:
	# Islak, mineralli taş höyük: koyu gövde, açık kenar, ortada su dolu ağız
	var dark := Color(0.17, 0.19, 0.22)
	var mid := Color(0.27, 0.3, 0.34)
	var crust := Color(0.78, 0.86, 0.85)
	var o := Vector2(shake, 0.0)
	var mound := PackedVector2Array([Vector2(-74, 6), Vector2(-60, -12), Vector2(-38, -28), Vector2(-16, -34),
		Vector2(16, -34), Vector2(38, -28), Vector2(60, -12), Vector2(74, 6)])
	for i in mound.size():
		mound[i] += o
	draw_colored_polygon(mound, dark)
	# Işık alan sol yamaç
	draw_colored_polygon(PackedVector2Array([Vector2(-74, 6) + o, Vector2(-60, -12) + o, Vector2(-38, -28) + o,
		Vector2(-16, -34) + o, Vector2(-20, -24) + o, Vector2(-44, -14) + o]), mid)
	draw_polyline(mound, crust.darkened(0.25), 2.0, true)
	if _q > 0:
		# Islak taşta parlayan benekler ve yosunlu taban
		for i in 5:
			var sx := -58.0 + i * 26.0
			draw_circle(Vector2(sx, -8.0 - 10.0 * sin(PI * (i + 0.5) / 5.0)) + o, 2.0, Color(0.85, 0.95, 1.0, 0.35 + 0.3 * sin(_t * 2.0 + i)))
		draw_line(Vector2(-70, 4) + o, Vector2(70, 4) + o, Color(0.25, 0.4, 0.3, 0.8), 3.0)
	# Ağız: mineral kabuklu dudak ve içinde kaynayan su
	draw_circle(Vector2(0, -32) + o, 25.0, crust.darkened(0.15))
	draw_circle(Vector2(0, -32) + o, 19.0, Color(0.1, 0.16, 0.22))
	var glow := 0.4 + 0.6 * wk
	draw_circle(Vector2(0, -31) + o, 14.0, Color(0.35, 0.65, 0.9, 0.55 + 0.4 * wk))
	FxTex.glow(self, Vector2(0, -32) + o, 30.0 + 16.0 * wk, Color(0.55, 0.85, 1.0, 0.25 + 0.4 * wk))
	draw_arc(Vector2(0, -32) + o, 23.0, PI * 1.05, PI * 1.6, 10, Color(1, 1, 1, 0.45), 2.0, true)
	for i in 3:
		var bx := sin(_t * (5.0 + i) + i * 2.0) * 7.0
		draw_circle(Vector2(bx, -33 - i * 2.0) + o, 3.0 + 2.0 * glow * float(i % 2), Color(0.85, 0.95, 1.0, 0.7))
	# Yamaçtaki mineral izleri (su akıntısı)
	for sx: float in [-48.0, -26.0, 30.0, 52.0]:
		draw_line(Vector2(sx, -22.0 + absf(sx) * 0.2) + o, Vector2(sx * 1.1, 2) + o, Color(0.7, 0.8, 0.82, 0.35), 2.0)


func _draw_water_column(hh: float) -> void:
	if hh < 2.0:
		return
	var hw := GEYSER_W * 0.5
	# Dalgalı iki kenar: su hiç durmuyor
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := 12
	for i in n + 1:
		var k := float(i) / n
		var y := -hh * k
		var wob := sin(_t * 18.0 + k * 9.0) * 4.0
		var bulge := (1.0 - k) * 8.0   # tabanda biraz geniş
		left.append(Vector2(-hw - bulge + wob, y))
		right.append(Vector2(hw + bulge + sin(_t * 16.0 + k * 7.0 + 1.0) * 4.0, y))
	var poly := PackedVector2Array(left)
	for i in range(right.size() - 1, -1, -1):
		poly.append(right[i])
	# Dış hale
	draw_rect(Rect2(-hw - 22.0, -hh, (hw + 22.0) * 2.0, hh), Color(0.5, 0.78, 1.0, 0.1))
	draw_colored_polygon(poly, Color(0.38, 0.66, 0.95, 0.82))
	# Gölgeli sağ yarı, parlak orta çekirdek (yatay degrade şeritler)
	var e := PackedVector2Array()
	draw_primitive(PackedVector2Array([Vector2(0, -hh), Vector2(hw * 0.95, -hh), Vector2(hw * 0.95, 0), Vector2(0, 0)]),
		PackedColorArray([Color(0.22, 0.45, 0.78, 0.0), Color(0.15, 0.35, 0.7, 0.6), Color(0.15, 0.35, 0.7, 0.6), Color(0.22, 0.45, 0.78, 0.0)]), e)
	draw_primitive(PackedVector2Array([Vector2(-hw * 0.6, -hh), Vector2(-hw * 0.15, -hh), Vector2(-hw * 0.15, 0), Vector2(-hw * 0.6, 0)]),
		PackedColorArray([Color(0.9, 0.97, 1.0, 0.0), Color(0.9, 0.97, 1.0, 0.65), Color(0.9, 0.97, 1.0, 0.65), Color(0.9, 0.97, 1.0, 0.0)]), e)
	draw_primitive(PackedVector2Array([Vector2(-hw * 0.15, -hh), Vector2(hw * 0.25, -hh), Vector2(hw * 0.25, 0), Vector2(-hw * 0.15, 0)]),
		PackedColorArray([Color(0.9, 0.97, 1.0, 0.65), Color(0.9, 0.97, 1.0, 0.0), Color(0.9, 0.97, 1.0, 0.0), Color(0.9, 0.97, 1.0, 0.65)]), e)
	FxTex.puff(self, Vector2(0, -hh), hw * 2.2, Color(0.85, 0.95, 1.0, 0.35))
	# Akış çizgileri: yukarı hızla kayan beyaz çizgiler
	for i in 8:
		var s := _seeds[i]
		var x := (s - 0.5) * GEYSER_W * 0.8
		var y := -fposmod(s * 700.0 + _t * 900.0, hh)
		draw_line(Vector2(x, y), Vector2(x, minf(0.0, y + 34.0)), Color(1, 1, 1, 0.5), 2.0)
	draw_polyline(left, Color(0.85, 0.95, 1.0, 0.85), 2.5, true)
	draw_polyline(right, Color(0.6, 0.82, 1.0, 0.7), 2.0, true)
	# Köpüklü tepe ve saçılan damlalar
	var top := Vector2(0, -hh)
	for i in 7:
		var a := PI + PI * i / 6.0
		var r := 15.0 + 5.0 * sin(_t * 12.0 + i)
		draw_circle(top + Vector2(cos(a) * hw * 0.9, sin(a) * 10.0), r, Color(0.92, 0.97, 1.0, 0.95))
	for i in 10:
		var s := _seeds[i + 10]
		var k := fposmod(_t * 1.6 + s, 1.0)
		var dx := (s - 0.5) * 2.0 * (40.0 + 60.0 * k)
		var dy := -30.0 * sin(k * PI) + 80.0 * k * k
		draw_circle(top + Vector2(dx, dy), 4.0 * (1.0 - k) + 1.5, Color(0.8, 0.92, 1.0, 0.85 * (1.0 - k)))


# ------------------------------------------------------------ çizim: gülle
# Yerel koordinat: (0,0) asma noktası.

func _draw_pendulum() -> void:
	var ink := Color(0.12, 0.13, 0.17)
	# Yolu: noktalı yay (güllenin nereye kadar gideceği hep görünür)
	var n := 22
	for i in n + 1:
		var a := lerpf(-SWING_A, SWING_A, float(i) / n)
		var q := Vector2(sin(a), cos(a)) * length
		draw_circle(q, 3.5, Color(0.85, 0.93, 1.0, 0.3) if not stone else Color(1.0, 0.72, 0.45, 0.32))
	# En alçak noktanın altı güvenli: altında küçük çentik
	var low := Vector2(0, length + BALL_R + 10.0)
	draw_line(low + Vector2(-26, 0), low + Vector2(26, 0), Color(1, 1, 1, 0.14), 2.0)
	# Tavan bağlantısı: taş/demir kenet
	draw_colored_polygon(PackedVector2Array([Vector2(-30, -26), Vector2(30, -26), Vector2(20, 4), Vector2(-20, 4)]), ink)
	draw_line(Vector2(-30, -26), Vector2(30, -26), Color(0.4, 0.42, 0.48), 3.0)
	draw_circle(Vector2.ZERO, 8.0, Color(0.3, 0.32, 0.38))
	draw_circle(Vector2(-2, -2), 3.0, Color(0.6, 0.62, 0.68))
	var bp := ball_pos() - position
	var a := swing_angle()
	var dir := Vector2(sin(a), cos(a))
	# Zincir: sıra sıra halkalar (biri düz, biri yan)
	var links := int((length - BALL_R) / 16.0)
	for i in links:
		var c := dir * (10.0 + i * 16.0)
		if i % 2 == 0:
			draw_set_transform(c, -a, Vector2(1.0, 1.7))
			draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 10, ink, 3.5, true)
			draw_arc(Vector2.ZERO, 5.0, PI * 1.1, PI * 1.6, 5, Color(0.55, 0.58, 0.65), 1.5, true)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_line(c - dir * 7.0, c + dir * 7.0, ink, 4.0, true)
			draw_line(c - dir * 6.0 + Vector2(-1, 0), c + dir * 6.0 + Vector2(-1, 0), Color(0.5, 0.52, 0.58), 1.5, true)
	# Hız izi: hızlıyken arkasında soluk kopyalar
	var v := ball_vel()
	var sp := v.length()
	if sp > 250.0:
		var back := -v.normalized()
		for i in 3:
			var k := (i + 1) / 3.0
			draw_circle(bp + back * k * minf(70.0, sp * 0.06), BALL_R * (1.0 - 0.15 * k),
				(Color(0.75, 0.88, 1.0) if not stone else Color(0.5, 0.4, 0.34)) * Color(1, 1, 1, 0.13 * (1.0 - k * 0.6)))
	if stone:
		_draw_stone_ball(bp, a)
	else:
		_draw_ice_ball(bp, a)


func _draw_ice_ball(c: Vector2, rot: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	# Soğuk hale
	FxTex.glow(self, c, BALL_R + 40.0, Color(0.55, 0.8, 1.0, 0.35 + 0.15 * pulse))
	# Buz dikenleri: gülleyle birlikte döner
	for i in 8:
		var ang := -rot * 2.0 + TAU * i / 8.0
		var d := Vector2(cos(ang), sin(ang))
		var L := BALL_R + (14.0 if i % 2 == 0 else 9.0)
		var pts := PackedVector2Array([c + d * (BALL_R - 4.0) + d.orthogonal() * 7.0, c + d * L, c + d * (BALL_R - 4.0) - d.orthogonal() * 7.0])
		draw_colored_polygon(pts, Color(0.82, 0.93, 1.0))
		draw_line(pts[0], pts[1], Color(0.45, 0.65, 0.9), 1.5, true)
	# Gövde: demir çekirdek üstünde kalın buz kabuğu
	draw_circle(c, BALL_R, Color(0.36, 0.55, 0.78))
	draw_circle(c + Vector2(-5, -5), BALL_R - 5.0, Color(0.62, 0.8, 0.96))
	draw_circle(c + Vector2(-10, -11), BALL_R * 0.5, Color(0.8, 0.92, 1.0))
	# Çatlaklar
	draw_line(c + Vector2(4, -6), c + Vector2(20, 10), Color(0.3, 0.48, 0.72, 0.8), 2.0, true)
	draw_line(c + Vector2(12, 2), c + Vector2(24, -4), Color(0.3, 0.48, 0.72, 0.8), 1.5, true)
	draw_arc(c, BALL_R, 0.0, TAU, 36, Color(0.18, 0.3, 0.5), 3.0, true)
	# Alt kenarda yansıyan soğuk ışık, üstte geniş cam parıltısı
	draw_arc(c, BALL_R - 4.0, PI * 0.15, PI * 0.85, 14, Color(0.75, 0.9, 1.0, 0.55), 3.0, true)
	FxTex.glow(self, c + Vector2(-14, -16), 16.0, Color(1, 1, 1, 0.5))
	draw_circle(c + Vector2(-16, -18), 6.0, Color(1, 1, 1, 0.85))
	if _hit_fx > 0.0:
		draw_circle(c, BALL_R + 4.0, Color(1, 1, 1, 0.5 * _hit_fx))


func _draw_stone_ball(c: Vector2, rot: float) -> void:
	var body := Color(0.4, 0.32, 0.27)
	var lit := Color(0.6, 0.48, 0.4)
	# Sıcak hale: koyu harabe zemininde de seçilsin
	FxTex.glow(self, c, BALL_R + 36.0, Color(1.0, 0.55, 0.25, 0.3))
	# Taş çıkıntılar (dikensiz, küt)
	for i in 6:
		var ang := -rot * 2.0 + TAU * i / 6.0
		draw_circle(c + Vector2(cos(ang), sin(ang)) * (BALL_R - 2.0), 11.0, body.darkened(0.2))
	draw_circle(c, BALL_R, body)
	draw_circle(c + Vector2(-6, -6), BALL_R - 9.0, lit)
	draw_circle(c + Vector2(-12, -12), BALL_R * 0.35, lit.lightened(0.15))
	# İçinde sönük kor olan çatlak (eski ocak taşı)
	var g := 0.5 + 0.5 * sin(_t * 5.0)
	FxTex.glow(self, c + Vector2(2, 8), 20.0, Color(1.0, 0.5, 0.2, 0.25 + 0.25 * g))
	draw_polyline(PackedVector2Array([c + Vector2(-14, 8), c + Vector2(-2, 2), c + Vector2(6, 14), c + Vector2(18, 8)]),
		Color(1.0, 0.5, 0.2, 0.45 + 0.3 * g), 2.5, true)
	draw_polyline(PackedVector2Array([c + Vector2(-14, 8), c + Vector2(-2, 2), c + Vector2(6, 14), c + Vector2(18, 8)]),
		Color(1.0, 0.9, 0.6, 0.3 + 0.4 * g), 1.0, true)
	draw_arc(c, BALL_R, 0.0, TAU, 36, Color(0.15, 0.1, 0.08), 3.0, true)
	# Işık alan üst kenar: pillar kayalarındaki gibi sıcak bir çizgi
	draw_arc(c, BALL_R - 2.0, PI * 1.05, PI * 1.6, 12, Color(1.0, 0.7, 0.4, 0.8), 2.5, true)
	if _hit_fx > 0.0:
		draw_circle(c, BALL_R + 4.0, Color(1, 0.9, 0.8, 0.5 * _hit_fx))


# ------------------------------------------------------------ çizim: değirmen
# Yerel koordinat: (0,0) göbek.

func _draw_mill() -> void:
	var wood := Color(0.2, 0.14, 0.11)
	var wood_lit := Color(0.38, 0.27, 0.2)
	var gh := ground - position.y
	# Kanat çemberi: dönen kanatların süpürdüğü alan (belli belirsiz)
	draw_circle(Vector2.ZERO, length + BLADE_HW, Color(0.9, 0.85, 0.75, 0.04))
	draw_arc(Vector2.ZERO, length + BLADE_HW * 0.6, 0.0, TAU, 64, Color(1.0, 0.85, 0.6, 0.14), 2.0, true)
	# Kule: aşağı doğru genişleyen taş gövde, sol yanı ışık alır
	var tower := PackedVector2Array([Vector2(-24, 10), Vector2(24, 10), Vector2(56, gh + 10.0), Vector2(-56, gh + 10.0)])
	draw_colored_polygon(tower, Color(0.24, 0.2, 0.19))
	draw_colored_polygon(PackedVector2Array([Vector2(-24, 10), Vector2(-12, 10), Vector2(-36, gh + 10.0), Vector2(-56, gh + 10.0)]), Color(0.36, 0.3, 0.27))
	# Taş sıraları
	var rows := int(gh / 46.0)
	for i in range(1, rows + 1):
		var y := i * 46.0
		var k := y / gh
		var hw := lerpf(24.0, 56.0, k)
		draw_line(Vector2(-hw + 3, y), Vector2(hw - 3, y), Color(0.14, 0.11, 0.1), 2.0)
	draw_line(Vector2(24, 10), Vector2(56, gh + 10.0), Color(0.1, 0.08, 0.07), 3.0)
	draw_line(Vector2(-24, 10), Vector2(-56, gh + 10.0), Color(1.0, 0.7, 0.45, 0.35), 2.0)
	if _q > 0:
		# Taş sıralarında dikey derzler (şaşırtmalı)
		for i in rows:
			var y0 := i * 46.0 + 10.0
			var k := (y0 + 23.0) / maxf(gh, 1.0)
			var hw := lerpf(24.0, 56.0, clampf(k, 0.0, 1.0))
			for j in 3:
				var x := lerpf(-hw, hw, (j + (0.25 if i % 2 == 0 else 0.75)) / 3.0)
				draw_line(Vector2(x, y0 + 3.0), Vector2(x, y0 + 43.0), Color(0.14, 0.11, 0.1, 0.8), 1.5)
	# Kor ışıklı küçük pencere ve kapı (içeride hâlâ bir ocak yanıyor)
	var fl := 0.75 + 0.25 * sin(_t * 9.0) * sin(_t * 3.7)
	var wy := gh * 0.38
	draw_rect(Rect2(-9, wy - 12, 18, 22), Color(0.08, 0.05, 0.04))
	draw_rect(Rect2(-7, wy - 10, 14, 18), Color(1.0, 0.6, 0.22, 0.85 * fl))
	draw_line(Vector2(0, wy - 10), Vector2(0, wy + 8), Color(0.08, 0.05, 0.04), 2.0)
	FxTex.glow(self, Vector2(0, wy), 44.0, Color(1.0, 0.55, 0.2, 0.35 * fl))
	draw_colored_polygon(PackedVector2Array([Vector2(-16, gh + 10.0), Vector2(-16, gh - 30.0), Vector2(0, gh - 42.0), Vector2(16, gh - 30.0), Vector2(16, gh + 10.0)]), Color(0.08, 0.05, 0.04))
	# Çatı (göbeğin arkasında)
	draw_colored_polygon(PackedVector2Array([Vector2(-36, 14), Vector2(0, -30), Vector2(36, 14)]), wood)
	draw_line(Vector2(-36, 14), Vector2(0, -30), wood_lit, 3.0, true)
	# Kanatlar
	for i in 4:
		_draw_blade(blade_angle(i), wood, wood_lit)
	# Göbek
	draw_circle(Vector2.ZERO, HUB_R, wood)
	draw_circle(Vector2(-4, -4), HUB_R - 8.0, wood_lit)
	for i in 4:
		var a := blade_angle(i) + PI / 4.0
		draw_circle(Vector2(cos(a), sin(a)) * (HUB_R - 9.0), 3.5, Color(0.65, 0.55, 0.45))
	draw_circle(Vector2.ZERO, 6.0, Color(0.1, 0.07, 0.06))
	draw_arc(Vector2.ZERO, HUB_R, 0.0, TAU, 28, Color(0.08, 0.05, 0.04), 3.0, true)
	if _hit_fx > 0.0:
		draw_circle(Vector2.ZERO, length * 0.5, Color(1.0, 0.8, 0.6, 0.12 * _hit_fx))


func _draw_blade(a: float, wood: Color, wood_lit: Color) -> void:
	var d := Vector2(cos(a), sin(a))
	var o := d.orthogonal()
	var r0 := length * 0.16
	var r1 := length
	# Yelken: eski, isli kanvas. Dönüş yönüne bakan kenar hafif açık.
	var sail := PackedVector2Array([d * r0 + o * BLADE_HW * 0.7, d * r1 + o * BLADE_HW, d * r1 - o * BLADE_HW, d * r0 - o * BLADE_HW * 0.7])
	draw_colored_polygon(sail, Color(0.78, 0.7, 0.56))
	draw_colored_polygon(PackedVector2Array([d * r0, d * r1, d * r1 - o * BLADE_HW, d * r0 - o * BLADE_HW * 0.7]), Color(0.6, 0.52, 0.42))
	# Kafes çıtaları
	for k in 5:
		var r := lerpf(r0, r1, (k + 0.5) / 5.0)
		var w := lerpf(BLADE_HW * 0.7, BLADE_HW, (k + 0.5) / 5.0)
		draw_line(d * r + o * w, d * r - o * w, wood, 2.0, true)
	draw_line(d * r0 + o * BLADE_HW * 0.7, d * r1 + o * BLADE_HW, wood, 2.5, true)
	draw_line(d * r0 - o * BLADE_HW * 0.7, d * r1 - o * BLADE_HW, wood, 2.5, true)
	# Uç: kızgın kor gibi ince parlayan kenar (gün batımı ışığı)
	draw_line(d * r1 + o * BLADE_HW, d * r1 - o * BLADE_HW, Color(1.0, 0.62, 0.25, 0.85), 3.0, true)
	# Ana direk
	draw_line(Vector2.ZERO, d * (r1 + 6.0), wood, 7.0, true)
	draw_line(o * -1.5, d * (r1 + 6.0) - o * 1.5, wood_lit, 2.0, true)


# ------------------------------------------------------------ çizim: zehirli sis
# Yerel koordinat: x = kümenin ortası, y = dünya y.

func _draw_fog() -> void:
	var hw := FOG_W * 0.5
	var t := band_top
	var b := band_bot
	var top_side := t <= play_top + 1.0   # sis üstte mi (açık şerit altta)
	# İçindeyken bütün görüş kararır (alev üst katmanda kalır)
	if inside_k > 0.01:
		draw_rect(Rect2(-position.x - 20.0, -40.0, view_w + 40.0, ground + 300.0), Color(0.03, 0.06, 0.02, 0.6 * inside_k))
	# Gövde: üst üste binen yeşil bulut topakları
	# Kenarlara doğru incelen gövde (sert dikey kenar yok)
	for i in 8:
		var k := float(i) / 8.0
		var w := FOG_W * (1.0 - k * 0.9)
		draw_rect(Rect2(-w * 0.5, t, w, b - t), Color(0.3, 0.45, 0.18, 0.06))
	for i in 28:
		var s := _seeds[i]
		var x := lerpf(-hw + 20.0, hw - 20.0, fposmod(s * 7.3 + float(i) * 0.031, 1.0))
		var y := lerpf(t + 30.0, b - 30.0, _seeds[(i + 9) % 40])
		var r := 50.0 + 40.0 * _seeds[(i + 3) % 40]
		var wob := Vector2(sin(_t * 0.7 + s * 9.0) * 12.0, cos(_t * 0.5 + s * 5.0) * 8.0)
		var tone := Color(0.32, 0.5, 0.2).lerp(Color(0.5, 0.68, 0.3), _seeds[(i + 5) % 40])
		FxTex.puff(self, Vector2(x, y) + wob, r * 1.35, Color(tone, 0.32))
	# Açık şeride bakan kenar: kıvrımlı, parlak zehir yeşili (nereye kadar olduğu net)
	var edge_y := b if top_side else t
	var pts := PackedVector2Array()
	for i in 25:
		var k := float(i) / 24.0
		var x := lerpf(-hw, hw, k)
		pts.append(Vector2(x, edge_y + sin(_t * 2.0 + k * 14.0) * 9.0))
	for i in range(0, pts.size(), 2 if _q > 0 else 4):
		FxTex.puff(self, pts[i], 34.0, Color(0.5, 0.72, 0.28, 0.4))
	draw_polyline(pts, Color(0.7, 1.0, 0.35, 0.75), 3.0, true)
	# Kabarcık zerreleri: yavaşça yükselen zehir damlaları
	for i in 10:
		var s := _seeds[i + 28]
		var k := fposmod(_t * (0.25 + s * 0.2) + s, 1.0)
		var y := lerpf(b - 20.0, t + 20.0, k)
		var bp := Vector2((s - 0.5) * FOG_W * 0.85, y)
		FxTex.glow(self, bp, 12.0 + 6.0 * s, Color(0.75, 1.0, 0.4, 0.45 * sin(k * PI)))
		draw_arc(bp, 3.0 + 3.0 * s, 0.0, TAU, 10, Color(0.85, 1.0, 0.55, 0.6 * sin(k * PI)), 1.2, true)
	# Kafatası yerine sade uyarı: sisin ortasında kıvrık zehir işareti (üç damla)
	var c := Vector2(0, (t + b) * 0.5)
	for i in 3:
		var a := _t * 0.6 + TAU * i / 3.0
		FxTex.glow(self, c + Vector2(cos(a), sin(a)) * 26.0, 16.0, Color(0.8, 1.0, 0.45, 0.45))


# ------------------------------------------------------------ çizim: çığ
# Ekran uzayı: düğümün x'i dalganın ön kenarı, y = 0.

func _draw_avalanche() -> void:
	var wk := av_warn_k()
	var o := -position.x   # yerel -> ekran x
	var gt := band_top
	var gb := band_bot
	# Sığınak şeridi: uyarıdan çarpışma bitene dek görünür, uyarı ilerledikçe parlar
	var blink := 0.5 + 0.5 * sin(_t * (8.0 + 10.0 * wk))
	var ba := (0.1 + 0.16 * wk) if _t < AV_WARN else 0.16
	draw_rect(Rect2(o, gt, view_w, gb - gt), Color(0.6, 0.85, 1.0, ba))
	var lc := Color(0.85, 0.95, 1.0, 0.45 + 0.45 * blink)
	var x0 := o + 10.0
	while x0 < o + view_w:
		draw_line(Vector2(x0, gt), Vector2(x0 + 22.0, gt), lc, 3.0)
		draw_line(Vector2(x0, gb), Vector2(x0 + 22.0, gb), lc, 3.0)
		x0 += 36.0
	# Sığınağı gösteren oklar (sol kenarda, aleve yakın)
	for k in 2:
		var ax := o + 70.0 + k * 34.0
		var my := (gt + gb) * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(ax, my - 14.0), Vector2(ax + 18.0, my), Vector2(ax, my + 14.0)]), Color(0.85, 0.95, 1.0, 0.5 + 0.4 * blink))
	if _t < AV_WARN:
		# Gürültü: sağ üst köşede sarsılan kar tozu ve düşen buz kırıntıları
		var sh := sin(_t * 60.0) * 4.0 * wk
		for i in 12:
			var s := _seeds[i]
			var r := 30.0 + 50.0 * s * (0.4 + wk)
			draw_circle(Vector2(o + view_w - 20.0 - s * 160.0 + sh, play_top - 10.0 + _seeds[i + 12] * 90.0 * wk), r, Color(0.92, 0.96, 1.0, 0.25 + 0.3 * wk))
		for i in 8:
			var s := _seeds[i + 24]
			var k := fposmod(_t * (1.2 + s) + s, 1.0)
			draw_circle(Vector2(o + view_w - 30.0 - s * 220.0, play_top + k * 260.0 * wk), 3.0, Color(1, 1, 1, 0.7 * (1.0 - k)))
		# Kenarda büyüyen ünlem: tehlike sağdan
		var ex := o + view_w - 44.0
		var ey := (play_top + ground) * 0.5
		draw_circle(Vector2(ex, ey), 26.0 + 6.0 * blink, Color(0.85, 0.95, 1.0, 0.25 + 0.35 * wk))
		draw_rect(Rect2(ex - 4.0, ey - 16.0, 8.0, 20.0), Color(0.15, 0.25, 0.4, 0.9))
		draw_circle(Vector2(ex, ey + 12.0), 4.5, Color(0.15, 0.25, 0.4, 0.9))
		return
	# Kar dalgası: ön kenarı kıvrımlı beyaz duvar, sığınak şeridinde boşluk
	for part in 2:
		var y0 := play_top - 60.0 if part == 0 else gb
		var y1 := gt if part == 0 else ground + 40.0
		if y1 - y0 < 4.0:
			continue
		var poly := PackedVector2Array()
		var n := 10
		for i in n + 1:
			var y := lerpf(y0, y1, float(i) / n)
			poly.append(Vector2(sin(_t * 9.0 + y * 0.03) * 16.0 + 8.0, y))
		poly.append(Vector2(AV_THICK + 200.0, y1))
		poly.append(Vector2(AV_THICK + 200.0, y0))
		draw_colored_polygon(poly, Color(0.9, 0.95, 1.0, 0.93))
		# Derinlik: arkaya doğru mavileşen gölge, önde kabaran kar bulutları
		var e := PackedVector2Array()
		draw_primitive(PackedVector2Array([Vector2(30, y0), Vector2(AV_THICK + 200.0, y0), Vector2(AV_THICK + 200.0, y1), Vector2(30, y1)]),
			PackedColorArray([Color(0.6, 0.72, 0.9, 0.0), Color(0.55, 0.68, 0.88, 0.6), Color(0.55, 0.68, 0.88, 0.6), Color(0.6, 0.72, 0.9, 0.0)]), e)
		var step_i := 1 if _q > 0 else 2
		for i in range(0, n + 1, step_i):
			var y := lerpf(y0, y1, float(i) / n)
			FxTex.puff(self, Vector2(sin(_t * 9.0 + y * 0.03) * 16.0 + 30.0, y), 46.0 + 14.0 * _seeds[i % 40], Color(1, 1, 1, 0.55))
		draw_polyline(poly.slice(0, n + 1), Color(1, 1, 1), 4.0, true)
		# Önde savrulan kar topakları
		for i in 10:
			var s := _seeds[i + part * 10]
			var y := lerpf(y0, y1, s)
			var dx := -fposmod(_t * 300.0 + s * 90.0, 90.0)
			draw_circle(Vector2(dx, y), 8.0 + 10.0 * _seeds[i + 20], Color(0.95, 0.98, 1.0, 0.75))
	if _hit_fx > 0.0:
		draw_rect(Rect2(0, play_top, AV_THICK, ground - play_top), Color(1, 1, 1, 0.25 * _hit_fx))


# ------------------------------------------------------------ çizim: taş kapılar
# Yerel koordinat: x = sütun ortası, y = dünya y.

func _draw_doors() -> void:
	var hw := DOOR_W * 0.5
	var stone := Color(0.33, 0.27, 0.24)
	var stone_lit := Color(0.47, 0.39, 0.33)
	var ink := Color(0.12, 0.09, 0.08)
	var ch := door_charge()
	var nxt := door_next()
	var top := play_top - 40.0
	# Sütun gövdesi (açıklıklar boş kalır): üstten alta parça parça
	var cuts: Array = []
	for i in 2:
		var hh := door_half_h(i)
		cuts.append([door_center(i) - hh, door_center(i) + hh])
	var y := top
	for i in 2:
		var a: float = cuts[i][0]
		var b: float = cuts[i][1]
		if a - y > 2.0:
			_door_block(y, a, hw, stone, stone_lit, ink)
		y = b
	if ground + 20.0 - y > 2.0:
		_door_block(y, ground + 20.0, hw, stone, stone_lit, ink)
	for i in 2:
		var c := door_center(i)
		var hh := door_half_h(i)
		var full := open_h * 0.5
		var opening := i == nxt and ch > 0.0 and door_open_k(i) < 0.99
		var closing := i != nxt and ch > 0.0
		# Açıklığın çerçevesi: oyma kemer çizgileri (kapalıyken de yeri belli)
		draw_line(Vector2(-hw - 10.0, c - full), Vector2(hw + 10.0, c - full), ink, 4.0)
		draw_line(Vector2(-hw - 10.0, c + full), Vector2(hw + 10.0, c + full), ink, 4.0)
		# Rünler: kapanacak açıklıkta kırmızı, açılacakta altın dolar
		var rc := Color(1.0, 0.3, 0.2) if closing else Color(1.0, 0.8, 0.35)
		var lit := ch if (opening or closing) else (0.25 if hh > 20.0 else 0.0)
		for k in 4:
			var on := lit * 4.0 - k
			var ry := c - full - 14.0 - k * 16.0 if k < 2 else c + full + 14.0 + (k - 2) * 16.0
			draw_circle(Vector2(0, ry), 5.0, Color(0.1, 0.07, 0.06))
			if on > 0.0:
				draw_circle(Vector2(0, ry), 4.0 * clampf(on, 0.3, 1.0) + 1.0, Color(rc.r, rc.g, rc.b, 0.9))
				FxTex.glow(self, Vector2(0, ry), 18.0, Color(rc.r, rc.g, rc.b, 0.55 * clampf(on, 0.0, 1.0)))
		# Kapalı açıklık: iki taş kanat ve aralarında çatırdayan enerji ışını
		if hh < full - 1.0:
			if beam_on(i):
				var jit := PackedVector2Array()
				for k in 9:
					var u := float(k) / 8.0
					jit.append(Vector2(lerpf(-hw - 6.0, hw + 6.0, u), c + sin(_t * 40.0 + k * 2.1) * 5.0 * (1.0 - absf(u - 0.5))))
				draw_rect(Rect2(-hw - 30.0, c - 16.0, DOOR_W + 60.0, 32.0), Color(1.0, 0.35, 0.2, 0.12))
				for gx: float in [-hw * 0.6, 0.0, hw * 0.6]:
					FxTex.glow(self, Vector2(gx, c), 26.0, Color(1.0, 0.4, 0.25, 0.35))
				draw_polyline(jit, Color(1.0, 0.45, 0.3, 0.95), 5.0, true)
				draw_polyline(jit, Color(1.0, 0.9, 0.8, 0.95), 2.0, true)
			elif closing:
				# Yüklenme: kapanmadan önce ince ışın titrer
				var a := 0.25 + 0.5 * ch * (0.5 + 0.5 * sin(_t * 30.0))
				draw_line(Vector2(-hw - 6.0, c), Vector2(hw + 6.0, c), Color(1.0, 0.4, 0.25, a), 2.0)
		elif closing:
			var a := 0.2 + 0.6 * ch * (0.5 + 0.5 * sin(_t * 30.0))
			draw_line(Vector2(-hw - 6.0, c), Vector2(hw + 6.0, c), Color(1.0, 0.4, 0.25, a), 2.0 + 2.0 * ch)
		if opening:
			draw_rect(Rect2(-hw - 14.0, c - full, DOOR_W + 28.0, full * 2.0), Color(1.0, 0.8, 0.35, 0.08 + 0.12 * ch))
	if _hit_fx > 0.0:
		draw_rect(Rect2(-hw, top, DOOR_W, ground - top), Color(1, 0.8, 0.6, 0.2 * _hit_fx))


func _door_block(y0: float, y1: float, hw: float, stone: Color, stone_lit: Color, ink: Color) -> void:
	var e := PackedVector2Array()
	# Yontma taş: sol yüz ışıkta, sağa doğru koyulaşan degrade; her sırada eğimli üst kenar ışığı
	draw_primitive(PackedVector2Array([Vector2(-hw, y0), Vector2(hw, y0), Vector2(hw, y1), Vector2(-hw, y1)]),
		PackedColorArray([stone_lit, stone.darkened(0.3), stone.darkened(0.3), stone_lit]), e)
	draw_rect(Rect2(-hw, y0, 5.0, y1 - y0), Color(1.0, 0.75, 0.5, 0.25))
	var y := y0 + 40.0
	var row := int(y0 / 40.0)
	while y < y1 - 6.0:
		draw_line(Vector2(-hw + 2.0, y), Vector2(hw - 2.0, y), ink, 2.0)
		draw_line(Vector2(-hw + 2.0, y + 2.0), Vector2(hw - 2.0, y + 2.0), Color(1.0, 0.85, 0.65, 0.18), 1.5)
		if _q > 0:
			var jx := (-8.0 if row % 2 == 0 else 10.0)
			draw_line(Vector2(jx, y), Vector2(jx, minf(y + 40.0, y1)), Color(ink, 0.7), 1.5)
			if row % 3 == 1:
				# Çatlak ve yosun
				draw_polyline(PackedVector2Array([Vector2(-hw + 8, y + 10), Vector2(-hw + 16, y + 18), Vector2(-hw + 13, y + 27)]), Color(ink, 0.8), 1.2, true)
				draw_circle(Vector2(hw - 7, y + 3), 4.0, Color(0.24, 0.36, 0.2, 0.8))
		y += 40.0
		row += 1
	draw_rect(Rect2(-hw, y0, hw * 2.0, y1 - y0), ink, false, 3.0)


# ------------------------------------------------------------ çizim: kül yarasası
# Ekran uzayı: düğüm yarasanın gövdesi.

func _draw_bat() -> void:
	var body := Color(0.17, 0.12, 0.13)
	var fur := Color(0.32, 0.25, 0.25)
	var mem := Color(0.2, 0.12, 0.13)
	var mem_lit := Color(0.42, 0.2, 0.18)   # alevin arkadan geçen ışığı: zar uçlara doğru kızıllaşır
	var bone := Color(0.52, 0.44, 0.44)
	var ink := Color(0.07, 0.05, 0.05)
	var ember := Color(1.0, 0.45, 0.2)
	var chasing := bat_chasing()
	var ph := _t * (16.0 if chasing else 10.0)
	# Çırpış: aşağı vuruş hızlı, yukarı kalkış yavaş (asimetrik dalga); kalkarken parmaklar katlanır
	var flap := sin(ph + 0.45 * sin(ph))
	var spread := 0.72 + 0.28 * (0.5 - 0.5 * sin(ph + 1.2))
	var e := PackedVector2Array()
	if not gave_up and _t < BAT_SCREECH:
		# Çığlık: genişleyen ses halkaları ve kırmızı göz parlaması
		var sk := bat_screech_k()
		for i in 3:
			var k := fposmod(_t * 2.4 + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 30.0 + 70.0 * k, PI * 0.55, PI * 1.45, 16, Color(1.0, 0.6, 0.4, 0.7 * (1.0 - k)), 3.0, true)
		FxTex.glow(self, Vector2.ZERO, 70.0, Color(1.0, 0.35, 0.2, 0.25 + 0.35 * sk))
	elif chasing:
		# Takip ederken arkasında kül izi
		for i in 4:
			FxTex.puff(self, Vector2(18.0 + i * 16.0, sin(_t * 12.0 - i) * 4.0), 14.0 - i * 2.0, Color(0.5, 0.45, 0.45, 0.5 - i * 0.1))
	# Kanatlar: omuz -> bilek kemiği, bilekten üç parmak; aralarında kenarı oyuk (dalgalı) zar
	for sd: float in [-1.0, 1.0]:
		var sh := Vector2(sd * 7.0, -4.0)
		var wr := sh + Vector2(sd * 20.0, -8.0 - 14.0 * flap)
		var tips := [wr + Vector2(sd * 30.0 * spread, -4.0 - 12.0 * flap), wr + Vector2(sd * 26.0 * spread, 10.0 - 5.0 * flap),
			wr + Vector2(sd * 12.0 * spread, 18.0 - 2.0 * flap)]
		var hip := Vector2(sd * 6.0, 9.0)
		var edge := PackedVector2Array()
		draw_primitive(PackedVector2Array([sh, wr, tips[0]]), PackedColorArray([mem, mem, mem_lit]), e)
		edge.append(tips[0])
		var prev: Vector2 = tips[0]
		var chain := [tips[1], tips[2], hip]
		for nx: Vector2 in chain:
			var mid := prev.lerp(nx, 0.5).lerp(wr, 0.24)
			draw_primitive(PackedVector2Array([wr, prev, mid]), PackedColorArray([mem, mem_lit, mem_lit.darkened(0.2)]), e)
			draw_primitive(PackedVector2Array([wr, mid, nx]), PackedColorArray([mem, mem_lit.darkened(0.2), mem_lit if nx != hip else mem]), e)
			edge.append(mid)
			edge.append(nx)
			prev = nx
		draw_primitive(PackedVector2Array([sh, wr, hip]), PackedColorArray([mem]), e)
		draw_polyline(edge, ink, 1.8, true)
		draw_line(sh, wr, ink, 4.0, true)
		draw_line(sh, wr, bone, 2.0, true)
		for tp: Vector2 in tips:
			draw_line(wr, tp, bone.darkened(0.2), 1.4, true)
		# Başparmak pençesi
		draw_line(wr, wr + Vector2(sd * -2.0, -5.0), bone, 1.6, true)
	# Gövde: tüylü, üstü açık; altta kabarık tüy topakları
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(0.85, 1.0))
	draw_circle(Vector2.ZERO, BAT_R * 0.55 + 1.5, ink)
	draw_circle(Vector2.ZERO, BAT_R * 0.55, body)
	draw_circle(Vector2(-2, -3), BAT_R * 0.36, fur)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _q > 0:
		for i in 5:
			draw_circle(Vector2(-8.0 + i * 4.0, 15.0 - absf(i - 2) * 1.5), 2.6, body.lightened(0.08))
	# Baş, kulaklar (iç kulak kızıl), kor gözler, küçük dişler
	draw_circle(Vector2(0, -7), 9.5, ink)
	draw_circle(Vector2(0, -7), 8.5, body)
	draw_circle(Vector2(-2, -9), 4.5, fur.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		draw_primitive(PackedVector2Array([Vector2(sx * 9.5, -9), Vector2(sx * 6.5, -25), Vector2(sx * 1.5, -12)]), PackedColorArray([body]), e)
		draw_primitive(PackedVector2Array([Vector2(sx * 7.5, -11), Vector2(sx * 6.5, -21), Vector2(sx * 3.5, -13)]), PackedColorArray([Color(0.5, 0.22, 0.22)]), e)
		draw_polyline(PackedVector2Array([Vector2(sx * 9.5, -9), Vector2(sx * 6.5, -25), Vector2(sx * 1.5, -12)]), ink, 1.5, true)
	var eg := 0.7 + 0.3 * sin(_t * 8.0)
	if chasing:
		eg = 1.0
	for ex: float in [-4.5, 3.5]:
		FxTex.glow(self, Vector2(ex, -8), 9.0 + 4.0 * eg, Color(ember, 0.55 * eg))
		draw_circle(Vector2(ex, -8), 2.6, Color(ember.r, ember.g + 0.2 * eg, ember.b, 1.0))
		draw_circle(Vector2(ex - 0.6, -8.8), 0.9, Color(1, 0.95, 0.8, eg))
	draw_primitive(PackedVector2Array([Vector2(-3, -3), Vector2(-1.5, -3), Vector2(-2.2, 0)]), PackedColorArray([Color(0.95, 0.92, 0.88)]), e)
	draw_primitive(PackedVector2Array([Vector2(1.5, -3), Vector2(3, -3), Vector2(2.2, 0)]), PackedColorArray([Color(0.95, 0.92, 0.88)]), e)
	if gave_up:
		modulate.a = maxf(0.0, modulate.a - 0.03)
	if _hit_fx > 0.0:
		draw_circle(Vector2.ZERO, BAT_R + 10.0, Color(1, 0.8, 0.6, 0.4 * _hit_fx))
