## Where the engine finds the game's files, and where it writes the player's.
class_name WgPathsService
extends RefCounted

## Emitted the first time a missing asset is reported.
signal asset_missing(path: String, requester: String)

const SETTING_PREFIX := "wildgrass/paths/"
## The engine's kinds of folder; an import module adds its own
## (`add_default()`).
const DEFAULTS: Dictionary[StringName, String] = {
	&"graphics": "res://graphics/",
	&"audio": "res://audio/",
	&"maps": "res://maps/",
	&"saves": "user://",
	&"config": "res://config/",
	&"items": "res://items/",
	&"quests": "res://quests/",
	&"pokemon": "res://pokemon/",
	&"types": "res://types/",
	&"moves": "res://moves/",
	&"abilities": "res://abilities/",
	&"natures": "res://natures/",
	&"ribbons": "res://ribbons/",
	&"dex": "res://dex/",
	&"encounters": "res://encounters/",
	&"weather": "res://weather/",
	&"zones": "res://zones/",
	&"world_maps": "res://world_maps/",
	&"common_events": "res://common_events/",
	&"particles": "res://particles/",
	&"trainers": "res://trainers/",
	&"videos": "res://videos/",
}

## The kinds of folder import modules added, with their defaults.
static var _added: Dictionary[StringName, String] = {}

## True when the game was launched with `-- --test`: player files are redirected.
var testing: bool

var _reported: Dictionary[String, bool] = {}


## Every kind of folder with its default: the engine's, then the modules'.
static func defaults() -> Dictionary[StringName, String]:
	var all := DEFAULTS.duplicate()
	all.merge(_added)
	return all


## Adds kind `kind` of folder, `folder` by default: an import module's
## (`WgImportModule.path_defaults()`). The engine's own kinds keep theirs.
static func add_default(kind: StringName, folder: String) -> void:
	_added[kind] = folder


func _init(testing_mode: Variant = null) -> void:
	testing = (
		OS.get_cmdline_user_args().has("--test") if testing_mode == null else bool(testing_mode)
	)


## Folder of a kind of file (`graphics`, `audio`, a module's, or any kind set
## in the project settings), ending with "/". Empty for an unknown kind.
func root(kind: StringName) -> String:
	var default: String = DEFAULTS.get(kind, _added.get(kind, ""))
	var folder := str(ProjectSettings.get_setting(SETTING_PREFIX + kind, default))
	if folder.is_empty():
		return ""
	return folder if folder.ends_with("/") else folder + "/"


## Full path of `relative` inside the folder of `kind`. Empty for an unknown kind.
func resolve(kind: StringName, relative: String) -> String:
	var folder := root(kind)
	if folder.is_empty():
		return ""
	return folder + relative.trim_prefix("/")


## True if the file exists, as an imported resource or as a plain file.
func exists(path: String) -> bool:
	return not path.is_empty() and (ResourceLoader.exists(path) or FileAccess.file_exists(path))


## The picture at `path`: an imported resource, else read from its file;
## null if none, or not a picture.
func texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	return ImageTexture.create_from_image(Image.load_from_file(path))


## Reports a missing asset once per path. Returns true the first time.
func report_missing(path: String, requester: String) -> bool:
	if _reported.has(path):
		return false
	_reported[path] = true
	asset_missing.emit(path, requester)
	return true


## Path of a file written on the player's machine (settings, saves).
func user_file(file_name: String) -> String:
	return "user://" + ("test_" if testing else "") + file_name
