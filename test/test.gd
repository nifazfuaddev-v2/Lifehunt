extends Node
const D = preload("res://scripts/data.gd")
const Hero = preload("res://scripts/hero.gd")
const B = preload("res://scripts/build.gd")
const C = preload("res://scripts/craft.gd")
const BAL = preload("res://scripts/balance.gd")
var g

func shot(name):
	RenderingServer.render_loop_enabled = true  # off otherwise: nothing to look at, and much faster
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/%s.png" % name)
	RenderingServer.render_loop_enabled = false

func _ready():
	g = preload("res://scripts/main.gd").new()
	add_child(g)
	g.set_process(false)
	if "stage7" in OS.get_cmdline_user_args():
		await stage7(true)
		DirAccess.remove_absolute(Hero.path(0))
		get_tree().quit()
		return
	if "overhaul" in OS.get_cmdline_user_args():
		overhaul1()
		DirAccess.remove_absolute(Hero.path(0))
		get_tree().quit()
		return
	if "balance" in OS.get_cmdline_user_args():
		balance()
		get_tree().quit()
		return
	await shot("title")
	g.menus.open_create(0); await shot("create")
	var errors = 0
	# every class, every skill, every area, every boss move
	for cls in D.CLASSES:
		g.new_character(cls, "", 0); teach()
		g.hero.gain_xp(200000)
		var kinds = 0
		for id in D.AREAS:
			g.enter(id)
			var w = g.world
			assert(w.rooms.size() == D.AREAS[id].rooms + 3, "rooms " + id)
			var boss = w.boss
			var me = w.local
			me.pos = boss.pos + Vector2(3, 3)
			var moves = D.BOSSES[D.AREAS[id].boss].moves + D.BOSSES[D.AREAS[id].boss].enrage + [D.BOSSES[D.AREAS[id].boss].final]
			boss.state = "chase"
			for m in moves:
				w.boss_move(boss, m, (me.pos - boss.pos).normalized(), me.pos)
				for i in 90:
					me.life = g.hero.st.life; me.mana = g.hero.st.mana
					w.move_player(me, 0.033, Vector2(randf() - .5, randf() - .5))
					w.update(0.033)
					w.cast(me, i % 5, boss.pos)
					if w.boss == null: break
					boss.hp = boss.max
			g.view.queue_redraw()
			if cls == D.CLASSES.keys()[D.AREAS.keys().find(id) % 6]:
				me.pos = boss.pos + Vector2(3.5, 2.5)
				w.boss_move(boss, moves[0], (me.pos - boss.pos).normalized(), me.pos)
				for i in 14: w.update(0.033); w.cast(me, 1 + i % 4, boss.pos); boss.hp = boss.max * 0.8; me.life = g.hero.st.life
				await shot("boss_" + id)
			boss.hp = 1
			w.damage_enemy(me, boss, 100.0, "phys")
			assert(w.portal != null and id in g.hero.killed, "boss kill " + id)
		print(cls, " ok, unlocked ", g.hero.unlocked.size(), " bag ", g.hero.bag.size())
	builds()
	stage4()
	stage5()
	await screens()
	await screens4()
	await screens5()
	g.enter("saltshore")
	var w2 = g.world
	w2.local.pos = w2.enemies[0].pos + Vector2(2, 2)
	for i in 8: w2.update(0.033)
	await shot("combat")
	g.to_town(); await shot("town")
	assert(g.parked != null)
	g.return_through_portal(); assert(g.world.area_id == "saltshore")
	g.to_town()
	for i in 14: g.hero.bag.append(Hero.roll_item(12, 2.0))
	g.menus.open_inventory(); await shot("inventory")
	for i in range(g.hero.bag.size() - 1, -1, -1): g.hero.equip(i)
	g.menus.open_vendor(); await shot("vendor")
	g.menus.open_waypoint(); await shot("waypoint")
	for i in 3000: Hero.roll_item(1 + i % 20, 1.0).duplicate()
	g.hero.save()
	var h2 = Hero.new(); assert(h2.load_slot(0)); assert(h2.level == g.hero.level and h2.gear.size() == g.hero.gear.size())
	DirAccess.remove_absolute(Hero.path(0))
	print("DONE")
	get_tree().quit()

# every Heart on every skill, every Awakening gift, every tree fruit
func builds():
	for cls in D.CLASSES:
		g.new_character(cls, "", 0, 24); teach()
		var h = g.hero
		assert(h.sandbox and h.owned_hearts().size() == B.HEARTS.size(), "test hunter")
		var fight = func(seconds):
			var w = g.world
			var me = w.local
			var t = 0.0
			while t < seconds:
				if w.enemies.size() < 6:
					for i in 8: w.make_enemy("brute", me.pos + Vector2.from_angle(i) * 2.5, i == 0)
				me.life = g.hero.st.life; me.mana = g.hero.st.mana; me.down = false
				for i in 5: w.cast(me, i, w.enemies[0].pos if not w.enemies.is_empty() else me.pos + Vector2(2, 0))
				w.update(0.05); t += 0.05
		var heart_ids = B.HEARTS.keys()
		for i in heart_ids.size():
			for skill in 4:
				h.hearts = {}
				h.set_heart(skill, heart_ids[i])
				h.set_heart(skill, heart_ids[(i + 1) % heart_ids.size()])
				assert(h.hearts_in(skill).size() == 2, "two sockets")
				g.enter("saltshore")
				for k in g.world.enemies.duplicate(): g.world.enemies.erase(k)
				fight.call(2.5)
		h.set_heart(0, "demon"); h.set_heart(1, "demon")
		assert(not "demon" in h.hearts_in(0), "one skill per heart")
		for name in B.AWAKENINGS:
			if B.AWAKENINGS[name].cls != cls: continue
			h.awakening = ""; h.gifts = []
			for i in 4: h.take_gift(name, i)
			assert(h.gifts.size() == 4)
			g.enter("gallows")
			g.world.enemies.clear()
			fight.call(8.0)
		# every passive node can be taken and its stats are known
		var P = Hero.P
		h.level = 200; h.passives = []
		var base = h.st.duplicate()
		var grew = true
		while grew:
			grew = false
			for id in P.nodes():
				if h.take_passive(id): grew = true
		assert(h.passives.size() == P.nodes().size() - 6, "whole tree %d" % h.passives.size())
		for id in h.passives:
			for key in P.nodes()[id].stats:
				assert(key in ["str", "int", "dex", "res_all", "regen", "mregen", "speed", "move", "crit", "inc_dmg", "inc_elem", "life_pct", "mana_pct", "armor_pct", "block", "leech"] or key in Hero.EXTRA, "unknown stat " + key)
		assert(h.st != base)
		g.enter("saltshore")
		fight.call(5.0)
		h.level = 24; h.passives = []; h.recalc()
		print(cls, " builds ok")
	# an older character has all its points free
	var old = Hero.new()
	old.create("shade", "Old", 2)
	var d = old.to_dict()
	for k in ["passives", "hearts", "awakening", "gifts", "sandbox"]: d.erase(k)
	d.level = 11; d.killed = ["saltshore", "gallows"]; d["essence"] = {"blood": 40}; d["grown"] = {"0_0": 0}
	var up = Hero.new(); up.from_dict(d)
	assert(up.passive_points() == 10 and up.owned_hearts().size() == 2 and up.gift_limit() == 2, "old save")

# the older checks use all four class skills
func teach():
	g.hero.learned = D.CLASSES[g.hero.cls].skills.duplicate()
	g.hero.slots = g.hero.learned.duplicate()

func stage4():
	g.new_character("reaver", "Four", 0); teach()
	g.hero.gain_xp(20000); g.world.local.refill()
	# every area has its beast and lamp, on open floor, and every beast move works
	for id in D.AREAS:
		for n in 5:
			g.enter(id)
			var w = g.world
			var beasts = w.enemies.filter(func(e): return e.beast and not e.get("keeper", false))
			var lamps = w.props.filter(func(l): return l.kind in ["might", "wind", "haste", "stone"])
			assert(beasts.size() == 1 and lamps.size() == 1, "events " + id)
			for e in w.enemies:
				if w.solid(e.pos): print("WALL ", e.name, " ", e.pos, " boss=", e.boss, " beast=", e.beast, " rooms=", w.rooms, " W=", w.W)
				assert(not w.solid(e.pos), "monster in a wall " + id)
			assert(not w.solid(w.props[0].pos))
			# the boss can be walked to despite the pillars
			var seen = {}
			var todo = [Vector2i(w.spawn_point())]
			while not todo.is_empty():
				var c = todo.pop_back()
				if seen.has(c) or w.solid(Vector2(c) + Vector2(0.5, 0.5)): continue
				seen[c] = true
				for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: todo.append(c + d)
			for e in w.enemies + w.props: assert(seen.has(Vector2i(e.pos)), "unreachable " + id)
		var w = g.world
		var me = w.local
		var beast = w.enemies.filter(func(e): return e.beast and not e.get("keeper", false))[0]
		me.pos = beast.pos
		for m in beast.moves:
			beast.state = "chase"
			w.boss_move(beast, m, Vector2.RIGHT, me.pos)
			for i in 80:
				me.life = g.hero.st.life; me.down = false
				w.update(0.033)
		# lamp
		var lamp = w.props.filter(func(l): return l.kind in ["might", "wind", "haste", "stone"])[0]
		me.buffs = []
		me.pos = lamp.pos; me.life = g.hero.st.life
		w.update(0.02)
		assert(lamp.used and me.buffs.size() >= 1, "lamp")
		var parts_before = g.hero.parts.duplicate()
		beast.hp = 1
		w.damage_enemy(me, beast, 100.0, "phys")
		var got = g.hero.parts.get(C.MONSTER_PART[D.BEASTS[id].type], 0) - parts_before.get(C.MONSTER_PART[D.BEASTS[id].type], 0)
		if got < 6: print("BEAST ", id, " got ", got, " hp ", beast.hp, " listed ", beast in w.enemies, " down ", me.down, " local ", me == g.world.local, " ", g.hero.parts)
		assert(got >= 6, "beast parts")
	# stagger
	g.enter("saltshore")
	var w = g.world
	var me = w.local
	var boss = w.boss
	boss.state = "chase"
	var hits = 0
	while boss.broken <= 0.0 and hits < 500:
		w.damage_enemy(me, boss, 1.0, "phys"); boss.hp = boss.max; hits += 1
	assert(boss.broken > 0.0 and boss.tough > 1.0, "stagger")
	var at = boss.pos
	me.pos = boss.pos + Vector2(4, 0)
	for i in 20: w.update(0.05)
	assert(boss.pos == at, "broken boss stands still")
	for i in 80: me.life = g.hero.st.life; w.update(0.05)
	assert(boss.broken <= 0.0, "recovers")
	# perfect dodge
	w.enemies = [boss]; w.zones.clear(); w.shots.clear()
	me.buffs = []; me.proc = {}
	me.life = 50.0
	me.dodge_t = 0.25
	w.hurt(me, 30.0, "phys")
	assert(me.life == 50.0 and me.buffs.any(func(b): return b.name == "Hunter's Focus"), "perfect dodge")
	me.buffs = []; me.proc = {}; me.dodge_t = 0.03
	w.hurt(me, 30.0, "phys")
	assert(me.life == 50.0 and me.buffs.is_empty(), "late dodge is not perfect")
	me.dodge_t = 0.0
	# trophies and crafting
	boss.hp = 1
	w.damage_enemy(me, boss, 100.0, "phys")
	var h = g.hero
	assert(h.parts.get("gorm", 0) == 1, "trophy")
	g.to_town()
	var town_me = g.world.local
	town_me.pos = Vector2(11.5, 22.5)
	assert(g.interaction() == "smith")
	for k in C.PARTS: h.parts[k] = 200
	h.gold = 100000; h.bag = []
	for boss_id in C.RELICS:
		for k in C.PARTS: h.parts[k] = 200
		h.parts[boss_id] = 1
		assert(h.make_relic(boss_id), "relic " + boss_id)
		assert(not h.make_relic(boss_id), "trophy is used up")
	for i in range(h.bag.size() - 1, -1, -1): h.equip(i)
	var before = h.st.duplicate()
	for i in BAL.TEMPER_MAX: assert(h.temper("weapon"), "temper")
	assert(not h.temper("weapon") and h.st.max > before.max, "temper cap and damage")
	for k in C.PARTS: h.parts[k] = 200  # the relics above used a lot
	for part in C.IMBUE:
		for key in C.IMBUE[part]:
			assert(h.imbue("body", part, key), "imbue " + key)
			assert(Hero.describe(h.gear.body).any(func(l): return "(imbued)" in l))
	g.gear_changed(); h.save()
	var again = Hero.new(); assert(again.load_slot(0))
	assert(again.gear.weapon.temper == BAL.TEMPER_MAX and again.st.max == h.st.max and again.parts == h.parts, "crafting saved")
	# a Stage 3 character gets the trophies already earned
	var d = h.to_dict(); d.erase("parts"); d.killed = ["saltshore", "keep"]
	var up = Hero.new(); up.from_dict(d)
	assert(up.parts.gorm == 1 and up.parts.maelor == 1, "old trophies")
	assert("redroad" in up.unlocked, "Act 2 opens for old saves")
	print("stage 4 ok")

func stage5():
	assert(D.BOSSES.size() == 40 and D.AREAS.size() == 40 and D.BEASTS.size() == 40)
	for act in D.ACTS:
		assert(act.areas.size() == 8)
	for id in D.AREAS:
		var a = D.AREAS[id]
		assert(C.TROPHIES.has(a.boss) and C.RELICS.has(a.boss), "trophy " + a.boss)
		for k in C.RELICS[a.boss].stats: assert(Hero.stat_text(k, 5) != "", "no text for " + k)
		for t in a.monsters: assert(C.MONSTER_PART.has(t), "monster " + t)
		# every area is reachable from the first
	var open = ["saltshore"]
	for id in open:
		for n in D.AREAS[id].next:
			if not n in open: open.append(n)
	assert(open.size() == D.AREAS.size(), "all areas connect")
	# each kind of monster does its thing
	g.new_character("warden", "Five", 0, 24); teach()
	for type in D.MONSTERS:
		g.enter("sinkhole")
		var w = g.world
		var me = w.local
		w.enemies.clear(); w.props = []
		for i in 3:
			var e = w.make_enemy(type, me.pos + Vector2.from_angle(i * 2.0) * 2.8)
			e.state = "chase"
		var hurt = false
		for i in 300:
			me.life = g.hero.st.life
			w.update(0.033)
			if me.life < g.hero.st.life: hurt = true
			if type == "mender" and i % 30 == 0:
				for e in w.enemies: e.hp = e.max * 0.5
		assert(hurt or type in ["bloat", "rotcap", "ashling"], type + " never hits")
		if type == "drummer": assert(w.enemies.size() > 3 and w.enemies.size() <= 12, "drummer summons " + str(w.enemies.size()))
	# doom: the green circle is safe, everywhere else burns; old bosses are all accounted for
	assert(D.ACTS.size() == 5 and B.HEARTS.size() == 24)
	for heart in B.HEARTS: assert(D.BOSSES.has(B.HEARTS[heart].boss), "heart boss " + heart)
	g.enter("summit")
	var w = g.world
	var me = w.local
	var boss = w.boss
	w.enemies = [boss]
	boss.state = "idle"
	me.pos = boss.pos + Vector2(3, 3)
	for safe in [true, false]:
		w.zones.clear()
		w.boss_move(boss, "doom", Vector2.RIGHT, me.pos)
		var z = w.zones.back()
		var home = me.pos
		if safe: me.pos = z.safe[0]
		else: z.safe = [me.pos + Vector2(6, 0)]
		me.life = g.hero.st.life; me.dodge_t = 0.0; me.immune = {}
		g.hero.st.evade = 0; g.hero.st.block = 0
		for i in 80:
			w._update_zones(0.033)
		assert((me.life == g.hero.st.life) == safe, "doom safe=" + str(safe))
		me.pos = home
	assert(w.xp_share(30, 20) < 0.5, "xp above")
	assert(w.xp_share(10, 20) == 2.0 and w.xp_share(20, 20) == 1.0, "xp share")
	g.menus.open_waypoint(4)
	g.record_kill("haveli")
	assert("sinkhole" in g.hero.unlocked)
	g.menus.close()
	print("stage 5 ok")

func screens5():
	g.new_character("shade", "Rani", 0, 24); teach()
	g.menus.open_waypoint(); await shot("way5")
	g.menus.open_hearts(); await shot("hearts5")
	g.menus.open_smith("relic"); await shot("smith5")
	g.menus.close()
	# one picture of every act's monsters, and of every new boss
	for scene in [["cloudfoot", 21], ["ashgate", 27]]:
		g.enter(scene[0])
		var w = g.world
		var me = w.local
		var types = D.MONSTERS.keys().slice(scene[1], scene[1] + 6)
		w.enemies = w.enemies.filter(func(e): return e.boss)
		for i in types.size(): w.make_enemy(types[i], me.pos + Vector2.from_angle(i * TAU / 6.0) * 3.0)
		await shot("mobs_" + scene[0])
	for id in D.AREAS.keys().slice(24):
		g.enter(id)
		var w = g.world
		var me = w.local
		me.pos = w.boss.pos + Vector2(3.0, 3.0)
		w.enemies = [w.boss]
		await shot("art_" + id)

func screens4():
	g.new_character("reaver", "Bhim", 0, 24); teach()
	g.menus.open_smith("relic"); await shot("smith_relic")
	g.menus.open_smith("temper"); await shot("smith_temper")
	g.menus.open_smith("imbue"); await shot("smith_imbue")
	g.menus.close()
	g.world.local.pos = Vector2(8, 12)
	await shot("village")
	g.enter("saltshore")
	var w = g.world
	var me = w.local
	var beast = w.enemies.filter(func(e): return e.beast and not e.get("keeper", false))[0]
	me.pos = beast.pos + Vector2(2.5, 2.0)
	w.props.filter(func(l): return l.kind in ["might", "wind", "haste", "stone"])[0].pos = me.pos + Vector2(2.5, -2.0)
	beast.state = "chase"
	w._stagger(beast, 0.99); w._stagger(beast, 0.5)
	for i in 4: w.update(0.03)
	await shot("beast")

func screens():
	g.new_character("arcanist", "Mira", 0, 24); teach()
	for key in ["p1", "p2", "p3", "a1", "a2", "a3", "an", "p3", "c1", "c2", "cn1", "b1", "b2"]:
		g.hero.take_passive("arcanist." + key)
	g.hero.set_heart(0, "night"); g.hero.set_heart(0, "demon"); g.hero.set_heart(2, "headless")
	g.hero.take_gift("Pyromancer", 0); g.hero.take_gift("Pyromancer", 2)
	g.gear_changed()
	g.menus.open_hearts(); await shot("hearts")
	g.menus.open_tree(); await shot("tree")
	g.menus.open_awaken(); await shot("awaken")
	g.menus.open_create(1); await shot("create")
	g.menus.close()
	g.enter("reedmire")
	var w = g.world
	var me = w.local
	me.pos = w.enemies[0].pos + Vector2(3, 3)
	for i in 6: w.make_enemy("wretch", me.pos + Vector2.from_angle(i) * 2.5).state = "chase"
	for i in 22:
		me.life = g.hero.st.life
		w.cast(me, 1, me.pos + Vector2(-2, -2)); w.cast(me, 3, me.pos + Vector2(-2, -2))
		w.update(0.03)
	await shot("powers")

# A simple bot with starter-to-expected gear: walks the area, fights, circles the boss.
func balance():
	for cls in D.CLASSES:
		g.new_character(cls, "", 0); teach()
		var report = []
		for id in (D.AREAS.keys().slice(24) if "late" in OS.get_cmdline_user_args() else D.AREAS.keys()):
			var want = D.AREAS[id].level
			while g.hero.level < want: g.hero.gain_xp(g.hero.xp_needed() - g.hero.xp)
			g.enter(id)
			var w = g.world
			var me = w.local
			var deaths = 0
			var t = 0.0
			var boss = w.boss
			var trash = w.enemies.size() - 1
			# clear rooms, then boss
			var list = w.enemies.filter(func(e): return not e.boss)
			list.append(boss)
			for target in list:
				if target.hp <= 0 or w.portal != null: continue
				me.pos = target.pos
				for off in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
					if not w.solid(target.pos + off): me.pos = target.pos + off; break
				target.state = "chase"
				var local = 0.0
				while target.hp > 0 and local < 120.0:
					local += 0.05; t += 0.05
					var to = target.pos - me.pos
					var mv = Vector2.ZERO
					var best = D.WEAPONS[g.hero.gear.weapon.type].basic
					if to.length() > (6.0 if best == "proj" else 1.6): mv = to
					elif target.boss: mv = to.orthogonal()
					w.move_player(me, 0.05, mv)
					w.update(0.05)
					for s in [4, 3, 2, 1, 0]: w.cast(me, s, target.pos)
					if me.life < g.hero.st.life * 0.5: w.use_flask(me, 0)
					if me.mana < g.hero.st.mana * 0.3: w.use_flask(me, 1)
					if me.down:
						deaths += 1; me.down = false; me.life = g.hero.st.life
				if target.boss:
					report.append("%s: trash %d in %ds, boss %ds, deaths %d" % [id, trash, t - local, local, deaths])
			for d in w.drops:
				if d.has("item") and d.item.slot != "charm":
					var s = g.hero.slot_for(d.item)
					if d.item.slot == "weapon" and d.item.type != g.hero.gear.weapon.type: continue
					if not g.hero.gear.has(s) or d.item.rarity > g.hero.gear[s].rarity or d.item.ilvl > g.hero.gear[s].ilvl + 2:
						g.hero.gear[s] = d.item
			g.hero.recalc()
		print(cls, "  ", " | ".join(report))

# ---------- Stage 7 ----------
func stage7(shots = false):
	g.new_character("warden", "", 0); teach()
	assert(not g.hero.hunt_open(), "hunt starts closed")
	for id in D.AREAS:
		if id != "last": g.hero.killed.append(id)
	g.record_kill("last")
	assert(g.hero.hunt_open() and g.menus.current == "ending", "ending opens the hunt")
	if shots: await shot("s7_ending")
	g.new_character("arcanist", "Test", 0, 50); teach()
	var H = load("res://scripts/hunt.gd")
	g.enter("town")
	g.world.local.pos = Vector2(21, 20.5)
	assert(g.interaction() == "drum", "drum")
	g.menus.open_hunt()
	assert(g.offers.size() == 3 and g.night == 1)
	if shots: await shot("s7_drum")
	# every quarry, every attack it can use
	for boss in D.BOSSES:
		var c = {"boss": boss, "night": 20, "omens": H.OMENS.keys()}
		g.start_hunt(c)
		var w = g.world
		var me = w.local
		assert(w.boss == null and w.props.filter(func(l): return l.kind == "track").size() == 3, "tracks " + boss)
		for l in w.props.duplicate():
			if l.kind != "track": continue
			me.pos = l.pos
			me.life = g.hero.st.life
			w.update(0.033)
		assert(w.boss != null and w.tracks_found() == 3, "quarry " + boss)
		var e = w.boss
		me.pos = e.pos + Vector2(3, 3)
		e.state = "chase"
		var b = D.BOSSES[boss]
		for m in b.moves + e.extra + b.enrage + [b.final]:
			w.boss_move(e, m, (me.pos - e.pos).normalized(), me.pos)
			for i in 40:
				me.life = g.hero.st.life; me.mana = g.hero.st.mana; me.down = false
				w.update(0.033)
				w.cast(me, i % 5, e.pos)
				if w.boss == null: break
				e.hp = e.max
		if shots and boss == "maelor":
			me.pos = e.pos + Vector2(4, 3)
			w.update(0.033)
			g.hud.seen_world = w; g.hud.fade = 0.0; g.hud.log_lines = []
			await shot("s7_quarry")
		var before = g.hero.parts.get("moon", 0)
		var kills = g.hero.hunt_kills
		e.hp = 1
		w.damage_enemy(me, e, 100.0, "phys")
		assert(w.portal != null and g.hero.parts.moon > before and g.hero.hunt_kills == kills + 1 and g.hero.hunt_best == 20, "reward " + boss)
		assert(w.drops.any(func(d): return d.has("item")), "loot")
	g.start_hunt({"boss": "mani", "night": 3, "omens": ["storm"]})
	if shots:
		g.world.local.pos = g.world.props[0].pos + Vector2(2.5, 0.5)
		for i in 60: g.world.update(0.033)
		g.hud.seen_world = g.world; g.hud.card = {}; g.hud.fade = 0.0; g.hud.log_lines = []
		await shot("s7_track")
	# tempering past +5 needs Moonsilver; saves keep the Hunt records
	g.hero.parts["moon"] = 0
	for k in C.PARTS: g.hero.parts[k] = 500
	g.hero.gold = 100000
	for i in 5: assert(g.hero.temper("weapon"), "temper")
	assert(not g.hero.temper("weapon"), "needs moonsilver")
	g.hero.parts["moon"] = 100
	for i in 5: assert(g.hero.temper("weapon"), "moon temper")
	assert(not g.hero.temper("weapon") and g.hero.gear.weapon.temper == 10)
	g.hero.save()
	var again = Hero.new()
	assert(again.load_slot(0) and again.hunt_best == 20 and again.hunt_kills == 40, "save")
	assert(g._read_hero(g.hero.to_dict()) != null, "co-op accepts +10")
	# music follows the place
	g.enter("town"); assert(g.music.pick(g.world) == "village")
	g.enter("steps"); assert(g.music.pick(g.world) == "act3")
	g.enter("throne"); assert(g.music.pick(g.world) == "act3b")
	g.world.boss.state = "chase"; assert(g.music.pick(g.world) == "boss3")
	for t in g.music.TRACKS: assert(load("res://music/%s.ogg" % t) != null, "track " + t)
	g.music.follow(g.world)
	g.menus.open_pause()
	if shots: await shot("s7_pause")
	g.menus.close()
	print("stage 7 ok")

func overhaul1():
	g.new_character("warden", "", 0); teach()
	g.enter("town")
	var w = g.world
	var me = w.local
	# villagers are solid
	me.pos = Vector2(8, 19.5)
	for i in 80: w.move_player(me, 0.033, Vector2(1, 0))
	assert(me.pos.x < 10.0, "npc blocks")
	# sprint is faster, runs dry, and refills
	me.pos = Vector2(12, 18); me.stamina = 1.0
	w.move_player(me, 0.2, Vector2(1, 0))
	var walk = me.pos.x - 12.0
	me.pos = Vector2(12, 18)
	w.move_player(me, 0.2, Vector2(1, 0), true)
	assert(me.pos.x - 12.0 > walk * 1.4, "sprint")
	for i in 200: w.move_player(me, 0.033, Vector2(0.001, 1) if i < 100 else Vector2(-0.001, -1), true)
	assert(me.winded or me.stamina < 0.3, "runs dry")
	for i in 200: w.move_player(me, 0.033, Vector2.ZERO)
	assert(me.stamina == 1.0 and not me.winded, "refills")
	# bosses are solid, and touching one does not hurt
	g.enter("saltshore")
	w = g.world; me = w.local
	var b = w.boss
	w.enemies = [b]; w.props = []
	me.pos = b.pos + Vector2(-3, 0)
	for i in 90: w.move_player(me, 0.033, Vector2(1, 0))
	assert(me.pos.distance_to(b.pos) >= w.body_gap(b) - 0.05, "boss blocks")
	b.state = "chase"; b.cd = 99.0; b.t = 0.0
	var life = me.life
	w.update(0.033)
	assert(me.life >= life and w.zones.size() == 1, "swing is telegraphed")
	for i in 30: w.update(0.033)
	assert(me.life < life, "and lands if you stay")
	print("overhaul 1 ok")
