extends RefCounted
# Character building: boss Hearts and Awakenings (the passive tree is in passives.gd).
#
# Stat keys are added together from gear, passives and Awakening (see hero.gd).

# ---------- Hearts ----------
# Each boss leaves its Heart behind. A Heart fits into one class skill and
# changes what the skill does (see world.gd).
const HEARTS = {
	"hungry": {"name": "Hungry Heart", "boss": "gorm", "color": Color(0.45, 0.75, 0.7), "text": "Hits drag enemies toward you and heal you for 4% of the damage."},
	"weeping": {"name": "Weeping Heart", "boss": "leech", "color": Color(0.8, 0.35, 0.6), "text": "Hits leave a pool of venom that keeps burning enemies."},
	"headless": {"name": "Headless Heart", "boss": "magistrate", "color": Color(1.0, 0.9, 0.35), "text": "Lightning leaps from each enemy hit to two others."},
	"ravenous": {"name": "Ravenous Heart", "boss": "glutton", "color": Color(1.0, 0.3, 0.2), "text": "Costs life instead of mana. 70% more damage."},
	"ascetic": {"name": "Ascetic Heart", "boss": "osric", "color": Color(0.9, 0.88, 0.75), "text": "A spirit repeats the skill a moment later at half strength."},
	"thorn": {"name": "Thorn Heart", "boss": "thornmaw", "color": Color(0.35, 0.8, 0.3), "text": "Roots burst from the ground where you aim, holding enemies still."},
	"night": {"name": "Night Heart", "boss": "vell", "color": Color(0.55, 0.65, 1.0), "text": "The skill also sends spirit bolts out in every direction."},
	"demon": {"name": "Demon Heart", "boss": "maelor", "color": Color(1.0, 0.55, 0.1), "text": "40% larger area and 30% more damage."},
	"outlaw": {"name": "Oath Heart", "boss": "raghu", "color": Color(0.85, 0.45, 0.4), "text": "35% shorter cooldown, 20% less damage."},
	"tiger": {"name": "Wolf Heart", "boss": "baghui", "color": Color(1.0, 0.65, 0.2), "text": "45% more damage to enemies above half life."},
	"hoard": {"name": "Hoard Heart", "boss": "moni", "color": Color(0.95, 0.8, 0.3), "text": "Killing with this skill restores 6% of life and mana."},
	"debt": {"name": "Hel's Heart", "boss": "zamindar", "color": Color(0.75, 0.15, 0.2), "text": "A hit strikes again a second later as a burst."},
	"serpent": {"name": "Serpent Heart", "boss": "kalnagini", "color": Color(0.3, 0.75, 0.55), "text": "Hits load enemies with heavy venom."},
	"ferry": {"name": "Ferry Heart", "boss": "andha", "color": Color(0.55, 0.6, 0.8), "text": "Using the skill wards you: 30% less damage for 1.5s."},
	"jewel": {"name": "Jewel Heart", "boss": "mani", "color": Color(0.5, 1.0, 0.75), "text": "Leaves a jewel that shoots enemies for 4s."},
	"coil": {"name": "Coil Heart", "boss": "kaalnaag", "color": Color(0.3, 0.55, 0.9), "text": "Hits shock, and freeze one time in five."},
	"stone": {"name": "Stone Heart", "boss": "shila", "color": Color(0.7, 0.7, 0.65), "text": "Hits shove enemies away and deal 25% more damage."},
	"storm": {"name": "Storm Heart", "boss": "jhor", "color": Color(0.6, 0.7, 1.0), "text": "Once a second a hit calls down a bolt for 150% of its damage."},
	"lamp": {"name": "Lamp Heart", "boss": "kupi", "color": Color(1.0, 0.75, 0.35), "text": "Using the skill restores 6% of your life."},
	"hawk": {"name": "Hawk Heart", "boss": "bajpakhi", "color": Color(0.9, 0.85, 0.45), "text": "Using the skill gives 25% speed and movement for 2s."},
	"pyre": {"name": "Pyre Heart", "boss": "chita", "color": Color(1.0, 0.45, 0.15), "text": "Enemies killed by the skill explode."},
	"chain": {"name": "Chain Heart", "boss": "shikol", "color": Color(0.6, 0.6, 0.72), "text": "Hits bind enemies in place, once every 2s."},
	"ash": {"name": "Ash Heart", "boss": "mashan", "color": Color(0.75, 0.72, 0.7), "text": "Every hit sets a fierce burn."},
	"hunter": {"name": "Hunter's Heart", "boss": "first", "color": Color(1.0, 0.2, 0.35), "text": "80% more damage to enemies below 35% life."},
}

static func heart_of(boss):
	for k in HEARTS:
		if HEARTS[k].boss == boss: return k
	return ""

# ---------- Awakenings ----------
# Three per class. Killing Cerberus lets you choose one and take two of its
# four gifts; killing the Thanatos grants all four.
const AWAKENINGS = {
	"Warlord": {"cls": "reaver", "nodes": [
		["Rallying Cry", "Buffs last 60% longer and give 25% more damage.", {"buff_dur": 60, "buff_power": 25}],
		["Iron Banner", "30% more armour, +12% block.", {"armor_pct": 30, "block": 12}],
		["Commander", "A damaging aura burns enemies around you.", {"aura": 0.35}],
		["Unstoppable", "Take 12% less damage, 10% movement speed.", {"less_taken": 12, "move": 10}]]},
	"Bloodsworn": {"cls": "reaver", "nodes": [
		["Crimson Thirst", "4% of damage leeched as life.", {"leech": 4}],
		["Desperation", "Up to 60% more damage when below half life.", {"low_life": 60}],
		["Gorge", "Killing an enemy restores 4% life.", {"kill_heal": 4}],
		["Living Blood", "25% more maximum life, 6 life per second.", {"life_pct": 25, "regen": 6}]]},
	"Earthshaker": {"cls": "reaver", "nodes": [
		["Aftershock", "Slams and swings are followed by an aftershock.", {"aftershock": 1}],
		["Fault Lines", "35% larger areas.", {"area": 35}],
		["Magma Heart", "Hits set enemies on fire, +40% fire damage.", {"ignite": 100, "dmg_fire": 40}],
		["Mountain", "20% more life and 30% more armour.", {"life_pct": 20, "armor_pct": 30}]]},
	"Longshot": {"cls": "strider", "nodes": [
		["Far Sight", "Up to 50% more damage to distant enemies.", {"far": 50}],
		["Through and Through", "Projectiles pierce 2 more enemies.", {"pierce": 2}],
		["Killer Instinct", "+12% critical chance, +50% critical damage.", {"crit": 12, "crit_multi": 50}],
		["Heavy Draw", "30% more damage.", {"dmg_more": 30}]]},
	"Trapwright": {"cls": "strider", "nodes": [
		["Twin Mechanism", "Traps and totems are placed twice.", {"extra_deploy": 1}],
		["Quick Hands", "25% shorter cooldowns.", {"cdr": 25}],
		["Shrapnel", "Enemies you kill explode.", {"explode": 12}],
		["Engineer", "60% more trap and totem damage.", {"deploy_dmg": 60}]]},
	"Windrunner": {"cls": "strider", "nodes": [
		["Tailwind", "20% movement speed.", {"move": 20}],
		["Untouchable", "25% chance to evade hits.", {"evade": 25}],
		["Gale Arrows", "+2 projectiles.", {"proj_add": 2}],
		["Momentum", "35% more damage while moving.", {"moving": 35}]]},
	"Pyromancer": {"cls": "arcanist", "nodes": [
		["Kindling", "All hits set enemies on fire.", {"ignite": 100}],
		["Inferno", "+70% fire damage.", {"dmg_fire": 70}],
		["Combustion", "Enemies you kill explode.", {"explode": 18}],
		["Phoenix", "+30% fire resistance, 5 mana per second, 15% more life.", {"res_fire": 30, "mregen": 5, "life_pct": 15}]]},
	"Frostweaver": {"cls": "arcanist", "nodes": [
		["Rime", "All hits chill, 10% chance to freeze.", {"chill": 100, "freeze_chance": 10}],
		["Shatter", "Chilled or frozen enemies burst into ice when killed.", {"shatter": 25}],
		["Winter's Bite", "40% more damage to chilled or frozen enemies.", {"vs_chilled": 40}],
		["Glacial Armour", "Take 15% less damage.", {"less_taken": 15}]]},
	"Stormcaller": {"cls": "arcanist", "nodes": [
		["Static", "50% chance to shock.", {"shock": 50}],
		["Forked Bolts", "Chains jump 3 more times, +1 projectile.", {"chain_add": 3, "proj_add": 1}],
		["Tempest", "Lightning strikes a nearby enemy every second.", {"storm": 1.0}],
		["Surge", "25% cast speed, +40% lightning damage.", {"speed": 25, "dmg_light": 40}]]},
	"Lightbearer": {"cls": "warden", "nodes": [
		["Radiance", "A burning aura surrounds you.", {"aura": 0.45}],
		["Grace", "Regenerate 3% of life per second.", {"regen_pct": 3}],
		["Dawn", "40% larger areas, effects last 30% longer.", {"area": 40, "dur": 30}],
		["Zeal", "35% increased mana, +6 mana per second.", {"mana_pct": 35, "mregen": 6}]]},
	"Oathkeeper": {"cls": "warden", "nodes": [
		["Shield Vow", "+25% block chance.", {"block": 25}],
		["Plate Vow", "60% more armour.", {"armor_pct": 60}],
		["Blood Vow", "25% more maximum life.", {"life_pct": 25}],
		["Sworn Defender", "Take 15% less damage, +20% all resistances.", {"less_taken": 15, "res_all": 20}]]},
	"Justiciar": {"cls": "warden", "nodes": [
		["Verdict", "40% more damage to rares and bosses.", {"boss_more": 40}],
		["Execution", "Instantly kill enemies below 10% life.", {"cull": 10}],
		["Divine Wrath", "Lightning strikes a nearby enemy every second.", {"storm": 0.9}],
		["Conviction", "25% more damage.", {"dmg_more": 25}]]},
	"Nightblade": {"cls": "shade", "nodes": [
		["Assassinate", "+20% critical chance.", {"crit": 20}],
		["Deep Cuts", "+80% critical damage.", {"crit_multi": 80}],
		["Slip Away", "Dodge roll recovers twice as fast.", {"dodge_cdr": 50}],
		["Ambush", "60% more damage to enemies at full life.", {"vs_full": 60}]]},
	"Venomancer": {"cls": "shade", "nodes": [
		["Toxins", "All hits poison.", {"poison": 100}],
		["Virulence", "70% more poison and burn damage.", {"dot": 70}],
		["Contagion", "Poisoned enemies spread their poison when they die.", {"spread": 1}],
		["Antivenom", "+40% chaos resistance, 2% of damage leeched.", {"res_chaos": 40, "leech": 2}]]},
	"Phantom": {"cls": "shade", "nodes": [
		["Mirage", "30% chance to evade hits.", {"evade": 30}],
		["Many Shadows", "Totems, echoes and traps are placed twice.", {"extra_deploy": 1}],
		["Living Shadow", "60% more echo damage, effects last 40% longer.", {"deploy_dmg": 60, "dur": 40}],
		["Veil", "A chaotic aura surrounds you.", {"aura": 0.35}]]},
	"Ironfist": {"cls": "brawler", "nodes": [
		["Hard Knuckles", "35% more damage.", {"dmg_more": 35}],
		["Iron Skin", "50% more armour, take 8% less damage.", {"armor_pct": 50, "less_taken": 8}],
		["Thunderclap", "Swings are followed by an aftershock.", {"aftershock": 1}],
		["Breaker", "40% more damage to rares and bosses.", {"boss_more": 40}]]},
	"Tempest Disciple": {"cls": "brawler", "nodes": [
		["Storm Step", "Lightning strikes a nearby enemy every second.", {"storm": 0.8}],
		["Ice Palm", "All hits chill, 10% chance to freeze.", {"chill": 100, "freeze_chance": 10}],
		["Flowing Water", "20% attack speed, 15% movement speed.", {"speed": 20, "move": 15}],
		["Inner Storm", "+60% elemental damage, 50% chance to shock.", {"inc_elem": 60, "shock": 50}]]},
	"Beastheart": {"cls": "brawler", "nodes": [
		["Frenzy", "Kills grant stacking attack and movement speed.", {"rage": 1}],
		["Thick Hide", "30% more maximum life.", {"life_pct": 30}],
		["Devour", "Killing an enemy restores 4% life.", {"kill_heal": 4}],
		["Apex", "Up to 50% more damage when below half life.", {"low_life": 50}]]},
}

const STAT_TEXT = {
	"str": "+%d strength", "dex": "+%d dexterity", "int": "+%d intelligence", "inc_dmg": "%d%% increased damage",
	"inc_elem": "%d%% increased elemental damage", "life_pct": "%d%% maximum life", "mana_pct": "%d%% maximum mana",
	"armor_pct": "%d%% armour", "res_all": "+%d%% all resistances", "regen": "+%d life per second", "mregen": "+%d mana per second",
	"block": "+%d%% block chance", "speed": "%d%% attack and cast speed", "cdr": "%d%% shorter cooldowns", "crit": "+%d%% critical chance",
	"crit_multi": "+%d%% critical damage", "dmg_fire": "%d%% increased fire damage", "dmg_light": "%d%% increased lightning damage",
	"dmg_chaos": "%d%% increased chaos damage", "dmg_phys": "%d%% increased physical damage", "leech": "%d%% of damage leeched",
	"poison": "%d%% chance to poison", "dot": "%d%% more poison and burn damage", "evade": "%d%% chance to evade",
	"move": "%d%% movement speed", "pierce": "Projectiles pierce %d more", "kill_heal": "Kills restore %d%% life",
	"flask": "%d%% stronger flasks", "buff_dur": "Buffs last %d%% longer", "buff_power": "%d%% stronger buffs",
	"area": "%d%% larger areas", "low_life": "Up to %d%% more damage when badly hurt", "dmg_more": "%d%% more damage",
	"less_taken": "Take %d%% less damage", "ignite": "%d%% chance to set on fire", "boss_more": "%d%% more damage to rares and bosses",
	"aftershock": "Slams and swings strike twice", "vs_full": "%d%% more damage to unhurt enemies", "proj_add": "+%d projectiles",
	"far": "Up to %d%% more damage from far away", "dodge_cdr": "Dodge recovers %d%% faster", "deploy_dmg": "%d%% more totem and trap damage",
	"explode": "Slain enemies explode", "extra_deploy": "Totems and traps are placed twice", "elem_more": "%d%% more elemental damage",
	"chill": "%d%% chance to chill", "freeze_chance": "%d%% chance to freeze", "vs_chilled": "%d%% more damage to chilled enemies",
	"shock": "%d%% chance to shock", "chain_add": "Chains jump %d more times", "storm": "Lightning strikes nearby enemies",
	"cull": "Kill enemies below %d%% life", "aura": "A burning aura surrounds you", "regen_pct": "Regenerate %.1f%% life per second",
	"dur": "Effects last %d%% longer", "spread": "Poison spreads on death",
}

static func stat_lines(stats):
	var out = []
	for k in stats:
		if STAT_TEXT.has(k):
			var text = STAT_TEXT[k]
			if stats[k] < 0 and " more " in text:
				out.append(text.replace(" more ", " less ") % -stats[k])
				continue
			out.append(text % stats[k] if "%d" in text or "%.1f" in text else text)
	return out
