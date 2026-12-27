extends SceneTree
func _init():
	var H = load("res://scripts/hero.gd")
	H.import_old_saves()
	var h = H.new()
	print("MIGRATE ", "PASS " + h.char_name + " " + str(h.level) + " " + str(h.gold) if h.load_slot(0) else "FAIL")
	quit()
