extends RefCounted
## Küçük ses efektleri kodla üretilir (ses dosyası gerekmez): kilit, kapı, anahtar.
## Hepsi 22 050 Hz, tek kanallı 16 bit.

const RATE := 22050


## Anahtar kilide girer, iki tur döner (iki tık), dil çekilir (tok bir "klak").
static func unlock() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 1.0))
	_scrape(samples, 0.0, 0.16, 0.12) # anahtarın girişi
	_click(samples, 0.3, [2300.0, 3500.0, 5200.0], 0.035, 0.6)
	_click(samples, 0.58, [2100.0, 3300.0, 4900.0], 0.035, 0.6)
	_thud(samples, 0.8, 170.0, 0.09, 0.8) # dil
	_click(samples, 0.8, [1500.0, 2600.0], 0.05, 0.35)
	return _stream(samples)


## Kapı açılırken hafif gıcırtı.
static func door_creak() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 0.9))
	var phase := 0.0
	for i in samples.size():
		var t := float(i) / RATE
		var frequency := 430.0 + 160.0 * t + 25.0 * sin(t * 37.0)
		phase += TAU * frequency / RATE
		var envelope := sin(PI * t / 0.9) * 0.12
		# Testere dişine yakın dalga: tahta gıcırtısı gibi pürüzlü
		samples[i] += envelope * (sin(phase) + 0.45 * sin(phase * 2.0) + 0.25 * sin(phase * 3.0))
	return _stream(samples)


## Anahtarlık seramik kâseye düşer: birkaç metal şıngırtısı ve kâse tıkırtısı.
static func key_drop() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 0.8))
	_thud(samples, 0.0, 900.0, 0.03, 0.35) # kâseye değiş
	_click(samples, 0.0, [2650.0, 4150.0, 5900.0], 0.22, 0.55)
	_click(samples, 0.1, [2900.0, 4400.0, 6300.0], 0.18, 0.35)
	_click(samples, 0.17, [2500.0, 3900.0, 5600.0], 0.15, 0.22)
	_click(samples, 0.24, [3100.0, 4700.0], 0.1, 0.12)
	return _stream(samples)


## Kısa vurgulu metal tık: birkaç sönümlenen sinüs ve çok kısa gürültü.
static func _click(samples: PackedFloat32Array, start: float, partials: Array, decay: float, volume: float) -> void:
	var first := int(start * RATE)
	var length := int(decay * 6.0 * RATE)
	for i in length:
		var index := first + i
		if index >= samples.size():
			break
		var t := float(i) / RATE
		var envelope := exp(-t / decay)
		var value := 0.0
		for k in partials.size():
			value += sin(TAU * partials[k] * t) / (k + 1.0)
		if t < 0.006:
			value += randf_range(-1.0, 1.0) * 1.5
		samples[index] += value * envelope * volume * 0.5


## Tok vuruş: alçak sinüs ve biraz gürültü.
static func _thud(samples: PackedFloat32Array, start: float, frequency: float, decay: float, volume: float) -> void:
	var first := int(start * RATE)
	for i in int(decay * 6.0 * RATE):
		var index := first + i
		if index >= samples.size():
			break
		var t := float(i) / RATE
		var noise := randf_range(-1.0, 1.0) * exp(-t / 0.01)
		samples[index] += (sin(TAU * frequency * t) + 0.6 * noise) * exp(-t / decay) * volume * 0.6


## Metal metale sürtünme: süzülmüş gürültü.
static func _scrape(samples: PackedFloat32Array, start: float, length: float, volume: float) -> void:
	var first := int(start * RATE)
	var smooth := 0.0
	for i in int(length * RATE):
		var index := first + i
		if index >= samples.size():
			break
		var t := float(i) / length / RATE
		smooth = lerpf(smooth, randf_range(-1.0, 1.0), 0.35)
		samples[index] += smooth * sin(PI * t) * volume


static func _stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream
