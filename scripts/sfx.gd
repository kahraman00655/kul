extends Node
## Sesler kodla üretiliyor; en sık/önemli efektler için gerçek kayıtlar (CC0, res://audio/sfx/,
## kaynaklar audio/sfx/LICENSES.md) varsa onlar çalar, yoksa sentez sese düşülür. Müzik sentez.

const RATE := 22050

var _streams := {}
var _splayers := {}  # ses adı -> kayıt oynatıcısı (audio/sfx/*.ogg)
var _last_ms := {}   # ses adı -> son çalma zamanı (art arda toplamada ses yığılmasın)

## Gerçek kayıtlar: ses adı -> [dosya adı, kazanç dB]. Kazanç, çağrılardaki sentez için ayarlı
## seviyeyi kayda uydurur (kayıtlar -1 dBFS tepeye normalize edildi).
const SAMPLE_DIR := "res://audio/sfx/"
const SAMPLES := {
	"tap": ["tap", -7.0],          # dokunuş: kısa, hafif hava üflemesi
	"wood": ["wood", -4.0],        # odun/yakıt toplama
	"ember": ["ember", -3.0],      # kor serisi (play_combo perdesi)
	"hiss": ["hit", -3.0],         # hasar
	"death": ["death", -2.0],      # alev söner
	"boost": ["boost", -4.0],      # hızlanma / atılma
	"smash": ["smash", -2.0],      # engel kırma
	"level": ["level", 0.0],       # bölüm tamam
	"boss_hit": ["boss_hit", -2.0],
	"gate": ["gate", -3.0],
	"click": ["click", 2.0],       # arayüz
}
## Kaydı olmayan (ya da yüklenemeyen) yeni adlar bu sentez sese düşer
const SYNTH_ALIAS := {
	"tap": "flare", "wood": "pickup", "ember": "chime", "death": "die", "boost": "flare",
	"smash": "flare", "level": "record", "boss_hit": "flare", "click": "flare", "sizzle": "hiss",
}
const SAMPLE_POLY := 3          # aynı kayıttan en çok bu kadar ses üst üste
const SAMPLE_GAP_MS := 28       # bundan sık gelen aynı ses atlanır
const SAMPLE_DUCK_MS := 90      # bundan sık gelen aynı ses kısılır
var _players := {}   # ses adı -> kendi oynatıcısı (akış hiç değiştirilmez)
var _crackle: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _music: AudioStreamPlayer      # şu an çalan müzik (A/B arasında geçiş yapılır)
var _music_b: AudioStreamPlayer
var _amb: AudioStreamPlayer        # biyom ortam sesi
var _amb_b: AudioStreamPlayer
var _fade := 1.0                   # 1 = geçiş bitti
var _biome := 0
var _pending := -1                 # hazır olunca geçilecek biyom
var _gen_tasks: Array[int] = []      # arka planda üretilen biyom sesleri
var _biome_music := {}             # biyom -> AudioStreamWAV (arka planda üretilir)
var _biome_amb := {}
var _mutex := Mutex.new()

## Her biyomun müziği: akorlar (Hz) ve çan notaları. Ton ve renk biyoma göre değişir.
const BIOME_MUSIC := [
	# Orman: La minör, sakin
	{"chords": [[110.0, 130.81, 164.81], [87.31, 110.0, 130.81], [130.81, 164.81, 196.0], [98.0, 123.47, 146.83]], "bells": [659.26, 523.25, 783.99, 587.33], "len": 3.0},
	# Bozkır: açık beşliler, geniş ve yalnız
	{"chords": [[73.42, 110.0, 146.83], [65.41, 98.0, 130.81], [73.42, 110.0, 146.83], [55.0, 82.41, 110.0]], "bells": [587.33, 440.0, 659.26, 523.25], "len": 3.6},
	# Çöl: hicaz renkli (Mi - Fa - Sol# gerilimi)
	{"chords": [[82.41, 103.83, 123.47], [87.31, 110.0, 130.81], [82.41, 103.83, 123.47], [73.42, 87.31, 110.0]], "bells": [659.26, 698.46, 830.61, 587.33], "len": 2.8},
	# Bataklık: koyu, alçak Do minör
	{"chords": [[65.41, 77.78, 98.0], [51.91, 65.41, 77.78], [43.65, 51.91, 65.41], [49.0, 61.74, 73.42]], "bells": [392.0, 311.13, 349.23, 293.66], "len": 3.8},
	# Karlı Dağ: yüksek, havadar Mi minör
	{"chords": [[164.81, 196.0, 246.94], [130.81, 164.81, 196.0], [196.0, 246.94, 293.66], [146.83, 185.0, 220.0]], "bells": [987.77, 783.99, 1174.66, 880.0], "len": 3.2},
	# Harabe: gergin Si minör
	{"chords": [[123.47, 146.83, 185.0], [98.0, 123.47, 146.83], [82.41, 98.0, 123.47], [92.5, 116.54, 138.59]], "bells": [739.99, 587.33, 698.46, 554.37], "len": 2.6},
	# Güneş Ocağı: ağır ve destansı Re minör, sona doğru umutlu
	{"chords": [[73.42, 87.31, 110.0], [58.27, 73.42, 87.31], [65.41, 82.41, 98.0], [55.0, 69.3, 82.41]], "bells": [587.33, 698.46, 880.0, 554.37], "len": 2.4},
]
var sound_on := true
var music_on := true
## Alev Koşusu müzik yoğunluğu 0..1 (main verir): müzik biraz yükselir ve tizleşir
var blaze := 0.0
var _blaze_v := 0.0
var _vol_crackle := 0.0
var _vol_wind := 0.0
var _vol_rain := 0.0

## main.gd her karede ayarlar (0..1)
var crackle_level := 0.0
var wind_level := 0.0
var rain_level := 0.0


func _ready() -> void:
	_streams["flare"] = _wav(_gen_flare())
	_streams["pickup"] = _wav(_gen_pickup())
	_streams["hiss"] = _wav(_gen_hiss(0.45, 0.8))
	_streams["cold"] = _wav(_gen_cold())
	_streams["die"] = _wav(_gen_die())
	_streams["heart"] = _wav(_gen_heart())
	_streams["chime"] = _wav(_gen_chime())
	_streams["fever"] = _wav(_gen_fever())
	_streams["world"] = _wav(_gen_world())
	_streams["record"] = _wav(_gen_record())
	_streams["star"] = _wav(_gen_star())
	_streams["boss"] = _wav(_gen_boss())
	_streams["gift"] = _wav(_gen_gift())
	_streams["shard"] = _wav(_gen_shard())
	_streams["gate"] = _wav(_gen_gate())
	# 1.88 yeni engeller
	_streams["rumble"] = _wav(_gen_rumble())
	_streams["gush"] = _wav(_gen_gush())
	_streams["swish"] = _wav(_gen_swish())
	_streams["creak"] = _wav(_gen_creak())
	_streams["flint"] = _wav(_gen_flint())
	_streams["glug"] = _wav(_gen_glug())
	# 1.90 ateş ruhları: yetenek sesleri (ruh başına perde farkı, companion.gd SPIRITS "snd")
	_streams["spirit"] = _wav(_gen_spirit())
	_streams["spirit_guard"] = _wav(_gen_spirit_guard())
	# Ödül hissi: seri kopması ve nadir kor
	_streams["crack"] = _wav(_gen_crack())
	_streams["rare"] = _wav(_gen_rare())
	# Alev Koşusu: bitişe doğru yükselen süpürme
	_streams["riser"] = _wav(_gen_riser())
	# Her sesin kendi oynatıcısı var; aynı anda birkaç kopya için max_polyphony kullanılır.
	# (Çalan bir oynatıcının akışını değiştirmek bazı cihazlarda ses iş parçacığını çökertiyordu.)
	_ensure_buses()
	for id: String in _streams.keys():
		var p := AudioStreamPlayer.new()
		p.stream = _streams[id]
		p.max_polyphony = 4
		p.bus = BUS_SFX
		add_child(p)
		_players[id] = p
	_load_samples()
	_crackle = _loop_player(_gen_crackle_loop())
	_wind = _loop_player(_gen_wind_loop())
	_rain = _loop_player(_gen_rain_loop())
	_music = _loop_player(_gen_music_loop(), 11025)
	_music_b = _loop_player(PackedFloat32Array([0.0, 0.0, 0.0, 0.0]), 11025)
	_amb = _loop_player(_gen_ambient(0, RandomNumberGenerator.new()), 11025)
	_amb_b = _loop_player(PackedFloat32Array([0.0, 0.0, 0.0, 0.0]), 11025)
	_music.bus = BUS_MUSIC
	_music_b.bus = BUS_MUSIC
	_biome_music[0] = _music.stream
	_biome_amb[0] = _amb.stream
	# Diğer biyomların müzik ve ortam sesleri arka planda üretilir (açılış yavaşlamasın)
	for i in range(1, BIOME_MUSIC.size()):
		_gen_tasks.append(WorkerThreadPool.add_task(_gen_biome.bind(i)))



## Kapanışta arka plan üretimini bekle: yoksa iş parçacığı silinmiş düğüme erişir
func _exit_tree() -> void:
	for p: AudioStreamPlayer in _splayers.values():
		p.stop()   # çalan kayıt oynatıcıları kapanışta sızıntı uyarısı bırakmasın
	for t in _gen_tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	_gen_tasks.clear()


func _gen_biome(i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + i
	var m := _wav(_gen_music_loop(i), 11025)
	_set_loop(m)
	var a := _wav(_gen_ambient(i, rng), 11025)
	_set_loop(a)
	_mutex.lock()
	_biome_music[i] = m
	_biome_amb[i] = a
	_mutex.unlock()


func _set_loop(w: AudioStreamWAV) -> void:
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = w.data.size() / 2 - 2


## Biyom değişince müzik ve ortam sesi yumuşakça geçer
func set_biome(i: int) -> void:
	if i == _biome and _pending < 0:
		return
	_pending = i


func _try_switch() -> void:
	if _pending < 0 or _fade < 1.0:
		return
	_mutex.lock()
	var ready := _biome_music.has(_pending)
	var m: AudioStreamWAV = _biome_music.get(_pending)
	var a: AudioStreamWAV = _biome_amb.get(_pending)
	_mutex.unlock()
	if not ready:
		return
	_biome = _pending
	_pending = -1
	# B oynatıcısı boşta: yeni sesi oraya koy, sonra A ile yer değiştir
	_music_b.stop()
	_music_b.stream = m
	_music_b.play()
	_amb_b.stop()
	_amb_b.stream = a
	_amb_b.play()
	var t := _music
	_music = _music_b
	_music_b = t
	t = _amb
	_amb = _amb_b
	_amb_b = t
	_fade = 0.0


func apply_settings(sound: bool, music: bool) -> void:
	sound_on = sound
	music_on = music


## Ses seviyeleri: Müzik ve Efekt otobüsleri ayrı ayarlanır (0..1)
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"


static func _ensure_buses() -> void:
	for n: String in [BUS_MUSIC, BUS_SFX]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, "Master")


static func apply_volumes(music: float, sfx: float) -> void:
	_ensure_buses()
	for pair: Array in [[BUS_MUSIC, music], [BUS_SFX, sfx]]:
		var i := AudioServer.get_bus_index(pair[0])
		var v := clampf(float(pair[1]), 0.0, 1.0)
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


func _load_samples() -> void:
	for id: String in SAMPLES.keys():
		var path: String = SAMPLE_DIR + str(SAMPLES[id][0]) + ".ogg"
		if not ResourceLoader.exists(path):
			continue
		# Önbelleğe alma: kapanışta çalan bir kayıt "resources still in use" hatası bırakmasın (CI duman testi)
		var st := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as AudioStream
		if st == null:
			continue
		var p := AudioStreamPlayer.new()
		p.stream = st
		p.max_polyphony = SAMPLE_POLY
		p.bus = BUS_SFX
		add_child(p)
		_splayers[id] = p


func has_sample(id: String) -> bool:
	return _splayers.has(id)


## Kaydı çal; aynı ses çok sık gelirse atla ya da kıs. false: kayıt yok (sentez çalınmalı)
func _play_sample(id: String, vol_db: float, pitch: float) -> bool:
	var p: AudioStreamPlayer = _splayers.get(id)
	if p == null:
		return false
	var now := Time.get_ticks_msec()
	var gap: int = now - int(_last_ms.get(id, -100000))
	if gap < SAMPLE_GAP_MS:
		return true
	_last_ms[id] = now
	p.volume_db = vol_db + float(SAMPLES[id][1]) - (5.0 if gap < SAMPLE_DUCK_MS else 0.0)
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.play()
	return true


func _synth_id(id: String) -> String:
	return str(SYNTH_ALIAS.get(id, id))


func play(id: String, vol_db: float = 0.0, pitch_var: float = 0.08) -> void:
	if not sound_on:
		return
	if _play_sample(id, vol_db, randf_range(0.95, 1.05)):
		return
	id = _synth_id(id)
	if not _players.has(id):
		return
	var p: AudioStreamPlayer = _players[id]
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


## Belirli perdeyle çal (ateş ruhu sesleri)
func play_pitch(id: String, vol_db: float, pitch: float) -> void:
	if not sound_on:
		return
	if _play_sample(id, vol_db, pitch * randf_range(0.97, 1.03)):
		return
	id = _synth_id(id)
	if not _players.has(id):
		return
	var p: AudioStreamPlayer = _players[id]
	p.volume_db = vol_db
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.play()


## Seri sesi: her toplamada pentatonik dizide bir nota yukarı çıkar
const PENTA := [1.0, 1.125, 1.25, 1.5, 1.6667]


func play_combo(step: int, vol_db: float = -9.0) -> void:
	if not sound_on:
		return
	var s := maxi(step - 1, 0) % 10
	var ratio: float = PENTA[s % 5] * (2.0 if s >= 5 else 1.0)
	# Kor kaydı varsa seri onunla çalar (perde dizisi aynı; seri notası olduğu için rastgele sapma yok)
	if _play_sample("ember", vol_db, ratio):
		return
	var p: AudioStreamPlayer = _players["chime"]
	p.volume_db = vol_db
	p.pitch_scale = ratio
	p.play()


## Kıl payı sesi: kor kaydı, art arda sıyırmalarda pentatonik dizide yükselir (jilet bir oktav üstte)
func play_skim(step: int, razor: bool) -> void:
	if not sound_on:
		return
	var s := clampi(step, 0, 9)
	var ratio: float = PENTA[s % 5] * (2.0 if s >= 5 else 1.0) * (1.5 if razor else 1.0)
	ratio = minf(ratio, 3.6)
	if _play_sample("ember", -6.0 if razor else -9.0, ratio):
		return
	var p: AudioStreamPlayer = _players["chime"]
	p.volume_db = -6.0 if razor else -9.0
	p.pitch_scale = ratio
	p.play()


func _process(delta: float) -> void:
	var k := minf(1.0, delta * 6.0)
	_vol_crackle = lerpf(_vol_crackle, crackle_level, k)
	_vol_wind = lerpf(_vol_wind, wind_level, k)
	_vol_rain = lerpf(_vol_rain, rain_level, k)
	_crackle.volume_db = linear_to_db(maxf(_vol_crackle * 0.8, 0.0005))
	_wind.volume_db = linear_to_db(maxf(0.08 + _vol_wind * 0.9, 0.0005))
	_rain.volume_db = linear_to_db(maxf(_vol_rain * 0.7, 0.0005))
	if not sound_on:
		for p: AudioStreamPlayer in [_crackle, _wind, _rain]:
			p.volume_db = -80.0
	_try_switch()
	_fade = minf(1.0, _fade + delta / 2.5)
	_blaze_v = lerpf(_blaze_v, blaze, minf(1.0, delta * 3.0))
	var mv := (0.32 * (1.0 + 0.6 * _blaze_v)) if music_on else 0.0
	_music.pitch_scale = 1.0 + 0.06 * _blaze_v
	_music_b.pitch_scale = _music.pitch_scale
	_music.volume_db = linear_to_db(maxf(mv * _fade, 0.0001))
	_music_b.volume_db = linear_to_db(maxf(mv * (1.0 - _fade), 0.0001))
	var av := 0.55 if sound_on else 0.0
	_amb.volume_db = linear_to_db(maxf(av * _fade, 0.0001))
	_amb_b.volume_db = linear_to_db(maxf(av * (1.0 - _fade), 0.0001))
	if _fade >= 1.0 and _music_b.playing:
		_music_b.stop()
		_amb_b.stop()


func _loop_player(samples: PackedFloat32Array, rate: int = RATE) -> AudioStreamPlayer:
	var s := _wav(samples, rate)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = samples.size() - 2
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -60.0
	p.bus = BUS_SFX
	add_child(p)
	p.play()
	return p


func _wav(samples: PackedFloat32Array, rate: int = RATE) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


# ------------------------------------------------------------ üreticiler

func _env(i: int, n: int, attack: float, power: float) -> float:
	var t := float(i) / float(n)
	var a := minf(1.0, t / maxf(attack, 0.0001))
	return a * pow(1.0 - t, power)


func _gen_flare() -> PackedFloat32Array:
	# Parlama: yumuşak "fuff" sesi
	var n := int(RATE * 0.25)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var cut := lerpf(0.25, 0.03, float(i) / n)
		lp += (randf_range(-1.0, 1.0) - lp) * cut
		out[i] = lp * 1.6 * _env(i, n, 0.08, 2.0)
	return out


func _gen_pickup() -> PackedFloat32Array:
	# Odun tutuşması: alçak "vuf" + birkaç çıtırtı
	var n := int(RATE * 0.4)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * 0.06
		out[i] = (sin(TAU * 110.0 * t) * 0.35 + lp * 1.2) * _env(i, n, 0.03, 3.0)
	for c in 7:
		var at := randi_range(0, n - 400)
		var amp := randf_range(0.3, 0.7)
		for j in 250:
			out[at + j] += randf_range(-1.0, 1.0) * amp * pow(1.0 - j / 250.0, 4.0)
	return out


## Çakmaktaşı: sert taş "tık" + parlak kıvılcım cızırtısı (1.88)
func _gen_flint() -> PackedFloat32Array:
	var n := int(RATE * 0.35)
	var out := PackedFloat32Array()
	out.resize(n)
	var hp := 0.0
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var r := randf_range(-1.0, 1.0)
		hp = 0.7 * (hp + r - prev)   # yüksek geçiren: ince kıvılcım sesi
		prev = r
		var click := sin(TAU * 1900.0 * t) * exp(-t * 90.0) * 0.6
		out[i] = click + hp * 0.35 * exp(-t * 9.0) * (0.6 + 0.4 * sin(TAU * 31.0 * t))
	return out


## Yağ testisi: alçalan iki "lık" (glu-glu) + yumuşak alev "vuf" (1.88)
func _gen_glug() -> PackedFloat32Array:
	var n := int(RATE * 0.5)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var seg := fmod(t, 0.16) / 0.16
		var f := lerpf(520.0, 240.0, seg) if t < 0.32 else 180.0
		ph += TAU * f / RATE
		var e := sin(PI * seg) if t < 0.32 else 0.0
		lp += (randf_range(-1.0, 1.0) - lp) * 0.05
		out[i] = sin(ph) * e * 0.45 + lp * 1.1 * _env(i, n, 0.5, 2.0)
	return out


func _gen_chime() -> PackedFloat32Array:
	# Yumuşak çan: temel + iki üst ton, hızlı düşüş
	var n := int(RATE * 0.5)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var e := _env(i, n, 0.01, 4.0)
		out[i] = (sin(TAU * 660.0 * t) * 0.5 + sin(TAU * 1320.0 * t) * 0.18 + sin(TAU * 1980.0 * t) * 0.07) * e
	return out


func _gen_riser() -> PackedFloat32Array:
	# 1,2 sn yükselen ton + hışırtı: Alev Koşusu başlangıcı
	var n := int(RATE * 1.2)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var k := float(i) / float(n)
		ph += TAU * lerpf(220.0, 880.0, k * k) / RATE
		var e := minf(k * 3.0, 1.0) * (1.0 - pow(k, 6.0))
		out[i] = (sin(ph) * 0.35 + sin(ph * 2.0) * 0.12 + randf_range(-1.0, 1.0) * 0.12 * k) * e
	return out


func _gen_spirit() -> PackedFloat32Array:
	# Ateş ruhu: iki notalı yukarı kıvrılan çıtırtılı çan (yardım yetenekleri)
	var n := int(RATE * 0.36)
	var out := PackedFloat32Array()
	out.resize(n)
	var half := n / 2
	for i in n:
		var t := float(i) / RATE
		var f := 784.0 if i < half else 1175.0
		var j := i if i < half else i - half
		var e := _env(j, n - half, 0.01, 3.0)
		var crack := randf_range(-1.0, 1.0) * 0.08 * maxf(0.0, 1.0 - float(i) / (RATE * 0.05))
		out[i] = (sin(TAU * f * t) * 0.42 + sin(TAU * f * 2.0 * t) * 0.12) * e + crack
	return out


func _gen_spirit_guard() -> PackedFloat32Array:
	# Koruyucu ruh: yumuşak alçak "vuff" + parlak üst ton (kalkan, kurtarma, gölge)
	var n := int(RATE * 0.45)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := float(i) / n
		lp += (randf_range(-1.0, 1.0) - lp) * 0.06
		var e := _env(i, n, 0.03, 2.2)
		out[i] = (sin(TAU * 330.0 * t + sin(TAU * 6.0 * t) * 0.6) * 0.35 + sin(TAU * 990.0 * t) * 0.1 * (1.0 - k) + lp * 0.5) * e
	return out


func _gen_fever() -> PackedFloat32Array:
	# Alev seli: yükselen hışırtı + parlak akor arpeji
	var n := int(RATE * 1.2)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var k := float(i) / n
		lp += (randf_range(-1.0, 1.0) - lp) * lerpf(0.02, 0.3, k)
		out[i] = lp * 0.9 * sin(PI * k)
	var notes := [440.0, 554.4, 659.3, 880.0, 1108.7]
	for ni in notes.size():
		var start := int(RATE * 0.08 * ni)
		var f: float = notes[ni]
		var m := n - start
		for j in m:
			var t := float(j) / RATE
			out[start + j] += sin(TAU * f * t) * 0.28 * _env(j, m, 0.01, 2.5)
	return out


func _gen_world() -> PackedFloat32Array:
	# Yeni dünya: yükselen rüzgâr hışırtısı ve derin, parlayan bir gong
	var n := int(RATE * 1.8)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var k := float(i) / n
		var t := float(i) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * lerpf(0.01, 0.12, minf(1.0, k * 2.5))
		var swell := minf(1.0, k * 3.0) * pow(1.0 - k, 1.5)
		var gong := 0.0
		if t > 0.35:
			var g := t - 0.35
			gong = (sin(TAU * 98.0 * g) * 0.5 + sin(TAU * 147.0 * g) * 0.3 + sin(TAU * 196.0 * 1.01 * g) * 0.25
				+ sin(TAU * 293.7 * g) * 0.12) * exp(-g * 1.8) * minf(1.0, g * 80.0)
		out[i] = lp * 0.9 * swell + gong * 0.55
	return out


func _gen_record() -> PackedFloat32Array:
	# Yeni rekor: dört notalı, parlak ve yükselen kısa bir müjde
	var n := int(RATE * 1.3)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes := [523.25, 659.26, 783.99, 1046.5]
	for ni in notes.size():
		var start := int(RATE * 0.11 * ni)
		var f: float = notes[ni]
		var m := n - start
		var amp := 0.3 if ni < 3 else 0.38
		for j in m:
			var t := float(j) / RATE
			out[start + j] += (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t) + 0.12 * sin(TAU * f * 3.0 * t)) * amp * _env(j, m, 0.005, 3.0)
	return out


func _gen_hiss(dur: float, amp: float) -> PackedFloat32Array:
	# Islak/buhar tıslaması: yüksek frekanslı gürültü
	var n := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var w := randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.3
		out[i] = (w - lp) * amp * _env(i, n, 0.05, 1.5)
	return out


func _gen_cold() -> PackedFloat32Array:
	var out := _gen_hiss(0.6, 0.6)
	var n := out.size()
	for i in n:
		var t := float(i) / RATE
		out[i] += (sin(TAU * 1760.0 * t) * 0.18 + sin(TAU * 2637.0 * t) * 0.1) * _env(i, n, 0.01, 3.0)
	return out


## Fıskiye uyarısı: yerin altından gelen boğuk guruldama (0,8 sn, giderek yükselir)
func _gen_rumble() -> PackedFloat32Array:
	var n := int(RATE * 0.8)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := float(i) / n
		lp += (randf_range(-1.0, 1.0) - lp) * 0.015
		var bub := sin(TAU * (60.0 + 40.0 * k) * t) * (0.5 + 0.5 * sin(TAU * 11.0 * t))
		out[i] = (lp * 2.2 + bub * 0.3) * (0.25 + 0.75 * k) * minf(1.0, (1.0 - k) * 12.0)
	return out


## Fıskiye: suyun fışkırması (sert başlayan, alçalan gürültü + su sıçraması)
func _gen_gush() -> PackedFloat32Array:
	var n := int(RATE * 0.7)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var k := float(i) / n
		lp += (randf_range(-1.0, 1.0) - lp) * lerpf(0.45, 0.08, k)
		out[i] = lp * 1.4 * _env(i, n, 0.02, 1.6)
	for c in 9:
		var at := randi_range(0, n - 300)
		var f := randf_range(700.0, 1400.0)
		for j in 260:
			out[at + j] += sin(TAU * f * (1.0 + j / 520.0) * j / RATE) * 0.25 * pow(1.0 - j / 260.0, 3.0)
	return out


## Gülle: dipten geçerken havayı yaran vınlama (bant geçiren gürültü, yükselip alçalan)
func _gen_swish() -> PackedFloat32Array:
	var n := int(RATE * 0.35)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var k := float(i) / n
		var cut := 0.05 + 0.25 * sin(k * PI)
		lp += (randf_range(-1.0, 1.0) - lp) * cut
		lp2 += (lp - lp2) * cut * 0.5
		out[i] = (lp - lp2) * 2.4 * sin(k * PI)
	return out


## Değirmen: eski tahtanın gıcırtısı (titreşen, sürtünen testere dalga)
func _gen_creak() -> PackedFloat32Array:
	var n := int(RATE * 0.5)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var k := float(i) / n
		var f := 190.0 + 60.0 * sin(k * PI * 1.5) + 25.0 * sin(TAU * 23.0 * k)
		ph += f / RATE
		var saw := fposmod(ph, 1.0) * 2.0 - 1.0
		var grit := 0.6 + 0.4 * sin(TAU * 37.0 * float(i) / RATE)
		out[i] = saw * 0.3 * grit * _env(i, n, 0.1, 1.2)
	return out


func _gen_die() -> PackedFloat32Array:
	var out := _gen_hiss(1.4, 0.7)
	var n := out.size()
	var lp := 0.0
	for i in n:
		lp += (randf_range(-1.0, 1.0) - lp) * 0.02
		out[i] += lp * 0.8 * _env(i, n, 0.01, 2.0)
	for c in 10:
		var at := randi_range(0, n >> 1)
		for j in 200:
			out[at + j] += randf_range(-1.0, 1.0) * 0.4 * pow(1.0 - j / 200.0, 4.0)
	return out


## Sonsuz döngü için uçları birbirine karıştırır (tık sesi olmasın)
func _seamless(raw: PackedFloat32Array, fade: int) -> PackedFloat32Array:
	var n := raw.size() - fade
	var out := raw.slice(0, n)
	for i in fade:
		var k := float(i) / fade
		out[i] = raw[i] * k + raw[n + i] * (1.0 - k)
	return out


func _gen_crackle_loop() -> PackedFloat32Array:
	var n := RATE * 3
	var raw := PackedFloat32Array()
	raw.resize(n + 2000)
	var lp := 0.0
	for i in raw.size():
		lp += (randf_range(-1.0, 1.0) - lp) * 0.02
		raw[i] = lp * 0.35
	for c in 60:
		var at := randi_range(0, raw.size() - 300)
		var amp := randf_range(0.15, 0.8)
		var len_s := randi_range(40, 260)
		for j in len_s:
			raw[at + j] += randf_range(-1.0, 1.0) * amp * pow(1.0 - float(j) / len_s, 3.0)
	return _seamless(raw, 2000)


func _gen_wind_loop() -> PackedFloat32Array:
	var n := RATE * 4
	var raw := PackedFloat32Array()
	raw.resize(n + 4000)
	var lp := 0.0
	var lp2 := 0.0
	for i in raw.size():
		var t := float(i) / RATE
		var cut := 0.01 + 0.03 * (0.5 + 0.5 * sin(t * 1.7) * sin(t * 0.6))
		lp += (randf_range(-1.0, 1.0) - lp) * cut
		lp2 += (lp - lp2) * 0.2
		raw[i] = lp2 * 4.0 * (0.6 + 0.4 * sin(t * 1.1))
	return _seamless(raw, 4000)


func _gen_rain_loop() -> PackedFloat32Array:
	var n := RATE * 3
	var raw := PackedFloat32Array()
	raw.resize(n + 2000)
	var lp := 0.0
	for i in raw.size():
		var w := randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.5
		raw[i] = lp * 0.25
	for c in 200:
		var at := randi_range(0, raw.size() - 120)
		var amp := randf_range(0.05, 0.3)
		var f := randf_range(0.6, 1.2)
		for j in 100:
			raw[at + j] += sin(j * f) * amp * pow(1.0 - j / 100.0, 2.0)
	return _seamless(raw, 2000)


## Sakin arka plan müziği: yavaş akorlar (Lm - F - C - G), yumuşak çan sesleri
func _gen_music_loop(biome: int = 0) -> PackedFloat32Array:
	var rate := 11025
	var def: Dictionary = BIOME_MUSIC[biome]
	var chord_len: float = def["len"]
	var chords: Array = def["chords"]
	var n := int(rate * chord_len * chords.size())
	var out := PackedFloat32Array()
	out.resize(n)
	var per := int(rate * chord_len)
	for ci in chords.size():
		var notes: Array = chords[ci]
		for j in per:
			var i := ci * per + j
			var t := float(i) / rate
			var local := float(j) / per
			# akor geçişleri yumuşak: baş ve sonda kısa iniş-çıkış
			var env := minf(1.0, local * 6.0) * minf(1.0, (1.0 - local) * 6.0)
			var v := 0.0
			for f: float in notes:
				v += sin(TAU * f * t) + 0.5 * sin(TAU * f * 1.003 * t)
			out[i] = v * 0.065 * env
	# Ara sıra yüksek, sönümlenen çan notası
	var bells: Array = def["bells"]
	for b in bells.size():
		var start := int(rate * (1.5 + b * chord_len))
		var f: float = bells[b]
		for j in int(rate * 2.5):
			if start + j >= n:
				break
			var t := float(j) / rate
			out[start + j] += sin(TAU * f * t) * 0.06 * exp(-t * 1.8)
	_add_music_layers(out, rate, biome, chords, chord_len)
	return out


## Yıldız: iki notalı tatlı çan
func _gen_star() -> PackedFloat32Array:
	var n := int(RATE * 0.9)
	var out := PackedFloat32Array()
	out.resize(n)
	for pair in [[0, 1318.5], [int(RATE * 0.11), 1760.0]]:
		var start: int = pair[0]
		var f: float = pair[1]
		var m := n - start
		for j in m:
			var t := float(j) / RATE
			out[start + j] += (sin(TAU * f * t) * 0.35 + sin(TAU * f * 2.01 * t) * 0.1) * _env(j, m, 0.004, 3.0)
	return out


## Zincir koptu: kuru bir çatırtı ve aşağı düşen kısa ton
func _gen_crack() -> PackedFloat32Array:
	var n := int(RATE * 0.28)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var e := _env(i, n, 0.002, 5.0)
		var snap := rng.randf_range(-1.0, 1.0) * (0.55 if t < 0.03 else 0.12) * e
		ph += TAU * lerpf(520.0, 180.0, t / 0.28) / RATE
		out[i] = snap + sin(ph) * 0.22 * e
	return out


## Nadir kor: parlak, titreşen kristal arpej (tam ton dizisi) ve uzun parıltı kuyruğu
func _gen_rare() -> PackedFloat32Array:
	var n := int(RATE * 1.0)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes := [[0.0, 1174.7], [0.05, 1480.0], [0.1, 1864.7], [0.15, 2349.3], [0.2, 2960.0]]
	for nt in notes:
		var start := int(RATE * float(nt[0]))
		var f: float = nt[1]
		var m := n - start
		for j in m:
			var t := float(j) / RATE
			var trem := 0.75 + 0.25 * sin(TAU * 14.0 * t)
			out[start + j] += (sin(TAU * f * t) * 0.18 + sin(TAU * f * 2.003 * t) * 0.06) * trem * _env(j, m, 0.002, 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for k in 16:
		var st := int(RATE * (0.08 + k * 0.05))
		var f2 := rng.randf_range(3600.0, 5600.0)
		var m2 := mini(int(RATE * 0.06), n - st)
		for j in m2:
			out[st + j] += sin(TAU * f2 * j / RATE) * 0.045 * _env(j, m2, 0.001, 3.0)
	return out


## Güneş parçası: hızlı yükselen kristal arpej + ince parıltı
func _gen_shard() -> PackedFloat32Array:
	var n := int(RATE * 0.75)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes := [[0.0, 1046.5], [0.06, 1318.5], [0.12, 1568.0], [0.18, 2093.0]]
	for nt in notes:
		var start := int(RATE * float(nt[0]))
		var f: float = nt[1]
		var m := n - start
		for j in m:
			var t := float(j) / RATE
			var tone := sin(TAU * f * t) * 0.22 + sin(TAU * f * 2.0 * t) * 0.07 + sin(TAU * f * 3.01 * t) * 0.035
			out[start + j] += tone * _env(j, m, 0.002, 4.0)
	# Parıltı: kısa, yumuşak yüksek frekans zerreleri
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 10:
		var st := int(RATE * (0.05 + k * 0.05))
		var f2 := rng.randf_range(3000.0, 4600.0)
		var m2 := mini(int(RATE * 0.08), n - st)
		for j in m2:
			out[st + j] += sin(TAU * f2 * j / RATE) * 0.05 * _env(j, m2, 0.001, 3.0)
	return out


## Bitiş kapısı: içe çeken nefes (yükselen hışırtı) ardından açılan parlak akor
func _gen_gate() -> PackedFloat32Array:
	var n := int(RATE * 1.4)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lp := 0.0
	var sw := int(RATE * 0.35)
	for j in sw:
		var k := float(j) / sw
		lp += (rng.randf_range(-1.0, 1.0) - lp) * (0.05 + 0.4 * k)
		out[j] += lp * 0.35 * k * k
	for f in [523.25, 659.25, 783.99, 1046.5]:
		var m := n - sw
		for j in m:
			var t := float(j) / RATE
			out[sw + j] += (sin(TAU * f * t) * 0.12 + sin(TAU * f * 2.003 * t) * 0.04) * _env(j, m, 0.01, 2.2)
	return out


## Patron anı: alçak, kabaran boru sesi
func _gen_boss() -> PackedFloat32Array:
	var n := int(RATE * 1.8)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var k := float(i) / n
		var e := sin(PI * k) * minf(1.0, k * 4.0)
		var f := 73.42
		var v := sin(TAU * f * t) + 0.6 * sin(TAU * f * 2.0 * t) + 0.35 * sin(TAU * f * 3.0 * t) + 0.25 * sin(TAU * f * 1.5 * t)
		out[i] = v * 0.18 * e
	return out


## Hediye: küçük çıngırak sesi
func _gen_gift() -> PackedFloat32Array:
	var n := int(RATE * 0.6)
	var out := PackedFloat32Array()
	out.resize(n)
	for hit in 4:
		var start := int(RATE * 0.06 * hit)
		var f := 2200.0 + hit * 260.0
		for j in mini(int(RATE * 0.25), n - start):
			var t := float(j) / RATE
			out[start + j] += (sin(TAU * f * t) + 0.5 * sin(TAU * f * 1.47 * t)) * 0.12 * exp(-t * 18.0)
	return out


## Müziğe hareket katar: akor seslerinden telli çalgı arpeji, her akorda bas,
## açık arazi dünyalarında (Bozkır, Çöl, Harabe, Güneş Ocağı) alçak davul
const ARP_STEPS := [6, 4, 6, 3, 8, 5, 6]          # akor başına arpej notası (biyom sırasıyla)
const ARP_ORDER := [0, 1, 2, 1, 2, 0, 1, 2]
const DRUM_BIOMES := [1, 2, 5, 6]

func _add_music_layers(out: PackedFloat32Array, rate: int, biome: int, chords: Array, chord_len: float) -> void:
	var n := out.size()
	var per := int(rate * chord_len)
	var steps: int = ARP_STEPS[biome]
	var step_len := per / steps
	var pluck_len := mini(int(rate * 0.9), n)
	for ci in chords.size():
		var notes: Array = chords[ci]
		# bas: akorun kökü, yumuşak başlangıç ve uzun sönüm
		var root: float = notes[0]
		var s0 := ci * per
		for j in mini(int(rate * 1.6), n - s0):
			var t := float(j) / rate
			out[s0 + j] += sin(TAU * root * t) * 0.09 * minf(1.0, t * 30.0) * exp(-t * 1.6)
		# arpej: iki oktav yukarıda, telli çalgı gibi (üst tonlar hızlı söner)
		for st in steps:
			var f: float = notes[ARP_ORDER[st % ARP_ORDER.size()] % notes.size()] * 4.0
			var start := s0 + st * step_len
			var amp := 0.045 if st % 2 == 0 else 0.032
			for j in pluck_len:
				var i := (start + j) % n   # döngünün sonuna taşan sönüm başa sarar (kesintisiz döngü)
				var t := float(j) / rate
				var e := minf(1.0, t * 200.0)
				out[i] += (sin(TAU * f * t) * exp(-t * 3.5) + 0.4 * sin(TAU * f * 2.0 * t) * exp(-t * 7.0)
					+ 0.15 * sin(TAU * f * 3.0 * t) * exp(-t * 12.0)) * amp * e
		# davul: her akorda iki vuruş, ikincisi daha hafif
		if biome in DRUM_BIOMES:
			for beat in 2:
				var bs := s0 + beat * (per / 2)
				var amp2 := 0.16 if beat == 0 else 0.1
				for j in mini(int(rate * 0.35), n - bs):
					var t := float(j) / rate
					out[bs + j] += sin(TAU * (70.0 - t * 60.0) * t) * amp2 * exp(-t * 11.0) * minf(1.0, t * 300.0)


## Kalp atışı: iki alçak vuruş (sıcaklık çok düşünce)
func _gen_heart() -> PackedFloat32Array:
	var n := int(RATE * 0.45)
	var out := PackedFloat32Array()
	out.resize(n)
	for beat in 2:
		var start := int(RATE * (0.0 if beat == 0 else 0.18))
		var amp := 0.9 if beat == 0 else 0.6
		for j in int(RATE * 0.16):
			var t := float(j) / RATE
			if start + j < n:
				out[start + j] += sin(TAU * (62.0 - t * 80.0) * t) * amp * exp(-t * 28.0) * minf(1.0, t * 400.0)
	return out


## Biyom ortam sesleri (11025 Hz, ~4 sn döngü)
func _gen_ambient(biome: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var rate := 11025
	var fade := 2000
	var n := rate * 4 + fade
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	match biome:
		0:  # Orman: cırcır böcekleri ve uzak baykuş
			for c in 40:
				var at := rng.randi_range(0, n - 900)
				var f := rng.randf_range(3600.0, 4200.0)
				var amp := rng.randf_range(0.03, 0.08)
				for k in 3:
					for j in 220:
						var t := float(j) / rate
						out[at + k * 260 + j] += sin(TAU * f * t) * amp * sin(PI * j / 220.0)
			for h in 2:
				var at2 := int(rate * (0.8 + h * 2.1))
				for j in int(rate * 0.35):
					var t := float(j) / rate
					out[at2 + j] += sin(TAU * (420.0 - h * 40.0) * t) * 0.09 * sin(PI * t / 0.35)
		1:  # Bozkır: ot hışırtısı, hafif esinti
			for i in n:
				var t := float(i) / rate
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.05
				out[i] = lp * 0.6 * (0.5 + 0.5 * sin(t * 1.3))
		2:  # Çöl: kum tıslaması
			for i in n:
				var t := float(i) / rate
				var w := rng.randf_range(-1.0, 1.0)
				lp += (w - lp) * 0.6
				lp2 += (lp - lp2) * 0.08
				out[i] = (lp - lp2) * 0.22 * (0.4 + 0.6 * absf(sin(t * 0.9)))
		3:  # Bataklık: kurbağalar ve damlalar
			for c in 9:
				var at := rng.randi_range(0, n - 2500)
				var f := rng.randf_range(110.0, 180.0)
				for j in 2200:
					var t := float(j) / rate
					out[at + j] += sin(TAU * f * t) * (0.5 + 0.5 * sin(TAU * 28.0 * t)) * 0.12 * sin(PI * j / 2200.0)
			for c in 14:
				var at := rng.randi_range(0, n - 400)
				var f := rng.randf_range(700.0, 1100.0)
				for j in 350:
					var t := float(j) / rate
					out[at + j] += sin(TAU * (f + t * 2500.0) * t) * 0.07 * exp(-t * 30.0)
		4:  # Karlı Dağ: uğuldayan rüzgâr
			for i in n:
				var t := float(i) / rate
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.03
				var whistle := sin(TAU * (520.0 + 140.0 * sin(t * 0.8)) * t) * 0.035 * (0.5 + 0.5 * sin(t * 1.6))
				out[i] = lp * 0.7 + whistle
		6:  # Güneş Ocağı: yer altından gelen lav gürültüsü ve fokurtular
			for i in n:
				var t := float(i) / rate
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.015
				out[i] = lp * 1.4 * (0.75 + 0.25 * sin(t * 0.9)) + sin(TAU * 41.0 * t) * 0.04
			for c in 16:
				var at := rng.randi_range(0, n - 900)
				var f := rng.randf_range(160.0, 320.0)
				for j in 800:
					var t := float(j) / rate
					out[at + j] += sin(TAU * (f + t * 900.0) * t) * 0.09 * exp(-t * 18.0)
		_:  # Harabe: alçak uğultu ve uzak çanlar
			for i in n:
				var t := float(i) / rate
				out[i] = (sin(TAU * 55.0 * t) + 0.5 * sin(TAU * 82.5 * t)) * 0.05 * (0.7 + 0.3 * sin(t * 0.7))
			for c in 3:
				var at := rng.randi_range(0, n - rate)
				var f := rng.randf_range(900.0, 1300.0)
				for j in rate:
					var t := float(j) / rate
					out[at + j] += sin(TAU * f * t) * 0.04 * exp(-t * 3.0)
	return _seamless(out, fade)
