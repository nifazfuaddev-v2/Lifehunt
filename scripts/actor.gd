extends Node3D
# One character on screen: a model and the code that moves its bones or parts.

const M = preload("res://scripts/mats.gd")
const HUMAN = 0
const BEAST = 1
const ORB = 2
const CREATURE = 3
const Creatures = preload("res://scripts/creatures.gd")

var kind = HUMAN
var body: Node3D          # turned to face the way it is going
var model: Node3D
var skel: Skeleton3D
var bones := {}
var rest := {}            # bone -> [local rest rotation, global rest rotation, local rest position]
var parts := {}           # beast parts -> [node, rest position]
var meshes := []
var height := 1.85
var phase := randf() * TAU
var speed := 0.0          # metres a second, smoothed
var last := Vector3.INF
var attack_t := 1.0       # 0..1 while an attack plays
var attack_len := 0.42
var attack_kind := "melee"
var hit_t := 0.0
var dead_t := -1.0
var roll_t := -1.0
var lying := false
var yaw := 0.0
var overlay: Material = null
var weapon_key := ""
var held := []
var hit_at := 0.5         # how far through an attack the blow lands
var family := ""          # creature body, if built in code
var hover := 0.0
var big := 1.0            # a creature's own size
var limbs := []           # [node, kind, number, rest position]
static var dyed := {}

static var scenes := {}

static func scene(n: String) -> Node3D:
	if not scenes.has(n):
		var path = "res://art3d/models/%s.glb" % n
		if not ResourceLoader.exists(path): path = "res://art3d/extra/%s.glb" % n  # ships inside the main pack
		scenes[n] = load(path)
	return scenes[n].instantiate()

func setup_creature(look: Dictionary, s: float):
	kind = CREATURE
	body = Node3D.new()
	add_child(body)
	family = look.body
	hover = Creatures.HOVER.get(family, 0.0)
	model = Creatures.make(family, look.c1, look.c2)
	big = s
	model.scale = Vector3.ONE * s
	body.add_child(model)
	_collect_meshes(model)
	_limbs(model)
	height = (1.6 if family in ["wraith", "treant", "golem", "lantern", "totem", "mantis", "hydra", "tentacle", "stag", "imp"] else 1.0) * s + hover * s

func _limbs(n: Node):
	for c in n.get_children():
		var name = str(c.name)
		var base = name.rstrip("0123456789")
		var num = int(name.substr(base.length())) if base.length() < name.length() else 0
		limbs.append([c, base, num, c.position])
		_limbs(c)

# re-colour a person model, so a new kind of foe reads as one
func dye(tint_colour: Color):
	for mi in meshes:
		for i in mi.mesh.get_surface_count():
			var m = mi.get_surface_override_material(i)
			if not m is StandardMaterial3D: continue
			var key = [m.get_instance_id(), tint_colour]
			if not dyed.has(key):
				var d = m.duplicate()
				d.albedo_color = d.albedo_color * tint_colour.lightened(0.15)
				dyed[key] = d
			mi.set_surface_override_material(i, dyed[key])

func setup(model_name: String, model_kind := HUMAN, s := 1.0):
	kind = model_kind
	body = Node3D.new()
	add_child(body)
	if kind == ORB:
		model = Node3D.new()
		body.add_child(model)
		return
	model = scene(model_name)
	M.apply(model)
	model.scale = Vector3.ONE * s
	body.add_child(model)
	_collect(model)
	if skel:
		for i in skel.get_bone_count():
			var n = skel.get_bone_name(i)
			bones[n] = i
			rest[n] = [skel.get_bone_rest(i).basis.get_rotation_quaternion(), skel.get_bone_global_rest(i).basis.get_rotation_quaternion(), skel.get_bone_rest(i).origin]
		if bones.has("head"): height = (skel.get_bone_global_rest(bones.head).origin.y + 0.28) * s

func _collect(n: Node):
	if n is Skeleton3D: skel = n
	if n is MeshInstance3D: meshes.append(n)
	if n != model and n is Node3D and not n is Skeleton3D: parts[n.name] = [n, n.position]
	for c in n.get_children(): _collect(c)

# weapon models are built grip-down; `up` is where the blade points in the resting pose
func equip(item: String, bone: String, up: Vector3, s := 1.0):
	if skel == null or not bones.has(bone): return
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	skel.add_child(at)
	var w := scene(item)
	M.apply(w)
	var g = skel.get_bone_global_rest(bones[bone])
	var y = up.normalized()
	var x = y.cross(Vector3(0, 0, 1))
	if x.length() < 0.1: x = Vector3(1, 0, 0)
	x = x.normalized()
	var want = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * s), g.origin)
	w.transform = g.affine_inverse() * want
	at.add_child(w)
	held.append(at)
	_collect_meshes(w)

func _collect_meshes(n):
	if n is MeshInstance3D: meshes.append(n)
	for c in n.get_children(): _collect_meshes(c)

func disarm():
	for h in held:
		for c in h.get_children():
			for m in meshes.duplicate():
				if c == m or c.is_ancestor_of(m): meshes.erase(m)
		h.queue_free()
	held = []

func tint(m: Material):
	if m == overlay: return
	overlay = m
	for mi in meshes: mi.material_overlay = m

func attack(k := "slash", length := 0.42, strikes_at := 0.5, force := false):
	if attack_t < 0.75 and not force: return
	attack_t = 0.0
	attack_kind = k
	attack_len = maxf(length, 0.1)
	hit_at = strikes_at

# how wound back, and how far struck through, the attack is right now
func swing() -> Vector2:
	if attack_t >= 1.0: return Vector2.ZERO
	var t = attack_t
	var turn = hit_at * 0.7
	var wind = smoothstep(0.0, turn, t) * (1.0 - smoothstep(turn, hit_at, t))
	var cut = smoothstep(turn, hit_at, t) * (1.0 - smoothstep(minf(0.93, hit_at + 0.22), 1.0, t))
	return Vector2(wind, cut)

func hit():
	hit_t = 1.0

func die():
	dead_t = 0.0

func roll():
	roll_t = 0.0

func _bone(n: String, rot: Vector3, extra := Vector3.ZERO):
	if not bones.has(n): return
	var r = rest[n]
	var d = Quaternion.from_euler(rot)
	skel.set_bone_pose_rotation(bones[n], r[0] * r[1].inverse() * d * r[1])
	if extra != Vector3.ZERO or n == "pelvis": skel.set_bone_pose_position(bones[n], r[2] + extra)

func _part(n: String, rot: Vector3, move := Vector3.ZERO):
	if not parts.has(n): return
	parts[n][0].rotation = rot
	parts[n][0].position = parts[n][1] + move

# `at` is the ground position, `face` the direction to look (x, z)
func drive(dt: float, at: Vector3, face: Vector2, time: float):
	if last == Vector3.INF: last = at
	var v = Vector2(at.x - last.x, at.z - last.z).length() / max(dt, 0.001)
	if v > 20.0: v = 0.0
	speed = lerp(speed, v, min(1.0, dt * 12.0))
	last = at
	position = at
	if face.length() > 0.01 and dead_t < 0:
		yaw = lerp_angle(yaw, atan2(face.x, face.y), min(1.0, dt * 14.0))
	body.rotation.y = yaw
	hit_t = max(0.0, hit_t - dt * 5.0)
	if attack_t < 1.0: attack_t = min(1.0, attack_t + dt / attack_len)
	if roll_t >= 0.0:
		roll_t += dt / 0.3
		if roll_t >= 1.0: roll_t = -1.0
	if dead_t >= 0.0: dead_t += dt
	var moving = speed > 0.4
	phase += dt * (speed * 2.6 if moving else 1.8)
	model.position = Vector3.ZERO
	model.rotation = Vector3.ZERO
	if kind == HUMAN: _human(time, moving)
	elif kind == BEAST: _beast(time, moving)
	elif kind == CREATURE: _creature(dt, time, moving)

func _human(time: float, moving: bool):
	if skel == null: return
	var run = clamp((speed - 4.2) / 2.0, 0.0, 1.0)
	var go = clamp(speed / 2.0, 0.0, 1.0)
	var s = sin(phase)
	var breathe = sin(time * 2.0 + get_instance_id() % 7) * 0.03
	var lean = 0.06 * go + 0.32 * run + breathe
	var leg = (0.55 + 0.4 * run) * go
	var arm = (0.3 + 0.55 * run) * go
	var spine = Vector3(lean, s * 0.1 * go, 0)
	var bob = abs(cos(phase)) * (0.04 + 0.05 * run) * go + breathe * 0.2
	var pelvis_rot = Vector3(0, -s * 0.12 * go, 0)
	var r_up = Vector3(s * arm - run * 0.25, 0, 0)
	var r_low = Vector3(-run * 0.9 - go * 0.15, 0, 0)
	var l_up = Vector3(-s * arm - run * 0.25, 0, 0)
	var l_low = Vector3(-run * 0.9 - go * 0.15, 0, 0)
	var head = Vector3(-lean * 0.6, 0, 0)
	var lunge = 0.0
	var step_in = 0.0     # front foot forward, back foot braced
	if attack_t < 1.0:
		var sw = swing()
		var w = sw.x
		var c = sw.y
		match attack_kind:
			"slash":  # across from the right shoulder
				r_up = Vector3(-1.9 * w - 1.35 * c, 1.15 * w - 1.25 * c, -0.75 * w + 0.25 * c)
				r_low = Vector3(-1.5 * w - 0.15 * c, 0, 0)
				l_up = Vector3(-0.7 * w + 0.45 * c, 0, 0.35 * c)
				spine += Vector3(-0.12 * w + 0.35 * c, -0.85 * w + 0.85 * c, 0)
				lunge = 0.28 * c - 0.08 * w; step_in = c
			"back":  # back across from the left
				r_up = Vector3(-1.55 * w - 1.3 * c, -1.25 * w + 1.0 * c, 0.4 * w - 0.9 * c)
				r_low = Vector3(-1.4 * w - 0.2 * c, 0, 0)
				spine += Vector3(0.1 * c, 0.85 * w - 0.75 * c, 0)
				lunge = 0.24 * c; step_in = c
			"chop":  # two-handed, from over the head
				r_up = Vector3(-2.9 * w - 0.75 * c, 0, -0.15)
				l_up = Vector3(-2.6 * w - 0.75 * c, 0, 0.25)
				r_low = Vector3(-1.1 * w, 0, 0); l_low = r_low
				spine += Vector3(-0.4 * w + 0.75 * c, 0, 0)
				head += Vector3(-0.3 * c, 0, 0)
				lunge = 0.35 * c - 0.1 * w; step_in = c; bob += 0.07 * w - 0.14 * c
			"thrust":
				r_up = Vector3(0.75 * w - 1.55 * c, 0.2 * w, -0.25 * w)
				r_low = Vector3(-1.9 * w - 0.05 * c, 0, 0)
				l_up = Vector3(-0.9 * c, 0, 0.3)
				spine += Vector3(0.35 * c, -0.65 * w + 0.35 * c, 0)
				lunge = 0.48 * c - 0.14 * w; step_in = c
			"cross":  # both hands cutting inwards
				r_up = Vector3(-1.5 * w - 1.35 * c, 0.9 * w - 0.9 * c, -0.9 * w)
				l_up = Vector3(-1.5 * w - 1.35 * c, -0.9 * w + 0.9 * c, 0.9 * w)
				r_low = Vector3(-1.2 * w - 0.2 * c, 0, 0); l_low = r_low
				spine += Vector3(-0.2 * w + 0.45 * c, 0, 0)
				lunge = 0.36 * c; step_in = c
			"spin":
				var turn = smoothstep(hit_at * 0.5, minf(0.95, hit_at + 0.25), attack_t)
				model.rotation.y = TAU * turn
				var out = maxf(w, c)
				r_up = Vector3(-1.45 * out, 0, -0.6 * out); l_up = Vector3(-1.2 * out, 0, 0.7 * out)
				r_low = Vector3(-0.15 * out, 0, 0); l_low = r_low
				spine += Vector3(0.15 * out, -0.4 * w, 0)
				bob -= 0.1 * out
			"cast":  # a thrust of the casting hand
				r_up = Vector3(-0.9 * w - 1.55 * c, -0.5 * w, -0.45 * w)
				r_low = Vector3(-1.6 * w - 0.05 * c, 0, 0)
				l_up = Vector3(-0.7 * w - 0.5 * c, 0, 0.55 * w)
				spine += Vector3(-0.2 * w + 0.22 * c, -0.45 * w + 0.4 * c, 0)
				lunge = 0.14 * c; step_in = c * 0.6
			"castup":  # both arms to the sky, then thrown down
				r_up = Vector3(-2.6 * w - 1.15 * c, 0, -0.5 * w)
				l_up = Vector3(-2.6 * w - 1.15 * c, 0, 0.5 * w)
				r_low = Vector3(-0.4 * w, 0, 0); l_low = r_low
				spine += Vector3(-0.28 * w + 0.35 * c, 0, 0)
				head += Vector3(-0.35 * w, 0, 0)
				bob += 0.1 * w - 0.05 * c
			"bow":
				var up = maxf(w, c)
				l_up = Vector3(-1.5 * up, 0.2 * up, 0)
				l_low = Vector3(0.35 * up, 0, 0)
				r_up = Vector3(-1.15 * w - 0.65 * c, -0.85 * w - 0.2 * c, -0.65 * up)
				r_low = Vector3(-1.95 * w - 0.5 * c, 0, 0)
				spine += Vector3(-0.08 * w, -0.55 * up, 0)
				lunge = -0.12 * c
			"slam":  # a leap of the blow
				r_up = Vector3(-2.95 * w - 0.65 * c, 0, -0.2)
				l_up = Vector3(-2.95 * w - 0.65 * c, 0, 0.2)
				spine += Vector3(-0.45 * w + 0.85 * c, 0, 0)
				lunge = 0.3 * c; step_in = c; bob += 0.28 * w - 0.2 * c
			"crouch":  # gathering for a rush
				var up = maxf(w, c)
				spine += Vector3(0.65 * up, 0, 0)
				head += Vector3(-0.5 * up, 0, 0)
				r_up = Vector3(0.9 * up, 0, -0.4 * up); l_up = Vector3(0.9 * up, 0, 0.4 * up)
				bob -= 0.18 * up; step_in = up * 0.7
	if hit_t > 0.0:
		spine += Vector3(-0.3 * hit_t, 0.15 * hit_t, 0)
		head += Vector3(-0.25 * hit_t, 0, 0)
	var thigh_l = Vector3(-s * leg - 0.25 * run, 0, 0)
	var thigh_r = Vector3(s * leg - 0.25 * run, 0, 0)
	var calf_l = Vector3(max(0.0, sin(phase + 1.7)) * (0.8 + run * 0.7) * go, 0, 0)
	var calf_r = Vector3(max(0.0, sin(phase + 1.7 + PI)) * (0.8 + run * 0.7) * go, 0, 0)
	if step_in > 0.0:
		var still = 1.0 - go * 0.6
		thigh_l += Vector3(-0.65 * step_in * still, 0, 0); calf_l += Vector3(0.6 * step_in * still, 0, 0)
		thigh_r += Vector3(0.4 * step_in * still, 0, 0); calf_r += Vector3(0.15 * step_in * still, 0, 0)
	model.position.z = lunge
	if roll_t >= 0.0:  # tumble
		var t = roll_t
		var tuck = sin(PI * t)
		spine += Vector3(0.9 * tuck, 0, 0)
		thigh_l = Vector3(-1.7 * tuck, 0, 0); thigh_r = thigh_l
		calf_l = Vector3(2.0 * tuck, 0, 0); calf_r = calf_l
		var turn = TAU * smoothstep(0.0, 1.0, t)
		var c = Vector3(0, height * 0.45, 0)
		model.rotation.x = turn
		model.position = c - Basis(Vector3.RIGHT, turn) * c - Vector3(0, tuck * height * 0.22, 0)
	if dead_t >= 0.0 or lying:
		var t = 1.0 if lying else clamp(dead_t / 0.7, 0.0, 1.0)
		var fall = t * t
		model.rotation.x = -PI * 0.5 * fall
		model.position.y = 0.16 * fall
		spine = Vector3(-0.2 * t, 0.2 * t, 0)
		calf_l = Vector3(0.9 * sin(PI * t) + 0.2 * t, 0, 0); calf_r = Vector3(0.4 * sin(PI * t), 0, 0)
		thigh_l = Vector3(-0.4 * t, 0, 0); thigh_r = Vector3.ZERO
		r_up = Vector3(-0.7 * t, 0, -0.7 * t); l_up = Vector3(-0.3 * t, 0, 0.9 * t)
		head = Vector3(0.3 * t, 0.4 * t, 0)
		bob = 0.0
	_bone("pelvis", pelvis_rot, Vector3(0, bob, 0))
	_bone("spine_01", spine * 0.3)
	_bone("spine_02", spine * 0.4)
	_bone("spine_03", spine * 0.3 - pelvis_rot)
	_bone("head", head)
	_bone("upperarm_r", r_up); _bone("lowerarm_r", r_low)
	_bone("upperarm_l", l_up); _bone("lowerarm_l", l_low)
	_bone("thigh_l", thigh_l); _bone("thigh_r", thigh_r)
	_bone("calf_l", calf_l); _bone("calf_r", calf_r)
	_bone("foot_l", -(thigh_l + calf_l) * 0.4); _bone("foot_r", -(thigh_r + calf_r) * 0.4)

func _beast(time: float, moving: bool):
	var go = clamp(speed / 1.5, 0.0, 1.0)
	var s = sin(phase * 1.6)
	var sw = swing()
	var bite = clampf(sw.y - sw.x * 0.5, -0.5, 1.0)
	var crab = parts.has("claw_l")
	_part("body", Vector3(-0.25 * bite if not crab else 0.0, 0, 0.0), Vector3(0, abs(s) * 0.05 * go + sin(time * 2.2) * 0.008, bite * 0.35 - hit_t * 0.1))
	for n in ["head", "head0", "head1", "head2"]:
		var o = float(n.hash() % 7)
		_part(n, Vector3(0.45 * bite + sin(time * 1.7 + o) * 0.06, sin(time * 1.1 + o) * 0.12, 0))
	if crab:
		_part("claw_l", Vector3(-0.3 * bite, -0.7 * bite + sin(time * 2.0) * 0.08, 0))
		_part("claw_r", Vector3(-0.3 * bite, 0.7 * bite - sin(time * 2.3) * 0.08, 0))
		for i in 3:
			var w = sin(phase * 3.0 + i * 2.1) * 0.25 * go
			_part("leg_l%d" % i, Vector3(0, w, max(0.0, w) * 0.8))
			_part("leg_r%d" % i, Vector3(0, w, min(0.0, w) * 0.8))
		_part("tail", Vector3(0.7 * bite, sin(time * 2.0) * 0.1, 0))  # a scorpion's sting
	else:
		_part("leg_fl", Vector3(s * 0.6 * go - bite * 0.5, 0, 0)); _part("leg_br", Vector3(s * 0.6 * go, 0, 0))
		_part("leg_fr", Vector3(-s * 0.6 * go - bite * 0.5, 0, 0)); _part("leg_bl", Vector3(-s * 0.6 * go, 0, 0))
		# birds beat their wings; a dragon only stirs them
		var bird = parts.has("wing_l") and not parts.has("leg_fl")
		var flap = sin(time * 9.0 + phase) * 0.45 + bite * 0.5 if bird else sin(time * 2.2) * 0.14 + bite * 0.6
		_part("wing_l", Vector3(0, 0, flap))
		_part("wing_r", Vector3(0, 0, -flap))
		_part("tail", Vector3(sin(time * 3.0) * 0.12, sin(time * 2.0) * 0.3, 0))
		var puff = 1.0 + max(0.0, sin(time * 4.0)) * 0.15 + bite * 0.3
		if parts.has("throat"): parts.throat[0].scale = Vector3.ONE * puff
	if dead_t >= 0.0:
		var t = clamp(dead_t / 0.5, 0.0, 1.0)
		model.rotation.z = PI * 0.5 * t * t * (0.0 if crab else 1.0)
		model.scale.y = model.scale.x * (1.0 - 0.6 * t)

func _creature(dt: float, time: float, moving: bool):
	var go = clamp(speed / 1.5, 0.0, 1.0)
	var sw = swing()
	var w = sw.x
	var c = sw.y
	var own = float(get_instance_id() % 97)
	var t = time + own
	var lift = hover * (1.0 + 0.12 * sin(t * 2.6))
	var squash = Vector3.ONE
	# the whole body rears back, then throws itself forward
	var pitch = -0.38 * w + 0.34 * c
	var push = -0.22 * w + 0.5 * c
	if family in Creatures.HOP:
		var h = absf(sin(phase * 1.3)) * go
		lift = h * 0.3 + c * 0.22
		squash = Vector3(1.0 + 0.16 * (1.0 - h) * go + 0.22 * w - 0.12 * c, 1.0 - 0.14 * (1.0 - h) * go - 0.26 * w + 0.22 * c + sin(t * 3.0) * 0.04, 1.0 + 0.22 * c)
	elif family == "slime": squash.y += sin(t * 3.0) * 0.05
	if hover > 0.0: lift += 0.22 * w - 0.3 * c * minf(1.0, hover * 2.0)
	model.position = Vector3(0, (lift + absf(sin(phase * 2.0)) * 0.03 * go) * big, push * big)
	model.rotation = Vector3(pitch * (0.35 if family in ["tentacle", "totem"] else 1.0), 0, sin(t * 1.7) * 0.03 - hit_t * 0.08)
	model.scale = Vector3.ONE * big
	if attack_kind == "spin" and attack_t < 1.0:
		model.rotation.y = TAU * smoothstep(hit_at * 0.5, minf(0.95, hit_at + 0.25), attack_t)
	for limb in limbs:
		var n: Node3D = limb[0]
		var i: int = limb[2]
		var r = Vector3.ZERO
		var move = Vector3.ZERO
		match limb[1]:
			"body":
				n.scale = squash * (1.0 + 0.015 * sin(t * 2.2))
				if family == "treant": r.z = sin(t * 1.3) * 0.05 + sin(phase) * 0.08 * go
			"leg":
				var step = sin(phase * 2.2 + (i % 2) * PI + (i / 2) * 1.1)
				r.x = step * 0.5 * go
				r.z = maxf(0.0, step) * 0.22 * go * (-1.0 if n.position.x < 0 else 1.0)
				if i < 2: r.x += -0.5 * c + 0.25 * w
				if family == "hand": r.x = step * 0.35 * go - 0.5 * w + 0.3 * c
			"arm":
				var s = -1.0 if str(n.name).ends_with("L") else 1.0
				if family == "hydra":  # three heads, striking one after another
					var own_c = clampf(c * 1.4 - absf(i - 1) * 0.2, 0.0, 1.0)
					r = Vector3(-0.5 * w + 0.75 * own_c + sin(t * 1.8 + i * 2.1) * 0.1, sin(t * 1.2 + i * 1.7) * 0.18, 0)
				else:
					r = Vector3(-1.9 * w - 0.35 * c + sin(phase * 2.2 + (PI if s > 0 else 0.0)) * 0.45 * go + sin(t * 1.6 + s) * 0.06,
						s * (0.75 * w - 0.65 * c), s * 0.35 * w)
			"head":
				r = Vector3(-0.35 * w + 0.45 * c + sin(t * 1.5) * 0.06, sin(t * 0.9) * 0.14 * (1.0 - maxf(w, c)), 0)
				if family == "shroom": n.scale = Vector3.ONE * (1.0 + 0.45 * w - 0.1 * c + sin(t * 3.0) * 0.03)
				if family == "totem": r = Vector3(0.25 * c, fposmod(t * 0.6, TAU) if attack_t >= 1.0 else TAU * c, 0)
			"jaw":
				if family == "mimic": r.x = -1.1 * w - 0.2 * maxf(0.0, sin(t * 2.3)) * (1.0 - c)
				else: r.x = 0.65 * w + 0.15 * c + maxf(0.0, sin(t * 2.0)) * 0.08
			"wing":
				var s = -1.0 if str(n.name).ends_with("L") else 1.0
				var rate = 7.0 if family == "moth" else 11.0 if family == "bat" else 8.0
				r.z = s * (sin(t * rate) * (0.6 if family != "imp" else 0.3) + 0.6 * w - 0.5 * c)
			"seg":
				var wave = sin(phase * 2.4 - i * 0.9 + t * 1.2)
				if family == "tentacle":
					r = Vector3(-0.35 * w + 0.42 * c + sin(t * 1.6 - i * 0.7) * 0.09, 0, sin(t * 1.1 - i * 0.9) * 0.12)
				else:
					move = Vector3(wave * (0.05 + 0.07 * go) * minf(1.0, i * 0.4), 0, 0)
					if i < 3: move += Vector3(0, -0.12 * w * (3 - i), -0.16 * w + 0.22 * c) + Vector3(0, 0.1 * w, 0)
			"tail":
				if family == "scorpion": r.x = -0.14 * w + 0.34 * c + sin(t * 2.0 + i) * 0.04
				else: r = Vector3(0.3 * c, sin(t * 2.4 - i * 0.8) * 0.28, 0)
			"tent": r = Vector3(sin(t * 2.5 + i * 0.9) * 0.22 - 0.5 * w + 0.6 * c, 0, cos(t * 2.1 + i) * 0.18)
			"float":
				var spin = t * (1.3 + 4.0 * maxf(w, c))
				var home: Vector3 = limb[3]
				if family == "lantern": r.z = sin(t * 2.0) * 0.25 - 1.2 * c
				else:
					var spread = 1.0 - 0.45 * w + 0.9 * c
					move = Basis(Vector3.UP, spin) * Vector3(home.x * spread, home.y, home.z * spread) - home
					move.y += sin(t * 3.0 + i * 1.7) * 0.07
					r.y = spin
					if family == "swords": r = Vector3(0, spin, 0)
		n.rotation = r
		n.position = limb[3] + move
	if dead_t >= 0.0:  # it drops, and folds flat
		var k = clamp(dead_t / 0.55, 0.0, 1.0)
		model.position.y = (hover * (1.0 - k * k)) * big
		model.rotation.z = 0.9 * k * k
		model.scale = Vector3(1.0 + 0.25 * k, 1.0 - 0.72 * k, 1.0 + 0.25 * k) * big
