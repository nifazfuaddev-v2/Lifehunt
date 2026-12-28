extends Node
# Plays the theme that fits where you are, fading from one to the next.
# The tunes are made by tools/music.py.

const D = preload("res://scripts/data.gd")

const TRACKS = ["village", "act1", "act2", "act3", "act4", "act5", "boss", "hunt"]
const FULL = -8.0  # decibels at 100%

var level = 3  # 0 (off) to 4
var now = ""
var decks = []
var live = 0

func _ready():
	for i in 2:
		var p = AudioStreamPlayer.new()
		p.volume_db = -60.0
		add_child(p)
		decks.append(p)

func set_level(n):
	level = clampi(n, 0, 4)

func pick(world):
	if world == null or world.is_town: return "village"
	if world.boss != null and world.boss.state != "idle": return "boss"
	if world.area_id == "hunt": return "hunt"
	for i in D.ACTS.size():
		if world.area_id in D.ACTS[i].areas: return "act%d" % (i + 1)
	return "village"

func follow(world):
	var want = pick(world)
	if want == now: return
	now = want
	live = 1 - live
	var stream = load("res://music/%s.ogg" % want)
	stream.loop = true
	decks[live].stream = stream
	decks[live].play()

func _process(dt):
	var target = linear_to_db(level / 4.0) + FULL if level > 0 else -60.0
	for i in decks.size():
		var p = decks[i]
		var goal = target if i == live else -60.0
		p.volume_db = move_toward(p.volume_db, goal, dt * 40.0)
		if i != live and p.playing and p.volume_db <= -59.0: p.stop()
