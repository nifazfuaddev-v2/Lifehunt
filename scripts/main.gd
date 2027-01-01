extends Node
# Glue: input, travel between areas, saving and co-op.
#
# Co-op: the host's computer runs the world. Joined players send their position
# and button presses, and get snapshots back. Each player's character, bag and
# gold stay in their own save file.

const D = preload("res://scripts/data.gd")
const B = preload("res://scripts/build.gd")
const C = preload("res://scripts/craft.gd")
const Hero = preload("res://scripts/hero.gd")
const World = preload("res://scripts/world.gd")
const Sync = preload("res://scripts/sync.gd")
const Net = preload("res://scripts/net.gd")
const View = preload("res://scripts/view.gd")
const Hud = preload("res://scripts/hud.gd")
const Menus = preload("res://scripts/menus.gd")
const Sfx = preload("res://scripts/sfx.gd")
const View3D = preload("res://scripts/view3d.gd")
const Music = preload("res://scripts/music.gd")
const Settings = preload("res://scripts/settings.gd")
const H = preload("res://scripts/hunt.gd")
const Hubs = preload("res://scripts/hubs.gd")
const Q = preload("res://scripts/quests.gd")

const VERSION = 18  # both sides must match

var hero = null
var world = null
var buyback = []  # what was sold this session, newest first
var parked = null  # area left behind through a town portal
var stock = []
var view
var hud
var menus
var sfx
var music
var offers = []  # quarries on the drum
var night = 0  # the night chosen there
var net
var guests = {}  # host: peer id -> Hero copy
var send_timer = 0.0
var autosave = 0.0
var headless_test = false

# the character models ship in two packs of their own, beside the program
const MODEL_PACKS = ["Lifehunt-Models1.pck", "Lifehunt-Models2.pck"]

func load_model_packs():
	if not OS.has_feature("template"): return  # in the editor the models are in the project
	var missing := []
	for n in MODEL_PACKS:
		var path = OS.get_executable_path().get_base_dir().path_join(n)
		if not FileAccess.file_exists(path) or not ProjectSettings.load_resource_pack(path): missing.append(n)
	if missing:
		OS.alert("Missing next to Lifehunt.exe:\n%s\n\nExtract every download into the same folder." % "\n".join(missing), "Lifehunt")
		get_tree().quit()

func _ready():
	load_model_packs()
	randomize()
	Hero.import_old_saves()
	view = View.new(); add_child(view)
	var layer = CanvasLayer.new(); add_child(layer)
	hud = Hud.new(); hud.game = self; layer.add_child(hud)
	menus = Menus.new(); menus.game = self; layer.add_child(menus)
	sfx = Sfx.new(); add_child(sfx)
	music = Music.new(); add_child(music)
	Settings.load_into(self)
	net = Net.new(); add_child(net)
	net.joined.connect(_on_joined)
	net.peer_left.connect(_on_peer_left)
	net.received.connect(_on_message)
	net.failed.connect(_on_net_failed)
	get_tree().set_auto_accept_quit(false)
	menus.open_title()

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()
		net.close()
		get_tree().quit()

func _save():
	if hero != null: hero.save()

func is_client():
	return net.active() and not net.hosting

# ---------- characters and travel ----------
# test_hunter: 0 for a normal start, otherwise the level to start at
func new_character(cls, name, slot, test_hunter = 0):
	hero = Hero.new()
	hero.create(cls, name if name != "" else D.CLASSES[cls].name, slot)
	if test_hunter: hero.make_sandbox(test_hunter)
	parked = null
	offers = []
	night = 0
	restock()
	buyback = []
	if test_hunter:
		enter("town")
		hud.add_message("Test hunter ready: press H for Hearts, P for your tree, U to Awaken", Color(1, 0.9, 0.6))
	else:
		enter("saltshore")
		hud.add_message("Hunt down the Shore Tyrant at the far end of the river bank", Color(1, 0.9, 0.6))
	_save()

func load_hero(slot):
	hero = Hero.new()
	if not hero.load_slot(slot): return false
	parked = null
	offers = []
	night = 0
	restock()
	buyback = []
	return true

func continue_slot(slot):
	if load_hero(slot): enter(home_hub())

# ---------- hubs ----------
func hub_open(i) -> bool:
	return i == 0 or D.ACTS[i].areas[0] in hero.unlocked

# the hub last visited, or for an older character the furthest one reached
func home_hub() -> String:
	var at = Hubs.IDS.find(hero.hub)
	if at >= 0 and hub_open(at): return hero.hub
	for i in range(Hubs.IDS.size() - 1, -1, -1):
		if hub_open(i): return Hubs.IDS[i]
	return "town"

# the hub that serves an area
func hub_for(id) -> String:
	if id in Hubs.IDS: return id
	for i in D.ACTS.size():
		if id in D.ACTS[i].areas: return Hubs.IDS[i]
	return home_hub()

# ---------- quests ----------
func accept_quest(id):
	hero.quests[id] = {"n": 0}
	gear_changed()
	_save()

# hand a finished quest in; false if there is no room for the reward
func claim_quest(id) -> bool:
	var q = Q.quest(id)
	if Q.state(hero, q) != "ready" or hero.bag.size() >= Hero.BAG_SIZE: return false
	var pay = Q.pay(q)
	var mine = hero.quests.get(id, {})
	mine["paid"] = true
	hero.quests[id] = mine
	hero.gold += pay.gold
	if pay.gem > 0: gain("gem", pay.gem)
	var item = Hero.unique_item(pay.unique, pay.ilvl) if pay.unique != "" else Hero.roll_item(pay.ilvl, 0.5, "", 2)
	hero.bag.append(item)
	gain("xp", pay.xp)
	hud.add_message("%s: received %s" % [q.title, item.name], Hero.RARITY_COLORS[item.rarity])
	sfx.play("level")
	gear_changed()
	_save()
	return true

# ---------- trading ----------
func sell(i):
	var it = hero.bag[i]
	hero.gold += Hero.sell_price(it)
	hero.bag.remove_at(i)
	buyback.push_front(it)
	if buyback.size() > 12: buyback.pop_back()
	gear_changed()

func buy_back(k):
	var it = buyback[k]
	if hero.gold < Hero.sell_price(it) or hero.bag.size() >= Hero.BAG_SIZE: return
	hero.gold -= Hero.sell_price(it)
	hero.bag.append(it)
	buyback.remove_at(k)
	gear_changed()

# the quarries offered for a night; they change after each kill
func hunt_offers(want = 0):
	var top = mini(hero.hunt_best + 1, H.MAX_NIGHT)
	want = clampi(want if want > 0 else (night if night > 0 else top), 1, top)
	if offers.is_empty() or offers[0].night != want: offers = H.offers(want)
	night = want
	return offers

func start_hunt(contract):
	if is_client() or not hero.hunt_open(): return
	parked = null
	_move_party(_new_world("hunt", contract))
	menus.close()
	announce("%s: find the %d tracks" % [world.area.name, H.TRACKS], Color(0.75, 0.9, 1.0))
	_save()

func restock():
	stock = []
	for i in 8:
		var it = Hero.roll_item(hero.level + 1, 0.3)
		if it.rarity == 3: it = Hero.roll_item(hero.level + 1, 0.0, "", 2)
		stock.append(it)

func _attach(w):
	world = w
	view.world = w

func _new_world(id, contract = {}):
	var w = World.new()
	w.contract = contract
	w.message.connect(announce)
	w.sound.connect(sfx.play)
	w.wiped.connect(_on_wiped)
	w.boss_killed.connect(_on_boss_killed)
	w.reward.connect(_on_reward)
	w.setup(id)
	return w

# put everyone in the party into a world (new, or the one left by town portal)
func _move_party(w):
	_attach(w)
	var everyone = {1: hero}
	everyone.merge(guests)
	var i = 0
	for peer in everyone:
		var p = w.players.get(peer)
		if p == null:
			p = w.add_player(peer, everyone[peer])
		else:
			p.refill()
			p.pos = w.spawn_point()
		if not w.solid(p.pos + Vector2(i * 0.8, 0)): p.pos += Vector2(i * 0.8, 0)
		p.seq += 1
		i += 1
	w.local = w.players[1]
	if w.is_town: hero.hub = w.area_id
	for peer in guests:
		net.send(peer, Sync.area_message(w, peer))

func enter(id):
	_move_party(_new_world(id))
	menus.close()

func travel(id):
	if is_client(): return
	parked = null
	enter(id)
	_save()

func to_town():
	if world.is_town: return
	if is_client():
		hud.add_message("Only the host can open a town portal", Color(0.8, 0.8, 0.8))
		return
	var hub = hub_for(world.area_id)
	parked = world
	enter(hub)
	restock()
	_tell_guests({"t": "restock"})
	_save()

func return_through_portal():
	var w = parked
	parked = null
	_move_party(w)

func announce(text, color):
	hud.add_message(text, color)
	_tell_guests({"t": "msg", "text": text, "color": color})

func _tell_guests(msg):
	for peer in guests:
		net.send(peer, msg)

func _on_reward(peer, kind, value):
	if peer == 1:
		gain(kind, value)
		return
	if not guests.has(peer): return
	# keep the host's copy in step so stats are right, then tell the player
	var h = guests[peer]
	if kind == "xp" and h.gain_xp(value) > 0 and world.players.has(peer): world.players[peer].refill()
	if kind == "item": h.bag.append(value)
	if kind == "part": h.parts[value[0]] = h.parts.get(value[0], 0) + value[1]
	net.send(peer, {"t": "reward", "kind": kind, "value": value})

# something for the character on this computer
func gain(kind, value):
	match kind:
		"gold": hero.gold += value
		"gem":
			hero.gems += value
			hud.add_message("Skill Gem found  (press K)", Color(0.5, 1.0, 0.85))
			sfx.play("level")
		"quest":
			for line in Q.note(hero, value[0], value[1]):
				hud.add_message(line, Color(0.7, 0.95, 0.6))
				sfx.play("pickup")
		"part":
			hero.parts[value[0]] = hero.parts.get(value[0], 0) + value[1]
			if C.TROPHIES.has(value[0]): hud.add_message("Trophy: %s  (take it to the smith)" % C.TROPHIES[value[0]], Color(1, 0.75, 0.4))
		"item":
			hero.bag.append(value)
			sfx.play("drop" if value.rarity == 3 else "pickup")
		"xp":
			if hero.gain_xp(value) > 0:
				var p = world.local
				p.life = hero.st.life
				p.mana = hero.st.mana
				world.texts.append({"pos": p.pos, "text": "LEVEL %d" % hero.level, "color": Color(1, 0.9, 0.4), "t": 0.9, "big": true})
				sfx.play("level")
				hud.add_message("Passive point  (press P)", Color(0.6, 0.9, 1.0))

func record_hunt(n):
	hero.hunt_best = maxi(hero.hunt_best, n)
	hero.hunt_kills += 1
	offers = []
	night = 0
	hud.banner("QUARRY TAKEN", "Night %d of the Hunt" % n, Color(1.0, 0.85, 0.3))
	sfx.play("level")
	_save()

func record_kill(id):
	var first_end = id == "last" and not id in hero.killed
	if not id in hero.killed:
		hero.killed.append(id)
		if D.ACTS.any(func(act): return act.areas.back() == id): gain("gem", 1)
		var heart = B.heart_of(D.AREAS[id].boss)
		if heart != "" and not hero.sandbox: hud.add_message("You claimed the %s  (press H)" % B.HEARTS[heart].name, B.HEARTS[heart].color)
		if id == "gallows" and not hero.sandbox: hud.add_message("You can now Awaken  (press U)", Color(1, 0.75, 0.4))
	for n in D.AREAS[id].next:
		if not n in hero.unlocked:
			hero.unlocked.append(n)
			hud.add_message("Waypoint unlocked: " + D.AREAS[n].name, Color(0.5, 0.85, 1.0))
	var act_done = 0
	for i in D.ACTS.size():
		if D.ACTS[i].areas.back() == id: act_done = i + 1
	if act_done > 0:
		hud.add_message("ACT %d COMPLETE" % act_done, Color(1, 0.85, 0.3))
	else:
		hud.add_message("The hunt is done! Step to the portal and press F", Color(1, 0.9, 0.6))
	if first_end: menus.open_ending()
	_save()

func _on_boss_killed(id):
	var n = world.contract.get("night", 0)
	music.sting("victory")
	if id == "hunt": record_hunt(n)
	else: record_kill(id)
	_tell_guests({"t": "kill", "area": id, "night": n})

func _on_wiped():
	menus.open_dead()
	_tell_guests({"t": "wiped"})

func _penalty():
	hero.gold -= int(hero.gold * 0.1)

# travel between the points of one area
func warp_to(i):
	if is_client(): net.send(1, {"t": "warp", "i": i})
	else: world.warp(world.local, i)
	menus.close()

# get up at the last checkpoint instead of walking back from the village
func rise_at_checkpoint():
	if is_client(): return
	_penalty()
	_tell_guests({"t": "penalty"})
	world.rise()
	menus.close()

func respawn():
	if is_client(): return
	_penalty()
	_tell_guests({"t": "penalty"})
	var hub = hub_for(world.area_id)
	parked = null
	enter(hub)
	_save()

func to_title(note = ""):
	_save()
	net.close()
	guests = {}
	hero = null
	world = null
	parked = null
	hud.log_lines = []
	view.world = null
	view.queue_redraw()
	menus.open_title(note)

# call after changing gear, Hearts, tree or Awakening
func gear_changed():
	var p = world.local
	p.life = min(p.life, hero.st.life)
	p.mana = min(p.mana, hero.st.mana)
	if is_client(): net.send(1, {"t": "hero", "hero": hero.to_dict()})

# ---------- co-op ----------
func open_to_friends():
	if net.active(): return true
	if not net.host():
		hud.add_message("Could not open port %d. Is another copy already hosting?" % Net.PORT, Color(1, 0.5, 0.4))
		return false
	hud.add_message("Your game is open. Friends can join now.", Color(0.6, 1.0, 0.6))
	return true

func host_slot(slot):
	continue_slot(slot)
	if open_to_friends(): menus.open_party()

func join_game(slot, address):
	if not load_hero(slot): return
	if not net.join(address.strip_edges()):
		hero = null
		menus.open_coop("That address is not valid.")
		return
	menus.open_connecting(address)

func _on_joined():
	net.send(1, {"t": "hello", "version": VERSION, "hero": hero.to_dict()})

func _on_net_failed(reason):
	to_title(reason)

func _on_peer_left(id):
	if not net.hosting:
		to_title("The host closed the game.")
		return
	if not guests.has(id): return
	announce(guests[id].char_name + " left the hunt", Color(0.8, 0.8, 0.8))
	guests.erase(id)
	for w in [world, parked]:
		if w != null: w.remove_player(id)
	if not world.players.is_empty() and world.players.values().all(func(o): return o.down): _on_wiped()

# A guest's character data comes over the network, so check it before using it.
func _read_hero(d):
	if not d is Dictionary or not D.CLASSES.has(d.get("cls", "")): return null
	var gear = d.get("gear")
	if not gear is Dictionary or not gear.get("weapon") is Dictionary or not D.WEAPONS.has(gear.weapon.get("type", "")): return null
	for s in gear:
		var it = gear[s]
		if not it is Dictionary or not it.get("stats") is Dictionary: return null
		if int(it.get("temper", 0)) < 0 or int(it.get("temper", 0)) > 10: return null
		if s.begins_with("charm") and not D.CHARMS.has(it.get("type", "")): return null
	var h = Hero.new()
	for k in ["hearts", "parts", "quests"]:
		if d.has(k) and not d[k] is Dictionary: return null
	if not d.get("gifts", []) is Array: return null
	var learned = d.get("learned")
	var bar = d.get("slots")
	if not learned is Array or learned.any(func(x): return not D.SKILLS.has(x)): return null
	if not bar is Array or bar.size() != 4 or bar.any(func(x): return not (x is String and (x == "" or x in learned))): return null
	if int(d.get("gems", 0)) < 0 or int(d.get("gems", 0)) > 200: return null
	for list in d.get("hearts", {}).values():
		if not list is Array or list.any(func(x): return not B.HEARTS.has(x)): return null
	if d.get("awakening", "") != "" and not B.AWAKENINGS.has(d.awakening): return null
	if d.get("gifts", []).any(func(i): return int(i) < 0 or int(i) > 3): return null
	var probe = Hero.new()
	probe.cls = d.cls
	probe.level = clampi(int(d.get("level", 1)), 1, Hero.MAX_LEVEL)
	if not probe.passives_ok(d.get("passives")): return null
	h.from_dict(d)
	h.level = clampi(h.level, 1, Hero.MAX_LEVEL)
	h.char_name = str(h.char_name).left(16)
	h.recalc()
	return h

func _on_message(id, msg):
	if net.hosting: _host_message(id, msg)
	else: _client_message(msg)

func _host_message(id, msg):
	if msg.t == "hello":
		if msg.get("version") != VERSION:
			net.send(id, {"t": "refused", "why": "The host has a different version of Lifehunt."})
			return
		var h = _read_hero(msg.get("hero"))
		if h == null or guests.has(id): return
		guests[id] = h
		var p = world.add_player(id, h)
		var host_p = world.players[1]
		p.pos = host_p.pos
		p.seq += 1
		net.send(id, Sync.area_message(world, id))
		announce(h.char_name + " joined the hunt", Color(0.6, 1.0, 0.6))
		return
	if not guests.has(id) or not world.players.has(id): return
	var p = world.players[id]
	match msg.t:
		"in":
			if msg.area != world.area_id: return
			p.held = msg.held
			p.aim = msg.aim
			if msg.seq == p.seq and not p.down:
				# trust the player's own movement, within reason
				if p.pos.distance_to(msg.pos) < 4.0 and not world.solid(msg.pos): p.pos = msg.pos
				else: p.seq += 1
				p.facing = msg.facing
				p.moving = msg.moving
				p.dodge_t = msg.dodge_t
		"flask": world.use_flask(p, clampi(msg.i, 0, 1))
		"pickup": world.pick_up(p)
		"open": world.open_chest(p)
		"warp": world.warp(p, int(msg.i))
		"dodged": sfx.play("dodge")
		"hero":
			var h = _read_hero(msg.get("hero"))
			if h == null: return
			guests[id] = h
			p.hero = h
			p.life = min(p.life, h.st.life)
			p.mana = min(p.mana, h.st.mana)

func _client_message(msg):
	match msg.t:
		"area":
			var w = Sync.make_mirror(msg, hero)
			_attach(w)
			menus.close()
		"snap":
			if world != null: Sync.apply(world, msg, sfx)
		"reward":
			if world != null: gain(msg.kind, msg.value)
		"msg": hud.add_message(msg.text, msg.color)
		"kill":
			music.sting("victory")
			if msg.area == "hunt": record_hunt(int(msg.night))
			else: record_kill(msg.area)
		"restock": restock()
		"wiped": menus.open_dead()
		"penalty":
			_penalty()
			menus.close()
		"refused": to_title(str(msg.why))

# host: send everyone what the world looks like now
func _broadcast():
	if not guests.is_empty():
		for peer in guests:
			net.send(peer, Sync.snapshot(world, peer, world.out_fx, world.out_texts, world.out_sounds), false)
	world.out_fx = []
	world.out_texts = []
	world.out_sounds = []

# ---------- input ----------
func interaction():
	if world == null: return ""
	var p = world.local
	if world.is_town:
		var n = world.npc_near(p)
		if n != null: return n.role if n.role != "" else "talk"
		if p.pos.distance_to(Hubs.WAYPOINT) < 2.0: return "waypoint"
		if p.pos.distance_to(Hubs.DRUM) < 2.0: return "drum"
		if p.pos.distance_to(Hubs.STASH) < 1.9: return "stash"
		if (parked != null or (is_client() and world.portal != null)) and p.pos.distance_to(Hubs.PORTAL) < 2.0: return "return"
	if world.item_near(p) != null: return "item"
	if not world.is_town:
		if world.chest_near(p) != null: return "chest"
		if world.portal != null and p.pos.distance_to(world.portal) < 2.0: return "portal"
		if world.point_near(p) >= 0: return "point"
	return ""

func prompt():
	if menus.visible or world == null: return ""
	var p = world.local
	if p.down: return "You are down. A friend can revive you by standing beside you."
	var what = interaction()
	if what == "drum" and not hero.hunt_open(): return "The Hunt Drum is silent until the First Hunter falls (end of Act 5)"
	if is_client() and what in ["waypoint", "return", "portal", "drum"]: return "Only the host chooses where the party goes"
	match what:
		"vendor": return "F  -  Trade with " + world.npc_near(p).name
		"smith": return "F  -  Craft with " + world.npc_near(p).name
		"talk": return "F  -  Talk to " + world.npc_near(p).name
		"drum": return "F  -  Beat the Hunt Drum"
		"stash": return "F  -  Open your stash"
		"waypoint": return "F  -  Travel"
		"return": return "F  -  Return to " + parked.area.name
		"portal": return "F  -  Go to " + Hubs.NAMES[Hubs.act(home_hub() if world.area_id == "hunt" else hub_for(world.area_id))] + "  " + ("(the drum has new quarries)" if world.area_id == "hunt" else "(the waypoint has the next area)")
		"item": return "F  -  Pick up"
		"chest": return "F  -  Open the " + {"chest": "chest", "rare_chest": "ancient chest", "vault_chest": "reliquary"}[world.chest_near(p).kind]
		"point": return "F  -  " + ("Waypoint" if world.props[world.point_near(p)].kind == "waypoint" else "Checkpoint") + ": travel"
	if world.is_town and parked != null:
		return "Your return portal is at the south end of the camp"
	return ""

func interact():
	var what = interaction()
	if what == "vendor": menus.open_vendor()
	elif what == "smith": menus.open_smith()
	elif what == "stash": menus.open_stash()
	elif what == "talk": menus.open_talk(world.npc_near(world.local))
	elif what == "point": menus.open_map()
	elif what == "chest":
		if is_client(): net.send(1, {"t": "open"})
		else: world.open_chest(world.local)
	elif what == "item":
		if world.local.hero.bag.size() >= Hero.BAG_SIZE:
			hud.add_message("Your bag is full. Sell something in a hub.", Color(1, 0.5, 0.4))
		elif is_client(): net.send(1, {"t": "pickup"})
		else: world.pick_up(world.local)
	elif is_client(): return
	elif what == "waypoint": menus.open_waypoint()
	elif what == "drum":
		if hero.hunt_open(): menus.open_hunt()
	elif what == "return": return_through_portal()
	elif what == "portal":
		var hunted = world.area_id == "hunt"
		var hub = home_hub() if hunted else hub_for(world.area_id)
		parked = null
		enter(hub)
		restock()
		_tell_guests({"t": "restock"})
		_save()
		if hunted: menus.open_hunt()
		else: menus.open_waypoint()

func _unhandled_input(ev):
	if not (ev is InputEventKey and ev.pressed and not ev.echo): return
	if ev.physical_keycode == KEY_F11:
		var full = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if world == null: return
	if menus.visible:
		# hop between the character screens with their keys
		var tabs = {KEY_I: "inventory", KEY_H: "hearts", KEY_P: "tree", KEY_U: "awaken", KEY_K: "skills"}
		var here = menus.current in tabs.values()
		if menus.current == "map" and ev.physical_keycode == KEY_M:
			menus.close()
			return
		if here and tabs.has(ev.physical_keycode) and tabs[ev.physical_keycode] != menus.current:
			menus.call("open_" + tabs[ev.physical_keycode])
			return
		if menus.current != "dead" and (ev.physical_keycode == KEY_ESCAPE or (ev.physical_keycode == KEY_I and menus.current == "inventory") or (ev.physical_keycode == KEY_H and menus.current == "hearts") or (ev.physical_keycode == KEY_P and menus.current == "tree") or (ev.physical_keycode == KEY_U and menus.current == "awaken") or (ev.physical_keycode == KEY_J and menus.current == "quests") or (ev.physical_keycode == KEY_K and menus.current == "skills")):
			menus.close()
		return
	match ev.physical_keycode:
		KEY_ESCAPE: menus.open_pause()
		KEY_I: menus.open_inventory()
		KEY_M: menus.open_map()
		KEY_J: menus.open_quests()
		KEY_H: menus.open_hearts()
		KEY_P: menus.open_tree()
		KEY_U: menus.open_awaken()
		KEY_K: menus.open_skills()
		KEY_F: interact()
		KEY_T: to_town()
		KEY_1: _flask(0)
		KEY_2: _flask(1)
		KEY_SPACE:
			var before = world.local.dodge_t
			world.dodge(world.local, _move_dir())
			if is_client() and world.local.dodge_t > before: net.send(1, {"t": "dodged"})

func _flask(i):
	if is_client(): net.send(1, {"t": "flask", "i": i})
	else: world.use_flask(world.local, i)

func _move_dir():
	var s = Vector2()
	if menus.visible: return s
	if Input.is_physical_key_pressed(KEY_W): s.y -= 1
	if Input.is_physical_key_pressed(KEY_S): s.y += 1
	if Input.is_physical_key_pressed(KEY_A): s.x -= 1
	if Input.is_physical_key_pressed(KEY_D): s.x += 1
	if s == Vector2(): return s
	return View.uniso(s.normalized()).normalized()

func _held_buttons():
	var held = 0
	if menus.visible: return held
	# a click on a button on screen is not an attack
	if get_viewport().gui_get_hovered_control() == null:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): held |= 1
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): held |= 2
	if Input.is_physical_key_pressed(KEY_Q): held |= 4
	if Input.is_physical_key_pressed(KEY_E): held |= 8
	if Input.is_physical_key_pressed(KEY_R): held |= 16
	return held

func _process(dt):
	music.follow(world)
	_soundscape(dt)
	if world == null: return
	if not world.is_town and world.local != null: world.reveal(world.local.pos)
	# a solo game pauses while a menu is open; a shared one keeps running
	if menus.visible and not net.active(): return
	dt = min(dt, 0.05)
	step(dt, _move_dir(), _held_buttons(), view.mouse_world(), not menus.visible and Input.is_physical_key_pressed(KEY_SHIFT))
	autosave += dt
	if autosave > 20.0:
		autosave = 0.0
		_save()

# footsteps and the background noise of wherever you are
func _soundscape(dt):
	if world == null:
		sfx.ambience("")
		return
	var p = world.local
	var walking = p.moving and not p.down and p.dodge_t <= 0.0 and not (menus.visible and not net.active())
	sfx.walk(dt, walking, p.sprinting, View3D.surface_of(world))
	sfx.ambience(View3D.ambience_of(world))

func step(dt, move, held, aim, sprint = false):
	var me = world.local
	world.move_player(me, dt, move, sprint)
	send_timer += dt
	if is_client():
		world.tick_visuals(dt)
		Sync.glide(world, dt)
		if send_timer >= 0.033:
			send_timer = 0.0
			net.send(1, {"t": "in", "area": world.area_id, "pos": me.pos, "facing": me.facing, "moving": me.moving,
				"dodge_t": me.dodge_t, "seq": me.seq, "held": held, "aim": aim}, false)
		return
	me.held = held
	me.aim = aim
	for p in world.players.values():
		if p != me:
			p.dodge_cd = 0.0
			p.dodge_t = max(0.0, p.dodge_t - dt)
		for slot in 5:
			if p.held & (1 << slot): world.cast(p, slot, p.aim)
	if world.is_town and parked != null:
		world.portal = Hubs.PORTAL
	world.update(dt)
	if net.active():
		if send_timer >= 0.05:
			send_timer = 0.0
			_broadcast()
	else:
		world.out_fx = []
		world.out_texts = []
		world.out_sounds = []
