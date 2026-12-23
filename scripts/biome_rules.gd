extends Node
## Biyom kuralları: her dünyanın tur boyunca süren kendine özgü bir kuralı var.
## main.gd yalnızca birkaç çarpanı buradan okur; tehlikeler mevcut hazard.gd ile üretilir.
##   Orman      : ateş böcekleri sakin anlarda dalgalı bir yol çizer (öğrenme dünyası)
##   Bozkır     : esintiler daha sık gelir
##   Çöl        : sıcak hava dalgaları: birkaç saniye soğuma neredeyse durur
##   Bataklık   : sis dalgalanır, gaz kabarcıkları daha sık çıkar
##   Karlı Dağ  : ateş daha hızlı soğur
##   Harabe     : düşen taşlar (sarkıt yerine taş)
##   Güneş Ocağı: kömür ve reçine daha sık, tehlikeler daha yoğun
## Dünya adları backdrop.gd THEMES "name" alanıyla birebir aynı olmalı (tests/biyom_test.gd denetler).

const RULES := {
	"Orman": "Dünya kuralı: ateş böceklerinin yolunu izle",
	"Bozkır": "Dünya kuralı: esintiler daha sık",
	"Çöl": "Dünya kuralı: odun az, sıcak hava dalgaları seni ısıtır",
	"Bataklık": "Dünya kuralı: sis ve gaz kabarcıkları",
	"Karlı Dağ": "Dünya kuralı: ateş hızlı soğur, sıcak kaynakları bul",
	"Harabe": "Dünya kuralı: taşlar düşüyor",
	"Güneş Ocağı": "Dünya kuralı: nadir yakıtlar bol",
}
const SNOW_DECAY := 1.05          # Karlı Dağ soğuma çarpanı
const HEATWAVE_DECAY := 0.4       # Çöl: dalga sırasında soğuma çarpanı (1.92: 0.3, W3 W2'den kolaydı)
const HEATWAVE_LEN := 4.0
const STEPPE_GUST := 0.6          # Bozkır: esinti aralığı çarpanı
const SOURCE_RARE := 2.5          # Güneş Ocağı: kömür/reçine çarpanı
const DESERT_WOOD := 1.2          # Çöl: odun aralığı çarpanı (odun az)

var theme_name := "Orman"
var heatwave_t := 0.0
var _heat_timer := 10.0
var _gas_timer := 8.0
var _fly_timer := 12.0
var _fog_t := 0.0
var overlay: ColorRect


func setup(layer: CanvasLayer, index_after: int) -> void:
	overlay = ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.color = Color(0, 0, 0, 0)
	layer.add_child(overlay)
	layer.move_child(overlay, index_after + 1)


func reset() -> void:
	theme_name = "Orman"
	heatwave_t = 0.0
	_heat_timer = randf_range(8.0, 12.0)
	_gas_timer = randf_range(6.0, 9.0)
	_fly_timer = randf_range(10.0, 14.0)
	_fog_t = 0.0
	if overlay:
		overlay.color = Color(0, 0, 0, 0)


## Yeni dünyaya geçiş: önceki dünyanın bütün zamanlayıcıları sıfırlanır.
## overlay rengi bilerek anında silinmez; update() onu yeni dünyanın hedef rengine yumuşakça kaydırır.
func set_theme(n: String) -> void:
	if not RULES.has(n):
		push_warning("biome_rules: bilinmeyen dünya adı " + n)
	theme_name = n
	heatwave_t = 0.0
	_heat_timer = randf_range(6.0, 10.0)
	_gas_timer = randf_range(6.0, 9.0)
	_fly_timer = randf_range(10.0, 14.0)
	_fog_t = 0.0


func rule_text() -> String:
	return str(RULES.get(theme_name, ""))


func decay_mult() -> float:
	match theme_name:
		"Karlı Dağ":
			return SNOW_DECAY
		"Çöl":
			return HEATWAVE_DECAY if heatwave_t > 0.0 else 1.0
	return 1.0


func rare_mult() -> float:
	return SOURCE_RARE if theme_name == "Güneş Ocağı" else 1.0


func gust_interval_mult() -> float:
	return STEPPE_GUST if theme_name == "Bozkır" else 1.0


## Orman: ateş böceği yolunun sırası geldiyse true döner (odun yerine gelir)
func take_fireflies() -> bool:
	if theme_name != "Orman" or _fly_timer > 0.0:
		return false
	_fly_timer = randf_range(18.0, 26.0)
	return true


func wood_interval_mult() -> float:
	return DESERT_WOOD if theme_name == "Çöl" else 1.0


func is_stone_world() -> bool:
	return theme_name == "Harabe"


## Her karede: zamanlı kurallar. Dönen değer: "heatwave" / "gas" gibi yeni başlayan olay ya da "".
func update(delta: float, view: Vector2) -> String:
	var started := ""
	if overlay:
		overlay.size = view
	var target := Color(0, 0, 0, 0)
	match theme_name:
		"Çöl":
			if heatwave_t > 0.0:
				heatwave_t -= delta
				var k := clampf(minf((HEATWAVE_LEN - heatwave_t) * 2.0, heatwave_t * 2.0), 0.0, 1.0)
				target = Color(1.0, 0.55, 0.2, 0.13 * k)
			else:
				_heat_timer -= delta
				if _heat_timer <= 0.0:
					heatwave_t = HEATWAVE_LEN
					_heat_timer = randf_range(14.0, 20.0)
					started = "heatwave"
		"Bataklık":
			_fog_t += delta
			target = Color(0.55, 0.7, 0.6, 0.08 + 0.07 * (0.5 + 0.5 * sin(_fog_t * 0.6)))
			_gas_timer -= delta
			if _gas_timer <= 0.0:
				_gas_timer = randf_range(7.0, 11.0)
				started = "gas"
		"Karlı Dağ":
			target = Color(0.75, 0.85, 1.0, 0.05)
		"Orman":
			_fly_timer -= delta
	if overlay:
		overlay.color = overlay.color.lerp(target, minf(1.0, delta * 3.0))
	return started
