extends Node
const D = preload("res://scripts/data.gd")
const Hero = preload("res://scripts/hero.gd")
const Sync = preload("res://scripts/sync.gd")
var g
var role = "host"

func frame():
	await get_tree().create_timer(1.0 / 60.0).timeout

func shot(name):
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/%s.png" % name)

func check(ok, what):
	print(role, ("  PASS " if ok else "  FAIL ") + what)

func nearest():
	var me = g.world.local
	var best = null
	for e in g.world.enemies:
		if best == null or e.pos.distance_to(me.pos) < best.pos.distance_to(me.pos): best = e
	return best

# fight whatever is closest for a number of seconds
func play(seconds, attack = true):
	var t = 0.0
	while t < seconds and g.world != null:
		var dt = 1.0 / 60.0
		var e = nearest()
		var held = 0
		var mv = Vector2.ZERO
		var aim = g.world.local.pos + Vector2(1, 0)
		if e != null and attack:
			aim = e.pos
			held = 31
			if e.pos.distance_to(g.world.local.pos) > 1.8: mv = e.pos - g.world.local.pos
		if role == "join" and g.world.item_near(g.world.local) != null:
			mv = Vector2.ZERO
		g.step(dt, mv, held, aim)
		t += dt
		await frame()

func _ready():
	role = OS.get_cmdline_user_args()[0]
	g = preload("res://scripts/main.gd").new()
	add_child(g)
	g.set_process(false)
	if role == "host": await host()
	else: await client()
	get_tree().quit()

func host():
	g.new_character("warden", "Hosty", 0)
	g.hero.gain_xp(3000); g.world.local.refill()
	var solo_hp = g.world.boss.max
	check(g.open_to_friends(), "hosting")
	var waited = 0.0
	while g.guests.is_empty() and waited < 25.0:
		await play(0.1, false); waited += 0.1
	check(g.guests.size() == 1, "guest joined")
	if g.guests.is_empty(): return
	var gid = g.guests.keys()[0]
	var guest = g.world.players[gid]
	check(is_equal_approx(g.world.boss.max, solo_hp * 1.6), "boss scaled for two players")
	# go to a pack of monsters together
	var target = g.world.enemies[0].pos
	for p in [g.world.local, guest]:
		# stand beside the pack, not inside a pillar
		for i in 16:
			p.pos = target + Vector2.from_angle(PI + TAU * i / 16.0) * 3.0
			if g.world._fits(p.pos, 0.3) and g.world.sees(p.pos, target): break
		p.seq += 1
	var before_bag = g.guests[gid].xp
	var start = guest.pos
	for i in 8:
		g.world.local.life = g.hero.st.life; guest.life = guest.hero.st.life
		await play(1.0)
	check(g.guests[gid].xp != before_bag or g.guests[gid].level > 1, "guest earned experience")
	check(guest.pos.distance_to(start) > 0.3, "guest movement reaches host")
	await shot("coop_host")
	# down the guest, then stand beside them
	g.world.enemies = g.world.enemies.filter(func(e): return e.boss)
	g.world.shots.clear(); g.world.zones.clear()
	guest.dodge_t = 0.0
	g.world.hurt(guest, 99999.0, "phys")
	check(guest.down, "guest downed, party not wiped")
	g.world.local.pos = guest.pos; g.world.local.life = g.hero.st.life
	await play(3.2, false)
	check(not guest.down, "guest revived")
	# personal loot
	var item = Hero.roll_item(5, 0.0, "helm", 2)
	guest.pos = g.world.spawn_point(); guest.seq += 1
	g.world.drops.append({"item": item, "owner": gid, "pos": guest.pos, "id": 9999})
	var had = g.guests[gid].bag.size()
	await play(1.5, false)
	check(g.guests[gid].bag.size() > had, "guest picked up own item")
	# leap/dash moves the guest from the host side
	g.travel("reedmire")
	await play(1.0, false)
	check(g.world.players.size() == 2 and g.world.area_id == "reedmire", "party travelled together")
	var boss = g.world.boss
	check(g.guests[gid].passives.size() == 1, "guest's passive reaches the host")
	check(g.guests[gid].hearts_in(0) == ["hungry"], "guest's Heart reaches the host")
	check(g.guests[gid].gear.weapon.get("temper", 0) == 1, "guest's tempered weapon reaches the host")
	check(g.world.props.filter(func(l): return l.kind in ["might", "wind", "haste", "stone"]).size() == 1, "area has a lamp")
	for p in g.world.players.values():
		p.pos = boss.pos + Vector2(3, 3); p.seq += 1; p.refill()
	boss.state = "chase"
	g.world.boss_move(boss, "pools", Vector2(1, 1).normalized(), g.world.local.pos)
	g.world.boss_move(boss, "ring", Vector2(1, 1).normalized(), g.world.local.pos)
	for i in 5:
		for p in g.world.players.values(): p.life = p.hero.st.life
		await play(0.2)
	await shot("coop_boss")
	var size = var_to_bytes(Sync.snapshot(g.world, gid, [], [], [])).compress(FileAccess.COMPRESSION_ZSTD).size()
	print("snapshot bytes (compressed): ", size, "  -> about ", size * 20 / 1024, " KB/s per guest")
	g.world.damage_enemy(g.world.local, boss, 100000.0, "phys")
	await play(1.0, false)
	check(g.guests[gid].parts.get("leech", 0) == 1, "guest gets a boss trophy")
	g.to_town()
	await play(1.0, false)
	check(g.world.is_town and g.world.players.size() == 2, "town portal takes the party")
	g.return_through_portal()
	await play(1.0, false)
	check(g.world.area_id == "reedmire", "return portal")
	for p in g.world.players.values(): g.world.hurt(p, 99999.0, "phys")
	check(g.menus.current == "dead", "party wipe")
	g.respawn()
	await play(1.0, false)
	check(g.world.is_town, "respawn in village")
	# Act 3, and a boss attack that moves players
	g.travel("sinkhole")
	await play(1.0, false)
	check(g.world.area_id == "sinkhole" and g.world.players.size() == 2, "party reaches Act 3")
	var b3 = g.world.boss
	g.world.enemies = [b3]
	for p in g.world.players.values():
		p.pos = b3.pos + Vector2(7, 0); p.seq += 1; p.refill()
	await play(0.15, false)
	b3.state = "chase"; b3.cd = 99.0
	var far = g.world.players[gid].pos.distance_to(b3.pos)
	g.world.boss_move(b3, "pull", Vector2.RIGHT, g.world.local.pos)
	var dragged = g.world.players[gid].pos.distance_to(b3.pos)
	await play(0.4, false)
	var later = g.world.players[gid].pos.distance_to(b3.pos)
	print("pull: ", far, " -> ", dragged, " -> ", later)
	# the guest walks on toward the boss, but must never snap back out
	check(dragged < far - 2.0 and later < dragged + 0.5, "pull drags the guest and it sticks")
	# open areas: the guest travels between checkpoints and opens a chest
	g.enter("keep")
	g.world.enemies.clear(); g.world.boss = null
	var cps = []
	for i in g.world.props.size():
		if g.world.props[i].kind == "checkpoint": cps.append(i)
	g.world.props[cps[0]].used = true
	await play(1.5, false)
	check(g.world.players[gid].pos.distance_to(g.world.props[cps[0]].pos) < 2.5, "guest warps to a checkpoint")
	var chest = g.world.props.filter(func(l): return l.kind == "rare_chest")[0]
	var gp = g.world.players[gid]
	gp.pos = chest.pos; gp.seq += 1
	await play(1.5, false)
	check(chest.used, "guest opens a chest")
	# the Hunt, together
	g.hero.killed.append("last")
	g.start_hunt({"boss": "gorm", "night": 1, "omens": ["storm"]})
	await play(1.0, false)
	check(g.world.area_id == "hunt" and g.world.players.size() == 2, "party starts a hunt")
	for l in g.world.props.duplicate():
		if l.kind != "track": continue
		for p in g.world.players.values(): p.refill(); p.down = false
		g.world.local.pos = l.pos; g.world.local.seq += 1
		await play(0.3, false)
	check(g.world.boss != null, "three tracks bring out the quarry")
	await play(1.0, false)
	g.world.local.refill()
	g.world.damage_enemy(g.world.local, g.world.boss, 1000000.0, "phys")
	await play(1.5, false)
	check(g.guests[gid].parts.get("moon", 0) > 0, "guest earns Moonsilver")
	g.to_title()
	await get_tree().create_timer(1.5).timeout

func client():
	g.new_character("strider", "Friend", 1)
	g.to_title()
	g.join_game(1, "127.0.0.1")
	var waited = 0.0
	while (g.world == null) and waited < 20.0:
		await get_tree().create_timer(0.1).timeout; waited += 0.1
	check(g.world != null, "received the area")
	var seen = {}
	var max_players = 0
	var max_shots = 0
	var was_down = false
	var recovered = false
	var t = 0.0
	var bag0 = g.hero.bag.size()
	var shot_taken = false
	var tracks_seen = 0
	var quarry_seen = false
	var fitted = false
	while g.world != null and t < 130.0:
		seen[g.world.area_id] = true
		if g.world.area_id == "town" and g.world.npcs.size() == 8 and g.world.decor.size() > 8: seen["people"] = true
		var me = g.world.local
		if not fitted and "saltshore" in g.hero.killed: pass
		if not fitted and t > 1.0:
			fitted = true
			g.hero.killed.append("saltshore")
			g.hero.set_heart(0, "hungry")
			g.hero.parts["fang"] = 50; g.hero.gold += 500
			g.hero.temper("weapon")
			g.hero.level = maxi(g.hero.level, 5)
			g.hero.recalc()
			g.hero.take_passive("strider.p1")
			g.gear_changed()
		max_players = max(max_players, g.world.players.size())
		if g.world.area_id == "keep":
			var here = g.world.point_near(me)
			if here >= 0 and g.world.props[here].kind == "waypoint":
				for i in g.world.props.size():
					if g.world.props[i].kind == "checkpoint" and g.world.props[i].used: g.warp_to(i)
			if g.world.chest_near(me) != null and g.interaction() == "chest": g.interact()
		if g.world.area_id == "hunt":
			tracks_seen = max(tracks_seen, g.world.props.filter(func(l): return l.kind == "track" and l.used).size())
			if g.world.boss != null and g.world.boss.name.begins_with("Quarry") and g.world.area.night == 1: quarry_seen = true
		max_shots = max(max_shots, g.world.shots.size())
		if me.down: was_down = true
		elif was_down: recovered = true
		if g.world.item_near(me) != null: g.interact()
		await play(0.05)
		t += 0.05
		if not shot_taken and g.world != null and g.world.area_id == "reedmire" and g.world.shots.size() > 6:
			shot_taken = true
			await shot("coop_client")
	var h = Hero.new()
	h.load_slot(1)
	check(max_players == 2, "sees both players")
	check(seen.has("saltshore") and seen.has("reedmire") and seen.has("town"), "followed the host " + str(seen.keys()))
	check(seen.has("people"), "sees the people and scenery of the hub")
	check(max_shots > 6, "sees boss projectiles")
	check(was_down and recovered, "was downed and revived")
	check(h.bag.size() > bag0, "loot saved in own file")
	check("reedmire" in h.killed and "gallows" in h.unlocked, "boss kill and waypoint saved in own file")
	check(tracks_seen == 3 and quarry_seen, "sees tracks and the quarry")
	check(h.hunt_best == 1 and h.parts.get("moon", 0) > 0, "hunt record and Moonsilver saved in own file")
	check(h.xp > 0 or h.level > 1, "experience saved in own file")
	check(h.passives.size() == 1 and h.hearts_in(0) == ["hungry"], "passive and Heart saved in own file")
	check(h.parts.get("leech", 0) == 1 and h.gear.weapon.get("temper", 0) == 1, "trophy and crafting saved in own file")
	check(g.hero == null and g.menus.current == "title", "returned to title when host left")
