## A Studio project's trainers (`Data/Studio/trainers/<dbSymbol>.json`,
## feature 33 step 10), each read as the reference reads it: a source of
## the battles service's trainers, written into the game by the data
## import. Its texts are labels of Studio's lines (its name, file 62; its
## class, file 78; what it says once beaten, 48, once it won, 47); its
## pictures and musics are Studio's files, given in its `FILES` meta for
## the import to copy; its `battleId`, its battles' own script once
## translated.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _StudioEncounters := preload("res://addons/wildgrass/studio/studio_encounters.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _BattleWords := preload("res://addons/wildgrass/studio/studio_battle_words.gd")

const FOLDER := "Studio/trainers/"
const CLASSES := "Studio/trainerClasses/"
## Studio's text files: the trainers' names, their classes, what they say
## once the player won (the reference's `defeat_text`), once they won.
const NAMES := 100062
const CLASS_NAMES := 100078
const WON_TEXTS := 100048
const LOST_TEXTS := 100047
## The meta holding its Studio files: field -> path (a picture of
## `graphics/`, a music of `audio/bgm/`).
const FILES := &"studio_files"
## The meta holding its class's id, which keys its class's words.
const CLASS := &"studio_class"
## Studio's `vsType` of a trainer fighting two at a time, three at a time.
const DOUBLE := 2
const TRIPLE := 3
## Studio's move left as it is, and its move taken away.
const UNSET := "__undef__"
const REMOVED := "__remove__"
## Studio's musics, as the trainer's fields.
const MUSICS: Dictionary[String, StringName] = {
	"bgm": &"music", "victory": &"won_music", "defeat": &"lost_music", "encounter": &"eye_music"
}
## Studio's extra settings of a Pokémon, as the maker's options.
const EXTRAS: Dictionary[String, String] = {
	"givenName": "nickname",
	"caughtWith": "ball",
	"gender": "gender",
	"nature": "nature",
	"itemHeld": "held_item",
	"ability": "ability",
	"loyalty": "friendship",
	"moves": "moves",
	"originalTrainerName": "trainer_name",
	"originalTrainerId": "trainer_id",
	"ivs": "ivs",
	"evs": "evs",
}
## Studio's stats in its `ivs` and `evs`, as the engine's.
const STATS: Dictionary[String, StringName] = {
	"hp": &"hp",
	"atk": &"attack",
	"dfe": &"defense",
	"spd": &"speed",
	"ats": &"special_attack",
	"dfs": &"special_defense",
}

@warning_ignore("shadowed_global_identifier") var log: _Log

var _paths: _Paths
var _warned: Dictionary[String, bool] = {}
## Each class's id -> its number, read when a trainer first names one.
var _classes: Dictionary[String, int] = {}


func _init(paths: _Paths, logger: _Log) -> void:
	_paths = paths
	log = logger


## The trainer `id`, or null if the project has none.
func read(id: StringName) -> WgTrainer:
	var data := _json(FOLDER + "%s.json" % id)
	if data.is_empty() or str(data.get("dbSymbol", "")) != str(id):
		if FileAccess.file_exists(_paths.resolve(&"data", FOLDER + "%s.json" % id)):
			_warn_once("%s.json: not a Studio trainer" % id)
		return null
	var number := int(data.get("id", 0))
	if str(id) != "trainer_%d" % number:
		# Studio's scripts name a trainer by its number.
		_warn_once("trainer %s: its scripts' number %d finds trainer_%d" % [id, number, number])
	var trainer := WgTrainer.new()
	trainer.id = id
	trainer.name = "{text:%d:%d}" % [NAMES, number]
	trainer.title = _class_label(str(data.get("classSymbol", "")))
	trainer.set_meta(CLASS, str(data.get("classSymbol", "")))
	trainer.won_text = "{text:%d:%d}" % [WON_TEXTS, number]
	trainer.lost_text = "{text:%d:%d}" % [LOST_TEXTS, number]
	trainer.ai = clampi(int(data.get("ai", 1)), 0, 7)
	trainer.money = int(data.get("baseMoney", 0))
	trainer.double = int(data.get("vsType", 1)) == DOUBLE
	trainer.triple = int(data.get("vsType", 1)) == TRIPLE
	var party: Variant = data.get("party", [])
	for row: Variant in party if party is Array else []:
		if row is Dictionary:
			trainer.party.append(pokemon_of(row))
	var bag: Variant = data.get("bagEntries", [])
	for entry: Variant in bag if bag is Array else []:
		if entry is Dictionary and int((entry as Dictionary).get("amount", 0)) > 0:
			var item := StringName(str((entry as Dictionary).get("dbSymbol", "")))
			trainer.bag[item] = trainer.bag.get(item, 0) + int(entry["amount"])
	var found: Variant = data.get("resources", {})
	trainer.set_meta(FILES, _files(found if found is Dictionary else {}))
	trainer.battle_script = _battle_script(int(data.get("battleId", 0)))
	return trainer


## The trainer `id` as a Studio project read in place gives it: its
## pictures read from Studio's files, its musics named by theirs.
func read_in_place(id: StringName) -> WgTrainer:
	var trainer := read(id)
	if trainer == null:
		return null
	var files: Dictionary = trainer.get_meta(FILES, {})
	for field: StringName in files:
		var source := str(files[field])
		if field in MUSICS.values():
			trainer.set(field, StringName(source.get_file()))
		else:
			trainer.set(field, _paths.texture(source))
	trainer.remove_meta(FILES)
	trainer.remove_meta(CLASS)
	return trainer


func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	var folder := _paths.resolve(&"data", FOLDER)
	if not DirAccess.dir_exists_absolute(folder):
		return found
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			found.append(StringName(file.get_basename()))
	return found


## A row of Studio's party as the trainer's: its species, form and level
## (fixed, or a range drawn), its shininess (automatic: the maker's draw;
## a rate of 0: never; else one chance in 1 ÷ the rate) and its extra
## settings (`expandPokemonSetup`) as the maker's options. Contest
## conditions and rareness, which a trainer's Pokémon does not use, are
## left out.
func pokemon_of(encounter: Dictionary) -> Dictionary:
	var drawn := _StudioEncounters.drawn_pokemon(encounter)
	var row := {"species": drawn["species"], "form": drawn["form"]}
	if drawn["min_level"] == drawn["max_level"]:
		row["level"] = drawn["min_level"]
	else:
		row["min_level"] = drawn["min_level"]
		row["max_level"] = drawn["max_level"]
	match int(drawn["shiny_rate"]):
		0:
			pass
		-1:
			row["shiny"] = false
		var rate:
			row["shiny_rate"] = rate
	var extras: Variant = encounter.get("expandPokemonSetup", [])
	for extra: Variant in extras if extras is Array else []:
		var kind := str((extra as Dictionary).get("type", "")) if extra is Dictionary else ""
		if not EXTRAS.has(kind):
			continue
		var value: Variant = extra["value"]
		match kind:
			"ivs", "evs":
				var stats := {}
				for stat: String in STATS:
					if value is Dictionary and (value as Dictionary).has(stat):
						stats[STATS[stat]] = int(value[stat])
				value = stats
			"moves":
				value = _moves(value if value is Array else [])
				if value == null:
					continue
			"gender", "loyalty", "originalTrainerId":
				value = int(value)
			"givenName", "originalTrainerName":
				value = str(value)
			_:
				value = StringName(str(value))
		row[EXTRAS[kind]] = value
	return row


## Studio's moves as the maker's: a move by its id, null where Studio
## says `__undef__` (the move learned by level stays), an empty id where it
## says `__remove__` (that place taken away); null for none set.
static func _moves(moves: Array) -> Variant:
	var given := []
	for move: Variant in moves:
		var id := str(move) if move != null else UNSET
		given.append(null if id == UNSET else (&"" if id == REMOVED else StringName(id)))
	return given if given.any(func(move: Variant) -> bool: return move != null) else null


## Its class as a label of Studio's line: the class's number in file 78;
## an unknown class, its id.
func _class_label(class_id: String) -> String:
	if _classes.is_empty():
		var folder := _paths.resolve(&"data", CLASSES)
		for file in (
			DirAccess.get_files_at(folder)
			if DirAccess.dir_exists_absolute(folder)
			else PackedStringArray()
		):
			var data := _json(CLASSES + file) if file.ends_with(".json") else {}
			if data.has("id"):
				_classes[str(data.get("dbSymbol", ""))] = int(data["id"])
	if not _classes.has(class_id):
		_warn_once("trainer class %s: none in Studio's classes" % class_id)
		return class_id
	return "{text:%d:%d}" % [CLASS_NAMES, _classes[class_id]]


## Its Studio files, as the reference finds them: its picture, its
## artworks in `graphics/battlers/`; its gym leaders' bar
## (`bar_dpp_<picture>`, else `bar_hgss_<picture>`) and mugshot
## (`mugshot_<picture>`) in `graphics/battlebacks/vs_bar/`; its musics in
## `audio/bgm/`. One not found is left out.
func _files(resources: Dictionary) -> Dictionary[StringName, String]:
	var files: Dictionary[StringName, String] = {}
	var sprite := str(resources.get("sprite", ""))
	var named := {
		&"picture": ["battlers", [sprite]],
		&"artwork_big": ["battlers", [str(resources.get("artworkFull", ""))]],
		&"artwork_small": ["battlers", [str(resources.get("artworkSmall", ""))]],
		&"vs_bar": ["battlebacks/vs_bar", ["bar_dpp_" + sprite, "bar_hgss_" + sprite]],
		&"mugshot": ["battlebacks/vs_bar", ["mugshot_" + sprite]],
	}
	for field: StringName in named:
		var candidates: Array = named[field][1]
		if sprite.is_empty() and field in [&"vs_bar", &"mugshot"]:
			continue
		for candidate: String in candidates:
			var path := _picture(named[field][0], candidate)
			if not path.is_empty():
				files[field] = path
				break
	var musics: Variant = resources.get("musics", {})
	for kind: String in MUSICS:
		var music := str((musics as Dictionary).get(kind, "")) if musics is Dictionary else ""
		if music.is_empty():
			continue
		var source := _StudioSounds.sound_file(_paths.root(&"data"), "bgm", music)
		if source.is_empty() or not _StudioSounds.is_played(source):
			_warn_once("music %s: no file Godot plays, left out" % music)
			continue
		files[MUSICS[kind]] = source
	return files


## Studio's picture `name` of `graphics/<folder>/`, its case aside, as
## Studio finds it; "" if none.
func _picture(folder: String, name: String) -> String:
	if name.is_empty():
		return ""
	var path := _paths.root(&"graphics").path_join(folder)
	var wanted := (name + ".png").to_lower()
	for file in (
		DirAccess.get_files_at(path) if DirAccess.dir_exists_absolute(path) else PackedStringArray()
	):
		if file.to_lower() == wanted:
			return path.path_join(file)
	return ""


## The game's battle script `number` (Studio's `battleId`, 0 none), as its
## battles' own: its file in the `wildgrass/studio/battle_scripts`
## setting's folder, once translated; null for none (one not translated
## yet is logged once, whatever the trainers that name it).
func _battle_script(number: int) -> GDScript:
	if number <= 0:
		return null
	var path := _BattleWords.battle_script_path(number)
	if not ResourceLoader.exists(path):
		_warn_once("battle script %s is not translated yet: its trainers fight without" % path)
		return null
	return load(path) as GDScript


func _json(relative: String) -> Dictionary:
	var path := _paths.resolve(&"data", relative)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _warn_once(message: String) -> void:
	if not _warned.has(message):
		_warned[message] = true
		log.warn(&"studio", message)
