extends Node2D
## Oyuncu: küçük ateş. Görseli tamamen kodla çiziliyor (doku dosyası yok).

## Alev görünümleri. "unlock": açmak için gereken en iyi skor.
const SKINS := [
	{"name": "Klasik", "unlock": 0, "outer": Color(1.0, 0.36, 0.08), "mid": Color(1.0, 0.66, 0.18), "core": Color(1.0, 0.95, 0.78), "glow": Color(1.0, 1.0, 1.0), "spark": Color(1.0, 0.5, 0.1)},
	{"name": "Altın", "unlock": 200, "outer": Color(1.0, 0.62, 0.05), "mid": Color(1.0, 0.86, 0.3), "core": Color(1.0, 1.0, 0.9), "glow": Color(1.0, 0.95, 0.55), "spark": Color(1.0, 0.85, 0.3)},
	{"name": "Mavi", "unlock": 400, "outer": Color(0.18, 0.45, 1.0), "mid": Color(0.45, 0.75, 1.0), "core": Color(0.92, 0.97, 1.0), "glow": Color(0.35, 0.6, 1.4), "spark": Color(0.5, 0.8, 1.0)},
	{"name": "Mor", "unlock": 700, "outer": Color(0.62, 0.2, 0.95), "mid": Color(0.88, 0.5, 1.0), "core": Color(1.0, 0.9, 1.0), "glow": Color(0.85, 0.45, 1.3), "spark": Color(0.9, 0.5, 1.0)},
	{"name": "Kıvılcım", "unlock": 1500, "outer": Color(1.0, 0.3, 0.12), "mid": Color(1.0, 0.75, 0.3), "core": Color(1.0, 1.0, 0.95), "glow": Color(1.2, 0.8, 0.5), "spark": Color(1.0, 0.8, 0.35), "rain": true},
	{"name": "Zümrüt", "unlock": 0, "outer": Color(0.05, 0.75, 0.45), "mid": Color(0.4, 1.0, 0.65), "core": Color(0.92, 1.0, 0.95), "glow": Color(0.4, 1.3, 0.75), "spark": Color(0.5, 1.0, 0.7)},
	{"name": "Şafak", "unlock": 0, "outer": Color(1.0, 0.32, 0.5), "mid": Color(1.0, 0.68, 0.45), "core": Color(1.0, 0.96, 0.85), "glow": Color(1.3, 0.7, 0.8), "spark": Color(1.0, 0.75, 0.55)},
	{"name": "Yıldız", "unlock": 0, "outer": Color(0.55, 0.75, 1.0), "mid": Color(0.85, 0.92, 1.0), "core": Color(1.0, 1.0, 1.0), "glow": Color(0.9, 1.0, 1.4), "spark": Color(1.0, 0.95, 0.6)},
	{"name": "Yılbaşı", "unlock": 0, "outer": Color(0.9, 0.12, 0.15), "mid": Color(1.0, 0.55, 0.45), "core": Color(1.0, 1.0, 0.95), "glow": Color(0.5, 1.25, 0.6), "spark": Color(0.45, 1.0, 0.55)},
]

var skin: int = 0

## 0..1 arası sıcaklık oranı (main.gd her karede ayarlar)
var heat: float = 1.0
## Dokununca kısa süreli parlama, 0..1
var flare: float = 0.0
## Ölüm animasyonu için küçülme çarpanı
var shrink: float = 1.0
var dead: bool = false
## Ateş seviyesi 1..10 (yükseltmelerden). Alev biraz büyür, parlar; yüksek seviyede taç ve hale
var level: int = 1:
	set(v):
		level = clampi(v, 1, 10)
		_apply_level()
## Rüzgâr kuvveti (main.gd ayarlar): alev ve kıvılcımlar bu yöne eğilir
var wind: Vector2 = Vector2.ZERO
## Yağmurdayken cızırdar, rengi soluklaşır
var wet: bool = false

var _spark_rain: bool = false
var _tweens: Array[Tween] = []
var _chill: float = 0.0
var _swell: float = 0.0
var _ember_glow: float = 0.0
var _smoke: CPUParticles2D
var _ring: float = 0.0       # toplama dalgası 0..1
var _ring_col: Color = Color.WHITE
var _gutter: float = 0.0     # düşük sıcaklıkta ani sönükleşme titremesi
var _smoking: bool = false

var _t: float = 0.0
var _jitter: float = 0.0

## Durum animasyonları (main her karede verir). Ağırlıklar yumuşakça geçer, ani sıçrama yok
var dive := false            # dalış: aşağı uzayan, öne eğik poz ve uzun iz
var motion := Vector2.ZERO   # dünyaya göre hız (px/sn): iz uzunluğu ve yükseliş esnemesi
var power_t := 0.0           # Güneş Patlaması büyük biçimi kalan süre
var tier := 0               # Isı = güç kademesi (3 = ALEV: daha büyük alev)
var blaze := false           # Alev Koşusu: alev biraz büyür (toplam büyüme SIZE_GROW_MAX ile sınırlı)
var _w_blaze := 0.0
var boost := 0.0            # alev atılımı 0..1: alev öne uzar, iz uzar
var _w_tier := 0.0
var _w_boost := 0.0
var edge_top := 0.0          # tavana yakınlık 0..1 (uyarı parıltısı)
var edge_bot := 0.0          # zemine yakınlık 0..1
var edge_top_dy := 0.0       # tavanın alevden dikey uzaklığı (yerel)
var edge_bot_dy := 0.0       # zeminin alevden dikey uzaklığı (yerel)
var _w_dive := 0.0
var _w_rise := 0.0
var _w_power := 0.0
var _w_edge_t := 0.0
var _w_edge_b := 0.0
var _hit_flash := 0.0
var _warm := 0.0             # ısı kazanınca kısa sıcak nabız halkası
var _last_heat := 1.0
var _fx: Array = []          # küçük yerel kıvılcımlar: [pos, vel, age, life, color, size]
var _glow: Sprite2D
## Geniş ve yumuşak sıcaklık halesi: ateşin çevresini ısıtır gibi
var _halo: Sprite2D
var _embers: CPUParticles2D


func _ready() -> void:
	_glow = Sprite2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.62, 0.25, 0.42))
	g.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	g.add_point(0.35, Color(1.0, 0.45, 0.12, 0.18))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_glow.texture = tex
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.show_behind_parent = true
	add_child(_glow)
	_halo = Sprite2D.new()
	_halo.texture = tex
	var hmat := CanvasItemMaterial.new()
	hmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.material = hmat
	_halo.show_behind_parent = true
	add_child(_halo)

	_embers = CPUParticles2D.new()
	_embers.amount = 28
	_embers.lifetime = 0.9
	_embers.local_coords = false
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_embers.emission_sphere_radius = 10.0
	_embers.direction = Vector2(-0.3, -1.0)
	_embers.spread = 25.0
	_embers.initial_velocity_min = 60.0
	_embers.initial_velocity_max = 150.0
	_embers.gravity = Vector2(-220.0, -40.0)
	_embers.scale_amount_min = 2.0
	_embers.scale_amount_max = 4.5
	# Daha doğal kıvılcım: hava direnci, hafif kıvrılma, sönerek küçülme
	_embers.damping_min = 10.0
	_embers.damping_max = 40.0
	_embers.tangential_accel_min = -60.0
	_embers.tangential_accel_max = 60.0
	_embers.lifetime_randomness = 0.4
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(0.7, 0.8))
	fade.add_point(Vector2(1.0, 0.0))
	_embers.scale_amount_curve = fade
	_embers.position = Vector2(0, -10)
	add_child(_embers)

	# Sönünce yükselen ince duman
	_smoke = CPUParticles2D.new()
	_smoke.emitting = false
	_smoke.amount = 30
	_smoke.lifetime = 2.0
	_smoke.local_coords = false
	_smoke.direction = Vector2(0, -1)
	_smoke.spread = 12.0
	_smoke.initial_velocity_min = 30.0
	_smoke.initial_velocity_max = 60.0
	_smoke.gravity = Vector2(-90.0, -20.0)
	_smoke.scale_amount_min = 6.0
	_smoke.scale_amount_max = 14.0
	var sramp := Gradient.new()
	sramp.set_color(0, Color(0.5, 0.48, 0.47, 0.35))
	sramp.set_color(1, Color(0.3, 0.3, 0.3, 0.0))
	_smoke.color_ramp = sramp
	add_child(_smoke)
	set_skin(skin)


func set_skin(i: int) -> void:
	skin = clampi(i, 0, SKINS.size() - 1)
	if _embers == null:
		return
	var sk: Dictionary = SKINS[skin]
	var spark: Color = sk["spark"]
	var core: Color = sk["core"]
	var ramp := Gradient.new()
	ramp.set_color(0, Color(core, 1.0))
	ramp.set_color(1, Color(spark.darkened(0.4), 0.0))
	ramp.add_point(0.4, Color(spark, 0.9))
	_embers.color_ramp = ramp
	_glow.self_modulate = sk["glow"]
	_spark_rain = sk.get("rain", false)
	_embers.amount = 70 if _spark_rain else 28
	_apply_level()
	_embers.lifetime = 1.3 if _spark_rain else 0.9
	_embers.initial_velocity_max = 230.0 if _spark_rain else 150.0


## Seviyeye göre kıvılcım sayısı (8+ seviyede taç kıvılcımları)
func _apply_level() -> void:
	if _embers == null:
		return
	var base := 70 if _spark_rain else 28
	_embers.amount = base + (level - 1) * 2 + (14 if level >= 8 else 0)


const SIZE_GROW_MAX := 0.3   # geçici büyümeler toplamı en fazla %30
const SIZE_MAX := 1.55       # _size() üst sınırı (eskiden ~4 kata kadar çıkabiliyordu)


func _level_boost() -> float:
	return minf(1.05 + float(level - 1) * 0.01, 1.15)   # seviye büyütmesi en fazla %15


func reset() -> void:
	tier = 0
	boost = 0.0
	blaze = false
	_w_blaze = 0.0
	for tw in _tweens:
		if tw.is_valid():
			tw.kill()
	_tweens.clear()
	dead = false
	_cheer = 0.0
	dive = false
	power_t = 0.0
	_w_dive = 0.0
	_w_rise = 0.0
	_w_power = 0.0
	_hit_flash = 0.0
	_warm = 0.0
	_last_heat = 1.0
	_fx.clear()
	shrink = 1.0
	flare = 0.0
	heat = 1.0
	_chill = 0.0
	_ember_glow = 0.0
	_ring = 0.0
	_gutter = 0.0
	_smoking = false
	wind = Vector2.ZERO
	wet = false
	_embers.emitting = true
	_smoke.emitting = false


func do_flare() -> void:
	flare = 1.0


## Yakıt toplayınca dışa doğru genişleyen ısı halkası
func pulse_ring(col: Color) -> void:
	_ring = 1.0
	_ring_col = col


## Esneme yayı: dokununca alev uzar-incelir, yere çarpınca basılır, sonra yaylanarak oturur
var _sq := 0.0
var _sv := 0.0

## Yüz: alevin gözleri kırpar, gidiş yönüne ve düşüşe bakar, ısınınca mutlu kısılır, üşüyünce irileşir
var look := Vector2(1.0, 0.0)
var fear := 0.0
var _cheer := 0.0


## Bölüm bitince alev bir süre mutlu kalır
func cheer(t: float) -> void:
	if _cheer <= 0.0:
		kick(5.0)
		_spray(10, Vector2(0, -30), 160.0, -PI * 0.5, 1.1, Color(1.0, 0.85, 0.4), 0.6)
	_cheer = maxf(_cheer, t)


## Güneş Patlaması: 1,2 sn büyük, altın taçlı biçim
func grand(t := 1.2) -> void:
	power_t = maxf(power_t, t)
	_spray(18, Vector2(0, -20), 260.0, 0.0, PI, Color(1.0, 0.9, 0.5), 0.55)


## Kor tozu toplayınca küçük enerji patlaması
func energy_burst() -> void:
	_spray(6, Vector2(0, -16), 140.0, -PI * 0.5, PI * 0.9, Color(1.0, 0.92, 0.6), 0.35)


## Devam edince yeniden tutuşma: küçükten yaylanarak büyür, kıvılcımlar yükselir
func reignite() -> void:
	shrink = 0.25
	_ring = 1.0
	_ring_col = Color(1.0, 0.85, 0.45)
	flare = 1.0
	var tw := create_tween()
	_tweens.append(tw)
	tw.tween_property(self, "shrink", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_spray(22, Vector2(0, 10), 300.0, -PI * 0.5, 0.9, Color(1.0, 0.8, 0.35), 0.7)


## Yerel kıvılcım saçılımı (alevle birlikte taşınır, kısa ömürlü)
func _spray(n: int, at: Vector2, spd: float, dir: float, spread: float, col: Color, life: float) -> void:
	if _fx.size() > 80:
		return
	for i in n:
		var a := dir + randf_range(-spread, spread)
		var v := Vector2(cos(a), sin(a)) * spd * randf_range(0.45, 1.0)
		_fx.append([at, v, 0.0, life * randf_range(0.7, 1.0), col, randf_range(1.8, 3.6)])
var face := true
var shield_t := 0.0   # koruma kalan süre (main verir): alevin çevresinde kalkan
var magnet_t := 0.0   # mıknatıs kalan süre: çekim halkaları
var _hurt := 0.0      # hasar anı: kırmızı titreşim


## Hasar alınca kısa kırmızı titreşim ve geri sekme
func hurt() -> void:
	_hurt = 1.0
	_hit_flash = 1.0
	kick(-4.0)
	_spray(12, Vector2(0, -10), 320.0, 0.0, PI, Color(1.0, 0.95, 0.85), 0.32)
var _look := Vector2(1.0, 0.0)
var _blink := 0.0
var _blink_in := 2.5

# --- Yüz ifadeleri: main her kare verir (0..1). Tek baskın ifade seçilir, ağırlıklar yumuşak geçer.
var face_dust := 0.0     # kum fırtınası / sıcak dalga / bozkır tozu: gözler kısılır
var face_fog := 0.0      # zehirli sis içinde: sersemler
var face_cold := 0.0     # kar / ayaz: titrer
const EXPRS := ["fear", "dizzy", "squint", "boost", "wet", "cold", "fierce"]
var expr := "normal"
var _ew := {"fear": 0.0, "dizzy": 0.0, "squint": 0.0, "boost": 0.0, "wet": 0.0, "cold": 0.0, "fierce": 0.0}


## Baskın ifade; öncelik: darbe/korku > sis sersemliği > kısık göz > diğerleri
func pick_expr() -> String:
	if dead:
		return "normal"
	var scared := maxf(clampf((0.32 - heat) / 0.22, 0.0, 1.0), clampf(fear * 1.4, 0.0, 1.0))
	if _hurt > 0.05 or scared > 0.5:
		return "fear"
	if face_fog > 0.15:
		return "dizzy"
	if face_dust > 0.2:
		return "squint"
	if boost > 0.3:
		return "boost"
	if wet:
		return "wet"
	if face_cold > 0.3:
		return "cold"
	if tier >= 3:
		return "fierce"
	return "normal"


## İfadenin şu anki ağırlığı 0..1 (test ve çizim için)
func expr_w(k: String) -> float:
	return float(_ew.get(k, 0.0))


func kick(amount: float) -> void:
	_sv += amount


## Yakıt toplayınca alev bir an şişer
func swell(amount: float) -> void:
	_swell = maxf(_swell, amount)


## Soğuk akım çarpınca alev bir an mavileşip büzülür
func chill() -> void:
	_chill = 1.0


## Sönme: alev küçülür, kül parçacıkları savrulur.
func extinguish() -> void:
	dead = true
	power_t = 0.0
	_embers.emitting = false
	kick(-8.0)   # alev çökerken basılır
	# Çöken alevden yere süzülen birkaç kor
	for i in 9:
		_fx.append([Vector2(randf_range(-14.0, 14.0), randf_range(-20.0, 10.0)), Vector2(randf_range(-70.0, 70.0), randf_range(-120.0, -20.0)), 0.0, randf_range(1.0, 1.5), Color(1.0, 0.45, 0.12), randf_range(2.0, 3.4)])
	var ash := CPUParticles2D.new()
	ash.one_shot = true
	ash.explosiveness = 0.85
	ash.amount = 70
	ash.lifetime = 2.2
	ash.local_coords = false
	ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	ash.emission_sphere_radius = 14.0
	ash.direction = Vector2(0, -1)
	ash.spread = 180.0
	ash.initial_velocity_min = 30.0
	ash.initial_velocity_max = 170.0
	ash.gravity = Vector2(-60.0, 70.0)
	ash.damping_min = 20.0
	ash.damping_max = 60.0
	ash.scale_amount_min = 2.0
	ash.scale_amount_max = 5.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.55, 0.2, 1.0))
	ramp.set_color(1, Color(0.35, 0.33, 0.32, 0.0))
	ramp.add_point(0.15, Color(0.75, 0.7, 0.66, 1.0))
	ash.color_ramp = ramp
	get_parent().add_child(ash)
	ash.global_position = global_position
	ash.emitting = true
	get_tree().create_timer(3.0).timeout.connect(ash.queue_free)
	ash.emitting = true
	get_tree().create_timer(2.6).timeout.connect(ash.queue_free)

	_smoke.emitting = true
	get_tree().create_timer(1.4).timeout.connect(func() -> void: _smoke.emitting = false)
	_ember_glow = 1.0
	var tw2 := create_tween()
	_tweens.append(tw2)
	tw2.tween_interval(0.5)
	tw2.tween_property(self, "_ember_glow", 0.0, 1.8)
	var tw := create_tween()
	_tweens.append(tw)
	tw.tween_property(self, "shrink", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	_t += delta
	flare = maxf(0.0, flare - delta * 3.0)
	_chill = maxf(0.0, _chill - delta * 1.5)
	_swell = maxf(0.0, _swell - delta * 4.0)
	_sv += (-_sq * 260.0 - _sv * 13.0) * delta
	_sq = clampf(_sq + _sv * delta, -0.45, 0.45)
	_cheer = maxf(0.0, _cheer - delta)
	_hurt = maxf(0.0, _hurt - delta * 3.5)
	self_modulate = Color.WHITE.lerp(Color(1.0, 0.4, 0.35), _hurt * (0.55 + 0.45 * sin(_t * 45.0)))
	_update_states(delta)
	_look = _look.lerp(look, minf(1.0, delta * 8.0))
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 1.0
		_blink_in = randf_range(2.2, 4.8)
		if randf() < 0.2:
			_blink_in = 0.28   # ara sıra çift kırpma
	_blink = maxf(0.0, _blink - delta * 7.0)
	_embers.gravity = (Vector2(-200.0, 380.0) if _spark_rain else Vector2(-220.0, -40.0)) + wind * 0.35
	# Düşük sıcaklıkta, yağmurda ve rüzgârda titreme artar
	var weak := clampf(1.0 - heat / 0.6, 0.0, 1.0)   # sıcaklık %60'ın altına inince artar
	var shakiness := 0.05 + weak * weak * 0.45 + (0.12 if wet else 0.0) + minf(wind.length() / 6000.0, 0.15)
	_jitter = lerpf(_jitter, randf_range(-1.0, 1.0) * shakiness, 0.35)
	_ring = maxf(0.0, _ring - delta * 2.6)
	# Zayıf alev ara sıra bir an çöker: "sönüyor" hissi
	_gutter = maxf(0.0, _gutter - delta * 5.0)
	if not dead and randf() < delta * weak * weak * 6.0:
		_gutter = randf_range(0.5, 1.0)
	# Çok düşük sıcaklıkta tütmeye başlar
	var smoke_now := not dead and heat < 0.28
	if not dead and smoke_now != _smoking:
		_smoking = smoke_now
		_smoke.emitting = smoke_now

	var s := _size()
	_glow.scale = Vector2.ONE * s * (1.85 + flare * 0.8)
	_glow.modulate.a = clampf(0.15 + heat * heat * 1.05 + flare * 0.4, 0.0, 1.0) * shrink * (1.0 - _gutter * 0.5)
	# Sıcaklık halesi: yavaş nefes alır, sıcaklıkla büyür
	var breath := 1.0 + 0.06 * sin(_t * 1.7)
	# Seviye halesi sınırlı: yüksek ateş seviyesinde hale ekranı turuncuya boğmasın (en fazla 3.8)
	_halo.scale = Vector2.ONE * s * minf(3.4 + float(level) * 0.04, 3.8) * breath
	_halo.modulate = Color(1.0, 0.6, 0.3, clampf(heat * 0.32, 0.0, 0.32) * shrink * (1.0 - _gutter * 0.6))
	_halo.self_modulate = _glow.self_modulate
	_embers.modulate.a = clampf(heat * 1.2 - 0.1 + flare, 0.0, 1.0)
	_embers.speed_scale = lerpf(0.5, 1.0, heat)
	queue_redraw()


func _update_states(delta: float) -> void:
	_hit_flash = maxf(0.0, _hit_flash - delta * 9.0)
	_warm = maxf(0.0, _warm - delta * 2.8)
	power_t = maxf(0.0, power_t - delta)
	if not dead and heat - _last_heat > 0.03:
		_warm = 1.0
	_last_heat = heat
	var k := minf(1.0, delta * 10.0)
	_w_dive = lerpf(_w_dive, 1.0 if dive and not dead else 0.0, k)
	var rise := clampf((-motion.y - 380.0) / 420.0, 0.0, 1.0) if not dead else 0.0
	_w_rise = lerpf(_w_rise, rise, k)
	_w_power = lerpf(_w_power, 1.0 if power_t > 0.0 else 0.0, minf(1.0, delta * 7.0))
	_w_tier = lerpf(_w_tier, 1.0 if tier >= 3 and not dead else 0.0, minf(1.0, delta * 4.0))
	_w_blaze = lerpf(_w_blaze, 1.0 if blaze and not dead else 0.0, minf(1.0, delta * 5.0))
	_w_boost = lerpf(_w_boost, boost if not dead else 0.0, minf(1.0, delta * 12.0))
	_w_edge_t = lerpf(_w_edge_t, 0.0 if dead else edge_top, k)
	_w_edge_b = lerpf(_w_edge_b, 0.0 if dead else edge_bot, k)
	expr = pick_expr()
	var ek := minf(1.0, delta * 9.0)
	for key: String in EXPRS:
		_ew[key] = lerpf(float(_ew[key]), 1.0 if key == expr else 0.0, ek)
	for f in _fx:
		f[2] += delta
		f[1] *= maxf(0.0, 1.0 - delta * 3.0)
		f[1].y += 260.0 * delta
		f[0] += f[1] * delta
	if not _fx.is_empty():
		_fx = _fx.filter(func(f: Array) -> bool: return f[2] < f[3])


func _size() -> float:
	# Sıcaklık düştükçe belirgin küçülür (eğri: yüksek sıcaklıkta yavaş, düşükte hızlı)
	var h := clampf(heat, 0.0, 1.0)
	var base := lerpf(0.28, 1.2, 1.0 - (1.0 - h) * (1.0 - h) * 0.35 - (1.0 - h) * 0.65)
	# Büyütmeler toplanır ve sınırlanır: alev hiçbir durumda ekranı kaplamaz
	var grow := flare * 0.2 + _swell * 0.25 + _w_power * 0.15 + _w_tier * 0.08 + _w_boost * 0.06 + _w_blaze * 0.18
	grow = minf(grow, SIZE_GROW_MAX)
	var sz := base * _level_boost() * (1.0 - _gutter * 0.35) * (1.0 + _jitter) * (1.0 - _chill * 0.3) * (1.0 + grow) * shrink
	return minf(sz, SIZE_MAX)


func _draw() -> void:
	# Kahraman ekranda okunsun: çizim boyutu %15 büyük (çarpışma main.gd'de ayrı)
	var s := _size() * 1.15
	if _ember_glow > 0.0:
		# Sönmüş: geriye kalan küçük kor yavaşça kararır
		var pulse := 0.75 + 0.25 * sin(_t * 7.0)
		draw_circle(Vector2(0, 30), 9.0 * _ember_glow, Color(1.0, 0.3, 0.08, 0.25 * _ember_glow * pulse))
		draw_circle(Vector2(0, 30), 4.0, Color(1.0, 0.4 * _ember_glow, 0.1, _ember_glow * pulse))
	if s <= 0.01:
		_draw_fx()
		return
	var lean := clampf(wind.x / 900.0, -1.2, 1.2)
	var sway := sin(_t * 9.0) * 0.25 + sin(_t * 23.0) * 0.12 + _jitter * 2.0 + lean
	_draw_edges()
	_draw_streak(s)
	if _warm > 0.0 and not dead:
		# Isı kazancı: içten dışa yayılan sıcak, dolgun nabız
		var wr := (34.0 + (1.0 - _warm) * 46.0) * s
		draw_circle(Vector2(0, -8.0 * s), wr, Color(1.0, 0.55, 0.2, 0.16 * _warm))
		draw_arc(Vector2(0, -8.0 * s), wr, 0.0, TAU, 32, Color(1.0, 0.75, 0.35, 0.4 * _warm), 2.0 + 2.0 * _warm)
	if _w_power > 0.01:
		_draw_corona(s)
	if _ring > 0.0:
		var rr := (1.0 - _ring) * 120.0 + 20.0
		draw_arc(Vector2(0, -10), rr, 0.0, TAU, 48, Color(_ring_col, _ring * 0.7), 3.0 + _ring * 5.0)
	var cold := clampf((1.0 - heat) * 1.3 + _chill * 0.8 + (0.15 if wet else 0.0), 0.0, 1.0)
	var sk: Dictionary = SKINS[skin]
	var o0: Color = sk["outer"]
	var m0: Color = sk["mid"]
	var c0: Color = sk["core"]
	var outer := Color(o0, 0.92).lerp(Color(o0.darkened(0.45), 0.9), cold * 0.6)
	var mid := Color(m0, 0.95).lerp(Color(o0.darkened(0.1), 0.9), cold * 0.7)
	var core := Color(c0, 1.0).lerp(Color(m0, 0.9), cold)
	# Soluklaşma: renk griye kayar, saydamlaşır
	var pale := clampf(1.0 - heat / 0.45, 0.0, 1.0)
	var ash := Color(0.55, 0.42, 0.38)
	outer = outer.lerp(Color(ash, 0.55), pale * 0.7)
	mid = mid.lerp(Color(ash.lightened(0.2), 0.6), pale * 0.6)
	core = core.lerp(Color(0.85, 0.6, 0.45, 0.7), pale * 0.6)
	if _chill > 0.0:
		var ice := Color(0.55, 0.8, 1.0, 0.95)
		outer = outer.lerp(ice, _chill * 0.6)
		mid = mid.lerp(ice, _chill * 0.5)
		core = core.lerp(Color(0.9, 0.97, 1.0), _chill * 0.5)
	# Kritik enerji: alev kızarır, dibinde kırmızı kor nabız gibi atar
	var crit := clampf(1.0 - heat / 0.25, 0.0, 1.0) if not dead else 0.0
	if crit > 0.0:
		var hb := 0.5 + 0.5 * sin(_t * (6.0 + crit * 6.0))
		var ember_red := Color(0.95, 0.18, 0.06)
		outer = outer.lerp(Color(ember_red, 0.85), crit * (0.45 + 0.3 * hb))
		mid = mid.lerp(Color(1.0, 0.35, 0.12, 0.9), crit * 0.4)
		draw_circle(Vector2(0, 8.0 * s), (26.0 + 10.0 * hb) * s, Color(1.0, 0.15, 0.05, 0.16 * crit * (0.5 + hb)))
	var base_h := 50.0 * s
	# Esneme: pivot alevin dibinde; hacim korunsun diye en, boyun tersine değişir
	# Duruş: dalışta aşağı uzar ve öne eğilir (uç geride kalır), hızlı yükselişte incelir-uzar
	var sy := 1.0 + _sq + _w_dive * 0.32 + _w_rise * 0.14
	var sx := 1.0 / sqrt(maxf(sy, 0.3))
	var rot := _w_dive * -0.55 + _w_rise * -0.12
	draw_set_transform(Vector2(0, base_h * (1.0 - sy)), rot, Vector2(sx, sy))
	# Seviye 5+: alevin çevresinde yavaş dönen ince ısı halkası
	if level >= 5 and heat > 0.3:
		var ra := 42.0 * s
		var a0 := _t * 0.8
		draw_arc(Vector2(0, -6 * s), ra, a0, a0 + PI * 0.6, 24, Color(o0, 0.18 * heat), 2.0)
		draw_arc(Vector2(0, -6 * s), ra, a0 + PI, a0 + PI * 1.6, 24, Color(o0, 0.18 * heat), 2.0)
	# Seviye 3+: iki yanda küçük alev dilleri
	if level >= 3:
		var side := 0.55 + 0.1 * sin(_t * 7.0)
		_flame_at(Vector2(-14.0 * s, 4.0 * s), 11.0 * s, base_h * side, sway * 1.2, Color(outer, outer.a * 0.85))
		_flame_at(Vector2(14.0 * s, 4.0 * s), 11.0 * s, base_h * (1.1 - side), sway * 1.2, Color(outer, outer.a * 0.85))
	_flame(26.0 * s, base_h, sway, outer, 0.0)
	_flame(18.0 * s, base_h * 0.7, sway * 0.8, mid, base_h - base_h * 0.7)
	_flame(10.0 * s, base_h * 0.42, sway * 0.5, core, base_h - base_h * 0.42 + 2.0 * s)
	# Çekirdekte sıcak beyaz parıltı
	draw_circle(Vector2(sway * 2.0, base_h * 0.62), 11.0 * s, Color(core, 0.28 * heat))
	# Uçtan kopup yükselen küçük alev dilleri: ateş canlı görünsün
	if heat > 0.3 and not dead:
		for k in 2:
			var tk := fposmod(_t * 1.6 + k * 0.5, 1.0)
			var fade := 1.0 - tk
			if fade < 0.12 or s < 0.2:
				continue
			_flame_at(Vector2(sway * 22.0 * s + (k * 2 - 1) * 4.0 * s, -base_h - 6.0 * s - tk * 30.0 * s),
				5.5 * s * fade, 9.0 * s * fade, sway, Color(mid, mid.a * 0.85 * fade * heat))
	if face and s > 0.3:
		_draw_face(s, base_h, sway)
	# Güçlü alev: tepesinde dönen parlak kıvılcımlar
	if heat > 0.75 and not dead:
		var st := clampf((heat - 0.75) / 0.25, 0.0, 1.0)
		for i in 3:
			var an := _t * 2.4 + TAU * float(i) / 3.0
			var sp := Vector2(cos(an) * 30.0, -78.0 + sin(an) * 8.0) * s
			draw_circle(sp, 3.2 * s, Color(1.0, 0.9, 0.55, 0.75 * st))
			draw_circle(sp, 6.5 * s, Color(1.0, 0.7, 0.3, 0.18 * st))
	# Seviye 10: efsanevi ateş, beyaz-altın parıldayan çekirdek
	if level >= 10 and heat > 0.3:
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		draw_circle(Vector2(0, base_h * 0.55), 7.0 * s, Color(1.0, 0.97, 0.85, 0.35 + 0.3 * pulse))
	if _hit_flash > 0.0:
		# Darbe anı: kısa beyaz parlama
		_flame(28.0 * s, base_h * 1.05, sway, Color(1, 1, 1, 0.75 * _hit_flash), 0.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_fx()
	_draw_powers(s)


## Etkin güçlendiricilerin görüntüsü: kalkan baloncuğu ve mıknatıs halkaları (bitmeye yakın yanıp söner)
func _draw_powers(s: float) -> void:
	if dead:
		return
	var c := Vector2(0, -14.0 * s)
	if shield_t > 0.0:
		var a := 1.0 if shield_t > 2.0 else (0.35 + 0.65 * absf(sin(_t * 10.0)))
		var r := 62.0 * s * (1.0 + 0.03 * sin(_t * 5.0))
		draw_circle(c, r, Color(0.55, 0.85, 1.0, 0.1 * a))
		draw_arc(c, r, 0.0, TAU, 48, Color(0.7, 0.92, 1.0, 0.75 * a), 3.0, true)
		for i in 3:
			var a0 := _t * 1.6 + TAU * i / 3.0
			draw_arc(c, r - 6.0, a0, a0 + 0.9, 12, Color(1, 1, 1, 0.55 * a), 2.0, true)
	if magnet_t > 0.0:
		var a2 := 1.0 if magnet_t > 2.0 else (0.35 + 0.65 * absf(sin(_t * 10.0)))
		for i in 2:
			var k := fmod(_t * 0.9 + i * 0.5, 1.0)
			draw_arc(c, lerpf(120.0, 50.0, k) * s, 0.0, TAU, 40, Color(1.0, 0.85, 0.4, 0.35 * (1.0 - k) * a2), 2.0, true)


func _draw_face(s: float, base_h: float, sway: float) -> void:
	var wf := expr_w("fear")
	var wd := expr_w("dizzy")
	var wsq := expr_w("squint")
	var wb := expr_w("boost")
	var ww := expr_w("wet")
	var wc := expr_w("cold")
	var wfi := expr_w("fierce")
	var c := Vector2(sway * 3.0 * s + _look.x * 2.0 * s, base_h * 0.42)
	# Sersemlik: yüz yavaşça yalpalar; soğuk: hızlı titreme
	c += Vector2(sin(_t * 4.2) * 2.6, cos(_t * 3.1) * 1.4) * s * wd
	c.x += sin(_t * 47.0) * 0.9 * s * wc
	var gap := 7.5 * s
	var ink := Color(0.16, 0.05, 0.03, 0.92)
	var happy := (1.0 if _cheer > 0.0 else clampf(_swell * 1.6, 0.0, 1.0)) * (1.0 - maxf(wf, maxf(wd, wsq)))
	var raw_sc := maxf(clampf((0.32 - heat) / 0.22, 0.0, 1.0), clampf(fear * 1.4, 0.0, 1.0))
	var scared := maxf(raw_sc, wf * 0.8) * (1.0 - wd)
	var sq := clampf(_chill, 0.0, 1.0)
	if dead:
		# Sönerken gözler hüzünle kapanır
		for side: float in [-1.0, 1.0]:
			draw_arc(c + Vector2(side * gap, -1.0 * s), 3.8 * s, PI * 0.15, PI * 0.85, 8, ink, 2.0 * s)
		return
	# Soğuk: mavi yanaklar
	if wc > 0.02:
		for side: float in [-1.0, 1.0]:
			draw_circle(c + Vector2(side * (gap + 3.5 * s), 5.5 * s), 3.4 * s, Color(0.45, 0.72, 1.0, 0.6 * wc))
	for side: float in [-1.0, 1.0]:
		var e := c + Vector2(side * gap, 0.0)
		if happy > 0.45:
			# Mutlu: ^ ^ biçiminde kapalı gözler
			draw_arc(e + Vector2(0, 2.0 * s), 4.2 * s, PI * 1.15, PI * 1.85, 8, ink, 2.2 * s)
			continue
		var rx := 4.6 * s * (1.0 + scared * 0.2) * (1.0 + wb * 0.18)
		var ry := 5.8 * s * (1.0 + scared * 0.25) * (1.0 - sq * 0.55) * (1.0 + wb * 0.25) * (1.0 - wsq * 0.72)
		var open := absf(_blink * 2.0 - 1.0) if _blink > 0.0 else 1.0
		if ww > 0.01:
			# Yağmur: gözler sık sık sıkıca kırpılır
			var hb := pow(maxf(0.0, sin(_t * 5.5)), 6.0)
			open = minf(open, 1.0 - hb * ww * 0.92)
		ry *= maxf(0.12, open)
		var pts := PackedVector2Array()
		for i in 14:
			var a := TAU * float(i) / 14.0
			pts.append(e + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, Color(1.0, 0.98, 0.92, 0.97))
		if wd > 0.02:
			# Sis: dönen sarmal gözler
			var sp := PackedVector2Array()
			for i in 18:
				var u := float(i) / 17.0
				var an := (u * TAU * 1.7 + _t * 7.0) * side
				sp.append(e + Vector2(cos(an) * rx, sin(an) * ry) * u * 0.9)
			draw_polyline(sp, Color(ink, ink.a * wd), 1.3 * s, true)
		if open > 0.35 and wd < 0.97:
			var pr := 2.7 * s * (1.0 - scared * 0.35) * (1.0 - wb * 0.3) * (1.0 - wsq * 0.25)
			var po := Vector2(_look.x * (rx - pr) * 0.55, clampf(_look.y, -1.0, 1.0) * maxf(ry - pr, 0.0) * 0.5)
			draw_circle(e + po, minf(pr, maxf(ry, 1.0 * s)), Color(ink, ink.a * (1.0 - wd)))
			draw_circle(e + po + Vector2(-0.9, -1.1) * s, 0.9 * s, Color(1, 1, 1, 0.9 * (1.0 - wd) * (1.0 - wsq)))
		if wsq > 0.02:
			# Kısık göz: üstten eğik inen kalın kapak ve alt kapak çizgisi
			var lid := Color(ink, ink.a * wsq)
			draw_line(e + Vector2(side * rx * 1.35, -ry - 2.4 * s), e + Vector2(-side * rx * 1.25, -ry - 0.3 * s), lid, 2.4 * s, true)
			draw_line(e + Vector2(-rx * 0.9, ry + 0.8 * s), e + Vector2(rx * 0.9, ry + 0.8 * s), Color(lid, lid.a * 0.6), 1.4 * s, true)
		if wfi > 0.02:
			# ALEV: kararlı, çatık kaşlar
			draw_line(e + Vector2(side * rx * 1.3, -ry - 5.2 * s), e + Vector2(-side * rx * 0.9, -ry - 1.6 * s), Color(ink, ink.a * wfi), 2.6 * s, true)
		if wf > 0.3:
			# Korku: yukarı kalkık, endişeli kaşlar
			draw_line(e + Vector2(side * rx * 1.1, -ry - 2.0 * s), e + Vector2(-side * rx * 0.8, -ry - 4.6 * s), Color(ink, ink.a * (wf - 0.3) * 1.4), 1.8 * s, true)
	_draw_mouth(c, s, ink, happy, scared, wd, wsq, wc, wfi, wb)
	_draw_face_fx(c, s, gap, wd, wsq, ww, wb)


## Ağız: baskın ifadeye göre biçim değişir (ağırlık 0,4'ü geçince)
func _draw_mouth(c: Vector2, s: float, ink: Color, happy: float, scared: float, wd: float, wsq: float, wc: float, wfi: float, wb: float) -> void:
	var m := c + Vector2(0.0, 8.5 * s)
	var best := maxf(maxf(wd, wsq), maxf(maxf(wc, wfi), wb))
	if best > 0.4 and scared < 0.5 and happy < 0.45:
		var col := Color(ink, ink.a * best)
		if best == wd:
			# Dalgalı, sersem ağız
			var wv := PackedVector2Array()
			for i in 7:
				var x := (float(i) / 6.0 - 0.5) * 9.0 * s
				wv.append(m + Vector2(x, sin(float(i) * 1.6 + _t * 6.0) * 1.3 * s))
			draw_polyline(wv, col, 1.5 * s, true)
		elif best == wsq:
			# Sıkılmış dudak: kısa, düz, kenarı aşağı
			draw_polyline(PackedVector2Array([m + Vector2(-4.0 * s, 1.2 * s), m + Vector2(-1.5 * s, 0.0), m + Vector2(2.0 * s, 0.3 * s), m + Vector2(4.0 * s, 1.4 * s)]), col, 1.6 * s, true)
		elif best == wc:
			# Takırdayan dişler
			var ch := absf(sin(_t * 38.0)) * 1.0 * s
			var r := Rect2(m + Vector2(-4.5 * s, -1.8 * s - ch * 0.5), Vector2(9.0 * s, 3.6 * s + ch))
			draw_rect(r, Color(1.0, 1.0, 1.0, 0.95 * best))
			draw_rect(r, col, false, 1.1 * s)
			draw_line(r.position + Vector2(0, r.size.y * 0.5), r.position + Vector2(r.size.x, r.size.y * 0.5), Color(col, col.a * 0.7), 0.8 * s)
			for k in 3:
				var x2 := r.position.x + r.size.x * float(k + 1) / 4.0
				draw_line(Vector2(x2, r.position.y), Vector2(x2, r.end.y), Color(col, col.a * 0.7), 0.8 * s)
		elif best == wfi:
			# Kararlı: yanları hafif kalkık, gergin çizgi
			draw_polyline(PackedVector2Array([m + Vector2(-4.5 * s, -0.6 * s), m + Vector2(0.0, 0.8 * s), m + Vector2(4.5 * s, -1.2 * s)]), col, 1.8 * s, true)
		else:
			# Atılım: rüzgârda açık kalan oval ağız
			var op := PackedVector2Array()
			for i in 12:
				var a := TAU * float(i) / 12.0
				op.append(m + Vector2(cos(a) * 2.6 * s, sin(a) * 3.4 * s))
			draw_colored_polygon(op, Color(0.35, 0.08, 0.05, 0.9 * best))
		return
	if scared > 0.5 and happy < 0.45:
		# Korku: küçük "o" ağız
		draw_arc(m + Vector2(0.0, 0.5 * s), 2.0 * s, 0.0, TAU, 10, Color(ink, 0.85), 1.4 * s)
	elif happy > 0.2 or heat > 0.7:
		draw_arc(m, 3.2 * s, PI * 0.15, PI * 0.85, 8, Color(ink, ink.a * maxf(happy, 0.6)), 1.6 * s)


## İfadenin çevre parçaları: sis yıldızları ve "?", kum taneleri ve öksürük, yağmur damlası, hız çizgileri
func _draw_face_fx(c: Vector2, s: float, gap: float, wd: float, wsq: float, ww: float, wb: float) -> void:
	if wd > 0.02:
		for i in 3:
			var an := _t * 3.2 + TAU * float(i) / 3.0
			var p := c + Vector2(cos(an) * 17.0 * s, -15.0 * s + sin(an) * 5.0 * s)
			var front := 0.55 + 0.45 * sin(an)
			var col := Color(1.0, 0.95, 0.55, wd * (0.5 + 0.5 * front))
			var r := (2.2 + 1.2 * front) * s
			draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), col, 1.4 * s, true)
			draw_line(p + Vector2(0, -r), p + Vector2(0, r), col, 1.4 * s, true)
			draw_circle(p, r * 0.4, col)
		var q := c + Vector2(14.0 * s + sin(_t * 2.6) * 4.0 * s, -26.0 * s + sin(_t * 3.7) * 2.0 * s)
		var fs := maxi(8, int(15.0 * s))
		draw_string(ThemeDB.fallback_font, q + Vector2(1, 1), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.1, 0.2, 0.05, 0.6 * wd))
		draw_string(ThemeDB.fallback_font, q, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.8, 1.0, 0.5, 0.95 * wd))
	if wsq > 0.02:
		# Yüze çarpan kum taneleri (sağdan sola, rüzgâr yönünde)
		for i in 7:
			var k := fposmod(_t * 1.7 + float(i) * 0.37, 1.0)
			var y := c.y + sin(float(i) * 2.3) * 9.0 * s
			var x := c.x + lerpf(34.0, -2.0, k) * s
			draw_circle(Vector2(x, y), (0.9 + 0.5 * float(i % 3)) * s, Color(0.93, 0.78, 0.5, wsq * (1.0 - k) * 0.95))
		# Ara sıra küçük öksürük bulutu
		var ck := fposmod(_t, 1.7) / 1.7
		if ck < 0.4:
			var u := ck / 0.4
			var cp := c + Vector2(-(3.0 + u * 12.0) * s, (9.0 - u * 5.0) * s)
			draw_circle(cp, (2.0 + u * 5.0) * s, Color(0.85, 0.8, 0.72, wsq * 0.45 * (1.0 - u)))
			draw_circle(cp + Vector2(-3.0, -2.0) * s, (1.4 + u * 3.0) * s, Color(0.9, 0.86, 0.78, wsq * 0.35 * (1.0 - u)))
	if ww > 0.02:
		# Alından süzülen damla
		var dk := fposmod(_t * 0.9, 1.0)
		var dp := c + Vector2(gap + 5.5 * s, lerpf(-9.0, 11.0, dk) * s)
		var dcol := Color(0.55, 0.8, 1.0, ww * (1.0 - dk * 0.6))
		draw_colored_polygon(PackedVector2Array([dp + Vector2(0, -4.5 * s), dp + Vector2(1.8 * s, -0.4 * s), dp + Vector2(-1.8 * s, -0.4 * s)]), dcol)
		draw_circle(dp, 1.9 * s, dcol)
		draw_circle(dp + Vector2(-0.6, -0.6) * s, 0.6 * s, Color(1, 1, 1, ww * 0.8))
	if wb > 0.02:
		# Atılım: yüzün arkasında akan hız çizgileri
		for i in 3:
			var k2 := fposmod(_t * 3.0 + float(i) * 0.33, 1.0)
			var y2 := c.y + (float(i) - 1.0) * 7.0 * s
			var x0 := c.x - (16.0 + k2 * 22.0) * s
			draw_line(Vector2(x0, y2), Vector2(x0 - (10.0 + 6.0 * float(i % 2)) * s, y2), Color(1.0, 0.97, 0.85, wb * 0.75 * (1.0 - k2)), 1.6 * s, true)


func _flame_at(off: Vector2, w: float, h: float, sway: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var t := TAU * float(i) / 20.0
		var y := -h * cos(t)
		var k := (h - y) / (2.0 * h)
		pts.append(off + Vector2(w * sin(t) * sin(t * 0.5) + sway * w * k * k, y + h * 0.5))
	draw_colored_polygon(pts, col)


## Damla biçimli alev katmanı. Alt kısmı yuvarlak, ucu yukarıda.
func _flame(w: float, h: float, sway: float, col: Color, y_off: float) -> void:
	var pts := PackedVector2Array()
	var n := 28
	for i in n:
		var t := TAU * float(i) / float(n)
		var x := w * sin(t) * sin(t * 0.5)
		var y := -h * cos(t)
		var k := (h - y) / (2.0 * h)  # üstte 1, altta 0
		x += sway * w * k * k
		pts.append(Vector2(x, y + y_off))
	draw_colored_polygon(pts, col)


## Hız izi: gidişin tersine incelen ışık kuyruğu; boyu hızla, dalışta daha da uzar
func _draw_streak(s: float) -> void:
	if dead:
		return
	var v := motion
	var sp := v.length()
	var ln := clampf((sp - 420.0) * 0.11, 0.0, 70.0) + _w_dive * 90.0 + _w_power * 30.0 + _w_boost * 120.0
	if _w_boost > 0.05 and sp < 400.0:
		v = Vector2(1.0, 0.0) * 400.0   # atılımda iz her zaman geriye uzar
		sp = 400.0
	if ln < 4.0 or sp < 1.0:
		return
	var back := -v / sp
	var side := back.orthogonal()
	var w := 15.0 * s
	var c := Vector2(0, -6.0 * s)
	var col: Color = SKINS[skin]["outer"]
	var a := clampf(ln / 60.0, 0.0, 1.0) * (0.32 + 0.3 * _w_boost) * heat
	# Dışbükey dörtgen (öz-kesişmez)
	var pts := PackedVector2Array([c + side * w, c + back * ln * 0.35 + side * w * 0.6, c + back * ln, c + back * ln * 0.35 - side * w * 0.6, c - side * w])
	draw_colored_polygon(pts, Color(col, a))
	var pts2 := PackedVector2Array([c + side * w * 0.45, c + back * ln * 0.7, c - side * w * 0.45])
	draw_colored_polygon(pts2, Color(SKINS[skin]["core"], a * 0.8))


## Güneş biçimi: altın taç ve dönen ışınlar
func _draw_corona(s: float) -> void:
	var w := _w_power
	var c := Vector2(0, -12.0 * s)
	var r := 58.0 * s
	draw_circle(c, r * 1.15, Color(1.0, 0.8, 0.3, 0.12 * w))
	draw_arc(c, r, 0.0, TAU, 48, Color(1.0, 0.86, 0.4, 0.75 * w), 3.0, true)
	for i in 12:
		var a := _t * 1.4 + TAU * float(i) / 12.0
		var dir := Vector2(cos(a), sin(a))
		var l := (12.0 + 8.0 * sin(_t * 9.0 + i)) * s
		draw_line(c + dir * (r + 4.0 * s), c + dir * (r + 4.0 * s + l), Color(1.0, 0.92, 0.55, 0.8 * w), 3.0 * s)


## Kenar uyarısı: tavana ya da zemine yaklaşınca o yönde ince parıltı ve kaçış oku (yazı yok)
func _draw_edges() -> void:
	var pulse := 0.7 + 0.3 * sin(_t * 9.0)
	if _w_edge_b > 0.02:
		var a := _w_edge_b * pulse
		var y := edge_bot_dy
		draw_line(Vector2(-90, y), Vector2(90, y), Color(1.0, 0.45, 0.25, 0.10 * a), 18.0)
		draw_line(Vector2(-60, y), Vector2(60, y), Color(1.0, 0.55, 0.3, 0.35 * a), 3.0)
		_chevron(Vector2(0, y - 14.0), -1.0, Color(1.0, 0.8, 0.55, 0.6 * a))
	if _w_edge_t > 0.02:
		var a2 := _w_edge_t * pulse
		var y2 := edge_top_dy
		draw_line(Vector2(-90, y2), Vector2(90, y2), Color(0.6, 0.8, 1.0, 0.08 * a2), 18.0)
		draw_line(Vector2(-60, y2), Vector2(60, y2), Color(0.7, 0.85, 1.0, 0.3 * a2), 3.0)
		_chevron(Vector2(0, y2 + 14.0), 1.0, Color(0.8, 0.9, 1.0, 0.5 * a2))


func _chevron(p: Vector2, dir: float, col: Color) -> void:
	draw_polyline(PackedVector2Array([p + Vector2(-9, -dir * 5.0), p + Vector2(0, dir * 4.0), p + Vector2(9, -dir * 5.0)]), col, 3.0, true)


func _draw_fx() -> void:
	for f in _fx:
		var k: float = 1.0 - f[2] / f[3]
		var col: Color = f[4]
		draw_circle(f[0], f[5] * (0.5 + 0.5 * k), Color(col, k))
