extends Node
# Plays the theme that fits where you are, fading from one to the next.
# The tunes are made by tools/music.py.

const D = preload("res://scripts/data.gd")
const H = preload("res://scripts/hunt.gd")

const TRACKS = ["title", "village", "hunt", "act1", "act1b", "act2", "act2b", "act3", "act3b", "act4", "act4b",
	"act5", "act5b", "boss1", "boss2", "boss3", "boss4", "boss5", "final", "victory", "death"]
const FULL = -8.0  # decibels at 100%

var level = 3  # 0 (off) to 4
var now = ""
var decks = []
var live = 0
var stinger  # a short tune over the top: victory or death
var was_down = false

func _ready():
	for i in 2:
		var p = AudioStreamPlayer.new()
		p.volume_db = -60.0
		add_child(p)
		decks.append(p)
	stinger = AudioStreamPlayer.new()
	add_child(stinger)

func set_level(n):
	level = clampi(n, 0, 4)

func _volume():
	return linear_to_db(level / 4.0) + FULL if level > 0 else -60.0

func pick(world):
	if world == null: return "title"
	if world.is_town: return "village"
	var area = world.area_id
	if area == "hunt": area = H.home_of(world.contract.get("boss", ""))
	var fighting = world.boss != null and world.boss.state != "idle" and world.boss.get("hp", 1.0) > 0.0
	if fighting and area == "last": return "final"
	for i in D.ACTS.size():
		var at = D.ACTS[i].areas.find(area)
		if at < 0: continue
		if fighting: return "boss%d" % (i + 1)
		if world.area_id == "hunt": return "hunt"
		# the second half of each act has its own theme
		return "act%d%s" % [i + 1, "b" if at >= 4 else ""]
	return "village"

func follow(world):
	var down = world != null and world.local != null and world.local.down
	if down and not was_down: sting("death")
	was_down = down
	if world == null: stinger.stop()
	var want = pick(world)
	if want == now: return
	now = want
	live = 1 - live
	var stream = load("res://music/%s.ogg" % want)
	stream.loop = true
	decks[live].stream = stream
	decks[live].play()

func sting(name):
	if level == 0: return
	stinger.stream = load("res://music/%s.ogg" % name)
	stinger.volume_db = _volume() + 2.0
	stinger.play()

func _process(dt):
	# the theme drops back while a sting is playing
	var target = _volume() - (14.0 if stinger.playing else 0.0)
	for i in decks.size():
		var p = decks[i]
		var goal = target if i == live else -60.0
		p.volume_db = move_toward(p.volume_db, goal, dt * 40.0)
		if i != live and p.playing and p.volume_db <= -59.0: p.stop()
