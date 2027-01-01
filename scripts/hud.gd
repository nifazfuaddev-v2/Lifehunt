extends Control
# In-game overlay: life and mana orbs, skill bar, boss bar, minimap, messages.

const D = preload("res://scripts/data.gd")
const B = preload("res://scripts/build.gd")
const BAL = preload("res://scripts/balance.gd")
const H = preload("res://scripts/hunt.gd")
const U = preload("res://scripts/ui.gd")
const MapView = preload("res://scripts/mapview.gd")
var minimap

const KEYS = ["LMB", "RMB", "Q", "E", "R"]
const BUTTONS = [["m_bag", "Bag", "I"], ["m_hearts", "Hearts", "H"], ["m_tree", "Passive Tree", "P"], ["m_awaken", "Awakening", "U"], ["m_skills", "Skills", "K"], ["m_map", "Map", "M"], ["m_quest", "Quests", "J"], ["m_portal", "Town portal", "T"], ["m_menu", "Menu", "Esc"]]

var game
var font
var log_lines = []
var card = {}  # large title across the screen
var fade = 0.0
var seen_world = null
var show_fps = false
var woken = 0  # id of the boss already announced
var buttons = []  # the clickable menu icons
var slots = []  # hover areas over the skill bar

func _ready():
	font = U.font("bold")
	theme = U.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in BUTTONS.size():
		var t = U.Tile.new()
		t.tex = U.icon(BUTTONS[i][0])
		t.set_card({"title": "%s  (%s)" % [BUTTONS[i][1], BUTTONS[i][2]]})
		t.tint = U.GOLD
		t.pressed.connect(_press.bind(i))
		add_child(t)
		buttons.append(t)
	for i in 5:
		var t = U.Tile.new()
		t.flat_only = true
		add_child(t)
		slots.append(t)

func _press(i):
	if game.world == null or game.menus.visible: return
	match i:
		0: game.menus.open_inventory()
		1: game.menus.open_hearts()
		2: game.menus.open_tree()
		3: game.menus.open_awaken()
		4: game.menus.open_skills()
		5: game.menus.open_map()
		6: game.menus.open_quests()
		7: game.to_town()
		8: game.menus.open_pause()

func _bar_x(): return size.x / 2 - 5 * 66 / 2.0 - 3

# keep the clickable things where the bar is drawn
func _layout():
	var w = game.world
	var on = w != null and game.hero != null and w.local != null and not game.menus.visible
	var x0 = _bar_x()
	for i in buttons.size():
		var t = buttons[i]
		t.visible = on
		t.size = Vector2(36, 36)
		# beside the skill bar, two rows
		t.position = Vector2(x0 + 5 * 66 + 14 + (i % 5) * 40, size.y - 88 + (i / 5) * 40)
		if i == 2 and on:  # unspent passive points
			var free = game.hero.passive_points()
			t.badge = str(free) if free > 0 else ""
			t.queue_redraw()
	for i in 5:
		var t = slots[i]
		t.visible = on
		t.size = Vector2(60, 60)
		t.position = Vector2(x0 + i * 66, size.y - 80)
		if not on: continue
		var h = game.hero
		var data = {"title": "Attack", "lines": [[null, "Your weapon's basic attack"]]}
		if i > 0 and not h.skill_unlocked(i - 1):
			data = {"title": "Empty slot", "lines": [[null, "Press K to choose a skill"]]}
		elif i > 0:
			var sk = D.SKILLS[h.skill_in(i - 1)]
			data = {"title": sk.name, "color": D.ELEMENT_COLORS[sk.el], "lines": [[null, sk.desc], [U.icon("a_mana"), "%d mana" % sk.cost]]}
			for id in h.hearts_in(i - 1): data.lines.append([U.icon("m_hearts"), B.HEARTS[id].name, B.HEARTS[id].color])
		t.data = data
		t.tooltip_text = data.title

func add_message(text, color):
	log_lines.append({"text": text, "color": color, "t": 4.0})
	if log_lines.size() > 4: log_lines.pop_front()

func banner(title, sub, color):
	card = {"title": title, "sub": sub, "color": color, "t": 2.8}

# a fade when the party arrives somewhere, and a name card when a boss wakes
func _watch(dt):
	fade = max(0.0, fade - dt * 1.8)
	if not card.is_empty():
		card.t -= dt
		if card.t <= 0.0: card = {}
	var w = game.world
	if w != seen_world:
		seen_world = w
		woken = 0
		card = {}
		if w != null: fade = 1.0
	if w != null and w.boss != null and w.boss.state != "idle" and woken != w.boss.id:
		woken = w.boss.id
		var parts = w.boss.name.trim_prefix("Quarry: ").split(", ")
		banner(parts[0], parts[1].capitalize() if parts.size() > 1 else "", Color(1.0, 0.6, 0.4))

func _process(dt):
	_watch(dt)
	if minimap:
		minimap.visible = game.world == minimap.world and not game.menus.visible
	for l in log_lines: l.t -= dt
	log_lines = log_lines.filter(func(l): return l.t > 0)
	_layout()
	queue_redraw()

func _text(p, text, color = Color.WHITE, fs = 15, center = true, kind = "bold"):
	font = U.font(kind)
	var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at = p - Vector2(w / 2 if center else 0.0, 0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

func _orb(c, r, k, color, label):
	draw_circle(c, r + 4, Color(0.3, 0.26, 0.18))
	draw_circle(c, r, Color(0.08, 0.06, 0.07))
	k = clamp(k, 0.0, 1.0)
	if k > 0.01:
		var pts = PackedVector2Array()
		var a = asin(1.0 - 2.0 * k)  # fill level as an angle
		for i in 33:
			var t = lerp(a, PI - a, i / 32.0)
			pts.append(c + Vector2(cos(t), sin(t)) * r)
		if k > 0.99: draw_circle(c, r, color)
		else: draw_colored_polygon(pts, color)
	_text(c + Vector2(0, 5), label, Color.WHITE, 14)

func _badge(at, tex, color, text):
	draw_circle(at, 15, Color(0.05, 0.04, 0.04, 0.9))
	draw_arc(at, 15, 0, TAU, 28, color.darkened(0.3), 1.5, true)
	draw_texture_rect(tex, Rect2(at - Vector2(10, 10), Vector2(20, 20)), false, color)
	if text != "": _text(at + Vector2(0, 5), text, Color.WHITE, 13)

func _draw():
	if show_fps: _text(Vector2(size.x / 2, 66), "%d fps" % Engine.get_frames_per_second(), Color(0.8, 1.0, 0.8), 14)
	var w = game.world
	if w == null or game.hero == null or w.local == null: return
	var h = game.hero
	var me = w.local
	var sz = size
	_orb(Vector2(78, sz.y - 82), 58, me.life / h.st.life, Color(0.72, 0.08, 0.1), "%d / %d" % [ceil(me.life), h.st.life])
	_orb(Vector2(sz.x - 78, sz.y - 82), 58, me.mana / h.st.mana, Color(0.1, 0.25, 0.75), "%d / %d" % [floor(me.mana), h.st.mana])
	# skill bar
	var x0 = _bar_x()
	draw_style_box(U.box(Color(0.04, 0.032, 0.032, 0.82), U.GOLD_DIM, 1, 8), Rect2(x0 - 96, sz.y - 92, 5 * 66 + 96 + 214, 86))
	for i in 5:
		var r = Rect2(x0 + i * 66, sz.y - 80, 60, 60)
		var tex = U.icon("w_" + h.gear.weapon.type)
		var color = U.INK
		var locked = false
		var poor = false
		if i > 0 and not h.skill_unlocked(i - 1):
			locked = true
		elif i > 0:
			var sk = D.SKILLS[h.skill_in(i - 1)]
			tex = U.icon("s_" + h.skill_in(i - 1))
			color = D.ELEMENT_COLORS[sk.el]
			poor = me.mana < sk.cost and not "ravenous" in h.hearts_in(i - 1)
		var hover = slots[i].visible and slots[i].is_hovered()
		draw_style_box(U.box(Color(0.1, 0.085, 0.085) if not locked else Color(0.06, 0.055, 0.055), U.GOLD if hover else (color.darkened(0.35) if not locked else Color(0.22, 0.2, 0.18)), 2, 6), r)
		if locked:
			draw_texture_rect(U.icon("m_skills"), Rect2(r.get_center() - Vector2(13, 18), Vector2(26, 26)), false, Color(0.35, 0.33, 0.3))
			_text(r.get_center() + Vector2(0, 22), "Empty", U.FAINT, 13)
		else:
			draw_texture_rect(tex, Rect2(r.position + Vector2(10, 9), Vector2(40, 40)), false, color.darkened(0.6) if poor else color)
			if poor: draw_rect(Rect2(r.position + Vector2(3, 53), Vector2(54, 4)), Color(0.15, 0.3, 0.9))
			if me.cds[i] > 0.15:
				draw_rect(r.grow(-2), Color(0, 0, 0, 0.75))
				_text(r.get_center() + Vector2(0, 7), "%.1f" % me.cds[i], Color.WHITE, 20)
		if i > 0:
			var fitted = h.hearts_in(i - 1)
			for j in fitted.size():
				draw_circle(r.position + Vector2(9 + j * 13, 1), 5.5, B.HEARTS[fitted[j]].color)
		_text(Vector2(r.get_center().x, r.end.y + 12), KEYS[i], U.FAINT, 12)
	# stamina for sprinting (Shift)
	var bar = Rect2(x0, sz.y - 88, 324, 4)
	draw_rect(bar, Color(0, 0, 0, 0.8))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * me.stamina, 4)), Color(0.65, 0.3, 0.25) if me.winded else Color(0.6, 0.75, 0.3))
	# flasks
	for i in 2:
		var p = Vector2(x0 - 86 + i * 40, sz.y - 80)
		var col = Color(0.75, 0.12, 0.12) if i == 0 else Color(0.15, 0.35, 0.9)
		var r = Rect2(p, Vector2(34, 60))
		draw_style_box(U.box(Color(0.08, 0.07, 0.07), U.GOLD_DIM, 1, 6), r)
		var k = clamp(me.flasks[i] / 3.0, 0.0, 1.0)
		if k > 0: draw_rect(Rect2(p + Vector2(2, 2 + 56 * (1 - k)), Vector2(30, 56 * k)), col.darkened(0.35))
		draw_texture_rect(U.icon("m_potion"), Rect2(p + Vector2(4, 8), Vector2(26, 26)), false, Color(1, 1, 1, 0.95 if me.flasks[i] >= 1 else 0.3))
		_text(p + Vector2(17, 52), str(int(me.flasks[i])), Color.WHITE, 15)
		_text(p + Vector2(17, 72), str(i + 1), U.FAINT, 12)
	# charms and buffs, as small round icons above the bar
	var cx = x0 - 70
	for slot in ["charm1", "charm2", "charm3"]:
		if not h.gear.has(slot): continue
		var cd = me.charm_cd.get(slot, 0.0)
		_badge(Vector2(cx, sz.y - 112), U.icon("c_" + h.gear[slot].type), Color(0.55, 1.0, 0.75) if cd <= 0 else Color(0.4, 0.4, 0.4), "" if cd <= 0 else "%d" % ceil(cd))
		cx += 36
	cx += 8
	for buff in me.buffs:
		_badge(Vector2(cx, sz.y - 112), U.icon("a_buff"), buff.color, "%d" % ceil(buff.t))
		cx += 36
	# experience
	draw_rect(Rect2(0, sz.y - 5, sz.x, 5), Color(0, 0, 0, 0.8))
	draw_rect(Rect2(0, sz.y - 5, sz.x * h.xp / float(h.xp_needed()), 5), Color(0.85, 0.7, 0.3))
	var cls = D.CLASSES[h.cls]
	draw_circle(Vector2(36, 36), 26, Color(0.05, 0.04, 0.04, 0.92))
	draw_arc(Vector2(36, 36), 26, 0, TAU, 40, U.GOLD_DIM, 2.0, true)
	draw_texture_rect(U.icon("cl_" + h.cls), Rect2(20, 20, 32, 32), false, cls.color.lightened(0.35))
	draw_circle(Vector2(56, 56), 11, Color(0.05, 0.04, 0.04))
	draw_arc(Vector2(56, 56), 11, 0, TAU, 24, U.GOLD, 1.5, true)
	_text(Vector2(56, 61), str(h.level), Color.WHITE, 13)
	_text(Vector2(72, 32), h.char_name, U.INK, 17, false)
	draw_texture_rect(U.icon("m_coins"), Rect2(72, 40, 18, 18), false, U.GOLD)
	_text(Vector2(94, 55), str(h.gold), U.GOLD, 15, false)
	_text(Vector2(sz.x / 2, 28), w.area.name, U.GOLD, 19, true, "title")
	if not w.is_town:
		_minimap(w, sz)
		_tracker(w, sz)
	# the big bar shows the boss, or a Marked Beast you are fighting
	var foe = w.boss if w.boss != null and w.boss.state != "idle" else null
	if foe == null:
		for e in w.enemies:
			if e.beast and e.state != "idle" and e.pos.distance_to(me.pos) < 12.0: foe = e
	if foe != null:
		var bw = min(560.0, sz.x * 0.5)
		var p = Vector2(sz.x / 2 - bw / 2, 58)
		_text(Vector2(sz.x / 2, 52), foe.name, Color(1, 0.75, 0.4), 19)
		draw_rect(Rect2(p, Vector2(bw, 14)), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(p, Vector2(bw * clamp(foe.hp / foe.max, 0.0, 1.0), 14)), Color(0.8, 0.12, 0.1))
		draw_rect(Rect2(p, Vector2(bw, 14)), Color(0.7, 0.6, 0.35), false, 2.0)
		if foe.boss: draw_line(p + Vector2(bw / 2, 0), p + Vector2(bw / 2, 14), Color(1, 1, 1, 0.5), 1.0)
		var broken = foe.broken > 0.0
		var k = clamp(foe.broken / BAL.STAGGER_TIME if broken else foe.stag, 0.0, 1.0)
		draw_rect(Rect2(p + Vector2(0, 17), Vector2(bw, 6)), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(p + Vector2(0, 17), Vector2(bw * k, 6)), Color(1.0, 0.95, 0.5) if broken else Color(0.95, 0.65, 0.15))
		_text(p + Vector2(bw + 8, 25), "BROKEN" if broken else "stagger", Color(1.0, 0.85, 0.4), 12, false)
	# party
	var py = 80.0
	for p in w.players.values():
		if p == me: continue
		var c = D.CLASSES[p.hero.cls].color.lightened(0.35)
		_text(Vector2(14, py + 12), "%s  (%d)%s" % [p.hero.char_name, p.hero.level, "  DOWN" if p.down else ""], Color(1, 0.4, 0.35) if p.down else c, 14, false)
		draw_rect(Rect2(14, py + 17, 150, 7), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(14, py + 17, 150 * clamp(p.life / p.hero.st.life, 0.0, 1.0), 7), Color(0.8, 0.15, 0.12))
		py += 34.0
	if not w.contract.is_empty(): _hunt_line(w, me, sz)
	var y = 150.0
	for l in log_lines:
		_text(Vector2(sz.x / 2, y), l.text, Color(l.color, min(1.0, l.t)), 18)
		y += 24
	var prompt = game.prompt()
	if prompt != "":
		_text(Vector2(sz.x / 2, sz.y - 140), prompt, Color(1, 0.95, 0.7), 17)
	if not card.is_empty() and not game.menus.visible:
		var a = clamp(min(card.t, (2.8 - card.t) * 2.0), 0.0, 1.0)
		var cy2 = sz.y * 0.74
		draw_rect(Rect2(0, cy2 - 42, sz.x, 78), Color(0, 0, 0, 0.55 * a))
		_text(Vector2(sz.x / 2, cy2), card.title, Color(card.color, a), 36, true, "title")
		_text(Vector2(sz.x / 2, cy2 + 26), card.sub, Color(0.9, 0.87, 0.8, a), 17)
	if fade > 0.0: draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, fade))

# the night, its omens, the clock, and which way the scent leads
func _hunt_line(w, me, sz):
	var c = w.contract
	var names = c.omens.map(func(o): return H.OMENS[o].name)
	var left = BAL.MOONSET - w.hunt_time
	var found = w.props.filter(func(l): return l.kind == "track" and l.used).size()
	var clock = "moonset in %d:%02d" % [int(left) / 60, int(left) % 60] if left > 0 else "the moon has set"
	var goal = "Tracks %d/%d" % [found, H.TRACKS] if found < H.TRACKS else ("Take the quarry" if w.portal == null else "Quarry taken")
	_text(Vector2(sz.x / 2, 112), "Night %d   %s   %s   %s" % [c.night, ", ".join(names), goal, clock], Color(0.75, 0.9, 1.0), 14)
	var target = null
	if found < H.TRACKS:
		for l in w.props:
			if l.kind == "track" and not l.used and (target == null or me.pos.distance_to(l.pos) < me.pos.distance_to(target)): target = l.pos
	elif w.boss != null: target = w.boss.pos
	if target == null or me.pos.distance_to(target) < 7.0: return
	var d = target - me.pos
	var dir = Vector2(d.x - d.y, (d.x + d.y) * 0.5).normalized()  # as seen on screen
	var at = sz / 2.0 + dir * 120.0
	draw_colored_polygon(PackedVector2Array([at + dir * 16, at + dir.orthogonal() * 8, at - dir.orthogonal() * 8]), Color(0.75, 0.9, 1.0, 0.8))

# the corner map: a child control, so it can clip itself to a square
# the quests that matter where you stand
func _tracker(w, sz):
	var lines = []
	var hub = game.Hubs.act(w.area_id)
	for q in game.Q.all():
		if q.area != w.area_id and q.act != hub: continue
		var st = game.Q.state(game.hero, q)
		if w.is_town:
			if st == "ready": lines.append(["?  " + q.title, Color(0.55, 1.0, 0.55)])
		elif st == "ready": lines.append([q.title + "  -  done", Color(0.55, 1.0, 0.55)])
		elif st == "on": lines.append([q.title + ("" if q.need == 1 else "  %d/%d" % [game.Q.count(game.hero, q), q.need]), Color(1.0, 0.9, 0.65)])
	var y = 10.0 + (minimap.size.y if minimap else 150.0) + 22.0
	for i in mini(lines.size(), 4):
		_text(Vector2(sz.x - 112, y + i * 20), lines[i][0], lines[i][1], 14)

func _minimap(w, sz):
	if minimap == null or minimap.world != w:
		if minimap: minimap.queue_free()
		minimap = MapView.new()
		minimap.setup(w, 1.25)
		minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(minimap)
	minimap.position = Vector2(sz.x - minimap.size.x - 10, 10)
