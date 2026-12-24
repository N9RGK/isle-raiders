class_name Save
extends RefCounted
## Keeps a campaign in this browser (or on this computer), and turns it into a code to carry elsewhere.
## What you keep forever has a file of its own, so nothing that goes wrong with a home island can touch it.

const HOME := "user://campaign.json"
const FOREVER := "user://keepsakes.json"
const MARK := "ISLE1-"
const SHELF := "isle-raiders-campaign"


## Browsers write our files a moment after we ask, so closing the tab right after a change could lose it. localStorage
## is written at once, so on the web it is the copy we trust first. Null elsewhere.
static func _shelf() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("localStorage") if OS.has_feature("web") else null


static func load_campaign() -> CoreCampaign:
	var c := CoreCampaign.new(GameData.all())
	var shelf := _shelf()
	if shelf != null:
		var json := JSON.new()
		if json.parse(str(shelf.getItem(SHELF))) == OK and json.data is Dictionary and c.from_dict(json.data):
			return c
	var forever := _read(FOREVER)
	if forever.is_empty():
		forever = _read(FOREVER + ".bak")
	if not forever.has("keepsakes"):
		forever = {"version": 1, "keepsakes": []}
	for file: String in [HOME, HOME + ".bak"]:
		var home := _read(file)
		if not home.is_empty() and c.from_dict({"home": home, "forever": forever}):
			return c
	c.from_dict({"home": {}, "forever": forever})
	return c


static func store(c: CoreCampaign) -> void:
	var shelf := _shelf()
	if shelf != null:
		shelf.setItem(SHELF, JSON.stringify(c.to_dict()))
	_write(FOREVER, c.forever)
	_write(HOME, c.home)


static func _read(path: String) -> Dictionary:
	var json := JSON.new()
	if not FileAccess.file_exists(path) or json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data


## The last good file stays beside the new one until the next save.
static func _write(path: String, what: Dictionary) -> void:
	if not _read(path).is_empty():
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(what))
		f.close()


static func to_code(c: CoreCampaign) -> String:
	return pack(MARK, c.to_dict())


## Anything small as text to copy and paste.
static func pack(mark: String, what: Dictionary) -> String:
	var raw := JSON.stringify(what).to_utf8_buffer()
	return "%s%d-%s" % [mark, raw.size(), Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))]


## {} when it is not one of ours, or damaged.
static func unpack(mark: String, code: String) -> Dictionary:
	code = code.strip_edges().replace(" ", "").replace("\n", "")
	var parts := code.trim_prefix(mark).split("-", true, 1)
	if not code.begins_with(mark) or parts.size() != 2 or not parts[0].is_valid_int() or int(parts[0]) > 200000 or int(parts[0]) <= 0:
		return {}
	var raw := Marshalls.base64_to_raw(parts[1]).decompress(int(parts[0]), FileAccess.COMPRESSION_DEFLATE)
	var json := JSON.new()
	return json.data if not raw.is_empty() and json.parse(raw.get_string_from_utf8()) == OK and json.data is Dictionary else {}


## "" when it worked, else what to tell the player.
static func from_code(c: CoreCampaign, code: String) -> String:
	if not code.strip_edges().begins_with(MARK):
		return "That's not an island code"
	if not c.from_dict(unpack(MARK, code)):
		return "That code is damaged. Copy all of it and try again"
	return ""
