extends Node3D
# One character on screen: a model and the code that moves its bones or parts.

const M = preload("res://scripts/mats.gd")
const HUMAN = 0
const BEAST = 1
const ORB = 2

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

static var scenes := {}

static func scene(n: String) -> Node3D:
	if not scenes.has(n):
		var path = "res://art3d/models/%s.glb" % n
		if not ResourceLoader.exists(path): path = "res://art3d/extra/%s.glb" % n  # ships inside the main pack
		scenes[n] = load(path)
	return scenes[n].instantiate()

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

func attack(k := "melee", length := 0.42):
	if attack_t < 0.75: return
	attack_t = 0.0
	attack_kind = k
	attack_len = length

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
	if attack_t < 1.0:
		var t = attack_t
		var wind = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.35, 0.55, t))
		var cut = smoothstep(0.35, 0.55, t) * (1.0 - smoothstep(0.75, 1.0, t))
		match attack_kind:
			"melee":
				r_up = Vector3(-2.3 * wind - 1.0 * cut, 0.5 * wind - 0.6 * cut, -0.5 * wind)
				r_low = Vector3(-1.0 * wind - 0.1 * cut, 0, 0)
				spine += Vector3(-0.15 * wind + 0.4 * cut, -0.55 * wind + 0.6 * cut, 0)
			"cast":
				var up = sin(PI * t)
				r_up = Vector3(-1.5 * up, 0, -0.25 * up)
				l_up = Vector3(-1.5 * up, 0, 0.25 * up)
				r_low = Vector3(-0.3 * up, 0, 0)
				l_low = Vector3(-0.3 * up, 0, 0)
				spine += Vector3(-0.15 * wind + 0.18 * cut, 0, 0)
			"bow":
				var up = sin(PI * t)
				l_up = Vector3(-1.45 * up, 0.15 * up, 0)
				l_low = Vector3(0.35 * up, 0, 0)
				r_up = Vector3(-1.0 * up, -0.7 * wind, -0.5 * up)
				r_low = Vector3(-1.7 * wind, 0, 0)
				spine += Vector3(0, -0.45 * up, 0)
			"slam":
				r_up = Vector3(-2.7 * wind - 0.8 * cut, 0, -0.2)
				l_up = Vector3(-2.7 * wind - 0.8 * cut, 0, 0.2)
				spine += Vector3(-0.3 * wind + 0.6 * cut, 0, 0)
	if hit_t > 0.0:
		spine += Vector3(-0.3 * hit_t, 0.15 * hit_t, 0)
		head += Vector3(-0.25 * hit_t, 0, 0)
	var thigh_l = Vector3(-s * leg - 0.25 * run, 0, 0)
	var thigh_r = Vector3(s * leg - 0.25 * run, 0, 0)
	var calf_l = Vector3(max(0.0, sin(phase + 1.7)) * (0.8 + run * 0.7) * go, 0, 0)
	var calf_r = Vector3(max(0.0, sin(phase + 1.7 + PI)) * (0.8 + run * 0.7) * go, 0, 0)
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
	var bite = sin(PI * attack_t) if attack_t < 1.0 else 0.0
	var crab = parts.has("claw_l")
	_part("body", Vector3(-0.25 * bite if not crab else 0.0, 0, 0.0), Vector3(0, abs(s) * 0.05 * go + sin(time * 2.2) * 0.008, bite * 0.18 - hit_t * 0.1))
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
