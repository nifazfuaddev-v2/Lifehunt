extends RefCounted
# Sound settings, kept between games.

const PATH = "user://settings.cfg"

static func load_into(game):
	var f = ConfigFile.new()
	if f.load(PATH) != OK: return
	game.music.set_level(int(f.get_value("sound", "music", 3)))
	game.sfx.muted = bool(f.get_value("sound", "muted", false))

static func save_from(game):
	var f = ConfigFile.new()
	f.set_value("sound", "music", game.music.level)
	f.set_value("sound", "muted", game.sfx.muted)
	f.save(PATH)
