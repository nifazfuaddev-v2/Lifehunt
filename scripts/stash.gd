extends RefCounted
# The chest in every hub. All your hunters on this computer share it; test
# hunters have their own, so their gear never reaches real characters.

const SIZE = 120

static func path(sandbox: bool) -> String:
	return "user://stash_test.json" if sandbox else "user://stash.json"

static func load_items(sandbox: bool) -> Array:
	var file = path(sandbox)
	if not FileAccess.file_exists(file): return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not data is Array: return []
	return data.filter(func(it): return it is Dictionary and it.has("name") and it.has("slot") and it.has("stats"))

static func save_items(sandbox: bool, items: Array) -> bool:
	var tmp = path(sandbox) + ".tmp"
	var file = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(items))
	file.close()
	return DirAccess.rename_absolute(tmp, path(sandbox)) == OK

# move bag item i into the chest
static func put(hero, i: int) -> bool:
	var items = load_items(hero.sandbox)
	if i < 0 or i >= hero.bag.size() or items.size() >= SIZE: return false
	items.append(hero.bag[i])
	if not save_items(hero.sandbox, items): return false
	hero.bag.remove_at(i)
	hero.save()
	return true

# move chest item i into the bag
static func take(hero, i: int) -> bool:
	var items = load_items(hero.sandbox)
	if i < 0 or i >= items.size() or hero.bag.size() >= hero.BAG_SIZE: return false
	var it = items[i]
	hero._fix_ints(it)
	items.remove_at(i)
	if not save_items(hero.sandbox, items): return false
	hero.bag.append(it)
	hero.save()
	return true
