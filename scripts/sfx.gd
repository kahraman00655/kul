extends Node
## Tüm sesler kodla üretiliyor (ses dosyası yok). Sonra gerçek kayıtlarla değiştirilebilir.

const RATE := 22050

var _streams := {}
var _players := {}   # ses adı -> kendi oynatıcısı (akış hiç değiştirilmez)
var _crackle: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _music: AudioStreamPlayer
var sound_on := true
var music_on := true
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
	# Her sesin kendi oynatıcısı var; aynı anda birkaç kopya için max_polyphony kullanılır.
	# (Çalan bir oynatıcının akışını değiştirmek bazı cihazlarda ses iş parçacığını çökertiyordu.)
	for id: String in _streams.keys():
		var p := AudioStreamPlayer.new()
		p.stream = _streams[id]
		p.max_polyphony = 4
		add_child(p)
		_players[id] = p
	_crackle = _loop_player(_gen_crackle_loop())
	_wind = _loop_player(_gen_wind_loop())
	_rain = _loop_player(_gen_rain_loop())
	_music = _loop_player(_gen_music_loop(), 11025)


func apply_settings(sound: bool, music: bool) -> void:
	sound_on = sound
	music_on = music


func play(id: String, vol_db: float = 0.0, pitch_var: float = 0.08) -> void:
	if not sound_on or not _streams.has(id):
		return
	var p: AudioStreamPlayer = _players[id]
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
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
	_music.volume_db = linear_to_db(0.32) if music_on else -80.0


func _loop_player(samples: PackedFloat32Array, rate: int = RATE) -> AudioStreamPlayer:
	var s := _wav(samples, rate)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = samples.size() - 2
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -60.0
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
func _gen_music_loop() -> PackedFloat32Array:
	var rate := 11025
	var chord_len := 3.0
	var chords := [[110.0, 130.81, 164.81], [87.31, 110.0, 130.81], [130.81, 164.81, 196.0], [98.0, 123.47, 146.83]]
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
	var bells := [659.26, 523.25, 783.99, 587.33]
	for b in bells.size():
		var start := int(rate * (1.5 + b * chord_len))
		var f: float = bells[b]
		for j in int(rate * 2.5):
			if start + j >= n:
				break
			var t := float(j) / rate
			out[start + j] += sin(TAU * f * t) * 0.06 * exp(-t * 1.8)
	return out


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
