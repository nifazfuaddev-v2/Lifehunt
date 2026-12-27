extends Node
# Sound effects synthesised at start-up, so no audio files are needed.

const RATE = 22050
var streams = {}
var players = []
var last = {}
var muted = false

func _ready():
	# name: [start Hz, end Hz, seconds, noise 0..1, volume]
	var defs = {"swing": [300, 90, 0.09, 0.8, 0.16], "hit": [190, 70, 0.07, 0.5, 0.22], "hurt": [140, 60, 0.18, 0.3, 0.4],
		"dodge": [500, 150, 0.14, 0.9, 0.14], "pickup": [700, 1200, 0.09, 0.0, 0.2], "flask": [300, 700, 0.25, 0.1, 0.25],
		"level": [440, 1320, 0.6, 0.0, 0.3], "boss": [90, 45, 0.9, 0.35, 0.45], "cast_phys": [260, 100, 0.12, 0.6, 0.2],
		"cast_fire": [180, 60, 0.28, 0.7, 0.24], "cast_cold": [1400, 500, 0.25, 0.3, 0.14], "cast_light": [900, 200, 0.14, 0.6, 0.18],
		"cast_chaos": [240, 130, 0.25, 0.25, 0.22]}
	for k in defs:
		streams[k] = _make(defs[k])
	for i in 8:
		var p = AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func _make(d):
	var n = int(RATE * d[2])
	var bytes = PackedByteArray()
	bytes.resize(n * 2)
	var phase = 0.0
	var noise = 0.0
	for i in n:
		var k = float(i) / n
		phase += TAU * lerp(float(d[0]), float(d[1]), k) / RATE
		noise = lerp(noise, randf_range(-1.0, 1.0), 0.5)
		var v = (sin(phase) * (1.0 - d[3]) + noise * d[3]) * (1.0 - k) * d[4] * min(1.0, i / 80.0)
		bytes.encode_s16(i * 2, int(clamp(v, -1.0, 1.0) * 32000))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w

func play(name):
	if muted or not streams.has(name): return
	var now = Time.get_ticks_msec()
	if now - last.get(name, -999) < 60: return
	last[name] = now
	for p in players:
		if not p.playing:
			p.stream = streams[name]
			p.play()
			return
