## A Studio project's quests (`Data/Studio/quests/*.json`), read as they are:
## a source of the quests service. A quest's name and description are Studio
## texts, `{text:file:line}`, Studio's number of it kept in its metadata. A Pokémon to catch may be
## asked of a species, types, a nature and levels: the objective's target
## and conditions.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")

## The quest files, inside the data folder.
const FOLDER := "Studio/quests/"
## Studio texts of quest names and descriptions.
const NAME_TEXTS := 100045
const DESCRIPTION_TEXTS := 100046
## Studio texts of the quests' own objectives (`custom`).
const GOAL_TEXTS := 100070
## Where each kind of objective writes its target and its amount: [index of
## the target or -1, index of the amount or -1].
const ARGS: Dictionary[String, Array] = {
	"speak_to": [0, -1],
	"obtain_item": [0, 1],
	"see_pokemon": [0, -1],
	"beat_pokemon": [0, 1],
	"catch_pokemon": [-1, 1],
	"beat_npc": [0, 2],
	"obtain_egg": [-1, 0],
	"hatch_egg": [-1, 1],
	"custom": [0, -1],
}

## Where a quest keeps Studio's number of it: its metadata, saved with
## it, so that the engine's quests know nothing of Studio.
const NUMBER := &"studio_number"

## A Studio condition's type -> the key the reference reads it under.
const CONDITIONS: Dictionary[String, String] = {
	"pokemon": "id",
	"nature": "nature",
	"minLevel": "min_level",
	"maxLevel": "max_level",
	"level": "level",
}

## Studio's colours of the banner's words: a quest started, finished or
## failed.
const BANNER_STARTED := 13
const BANNER_ENDED := 12

@warning_ignore("shadowed_global_identifier") var log: _Log

var _paths: _Paths


func _init(paths: _Paths, logger: _Log) -> void:
	_paths = paths
	log = logger


## Every quest of the project, by file name.
func read_all() -> Array:
	var found := []
	var folder := _paths.resolve(&"data", FOLDER)
	if not DirAccess.dir_exists_absolute(folder):
		return found
	var files := Array(DirAccess.get_files_at(folder)).filter(
		func(file: String) -> bool: return file.get_extension() == "json"
	)
	files.sort()
	for file: String in files:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + file))
		var data: Dictionary = parsed if parsed is Dictionary else {}
		if not parsed is Dictionary or not data.has("dbSymbol"):
			log.error(&"studio", "%s: not a Studio quest" % (folder + file))
			continue
		found.append(_quest(data))
	return found


## Studio's number of `quest`; -1 if none.
static func number_of(quest: WgQuest) -> int:
	return int(quest.get_meta(NUMBER, -1)) if quest != null else -1


## Every quest's id, for the data importer.
func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for quest: WgQuest in read_all():
		found.append(quest.id)
	return found


## The quest of `id`; null if none.
func read(id: StringName) -> WgQuest:
	for quest: WgQuest in read_all():
		if quest.id == id:
			return quest
	return null


## Studio's way of asking for a Pokémon to catch, as the reference reads
## it: a species (a name or a national number), Studio's conditions
## `[{type, value}]` (`pokemon`, `type` once or twice, `nature`, `minLevel`,
## `maxLevel`, `level`), or the same as a dictionary (`id`, `type`, `type2`,
## `nature`, `min_level`, `max_level`, `level`); as the reference's keys.
static func conditions(asked: Variant) -> Dictionary:
	if asked is Dictionary:
		return asked
	if not asked is Array:
		return {"id": asked} if asked != null else {}
	var found := {}
	for condition: Variant in asked:
		if not condition is Dictionary:
			continue
		var given: Dictionary = condition
		var kind := str(given.get("type", ""))
		var value: Variant = given.get("value")
		if kind == "type":
			found["type2" if found.has("type") else "type"] = value
		elif CONDITIONS.has(kind):
			found[CONDITIONS[kind]] = value
	return found


## The `quest_banner` config of a Studio game: the window style, Studio's
## look's own (design 43), and for the reference's lines (`style` set to
## `lines`) the interface picture `quest/quest_bg` behind each line, the
## words in Studio's colour 13 for a quest started, 12 for one finished or
## failed, the name in colour 0, each with its shadow (`_colors.png` of the
## windowskins, rows 1 and 2), in font 0. `look`: the `look` config of
## Studio's project.
static func banner_config(look: Dictionary) -> Dictionary:
	var fonts: Dictionary = look.get("fonts", {})
	var font: Dictionary = fonts.get("0", {})
	var given := {
		"background": str(look.get("interface_folder", "")).path_join("quest/quest_bg.png"),
		"font":
		str(look.get("fonts_folder", "")).path_join(str(font["file"])) if font.has("file") else "",
		"font_size": int(font.get("size", 0)),
		"pixel_font": true,
		"style": "window",
	}
	var path := str(look.get("skins_folder", "")).path_join("_colors.png")
	var image := (
		Image.load_from_file(ProjectSettings.globalize_path(path))
		if FileAccess.file_exists(path)
		else null
	)
	if image == null or image.get_width() <= BANNER_STARTED or image.get_height() < 3:
		return given
	var fill := func(id: int) -> String: return "#" + image.get_pixel(id, 1).to_html(false)
	var shadow := func(id: int) -> String: return "#" + image.get_pixel(id, 2).to_html(false)
	given["colors"] = {
		"started": fill.call(BANNER_STARTED),
		"finished": fill.call(BANNER_ENDED),
		"failed": fill.call(BANNER_ENDED),
	}
	given["shadows"] = {
		"started": shadow.call(BANNER_STARTED),
		"finished": shadow.call(BANNER_ENDED),
		"failed": shadow.call(BANNER_ENDED),
	}
	given["name_color"] = fill.call(0)
	given["name_shadow"] = shadow.call(0)
	return given


## A Pokémon to catch: its species as the objective's target, the rest as
## its conditions.
static func _ask_catch(objective: WgQuestObjective) -> void:
	var wanted := conditions(objective.args[0] if not objective.args.is_empty() else null)
	var id: Variant = wanted.get("id")
	if id is float or id is int:
		objective.conditions["number"] = int(id)
	elif id != null:
		objective.target = str(id)
	var types := []
	for key: String in ["type", "type2"]:
		if wanted.has(key):
			types.append(str(wanted[key]))
	if not types.is_empty():
		objective.conditions["types"] = types
	if wanted.has("nature"):
		objective.conditions["nature"] = str(wanted["nature"])
	for key: String in ["min_level", "max_level", "level"]:
		if wanted.has(key):
			objective.conditions[key] = int(wanted[key])


func _quest(data: Dictionary) -> WgQuest:
	var built := WgQuest.new()
	built.id = StringName(str(data["dbSymbol"]))
	var number := int(data.get("id", 0))
	built.set_meta(NUMBER, number)
	built.name = "{text:%d:%d}" % [NAME_TEXTS, number]
	built.description = "{text:%d:%d}" % [DESCRIPTION_TEXTS, number]
	built.primary = bool(data.get("isPrimary", true))
	for written: Dictionary in data.get("objectives", []):
		var objective := WgQuestObjective.new()
		var kind := str(written.get("objectiveMethodName", "")).trim_prefix("objective_")
		objective.kind = StringName(kind)
		objective.args = written.get("objectiveMethodArgs", [])
		objective.hidden = bool(written.get("hiddenByDefault", false))
		var places: Array = ARGS.get(kind, [0, -1])
		if not ARGS.has(kind):
			log.warn(&"studio", "%s: unknown objective kind '%s'" % [built.id, kind])
		if (
			places[0] >= 0
			and places[0] < objective.args.size()
			and objective.args[places[0]] != null
		):
			var target: Variant = objective.args[places[0]]
			objective.target = (
				str(int(target)) if target is float and target == floorf(target) else str(target)
			)
		if (
			places[1] >= 0
			and places[1] < objective.args.size()
			and objective.args[places[1]] != null
		):
			objective.amount = maxi(int(objective.args[places[1]]), 1)
		if kind == "catch_pokemon":
			_ask_catch(objective)
		elif kind in ["speak_to", "beat_npc"] and objective.args.size() > 1:
			objective.name = str(objective.args[1])
		elif kind == "custom" and objective.args.size() > 1:
			objective.text = "{text:%d:%d}" % [GOAL_TEXTS, int(objective.args[1])]
		built.objectives.append(objective)
	for written: Dictionary in data.get("earnings", []):
		var earning := WgQuestEarning.new()
		earning.kind = StringName(str(written.get("earningMethodName", "")).trim_prefix("earning_"))
		earning.args = written.get("earningArgs", [])
		built.earnings.append(earning)
	return built
