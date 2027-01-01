extends RefCounted
# Turns the host's world into snapshots and applies them on a joined player's copy.

const D = preload("res://scripts/data.gd")
const Hero = preload("res://scripts/hero.gd")
const World = preload("res://scripts/world.gd")
const Player = preload("res://scripts/player.gd")
const H = preload("res://scripts/hunt.gd")

const PLAYER_FIELDS = ["pos", "facing", "life", "mana", "cds", "buffs", "charm_cd", "flasks", "down", "revive", "seq", "moving", "swing", "dodge_t", "rage"]
const ENEMY_FIELDS = ["id", "type", "name", "pos", "r", "hp", "max", "color", "el", "state", "dir", "frozen", "flash", "rare", "boss", "mods", "ail", "beast", "stag", "broken", "ai", "t"]

# ---------- host side ----------
static func area_message(w, peer):
	return {"t": "area", "id": w.area_id, "W": w.W, "H": w.H, "grid": w.grid, "rooms": w.rooms, "you": peer,
		"pos": w.players[peer].pos, "seq": w.players[peer].seq, "props": w.props, "contract": w.contract, "sites": w.sites,
		"paths": w.paths, "decor": w.decor, "decks": w.decks, "landmark": w.landmark}

static func snapshot(w, peer, fx, texts, sounds):
	var players = []
	for p in w.players.values():
		var d = {"id": p.id, "cls": p.hero.cls, "name": p.hero.char_name, "level": p.hero.level,
			"weapon": p.hero.gear.weapon.type, "helm": p.hero.gear.has("helm"), "maxlife": p.hero.st.life}
		for f in PLAYER_FIELDS: d[f] = p.get(f)
		players.append(d)
	# only send what is near this player, to keep snapshots small
	var here = w.players[peer].pos
	var enemies = []
	for e in w.enemies:
		if not e.boss and e.pos.distance_to(here) > 19.0: continue
		var row = []
		for f in ENEMY_FIELDS: row.append(e[f])
		enemies.append(row)
	var shots = []
	for s in w.shots:
		if s.pos.distance_to(here) > 22.0: continue
		shots.append([s.pos, s.vel, s.el, s.hostile, s.r])
	return {"t": "snap", "area": w.area_id, "players": players, "enemies": enemies, "shots": shots, "zones": w.zones,
		"drops": w.drops.filter(func(d): return d.owner == peer), "portal": w.portal, "used": PackedByteArray(w.props.map(func(l): return 1 if l.used else 0)), "hunt_t": w.hunt_time, "fx": fx, "texts": texts, "sounds": sounds}

# ---------- joined player side ----------
static func make_mirror(msg, hero):
	var w = World.new()
	w.area_id = msg.id
	w.is_town = msg.id in load("res://scripts/hubs.gd").IDS
	w.npcs = load("res://scripts/hubs.gd").people(msg.id)
	w.contract = msg.get("contract", {})
	w.area = H.area_for(w.contract) if msg.id == "hunt" else D.AREAS[msg.id] if D.AREAS.has(msg.id) else {"name": "Ferry Camp", "level": 1, "floor": Color(0.42, 0.31, 0.2), "wall": Color(0.2, 0.32, 0.16)}
	w.W = msg.W; w.H = msg.H; w.grid = msg.grid; w.rooms = msg.rooms; w.props = msg.props; w.sites = msg.get("sites", [])
	w.paths = msg.get("paths", []); w.decor = msg.get("decor", []); w.decks = msg.get("decks", []); w.landmark = msg.get("landmark")
	var p = Player.new()
	p.setup(msg.you, hero)
	p.pos = msg.pos
	p.seq = msg.seq
	w.players[msg.you] = p
	w.local = p
	return w

static func apply(w, msg, sfx):
	if msg.area != w.area_id: return
	var seen = {}
	for d in msg.players:
		var id = d.id
		seen[id] = true
		var p = w.players.get(id)
		if p == null:
			p = Player.new()
			p.id = id
			p.hero = Hero.new()
			p.pos = d.pos
			w.players[id] = p
		if p == w.local:
			# we move ourselves; accept the host's position only when it moved us
			for f in PLAYER_FIELDS:
				if not f in ["pos", "facing", "seq", "moving", "swing", "dodge_t"]: p.set(f, d[f])
			if d.seq != p.seq:
				p.seq = d.seq
				p.pos = d.pos
				p.dodge_t = 0.0
			p.swing = max(p.swing, d.swing)
		else:
			p.hero.cls = d.cls
			p.hero.char_name = d.name
			p.hero.level = d.level
			p.hero.gear = {"weapon": {"type": d.weapon}}
			if d.helm: p.hero.gear.helm = {}
			p.hero.st = {"life": d.maxlife}
			var old = p.pos
			for f in PLAYER_FIELDS: p.set(f, d[f])
			if old.distance_to(d.pos) < 2.0: p.pos = old
			p.set_meta("goal", d.pos)
	for id in w.players.keys():
		if not seen.has(id): w.players.erase(id)

	var by_id = {}
	for e in w.enemies: by_id[e.id] = e
	var list = []
	w.boss = null
	for row in msg.enemies:
		var e = by_id.get(row[0], {})
		var old = e.get("pos")
		for i in ENEMY_FIELDS.size(): e[ENEMY_FIELDS[i]] = row[i]
		e.goal = e.pos
		if old != null and old.distance_to(e.pos) < 2.0: e.pos = old
		list.append(e)
		if e.boss: w.boss = e
	w.enemies = list
	w.shots = msg.shots.map(func(s): return {"pos": s[0], "vel": s[1], "el": s[2], "hostile": s[3], "r": s[4]})
	w.zones = msg.zones
	w.drops = msg.drops
	w.portal = msg.portal
	for i in mini(w.props.size(), msg.used.size()): w.props[i].used = msg.used[i] == 1
	w.hunt_time = msg.hunt_t
	w.fx.append_array(msg.fx)
	w.texts.append_array(msg.texts)
	for s in msg.sounds: sfx.play(s)

# smooth movement between snapshots
static func glide(w, dt):
	var k = min(1.0, dt * 14.0)
	for e in w.enemies: e.pos = e.pos.lerp(e.goal, k)
	for p in w.players.values():
		if p != w.local and p.has_meta("goal"): p.pos = p.pos.lerp(p.get_meta("goal"), k)
	for s in w.shots: s.pos += s.vel * dt
