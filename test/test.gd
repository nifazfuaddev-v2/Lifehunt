extends Node
const D = preload("res://scripts/data.gd")
const Hero = preload("res://scripts/hero.gd")
var g

func shot(name):
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % name)

func _ready():
	g = preload("res://scripts/main.gd").new()
	add_child(g)
	g.set_process(false)
	await shot("title")
	g.menus.open_create(0); await shot("create")
	var errors = 0
	# every class, every skill, every area, every boss move
	for cls in D.CLASSES:
		g.new_character(cls, "", 0)
		g.hero.gain_xp(200000)
		var kinds = 0
		for id in D.AREAS:
			g.enter(id)
			var w = g.world
			assert(w.rooms.size() == D.AREAS[id].rooms, "rooms " + id)
			var boss = w.boss
			var me = w.local
			me.pos = boss.pos + Vector2(3, 3)
			var moves = D.BOSSES[D.AREAS[id].boss].moves + D.BOSSES[D.AREAS[id].boss].enrage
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
	balance()
	DirAccess.remove_absolute(Hero.path(0))
	print("DONE")
	get_tree().quit()

# A simple bot with starter-to-expected gear: walks the area, fights, circles the boss.
func balance():
	for cls in D.CLASSES:
		g.new_character(cls, "", 0)
		var report = []
		for id in D.ACTS[0].areas:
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
