extends RefCounted
# Quests, the hidden reliquaries, and where every unique item comes from.

const D = preload("res://scripts/data.gd")
const BAL = preload("res://scripts/balance.gd")

# areas with a walled reliquary, and who keeps it
const VAULTS = {
	"gallows": "The Ash Warden", "barrows": "Keeper of the Mass Grave", "chapel": "The Still Handmaid",
	"indigo": "The Rime Sentinel", "court": "Warden of the Hoard", "shal": "The Iron Alpha",
	"roots": "The Rot Gardener", "market": "Teller of Bones", "sanctum": "The Coiled Guardian",
	"terraces": "The Thorn Lord", "peaks": "The Fell Watcher", "shrine": "Guardian of the Ring",
	"pyres": "The Cinder Marshal", "river": "The Ash Tollman", "chains": "The Link Breaker",
}

# every unique has one source: ["boss", area], ["vault", area] or ["quest", id]
# [name, slot, type, stats, flavour, source kind, source]
const UNIQUES = [
	# act 1
	["Crown of the Tide", "helm", "helm", {"life": 45, "mana": 40, "res_cold": 30, "rarity": 25}, "Heavy with water that never drains.", "boss", "reedmire"],
	["Cyclops Loop", "ring", "ring", {"leech": 2, "life": 35, "rarity": 30}, "Always hungry.", "boss", "cellar"],
	["The Long Silence", "weapon", "bow", {"inc_dmg": 45, "crit": 20, "speed": 10}, "No one hears the second arrow.", "boss", "thornwood"],
	["Bellringer", "weapon", "mace", {"inc_dmg": 100, "str": 20}, "The temple bell's clapper.", "boss", "keep"],
	["Widow's Needle", "weapon", "dagger", {"inc_dmg": 50, "crit": 25, "dex": 18}, "Small wound, long funeral.", "vault", "gallows"],
	["Gravedigger", "weapon", "axe", {"inc_dmg": 90, "leech": 3, "speed": -10}, "Every hole needs filling.", "vault", "barrows"],
	["Cinder Tongue", "weapon", "wand", {"inc_elem": 75, "speed": 18, "res_fire": 25}, "It whispers. It burns.", "vault", "chapel"],
	["Boatman's Oath", "weapon", "sword", {"inc_dmg": 60, "res_cold": 30, "life": 30}, "It still smells of brine.", "quest", "a1m3"],
	["Hangman's Cord", "belt", "belt", {"life": 50, "str": 15, "regen": 6}, "The headless one still looks for it.", "quest", "a1s4"],
	# act 2
	["Glamr's Grip", "gloves", "gloves", {"add_dmg": 14, "str": 22, "res_cold": 25, "life": 40}, "It has not let go of anything yet.", "boss", "redroad"],
	["Oathbreaker's Band", "ring", "ring", {"inc_dmg": 35, "speed": 14, "res_chaos": -15, "leech": 2}, "He swore on it. Twice.", "boss", "hollow"],
	["Norn-Spun Hood", "helm", "helm", {"mana": 70, "mregen": 7, "int": 24, "inc_elem": 25}, "Every thread is somebody.", "boss", "well"],
	["Hel's Half", "body", "body", {"armor": 130, "life": 100, "res_cold": 30, "res_chaos": 25}, "One side of it is warm.", "boss", "haveli"],
	["Rimewalkers", "boots", "boots", {"move": 26, "res_cold": 40, "armor": 40, "life": 40}, "They leave frost in summer.", "vault", "indigo"],
	["Andvari's Curse", "ring", "ring", {"rarity": 60, "life": 30, "str": 12, "dex": 12}, "Lucky for a while.", "vault", "court"],
	["Wolfjaw", "weapon", "claw", {"inc_dmg": 80, "crit": 22, "leech": 3}, "It closes by itself.", "vault", "shal"],
	["Skaldsong", "weapon", "staff", {"inc_elem": 90, "mana": 60, "speed": 12}, "Hums the verse you forgot.", "quest", "a2m3"],
	["The Unbroken", "offhand", "shield", {"armor": 110, "life": 60, "res_fire": 20, "res_cold": 20, "res_light": 20}, "Seven owners. No dents.", "quest", "a2s4"],
	# act 3
	["Serpent's Kiss", "weapon", "dagger", {"inc_dmg": 110, "crit": 25, "speed": 15, "res_chaos": 30}, "Do not test the edge.", "boss", "steps"],
	["River Maw Hide", "body", "body", {"armor": 170, "life": 130, "regen": 14}, "Still a little damp.", "boss", "grotto"],
	["The Blind Oar", "weapon", "spear", {"inc_dmg": 130, "str": 30, "life": 60}, "Steered by sound alone.", "boss", "ferry"],
	["Coil of Apophis", "belt", "belt", {"life": 100, "res_chaos": 35, "str": 25, "regen": 10}, "It tightens at dawn.", "boss", "throne"],
	["Lotus Eye", "amulet", "amulet", {"inc_elem": 55, "int": 30, "mregen": 9, "res_chaos": 20}, "It blooms in the dark.", "vault", "roots"],
	["Feather of Truth", "amulet", "amulet", {"crit": 20, "speed": 16, "life": 60, "rarity": 25}, "Heavier than a guilty heart.", "vault", "market"],
	["Jewelled Carapace", "helm", "helm", {"armor": 90, "life": 90, "res_light": 40, "res_fire": 20}, "Sheds its shine for no one.", "vault", "sanctum"],
	["Dawnbringer", "weapon", "mace", {"inc_dmg": 150, "inc_elem": 40, "res_fire": 30}, "The sun's spare key.", "quest", "a3m3"],
	["Scarab Signet", "ring", "ring", {"inc_dmg": 30, "life": 70, "armor": 50, "leech": 2}, "It rolls uphill.", "quest", "a3s4"],
	# act 4
	["Evil Eye", "offhand", "focus", {"inc_elem": 85, "crit": 18, "mana": 80}, "Keep the lid shut.", "boss", "cloudfoot"],
	["Winter Crone's Shawl", "body", "body", {"armor": 150, "life": 150, "res_cold": 45, "mana": 60}, "One flame for each patch.", "boss", "lamphall"],
	["Dolmen Fists", "gloves", "gloves", {"armor": 120, "add_dmg": 30, "str": 35, "speed": -8}, "Three stones each.", "boss", "gorge"],
	["Crow Queen's Mantle", "helm", "helm", {"inc_dmg": 40, "crit": 18, "life": 100, "res_light": 35}, "She will want it back.", "boss", "summit"],
	["Horn of the Wild", "offhand", "quiver", {"inc_dmg": 70, "speed": 20, "dex": 35}, "Arrows come back hungry.", "vault", "terraces"],
	["Fellstriders", "boots", "boots", {"move": 32, "dex": 30, "life": 70, "res_light": 30}, "Never once slipped.", "vault", "peaks"],
	["Ogham Loop", "ring", "ring", {"inc_elem": 40, "mregen": 8, "int": 30, "life": 40}, "The notches spell a name.", "vault", "shrine"],
	["Claiomh Solais", "weapon", "sword", {"inc_dmg": 180, "crit": 20, "res_light": 30}, "It gives its own light.", "quest", "a4m3"],
	["Druid's Girdle", "belt", "belt", {"life": 130, "regen": 18, "mana": 60}, "Green at the knots.", "quest", "a4s4"],
	# act 5
	["Garm's Collar", "amulet", "amulet", {"life": 110, "res_fire": 30, "res_cold": 30, "res_light": 30}, "The tag says nothing kind.", "boss", "ashgate"],
	["Twin-Head Helm", "helm", "helm", {"armor": 130, "life": 110, "int": 35, "str": 35}, "It argues at night.", "boss", "ossuary"],
	["Surtr's Ember", "weapon", "axe", {"inc_dmg": 200, "inc_elem": 70, "speed": -8, "res_fire": 40}, "Carry it by the cold end.", "boss", "ghat"],
	["The Last Spear", "weapon", "spear", {"inc_dmg": 210, "crit": 25, "speed": 15, "leech": 3}, "Thrown once a world.", "boss", "last"],
	["Pyre Treads", "boots", "boots", {"move": 30, "res_fire": 45, "life": 100, "armor": 70}, "Walk out of anything.", "vault", "pyres"],
	["Ashen Ward", "offhand", "shield", {"armor": 220, "life": 120, "res_fire": 35, "res_chaos": 25}, "Burnt once. Never again.", "vault", "river"],
	["Gleipnir", "belt", "belt", {"str": 45, "dex": 45, "life": 90, "speed": 10}, "Made of things that don't exist.", "vault", "chains"],
	["Draupnir", "ring", "ring", {"rarity": 50, "inc_dmg": 40, "inc_elem": 40, "life": 60}, "It drips more gold.", "quest", "a5m3"],
	["Volva's Staff", "weapon", "staff", {"inc_elem": 190, "mana": 120, "mregen": 10, "speed": 14}, "She saw who would hold it.", "quest", "a5s4"],
]

# [id, act, main?, giver, title, goal, area, how many, what they say, what they say after]
const QUESTS = [
	["a1m1", 0, true, "charon", "The Gate Hound", "boss", "gallows", 1, "Three heads bar the road. Nothing I ferry gets past. End it.", "The road is open. I almost miss the barking."],
	["a1m2", 0, true, "charon", "The Chained Bull", "boss", "thornwood", 1, "Something walks the Labyrinth and drags its chain. Still it.", "The stone is quiet. Good."],
	["a1m3", 0, true, "charon", "Death's Own Lord", "boss", "keep", 1, "Thanatos will not let the river run. Take his palace.", "The river moves. Take this. I was saving it for a fare that paid."],
	["a1s1", 0, false, "atalanta", "Bloatthroat", "beast", "reedmire", 1, "A toad as big as a cart sits in the marsh. I want it gone.", "You smell of it. Well done."],
	["a1s2", 0, false, "thalia", "The Green Cord", "vault", "barrows", 1, "His cord may be locked in a reliquary in the Field of the Unburied. Please look.", "It is his. Thank you. Truly."],
	["a1s3", 0, false, "smith", "Shells for the Forge", "kill", "saltshore", 40, "Clear the shore. I can use what's left of them.", "Plenty of shell. Fine work."],
	["a1s4", 0, false, "orpheus", "The Hungry One", "boss", "cellar", 1, "The Cyclops ate my travelling friend. He had a good voice.", "Then I'll hum for him. Once. Here, this was his."],
	# act 2
	["a2m1", 1, true, "hakon", "My Own Hall", "boss", "works", 1, "Hrimgrim sleeps in my high seat. Wake him badly.", "Smells of giant. Mine again."],
	["a2m2", 1, true, "hakon", "The Keeper of the Well", "boss", "well", 1, "The Norn has frozen our fates in place. Unpick it.", "The threads move. I feel older already."],
	["a2m3", 1, true, "hakon", "Queen of the Dead", "boss", "haveli", 1, "Hel holds my sons. Go and argue with her. Loudly.", "They rest now. This was my skald's. Carry it well."],
	["a2s1", 1, false, "yrsa", "Something on the Fjord", "beast", "redroad", 1, "Big tracks on the fjord. Deeper than they should be.", "That was the one. Good hunting."],
	["a2s2", 1, false, "sigrun", "The Hoard's Warden", "vault", "court", 1, "A sealed reliquary lies in the Gold-Drowned Hall. Open it before the wrong hand does.", "I saw you open it. You looked surprised."],
	["a2s3", 1, false, "smith", "Rime and Iron", "kill", "indigo", 45, "Thin out the Fields of Rime so my ore carts can pass.", "Carts are through. Drinks are on the carts."],
	["a2s4", 1, false, "eyvind", "The Oathbreaker", "boss", "hollow", 1, "Ragnvald broke every oath. Break him; I need an ending.", "What an ending. His shield should be yours."],
	# act 3
	["a3m1", 2, true, "nebwe", "Venom on the Stair", "boss", "steps", 1, "Wadjet poisons the way to the temple. Clear it.", "The stair is clean. We may climb again."],
	["a3m2", 2, true, "nebwe", "The Blind Boat", "boss", "ferry", 1, "The sun's barque is steered by a blind man. Relieve him.", "The boat runs true."],
	["a3m3", 2, true, "nebwe", "Return the Sun", "boss", "throne", 1, "Apophis has the dawn in his coils. Take it back.", "Morning. Take this. It was forged to wait for one."],
	["a3s1", 2, false, "neferu", "What Crawls Below", "beast", "sinkhole", 1, "Something in the black silt drags my wrapped ones off.", "They stay where I put them now."],
	["a3s2", 2, false, "imhet", "The Sealed Ledger", "vault", "market", 1, "A ledger is locked in a Necropolis reliquary. Fetch what is in it.", "The sums are wrong. Still, a fine find."],
	["a3s3", 2, false, "vendor", "Safe Roads", "kill", "roots", 45, "My caravans rot in the Lotus Caverns. Cull what's there.", "Goods are moving. You've earned a cut."],
	["a3s4", 2, false, "mahaf", "The River Maw", "boss", "grotto", 1, "Something ate my spare oar, and the boat. Drowned Treasury.", "No boat left? Ah. Have his signet then."],
	# act 4
	["a4m1", 3, true, "niamh", "Thunder in the Tower", "boss", "monastery", 1, "The Hawk nests in the abbey. Its storms reach even here.", "The bells are quiet."],
	["a4m2", 3, true, "niamh", "The Hungry Circle", "boss", "shrine", 1, "Crom's priest feeds his stones on my people. Stop him.", "The circle starves."],
	["a4m3", 3, true, "niamh", "Crown of Storms", "boss", "summit", 1, "The Morrigan gathers the dead for war. Go up to her.", "The crows are leaving. Take the bright sword. It chose."],
	["a4s1", 3, false, "mab", "The Thing on the Moors", "beast", "cloudfoot", 1, "Something on the moors has my cat worried. Deal with it.", "The cat sleeps. High praise."],
	["a4s2", 3, false, "vendor", "Fair Gold", "vault", "terraces", 1, "There's a locked reliquary in the Blackthorn Hills. Real gold, I'm told.", "It didn't turn into leaves. Marvellous."],
	["a4s3", 3, false, "smith", "Stone to Grind", "kill", "gorge", 45, "Clear Thunder Glen. I want the whetstones there.", "Good stone. Good edge."],
	["a4s4", 3, false, "colm", "The Winter Crone", "boss", "lamphall", 1, "She counts our lives in candles. Mine is short. Please.", "Still burning. Wear this, with my blessing."],
	# act 5
	["a5m1", 4, true, "tyr", "The Corpse Eater", "boss", "river", 1, "Its wings feed the fires. Clip them.", "The wind drops. We can breathe."],
	["a5m2", 4, true, "tyr", "The Chain-Breaker", "boss", "chains", 1, "Fenrir is loose. I cannot spare another hand.", "He sleeps. I did not expect to see it."],
	["a5m3", 4, true, "tyr", "Where the Hunt Ends", "boss", "last", 1, "The Huntsman waits past everything. Finish it.", "It is done. Take the ring. It always comes back to a king."],
	["a5s1", 4, false, "ylva", "Outrider's Grudge", "beast", "ashgate", 1, "Something at the gate took two of my riders.", "Paid in full."],
	["a5s2", 4, false, "groa", "What I Saw Burning", "vault", "pyres", 1, "A reliquary stands on Vigrid. In my sight you open it.", "So the sight was true. For once that is nice."],
	["a5s3", 4, false, "smith", "The Last Forging", "kill", "ghat", 50, "Clear the shore of Naglfar. I need the iron nails.", "Nails enough for one more blade."],
	["a5s4", 4, false, "snorri", "Two Heads Are Worse", "boss", "ossuary", 1, "Thrym burned my pages. Both heads laughed.", "Neither laughs now. Groa left this for whoever did it."],
]

static func quest(id: String) -> Dictionary:
	for q in QUESTS:
		if q[0] == id:
			return {"id": q[0], "act": q[1], "main": q[2], "giver": q[3], "title": q[4], "goal": q[5], "area": q[6], "need": q[7], "ask": q[8], "thanks": q[9]}
	return {}

static func all() -> Array:
	return QUESTS.map(func(q): return quest(q[0]))

static func unique(name: String) -> Array:
	for u in UNIQUES:
		if u[0] == name: return u
	return []

# the unique that comes from one place, or ""
static func from(kind: String, source: String) -> String:
	for u in UNIQUES:
		if u[5] == kind and u[6] == source: return u[0]
	return ""

# the area whose boss this is, for Hunt quarries
static func home_of(boss: String) -> String:
	for id in D.AREAS:
		if D.AREAS[id].boss == boss: return id
	return ""

static func source_text(u: Array) -> String:
	if u[5] == "boss": return "Dropped by " + D.BOSSES[D.AREAS[u[6]].boss].name
	if u[5] == "vault": return "Reliquary in " + D.AREAS[u[6]].name
	return "Reward for \"%s\"" % quest(u[6]).title

static func goal_text(q: Dictionary) -> String:
	var area = D.AREAS[q.area].name.trim_suffix(" (optional)")
	match q.goal:
		"boss": return "Slay %s in %s" % [D.BOSSES[D.AREAS[q.area].boss].name, area]
		"beast": return "Slay %s in %s" % [D.BEASTS[q.area].name, area]
		"vault": return "Open the reliquary in " + area
	return "Kill %d monsters in %s" % [q.need, area]

static func count(hero, q: Dictionary) -> int:
	if q.goal == "boss": return 1 if q.area in hero.killed else 0
	return mini(int(hero.quests.get(q.id, {}).get("n", 0)), q.need)

# the main quest that has to be handed in first, or ""
static func before(q: Dictionary) -> String:
	var prev = ""
	for o in QUESTS:
		if o[0] == q.id: return prev
		if o[1] == q.act and o[2]: prev = o[0]
	return prev

# "locked", "new" (can be taken), "on", "ready" (hand it in) or "paid"
static func state(hero, q: Dictionary) -> String:
	var mine = hero.quests.get(q.id, {})
	if mine.get("paid", false): return "paid"
	if q.act > 0 and not D.ACTS[q.act].areas[0] in hero.unlocked: return "locked"
	if q.main:  # main quests are yours without asking, one after another
		var prev = before(q)
		if prev != "" and not hero.quests.get(prev, {}).get("paid", false): return "locked"
	elif not hero.quests.has(q.id):
		return "new"
	return "ready" if count(hero, q) >= q.need else "on"

# something happened in an area; returns the lines to show
static func note(hero, kind: String, area: String) -> Array:
	var out = []
	for q in all():
		if q.goal != kind or q.area != area or state(hero, q) != "on": continue
		var mine = hero.quests.get(q.id, {})
		mine["n"] = int(mine.get("n", 0)) + 1
		hero.quests[q.id] = mine
		if mine.n >= q.need: out.append("Quest ready to hand in: " + q.title)
		elif q.need > 1 and int(mine.n) % 10 == 0: out.append("%s  %d/%d" % [q.title, mine.n, q.need])
	return out

# experience and gold for a quest
static func pay(q: Dictionary) -> Dictionary:
	var lv = D.AREAS[q.area].level
	return {"gold": int((60 + lv * 22) * (2 if q.main else 1)), "xp": int((80 + lv * 30) * BAL.XP * (4 if q.main else 2.5)),
		"unique": from("quest", q.id), "ilvl": lv + 1, "gem": gem_for(q.id)}

# every first and third main quest and each act's first side quest give a Skill Gem
static func gem_for(id: String) -> int:
	return 1 if id.substr(2) in ["m1", "m3", "s1"] else 0
