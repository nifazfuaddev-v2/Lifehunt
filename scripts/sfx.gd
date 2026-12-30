extends Node
# Sound effects, footsteps and the background noise of a place.
# The sounds are made by tools/sounds.py.

const VARIATIONS = {"swing": 3, "hit": 4, "hurt": 3, "dodge": 2, "pickup": 1, "drop": 1, "flask": 1, "level": 1, "boss": 2,
	"die": 4, "die_big": 1, "slam": 3, "cast_phys": 2, "cast_fire": 2, "cast_cold": 2, "cast_light": 2, "cast_chaos": 2, "ui": 1,
	"step_stone": 4, "step_snow": 4, "step_soft": 4}
const AMBIENCE = ["wind", "cave", "fire", "water", "night"]
# these keep their pitch; everything else wavers a little so it never sounds stamped out
const STEADY = ["level", "drop", "pickup", "ui"]
const AMB_FULL = -13.0  # decibels at 100%

var streams = {}
var players = []
var last = {}
var level = 3  # 0 (off) to 4
var muted:
	get: return level == 0
var amb = []
var amb_live = 0
var amb_now = ""
var stride = 0.0

func _ready():
	for k in VARIATIONS:
		streams[k] = []
		for i in VARIATIONS[k]:
			streams[k].append(load("res://sfx/%s_%d.ogg" % [k, i]))
	for i in 16:
		var p = AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	for i in 2:
		var p = AudioStreamPlayer.new()
		p.volume_db = -60.0
		add_child(p)
		amb.append(p)
	# every button clicks
	get_tree().node_added.connect(func(n):
		if n is BaseButton: n.pressed.connect(play.bind("ui")))

func set_level(n):
	level = clampi(n, 0, 4)

func _db():
	return linear_to_db(level / 4.0) if level > 0 else -60.0

func play(name):
	if level == 0 or not streams.has(name): return
	var now = Time.get_ticks_msec()
	if now - last.get(name, -999) < 60: return
	last[name] = now
	for p in players:
		if not p.playing:
			p.stream = streams[name].pick_random()
			p.pitch_scale = 1.0 if name in STEADY else randf_range(0.93, 1.07)
			p.volume_db = _db()
			p.play()
			return

# called every frame: footsteps while walking, on whatever the ground is
func walk(dt, moving, sprinting, surface):
	if not moving:
		stride = 0.2  # the first step comes soon after setting off
		return
	stride -= dt
	if stride > 0.0: return
	stride = 0.25 if sprinting else 0.34
	play("step_" + surface)

func ambience(kind):
	if kind == amb_now: return
	amb_now = kind
	amb_live = 1 - amb_live
	if not kind in AMBIENCE: return
	var stream = load("res://sfx/amb_%s.ogg" % kind)
	stream.loop = true
	amb[amb_live].stream = stream
	amb[amb_live].play()

func _process(dt):
	for i in amb.size():
		var p = amb[i]
		var goal = _db() + AMB_FULL if i == amb_live and level > 0 and amb_now != "" else -60.0
		p.volume_db = move_toward(p.volume_db, goal, dt * 30.0)
		if i != amb_live and p.playing and p.volume_db <= -59.0: p.stop()
