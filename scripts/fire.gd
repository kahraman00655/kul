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
var blaze := false           # Alev Koşusu: alev 1,6 kat büyür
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


func _level_boost() -> float:
	return 1.1 + float(level - 1) * 0.017   # seviye 1: %10, seviye 10: ~%25 daha büyük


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
	_halo.scale = Vector2.ONE * s * (3.4 + float(level) * 0.08) * breath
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
	return base * _level_boost() * (1.0 - _gutter * 0.35) * (1.0 + flare * 0.35) * (1.0 + _jitter) * (1.0 - _chill * 0.3) * (1.0 + _swell * 0.55) * (1.0 + _w_power * 0.3) * (1.0 + _w_tier * 0.12 + _w_boost * 0.1) * (1.0 + _w_blaze * 0.6) * shrink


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
	var c := Vector2(sway * 3.0 * s + _look.x * 2.0 * s, base_h * 0.42)
	var gap := 7.5 * s
	var ink := Color(0.16, 0.05, 0.03, 0.92)
	var happy := 1.0 if _cheer > 0.0 else clampf(_swell * 1.6, 0.0, 1.0)
	var scared := maxf(clampf((0.32 - heat) / 0.22, 0.0, 1.0), clampf(fear * 1.4, 0.0, 1.0))
	var sq := clampf(_chill, 0.0, 1.0)
	if dead:
		# Sönerken gözler hüzünle kapanır
		for side: float in [-1.0, 1.0]:
			draw_arc(c + Vector2(side * gap, -1.0 * s), 3.8 * s, PI * 0.15, PI * 0.85, 8, ink, 2.0 * s)
		return
	for side: float in [-1.0, 1.0]:
		var e := c + Vector2(side * gap, 0.0)
		if happy > 0.45:
			# Mutlu: ^ ^ biçiminde kapalı gözler
			draw_arc(e + Vector2(0, 2.0 * s), 4.2 * s, PI * 1.15, PI * 1.85, 8, ink, 2.2 * s)
			continue
		var rx := 4.6 * s * (1.0 + scared * 0.2)
		var ry := 5.8 * s * (1.0 + scared * 0.25) * (1.0 - sq * 0.55)
		var open := absf(_blink * 2.0 - 1.0) if _blink > 0.0 else 1.0
		ry *= maxf(0.12, open)
		var pts := PackedVector2Array()
		for i in 14:
			var a := TAU * float(i) / 14.0
			pts.append(e + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, Color(1.0, 0.98, 0.92, 0.97))
		if open > 0.35:
			var pr := 2.7 * s * (1.0 - scared * 0.35)
			var po := Vector2(_look.x * (rx - pr) * 0.55, clampf(_look.y, -1.0, 1.0) * (ry - pr) * 0.5)
			draw_circle(e + po, pr, ink)
			draw_circle(e + po + Vector2(-0.9, -1.1) * s, 0.9 * s, Color(1, 1, 1, 0.9))
	# Isınınca küçük gülümseme
	if scared > 0.5 and happy < 0.45:
		# Korku: küçük "o" ağız
		draw_arc(c + Vector2(0.0, 9.0 * s), 2.0 * s, 0.0, TAU, 10, Color(ink, 0.85), 1.4 * s)
	elif happy > 0.2 or heat > 0.7:
		var m := c + Vector2(0.0, 8.5 * s)
		draw_arc(m, 3.2 * s, PI * 0.15, PI * 0.85, 8, Color(ink, ink.a * maxf(happy, 0.6)), 1.6 * s)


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
