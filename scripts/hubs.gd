extends RefCounted
# The hub of each act: where it lies, who gathers there and what they say.

const IDS = ["town", "town2", "town3", "town4", "town5"]
const NAMES = ["Ferry Camp", "Rimehold", "Lotus Well", "Mossgate", "The Last Watch"]
const LAST_AREA = ["keep", "haveli", "throne", "summit", "last"]  # killing its boss changes what people say

const SIZE = 32
const SPAWN = Vector2(16, 19)
const WAYPOINT = Vector2(16, 15.5)
const DRUM = Vector2(21, 19.5)
const PORTAL = Vector2(17, 24.5)
const STASH = Vector2(18.75, 17.25)

# [id, name, what they are, model, icon, x, y, greeting, greeting once the act is won, [[topic, answer]...], [topic, answer] once won]
const PEOPLE = {
	"town": [
		["vendor", "Myrrine", "Trader", "merchant", "n_merchant", 10.5, 19.5,
			"Coin from the living, coin from the dead. I take both.", "They say the Palace is quiet. Quiet is bad for prices.",
			[["Your wares", "Whatever the river washes up. I wipe most of the blood off."], ["Selling", "Bring me what you won't wear. If you regret it, I'll sell it back at the same price."]], ["Thanatos", "You killed Death's own lord? I'd ask for a discount too."]],
		["smith", "Deon", "Smith", "smith", "m_anvil", 11.5, 23.5,
			"Hammer's hot. Show me what's broken.", "A blade that has tasted a god. Let me see it.",
			[["Your craft", "Beast parts and boss trophies. I work them into your gear, and it remembers."], ["The dead", "They don't bring me much work. They don't care if their swords are blunt."]], ["Trophies", "Keep bringing them. The next realm breeds stranger ones."]],
		["charon", "Charon", "The unpaid ferryman", "npc_ferryman", "n_ferry", 13, 13.5,
			"No coin, no crossing. So here we all are.", "The river runs north now. I have never seen it do that.",
			[["This camp", "Those who could not pay, and those who would not. You may rest here."], ["The river", "The Styx keeps what falls in. Walk the planks, not the water."], ["The shore", "Karkinos holds the far bank. Its shell turns a timid blade."]], ["The north", "Beyond the gate lies cold and a queen of the dead who is not ours. Take the waypoint."]],
		["thalia", "Thalia", "A widow", "npc_widow", "n_widow", 17.5, 12,
			"Have you seen my husband? He wore a green cord.", "The souls are moving again. Perhaps he is among them.",
			[["Your husband", "He fell on the Road of Pyres. The hound there lets nothing pass back."], ["The pyres", "They burn all night and warm no one."]], ["Thank you", "I will wait a little longer. It is easier now."]],
		["orpheus", "Orpheus", "A bard who will not sing", "npc_bard", "n_bard", 10.5, 16,
			"Don't ask for a song.", "I hummed this morning. Don't tell anyone.",
			[["Why not sing?", "I sang someone most of the way out once. Then I looked back."], ["The Labyrinth", "The bull inside is chained. Its chain is longer than you think."], ["The Temple", "Do not meet her eyes. The statues in her court all did."]], ["A song", "When there is something worth singing about. You're getting close."]],
		["atalanta", "Atalanta", "Huntress", "npc_scout", "n_scout", 21, 14.5,
			"Fresh tracks everywhere. You look like you can follow them.", "I mean to hunt north. Try to leave me something.",
			[["Hunting advice", "Break from a fight and look for a waypoint. Lit checkpoints will carry you back."], ["Chests", "The guarded ones sit at dead ends. Worth the walk."], ["The Cyclops", "His cave is off the main road. Hungry, big, and not very quick."]], ["The Hunt", "Something older is beating that drum. Finish all five realms and it will answer."]],
		["kid", "Lykos", "Camp child", "npc_child", "n_child", 13.5, 21.5,
			"I threw a stone in the river. A hand caught it.", "The river threw my stone back!", [], []],
		["mourner", "Old Phile", "Mourner", "npc_widow", "n_widow", 23, 17,
			"Three obols I had. Spent two on bread.", "I may cross yet. Not today.", [], []],
	],
	"town2": [
		["vendor", "Gudrun", "Trader", "merchant", "n_merchant", 10.5, 19.5,
			"Buy before your fingers freeze to the coins.", "The hall is warm tonight. I'm in a generous mood. Slightly.",
			[["Your wares", "Stripped from raiders who had no more use for it."], ["The cold", "Cold bites through armour. Resistance matters more than plate here."]], ["Hel", "Her hall sent half my customers. You've ruined me, and thank you."]],
		["smith", "Brokk", "Smith", "smith", "m_anvil", 11.5, 23.5,
			"Dwarf-taught. Don't ask which dwarf.", "You broke a queen's crown. I can smell it on you.",
			[["Your craft", "Temper it, set a relic in it, feed it a beast part. Steel is greedy."], ["The Jotun", "Frost giants make poor anvils and worse neighbours."]], ["The sands", "Hot forges south of here. I envy you."]],
		["hakon", "Jarl Hakon", "A jarl without a hall", "npc_jarl", "n_jarl", 13, 13.5,
			"My hall lies broken and a giant sleeps in it.", "My hall is mine again. Cold, but mine.",
			[["Rimehold", "We hold this yard because nothing else is left to hold."], ["The Longhall", "Hrimgrim took it in one night. Strike when his frost is spent."], ["The dead walk", "Glamr walks the fjord. He was a hard man alive."]], ["What next?", "The black land to the south stirs. Its dead are weighed and found wanting."]],
		["sigrun", "Sigrun", "Seer", "npc_seer", "n_seer", 17.5, 12,
			"I saw you arrive. You were taller.", "The threads I saw cut are whole. Odd.",
			[["The well", "Urd keeps the past in it. She does not like it disturbed."], ["The sun", "Skoll has a piece of it in his belly. Ironwood is dim for a reason."], ["My sight", "It shows what was, mostly. People pay more for what will be, so I guess."]], ["Ragnarok", "Five realms, one hunter at the end of them. I will not say his name yet."]],
		["yrsa", "Yrsa", "Tracker", "npc_scout", "n_scout", 21, 14.5,
			"Snow tells on everyone.", "Fewer prints today. Good.",
			[["The wyrm", "Fafnir lies on his gold. The gold is warm. Don't stand where it glows."], ["The barrow", "Ragnvald broke every oath he swore. He still keeps his guard."], ["Ice and rivers", "Cross at the planks. The ice will not hold you."]], ["Farewell", "If the desert takes you, can I have your boots?"]],
		["eyvind", "Eyvind", "Skald", "npc_bard", "n_bard", 10.5, 16,
			"I need a hero for this verse. Any volunteers?", "I have your verse. It rhymes badly with your name.",
			[["A tale", "A man once wrestled a walking corpse all night. He won, and never slept well again."], ["The gods", "They made their end long ago and have been hiding from it since."]], ["Your saga", "Seven lines about Hel, one about you buying bread. Balance."]],
		["kid", "Ase", "Camp child", "npc_child", "n_child", 13.5, 21.5,
			"I made a snow draugr. It moved.", "The snow draugr melted. I win.", [], []],
		["guard", "Sten", "Shieldman", "npc_scribe", "n_scribe", 23, 17,
			"Can't feel my feet. Haven't for a week.", "Felt a toe today. Great victory.", [], []],
	],
	"town3": [
		["vendor", "Tiye", "Trader", "merchant", "n_merchant", 10.5, 19.5,
			"Water first, then business.", "Caravans are moving again. So are my prices.",
			[["Your wares", "Grave goods. The owners were weighed and will not be back."], ["The heat", "Rot and venom are the killers here. Chaos resistance, if you can find it."]], ["Apophis", "The sun rose on time. I had bet against it."]],
		["smith", "Ptahmose", "Smith", "smith", "m_anvil", 11.5, 23.5,
			"Bronze, iron, fallen star. What have you brought?", "Serpent scale. Now this I can work with.",
			[["Your craft", "Each relic has one home on your gear. Choose it well."], ["Scarabs", "Their shells ring like bells. Good plating."]], ["Green hills", "They say the west has no forges, only trees. Barbaric."]],
		["nebwe", "Nebwe", "Priest of the sun", "npc_priest", "n_priest", 13, 13.5,
			"Each night the serpent swallows the sun. Lately it keeps it.", "Dawn. I had forgotten the colour.",
			[["The Well", "The last clean water below. It flowers when the dead are at peace."], ["The serpent", "Apophis cannot die. It can be beaten, which is nearly as good."], ["The venom", "Wadjet waits on the stair. Do not stand in what she leaves."]], ["The west", "A crow goddess counts heads in the green lands. Go before she counts ours."]],
		["imhet", "Imhet", "Scribe", "npc_scribe", "n_scribe", 17.5, 12,
			"Name? For the ledger. In case.", "I have struck you from the list of the doomed. Provisionally.",
			[["The scales", "Anubis weighs each heart against a feather. He has stopped checking the feather."], ["The treasury", "It drowned with its guard. Sobek did not mind the company."], ["Your Hearts", "A boss's Heart can change a skill. I record them. I do not recommend them."]], ["The record", "Act the third: the hunter wins. Short, as records go."]],
		["neferu", "Neferu", "Embalmer", "npc_widow", "n_widow", 21, 14.5,
			"Lie still. Oh. You're not one of mine.", "Fewer of them get up now. Lovely.",
			[["Your work", "I wrap them so they stay put. It used to be enough."], ["The caverns", "The lotus there grows in rot. Meretseger tends it."]], ["Rest", "When your time comes, I'll do you properly. No charge."]],
		["mahaf", "Mahaf", "Boatman", "npc_ferryman", "n_ferry", 10.5, 16,
			"I face backwards so I see what follows.", "Nothing follows. I don't trust it.",
			[["The barque", "The sun's boat, and Aken steers it blind. He rams what he hears."], ["Charon", "We've met. He charges. Vulgar."]], ["Onward", "Every river ends somewhere. Yours ends in fire, I think."]],
		["kid", "Sitre", "Camp child", "npc_child", "n_child", 13.5, 21.5,
			"My cat brought me a scarab. It was still angry.", "The cat is pleased with you.", [], []],
		["water", "Huy", "Water carrier", "npc_scribe", "n_scribe", 23, 17,
			"Don't drink from the black silt. I say it daily.", "Sweet water today. Have some.", [], []],
	],
	"town4": [
		["vendor", "Aoife", "Trader", "merchant", "n_merchant", 10.5, 19.5,
			"No fair gold here. It turns to leaves.", "The mist lifted. I can finally see what I've been selling.",
			[["Your wares", "Honestly come by. Mostly from people who fell in bogs."], ["The mist", "Stay near lit stones. The paths move less there."]], ["The Morrigan", "A crow left a ring on my stall. Payment or warning, I've priced it anyway."]],
		["smith", "Goibniu", "Smith", "smith", "m_anvil", 11.5, 23.5,
			"I brewed for gods once. Now it's buckles.", "That edge has met the Morrigan. I'll mind my fingers.",
			[["Your craft", "Give me parts from the hill beasts. They take well to iron."], ["Cold iron", "The old folk hate it. The new dead do not care."]], ["The end", "Ash on the wind from the north-east. Get your gear in order."]],
		["niamh", "Lady Niamh", "Lady of the hollow hill", "npc_lady", "n_lady", 13, 13.5,
			"You are very loud for this country.", "The hill owes you. That is not a small thing.",
			[["Mossgate", "A door between hills. While the tree stands, the gate holds."], ["Balor", "His eye opens slowly and ends quickly. Move when it lifts."], ["The crown", "A storm sits on the summit wearing feathers."]], ["A boon", "Keep your name to yourself and your word to others. That is the boon."]],
		["colm", "Brother Colm", "Last monk of the abbey", "npc_priest", "n_priest", 17.5, 12,
			"The abbey bell rings and nobody is there to pull it.", "It was silent all night. I slept!",
			[["The abbey", "Something with thunder in its wings nests in the tower."], ["The candles", "The Winter Crone keeps them. One for each life, she says."], ["Faith", "Shaken. Not gone. Ask me after the next storm."]], ["Prayer", "I said one for you. I wasn't sure to whom."]],
		["oisin", "Oisin", "Poet", "npc_bard", "n_bard", 10.5, 16,
			"I was young yesterday, or three hundred years ago.", "I shall remember this one. I remember too much as it is.",
			[["The stones", "Crom's priest still feeds the circle. It is never full."], ["The dolmen", "A grave that got up and walked. Hit it until it lies down."]], ["Your name", "I'll put it beside Finn's. Lower, but beside."]],
		["mab", "Old Mab", "Wise woman", "npc_seer", "n_seer", 21, 14.5,
			"Sit. No. Not there, that's a fairy.", "Well, well. Still alive. I owe the cat a fish.",
			[["The rain", "Glaisne calls it on the fells. Lightning comes with it."], ["The wild lord", "Cernunnos is not wicked. He is only finished with people."]], ["What now?", "Ragnarok, dear. Wear something warm and something fireproof."]],
		["kid", "Fionn", "Camp child", "npc_child", "n_child", 13.5, 21.5,
			"The tree told me a secret. I forgot it.", "I remembered! It's about you. No telling.", [], []],
		["shepherd", "Brann", "Shepherd", "npc_scribe", "n_scribe", 23, 17,
			"Lost forty sheep. Found forty-one. Worried.", "Back to forty. Much better.", [], []],
	],
	"town5": [
		["vendor", "Embla", "Trader", "merchant", "n_merchant", 10.5, 19.5,
			"World's ending. Everything must go.", "World's still here. No refunds on the panic.",
			[["Your wares", "The best I have. Saving it seemed foolish."], ["Fire", "Fire resistance. Buy it, find it, steal it."]], ["The Huntsman", "You dropped the old man? I'd better restock."]],
		["smith", "Volund", "Smith", "smith", "m_anvil", 11.5, 23.5,
			"Last forge before the end. Make it count.", "My finest work went out with you. It came back. Good.",
			[["Your craft", "Temper everything. Hoarding parts helps no one now."], ["Surtr's fire", "It would melt my anvil. Don't bring it home."]], ["After", "There is always more to forge. The Hunt will see to it."]],
		["tyr", "Tyr", "The one-handed", "npc_jarl", "n_jarl", 13, 13.5,
			"I gave a hand to bind that wolf. The chain is breaking.", "The wolf is still. Keep your hands. Both of them.",
			[["The Last Watch", "When this tower falls there is nothing behind it."], ["Fenrir", "He remembers who tied him. He will settle for you."], ["The gate", "Garm howls when it opens. He is howling."]], ["Honour", "I have seen gods do less with more."]],
		["groa", "Groa", "The last volva", "npc_seer", "n_seer", 17.5, 12,
			"I have seen the end. It has a horse.", "I see nothing past today. What a relief.",
			[["The Huntsman", "Odin, who would rather hunt the world than lose it."], ["His judge", "Mimir's head still speaks in the rune hall. He judges quickly."], ["Surtr", "He waits by the ship of nails with a sword of flame."]], ["The drum", "It beats now for any quarry you choose. Do not tire of it."]],
		["snorri", "Snorri", "Chronicler", "npc_scribe", "n_scribe", 10.5, 16,
			"If the world ends, who reads this? Still, speak up.", "A sequel! Nobody planned for a sequel.",
			[["The field", "Vigrid. Every army that was ever promised an ending."], ["The bones", "Thrym has two heads and agrees with neither."]], ["Last chapter", "I wrote 'and then they rested'. Do not make me change it."]],
		["ylva", "Ylva", "Outrider", "npc_scout", "n_scout", 21, 14.5,
			"Ash in my teeth and I've only been out an hour.", "The sky's clearing to the east.",
			[["The river", "Don't step in anything that glows."], ["The eagle", "Hraesvelgr makes the wind with his wings. Hold your ground."]], ["Scouting", "Quiet out there. I almost miss it."]],
		["kid", "Lif", "Camp child", "npc_child", "n_child", 13.5, 21.5,
			"Mother says we hide in the big tree if it gets bad.", "We didn't need the tree.", [], []],
		["watch", "Arn", "Watchman", "npc_widow", "n_widow", 23, 17,
			"Red sky. Red sky. Red sky. That's my report.", "Grey sky! Best day in months.", [], []],
	],
}

# the look of each hub: [water, landmark-free, ground patches]; water as in terrain.gd
const THEMES = {"town": ["river", [], "", "a09070"], "town2": ["ponds", [], "", "d0d8e8"], "town3": ["ponds", [], "", "d8b878"],
	"town4": ["ponds", [], "", "80a860"], "town5": ["lava", [], "", "a06850"]}

# water: [x, y, wide, tall]; things: [model, x, y, turn, size, floor it blocks]
const LAYOUTS = {
	"town": {
		"water": [[26, 3, 3, 26], [24, 3, 2, 5], [23, 25, 3, 4]],
		"things": [["longship", 24.6, 8.0, 1.45, 0.7, 0.0], ["tent", 6.0, 7.0, 0.8, 1.1, 1.0], ["tent", 7.0, 25.5, 2.4, 1.0, 1.0], ["campfire", 22.5, 24.0, 0.0, 1.0, 0.6],
			["crates", 8.0, 11.5, 0.4, 1.0, 0.6], ["crates", 24.0, 16.0, 1.2, 1.1, 0.6], ["column", 12.5, 4.5, 0.3, 1.0, 0.5], ["column_b", 19.5, 4.5, 1.4, 1.0, 0.5],
			["statue", 5.0, 13.0, 1.2, 1.1, 0.6], ["burnttree", 4.5, 20.0, 0.5, 1.0, 0.6], ["tree", 21.0, 27.0, 1.0, 1.0, 0.6], ["ruin_arch", 16.0, 4.0, 0.0, 1.0, 0.0],
			["urns", 8.0, 14.5, 1.0, 1.0, 0.0], ["reeds", 25.6, 14.0, 0.0, 1.2, 0.0], ["reeds", 25.6, 19.0, 2.0, 1.0, 0.0], ["reeds", 25.6, 23.0, 4.0, 1.1, 0.0], ["deadlog", 12.0, 27.0, 0.6, 0.9, 0.7]],
		"fires": [[14, 11], [20.5, 11.5], [9, 19], [19.5, 23]],
	},
	"town2": {
		"water": [[3, 24, 5, 5], [24, 3, 5, 4]],
		"things": [["watchtower", 6.0, 6.0, 0.4, 1.0, 1.7], ["longship", 25.0, 26.0, 0.4, 0.75, 1.8], ["tent", 25.0, 12.0, 4.0, 1.1, 1.0], ["tent", 25.5, 18.0, 4.6, 1.0, 1.0],
			["campfire", 22.5, 24.0, 0.0, 1.2, 0.6], ["crates", 8.0, 11.5, 0.4, 1.0, 0.6], ["runestone", 12.5, 4.5, 0.2, 1.1, 0.5], ["runestone_b", 19.5, 4.5, -0.3, 1.1, 0.5],
			["pine", 4.0, 12.0, 0.0, 1.0, 0.5], ["pine_b", 4.5, 17.0, 1.0, 1.1, 0.5], ["pine", 11.0, 27.5, 2.0, 0.9, 0.5], ["pine_b", 20.0, 27.0, 3.0, 1.0, 0.5], ["pine", 27.0, 9.0, 4.0, 1.1, 0.5],
			["shields", 8.0, 24.0, 0.8, 1.0, 0.5], ["swords", 24.0, 22.0, 0.0, 1.0, 0.5]],
		"fires": [[14, 11], [20.5, 11.5], [9, 19], [19.5, 23]],
	},
	"town3": {
		"water": [[3, 3, 7, 6], [3, 8, 4, 3], [24, 23, 5, 6]],
		"things": [["lilypads", 6.0, 6.0, 0.0, 1.2, 0.0], ["lilypads", 26.0, 26.0, 2.0, 1.0, 0.0], ["reeds", 10.3, 5.0, 0.0, 1.2, 0.0], ["reeds", 8.0, 9.6, 2.0, 1.1, 0.0], ["reeds", 23.6, 25.0, 1.0, 1.2, 0.0],
			["temple", 25.0, 7.0, -0.4, 1.0, 2.6], ["obelisk", 12.5, 4.5, 0.0, 1.1, 0.5], ["obelisk", 19.5, 4.5, 0.0, 1.1, 0.5], ["jackalstatue", 5.0, 14.0, 1.4, 1.2, 0.6], ["jackalstatue", 5.0, 24.0, 1.4, 1.2, 0.6],
			["tent", 25.5, 16.0, 4.6, 1.1, 1.0], ["tent", 7.0, 26.0, 2.6, 1.0, 1.0], ["campfire", 22.5, 24.0, 0.0, 1.0, 0.6], ["jars", 8.0, 11.8, 0.4, 1.1, 0.5], ["jars", 20.0, 27.0, 2.0, 1.0, 0.5],
			["column", 12.0, 27.5, 0.2, 1.0, 0.5], ["fallen_column", 27.0, 20.0, 1.5, 0.8, 0.6]],
		"fires": [[14, 11], [20.5, 11.5], [9, 19], [19.5, 23]],
	},
	"town4": {
		"water": [[23, 22, 6, 7], [3, 25, 6, 4]],
		"things": [["great_tree", 6.5, 6.5, 0.6, 1.15, 1.4], ["leaf_tree", 4.5, 14.0, 0.0, 1.0, 0.5], ["leaf_tree_b", 4.0, 20.0, 1.0, 1.1, 0.5], ["leaf_tree", 27.0, 12.0, 2.0, 1.1, 0.5],
			["leaf_tree_b", 27.5, 18.0, 3.0, 1.0, 0.5], ["leaf_tree", 21.0, 27.5, 4.0, 0.9, 0.5], ["stone_ring", 24.5, 6.5, 0.0, 0.8, 0.0], ["menhir", 12.5, 4.5, 0.2, 1.1, 0.5], ["menhir_b", 19.5, 4.5, -0.2, 1.1, 0.5],
			["tent", 6.0, 23.0, 1.8, 1.0, 1.0], ["campfire", 22.5, 24.0, 0.0, 1.0, 0.6], ["crates", 8.0, 11.5, 0.4, 1.0, 0.6], ["cross", 12.0, 27.5, 0.0, 1.0, 0.5], ["mushrooms", 5.0, 10.0, 0.0, 1.3, 0.0],
			["mushrooms", 27.0, 15.0, 1.0, 1.1, 0.0], ["lilypads", 26.0, 25.0, 1.0, 1.1, 0.0], ["reeds", 22.6, 24.0, 0.0, 1.1, 0.0]],
		"fires": [[14, 11], [20.5, 11.5], [9, 19], [19.5, 23]],
	},
	"town5": {
		"water": [[3, 26, 26, 3], [3, 22, 4, 4], [25, 23, 4, 3]],
		"things": [["watchtower", 16.0, 4.4, 0.0, 1.0, 1.5], ["ribcage", 25.0, 7.0, 0.8, 0.8, 1.6], ["great_pyre", 6.0, 6.5, 0.0, 0.7, 1.2], ["ruin_arch", 4.5, 13.0, 1.57, 1.0, 0.0],
			["tent", 25.5, 13.0, 4.4, 1.1, 1.0], ["tent", 25.5, 18.5, 4.9, 1.0, 1.0], ["campfire", 22.5, 24.0, 0.0, 1.2, 0.6], ["crates", 8.0, 11.5, 0.4, 1.0, 0.6], ["swords", 12.0, 4.8, 0.0, 1.2, 0.5],
			["swords", 20.0, 4.8, 1.0, 1.2, 0.5], ["shields", 5.0, 18.0, 1.6, 1.1, 0.5], ["burnttree", 27.0, 10.0, 0.0, 1.0, 0.5], ["burnttree", 8.0, 24.0, 1.0, 0.9, 0.5], ["cairn", 22.0, 4.8, 0.0, 1.1, 0.5]],
		"fires": [[14, 11], [20.5, 11.5], [9, 19], [19.5, 23]],
	},
}

static func act(id: String) -> int:
	return IDS.find(id)

# the people of one hub, ready to be placed
static func people(id: String) -> Array:
	var out = []
	for p in PEOPLE.get(id, []):
		out.append({"id": p[0], "name": p[1], "title": p[2], "model": p[3], "icon": p[4], "pos": Vector2(p[5], p[6]),
			"role": p[0] if p[0] in ["vendor", "smith"] else "", "greet": p[7], "greet_won": p[8], "topics": p[9], "won": p[10]})
	return out

# scenery is written for a wide yard and drawn in to sit closer about the people
static func squeeze(p: Vector2) -> Vector2:
	return Vector2(16, 17) + (p - Vector2(16, 16)) * 0.8

# lay out a hub's ground and scenery
static func build(w, id: String):
	var lay = LAYOUTS[id]
	w.W = SIZE; w.H = SIZE
	w.grid = PackedByteArray()
	w.grid.resize(SIZE * SIZE)
	w.grid.fill(0)
	var lo = Vector2i(squeeze(Vector2(3, 3)).round())
	var hi = Vector2i(squeeze(Vector2(29, 29)).round())
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			w.grid[y * SIZE + x] = 1
	for r in lay.water:
		var a = Vector2i(squeeze(Vector2(r[0], r[1])).round())
		var b = Vector2i(squeeze(Vector2(r[0] + r[2], r[1] + r[3])).round())
		for y in range(maxi(a.y, lo.y), mini(b.y, hi.y)):
			for x in range(maxi(a.x, lo.x), mini(b.x, hi.x)):
				w.grid[y * SIZE + x] = 2
	w.decor = []
	w.decks = []
	w.camps = []
	w.paths = [[SPAWN, WAYPOINT], [Vector2(10, 17), Vector2(22, 17)]]
	w.landmark = null
	for t in lay.things:
		var at = squeeze(Vector2(t[1], t[2]))
		w.decor.append([t[0], at.x, at.y, t[3], t[4]])
		if t[5] <= 0.0: continue
		var n = int(ceil(t[5]))
		for y in range(-n, n + 1):
			for x in range(-n, n + 1):
				var q = Vector2i(int(at.x) + x, int(at.y) + y)
				if q.x < 0 or q.y < 0 or q.x >= SIZE or q.y >= SIZE: continue
				if Vector2(q.x + 0.5, q.y + 0.5).distance_to(at) <= t[5] and w.grid[q.y * SIZE + q.x] == 1:
					w.grid[q.y * SIZE + q.x] = 4
	w.rooms = [Rect2i(lo, hi - lo)]
