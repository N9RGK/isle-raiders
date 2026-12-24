class_name GameData
extends RefCounted
## Reads the files in data/ and hands them to the core as plain dictionaries.

static var _all := {}


static func all() -> Dictionary:
	if _all.is_empty():
		for key: String in ["rules", "units", "buildings", "waves", "gear", "campaign", "training", "maps", "looks"]:
			_all[key] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % key))
			assert(_all[key] != null, "data/%s.json is not valid JSON" % key)
	return _all
