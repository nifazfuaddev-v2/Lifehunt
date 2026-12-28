extends Control
# In-game overlay: life and mana orbs, skill bar, boss bar, minimap, messages.

const D = preload("res://scripts/data.gd")
const B = preload("res://scripts/build.gd")
const BAL = preload("res://scripts/balance.gd")
const H = preload("res://scripts/hunt.gd")

var game
var font
var log_lines = []
var card = {}  # large title across the screen
var fade = 0.0
var seen_world = null
var show_fps = false
var woken = 0  # id of the boss already announced

func _ready():
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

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
	for l in log_lines: l.t -= dt
	log_lines = log_lines.filter(func(l): return l.t > 0)
	queue_redraw()

func _text(p, text, color = Color.WHITE, fs = 15, center = true):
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
	var keys = ["LMB", "RMB", "Q", "E", "R"]
	var x0 = sz.x / 2 - 5 * 66 / 2.0
	var ids = D.CLASSES[h.cls].skills
	for i in 5:
		var r = Rect2(x0 + i * 66, sz.y - 76, 60, 56)
		draw_rect(r, Color(0.1, 0.09, 0.1, 0.92))
		var name = "Attack"
		var color = Color(0.85, 0.85, 0.85)
		var locked = false
		if i > 0:
			var s = D.SKILLS[ids[i - 1]]
			name = s.name
			color = D.ELEMENT_COLORS[s.el]
			locked = not h.skill_unlocked(i - 1)
			if me.mana < s.cost and not locked and not "ravenous" in h.hearts_in(i - 1): color = color.darkened(0.55)
		draw_rect(r, color if not locked else Color(0.3, 0.3, 0.3), false, 2.0)
		if i > 0:
			var fitted = h.hearts_in(i - 1)
			for j in fitted.size():
				draw_circle(r.position + Vector2(10 + j * 14, 0), 5.5, B.HEARTS[fitted[j]].color)
		if locked:
			_text(r.get_center() + Vector2(0, 0), "Lv %d" % D.SKILL_UNLOCK[i - 1], Color(0.55, 0.55, 0.55), 14)
		else:
			var words = name.split(" ")
			for j in words.size():
				_text(r.get_center() + Vector2(0, -2 + j * 13 - (words.size() - 1) * 7), words[j], color, 12)
			if me.cds[i] > 0.15:
				draw_rect(Rect2(r.position, Vector2(60, 56)), Color(0, 0, 0, 0.88))
				_text(r.get_center() + Vector2(0, 5), "%.1f" % me.cds[i], Color.WHITE, 16)
		_text(Vector2(r.get_center().x, r.end.y + 14), keys[i], Color(0.75, 0.72, 0.6), 12)
	# stamina for sprinting (Shift)
	var bar = Rect2(x0, sz.y - 90, 324, 6)
	draw_rect(bar, Color(0, 0, 0, 0.8))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * me.stamina, 6)), Color(0.55, 0.3, 0.25) if me.winded else Color(0.6, 0.75, 0.3))
	_text(Vector2(x0 - 34, sz.y - 84), "Shift", Color(0.75, 0.72, 0.6), 12)
	# flasks
	for i in 2:
		var p = Vector2(160 + i * 40, sz.y - 68)
		var col = Color(0.8, 0.15, 0.15) if i == 0 else Color(0.15, 0.35, 0.9)
		draw_rect(Rect2(p, Vector2(30, 46)), Color(0.1, 0.1, 0.1))
		var k = me.flasks[i] / 3.0
		draw_rect(Rect2(p + Vector2(0, 46 * (1 - k)), Vector2(30, 46 * k)), col)
		draw_rect(Rect2(p, Vector2(30, 46)), Color(0.7, 0.65, 0.5), false, 2.0)
		_text(p + Vector2(15, 28), str(int(me.flasks[i])), Color.WHITE, 16)
		_text(p + Vector2(15, 60), str(i + 1), Color(0.75, 0.72, 0.6), 12)
	# charms and buffs
	var cy = sz.y - 186
	for s in ["charm1", "charm2", "charm3"]:
		if not h.gear.has(s): continue
		var cd = me.charm_cd.get(s, 0.0)
		_text(Vector2(160, cy), h.gear[s].name + ("" if cd <= 0 else "  %ds" % ceil(cd)), Color(0.55, 1.0, 0.75) if cd <= 0 else Color(0.5, 0.5, 0.5), 13, false)
		cy -= 18
	for b in me.buffs:
		_text(Vector2(160, cy), "%s  %.0fs" % [b.name, ceil(b.t)], b.color, 13, false)
		cy -= 18
	# experience
	draw_rect(Rect2(0, sz.y - 5, sz.x, 5), Color(0, 0, 0, 0.8))
	draw_rect(Rect2(0, sz.y - 5, sz.x * h.xp / float(h.xp_needed()), 5), Color(0.85, 0.7, 0.3))
	_text(Vector2(14, 26), "%s  -  Level %d %s" % [h.char_name, h.level, D.CLASSES[h.cls].name], Color.WHITE, 16, false)
	_text(Vector2(14, 48), "Gold %d    Essence: %d blood, %d spirit, %d bone" % [h.gold, h.essence.blood, h.essence.spirit, h.essence.bone], Color(1, 0.85, 0.4), 14, false)
	_text(Vector2(14, sz.y - 162), "I bag   H hearts   P tree   U awaken   T village", Color(0.65, 0.65, 0.65), 12, false)
	_text(Vector2(sz.x / 2, 26), w.area.name, Color(0.9, 0.85, 0.65), 18)
	if not w.is_town:
		_minimap(w, sz)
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
	var py = 74.0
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
		_text(Vector2(sz.x / 2, sz.y - 108), prompt, Color(1, 0.95, 0.7), 17)
	if not card.is_empty() and not game.menus.visible:
		var a = clamp(min(card.t, (2.8 - card.t) * 2.0), 0.0, 1.0)
		var cy2 = sz.y * 0.74
		draw_rect(Rect2(0, cy2 - 42, sz.x, 78), Color(0, 0, 0, 0.55 * a))
		_text(Vector2(sz.x / 2, cy2), card.title, Color(card.color, a), 38)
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

func _minimap(w, sz):
	var k = 2.0
	var o = Vector2(sz.x - w.W * k - 10, 10)
	draw_rect(Rect2(o, Vector2(w.W, w.H) * k), Color(0, 0, 0, 0.55))
	for r in w.rooms:
		draw_rect(Rect2(o + Vector2(r.position) * k, Vector2(r.size) * k), Color(0.55, 0.55, 0.6, 0.6))
	for i in range(w.rooms.size() - 1):
		draw_line(o + Vector2(w.rooms[i].get_center()) * k, o + Vector2(w.rooms[i + 1].get_center()) * k, Color(0.55, 0.55, 0.6, 0.6), 3)
	var br = w.rooms.back()
	for e in w.enemies:
		if e.beast: draw_circle(o + e.pos * k, 4, Color(0.95, 0.3, 0.55))
	for l in w.props:
		if not l.used: draw_circle(o + l.pos * k, 3, Color(1.0, 0.75, 0.3))
	if w.boss == null and w.portal == null and not w.contract.is_empty(): pass  # the quarry is still hidden
	else: draw_circle(o + Vector2(br.get_center()) * k, 5, Color(0.9, 0.2, 0.15) if w.portal == null else Color(0.6, 0.4, 1.0))
	for p in w.players.values():
		draw_circle(o + p.pos * k, 3.5, Color.WHITE if p == w.local else Color(0.4, 1.0, 0.5))
