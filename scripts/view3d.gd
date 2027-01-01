extends Node3D
# The 3D picture of the world, for the areas that have been rebuilt (town and Act 1).
# world.gd works in tiles; one tile is TILE metres here.

const D = preload("res://scripts/data.gd")
const Biomes = preload("res://scripts/biomes.gd")
const Flora = preload("res://scripts/flora.gd")
const M = preload("res://scripts/mats.gd")
const Actor = preload("res://scripts/actor.gd")
const Bestiary = preload("res://scripts/bestiary.gd")
const World = preload("res://scripts/world.gd")
const Hero = preload("res://scripts/hero.gd")
const TILE = 1.2
const ELEV = 41.0
const DIST = 34.0

const FOES = {"wretch": ["shade_foe", 0, 1.0], "crab": ["crab", 1, 0.68], "spitter": ["toad", 1, 0.95], "hound": ["hound", 1, 0.82],
	"bloat": ["plague", 0, 1.0], "skeleton": ["skeleton", 0, 1.0], "brute": ["cyclops", 0, 0.86], "acolyte": ["priestess", 0, 0.98], "wisp": ["", 2, 1.0]}
const BOSS_MODELS = {"gorm": ["karkinos", 1, 1.0], "leech": ["echidna", 0, 1.35], "magistrate": ["cerberus", 1, 1.4], "glutton": ["polyphemus", 0, 1.45],
	"osric": ["strategos", 0, 1.45], "thornmaw": ["minotaur", 0, 1.3], "vell": ["medusa", 0, 1.35], "maelor": ["thanatos", 0, 1.3]}
const NORSE_FOES = {"mamdo": ["draugr", 0, 1.0], "kite": ["wolf", 1, 0.9], "dacoit": ["oathbreaker", 0, 1.0],
	"scarecrow": ["troll", 0, 0.95], "taxman": ["seidr", 0, 1.0], "haunt": ["wight", 0, 1.0]}
const NORSE_BOSSES = {"mamdo": ["glamr", 0, 1.3], "gechho": ["gullveig", 0, 1.35], "overseer": ["hrimgrim", 0, 1.3], "raghu": ["ragnvald", 0, 1.4],
	"moni": ["fafnir", 1, 1.6], "baghui": ["skoll", 1, 1.35], "caller": ["urd", 0, 1.35], "zamindar": ["hel", 0, 1.35]}
const MYTH_FOES = {"adder": ["asp", 1, 1.0], "eel": ["babird", 1, 0.8], "shellback": ["scarab", 1, 0.9], "drummer": ["jackalpriest", 0, 1.0], "mender": ["embalmer", 0, 1.0], "rotcap": ["mummy", 0, 1.05], "mist": ["banshee", 0, 1.0], "goat": ["pooka", 1, 0.9], "crow": ["crow", 1, 0.8], "thunderer": ["druid", 0, 1.0], "cairn": ["golem", 0, 0.9], "hollow_monk": ["hollowmonk", 0, 1.0], "ashling": ["ashdraugr", 0, 1.0], "keeper": ["herald", 0, 1.0], "fetter": ["chainjotun", 0, 0.95], "vulture": ["eagle", 1, 0.85], "cinder": ["volva", 0, 1.0], "scribe": ["revenant", 0, 1.0]}
const MYTH_BOSSES = {"karkat": ["khepri", 1, 1.15], "moulder": ["meretseger", 0, 1.2], "kalnagini": ["wadjet", 0, 1.15], "pearl": ["sobek", 0, 1.1], "hawker": ["anubis", 0, 1.15], "andha": ["aken", 0, 1.2], "mani": ["serqet", 1, 1.1], "kaalnaag": ["apophis", 1, 1.25], "meghdanob": ["balor", 0, 1.1], "jatadhari": ["cernunnos", 0, 1.15], "bajpakhi": ["stormhawk", 1, 1.0], "kupi": ["cailleach", 0, 1.2], "shila": ["dolmen", 0, 1.05], "toad": ["raintoad", 1, 1.9], "kapalik": ["cromdruid", 0, 1.2], "jhor": ["morrigan", 0, 1.25], "warden_gate": ["garm", 1, 1.05], "chita": ["sinmara", 0, 1.15], "shakun": ["hraesvelgr", 1, 1.05], "jora": ["thrym", 0, 1.05], "lekhok": ["mimir", 0, 1.25], "shikol": ["fenrir", 1, 1.1], "mashan": ["surtr", 0, 1.15], "first": ["huntsman", 0, 1.35]}
# what the new acts' humanoids carry: [boss?][type] = [[weapon, hand, size]]
const MYTH_ARMS = {"drummer": [["w_club", "r", 1.0]], "mender": [["w_staff", "r", 1.0]], "rotcap": [], "mist": [], "thunderer": [["w_staff", "r", 1.0]],
	"cairn": [], "hollow_monk": [["w_wand", "r", 1.2]], "ashling": [["w_axe", "r", 1.0]], "keeper": [["w_staff", "r", 1.1]], "fetter": [["w_mace", "r", 1.4]],
	"cinder": [["w_wand", "r", 1.2]], "scribe": [["w_dagger", "r", 1.3]]}
const MYTH_BOSS_ARMS = {"moulder": [["w_staff", "r", 1.2]], "kalnagini": [["w_spear", "r", 1.3]], "pearl": [["w_spear", "r", 1.6]], "hawker": [["w_staff", "r", 1.4]],
	"andha": [["w_staff", "r", 1.5]], "meghdanob": [["w_club", "r", 1.7]], "jatadhari": [["w_spear", "r", 1.5]], "kupi": [["w_staff", "r", 1.2]],
	"kapalik": [["w_scythe", "r", 1.2]], "jhor": [["w_spear", "r", 1.5]], "chita": [["w_sword", "r", 1.6]], "jora": [["w_axe", "r", 2.0]],
	"lekhok": [["w_staff", "r", 1.4]], "mashan": [["w_sword", "r", 2.4]], "first": [["w_spear", "r", 1.7]]}
const FLYERS = ["babird", "crow", "eagle", "stormhawk", "hraesvelgr"]
const WEAPON_UP = {"sword": Vector3(0, 0.45, 0.9), "dagger": Vector3(0, 0.2, 1), "axe": Vector3(0, 0.75, 0.65), "mace": Vector3(0, 0.7, 0.7),
	"claw": Vector3(0, -0.35, 1), "spear": Vector3(0, 1, 0.25), "bow": Vector3(0, 1, 0.1), "wand": Vector3(0, 0.6, 0.8), "staff": Vector3(0, 1, 0.08)}
# floor material, floor tint, wall tint, fill light colour, brazier colour, river colour, dressing
# dressing: "" stone halls, "wild" snowfields and cliffs, "hall" timber longhall, "cave" rock
const LOOKS = {
	"town": ["earth", "8a7864", "a89880", "7484b0", "ff9440", "0c2a30"],
	"town2": ["snow", "b0bcd0", "9098a8", "7488b8", "ffa040", "1a3c58", "wild"],
	"town3": ["snow", "b89c6c", "c0a070", "b09070", "ffb040", "106058", "dunes"],
	"town4": ["earth", "6c7a50", "7c8468", "6a90a0", "ffb850", "1c4438"],
	"town5": ["flag", "806860", "887068", "907078", "ff6a28", "501000"],
	"saltshore": ["earth", "77766a", "8a8c88", "6c8cb8", "ff9440", "0e4a48"],
	"reedmire": ["earth", "5c6a4c", "6f7a62", "6a9a86", "c8e070", "1c4420"],
	"gallows": ["flag", "8a7a6c", "8a7868", "7a78a0", "ff7a30", "501808"],
	"cellar": ["flag", "68707a", "788088", "5c78b0", "70b0ff", "102840"],
	"barrows": ["earth", "7a7670", "9a948a", "7084b0", "90c8ff", "183848"],
	"thornwood": ["flag", "70705c", "847c68", "607898", "ff8c38", "203010"],
	"chapel": ["flag", "7c7c98", "8c88a8", "7874c0", "b478ff", "241048"],
	"keep": ["flag", "645c6c", "6c6478", "8070b0", "ff5838", "400a14"],
	"redroad": ["snow", "aab8cc", "8890a0", "6480b0", "ff8c38", "124060", "wild"],
	"indigo": ["snow", "b4bccc", "9098a8", "7488b8", "ffa040", "1a3c58", "wild"],
	"works": ["earth", "6c5a48", "7a7068", "64789c", "ff8028", "102838", "hall"],
	"hollow": ["earth", "6e7078", "787c88", "5c70a0", "ff9440", "0e2430", "cave"],
	"court": ["flag", "8a7c60", "8c8068", "908460", "ffc04c", "403008", "cave"],
	"shal": ["snow", "7c8ca4", "606878", "4c6488", "90d0ff", "0c2c44", "wild"],
	"well": ["snow", "8c94b4", "70748c", "6868a8", "80b8ff", "142860", "wild"],
	"haveli": ["flag", "58687c", "5c6878", "5878a8", "60e0c0", "0c4038", "hall"],
	"sinkhole": ["snow", "b09468", "b89870", "b08c68", "ffb040", "103830", "dunes"],
	"roots": ["earth", "5c6448", "6c7058", "608878", "b0e870", "143c28", "rot"],
	"steps": ["flag", "a89068", "c0a070", "a89078", "ffc050", "0c3438", "temple"],
	"grotto": ["flag", "9a8450", "b09458", "b09858", "ffd060", "0c4050", "vault"],
	"market": ["earth", "8c7c60", "a89470", "8c7c8c", "ff9038", "201408", "necro"],
	"ferry": ["snow", "70705c", "807860", "5c74a8", "70c8ff", "0c2850", "nile"],
	"sanctum": ["flag", "5c8078", "709488", "68a098", "50ffb0", "083828", "temple"],
	"throne": ["flag", "584870", "685878", "7868b0", "c060ff", "1c0838", "temple"],
	"cloudfoot": ["earth", "58703c", "788470", "8ca0b4", "ffb060", "1c3438", "moor"],
	"terraces": ["earth", "4c6434", "687060", "809890", "ffa850", "142c20", "moor"],
	"monastery": ["flag", "687068", "78807c", "7890a8", "ff9440", "102430", "abbey"],
	"lamphall": ["flag", "74644c", "84745c", "907860", "ffc860", "281808", "candle"],
	"gorge": ["earth", "606858", "707888", "6c80b8", "a0d0ff", "182c48", "moor"],
	"peaks": ["earth", "50685c", "687880", "7c98b8", "b0e0ff", "143040", "moor"],
	"shrine": ["earth", "585c40", "747060", "8878a0", "ff7040", "300c18", "circle"],
	"summit": ["earth", "484c58", "5c6478", "6878c0", "b0c0ff", "101c48", "moor"],
	"ashgate": ["flag", "8a807c", "9c908a", "c0a8a0", "ff7830", "501000", "ashfort"],
	"pyres": ["earth", "8c746c", "8c8280", "c8a090", "ff6820", "681800", "ash"],
	"river": ["earth", "8c8888", "969696", "b8b4b4", "ff8c38", "481000", "ash"],
	"ossuary": ["flag", "8c8474", "9c9484", "a09888", "ff9438", "401000", "bonehall"],
	"court5": ["flag", "7c6c8c", "8c7c9c", "a890c8", "d060ff", "300840", "runehall"],
	"chains": ["earth", "747480", "808090", "a8a8c8", "ff7038", "441000", "ash"],
	"ghat": ["earth", "8c6c60", "8c6c64", "c89078", "ff5818", "701800", "shore"],
	"last": ["flag", "786474", "806878", "b88898", "ff3848", "4c0810", "ash"],
}

# walls: tall and low cell meshes (name, how many). side: what stands along far walls (chance, model, turned to the wall?, size)
# floor: things lying about. cover: fills wall tops. forest: trees beyond the walls. fall: what drifts in the air
const DRESS = {
	"wild": {"walls": ["cell_rock", 3, "cell_rocklow", 2], "forest": ["pine", "pine_b"], "cover": "pine_b", "fall": "snow",
		"side": [[0.3, "pine", false, 0.95], [0.45, "runestone", true, 1.0], [0.52, "cairn", false, 1.0], [0.58, "ice", false, 0.8]],
		"floor": ["drift", "drift_b", "straw", "straw"]},
	"hall": {"walls": ["cell_log", 2, "cell_loglow", 2],
		"side": [[0.32, "post", true, 1.0], [0.44, "shields", true, 1.0], [0.54, "banner", true, 1.0], [0.62, "urns", false, 1.0]], "floor": ["slabs"]},
	"crypt": {"walls": ["cell_wall", 3, "cell_low", 2], "side": [[0.32, "post", true, 1.0], [0.46, "ice", false, 0.8], [0.56, "banner", true, 1.0], [0.62, "urns2", false, 1.0]], "floor": ["slabs", "bones"]},
	"cave": {"walls": ["cell_rock", 3, "cell_rocklow", 2], "side": [[0.14, "runestone", true, 1.0], [0.32, "ice", false, 0.9], [0.4, "cairn", false, 1.0], [0.5, "shields", true, 1.0], [0.55, "hoard", false, 0.75]], "floor": ["slabs", "slabs2"]},
	"dunes": {"walls": ["cell_wall", 3, "cell_low", 2], "fall": "sand", "side": [[0.2, "obelisk", true, 1.0], [0.34, "jars", false, 1.0], [0.46, "sarcophagus", true, 0.9], [0.56, "jackalstatue", true, 1.0]], "floor": ["sandheap", "sandheap", "bones"]},
	"nile": {"walls": ["cell_wall", 3, "cell_low", 2], "fall": "mist", "side": [[0.34, "reeds", false, 1.1], [0.44, "obelisk", true, 0.9], [0.56, "jars", false, 1.0], [0.62, "shiprib", true, 0.9]], "floor": ["sandheap", "reeds"]},
	"rot": {"walls": ["cell_moss", 3, "cell_mosslow", 2], "fall": "mist", "side": [[0.3, "reeds", false, 1.0], [0.55, "mushrooms", false, 1.8], [0.66, "lotus", false, 0.85]], "floor": ["mushrooms", "straw", "bones"]},
	"temple": {"walls": ["cell_wall", 3, "cell_low", 2], "side": [[0.36, "lotus", false, 1.0], [0.48, "jackalstatue", true, 1.0], [0.58, "sarcophagus", true, 0.9], [0.66, "jars", false, 1.0]], "floor": ["sandheap", "slabs"]},
	"vault": {"walls": ["cell_wall", 3, "cell_low", 2], "side": [[0.3, "hoard", false, 0.8], [0.45, "lotus", false, 0.9], [0.56, "jars", false, 1.1], [0.66, "sarcophagus", true, 0.9]], "floor": ["slabs", "slabs2"]},
	"necro": {"walls": ["cell_wall", 3, "cell_low", 2], "fall": "sand", "side": [[0.24, "sarcophagus", true, 1.0], [0.38, "jars", false, 1.0], [0.48, "jackalstatue", true, 0.9], [0.58, "obelisk", true, 0.8]], "floor": ["bones", "bones2", "sandheap"]},
	"moor": {"walls": ["cell_moss", 3, "cell_mosslow", 2], "forest": ["tree", "menhir"], "fall": "mist", "side": [[0.22, "menhir", true, 1.0], [0.34, "cross", true, 1.0], [0.44, "tree", false, 0.8], [0.54, "mushrooms", false, 1.4]], "floor": ["straw", "straw", "mushrooms", "tuft"]},
	"abbey": {"walls": ["cell_wall", 3, "cell_low", 2], "fall": "mist", "side": [[0.3, "cross", true, 1.0], [0.44, "column_b", false, 0.9], [0.54, "candles", false, 1.2], [0.62, "statue", true, 0.95]], "floor": ["slabs", "tuft", "straw"]},
	"candle": {"walls": ["cell_wall", 3, "cell_low", 2], "side": [[0.45, "candles", false, 1.5], [0.56, "cross", true, 0.9], [0.66, "banner", true, 1.0]], "floor": ["candles", "slabs"]},
	"circle": {"walls": ["cell_moss", 3, "cell_mosslow", 2], "forest": ["tree", "menhir_b"], "fall": "mist", "side": [[0.5, "menhir", true, 1.1], [0.62, "menhir_b", true, 1.1], [0.7, "candles", false, 1.0]], "floor": ["straw", "bones", "tuft"]},
	"ashfort": {"walls": ["cell_wall", 3, "cell_low", 2], "fall": "ember", "side": [[0.24, "swords", false, 1.0], [0.36, "banner", true, 1.0], [0.48, "shields", true, 1.0], [0.56, "statue", true, 0.95]], "floor": ["embers", "bones", "slabs"]},
	"ash": {"walls": ["cell_ash", 3, "cell_ashlow", 2], "forest": ["burnttree", "burnttree"], "fall": "ember", "side": [[0.24, "burnttree", false, 0.8], [0.4, "swords", false, 1.0], [0.5, "shields", true, 1.0]], "floor": ["embers", "embers", "bones"]},
	"shore": {"walls": ["cell_ash", 3, "cell_ashlow", 2], "forest": ["burnttree", "shiprib"], "fall": "ember", "side": [[0.34, "shiprib", true, 1.0], [0.48, "swords", false, 1.0], [0.58, "burnttree", false, 0.8]], "floor": ["embers", "bones", "bones2"]},
	"bonehall": {"walls": ["cell_wall", 3, "cell_low", 2], "side": [[0.3, "urns2", false, 1.1], [0.44, "swords", false, 0.9], [0.56, "sarcophagus", true, 0.9], [0.64, "candles", false, 1.2]], "floor": ["bones", "bones2"]},
	"runehall": {"walls": ["cell_wall", 3, "cell_low", 2], "side": [[0.34, "menhir_b", true, 1.1], [0.48, "candles", false, 1.3], [0.58, "post", true, 1.0], [0.66, "statue", true, 0.95]], "floor": ["slabs", "embers"]},
}

static func covers(world) -> bool:
	return world != null and (world.is_town or LOOKS.has(look_of(world)))

# what the ground sounds like underfoot
static func surface_of(world) -> String:
	var look = LOOKS.get(look_of(world), LOOKS.town)
	if look[0] == "flag": return "stone"
	if look[0] == "snow" and not (look.size() > 6 and look[6] in ["dunes", "nile"]): return "snow"
	return "soft"

# the background noise of the place
const AMBIENCE = {"saltshore": "water", "reedmire": "water", "barrows": "wind", "thornwood": "night", "town": "night", "town2": "wind", "town3": "water", "town4": "night", "town5": "wind"}
const AMBIENCE_BY_DRESSING = {"wild": "wind", "hall": "fire", "dunes": "wind", "nile": "water", "rot": "water", "necro": "wind",
	"moor": "wind", "abbey": "night", "candle": "fire", "circle": "night", "ashfort": "fire", "ash": "fire", "shore": "fire"}

static func ambience_of(world) -> String:
	var id = look_of(world)
	if AMBIENCE.has(id): return AMBIENCE[id]
	var look = LOOKS.get(id, LOOKS.town)
	return AMBIENCE_BY_DRESSING.get(look[6] if look.size() > 6 else "", "cave")

static func look_of(world) -> String:
	return world.area_id if world.is_town else world.area.get("look", world.area_id)

var quality := 2
var built = null          # the world the scenery belongs to
var camera: Camera3D
var env: Environment
var sun: DirectionalLight3D
var lantern: OmniLight3D
var scenery: Node3D
var actors := {}          # key -> Actor
var corpses := []
var fires := []           # OmniLight3D of braziers
var pool := {}            # immediate-mode shapes: kind -> [nodes, used]
var dyn: Node3D
var meshes := {}
var focus := Vector3.ZERO
var marker_shader: Shader
var flame_shader: Shader
var overlays := {}
var was_dodging := {}
var dressing := ""
var snow: CPUParticles3D

func _ready():
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05060a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.ssao_radius = 0.6
	env.ssao_intensity = 3.0
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -20, 0)
	sun.light_energy = 1.8
	sun.directional_shadow_max_distance = 70
	add_child(sun)
	lantern = OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.84, 0.66)
	lantern.light_energy = 3.0
	lantern.omni_range = 9.0
	add_child(lantern)
	camera = Camera3D.new()
	camera.fov = 20
	camera.near = 2.0
	camera.far = 140.0
	add_child(camera)
	dyn = Node3D.new()
	add_child(dyn)
	marker_shader = Shader.new()
	marker_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 color : source_color;
uniform float inner = 0.0;   // hole, as a share of the radius
uniform float fill = 1.0;    // strength of the middle
uniform float edge = 0.0;    // bright rim
uniform float from_a = 0.0;  // only the slice from_a .. from_a + span
uniform float span = 6.2832;
void fragment(){
	vec2 p = UV*2.0-1.0;
	float r = length(p);
	if (r > 1.0 || r < inner) discard;
	float a = mod(atan(p.y, p.x) - from_a, 6.2832);
	if (a > span) discard;
	float rim = smoothstep(0.88, 0.98, r) * edge;
	ALBEDO = color.rgb;
	ALPHA = clamp(color.a * fill + rim, 0.0, 1.0);
}
"""
	flame_shader = Shader.new()
	flame_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.55, 0.2);
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment(){
	float seed = NODE_POSITION_WORLD.x*7.3 + NODE_POSITION_WORLD.z*3.1;
	float y = 1.0-UV.y; float x = UV.x-0.5;
	float w = n(vec2(x*7.0+seed, y*5.0-TIME*4.0))*0.6 + n(vec2(x*15.0, y*11.0-TIME*7.0+seed))*0.4;
	x += (w-0.5)*0.35*y;
	float wide = 0.36*(1.0-pow(y,1.4))*smoothstep(0.0,0.22,y)+0.001;
	float a = smoothstep(1.0,0.1,abs(x)/wide) * smoothstep(1.0,0.45,y) * (0.45+w);
	ALBEDO = mix(color*0.8, vec3(1.0,0.85,0.55), clamp(a*(1.0-y)*0.9,0.0,1.0))*a*2.4;
}
"""
	apply_quality(quality)

func apply_quality(q: int):
	quality = q
	if env == null: return
	env.ssao_enabled = q >= 2
	env.glow_enabled = q >= 1
	sun.shadow_enabled = q >= 1
	var vp = get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if q >= 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_scale = 0.7 if q == 0 else 1.0

func at(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x * TILE, y, p.y * TILE)

func project(p: Vector2, y := 0.0) -> Vector2:
	return camera.unproject_position(at(p, y))

func mouse_world() -> Vector2:
	var m = get_viewport().get_mouse_position()
	var from = camera.project_ray_origin(m)
	var dir = camera.project_ray_normal(m)
	if abs(dir.y) < 0.001: return Vector2.ZERO
	var hit = from + dir * ((0.9 - from.y) / dir.y)  # aim at chest height
	return Vector2(hit.x, hit.z) / TILE

func clear():
	if scenery: scenery.queue_free()
	snow = null
	stands = {}
	stash_chest = null
	scenery = null
	built = null
	for a in actors.values(): a.queue_free()
	for c in corpses: c.queue_free()
	actors = {}
	corpses = []
	fires = []
	for k in pool:
		for n in pool[k][0]: n.visible = false
		pool[k][1] = 0

# ------------------------------------------------------------------ scenery
func prop_mesh(n: String, tints := {}) -> Mesh:
	var key = n + str(tints)
	if meshes.has(key): return meshes[key]
	if n.begins_with("f:"):
		var part = n.split(":")
		return Flora.mesh(part[1], part[2], part[3], int(part[4]))
	var scn = Actor.scene(n)
	var mi = _find_mesh(scn)
	var mesh: Mesh = mi.mesh.duplicate()
	var lib = M.all()
	for i in mesh.get_surface_count():
		var src = mesh.surface_get_material(i)
		var k: String = src.resource_name if src else ""
		if lib.has(k):
			var m = lib[k]
			if tints.has(k):
				m = m.duplicate()
				m.albedo_color = Color(tints[k])
			mesh.surface_set_material(i, m)
	scn.free()
	meshes[key] = mesh
	return mesh

func _find_mesh(n):
	if n is MeshInstance3D: return n
	for c in n.get_children():
		var f = _find_mesh(c)
		if f: return f
	return null

func _place(n: String, pos: Vector3, yaw := 0.0, s := 1.0, tints := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = prop_mesh(n, tints)
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	scenery.add_child(mi)
	return mi

func _flame(parent: Node3D, pos: Vector3, size: float, color: Color):
	var m := ShaderMaterial.new()
	m.shader = flame_shader
	m.set_shader_parameter("color", color)
	var q := QuadMesh.new()
	q.size = Vector2(size, size * 1.5)
	q.center_offset = Vector3(0, size * 0.55, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func _brazier(pos: Vector3, color: Color):
	_place("brazier", pos, randf() * TAU)
	_flame(scenery, pos + Vector3(0, 1.17, 0), 0.62, color)
	_flame(scenery, pos + Vector3(0.1, 1.17, 0.06), 0.42, color)
	var l := OmniLight3D.new()
	l.position = pos + Vector3(0, 1.8, 0)
	l.light_color = color
	l.light_energy = 3.6
	l.omni_range = 9.0
	l.omni_attenuation = 1.3
	l.set_meta("phase", randf() * 20.0)
	scenery.add_child(l)
	fires.append(l)

func _code(x, y, w) -> int:
	return w.grid[y * w.W + x] if x >= 0 and y >= 0 and x < w.W and y < w.H else 0

# ground one can see (walkable, or with something standing on it)
func _floor(x, y, w) -> bool:
	var c = _code(x, y, w)
	return c == 1 or c == 4

# anything that is not solid rock
func _open(x, y, w) -> bool:
	return _code(x, y, w) != 0

func build(world):
	clear()
	built = world
	scenery = Node3D.new()
	add_child(scenery)
	var look = LOOKS[look_of(world)]
	dressing = look[6] if look.size() > 6 else ""
	if look_of(world) == "haveli": dressing = "crypt"
	var dr: Dictionary = DRESS.get(dressing, {})
	env.ambient_light_color = Color(look[3])
	env.ambient_light_energy = 1.45
	sun.light_color = Color(look[3]).lightened(0.3)
	var grim = dressing in ["ash", "shore", "ashfort"]  # black things on black ground need more light
	env.ambient_light_energy = 2.1 if grim else 1.45
	sun.light_energy = 2.5 if grim else 1.8
	var biome: Dictionary = {} if world.is_town else Biomes.of(look_of(world))
	var under = Color(look[5])
	env.background_color = Color("05060a")
	if not biome.is_empty():
		var light: Array = biome.light
		env.ambient_light_color = Color(light[0])
		env.ambient_light_energy = light[1] * 0.74
		sun.light_color = Color(light[2])
		sun.light_energy = light[3] * 0.8
		if biome.out == "abyss": under = Color(biome.ground[4]).darkened(0.65)
		env.background_color = Color(biome.light[0]).darkened(0.93)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(world.grid)
	_ground(world, look, rng)
	_water(world, look)
	# the river of the dead, far below
	var river := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(world.W, world.H) * TILE * 2.0
	river.mesh = pm
	river.position = Vector3(world.W * 0.5 * TILE, -5.0, world.H * 0.5 * TILE)
	var rs := Shader.new()
	rs.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 color : source_color;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){
	vec2 p = (INV_VIEW_MATRIX*vec4(VERTEX,1.0)).xz*0.22;
	float a = n(p+vec2(TIME*0.12,0.0)+n(p*1.7-TIME*0.07)*1.8);
	ALBEDO = color*(0.04+0.4*pow(1.0-abs(a-0.5)*2.0, 6.0));
}
"""
	var rm := ShaderMaterial.new()
	rm.shader = rs
	rm.set_shader_parameter("color", under)
	river.material_override = rm
	scenery.add_child(river)
	# walls: tall behind the ground, low where they would hide it
	var tints = {"stone": look[2], "stone_dark": Color(look[2]).darkened(0.4).to_html(false)}
	var lists := {}
	var cover := []
	batch = {}
	var styles = {"rock": ["cell_rock", 3, "cell_rocklow", 2], "stone": ["cell_wall", 3, "cell_low", 2], "moss": ["cell_moss", 3, "cell_mosslow", 2],
		"ash": ["cell_ash", 3, "cell_ashlow", 2], "log": ["cell_log", 2, "cell_loglow", 2]}
	var grove = biome.get("out", "") == "grove"
	for y in world.H:
		for x in world.W:
			if _open(x, y, world): continue
			var near = false
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if _open(x + dx, y + dy, world): near = true
			if not near: continue
			var inside = (_open(x - 1, y, world) or _open(x - 2, y, world)) and (_open(x + 1, y, world) or _open(x + 2, y, world)) \
				and (_open(x, y - 1, world) or _open(x, y - 2, world)) and (_open(x, y + 1, world) or _open(x, y + 2, world))
			var front = _open(x - 1, y, world) or _open(x, y - 1, world) or _open(x - 1, y - 1, world)
			var low = front or inside
			if grove:  # a wood, not a wall
				var wall: Array = biome.wall
				for k in (1 if low else 2):
					if rng.randf() < 0.25: continue
					var q = Vector2(x + rng.randf(), y + rng.randf())
					_batch("f:%s:%s:%s:%d" % [wall[0], wall[1], wall[2], rng.randi() % 3], at(q), rng.randf() * TAU, rng.randf_range(0.3, 0.45) if low else rng.randf_range(0.8, 1.2))
				continue
			var w = styles.get(biome.get("out", ""), dr.get("walls", ["cell_wall", 3, "cell_low", 2]) if biome.is_empty() else styles.stone)
			var n = w[2] + str(rng.randi_range(0, w[3] - 1)) if low else w[0] + str(rng.randi_range(0, w[1] - 1))
			if inside: cover.append(Vector2i(x, y))
			var t = Transform3D(Basis(Vector3.UP, rng.randi_range(0, 3) * PI * 0.5), at(Vector2(x + 0.5, y + 0.5)))
			if not lists.has(n): lists[n] = []
			lists[n].append(t)
	for n in lists:
		# in chunks, so the camera can skip what it cannot see
		var chunks := {}
		for t in lists[n]:
			var key = Vector2i(int(t.origin.x / 14.0), int(t.origin.z / 14.0))
			if not chunks.has(key): chunks[key] = []
			chunks[key].append(t)
		for key in chunks:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = prop_mesh(n, tints)
			mm.instance_count = chunks[key].size()
			for i in chunks[key].size(): mm.set_instance_transform(i, chunks[key][i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			scenery.add_child(mmi)
	if dr.has("forest") and not grove and (biome.is_empty() or biome.out in ["moss", "ash"]): _forest(world, rng, dr.forest)
	for c in cover:
		if grove: continue
		if dr.has("cover"):
			if (c.x + c.y) % 3 == 0: _place(dr.cover, at(Vector2(c) + Vector2(0.5, 0.5), 0.25), rng.randf() * TAU, rng.randf_range(0.7, 0.95))
		elif dressing == "" and (c.x + c.y) % 2 == 0: _place("column_c" if (c.x % 4) < 2 else "column_b", at(Vector2(c) + Vector2(0.5, 0.5), 0.45), rng.randf() * TAU, 0.85)
	var fire = Color(look[4])
	var free = func(p: Vector2): return not world.solid(p)
	# things standing along the far walls, and litter on the ground
	for y in range(1, world.H - 1):
		for x in range(1, world.W - 1):
			if _code(x, y, world) != 1: continue
			var mid = Vector2(x + 0.5, y + 0.5)
			for side in [[Vector2i(0, -1), 0.0, x], [Vector2i(-1, 0), PI * 0.5, y]]:
				var d: Vector2i = side[0]
				if _open(x + d.x, y + d.y, world) or side[2] % 3 != 0: continue
				var yaw: float = side[1]
				var stand = at(mid + Vector2(d) * 0.2)
				var pick = rng.randf()
				if dressing != "": _north(dr, rng, stand, yaw)
				elif pick < 0.3: _batch("column" if rng.randf() < 0.55 else "column_b", stand, rng.randf() * TAU, 0.9)
				elif pick < 0.42: _batch("banner", at(mid + Vector2(d) * 0.38), yaw)
				elif pick < 0.50: _batch("urns" if rng.randf() < 0.5 else "urns2", stand, rng.randf() * TAU)
				elif pick < 0.55: _batch("statue", stand, yaw * 0.7, 0.95)
			if rng.randf() > 0.085: continue
			var q = mid + Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35))
			var pick = rng.randf()
			var turn = rng.randf() * TAU
			if dressing != "" and pick < 0.75:
				if pick < (0.75 if dressing in ["wild", "moor"] else 0.45):
					_batch(dr.floor[rng.randi_range(0, dr.floor.size() - 1)], at(q), turn, rng.randf_range(0.6, 1.0))
			elif pick < 0.3: _batch("slabs" if rng.randf() < 0.5 else "slabs2", at(q), turn)
			elif pick < 0.75: _batch("tuft", at(q), turn, rng.randf_range(0.5, 1.0))
			elif pick < 0.84 and not world.is_town: _batch("bones" if rng.randf() < 0.5 else "bones2", at(q), turn, 0.8)
			elif pick < 0.92 and not _floor(x - 1, y, world): _batch("rubble" if rng.randf() < 0.5 else "rubble2", at(q), turn, 0.75)
	# firelight in each region, against its edges
	if not world.is_town:
		for site in world.sites:
			var from = Vector2(site) + Vector2(0.5, 0.5)
			var first = rng.randi_range(0, 7)
			var lit = 0
			for i in 8:
				var dir = Vector2.from_angle((first + i * 3) * TAU / 8)
				var d = 2.0
				while d < 16.0 and free.call(from + dir * d): d += 0.5
				if d < 16.0 and free.call(from + dir * (d - 0.8)):
					_brazier(at(from + dir * (d - 0.8)), fire)
					lit += 1
					if lit == 3: break
		var r: Rect2i = world.rooms.back()  # the lair
		var head = at(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 1.2))
		match look_of(world):
			"well": _place("well", head, 0.0, 1.25)
			"court", "grotto":
				for k in [-1.6, 0.0, 1.6]: _place("hoard", head + Vector3(k, 0, 0.1 * abs(k)), rng.randf() * TAU, 1.3 if k == 0.0 else 1.0)
			"throne", "sanctum":
				_place("sarcophagus", head, 0.0, 1.3)
				for k in [-1.7, 1.7]: _place("jackalstatue", head + Vector3(k, 0, 0.3), 0.0, 1.2)
			"shrine", "summit":
				for i in 5: _place("menhir" if i % 2 else "menhir_b", head + Vector3((i - 2) * 1.3, 0, 0.14 * (i - 2) * (i - 2)), (i - 2) * -0.25, 1.2)
			"chains", "last":
				for k in [-1.4, 0.0, 1.4]: _place("swords", head + Vector3(k, 0, 0.2), rng.randf() * TAU, 1.4)
			_: _place("altar", head, 0.0)
		for i in [-1, 1]: _brazier(at(Vector2(r.position.x + r.size.x * 0.5 + i * 2.6, r.position.y + 1.4)), fire)
	_terrain(world)
	if not biome.is_empty(): _cover(world, biome, rng)
	_flush_batch()
	var air: String = dr.get("fall", "") if biome.is_empty() else biome.air
	if air != "": _weather(air)
	if world.is_town:
		for f in Hubs.LAYOUTS[world.area_id].fires: _brazier(at(Vector2(f[0], f[1])), fire)

# scenery that repeats is drawn in batches, a patch of ground at a time,
# so large areas stay quick
var batch := {}
func _batch(n: String, pos: Vector3, yaw := 0.0, s := 1.0):
	var key = [n, floori(pos.x / 14.0), floori(pos.z / 14.0)]
	if not batch.has(key): batch[key] = []
	batch[key].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), pos))

func _flush_batch():
	for key in batch:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = prop_mesh(key[0])
		mm.instance_count = batch[key].size()
		for i in batch[key].size(): mm.set_instance_transform(i, batch[key][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if key[0].begins_with("f:") and key[0].split(":")[1] in SMALL: mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scenery.add_child(mmi)
	batch = {}

const SMALL = ["grass", "reed", "fern", "tendril", "flower", "leaf", "pebble", "mound", "shard", "shroom", "skull", "candle"]

# the area's own ground cover, growing in drifts
func _cover(world, biome: Dictionary, rng: RandomNumberGenerator):
	var k := 0
	for small in biome.small:
		var noise := FastNoiseLite.new()
		noise.seed = rng.randi()
		noise.frequency = 0.11
		var thick: float = small[2]
		var name = "f:%s:%s:%s:" % [small[0], small[1], small[1]]
		for y in range(1, world.H - 1):
			for x in range(1, world.W - 1):
				if _code(x, y, world) != 1 or Vector2i(x, y) in world.decks: continue
				var drift = noise.get_noise_2d(x, y)
				if rng.randf() > thick * (2.4 if drift > 0.08 else 0.12): continue
				var q = Vector2(x + rng.randf(), y + rng.randf())
				if _code(int(q.x), int(q.y), world) != 1: continue
				_batch(name + str(rng.randi() % 3), at(q), rng.randf() * TAU, rng.randf_range(0.7, 1.25))

# waypoints, checkpoints and chests
const PROP_MODELS = {"waypoint": ["waypoint", "waypoint"], "checkpoint": ["checkpoint", "checkpoint"],
	"chest": ["chest_shut", "chest_open"], "rare_chest": ["rare_chest_shut", "rare_chest_open"], "vault_chest": ["rare_chest_shut", "rare_chest_open"]}
var stands := {}  # prop index -> node
var stash_chest: MeshInstance3D

# one chest, moved into whichever hub you are in
func _hub_stash():
	if stash_chest == null or not is_instance_valid(stash_chest):
		stash_chest = MeshInstance3D.new()
		stash_chest.mesh = prop_mesh("rare_chest_shut")
		stash_chest.position = at(Hubs.STASH)
		stash_chest.scale = Vector3.ONE * 1.35
		scenery.add_child(stash_chest)

func _stand(i: int, l: Dictionary, world):
	var names = PROP_MODELS[l.kind]
	var n: String = names[1 if l.used else 0]
	if not stands.has(i):
		var mi := MeshInstance3D.new()
		mi.position = at(l.pos)
		if l.kind.ends_with("chest"): mi.scale = Vector3.ONE * {"chest": 1.0, "rare_chest": 1.25, "vault_chest": 1.55}[l.kind]
		scenery.add_child(mi)
		stands[i] = mi
	var node = stands[i]
	if node.get_meta("model", "") != n:
		node.mesh = prop_mesh(n)
		node.set_meta("model", n)
	var near = l.pos.distance_to(world.local.pos) < 22.0
	if not near: return
	var t = world.time
	match l.kind:
		"vault_chest":
			if not l.used:
				mark(l.pos, 1.4 + 0.06 * sin(t * 2.5), Color(0.7, 0.4, 1.0, 0.6), 0.86)
				orb(at(l.pos, 2.0 + sin(t * 2) * 0.12), 0.16, Color(0.65, 0.3, 1.0), 2.0)
				lamp(at(l.pos, 1.8), Color(0.7, 0.45, 1.0), 2.4, 6.0)
		"waypoint":
			mark(l.pos, 1.3 + 0.05 * sin(t * 2), Color(0.3, 0.7, 1.0, 0.6), 0.85)
			orb(at(l.pos, 1.9 + sin(t * 2) * 0.12), 0.18, Color(0.2, 0.55, 1.0), 1.8)
			lamp(at(l.pos, 1.8), Color(0.35, 0.65, 1.0), 2.0, 5.5)
		"checkpoint":
			if l.used:
				orb(at(l.pos, 1.75 + sin(t * 2.5 + i) * 0.07), 0.13, Color(0.3, 0.7, 1.0), 3.0)
				lamp(at(l.pos, 1.7), Color(0.4, 0.7, 1.0), 1.8, 4.5)
			else:
				mark(l.pos, 0.75, Color(0.6, 0.65, 0.75, 0.25), 0.82)
		"rare_chest":
			if not l.used:
				mark(l.pos, 0.95 + 0.06 * sin(t * 3), Color(1.0, 0.75, 0.2, 0.55), 0.8)
				for k in 3:
					var a = t * 1.3 + k * TAU / 3
					orb(at(l.pos, 0.75 + 0.25 * sin(t * 2 + k)) + Vector3(cos(a), 0, sin(a)) * 0.6, 0.035, Color(1.0, 0.85, 0.35), 3.0)
				lamp(at(l.pos, 1.3), Color(1.0, 0.75, 0.3), 1.6, 4.0)

const Terrain = preload("res://scripts/terrain.gd")
const Hubs = preload("res://scripts/hubs.gd")

static func _theme(world):
	return Hubs.THEMES.get(world.area_id) if world.is_town else Terrain.THEMES.get(look_of(world))

# the ground: patches of another colour, worn ways, darker by the water
func _ground(world, look, rng: RandomNumberGenerator):
	var theme = _theme(world)
	var patch = Color(theme[3]) if theme else Color.WHITE
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.085
	var worn := {}  # corner -> 0..1
	for line in world.paths:
		for i in line.size() - 1:
			for k in 4:
				var p: Vector2 = line[i].lerp(line[i + 1], k / 4.0)
				for y in range(int(p.y) - 2, int(p.y) + 4):
					for x in range(int(p.x) - 2, int(p.x) + 4):
						var near = clampf(1.6 - Vector2(x, y).distance_to(p) * 0.65, 0.0, 1.0)
						if near > worn.get(Vector2i(x, y), 0.0): worn[Vector2i(x, y)] = near
	var shade := {}
	var biome: Dictionary = {} if world.is_town else Biomes.of(look_of(world))
	var own = not biome.is_empty()
	var grove = own and biome.out == "grove"
	var colour = func(x: int, y: int) -> Color:
		var key = Vector2i(x, y)
		if shade.has(key): return shade[key]
		var c = Color(0.8, 0.8, 0.8)
		if own:  # the shader does the colouring; only light and shade here
			c = Color(0.85, 0.85, 0.85).lerp(Color(1.0, 0.97, 0.9), worn.get(key, 0.0))
			var damp = 0
			for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
				var code = _code(x + d.x, y + d.y, world)
				if code == 2 or code == 3: damp += 1
				elif code == 0: damp += 1
			c = c.darkened(0.1 * damp)
			shade[key] = c
			return c
		var n = smoothstep(0.02, 0.38, noise.get_noise_2d(x, y))
		c = c.lerp(Color(patch.r * 0.72, patch.g * 0.72, patch.b * 0.72), n)
		c = c.lerp(Color(0.55, 0.52, 0.5), smoothstep(0.1, 0.45, noise.get_noise_2d(x + 300, y - 170)) * 0.7)
		c = c.lerp(Color(1.0, 0.9, 0.74), worn.get(key, 0.0) * 0.8)
		var wet = 0
		for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			var code = _code(x + d.x, y + d.y, world)
			if code == 2 or code == 3: wet += 1
		if wet > 0: c = c.darkened(0.22 + 0.08 * wet)
		shade[key] = c
		return c
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in world.H:
		for x in world.W:
			if not _floor(x, y, world):
				# under a wood the ground carries on beneath the trees
				if not grove or _code(x, y, world) != 0 or not (_open(x - 2, y, world) or _open(x + 2, y, world) or _open(x, y - 2, world) or _open(x, y + 2, world) or _open(x - 1, y - 1, world) or _open(x + 1, y + 1, world)): continue
			var c = [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x + 1, y + 1), Vector2i(x, y + 1)]
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_tangent(Plane(1, 0, 0, 1))
				st.set_uv(Vector2(c[i]) * TILE)
				st.set_color(colour.call(c[i].x, c[i].y))
				st.add_vertex(Vector3(c[i].x, 0, c[i].y) * TILE)
	var ground := MeshInstance3D.new()
	ground.mesh = st.commit()
	if own:
		ground.material_override = _ground_material(biome.ground)
		scenery.add_child(ground)
		return
	var gm: StandardMaterial3D = M.all()[look[0]].duplicate()
	gm.albedo_color = Color(look[1]).lightened(0.12)
	gm.vertex_color_use_as_albedo = true
	gm.uv1_scale = Vector3.ONE * (0.28 if look[0] == "flag" else 0.16 if look[0] == "snow" else 0.22)
	ground.material_override = gm
	scenery.add_child(ground)

const GROUND_SHADER = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D detail : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 base_a : source_color;
uniform vec3 base_b : source_color;
uniform vec3 accent : source_color;
uniform float glow = 0.0;
uniform float tile_scale = 0.2;
uniform int pattern = 0;
varying vec2 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
vec2 h2(vec2 p){return vec2(h(p), h(p+vec2(19.7,7.3)));}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return n(p)*0.55+n(p*2.1)*0.3+n(p*4.3)*0.15;}
// distance to the nearest edge between scattered cells, and that cell's number
vec2 cells(vec2 p){
	vec2 i=floor(p), f=fract(p); float a=8.0, b=8.0, id=0.0;
	for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){
		vec2 g=vec2(float(x),float(y)); float d=length(g+h2(i+g)*0.8+0.1-f);
		if(d<a){b=a;a=d;id=h(i+g);} else if(d<b){b=d;}
	}
	return vec2(b-a,id);
}
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
	vec2 p = wp;
	float big = fbm(p*0.09);
	vec3 c = mix(base_a, base_b, smoothstep(0.38,0.62,big));
	float mark = 0.0;
	float rough = 0.9;
	if (pattern == 0) { c = mix(c, base_b*0.7, smoothstep(0.55,0.75,fbm(p*0.35+11.0))*0.6); mark = step(0.93, n(p*5.0))*0.5; }
	else if (pattern == 1) { vec2 v = cells(p*0.55+fbm(p*0.6)*0.7); float line = 1.0-smoothstep(0.02,0.1,v.x); c *= 0.85+0.3*v.y; mark = line*smoothstep(0.3,0.7,fbm(p*0.13+4.0)+0.1); c = mix(c, base_b*0.5, line); }
	else if (pattern == 2) { vec2 q = p/2.4; vec2 i = floor(q), f = fract(q); float grout = 1.0-step(0.035,min(min(f.x,1.0-f.x),min(f.y,1.0-f.y))); c *= 0.82+0.36*h(i); c = mix(c, base_b*0.4, grout); mark = grout*smoothstep(0.5,0.75,fbm(p*0.3)); }
	else if (pattern == 3) { float w = sin((p.x*0.8+p.y*0.5)*3.2 + fbm(p*0.4)*6.0); c = mix(c*0.82, c*1.18, smoothstep(-0.4,0.8,w)); mark = step(0.94, n(p*3.5))*step(0.5,n(p*0.3)); }
	else if (pattern == 4) { float v = abs(fbm(p*0.22+fbm(p*0.5)*0.6)-0.5); float v2 = abs(fbm(p*0.5+7.0)-0.5); mark = max(1.0-smoothstep(0.0,0.025,v), (1.0-smoothstep(0.0,0.012,v2))*0.5); c = mix(c, base_b*0.6, 1.0-smoothstep(0.0,0.09,v)); }
	else if (pattern == 5) { float s = n(p*vec2(9.0,3.0)+fbm(p)*3.0); c *= 0.72+0.56*s; c = mix(c, base_b*0.75, smoothstep(0.55,0.7,fbm(p*0.3+3.0))); mark = step(0.965, n(p*6.0))*step(0.55,n(p*0.22)); }
	else if (pattern == 6) { vec2 r = vec2(1.0,1.732); vec2 q = p*0.75; vec2 a = mod(q,r)-r*0.5, b = mod(q-r*0.5,r)-r*0.5; vec2 g = dot(a,a)<dot(b,b)?a:b; vec2 id = q-g; float e = 0.5-max(abs(g.x), dot(abs(g), normalize(r))); float grout = 1.0-smoothstep(0.02,0.055,e); c *= 0.75+0.5*h(floor(id*3.0)); c = mix(c, base_b*0.35, grout); mark = grout*smoothstep(0.52,0.72,fbm(p*0.18+2.0)); }
	else if (pattern == 7) { float row = floor(p.y*1.6); float x = p.x*0.45+h(vec2(row,1.0)); vec2 f = vec2(fract(x), fract(p.y*1.6)); c *= 0.7+0.55*h(vec2(floor(x),row)); c *= 0.9+0.2*n(vec2(p.x*2.0,p.y*18.0)); float gap = max(1.0-step(0.06,f.y), 1.0-step(0.012,f.x)); c = mix(c, accent*0.5, gap); }
	else if (pattern == 8) { vec2 v = cells(p*0.28+fbm(p*0.5)*0.5); mark = (1.0-smoothstep(0.0,0.035,v.x))*0.8; c = mix(c, base_a*1.15, smoothstep(0.5,0.8,fbm(p*0.7))); rough = mix(0.35,0.8,smoothstep(0.4,0.6,big)); }
	else if (pattern == 9) { float w = fbm(p*0.2+5.0); float wet = smoothstep(0.52,0.56,w); c *= 0.8+0.4*n(p*3.0); c = mix(c, accent*(0.8+0.3*sin(p.x*3.0+TIME)*sin(p.y*2.0-TIME*0.7)), wet); rough = mix(0.9,0.15,wet); mark = (smoothstep(0.50,0.52,w)-wet)*0.6; }
	else if (pattern == 10) { vec2 i = floor(p/7.0); vec2 f = p-(i+0.5)*7.0-(h2(i)-0.5)*2.0; float d = length(f); float ring = (1.0-smoothstep(0.03,0.09,abs(d-2.4))) + (1.0-smoothstep(0.02,0.07,abs(d-1.7))); float ticks = step(0.55,h(vec2(floor(atan(f.y,f.x)*5.0),i.x+i.y*7.0)))*step(1.8,d)*step(d,2.3); mark = clamp(ring+ticks,0.0,1.0)*step(0.45,h(i+3.0)); vec2 v = cells(p*0.6); c *= 0.8+0.35*v.y; c = mix(c, base_b*0.5, 1.0-smoothstep(0.01,0.06,v.x)); }
	else { vec2 q = mat2(vec2(0.707,0.707),vec2(-0.707,0.707))*p/1.7; vec2 i = floor(q), f = fract(q); float odd = mod(i.x+i.y,2.0); c = mix(base_a, base_b, odd)*(0.9+0.2*fbm(p*1.3+odd*9.0)); float edge = 1.0-step(0.025,min(min(f.x,1.0-f.x),min(f.y,1.0-f.y))); mark = edge*0.8; rough = 0.45; }
	vec3 grain = texture(detail, p*tile_scale).rgb;
	float lum = dot(grain, vec3(0.33));
	float average = dot(textureLod(detail, vec2(0.5), 12.0).rgb, vec3(0.33));
	c *= clamp(1.0+(lum-average)*1.4, 0.55, 1.5);
	ALBEDO = mix(c, accent, clamp(mark,0.0,1.0)*(glow > 0.0 ? 0.7 : 0.85))*COLOR.rgb;
	EMISSION = accent*clamp(mark,0.0,1.0)*glow*(0.75+0.25*sin(TIME*1.5+p.x*0.4+p.y*0.3));
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
"""
var ground_shader: Shader

func _ground_material(g: Array) -> ShaderMaterial:
	if ground_shader == null:
		ground_shader = Shader.new()
		ground_shader.code = GROUND_SHADER
	var m := ShaderMaterial.new()
	m.shader = ground_shader
	m.set_shader_parameter("pattern", g[0])
	m.set_shader_parameter("detail", M.tex(g[1] + "_c"))
	m.set_shader_parameter("tile_scale", 0.28 if g[1] == "flag" else 0.16 if g[1] == "snow" else 0.22)
	m.set_shader_parameter("base_a", Color(g[2]))
	m.set_shader_parameter("base_b", Color(g[3]))
	m.set_shader_parameter("accent", Color(g[4]))
	m.set_shader_parameter("glow", g[5])
	return m

const WATER_SHADER = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 deep : source_color;
uniform vec3 foam : source_color;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){
	vec2 p = (INV_VIEW_MATRIX*vec4(VERTEX,1.0)).xz*0.8;
	float a = n(p+vec2(TIME*0.25,TIME*0.1)+n(p*1.9-TIME*0.2)*1.4);
	float b = n(p*2.3-vec2(TIME*0.18,0.0));
	ALBEDO = mix(deep*(0.75+0.35*b), foam, pow(1.0-abs(a-0.5)*2.0, 9.0)*0.8);
}
"""

# water and lava surfaces, and the faces of the banks and drops
func _water(world, look):
	var theme = _theme(world)
	if theme == null: return
	var around: String = "" if world.is_town else Biomes.of(look_of(world)).get("out", "")
	var molten = around == "lava" or (around != "sea" and theme[0] in ["lava", "pits"])
	var wet := SurfaceTool.new()
	wet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bank := SurfaceTool.new()
	bank.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_wet = false
	var any_bank = false
	var sides = [[Vector2i(1, 0), Vector2(1, 0), Vector2(1, 1)], [Vector2i(-1, 0), Vector2(0, 1), Vector2(0, 0)],
		[Vector2i(0, 1), Vector2(1, 1), Vector2(0, 1)], [Vector2i(0, -1), Vector2(0, 0), Vector2(1, 0)]]
	for y in world.H:
		for x in world.W:
			var code = _code(x, y, world)
			if code == 2:
				any_wet = true
				var c = [Vector3(x, 0, y), Vector3(x + 1, 0, y), Vector3(x + 1, 0, y + 1), Vector3(x, 0, y + 1)]
				for i in [0, 1, 2, 0, 2, 3]:
					wet.set_normal(Vector3.UP)
					wet.add_vertex(c[i] * TILE + Vector3(0, -0.22, 0))
			if code != 1 and code != 4: continue
			for side in sides:
				var next = _code(x + side[0].x, y + side[0].y, world)
				if next != 2 and next != 3: continue
				any_bank = true
				var a = Vector2(x, y) + side[1]
				var b = Vector2(x, y) + side[2]
				var down = -0.45 if next == 2 else -5.0
				var quad = [at(a), at(b), at(b, down), at(a, down)]
				var out = Vector3(side[0].x, 0, side[0].y)
				for i in [0, 1, 2, 0, 2, 3]:
					bank.set_normal(out)
					bank.set_uv(Vector2((a.x + a.y if i in [0, 3] else b.x + b.y) * TILE, -quad[i].y))
					bank.set_tangent(Plane(out.cross(Vector3.UP), 1))
					bank.add_vertex(quad[i])
	if any_wet:
		var mi := MeshInstance3D.new()
		mi.mesh = wet.commit()
		var sh := Shader.new()
		sh.code = WATER_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		var tone = Color(look[5])
		m.set_shader_parameter("deep", Color(1.0, 0.22, 0.02) if molten else tone.lightened(0.04))
		m.set_shader_parameter("foam", Color(1.0, 0.85, 0.3) if molten else tone.lightened(0.45))
		mi.material_override = m
		scenery.add_child(mi)
	if any_bank:
		var mi := MeshInstance3D.new()
		mi.mesh = bank.commit()
		var m: StandardMaterial3D = M.all()["rock"].duplicate()
		m.albedo_color = Color(look[2]).darkened(0.25)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.uv1_scale = Vector3.ONE * 0.5
		mi.material_override = m
		scenery.add_child(mi)

# the terrain pieces laid down when the map was made
func _terrain(world):
	for d in world.decor:
		var p = Vector2(d[1], d[2])
		var y = -0.2 if d[0] == "lilypads" else 0.0
		_batch(d[0], at(p, y), d[3], d[4])
		if d[0] == "campfire":
			_flame(scenery, at(p, 0.05), 0.55, Color("ff8a30"))
			_fire_light(at(p, 1.2), Color("ff9040"))
		elif d[0] == "great_pyre":
			_flame(scenery, at(p, 1.0 * d[4]), 1.5 * d[4], Color("ff7a28"))
			_fire_light(at(p, 2.0), Color("ff7028"))
		elif d[0] == "crystals" and d[4] > 1.2:
			_fire_light(at(p, 1.6), Color("60a8ff"))
	# stones along the water's edge, to break up the straight banks
	for y in range(1, world.H - 1):
		for x in range(1, world.W - 1):
			if _code(x, y, world) != 1 or Vector2i(x, y) in world.decks: continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var next = _code(x + d.x, y + d.y, world)
				if (next == 2 or next == 3) and posmod(x * 7 + y * 13 + d.x * 3 + d.y, 5) < 2:
					var p = Vector2(x, y) + Vector2(0.5, 0.5) + Vector2(d) * 0.48
					_batch("rubble" if (x + y) % 2 else "rubble2", at(p, -0.05), (x * 3 + y) * 1.3, 0.35 + 0.04 * ((x + y * 5) % 4))
	for q in world.decks:
		_batch("plank", at(Vector2(q) + Vector2(0.5, 0.5), 0.02), 0.0, TILE)
		if (q.x + q.y) % 2 == 0:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _code(q.x + d.x, q.y + d.y, world) == 2:
					_batch("bridge_post", at(Vector2(q) + Vector2(0.5, 0.5) + Vector2(d) * 0.42))
	if world.landmark != null:  # so it can be seen from a distance
		var l := OmniLight3D.new()
		l.position = at(world.landmark, 4.5)
		l.light_color = Color(LOOKS[look_of(world)][4]).lightened(0.35)
		l.light_energy = 2.6
		l.omni_range = 12.0
		scenery.add_child(l)

func _fire_light(pos: Vector3, color: Color):
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = 3.0
	l.omni_range = 7.0
	l.set_meta("phase", randf() * 20.0)
	scenery.add_child(l)
	fires.append(l)

# something standing along a far wall
func _north(dr: Dictionary, rng: RandomNumberGenerator, stand: Vector3, yaw: float):
	var pick = rng.randf()
	for e in dr.side:
		if pick < e[0]:
			var n = e[1]
			if n == "pine" and rng.randf() > 0.6: n = "pine_b"
			if n == "runestone" and rng.randf() > 0.5: n = "runestone_b"
			_batch(n, stand, yaw + rng.randf_range(-0.2, 0.2) if e[2] else rng.randf() * TAU, e[3] * rng.randf_range(0.9, 1.08))
			return

# trees or stones on the high ground beyond the walls, never where they would hide the path
func _forest(world, rng: RandomNumberGenerator, kinds: Array):
	var lists := [[], []]
	for y in range(-3, world.H + 3):
		for x in range(-3, world.W + 3):
			if rng.randf() > 0.13: continue
			var ok = true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if _open(x + dx, y + dy, world): ok = false
			if not ok: continue
			var close = false
			for d in range(2, 5):
				if _open(x - d, y - d, world) or _open(x - d, y - d + 1, world) or _open(x - d + 1, y - d, world): ok = false
				if _open(x - d, y, world) or _open(x, y - d, world) or _open(x + d, y, world) or _open(x, y + d, world): close = true
			if not ok or not close: continue
			var basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.05))
			lists[0 if rng.randf() < 0.6 else 1].append(Transform3D(basis, at(Vector2(x + rng.randf(), y + rng.randf()), 0.5)))
	for k in 2:
		var chunks := {}
		for t in lists[k]:
			var key = Vector2i(floori(t.origin.x / 14.0), floori(t.origin.z / 14.0))
			if not chunks.has(key): chunks[key] = []
			chunks[key].append(t)
		for key in chunks:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = prop_mesh(kinds[k])
			mm.instance_count = chunks[key].size()
			for i in chunks[key].size(): mm.set_instance_transform(i, chunks[key][i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			scenery.add_child(mmi)

# what drifts in the air: [size, colour, how many, direction, speed, height]
const WEATHER = {"snow": [0.045, "d8e6ff", 600, Vector3(0.3, -1, 0.1), 1.5, 6.0], "sand": [0.025, "d8b878", 350, Vector3(1, -0.12, 0.4), 3.5, 1.6],
	"ember": [0.035, "ff7a20", 260, Vector3(0.2, 1, 0.1), 0.7, 0.4], "mist": [1.6, "a8c0c810", 70, Vector3(1, 0, 0.3), 0.35, 0.7],
	"leaf": [0.07, "d89038", 140, Vector3(0.7, -0.5, 0.3), 1.1, 3.5], "spark": [0.028, "ffe8b0", 160, Vector3(0.1, 1, 0.1), 0.35, 0.3],
	"firefly": [0.04, "d8ff70", 90, Vector3(1, 0.1, 0.5), 0.3, 1.0], "rain": [0.012, "a8c8ffa0", 900, Vector3(0.15, -1, 0.05), 11.0, 7.0],
	"bubble": [0.05, "c0f0ff80", 110, Vector3(0, 1, 0), 0.5, 0.2], "ash": [0.035, "b8b0a8", 320, Vector3(0.4, -0.5, 0.2), 0.8, 4.0]}

func _weather(kind: String):
	var k = WEATHER[kind]
	snow = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(k[0], k[0] * (0.45 if kind == "mist" else 22.0 if kind == "rain" else 1.0))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(k[1])
	if Color(k[1]).a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if kind == "mist":  # a soft round puff
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.gradient = Gradient.new()
		g.gradient.set_color(0, Color(1, 1, 1, 1))
		g.gradient.set_color(1, Color(1, 1, 1, 0))
		m.albedo_texture = g
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	snow.mesh = q
	snow.amount = k[2]
	snow.lifetime = 5.0
	snow.preprocess = 5.0
	snow.local_coords = false
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(14, 0.5, 14)
	snow.direction = k[3]
	snow.spread = 8.0
	snow.gravity = Vector3.ZERO
	snow.initial_velocity_min = k[4] * 0.7
	snow.initial_velocity_max = k[4] * 1.2
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.set_meta("height", k[5])
	scenery.add_child(snow)

# ------------------------------------------------------------------ immediate shapes
func _take(kind: String, make: Callable) -> Node3D:
	if not pool.has(kind): pool[kind] = [[], 0]
	var p = pool[kind]
	if p[1] >= p[0].size():
		var n = make.call()
		dyn.add_child(n)
		p[0].append(n)
	var n = p[0][p[1]]
	p[1] += 1
	n.visible = true
	return n

func _new_marker():
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = marker_shader
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# a flat circle, ring or slice on the ground, radius in tiles
func mark(p: Vector2, radius: float, color: Color, inner := 0.0, fill := 1.0, edge := 0.0, from := 0.0, span := TAU, lift := 0.04):
	var n = _take("mark", _new_marker)
	n.position = at(p, lift + pool.mark[1] * 0.0003)
	n.scale = Vector3(radius * TILE, 1, radius * TILE)
	var m = n.material_override
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("inner", inner)
	m.set_shader_parameter("fill", fill)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("from_a", fposmod(from, TAU))
	m.set_shader_parameter("span", span)

var glows := {}
func glow_mat(c: Color, e := 2.5) -> StandardMaterial3D:
	var key = c.to_html() + str(e)
	if not glows.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(c.r * e, c.g * e, c.b * e, c.a)
		if c.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glows[key] = m
	return glows[key]

var unit_ball: SphereMesh
var unit_box: BoxMesh
func _new_shape(mesh):
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func orb(pos: Vector3, r: float, c: Color, e := 2.5, stretch := Vector3.ONE, facing := 0.0):
	if unit_ball == null:
		unit_ball = SphereMesh.new()
		unit_ball.radius = 1.0; unit_ball.height = 2.0; unit_ball.radial_segments = 10; unit_ball.rings = 5
	var n = _take("orb", func(): return _new_shape(unit_ball))
	n.position = pos
	n.rotation = Vector3(0, facing, 0)
	n.scale = stretch * r
	n.material_override = glow_mat(c, e)

func line(a: Vector3, b: Vector3, w: float, c: Color):
	if unit_box == null:
		unit_box = BoxMesh.new()
		unit_box.size = Vector3.ONE
	if a.distance_to(b) < 0.01: return
	var n = _take("line", func(): return _new_shape(unit_box))
	var z = (b - a).normalized()
	var x = z.cross(Vector3.UP).normalized() if abs(z.y) < 0.99 else Vector3.RIGHT
	n.transform = Transform3D(Basis(x * w, x.cross(z) * w, z * a.distance_to(b)), (a + b) * 0.5)
	n.material_override = glow_mat(c)

func lamp(pos: Vector3, c: Color, e: float, rng_: float):
	if quality == 0 and pool.has("lamp") and pool.lamp[1] >= 6: return
	if pool.has("lamp") and pool.lamp[1] >= 16: return
	var n = _take("lamp", func(): return OmniLight3D.new())
	n.position = pos
	n.light_color = c
	n.light_energy = e
	n.omni_range = rng_

# ------------------------------------------------------------------ characters
func _overlay(key: String, c: Color) -> Material:
	if not overlays.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = c
		overlays[key] = m
	return overlays[key]

# the order of blows each weapon strikes in
const COMBOS = {"sword": ["slash", "back", "chop"], "axe": ["slash", "back", "chop"], "mace": ["slash", "back", "chop"],
	"dagger": ["slash", "back", "thrust"], "claw": ["slash", "back", "cross"], "spear": ["thrust", "thrust", "slash"],
	"wand": ["cast"], "staff": ["cast", "cast", "castup"], "bow": ["bow"]}
const HOLD = {"w_club": "mace", "w_scythe": "staff", "w_shield": "", "w_shield_old": ""}

func _actor(key, model: String, kind: int, s: float) -> Actor:
	var a = actors.get(key)
	if a == null:
		a = Actor.new()
		add_child(a)
		a.setup(model, kind, s)
		a.set_meta("model", model)
		actors[key] = a
	return a

func _hero(p, world, dt):
	var key = "p%d" % p.id
	var cls = p.hero.cls
	if actors.has(key) and actors[key].get_meta("model") != cls:
		actors[key].queue_free(); actors.erase(key)
	var a = _actor(key, cls, Actor.HUMAN, 1.0)
	var wt = p.hero.gear.weapon.type
	var shield = p.hero.gear.has("shield") or cls == "warden"
	var want = wt + str(shield)
	if a.weapon_key != want:
		a.weapon_key = want
		a.disarm()
		var hand = "grip_l" if wt == "bow" else "grip_r"
		a.equip("w_" + wt, hand, WEAPON_UP.get(wt, Vector3(0, 1, 0.2)))
		if wt in ["claw", "dagger"] and (wt == "claw" or cls == "shade"): a.equip("w_" + wt, "grip_l", WEAPON_UP[wt])
		if shield and not wt in ["bow", "claw", "staff"]: a.equip("w_shield", "grip_l", Vector3(0, 1, 0), 0.95)
	a.lying = p.down
	if p.swing > a.get_meta("swing", 0.0) + 0.05:
		var combo: Array = COMBOS.get(wt, ["slash"])
		var n: int = a.get_meta("blow", 0)
		if world.time - a.get_meta("blow_at", -9.0) > 1.4: n = 0
		var style: String = combo[n % combo.size()]
		a.attack(style, 0.4 if style in ["chop", "castup"] else 0.34, 0.42, true)
		a.set_meta("blow", n + 1)
		a.set_meta("blow_at", world.time)
	a.set_meta("swing", p.swing)
	if p.dodge_t > 0.05 and not was_dodging.get(key, false): a.roll()
	was_dodging[key] = p.dodge_t > 0.05
	var face = p.facing
	if p.dodge_t > 0.05 and p == world.local: face = p.dodge_dir
	a.drive(dt, at(p.pos), face, world.time)
	_swing_fx(a, p.pos, wt, Color(1.0, 0.92, 0.75))
	var mine = p == world.local
	mark(p.pos, 0.52, Color(1, 0.9, 0.6, 0.55) if mine else Color(0.4, 1.0, 0.5, 0.7), 0.86)
	for b in p.buffs: mark(p.pos, 0.68 + 0.05 * sin(world.time * 8), Color(b.color, 0.75), 0.84)
	return key

# what a person-shaped foe holds, and so how it strikes
func _arm(a: Actor, e, look):
	var arms: Array = look.arms if look != null else (MYTH_BOSS_ARMS if e.boss else MYTH_ARMS).get(e.type, [])
	var holds := ""
	for w in arms:
		var wt = HOLD.get(w[0], w[0].substr(2))
		var up: Vector3 = Vector3(0, 1, 0) if wt == "" else WEAPON_UP.get(wt, Vector3(0, 1, 0.1))
		a.equip(w[0], "grip_" + w[1], up, w[2])
		if wt != "" and holds == "": holds = wt
	if look != null:
		a.dye(Color(look.tint))
	else:
		match e.type:
			"skeleton": a.equip("w_bow", "grip_l", WEAPON_UP.bow)
			"brute", "glutton": a.equip("w_club", "grip_r", WEAPON_UP.mace, 1.25)
			"acolyte": a.equip("w_staff", "grip_r", WEAPON_UP.staff)
			"osric":
				a.equip("w_sword", "grip_r", WEAPON_UP.sword, 1.35); a.equip("w_shield_old", "grip_l", Vector3(0, 1, 0), 1.2)
			"thornmaw": a.equip("w_axe", "grip_r", WEAPON_UP.axe, 1.9)
			"vell": a.equip("w_bow", "grip_l", WEAPON_UP.bow, 1.3)
			"maelor": a.equip("w_scythe", "grip_r", WEAPON_UP.staff, 1.3)
			"mamdo":
				if e.boss: a.equip("w_club", "grip_r", WEAPON_UP.mace, 1.3)
				else:
					a.equip("w_axe", "grip_r", WEAPON_UP.axe); a.equip("w_shield_old", "grip_l", Vector3(0, 1, 0))
			"dacoit": a.equip("w_axe", "grip_r", WEAPON_UP.axe, 1.15)
			"scarecrow": a.equip("w_club", "grip_r", WEAPON_UP.mace, 1.3)
			"taxman", "caller", "gechho": a.equip("w_staff", "grip_r", WEAPON_UP.staff, 1.25 if e.boss else 1.0)
			"overseer": a.equip("w_axe", "grip_r", WEAPON_UP.axe, 1.7)
			"raghu":
				a.equip("w_sword", "grip_r", WEAPON_UP.sword, 1.35); a.equip("w_shield", "grip_l", Vector3(0, 1, 0), 0.85)
			"zamindar": a.equip("w_scythe", "grip_r", WEAPON_UP.staff, 1.25)
		if holds == "": holds = {"skeleton": "bow", "brute": "mace", "glutton": "mace", "acolyte": "staff", "osric": "sword", "thornmaw": "axe", "vell": "bow", "maelor": "staff", "mamdo": "axe", "dacoit": "axe", "scarecrow": "mace", "taxman": "staff", "caller": "staff", "gechho": "staff", "overseer": "axe", "raghu": "sword", "zamindar": "staff"}.get(e.type, "claw")
	a.set_meta("holds", holds if holds != "" else "claw")

func _enemy(e, world, dt):
	var key = "e%d" % e.id
	var look = null if e.boss else Bestiary.LOOKS.get(e.type)
	var base_r = D.BOSSES[e.type].r if e.boss else D.MONSTERS[e.type].r
	var grow = clamp(e.r / base_r, 0.8, 1.45)
	var a: Actor = actors.get(key)
	var s: float = 1.0
	var def: Array
	if look != null and look.has("body"):
		s = look.s * grow * clampf(base_r / 0.4, 0.75, 1.35)
		def = ["", Actor.CREATURE, look.s]
		if a == null:
			a = Actor.new()
			add_child(a)
			a.setup_creature(look, s)
			actors[key] = a
	else:
		if look != null: def = [look.model, Actor.HUMAN, look.s]
		else:
			var found = BOSS_MODELS.get(e.type) if e.boss else FOES.get(e.type)
			if found == null: found = NORSE_BOSSES.get(e.type) if e.boss else NORSE_FOES.get(e.type)
			if found == null: found = MYTH_BOSSES.get(e.type) if e.boss else MYTH_FOES.get(e.type)
			def = found if found != null else FOES.wretch
		s = def[2] * grow
		var fresh = a == null
		a = _actor(key, def[0], def[1], s)
		if fresh and def[1] == Actor.HUMAN: _arm(a, e, look)
	var near = world.nearest_player(e.pos)
	var target = near.pos if near != null else world.local.pos
	var face: Vector2 = e.dir if e.state in ["windup", "charge", "leap"] and e.dir.length() > 0.1 else target - e.pos
	if e.state == "idle": face = Vector2.ZERO
	var was = a.get_meta("state", "")
	if e.state != was:
		_strike_pose(a, e)
		a.set_meta("state", e.state)
	if e.flash > 0.0 and not a.get_meta("flash", false) and not e.boss: a.hit()
	a.set_meta("flash", e.flash > 0.0)
	var lift = 0.0
	a.visible = e.state != "burrow"
	if e.state == "burrow":  # only the churned earth shows where it is going
		var gone = clampf(1.0 - e.get("t", 0.5) / 1.1, 0.0, 1.0)
		var under: Vector2 = e.pos.lerp(e.dest, gone) if e.has("dest") else e.pos
		for i in 5:
			var q = world.time * 7.0 + i * TAU / 5
			orb(at(under, 0.08) + Vector3(cos(q), 0, sin(q)) * 0.3, 0.11, Color(0.3, 0.2, 0.12), 1.0)
		a.position = at(e.pos)
		return key
	if e.state == "leap": lift = sin(PI * clamp(1.0 - e.get("t", 0.4) / 0.75, 0.0, 1.0)) * 1.8
	if def[1] == Actor.ORB:
		a.drive(dt, at(e.pos), face, world.time)
		var bob = 1.25 + sin(world.time * 4.0 + e.id) * 0.18
		orb(at(e.pos, bob), 0.16 * s, Color(0.75, 0.55, 1.0), 4.0)
		orb(at(e.pos, bob), 0.3 * s, Color(0.55, 0.3, 1.0, 0.25), 2.0)
		for i in 4:
			var q = world.time * 3.0 + i * TAU / 4
			orb(at(e.pos, bob + sin(q * 2.0) * 0.12) + Vector3(cos(q), 0, sin(q)) * 0.42 * s, 0.04, Color(0.8, 0.7, 1.0), 3.0)
		lamp(at(e.pos, bob), Color(0.6, 0.4, 1.0), 1.6, 4.0)
		a.height = 1.6
	else:
		if def[0] in FLYERS: lift += 0.45 + sin(world.time * 3.0 + e.id) * 0.12
		a.drive(dt, at(e.pos, lift), face, world.time)
	var tint: Material = null
	if e.flash > 0.0: tint = _overlay("flash", Color(0.55, 0.5, 0.45, 0.5))
	elif e.frozen > 0.0: tint = _overlay("frozen", Color(0.2, 0.5, 0.8, 0.55))
	elif e.ail & 1: tint = _overlay("burn", Color(0.7, 0.25, 0.02, 0.35))
	elif e.ail & 2: tint = _overlay("venom", Color(0.2, 0.55, 0.05, 0.35))
	elif e.ail & 4: tint = _overlay("chill", Color(0.1, 0.3, 0.6, 0.35))
	a.tint(tint)
	if def[1] == Actor.HUMAN and e.state == "melee": _swing_fx(a, e.pos, a.get_meta("holds", "claw"), Color(1.0, 0.35, 0.2))
	elif def[1] == Actor.HUMAN: _swing_fx(a, e.pos, a.get_meta("holds", "claw"), Color(e.color))
	if e.state == "aim":
		var hands = at(e.pos, a.height * 0.72) + Vector3(e.dir.x, 0, e.dir.y) * 0.45
		var grow_ = clampf(a.attack_t / maxf(a.hit_at, 0.01), 0.15, 1.0)
		orb(hands, 0.06 + 0.13 * grow_, Color(e.color), 3.0)
		for i in 5:
			var q = world.time * 6.0 + i * TAU / 5
			orb(hands + Vector3(cos(q), sin(q * 1.7) * 0.5, sin(q)) * (0.7 * (1.0 - grow_) + 0.12), 0.035, Color(e.color), 3.0)
		if e.get("ai", "") == "sniper": line(at(e.pos, 0.07), at(e.pos + e.dir * 10.0, 0.07), 0.05, Color(1.0, 0.2, 0.15))
	if e.get("ward", 0.0) > 0.0:
		mark(e.pos, e.r + 0.28, Color(0.45, 0.8, 1.0, 0.75), 0.8)
		for i in 3:
			var q = world.time * 2.5 + i * TAU / 3
			orb(at(e.pos, a.height * 0.6) + Vector3(cos(q), 0, sin(q)) * (e.r + 0.35), 0.06, Color(0.5, 0.85, 1.0), 3.0)
	if e.boss: mark(e.pos, e.r + 0.25, Color(0.9, 0.1, 0.05, 0.4), 0.94)
	if e.rare: mark(e.pos, e.r + 0.2, Color(1.0, 0.8, 0.25, 0.8), 0.88)
	if e.beast: mark(e.pos, e.r + 0.34 + 0.05 * sin(world.time * 6), Color(0.95, 0.25, 0.5, 0.8), 0.9)
	if e.state in ["windup", "melee"]:
		mark(e.pos, e.r + 0.35, Color(1, 0.15, 0.1, 0.8), 0.86)
		if e.state == "windup": line(at(e.pos, 0.06), at(e.pos + e.dir * 7.0, 0.06), 0.09, Color(1, 0.12, 0.08))
	if e.broken > 0.0:
		for i in 3:
			var q = world.time * 5.0 + TAU * i / 3.0
			orb(at(e.pos, a.height + 0.3) + Vector3(cos(q), 0, sin(q)) * 0.4, 0.06, Color(1.0, 0.85, 0.3))
	if e.ail & 1:
		for i in 3: orb(at(e.pos, fposmod(world.time * 1.3 + i * 0.4, 1.4)) + Vector3(sin(world.time * 7 + i * 2) * 0.25, 0, cos(i * 2.0) * 0.25), 0.04, Color(1.0, 0.5, 0.1))
	a.set_meta("enemy", [e.pos, e.boss])
	return key

# the body acts out what the monster is about to do
func _strike_pose(a: Actor, e):
	var holds: String = a.get_meta("holds", "claw")
	var ai: String = e.get("ai", "")
	var left: float = e.get("t", 0.5)
	match e.state:
		"melee":  # the blow lands when the wind-up runs out
			if e.boss: left *= 0.5
			var combo: Array = {"bow": ["slash"], "staff": ["chop"], "wand": ["slash"], "mace": ["chop", "slash"]}.get(holds, COMBOS.get(holds, ["slash"]))
			if holds == "claw": combo = ["cross", "slash", "back"]
			var n: int = a.get_meta("blow", 0)
			a.set_meta("blow", n + 1)
			var style: String = "slam" if (e.boss and n % 3 == 2) or (e.r > 0.55 and n % 2 == 0) else combo[n % combo.size()]
			a.attack(style, left / 0.6, 0.6, true)
		"aim":
			var style = "bow" if holds == "bow" else "spin" if ai == "spinner" else "slam" if ai == "slammer" \
				else "castup" if ai in ["caster", "nova", "turret", "hexer"] else "cast"
			a.attack(style, left / 0.62, 0.62, true)
		"windup": a.attack("crouch", left * 1.25, 0.75, true)
		"leap": a.attack("slam", left * 1.1, 0.88, true)

# the streak a weapon leaves, and the sparks where it lands
func _swing_fx(a: Actor, pos: Vector2, holds: String, col: Color):
	if a.attack_t >= 1.0: return
	var k: String = a.attack_kind
	var reach = {"dagger": 0.85, "claw": 0.8, "spear": 1.35, "axe": 1.2, "mace": 1.15, "staff": 1.2}.get(holds, 1.1) * a.model.scale.x
	var past = clampf((a.attack_t - a.hit_at * 0.7) / maxf(a.hit_at * 0.55, 0.01), 0.0, 1.6)
	if past <= 0.0 or past >= 1.6: return
	var fade = 1.0 - clampf((past - 1.0) / 0.6, 0.0, 1.0)
	var at0 = at(pos, 1.0 * a.model.scale.x)
	var fwd = Vector3(sin(a.yaw), 0, cos(a.yaw))
	var side = Vector3(cos(a.yaw), 0, -sin(a.yaw))
	if k in ["cast", "castup", "bow"]:
		var burst = at0 + fwd * 0.8 + Vector3(0, 0.25, 0)
		for i in 7:
			var q = i * TAU / 7
			orb(burst + (side * cos(q) + Vector3(0, sin(q), 0)) * past * 0.5, 0.05 * fade + 0.01, col, 3.5)
		return
	if k == "crouch": return
	if k == "thrust":
		var tip = at0 + fwd * (0.5 + reach * minf(past, 1.0))
		line(tip - fwd * reach * 0.8, tip, 0.09 * fade, col)
		return
	# an arc swept by the blade: a fan of short strokes, the newest the thickest
	var head_ = minf(past, 1.0)
	for i in 10:
		var u = head_ - (9 - i) * 0.07
		if u < 0.0: continue
		var p = [u, u - 0.1]
		var ends = p.map(func(v):
			var ang = lerpf(1.9, -1.7, clampf(v, 0.0, 1.0))
			if k == "back": ang = -ang
			if k in ["chop", "slam"]:
				var tip_ = lerpf(-0.2, 2.5, clampf(v, 0.0, 1.0))
				return at0 + (fwd * sin(tip_) + Vector3(0, cos(tip_), 0)) * reach
			var out = fwd * cos(ang) + side * sin(ang)
			return at0 + out * reach + Vector3(0, sin(ang) * 0.25, 0))
		var w = (0.02 + 0.012 * i) * fade
		line(ends[0], ends[1], w, col)
		if k == "cross": line(ends[0] - Vector3(0, 0.3, 0), ends[1] - Vector3(0, 0.3, 0), w * 0.7, col)
	if k == "slam" and past > 0.8:
		mark(pos + Vector2(fwd.x, fwd.z) * 0.9, 0.4 + (past - 0.8) * 1.6, Color(col.r, col.g, col.b, 0.8 * fade), 0.75)
	if past > 0.75 and past < 1.25:
		for i in 5:
			var q = i * 1.9
			orb(at0 + fwd * (reach * 0.95) + (side * cos(q) + Vector3(0, sin(q), 0)) * (past - 0.75) * 0.9, 0.035, col, 4.0)

# where the health bar of a monster goes, in screen pixels
func head_point(e) -> Vector2:
	var a = actors.get("e%d" % e.id)
	var h = a.height if a else 1.8
	if a and a.kind == Actor.BEAST: h = 0.8 + e.r * 1.2
	return project(e.pos, h + 0.25)

func _npc(key: String, model: String, p: Vector2, world, dt, face: Vector2):
	var a = _actor(key, model, Actor.HUMAN, 1.0)
	a.drive(dt, at(p), face, world.time)
	mark(p, 0.55, Color(1.0, 0.8, 0.4, 0.45), 0.86)
	return key

func sync(world, dt: float, shake: float):
	if built != world: build(world)
	var me = world.local
	focus = at(me.pos, 0.6)
	var e = deg_to_rad(ELEV)
	var a = deg_to_rad(45.0)
	camera.position = focus + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * DIST
	camera.look_at(focus)
	if shake > 0: camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.6
	lantern.position = focus + Vector3(0.6, 2.4, 1.6)
	if snow:
		snow.position = focus + Vector3(0, snow.get_meta("height"), 0)
		snow.visible = quality > 0
	for k in pool: pool[k][1] = 0
	# firelight: every fire flickers, only the closest throw shadows
	var order = []
	for l in fires:
		var d = l.position.distance_to(focus)
		l.visible = d < 34.0
		l.shadow_enabled = false
		if l.visible:
			var t = world.time * 9.0 + l.get_meta("phase")
			l.light_energy = 3.6 + sin(t) * 0.3 + sin(t * 2.7) * 0.2
			order.append([d, l])
	order.sort_custom(func(x, y): return x[0] < y[0])
	for i in min(order.size(), [0, 2, 4][quality]): order[i][1].shadow_enabled = true

	var alive := {}
	for p in world.players.values(): alive[_hero(p, world, dt)] = true
	for en in world.enemies: alive[_enemy(en, world, dt)] = true
	if world.is_town:
		for n in world.npcs:
			alive[_npc("n_%s_%s" % [world.area_id, n.id], n.model, n.pos, world, dt, me.pos - n.pos if me.pos.distance_to(n.pos) < 5.0 else Vector2(1, 1))] = true
		var w = Hubs.WAYPOINT  # waypoint stone
		mark(w, 1.1 + 0.05 * sin(world.time * 2), Color(0.3, 0.7, 1.0, 0.7), 0.82)
		orb(at(w, 2.0 + sin(world.time * 2) * 0.12), 0.2, Color(0.2, 0.55, 1.0), 1.6)
		lamp(at(w, 2.0), Color(0.35, 0.65, 1.0), 2.0, 5.0)
		mark(Hubs.DRUM, 1.0, Color(0.9, 0.15, 0.1, 0.6), 0.84)
		_hub_stash()
		mark(Hubs.STASH, 0.9, Color(1.0, 0.78, 0.3, 0.6), 0.84)
		lamp(at(Hubs.STASH, 1.6), Color(1.0, 0.75, 0.35), 1.2, 3.5)
	for key in actors.keys():
		if alive.has(key): continue
		var act = actors[key]
		actors.erase(key)
		var info = act.get_meta("enemy") if act.has_meta("enemy") else null
		if info != null and info[0].distance_to(me.pos) < 18.0:  # it died here
			act.die()
			act.tint(null)
			corpses.append(act)
		else:
			act.queue_free()
	for c in corpses.duplicate():
		c.drive(dt, c.position, Vector2.ZERO, world.time)
		if c.dead_t > 3.0: c.position.y = -(c.dead_t - 3.0) * 0.5
		if c.dead_t > 4.5 or corpses.size() > 24:
			corpses.erase(c)
			c.queue_free()
	if world.portal != null:
		var q = world.portal
		mark(q, 0.9, Color(0.55, 0.35, 1.0, 0.5), 0.0, 0.5, 0.8)
		for i in 18:
			var t = world.time * 2.2 + i * TAU / 18
			orb(at(q, 1.1) + Vector3(cos(t) * 0.55, sin(t) * 0.9, -cos(t) * 0.55) * 0.9, 0.07, Color(0.6, 0.4, 1.0), 3.0)
		lamp(at(q, 1.3), Color(0.55, 0.35, 1.0), 2.4, 6.0)
	for z in world.zones: _zone(z, world)
	for f in world.fx: _fx(f, world)
	for s in world.shots:
		var c = D.ELEMENT_COLORS[s.el]
		if s.hostile: c = c.lerp(Color(1.0, 0.15, 0.1), 0.45)
		var r = max(0.07, s.r * 0.42)
		var yaw = atan2(s.vel.x, s.vel.y)
		var head = at(s.pos, 1.0)
		var back = Vector3(s.vel.x, 0, s.vel.y).normalized()
		orb(head, r, c, 3.0, Vector3(1, 1, 2.2), yaw)
		orb(head - back * r * 3.0, r * 0.65, Color(c, 0.5), 2.0, Vector3(1, 1, 2.0), yaw)
		if s.el != "phys": lamp(head, c, 1.0, 3.0)
	for d in world.drops:
		var c = Color(1.0, 0.82, 0.3) if d.has("gold") else Color(0.5, 1.0, 0.75) if d.item.slot == "charm" else Hero.RARITY_COLORS[d.item.rarity]
		var bob = 0.3 + sin(world.time * 3.0 + d.pos.x) * 0.07
		orb(at(d.pos, bob), 0.11, c, 2.5, Vector3(1, 1.4, 1), world.time * 2.0)
		mark(d.pos, 0.38, Color(c, 0.55), 0.7)
		line(at(d.pos, bob + 0.2), at(d.pos, bob + 1.3), 0.025, Color(c, 0.6))
	for i in world.props.size():
		var l = world.props[i]
		if PROP_MODELS.has(l.kind):
			_stand(i, l, world)
			continue
		var live = not l.used
		var c = Color(0.55, 0.8, 1.0) if l.kind == "track" else Color(1.0, 0.7, 0.25)
		mark(l.pos, 0.7, Color(c, 0.5 if live else 0.15), 0.8)
		if live:
			orb(at(l.pos, 0.7 + sin(world.time * 2.5) * 0.1), 0.14, c, 3.5)
			lamp(at(l.pos, 1.2), c, 1.8, 4.5)
	for k in pool:
		var p = pool[k]
		for i in range(p[1], p[0].size()): p[0][i].visible = false

func _zone(z, world):
	var c = D.ELEMENT_COLORS[z.el]
	if z.has("orbit"):  # a circling blade
		orb(at(z.pos, 1.0), 0.16, c, 3.0, Vector3(1.8, 0.35, 0.7))
		mark(z.pos, z.radius * 0.6, Color(c, 0.5), 0.6)
		return
	if z.has("bless"):  # a planted banner
		orb(at(z.pos, 1.1), 0.05, Color(0.5, 0.35, 0.2), 0.6, Vector3(1, 22, 1))
		orb(at(z.pos + Vector2(0.25, -0.25), 1.8), 0.22, c, 2.0, Vector3(1.6, 1.2, 0.2))
		mark(z.pos, z.radius, Color(c, 0.6), 0.9)
		lamp(at(z.pos, 1.8), c, 1.4, 4.0)
		return
	if z.has("totem") and z.get("seek", 0.0) > 0.0:
		orb(at(z.pos, 1.3 + sin(world.time * 6) * 0.15), 0.22, c, 4.0)
		lamp(at(z.pos, 1.3), c, 1.8, 4.0)
		return
	if z.has("totem"):
		var n = _take("totem", func(): return MeshInstance3D.new())
		n.mesh = prop_mesh("urns2")
		n.position = at(z.pos)
		orb(at(z.pos, 1.4 + sin(world.time * 4) * 0.08), 0.17, c, 3.5)
		lamp(at(z.pos, 1.5), c, 1.6, 4.0)
		return
	if z.hostile: c = c.lerp(Color(1, 0.1, 0.05), 0.55)
	if z.has("doom"):
		var k = 1.0 - z.delay / z.total
		mark(z.pos, z.radius, Color(c, 0.12 + 0.22 * k), 0.0, 1.0, 0.0, 0.0, TAU, 0.05)
		for q in z.safe:
			mark(q, World.SAFE_RADIUS, Color(0.2, 1.0, 0.45, 0.6), 0.0, 1.0, 0.4, 0.0, TAU, 0.08)
			mark(q, World.SAFE_RADIUS * (2.0 - k), Color(0.6, 1.0, 0.7, 0.6), 0.93, 1.0, 0.0, 0.0, TAU, 0.09)
		return
	if z.has("wave"):
		var rad = 1.5 if z.delay > 0 else z.radius
		mark(z.pos, rad + 0.25, Color(c, 0.9), max(0.0, (rad - 0.25) / (rad + 0.25)), 1.0, 0.0, z.gap + 0.55, TAU - 1.1, 0.1)
		return
	if z.delay > 0:  # a warning that fills up
		var k = 1.0 - z.delay / max(0.01, z.total)
		mark(z.pos, z.radius, Color(c, 0.9), 0.0, 0.15, 0.7)
		mark(z.pos, max(0.05, z.radius * k), Color(c, 0.35), 0.0, 1.0, 0.0, 0.0, TAU, 0.06)
	elif z.has("trap"):
		orb(at(z.pos, 0.1), 0.14, c, 2.0, Vector3(1, 0.6, 1))
		mark(z.pos, 0.35, Color(c, 0.6), 0.7)
	elif not z.has("blast"):
		mark(z.pos, z.radius, Color(c, 0.9), 0.0, 0.2 + 0.05 * sin(world.time * 9), 0.5)
		for i in 9:
			var a = i * 2.4 + world.time
			var q = z.pos + Vector2(cos(a), sin(a)) * z.radius * fmod(i * 0.37 + world.time * 0.6, 1.0)
			orb(at(q, fposmod(1.2 - world.time * 1.5 - i * 0.3, 1.2)), 0.05, c, 2.5, Vector3(1, 2.5, 1))

func _fx(f, world):
	var k = f.t / f.max
	match f.kind:
		"ring":
			mark(f.pos, f.radius * (1.1 - k * 0.7), Color(f.color, k), 0.82, 1.0, 0.0, 0.0, TAU, 0.12)
		"boom":
			var r = f.radius * (1.15 - k * 0.4)
			mark(f.pos, r, Color(f.color, k * 0.6), 0.0, 1.0, 0.0, 0.0, TAU, 0.1)
			for i in 12:
				var a = i * 2.4
				var d = r * TILE * (0.25 + 0.7 * fmod(i * 0.37, 1.0))
				orb(at(f.pos, (1.0 - k) * (0.6 + fmod(i * 0.23, 0.9))) + Vector3(cos(a) * d, 0, sin(a) * d), 0.13 * k, f.color, 2.5, Vector3(1, 2.2, 1))
			lamp(at(f.pos, 1.0), f.color, 4.0 * k, f.radius * 2.5)
		"arc":
			var a = f.dir.angle()
			mark(f.pos, f.radius, Color(f.color, k * 0.55), 0.55, 1.0, 0.0, a - f.width / 2, f.width, 0.9)
		"beam":
			var a = at(f.a, 1.1); var b = at(f.b, 1.1)
			var last = a
			for i in range(1, 7):
				var q = a.lerp(b, i / 6.0)
				if i < 6: q += Vector3(randf_range(-.25, .25), randf_range(-.25, .25), randf_range(-.25, .25))
				line(last, q, 0.07 * k + 0.02, f.color)
				last = q
			lamp(b, f.color, 3.0 * k, 4.0)
		"burst":
			for i in 10:
				var a = i * TAU / 10 + float(f.seed % 100)
				var d = (1.0 - k) * 1.3
				orb(at(f.pos, 0.9 + sin(k * PI) * 0.6) + Vector3(cos(a), 0, sin(a)) * d, 0.09 * k + 0.02, f.color, 2.0)
