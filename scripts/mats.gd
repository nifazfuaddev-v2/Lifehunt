extends RefCounted
# Materials for the 3D art. Models only carry material names; the look lives here.

static var cache := {}

static func tex(n: String):
	var p = "res://art3d/tex/%s.jpg" % n
	return load(p) if ResourceLoader.exists(p) else null

static func pbr(base: String, tint: String, scale := 1.0, metal := 0.0, rough := 1.0, depth := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint)
	m.metallic = metal
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if base != "":
		m.albedo_texture = tex(base + "_c")
		var n = tex(base + "_n")
		if n:
			m.normal_enabled = true
			m.normal_texture = n
			m.normal_scale = depth
		var r = tex(base + "_r")
		if r: m.roughness_texture = r
		m.uv1_scale = Vector3.ONE * scale
	return m

static func glow(c: String, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.emission_enabled = true
	m.emission = Color(c)
	m.emission_energy_multiplier = e
	return m

static func ghostly(base: String, c: String, a: float) -> StandardMaterial3D:
	var m := pbr(base, c, 2.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.albedo_color.a = a
	m.emission_enabled = true
	m.emission = Color("1c4a5c")
	m.emission_energy_multiplier = 0.7
	return m

static func all() -> Dictionary:
	if not cache.is_empty(): return cache
	cache = {
		"skin": pbr("skin", "ffffff", 2.2, 0.0, 0.85, 0.7), "pale": pbr("skin", "b4b2c4", 2.2, 0.0, 0.7, 0.7),
		"giant": pbr("skin", "a08a80", 1.4, 0.0, 0.85, 1.0), "scale_skin": pbr("skin", "a8c4a0", 2.2, 0.0, 0.6),
		"eye_dark": pbr("", "140d0a", 1, 0.0, 0.2), "bronze": pbr("bronze", "ffffff", 2.0, 0.8, 0.85),
		"gold": pbr("bronze", "ffd98a", 2.5, 0.9, 0.7), "iron": pbr("iron", "c4c4cc", 1.8, 0.75, 0.85),
		"iron_rust": pbr("iron", "a47458", 1.8, 0.5, 1.0), "black_iron": pbr("iron", "55525e", 1.8, 0.8, 0.7),
		"mail": pbr("mail", "c8c8d0", 4.0, 0.7, 0.8, 1.4), "leather": pbr("leather", "8a766a", 2.5),
		"leather_green": pbr("leather", "56704a", 2.5), "leather_dark": pbr("leather", "403830", 2.5),
		"hide": pbr("leather", "9a7a60", 1.3), "cloth_red": pbr("cloth", "7c1712", 3.0),
		"cloth_dark": pbr("cloth", "35303a", 3.0), "cloth_rot": pbr("cloth", "55543e", 2.5),
		"cloth_blue": pbr("cloth", "27406e", 3.0), "cloth_green": pbr("cloth", "2c452a", 3.0),
		"cloth_ochre": pbr("cloth", "8a6228", 3.0), "cloth_violet": pbr("cloth", "47244e", 3.0),
		"fur_brown": pbr("fur", "a8805a", 3.0), "fur_dark": pbr("fur", "4a3a30", 3.0),
		"hair_red": pbr("", "6a2a10", 1, 0.0, 0.6), "hair_blond": pbr("", "a8854a", 1, 0.0, 0.6),
		"hair_white": pbr("", "9a9a94", 1, 0.0, 0.65), "hair_dark": pbr("", "1c140f", 1, 0.0, 0.55),
		"bone": pbr("bone", "d8d0bc", 2.5), "horn": pbr("bone", "6a5844", 3.0, 0.0, 0.6),
		"feather": pbr("fur", "2a2634", 4.0, 0.2, 0.6), "dead": pbr("dead", "ffffff", 2.0),
		"wood": pbr("wood", "b09070", 1.4), "bark": pbr("wood", "4a3c34", 1.6, 0.0, 1.0, 1.6),
		"scale": pbr("mail", "4f8a62", 3.0, 0.35, 0.45, 1.5), "belly": pbr("leather", "b4a878", 3.0, 0.0, 0.5),
		"hound_hide": pbr("leather", "4a3c3a", 2.0, 0.0, 0.75), "shell": pbr("bone", "8c3a2c", 2.0, 0.1, 0.45, 1.5),
		"shell_dark": pbr("bone", "3a1c18", 2.5, 0.1, 0.4), "toad_hide": pbr("dead", "7a9a44", 3.0, 0.0, 0.45, 1.6),
		"boil": glow("a8b830", 0.5),
		"ghost": ghostly("dead", "7aa8b4", 0.55), "ghost_cloth": ghostly("cloth", "40606c", 0.62),
		"stone": pbr("stone", "b4aea6", 0.7, 0.0, 1.0, 1.3), "stone_dark": pbr("stone", "6e6a68", 0.8, 0.0, 1.0, 1.3),
		"flag": pbr("flag", "8d8a8c", 0.28, 0.0, 0.85, 1.5), "marble": pbr("marble", "c9c4b8", 0.6, 0.0, 0.75),
		"earth": pbr("earth", "8a7a6a", 0.35), "terracotta": pbr("leather", "d8784a", 2.0, 0.0, 0.7),
		"pottery_black": pbr("", "171210", 1, 0.0, 0.45), "wax": pbr("", "cabb98", 1, 0.0, 0.5),
		"grass": pbr("", "4c4a2a"),
		"linen": pbr("cloth", "b8a882", 3.0), "wrap_skin": pbr("cloth", "8a7a5c", 3.0), "skin_dark": pbr("skin", "9a6a4c", 2.2, 0.0, 0.75, 0.7),
		"skin_green": pbr("skin", "6c8a58", 2.2, 0.0, 0.6, 0.9), "skin_frost": pbr("skin", "9ab4cc", 2.2, 0.0, 0.7, 0.8), "ash_skin": pbr("dead", "58505a", 2.0, 0.0, 0.85),
		"scale_sand": pbr("mail", "c09a50", 3.0, 0.3, 0.45, 1.5), "scale_night": pbr("mail", "4a2c5c", 2.5, 0.4, 0.4, 1.5),
		"shell_blue": pbr("bone", "24547c", 2.0, 0.5, 0.3, 1.2), "shell_green": pbr("bone", "1c6a50", 2.0, 0.55, 0.3, 1.2),
		"feather_gold": pbr("fur", "b08838", 4.0, 0.3, 0.55), "feather_storm": pbr("fur", "5a6c90", 4.0, 0.25, 0.55), "feather_brown": pbr("fur", "4c3424", 4.0, 0.1, 0.65),
		"toad_blue": pbr("dead", "4a7a90", 3.0, 0.0, 0.4, 1.6), "moss": pbr("fur", "55702c", 2.5),
		"sandstone": pbr("stone", "c8a870", 0.8, 0.0, 1.0, 1.2), "glow_lava": glow("ff5a10", 2.2),
		"snow": pbr("snow", "eef2f8", 0.5, 0.0, 0.85, 0.9), "ice": pbr("ice", "d0ecff", 0.9, 0.15, 0.6, 0.8),
		"rock": pbr("rock", "b8bcc6", 0.7, 0.0, 1.0, 1.4), "frost_skin": pbr("dead", "a8c0e0", 1.5, 0.0, 0.7, 1.4),
		"burnt": pbr("dead", "a06850", 2.2, 0.0, 0.75, 1.2), "black_skin": pbr("dead", "4a4458", 2.2, 0.0, 0.8, 1.4),
		"wight": ghostly("dead", "8ab49a", 0.72), "wight_cloth": ghostly("cloth", "4c6254", 0.7),
		"fur_white": pbr("fur", "d8d8e0", 3.0), "wolf_hide": pbr("fur", "8c909c", 2.0),
		"fur_ember": pbr("fur", "c04818", 3.0), "wolf_black": pbr("fur", "34303a", 2.0),
		"wyrm_scale": pbr("mail", "8a9a48", 2.2, 0.45, 0.45, 1.8), "wing": pbr("leather", "7a3020", 1.4, 0.0, 0.7),
		"pine": pbr("fur", "34503c", 2.0), "straw": pbr("", "8a7a4c"), "glow_blue_dim": glow("2878c0", 1.3), "flame": glow("ffa040", 3.0), "ember": glow("ff4c10", 2.2),
		"glow_ember": glow("ff5a14", 3.5), "glow_blue": glow("62c8ff", 4.0),
		"glow_violet": glow("b060ff", 4.0), "glow_green": glow("8cff50", 2.5),
	}
	return cache

static func apply(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		var lib = all()
		for i in n.mesh.get_surface_count():
			var m = n.mesh.surface_get_material(i)
			var key: String = m.resource_name if m else ""
			if lib.has(key): n.set_surface_override_material(i, lib[key])
			elif key != "": push_warning("no material " + key)
	for c in n.get_children(): apply(c)
