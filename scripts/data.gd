extends RefCounted
# All game content lives here. To add a class, skill, item, monster, boss or
# area, add an entry to the matching table. No other file needs to change unless
# you invent a new skill "kind" or boss "move".

const ELEMENT_COLORS = {
	"phys": Color(0.86, 0.82, 0.74), "fire": Color(1.0, 0.48, 0.14),
	"cold": Color(0.45, 0.8, 1.0), "light": Color(1.0, 0.93, 0.35),
	"chaos": Color(0.65, 0.35, 0.9),
}

const CLASSES = {
	"reaver": {"name": "Reaver", "desc": "Heavy melee fighter. Tough and hits wide.", "color": Color(0.8, 0.25, 0.2),
		"str": 18, "dex": 9, "int": 7, "life": 110, "mana": 50, "weapon": "axe",
		"skills": ["cleave", "earthsplit", "warleap", "roar"], "asc": ["Warlord", "Bloodsworn", "Earthshaker"]},
	"strider": {"name": "Strider", "desc": "Archer who keeps distance and lays traps.", "color": Color(0.25, 0.65, 0.3),
		"str": 8, "dex": 19, "int": 8, "life": 85, "mana": 60, "weapon": "bow",
		"skills": ["splitarrow", "pierceshot", "arrowrain", "snaretrap"], "asc": ["Longshot", "Trapwright", "Windrunner"]},
	"arcanist": {"name": "Arcanist", "desc": "Fragile caster of fire, frost and lightning.", "color": Color(0.3, 0.45, 0.95),
		"str": 7, "dex": 8, "int": 20, "life": 75, "mana": 100, "weapon": "wand",
		"skills": ["fireball", "frostnova", "chainspark", "meteor"], "asc": ["Pyromancer", "Frostweaver", "Stormcaller"]},
	"warden": {"name": "Warden", "desc": "Armoured zealot with holy ground and totems.", "color": Color(0.9, 0.75, 0.3),
		"str": 15, "dex": 7, "int": 13, "life": 105, "mana": 75, "weapon": "mace",
		"skills": ["judgement", "sunlance", "consecrate", "idol"], "asc": ["Lightbearer", "Oathkeeper", "Justiciar"]},
	"shade": {"name": "Shade", "desc": "Fast assassin using poison and shadows.", "color": Color(0.55, 0.3, 0.7),
		"str": 7, "dex": 15, "int": 13, "life": 80, "mana": 75, "weapon": "dagger",
		"skills": ["shadowstep", "bladefan", "miasma", "echo"], "asc": ["Nightblade", "Venomancer", "Phantom"]},
	"brawler": {"name": "Brawler", "desc": "Mobile martial artist with rapid strikes.", "color": Color(0.9, 0.55, 0.25),
		"str": 14, "dex": 14, "int": 7, "life": 110, "mana": 60, "weapon": "claw",
		"skills": ["flurry", "skykick", "shockwave", "innerfire"], "asc": ["Ironfist", "Tempest Disciple", "Beastheart"]},
}

const SKILL_UNLOCK = [1, 2, 5, 8]  # level needed for skill 1..4

# kind decides how the skill behaves (see world.gd cast()).
const SKILLS = {
	"cleave": {"name": "Cleave", "kind": "arc", "el": "phys", "mult": 1.6, "cost": 7, "cd": 0.6, "radius": 2.4, "arc": 2.6, "desc": "Wide swing that hits everything in front."},
	"earthsplit": {"name": "Earthsplitter", "kind": "line", "el": "fire", "mult": 2.2, "cost": 14, "cd": 2.0, "count": 7, "radius": 1.0, "desc": "A line of eruptions toward the cursor."},
	"warleap": {"name": "War Leap", "kind": "leap", "el": "phys", "mult": 2.0, "cost": 12, "cd": 4.0, "range": 7.0, "radius": 2.6, "desc": "Leap to the cursor and crush the ground."},
	"roar": {"name": "Battle Roar", "kind": "buff", "el": "fire", "cost": 20, "cd": 12.0, "dur": 7.0, "buff": {"dmg": 0.45, "armor": 0.5}, "desc": "More damage and armour for a while."},
	"splitarrow": {"name": "Split Arrow", "kind": "proj", "el": "phys", "mult": 0.85, "cost": 6, "cd": 0.5, "count": 5, "spread": 0.7, "speed": 16.0, "desc": "Fires five arrows in a fan."},
	"pierceshot": {"name": "Piercing Shot", "kind": "proj", "el": "light", "mult": 2.4, "cost": 11, "cd": 1.4, "count": 1, "speed": 22.0, "pierce": 99, "size": 0.45, "desc": "A charged arrow that passes through foes."},
	"arrowrain": {"name": "Arrow Rain", "kind": "zone", "el": "phys", "mult": 0.55, "cost": 16, "cd": 4.0, "radius": 2.6, "dur": 3.0, "tick": 0.3, "desc": "Arrows keep falling on the target area."},
	"snaretrap": {"name": "Blast Trap", "kind": "trap", "el": "fire", "mult": 3.4, "cost": 14, "cd": 2.5, "radius": 2.6, "desc": "Explodes when an enemy comes near."},
	"fireball": {"name": "Fireball", "kind": "proj", "el": "fire", "mult": 1.7, "cost": 8, "cd": 0.55, "count": 1, "speed": 12.0, "explode": 1.8, "size": 0.45, "desc": "Explodes on impact."},
	"frostnova": {"name": "Frost Nova", "kind": "nova", "el": "cold", "mult": 1.4, "cost": 16, "cd": 3.0, "radius": 3.6, "freeze": 1.6, "desc": "Freezes everything around you."},
	"chainspark": {"name": "Chain Lightning", "kind": "chain", "el": "light", "mult": 1.5, "cost": 13, "cd": 0.9, "jumps": 5, "range": 9.0, "desc": "Jumps between nearby enemies."},
	"meteor": {"name": "Meteor", "kind": "blast", "el": "fire", "mult": 5.0, "cost": 30, "cd": 5.0, "radius": 3.0, "delay": 0.9, "desc": "A huge delayed impact."},
	"judgement": {"name": "Judgement", "kind": "arc", "el": "light", "mult": 1.7, "cost": 7, "cd": 0.7, "radius": 2.3, "arc": 2.0, "desc": "A crackling hammer swing."},
	"sunlance": {"name": "Sun Lance", "kind": "proj", "el": "fire", "mult": 2.0, "cost": 10, "cd": 1.1, "count": 1, "speed": 15.0, "pierce": 3, "size": 0.45, "desc": "A burning spear of light."},
	"consecrate": {"name": "Consecrate", "kind": "zone", "el": "light", "mult": 0.5, "cost": 18, "cd": 7.0, "radius": 3.0, "dur": 5.0, "tick": 0.4, "heal": 0.012, "self": true, "desc": "Holy ground that burns foes and heals you."},
	"idol": {"name": "War Idol", "kind": "totem", "el": "fire", "mult": 0.8, "cost": 22, "cd": 8.0, "dur": 8.0, "rate": 0.55, "desc": "A totem that shoots nearby enemies."},
	"shadowstep": {"name": "Shadow Step", "kind": "dash", "el": "chaos", "mult": 2.0, "cost": 9, "cd": 2.2, "range": 6.0, "radius": 1.3, "desc": "Dash through enemies, cutting them."},
	"bladefan": {"name": "Fan of Knives", "kind": "proj", "el": "phys", "mult": 0.8, "cost": 12, "cd": 1.2, "count": 14, "spread": 6.283, "speed": 13.0, "life": 0.55, "desc": "Knives fly in every direction."},
	"miasma": {"name": "Miasma", "kind": "zone", "el": "chaos", "mult": 0.45, "cost": 15, "cd": 3.5, "radius": 2.5, "dur": 4.5, "tick": 0.3, "desc": "A lingering poison cloud."},
	"echo": {"name": "Shadow Echo", "kind": "totem", "el": "chaos", "mult": 1.0, "cost": 24, "cd": 9.0, "dur": 7.0, "rate": 0.4, "desc": "A shadow copy that throws daggers."},
	"flurry": {"name": "Flurry", "kind": "arc", "el": "phys", "mult": 1.05, "cost": 4, "cd": 0.2, "radius": 1.9, "arc": 1.7, "desc": "Very fast strikes."},
	"skykick": {"name": "Sky Kick", "kind": "dash", "el": "light", "mult": 2.4, "cost": 10, "cd": 2.5, "range": 7.0, "radius": 1.5, "desc": "Flying kick through enemies."},
	"shockwave": {"name": "Shockwave", "kind": "proj", "el": "cold", "mult": 0.9, "cost": 14, "cd": 1.6, "count": 7, "spread": 1.3, "speed": 11.0, "life": 0.6, "pierce": 3, "size": 0.45, "desc": "A cone of freezing force."},
	"innerfire": {"name": "Inner Fire", "kind": "buff", "el": "fire", "cost": 18, "cd": 12.0, "dur": 7.0, "buff": {"speed": 0.35, "dmg": 0.25, "move": 0.2}, "desc": "Attack and move faster."},
}

# Weapon families: base damage, attacks per second and how the basic attack works.
const WEAPONS = {
	"sword": {"names": ["Rusted Sword", "Steel Sword", "Knight's Blade"], "min": 5, "max": 9, "aps": 1.4, "basic": "arc"},
	"axe": {"names": ["Hatchet", "War Axe", "Reaver's Axe"], "min": 5, "max": 12, "aps": 1.2, "basic": "arc"},
	"mace": {"names": ["Club", "Flanged Mace", "Siege Maul"], "min": 8, "max": 12, "aps": 1.05, "basic": "arc"},
	"dagger": {"names": ["Shiv", "Kris", "Ghost Fang"], "min": 3, "max": 7, "aps": 1.9, "basic": "arc", "crit": 6},
	"claw": {"names": ["Knuckle Claw", "Tiger Claw", "Dread Talon"], "min": 4, "max": 7, "aps": 1.75, "basic": "arc", "leech": 1},
	"spear": {"names": ["Pointed Stake", "War Spear", "Dragon Pike"], "min": 6, "max": 10, "aps": 1.25, "basic": "arc", "reach": 0.9},
	"bow": {"names": ["Short Bow", "Recurve Bow", "Warden Longbow"], "min": 5, "max": 10, "aps": 1.35, "basic": "proj"},
	"wand": {"names": ["Twig Wand", "Bone Wand", "Crystal Wand"], "min": 4, "max": 8, "aps": 1.4, "basic": "proj", "inc_elem": 10},
	"staff": {"names": ["Gnarled Staff", "Rune Staff", "Archon Staff"], "min": 7, "max": 13, "aps": 1.0, "basic": "proj", "inc_elem": 25},
}

const ARMOURS = {
	"helm": {"names": ["Leather Cap", "Iron Helm", "Great Helm"], "armor": 8},
	"body": {"names": ["Padded Vest", "Chain Hauberk", "Plate Cuirass"], "armor": 20},
	"gloves": {"names": ["Wraps", "Studded Gloves", "Gauntlets"], "armor": 5},
	"boots": {"names": ["Sandals", "Travel Boots", "Greaves"], "armor": 6, "move": 4},
	"belt": {"names": ["Rope Belt", "Leather Belt", "War Girdle"], "armor": 3, "life": 10},
	"shield": {"names": ["Buckler", "Kite Shield", "Tower Shield"], "armor": 18, "block": 12},
	"quiver": {"names": ["Hide Quiver", "Barbed Quiver", "Runed Quiver"], "armor": 2, "inc_dmg": 10},
	"focus": {"names": ["Cracked Orb", "Seer's Focus", "Void Lens"], "armor": 2, "inc_elem": 12, "mana": 15},
	"amulet": {"names": ["Bone Amulet", "Jade Amulet", "Gold Amulet"], "armor": 0},
	"ring": {"names": ["Iron Ring", "Silver Ring", "Gold Ring"], "armor": 0},
}

const CHARMS = {
	"ember": {"name": "Ember Charm", "trigger": "fire", "dur": 4.0, "cd": 14.0, "text": "When hit by fire: immune to fire for 4s"},
	"frost": {"name": "Thaw Charm", "trigger": "cold", "dur": 4.0, "cd": 14.0, "text": "When hit by cold: immune to cold for 4s"},
	"storm": {"name": "Grounding Charm", "trigger": "light", "dur": 4.0, "cd": 14.0, "text": "When hit by lightning: immune to lightning for 4s"},
	"venom": {"name": "Antidote Charm", "trigger": "chaos", "dur": 4.0, "cd": 14.0, "text": "When hit by chaos: immune to chaos for 4s"},
	"stone": {"name": "Stone Charm", "trigger": "bighit", "dur": 3.0, "cd": 18.0, "text": "When hit hard: take 50% less damage for 3s"},
	"mercy": {"name": "Mercy Charm", "trigger": "lowlife", "dur": 0.0, "cd": 25.0, "text": "Below 35% life: instantly heal 30%"},
	"fury": {"name": "Fury Charm", "trigger": "lowlife", "dur": 6.0, "cd": 20.0, "text": "Below 35% life: 40% more damage for 6s"},
	"gale": {"name": "Gale Charm", "trigger": "elite", "dur": 6.0, "cd": 8.0, "text": "On killing a rare or boss: move 30% faster for 6s"},
}

# stat key: [label, minimum, maximum, growth per item level, allowed slots ("" = any)]
const AFFIXES = {
	"inc_dmg": ["%d%% increased damage", 8, 18, 1.4, ["weapon", "amulet", "ring", "gloves", "quiver", "focus"]],
	"add_dmg": ["Adds %d damage", 1, 4, 0.55, ["weapon", "ring", "gloves"]],
	"inc_elem": ["%d%% increased elemental damage", 8, 18, 1.3, ["weapon", "amulet", "focus"]],
	"speed": ["%d%% attack and cast speed", 4, 10, 0.3, ["weapon", "gloves", "ring"]],
	"crit": ["+%d%% critical chance", 2, 6, 0.2, ["weapon", "amulet", "gloves"]],
	"life": ["+%d maximum life", 10, 22, 2.6, ["helm", "body", "gloves", "boots", "belt", "shield", "amulet", "ring"]],
	"mana": ["+%d maximum mana", 8, 16, 1.6, ["helm", "amulet", "ring", "focus", "body"]],
	"armor": ["+%d armour", 6, 14, 2.0, ["helm", "body", "gloves", "boots", "belt", "shield"]],
	"str": ["+%d strength", 3, 7, 0.6, [""]], "dex": ["+%d dexterity", 3, 7, 0.6, [""]], "int": ["+%d intelligence", 3, 7, 0.6, [""]],
	"res_fire": ["+%d%% fire resistance", 8, 16, 0.8, ["helm", "body", "gloves", "boots", "belt", "shield", "amulet", "ring"]],
	"res_cold": ["+%d%% cold resistance", 8, 16, 0.8, ["helm", "body", "gloves", "boots", "belt", "shield", "amulet", "ring"]],
	"res_light": ["+%d%% lightning resistance", 8, 16, 0.8, ["helm", "body", "gloves", "boots", "belt", "shield", "amulet", "ring"]],
	"res_chaos": ["+%d%% chaos resistance", 6, 12, 0.6, ["body", "belt", "amulet", "ring"]],
	"move": ["%d%% movement speed", 6, 14, 0.4, ["boots"]],
	"regen": ["+%d life per second", 1, 3, 0.35, ["helm", "body", "belt", "amulet", "ring"]],
	"mregen": ["+%d mana per second", 1, 3, 0.25, ["amulet", "ring", "focus", "helm"]],
	"leech": ["%d%% of damage leeched as life", 1, 2, 0.05, ["weapon", "gloves", "ring"]],
	"rarity": ["%d%% increased item rarity", 8, 18, 0.5, ["helm", "boots", "amulet", "ring"]],
}

const UNIQUES = [
	{"name": "Boatman's Oath", "slot": "weapon", "type": "sword", "stats": {"inc_dmg": 60, "res_cold": 30, "life": 30}, "flavor": "It still smells of brine."},
	{"name": "Gravedigger", "slot": "weapon", "type": "axe", "stats": {"inc_dmg": 90, "leech": 3, "speed": -10}, "flavor": "Every hole needs filling."},
	{"name": "The Long Silence", "slot": "weapon", "type": "bow", "stats": {"inc_dmg": 45, "crit": 20, "speed": 10}, "flavor": "No one hears the second arrow."},
	{"name": "Cinder Tongue", "slot": "weapon", "type": "wand", "stats": {"inc_elem": 75, "speed": 18, "res_fire": 25}, "flavor": "It whispers. It burns."},
	{"name": "Bellringer", "slot": "weapon", "type": "mace", "stats": {"inc_dmg": 100, "str": 20}, "flavor": "The temple bell's clapper."},
	{"name": "Widow's Needle", "slot": "weapon", "type": "dagger", "stats": {"inc_dmg": 50, "crit": 25, "dex": 18}, "flavor": "Small wound, long funeral."},
	{"name": "Crown of the Tide", "slot": "helm", "type": "helm", "stats": {"life": 45, "mana": 40, "res_cold": 30, "rarity": 25}, "flavor": "Heavy with water that never drains."},
	{"name": "Barrowplate", "slot": "body", "type": "body", "stats": {"armor": 90, "life": 70, "move": -5, "res_chaos": 20}, "flavor": "Its last owner is still a bit inside."},
	{"name": "Leechfingers", "slot": "gloves", "type": "gloves", "stats": {"leech": 5, "speed": 12, "life": 20}, "flavor": "They drink for you."},
	{"name": "Reedrunners", "slot": "boots", "type": "boots", "stats": {"move": 28, "dex": 12, "res_light": 20}, "flavor": "Never sink, never stop."},
	{"name": "Hangman's Cord", "slot": "belt", "type": "belt", "stats": {"life": 50, "str": 15, "regen": 6}, "flavor": "The headless one still looks for it."},
	{"name": "Khokkosh Loop", "slot": "ring", "type": "ring", "stats": {"leech": 2, "life": 35, "rarity": 30}, "flavor": "Always hungry."},
	{"name": "Eye of Nishi", "slot": "amulet", "type": "amulet", "stats": {"inc_elem": 40, "int": 20, "mregen": 6}, "flavor": "It does not blink."},
]

# ai: melee, ranged, charger, bomber, brute, leaper (jumps onto you), caster (marks the ground),
#     summoner (calls adders), healer (mends the others)
const MONSTERS = {
	"wretch": {"name": "Drowned Spirit", "ai": "melee", "hp": 22, "dmg": 6, "speed": 2.8, "r": 0.35, "color": Color(0.35, 0.55, 0.5), "el": "phys"},
	"crab": {"name": "Mud Crab", "ai": "melee", "hp": 34, "dmg": 8, "speed": 2.2, "r": 0.45, "color": Color(0.7, 0.35, 0.3), "el": "phys"},
	"spitter": {"name": "Marsh Toad", "ai": "ranged", "hp": 18, "dmg": 7, "speed": 2.0, "r": 0.35, "color": Color(0.45, 0.65, 0.2), "el": "chaos"},
	"hound": {"name": "Night Jackal", "ai": "charger", "hp": 26, "dmg": 10, "speed": 3.2, "r": 0.38, "color": Color(0.45, 0.32, 0.25), "el": "phys"},
	"bloat": {"name": "Bloated Dead", "ai": "bomber", "hp": 20, "dmg": 18, "speed": 2.4, "r": 0.45, "color": Color(0.55, 0.6, 0.35), "el": "fire"},
	"skeleton": {"name": "Bone Archer", "ai": "ranged", "hp": 20, "dmg": 8, "speed": 2.2, "r": 0.33, "color": Color(0.82, 0.8, 0.7), "el": "phys"},
	"brute": {"name": "Mangrove Brute", "ai": "brute", "hp": 80, "dmg": 16, "speed": 1.9, "r": 0.6, "color": Color(0.3, 0.45, 0.2), "el": "phys"},
	"acolyte": {"name": "River Witch", "ai": "ranged", "hp": 24, "dmg": 9, "speed": 2.3, "r": 0.35, "color": Color(0.25, 0.4, 0.75), "el": "cold"},
	"wisp": {"name": "Aleya Light", "ai": "ranged", "hp": 15, "dmg": 8, "speed": 3.0, "r": 0.28, "color": Color(0.95, 0.9, 0.4), "el": "light"},
	"mamdo": {"name": "Grave Ghost", "ai": "melee", "hp": 30, "dmg": 8, "speed": 2.9, "r": 0.36, "color": Color(0.75, 0.78, 0.7), "el": "phys"},
	"kite": {"name": "Carrion Kite", "ai": "leaper", "hp": 24, "dmg": 10, "speed": 3.0, "r": 0.34, "color": Color(0.45, 0.25, 0.15), "el": "phys"},
	"dacoit": {"name": "Dacoit Shade", "ai": "charger", "hp": 36, "dmg": 11, "speed": 3.0, "r": 0.4, "color": Color(0.25, 0.22, 0.35), "el": "phys"},
	"scarecrow": {"name": "Indigo Scarecrow", "ai": "brute", "hp": 100, "dmg": 17, "speed": 1.9, "r": 0.6, "color": Color(0.25, 0.3, 0.7), "el": "phys"},
	"haunt": {"name": "Tree Haunt", "ai": "caster", "hp": 28, "dmg": 10, "speed": 2.0, "r": 0.38, "color": Color(0.4, 0.55, 0.25), "el": "chaos"},
	"taxman": {"name": "Tax Wraith", "ai": "ranged", "hp": 26, "dmg": 9, "speed": 2.3, "r": 0.35, "color": Color(0.8, 0.65, 0.25), "el": "light"},
	"adder": {"name": "Coil Adder", "ai": "leaper", "hp": 30, "dmg": 11, "speed": 3.2, "r": 0.36, "color": Color(0.2, 0.65, 0.45), "el": "chaos"},
	"eel": {"name": "Lamp Eel", "ai": "ranged", "hp": 28, "dmg": 10, "speed": 2.5, "r": 0.33, "color": Color(0.4, 0.9, 0.95), "el": "light"},
	"shellback": {"name": "Shellback", "ai": "brute", "hp": 130, "dmg": 18, "speed": 1.7, "r": 0.65, "color": Color(0.5, 0.35, 0.5), "el": "phys"},
	"drummer": {"name": "Bone Drummer", "ai": "summoner", "hp": 45, "dmg": 9, "speed": 2.0, "r": 0.42, "color": Color(0.85, 0.75, 0.6), "el": "phys"},
	"mender": {"name": "Pearl Mender", "ai": "healer", "hp": 34, "dmg": 8, "speed": 2.3, "r": 0.36, "color": Color(0.95, 0.7, 0.85), "el": "cold"},
	"rotcap": {"name": "Rot Cap", "ai": "bomber", "hp": 30, "dmg": 20, "speed": 2.3, "r": 0.48, "color": Color(0.6, 0.3, 0.65), "el": "chaos"},
}

# Boss moves (see world.gd boss_move()):
#  slam   - marked circle under you, then impact     charge - marked line, then rush
#  ring   - projectiles in all directions            spiral - rotating stream of shots
#  fan    - aimed spread of shots                    pools  - lingering hazard patches
#  summon - calls monsters                           blink  - teleports next to you
#  lines  - rows of eruptions                        wave   - expanding ring with one safe gap
#  rain   - many small circles                       cross  - eruptions in a plus, then an x
#  sweep  - turning arms of eruptions                orbs   - slow shots that follow you
#  cage   - ring around you, then the middle         wall   - a line of shots with one gap
#  pull   - drags you in, then strikes around itself
const BOSSES = {
	"gorm": {"name": "Mechho Bhoot, the Fish-Eater", "hp": 1400, "dmg": 16, "speed": 2.2, "r": 0.85, "color": Color(0.5, 0.4, 0.3), "el": "phys", "moves": ["slam", "charge"], "enrage": ["ring"], "final": "rain", "minion": "crab"},
	"leech": {"name": "The Petni of the Reeds", "hp": 2600, "dmg": 17, "speed": 1.7, "r": 1.0, "color": Color(0.45, 0.15, 0.3), "el": "chaos", "moves": ["pools", "fan", "summon"], "enrage": ["ring"], "final": "cross", "minion": "spitter"},
	"magistrate": {"name": "Skondhokata, the Headless", "hp": 4200, "dmg": 19, "speed": 2.4, "r": 0.7, "color": Color(0.25, 0.22, 0.3), "el": "light", "moves": ["ring", "blink", "slam"], "enrage": ["lines"], "final": "cross", "minion": "hound"},
	"glutton": {"name": "Khokkosh the Ravenous", "hp": 6500, "dmg": 22, "speed": 1.8, "r": 1.15, "color": Color(0.7, 0.55, 0.4), "el": "fire", "moves": ["charge", "pools", "slam"], "enrage": ["summon"], "final": "rain", "minion": "bloat"},
	"osric": {"name": "The Brahmadaitya", "hp": 6000, "dmg": 21, "speed": 2.1, "r": 0.75, "color": Color(0.85, 0.82, 0.68), "el": "chaos", "moves": ["spiral", "summon", "fan"], "enrage": ["wave"], "final": "rain", "minion": "skeleton"},
	"thornmaw": {"name": "Shakchunni of the Sheora Tree", "hp": 9500, "dmg": 24, "speed": 2.0, "r": 1.1, "color": Color(0.2, 0.4, 0.15), "el": "phys", "moves": ["lines", "fan", "charge"], "enrage": ["pools", "spiral"], "final": "cross", "minion": "brute"},
	"vell": {"name": "Nishi, the Night Caller", "hp": 12000, "dmg": 25, "speed": 2.3, "r": 0.7, "color": Color(0.5, 0.75, 0.85), "el": "cold", "moves": ["wave", "ring", "blink"], "enrage": ["spiral", "slam"], "final": "cross", "minion": "acolyte"},
	"maelor": {"name": "Nikumbha, the Rakkhosh King", "hp": 24000, "dmg": 28, "speed": 2.4, "r": 1.1, "color": Color(0.1, 0.35, 0.55), "el": "cold", "moves": ["slam", "charge", "wave", "fan"], "enrage": ["spiral", "lines", "summon"], "final": "rain", "minion": "acolyte"},
	"mamdo": {"name": "Mamdo, the Grave Walker", "hp": 22000, "dmg": 24, "speed": 2.4, "r": 0.85, "color": Color(0.7, 0.75, 0.65), "el": "phys", "moves": ["slam", "cage"], "enrage": ["orbs"], "final": "rain", "minion": "mamdo"},
	"gechho": {"name": "Gechho Petni, the Hanging Wife", "hp": 26000, "dmg": 25, "speed": 2.2, "r": 0.9, "color": Color(0.45, 0.6, 0.35), "el": "chaos", "moves": ["pools", "orbs", "fan"], "enrage": ["cage"], "final": "lines", "minion": "haunt"},
	"overseer": {"name": "Neelkar, the Indigo Overseer", "hp": 34000, "dmg": 27, "speed": 2.3, "r": 0.95, "color": Color(0.2, 0.25, 0.65), "el": "phys", "moves": ["wall", "slam", "charge"], "enrage": ["sweep"], "final": "cross", "minion": "scarecrow"},
	"raghu": {"name": "Raghu, the Dacoit King", "hp": 34000, "dmg": 28, "speed": 2.7, "r": 0.8, "color": Color(0.55, 0.2, 0.2), "el": "fire", "moves": ["charge", "fan", "blink"], "enrage": ["rain"], "final": "sweep", "minion": "dacoit"},
	"moni": {"name": "The Jokkho of the Seven Jars", "hp": 42000, "dmg": 28, "speed": 2.0, "r": 1.1, "color": Color(0.85, 0.65, 0.2), "el": "light", "moves": ["ring", "pull", "pools"], "enrage": ["wall"], "final": "sweep", "minion": "taxman"},
	"baghui": {"name": "Baghui, the Man-Tiger", "hp": 52000, "dmg": 30, "speed": 2.9, "r": 1.0, "color": Color(0.9, 0.55, 0.15), "el": "phys", "moves": ["charge", "slam", "cage"], "enrage": ["pull"], "final": "cross", "minion": "dacoit"},
	"caller": {"name": "The Thousand Voices", "hp": 58000, "dmg": 30, "speed": 2.0, "r": 0.9, "color": Color(0.55, 0.75, 0.75), "el": "cold", "moves": ["orbs", "ring", "pull"], "enrage": ["spiral"], "final": "cage", "minion": "mamdo"},
	"zamindar": {"name": "Raktochosha, the Blood Landlord", "hp": 90000, "dmg": 33, "speed": 2.4, "r": 1.05, "color": Color(0.6, 0.08, 0.1), "el": "chaos", "moves": ["sweep", "fan", "pull", "slam"], "enrage": ["orbs", "cage", "summon"], "final": "rain", "minion": "taxman"},
	"karkat": {"name": "Karkata, the Crab Mother", "hp": 75000, "dmg": 34, "speed": 2.0, "r": 1.25, "color": Color(0.75, 0.3, 0.35), "el": "phys", "moves": ["charge", "slam", "summon"], "enrage": ["wall"], "final": "cross", "minion": "adder"},
	"moulder": {"name": "The Moulder Witch", "hp": 85000, "dmg": 34, "speed": 2.1, "r": 0.95, "color": Color(0.5, 0.65, 0.3), "el": "chaos", "moves": ["pools", "orbs", "summon"], "enrage": ["cage"], "final": "sweep", "minion": "rotcap"},
	"kalnagini": {"name": "Kalnagini, the Night Serpent", "hp": 100000, "dmg": 35, "speed": 2.6, "r": 0.95, "color": Color(0.1, 0.5, 0.4), "el": "chaos", "moves": ["lines", "fan", "blink"], "enrage": ["sweep", "spiral"], "final": "rain", "minion": "adder"},
	"pearl": {"name": "Shukti, the Pearl Mother", "hp": 100000, "dmg": 34, "speed": 1.8, "r": 1.2, "color": Color(0.95, 0.85, 0.9), "el": "cold", "moves": ["ring", "orbs", "wall"], "enrage": ["spiral"], "final": "cage", "minion": "mender"},
	"hawker": {"name": "The Marrow Merchant", "hp": 120000, "dmg": 36, "speed": 2.3, "r": 0.9, "color": Color(0.85, 0.8, 0.65), "el": "phys", "moves": ["wall", "summon", "cage"], "enrage": ["sweep"], "final": "orbs", "minion": "drummer"},
	"andha": {"name": "Andha, the Blind Ferryman", "hp": 140000, "dmg": 38, "speed": 2.2, "r": 0.9, "color": Color(0.3, 0.35, 0.5), "el": "cold", "moves": ["pull", "wave", "sweep"], "enrage": ["orbs"], "final": "lines", "minion": "eel"},
	"mani": {"name": "Manidhar, the Jewel-Hooded", "hp": 165000, "dmg": 39, "speed": 2.3, "r": 1.15, "color": Color(0.3, 0.8, 0.55), "el": "light", "moves": ["spiral", "lines", "charge"], "enrage": ["cage", "sweep"], "final": "wall", "minion": "eel"},
	"kaalnaag": {"name": "Kaal-Naag, of a Thousand Coils", "hp": 260000, "dmg": 42, "speed": 2.3, "r": 1.35, "color": Color(0.12, 0.3, 0.45), "el": "chaos", "moves": ["sweep", "wall", "slam", "pull"], "enrage": ["spiral", "cage", "orbs", "summon"], "final": "rain", "minion": "adder"},
}

# A named elite somewhere in each area, with moves borrowed from the bosses.
# moves can be: slam, charge, ring, fan, pools, blink, lines, wave, rain, cross
const BEASTS = {
	"saltshore": {"name": "Old Pincer", "type": "crab", "moves": ["slam"]},
	"reedmire": {"name": "Bloatthroat", "type": "spitter", "moves": ["fan", "pools"]},
	"gallows": {"name": "Ash-Jaw", "type": "hound", "moves": ["charge", "slam"]},
	"cellar": {"name": "The Granary King", "type": "crab", "moves": ["ring", "charge"]},
	"barrows": {"name": "Sergeant Rattle", "type": "skeleton", "moves": ["fan", "rain"]},
	"thornwood": {"name": "Rootback", "type": "brute", "moves": ["lines", "slam"]},
	"chapel": {"name": "Mother Murk", "type": "acolyte", "moves": ["ring", "blink", "pools"]},
	"keep": {"name": "The Royal Lantern", "type": "wisp", "moves": ["cross", "rain", "wave"]},
	"redroad": {"name": "Red Mane", "type": "dacoit", "moves": ["charge", "fan"]},
	"indigo": {"name": "The Straw Widow", "type": "scarecrow", "moves": ["slam", "cage"]},
	"works": {"name": "Vat Keeper", "type": "taxman", "moves": ["pools", "ring"]},
	"hollow": {"name": "Stilt-Walker Bishu", "type": "dacoit", "moves": ["charge", "lines"]},
	"court": {"name": "Counting Ghost", "type": "taxman", "moves": ["ring", "cage"]},
	"shal": {"name": "Old Stripe", "type": "dacoit", "moves": ["charge", "sweep"]},
	"well": {"name": "Echo of the Well", "type": "haunt", "moves": ["orbs", "ring"]},
	"haveli": {"name": "The Steward", "type": "scarecrow", "moves": ["pull", "wall"]},
	"sinkhole": {"name": "Snapjaw", "type": "shellback", "moves": ["slam", "ring"]},
	"roots": {"name": "Grandfather Cap", "type": "rotcap", "moves": ["pools", "cage"]},
	"steps": {"name": "Hood-Warden", "type": "adder", "moves": ["fan", "lines"]},
	"grotto": {"name": "Grit", "type": "shellback", "moves": ["ring", "charge"]},
	"market": {"name": "Head Drummer", "type": "drummer", "moves": ["slam", "wall"]},
	"ferry": {"name": "Lantern Coil", "type": "eel", "moves": ["orbs", "cross"]},
	"sanctum": {"name": "The Twice-Shed", "type": "adder", "moves": ["cross", "pull"]},
	"throne": {"name": "Throne Guard", "type": "shellback", "moves": ["sweep", "slam"]},
}

# Areas of each act. "next" areas unlock when this area's boss dies.
const ACTS = [
	{"name": "Act 1: The Tide Country", "areas": ["saltshore", "reedmire", "gallows", "cellar", "barrows", "thornwood", "chapel", "keep"]},
	{"name": "Act 2: The Red Soil", "areas": ["redroad", "indigo", "works", "hollow", "court", "shal", "well", "haveli"]},
	{"name": "Act 3: The Under-River", "areas": ["sinkhole", "roots", "steps", "grotto", "market", "ferry", "sanctum", "throne"]},
]

const AREAS = {
	"saltshore": {"name": "Char Island", "level": 1, "floor": Color(0.55, 0.5, 0.36), "wall": Color(0.3, 0.38, 0.45), "monsters": ["wretch", "crab"], "boss": "gorm", "rooms": 7, "next": ["reedmire"]},
	"reedmire": {"name": "Reed Marsh", "level": 3, "floor": Color(0.27, 0.34, 0.2), "wall": Color(0.16, 0.24, 0.17), "monsters": ["wretch", "spitter", "crab"], "boss": "leech", "rooms": 8, "next": ["gallows"]},
	"gallows": {"name": "Burning Ghat Road", "level": 5, "floor": Color(0.38, 0.3, 0.23), "wall": Color(0.22, 0.17, 0.15), "monsters": ["hound", "wretch", "bloat"], "boss": "magistrate", "rooms": 8, "next": ["barrows", "cellar"]},
	"cellar": {"name": "Sunken Granary (optional)", "level": 7, "floor": Color(0.25, 0.3, 0.33), "wall": Color(0.14, 0.17, 0.2), "monsters": ["bloat", "crab", "spitter"], "boss": "glutton", "rooms": 6, "next": []},
	"barrows": {"name": "Old Banyan Grove", "level": 7, "floor": Color(0.32, 0.31, 0.3), "wall": Color(0.2, 0.19, 0.22), "monsters": ["skeleton", "wretch", "bloat"], "boss": "osric", "rooms": 9, "next": ["thornwood"]},
	"thornwood": {"name": "Mangrove Deep", "level": 9, "floor": Color(0.22, 0.3, 0.17), "wall": Color(0.12, 0.2, 0.1), "monsters": ["brute", "hound", "spitter", "wisp"], "boss": "thornmaw", "rooms": 9, "next": ["chapel"]},
	"chapel": {"name": "Drowned Temple Town", "level": 11, "floor": Color(0.3, 0.36, 0.44), "wall": Color(0.17, 0.2, 0.3), "monsters": ["acolyte", "skeleton", "wisp", "wretch"], "boss": "vell", "rooms": 9, "next": ["keep"]},
	"keep": {"name": "Palace of the Rakkhosh", "level": 13, "floor": Color(0.2, 0.3, 0.38), "wall": Color(0.1, 0.16, 0.24), "monsters": ["acolyte", "brute", "wisp", "skeleton", "bloat"], "boss": "maelor", "rooms": 10, "next": ["redroad"]},
	"redroad": {"name": "Red Clay Road", "level": 15, "floor": Color(0.55, 0.27, 0.18), "wall": Color(0.28, 0.34, 0.16), "monsters": ["mamdo", "kite", "dacoit"], "boss": "mamdo", "rooms": 8, "next": ["indigo"], "scene": "forest"},
	"indigo": {"name": "Indigo Fields", "level": 16, "floor": Color(0.42, 0.3, 0.2), "wall": Color(0.16, 0.18, 0.42), "monsters": ["scarecrow", "kite", "mamdo"], "boss": "gechho", "rooms": 8, "next": ["works"], "scene": "forest"},
	"works": {"name": "Ruined Indigo Works", "level": 18, "floor": Color(0.36, 0.34, 0.36), "wall": Color(0.3, 0.2, 0.35), "monsters": ["scarecrow", "taxman", "dacoit"], "boss": "overseer", "rooms": 9, "next": ["court", "hollow"], "scene": "brick"},
	"hollow": {"name": "Dacoit's Hollow (optional)", "level": 19, "floor": Color(0.3, 0.24, 0.2), "wall": Color(0.18, 0.3, 0.14), "monsters": ["dacoit", "kite", "haunt"], "boss": "raghu", "rooms": 7, "next": [], "scene": "forest"},
	"court": {"name": "Weeping Courtyard", "level": 19, "floor": Color(0.5, 0.44, 0.34), "wall": Color(0.45, 0.22, 0.16), "monsters": ["taxman", "mamdo", "haunt"], "boss": "moni", "rooms": 9, "next": ["shal"], "scene": "brick"},
	"shal": {"name": "Shal Forest", "level": 21, "floor": Color(0.33, 0.28, 0.16), "wall": Color(0.14, 0.3, 0.14), "monsters": ["kite", "haunt", "dacoit", "scarecrow"], "boss": "baghui", "rooms": 9, "next": ["well"], "scene": "forest"},
	"well": {"name": "Well of Voices", "level": 22, "floor": Color(0.28, 0.3, 0.3), "wall": Color(0.2, 0.22, 0.26), "monsters": ["haunt", "mamdo", "taxman"], "boss": "caller", "rooms": 9, "next": ["haveli"], "scene": "brick"},
	"haveli": {"name": "The Blood Haveli", "level": 24, "floor": Color(0.34, 0.16, 0.18), "wall": Color(0.38, 0.14, 0.12), "monsters": ["taxman", "scarecrow", "mamdo", "haunt", "kite"], "boss": "zamindar", "rooms": 10, "next": ["sinkhole"], "scene": "brick"},
	"sinkhole": {"name": "The Sinkhole", "level": 26, "floor": Color(0.24, 0.3, 0.32), "wall": Color(0.16, 0.2, 0.26), "monsters": ["adder", "eel", "rotcap"], "boss": "karkat", "rooms": 8, "next": ["roots"], "scene": "cave"},
	"roots": {"name": "Root Caverns", "level": 27, "floor": Color(0.3, 0.25, 0.22), "wall": Color(0.24, 0.18, 0.14), "monsters": ["adder", "drummer", "rotcap"], "boss": "moulder", "rooms": 9, "next": ["steps"], "scene": "cave"},
	"steps": {"name": "Serpent Steps", "level": 29, "floor": Color(0.32, 0.36, 0.3), "wall": Color(0.18, 0.3, 0.24), "monsters": ["adder", "eel", "shellback", "mender"], "boss": "kalnagini", "rooms": 9, "next": ["market", "grotto"], "scene": "cave"},
	"grotto": {"name": "Pearl Grotto (optional)", "level": 30, "floor": Color(0.4, 0.42, 0.5), "wall": Color(0.3, 0.34, 0.5), "monsters": ["mender", "eel", "shellback"], "boss": "pearl", "rooms": 7, "next": [], "scene": "cave"},
	"market": {"name": "The Bone Market", "level": 30, "floor": Color(0.38, 0.34, 0.28), "wall": Color(0.32, 0.26, 0.2), "monsters": ["drummer", "mender", "rotcap", "adder"], "boss": "hawker", "rooms": 9, "next": ["ferry"], "scene": "cave"},
	"ferry": {"name": "The Black Ferry", "level": 32, "floor": Color(0.2, 0.22, 0.3), "wall": Color(0.1, 0.12, 0.2), "monsters": ["eel", "mender", "shellback", "drummer"], "boss": "andha", "rooms": 9, "next": ["sanctum"], "scene": "cave"},
	"sanctum": {"name": "Coil Sanctum", "level": 33, "floor": Color(0.22, 0.34, 0.34), "wall": Color(0.12, 0.24, 0.28), "monsters": ["adder", "shellback", "mender", "eel", "drummer"], "boss": "mani", "rooms": 9, "next": ["throne"], "scene": "cave"},
	"throne": {"name": "The Serpent Throne", "level": 35, "floor": Color(0.18, 0.26, 0.3), "wall": Color(0.08, 0.2, 0.2), "monsters": ["adder", "eel", "shellback", "drummer", "mender", "rotcap"], "boss": "kaalnaag", "rooms": 10, "next": [], "scene": "cave"},
}
