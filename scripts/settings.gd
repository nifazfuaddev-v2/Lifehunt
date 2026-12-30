extends RefCounted
# Sound settings, kept between games.

const PATH = "user://settings.cfg"

static func load_into(game):
	var f = ConfigFile.new()
	if f.load(PATH) != OK: return
	game.music.set_level(int(f.get_value("sound", "music", 3)))
	var was_muted = bool(f.get_value("sound", "muted", false))
	game.sfx.set_level(int(f.get_value("sound", "effects", 0 if was_muted else 3)))
	game.view.three.apply_quality(int(f.get_value("video", "quality", 2)))
	game.hud.show_fps = bool(f.get_value("video", "fps", false))

static func save_from(game):
	var f = ConfigFile.new()
	f.set_value("sound", "music", game.music.level)
	f.set_value("sound", "effects", game.sfx.level)
	f.set_value("video", "quality", game.view.three.quality)
	f.set_value("video", "fps", game.hud.show_fps)
	f.save(PATH)
