extends RefCounted
# One player inside an area. The Hero holds what is saved; this holds what only
# matters while playing. In co-op the host keeps one of these for everybody.

var id = 1
var hero
var pos = Vector2()
var facing = Vector2(1, 0)
var life = 1.0
var mana = 1.0
var cds = [0.0, 0.0, 0.0, 0.0, 0.0]
var dodge_cd = 0.0
var dodge_t = 0.0
var dodge_dir = Vector2()
var buffs = []
var charm_cd = {}
var immune = {}
var flasks = [3.0, 3.0]  # life, mana charges
var flask_heal = [0.0, 0.0]
var down = false
var revive = 0.0
var moving = false
var stamina = 1.0
var sprinting = false
var winded = false  # ran dry: wait before sprinting again
var swing = 0.0  # attack animation timer
var seq = 0  # raised whenever the host moves a remote player (leap, dash, travel)
var held = 0  # remote player's held skill buttons, one bit per slot
var aim = Vector2()
var proc = {}  # cooldowns of Heart effects
var aura_t = 0.0
var storm_t = 0.0
var rage = 0.0  # stacks from kills
var rage_t = 0.0

func setup(peer, h):
	id = peer
	hero = h
	refill()

func refill():
	hero.recalc()
	life = hero.st.life
	mana = hero.st.mana
	down = false
	revive = 0.0

func buff_value(key):
	var v = 0.0
	for b in buffs:
		v += b.stats.get(key, 0.0)
	return v
