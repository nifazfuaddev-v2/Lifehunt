# Builds the two model packs that sit beside the exported game.
#   godot --headless --path . -s tools/pack_models.gd -- <output folder>
# The main export leaves these models out (export_presets.cfg, exclude_filter).
extends SceneTree

func _init():
	var out = OS.get_cmdline_user_args()[0]
	var names := []
	for f in DirAccess.get_files_at("res://art3d/models"):
		if f.ends_with(".glb"): names.append(f)
	names.sort()
	# split by size so both packs come out about equal
	var entries := []
	var total := 0
	for f in names:
		var cfg := ConfigFile.new()
		cfg.load("res://art3d/models/%s.import" % f)
		var made: String = cfg.get_value("remap", "path")
		var size = FileAccess.get_file_as_bytes(made).size()
		entries.append([f, made, size])
		total += size
	var done := 0
	var pack := PCKPacker.new()
	var part := 1
	pack.pck_start(out.path_join("Lifehunt-Models1.pck"))
	for e in entries:
		if part == 1 and done > total / 2:
			pack.flush()
			pack = PCKPacker.new()
			pack.pck_start(out.path_join("Lifehunt-Models2.pck"))
			part = 2
		var src = "res://art3d/models/%s.import" % e[0]
		pack.add_file(src, src)
		pack.add_file(e[1], e[1])
		done += e[2]
	pack.flush()
	print("packed ", entries.size(), " models, ", total, " bytes")
	quit()
