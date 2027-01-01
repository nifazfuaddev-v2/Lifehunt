extends Control
# The explored part of an area, turned to match the camera.

const U = preload("res://scripts/ui.gd")
const Hubs = preload("res://scripts/hubs.gd")

var world
var k := 1.0          # screen pixels per tile
var tex: ImageTexture
var rev := -1

func setup(w, scale_):
	world = w
	k = scale_
	custom_minimum_size = Vector2.ONE * w.W * k * 1.2
	size = custom_minimum_size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS

# where a place in the world lands on this control
func spot(p: Vector2) -> Vector2:
	return size / 2.0 + ((p - Vector2(world.W, world.H) / 2.0) * k).rotated(PI / 4.0)

func refresh():
	if world.map_image == null: return
	if world.map_rev != rev:
		rev = world.map_rev
		if tex == null: tex = ImageTexture.create_from_image(world.map_image)
		else: tex.update(world.map_image)

func _process(_dt):
	refresh()
	queue_redraw()

func _seen(p: Vector2) -> bool:
	var i = int(p.y) * world.W + int(p.x)
	return i >= 0 and i < world.seen.size() and world.seen[i] == 1

func _icon(name: String, at: Vector2, s: float, c: Color):
	draw_circle(at, s * 0.62, Color(0, 0, 0, 0.75))
	draw_texture_rect(U.icon(name), Rect2(at - Vector2(s, s) / 2.0, Vector2(s, s)), false, c)

func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.016, 0.02, 0.7))
	refresh()
	if tex == null: return
	draw_set_transform(size / 2.0, PI / 4.0, Vector2(k, k))
	draw_texture(tex, -Vector2(world.W, world.H) / 2.0)
	draw_set_transform(Vector2.ZERO)
	var s = clamp(k * 5.0, 10.0, 18.0)
	for l in world.props:
		if not _seen(l.pos): continue
		match l.kind:
			"chest": if not l.used: _icon("m_chest", spot(l.pos), s, Color(0.85, 0.65, 0.4))
			"rare_chest": if not l.used: _icon("m_chest_rare", spot(l.pos), s * 1.2, Color(1.0, 0.82, 0.25))
			"vault_chest": if not l.used: _icon("m_chest_rare", spot(l.pos), s * 1.5, Color(0.75, 0.5, 1.0))
			"waypoint": _icon("m_waypoint", spot(l.pos), s * 1.2, Color(0.55, 0.85, 1.0))
			"checkpoint": _icon("m_checkpoint", spot(l.pos), s, Color(0.55, 0.85, 1.0) if l.used else Color(0.5, 0.5, 0.55))
			"track": if not l.used: _icon("m_hunt", spot(l.pos), s, Color(0.75, 0.9, 1.0))
			_: if not l.used: draw_circle(spot(l.pos), 3, Color(1.0, 0.7, 0.25))
	if world.is_town: _icon("m_chest", spot(Hubs.STASH), s, Color(1.0, 0.82, 0.35))
	for e in world.enemies:
		if e.beast and _seen(e.pos): draw_circle(spot(e.pos), 4, Color(0.95, 0.3, 0.55))
	var lair = Vector2(world.rooms.back().get_center())
	if world.portal != null: _icon("m_portal", spot(world.portal), s * 1.2, Color(0.7, 0.5, 1.0))
	elif world.contract.is_empty() or world.boss != null:
		# the lair is always marked, so there is somewhere to head for
		_icon("m_skull", spot(lair), s * 1.3, Color(1.0, 0.35, 0.3))
	for p in world.players.values():
		draw_circle(spot(p.pos), 4.0, Color.WHITE if p == world.local else Color(0.4, 1.0, 0.5))
