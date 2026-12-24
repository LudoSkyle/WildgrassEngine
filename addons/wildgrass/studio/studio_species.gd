## A Studio project's species (`Data/Studio/pokemon/<dbSymbol>.json`), types
## (`Data/Studio/types/`), moves (`Data/Studio/moves/`), abilities
## (`Data/Studio/abilities/`), natures (`Data/Studio/natures/`) and
## Pokédexes (`Data/Studio/dex/`), read as they are the first time they are
## asked for: sources of the species, types, moves, abilities, natures and
## Pokédex services.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _StudioMainGames := preload("res://addons/wildgrass/studio/studio_main_games.gd")
const _StudioTileData := preload("res://addons/wildgrass/studio/studio_tile_data.gd")

## The map uses Studio's data gives a move by mistake (feature 42), read as
## none: Secret Power's 30, Rock Climb's common event ("Rock climb (check)"),
## which the reference runs from the party screen. A project giving its own
## number keeps it.
const WRONG_MAP_USES := {"secret_power": 30}
const SPECIES := "Studio/pokemon/"
const TYPES := "Studio/types/"
const DEXES := "Studio/dex/"
const MOVES := "Studio/moves/"
const ABILITIES := "Studio/abilities/"
const NATURES := "Studio/natures/"
const NAME_TEXTS := 100000
const GENUS_TEXTS := 100001
const DESCRIPTION_TEXTS := 100002
const TYPE_TEXTS := 100003
const ABILITY_NAME_TEXTS := 100004
const ABILITY_DESCRIPTION_TEXTS := 100005
const MOVE_NAME_TEXTS := 100006
const MOVE_DESCRIPTION_TEXTS := 100007
const NATURE_NAME_TEXTS := 100008
const MOVE_CONTEST_TEXTS := 100072
const FORM_NAME_TEXTS := 100067
const FORM_DESCRIPTION_TEXTS := 100068
## The last national number of each generation.
const GENERATIONS: Array[int] = [151, 251, 386, 493, 649, 721, 809, 905, 1025]
const STATS: Dictionary[String, StringName] = {
	"Hp": &"hp",
	"Atk": &"attack",
	"Dfe": &"defense",
	"Ats": &"special_attack",
	"Dfs": &"special_defense",
	"Spd": &"speed",
}
const HOW: Dictionary[String, StringName] = {
	"LevelLearnableMove": &"level",
	"TechLearnableMove": &"tm",
	"TutorLearnableMove": &"tutor",
	"BreedLearnableMove": &"egg",
	"EvolutionLearnableMove": &"evolution",
}
## Studio's conditions of an evolution as the engine's (feature 29); `id`
## and `form`, always true in the reference, left out; another kept as it
## is, for the `evolution_check` hook.
const EVOLUTION_TYPES: Dictionary[String, String] = {
	"minLevel": "min_level",
	"maxLevel": "max_level",
	"minLoyalty": "min_friendship",
	"maxLoyalty": "max_friendship",
	"itemHold": "held_item",
	"skill1": "knows",
	"skill2": "knows",
	"skill3": "knows",
	"skill4": "knows",
	"gender": "gender",
	"weather": "weather",
	"dayNight": "moment",
	"maps": "maps",
	"switch": "flag",
	"nature": "nature",
	"stone": "stone",
	"trade": "trade",
	"tradeWith": "trade_with",
	"func": "check",
	"gemme": "mega",
}
## Studio's checks (its `func` condition) that the engine's conditions
## state, with the reference's numbers: those that count in battle or by
## steps (`battle_growth.gd`, the followers' `step()`), Gimmighoul's coins,
## Ursaring's full moon at night. Ursaring's under both names: the
## reference's, and the one Studio's data packs give it.
const ENGINE_CHECKS: Dictionary[String, Array] = {
	"elv_sirfetchd": [{"type": &"critical_hits", "value": 3}],
	"elv_annihilape": [{"type": &"move_hits", "value": 20, "move": &"rage_fist"}],
	"elv_kingambit":
	[{"type": &"knocked_out", "value": 3, "species": &"bisharp", "item": &"leader_s_crest"}],
	"elv_basculin": [{"type": &"recoil", "value": 294}],
	"elv_1000steps": [{"type": &"steps", "value": 1000}],
	"elv_gimmighoul": [{"type": &"items", "value": 999, "item": &"gimmighoul_coin"}],
	"elv_ursaring":
	[{"type": &"moment", "value": "night"}, {"type": &"moon", "value": "full_moon"}],
	"elv_ursaluna":
	[{"type": &"moment", "value": "night"}, {"type": &"moon", "value": "full_moon"}],
}
## Studio's genders and moments of the day (its tone variable), as the
## engine's; its day the morning too, as the main games' (the reference's
## leaves Espeon unevolved in the morning).
const EVOLUTION_GENDERS: Array[String] = ["", "male", "female"]
const EVOLUTION_MOMENTS: Array = ["night", "dusk", "dawn", ["dawn", "day"]]
## Each picture kind: Studio's resource key, its folder inside the graphics
## folder, and its shiny folder.
const PICTURES: Dictionary[StringName, Array] = {
	&"icon": ["icon", "pokedex/pokeicon/", "pokedex/pokeiconshiny/"],
	&"front": ["front", "pokedex/pokefront/", "pokedex/pokefrontshiny/"],
	&"back": ["back", "pokedex/pokeback/", "pokedex/pokebackshiny/"],
	&"footprint": ["footprint", "pokedex/footprints/", "pokedex/footprints/"],
	&"character": ["character", "characters/", "characters/"],
	# An egg's (feature 30): one picture, shiny or not.
	&"egg_icon": ["iconEgg", "pokedex/pokeicon/", "pokedex/pokeicon/"],
	&"egg_front": ["egg", "pokedex/pokefront/", "pokedex/pokefront/"],
}
## The names the reference tries for an egg's picture its species does not
## give, in order: national number, form, name.
const EGG_NAMES: Array[String] = ["egg_%03d_%02d", "egg_%03d", "egg_%s_%02d", "egg_%s", "egg"]
## Studio's move flags, and the engine's. Studio's `isEffectChance` is not
## read: its runtime has no use for it.
const MOVE_FLAGS: Dictionary[String, StringName] = {
	"isDirect": &"contact",
	"isCharge": &"charge",
	"isRecharge": &"recharge",
	"isBlocable": &"protectable",
	"isSnatchable": &"snatchable",
	"isMirrorMove": &"mirrorable",
	"isMagicCoatAffected": &"reflectable",
	"isPunch": &"punch",
	"isBite": &"bite",
	"isPulse": &"pulse",
	"isSlicingAttack": &"slicing",
	"isSoundAttack": &"sound",
	"isWind": &"wind",
	"isDance": &"dance",
	"isPowder": &"powder",
	"isBallistics": &"ballistic",
	"isMental": &"mental",
	"isHeal": &"heal",
	"isGravity": &"gravity",
	"isUnfreeze": &"thaws",
	"isDistance": &"distance",
	"isAuthentic": &"bypasses_substitute",
	"isNonSkyBattle": &"non_sky_battle",
	"isKingRockUtility": &"flinch_item",
}
## Studio's stages a move changes, and the engine's stats.
const MOVE_STAGES: Dictionary[String, StringName] = {
	"ATK_STAGE": &"attack",
	"DFE_STAGE": &"defense",
	"SPD_STAGE": &"speed",
	"ATS_STAGE": &"special_attack",
	"DFS_STAGE": &"special_defense",
	"EVA_STAGE": &"evasion",
	"ACC_STAGE": &"accuracy",
}
## Studio's statuses a move gives, and the engine's.
const MOVE_STATUSES: Dictionary[String, StringName] = {
	"POISONED": &"poison",
	"TOXIC": &"toxic",
	"BURN": &"burn",
	"PARALYZED": &"paralysis",
	"ASLEEP": &"sleep",
	"FROZEN": &"freeze",
	"CONFUSED": &"confusion",
	"FLINCH": &"flinch",
}
const MOVE_CATEGORIES: Dictionary[String, WgMove.Category] = {
	"physical": WgMove.Category.PHYSICAL,
	"special": WgMove.Category.SPECIAL,
	"status": WgMove.Category.STATUS,
}
## Studio's stats of a nature, and the engine's.
const NATURE_STATS: Dictionary[String, StringName] = {
	"atk": &"attack",
	"dfe": &"defense",
	"spd": &"speed",
	"ats": &"special_attack",
	"dfs": &"special_defense",
}
## Studio's way of saying "no type", "no item".
const NONE: Array[String] = ["__undef__", "none", ""]

@warning_ignore("shadowed_global_identifier") var log: _Log
## The game's configs, for its generation; none: none said.
var config: _ConfigRegistry

var _paths: _Paths
## Files that are not what they should be, logged once.
var _broken: Dictionary[String, bool] = {}


func _init(paths: _Paths, logger: _Log) -> void:
	_paths = paths
	log = logger


## The species of `id`, or null if the project has none.
func read_species(id: StringName) -> WgSpecies:
	var data := _file(SPECIES, id, "species")
	if data.is_empty():
		return null
	var species := WgSpecies.new()
	species.id = id
	species.number = int(data.get("id", 0))
	species.generation = generation_of(species.number)
	species.name = "{text:%d:%d}" % [NAME_TEXTS, species.number]
	species.genus = "{text:%d:%d}" % [GENUS_TEXTS, species.number]
	species.description = "{text:%d:%d}" % [DESCRIPTION_TEXTS, species.number]
	var forms: Variant = data.get("forms", [])
	for form_data: Variant in forms if forms is Array else []:
		if form_data is Dictionary:
			species.forms.append(_form(form_data, species.number, id))
	return species


## The type of `id`, or null if the project has none.
func read_type(id: StringName) -> WgType:
	var data := _file(TYPES, id, "type")
	if data.is_empty():
		return null
	var type := WgType.new()
	type.id = id
	type.name = "{text:%d:%d}" % [TYPE_TEXTS, int(data.get("textId", 0))]
	type.color = Color.from_string(str(data.get("color", "")), Color.WHITE)
	for hit in _dicts(data, "damageTo"):
		type.damage[StringName(str(hit.get("defensiveType", "")))] = float(hit.get("factor", 1.0))
	return type


## The Pokédex of `id`, or null if the project has none.
func read_dex(id: StringName) -> WgDex:
	var data := _file(DEXES, id, "Pokédex")
	if data.is_empty():
		return null
	var dex := WgDex.new()
	dex.id = id
	if data.get("csv", {}) is Dictionary:
		var csv := _dict(data, "csv")
		dex.name = "{text:%d:%d}" % [int(csv.get("csvFileId", 0)), int(csv.get("csvTextIndex", 0))]
	dex.start = int(data.get("startId", 1))
	for creature in _dicts(data, "creatures"):
		dex.creatures.append(
			{
				"species": StringName(str(creature.get("dbSymbol", ""))),
				"form": int(creature.get("form", 0))
			}
		)
	return dex


## The move of `id`, or null if the project has none; with the main games'
## values where Studio's data differs (`studio_main_games.gd`), those of the
## game's generation.
func read_move(id: StringName) -> WgMove:
	var data := _StudioMainGames.fixed_move(_file(MOVES, id, "move"), _generation())
	if data.is_empty():
		return null
	var move := WgMove.new()
	move.id = id
	move.number = int(data.get("id", 0))
	move.name = "{text:%d:%d}" % [MOVE_NAME_TEXTS, move.number]
	move.description = "{text:%d:%d}" % [MOVE_DESCRIPTION_TEXTS, move.number]
	move.contest_description = "{text:%d:%d}" % [MOVE_CONTEST_TEXTS, move.number]
	move.type = StringName(str(data.get("type", "")))
	move.category = MOVE_CATEGORIES.get(str(data.get("category", "")), WgMove.Category.PHYSICAL)
	move.power = int(data.get("power", 0))
	move.accuracy = int(data.get("accuracy", 0))
	move.pp = int(data.get("pp", 0))
	move.priority = int(data.get("priority", 0))
	move.critical_rate = int(data.get("movecriticalRate", 1))
	move.target = StringName(str(data.get("battleEngineAimedTarget", "adjacent_pokemon")))
	for key: String in MOVE_FLAGS:
		if data.get(key, false) == true:
			move.flags.append(MOVE_FLAGS[key])
	# The reference's procedures are the engine's, without their `s_`.
	move.effect = StringName(str(data.get("battleEngineMethod", "")).trim_prefix("s_"))
	move.effect_chance = int(data.get("effectChance", 0))
	for change in _dicts(data, "battleStageMod"):
		var stage := str(change.get("battleStage", ""))
		move.stat_changes.append(
			{
				"stat": MOVE_STAGES.get(stage, StringName(stage.to_lower())),
				"stages": int(change.get("modificator", 0))
			}
		)
	for given in _dicts(data, "moveStatus"):
		var status := str(given.get("status", ""))
		move.statuses.append(
			{
				"status": MOVE_STATUSES.get(status, StringName(status.to_lower())),
				"chance": int(given.get("luckRate", 0))
			}
		)
	move.map_use = int(data.get("mapUse", 0))
	if WRONG_MAP_USES.get(String(id), -1) == move.map_use:
		move.map_use = 0
	move.contest_condition = StringName(str(data.get("condition", "")))
	move.appeal = int(data.get("appeal", 0))
	move.jam = int(data.get("jam", 0))
	for combo: Variant in _list(data, "comboMoves"):
		move.combo_moves.append(StringName(str(combo)))
	for effect: Variant in _list(data, "effectTags"):
		move.contest_effects.append(StringName(str(effect)))
	return move


## The ability of `id`, or null if the project has none. Its texts follow
## its `textId`, not its number.
func read_ability(id: StringName) -> WgAbility:
	var data := _file(ABILITIES, id, "ability")
	if data.is_empty():
		return null
	var ability := WgAbility.new()
	ability.id = id
	ability.number = int(data.get("id", 0))
	var text := int(data.get("textId", ability.number))
	ability.name = "{text:%d:%d}" % [ABILITY_NAME_TEXTS, text]
	ability.description = "{text:%d:%d}" % [ABILITY_DESCRIPTION_TEXTS, text]
	return ability


## The nature of `id`, or null if the project has none.
func read_nature(id: StringName) -> WgNature:
	var data := _file(NATURES, id, "nature")
	if data.is_empty():
		return null
	var nature := WgNature.new()
	nature.id = id
	nature.number = int(data.get("id", 0))
	nature.name = "{text:%d:%d}" % [NATURE_NAME_TEXTS, nature.number]
	var stats := _dict(data, "stats")
	for key: String in NATURE_STATS:
		nature.stats[NATURE_STATS[key]] = int(stats.get(key, 100))
	if data.get("flavors", {}) is Dictionary:
		var flavors := _dict(data, "flavors")
		for side: String in ["liked", "disliked"]:
			var flavor := str(flavors.get(side, ""))
			nature.set(side + "_flavor", StringName(flavor) if flavor not in NONE else &"")
	return nature


func move_ids() -> Array[StringName]:
	return _ids(MOVES)


func ability_ids() -> Array[StringName]:
	return _ids(ABILITIES)


func nature_ids() -> Array[StringName]:
	return _ids(NATURES)


func dex_ids() -> Array[StringName]:
	return _ids(DEXES)


## True if the project has a regional Pokédex.
func has_regional() -> bool:
	return FileAccess.file_exists(_paths.resolve(&"data", DEXES + "regional.json"))


func species_ids() -> Array[StringName]:
	return _ids(SPECIES)


func type_ids() -> Array[StringName]:
	return _ids(TYPES)


## The generation of a national number; 0 past the last known.
static func generation_of(number: int) -> int:
	for index in GENERATIONS.size():
		if number >= 1 and number <= GENERATIONS[index]:
			return index + 1
	return 0


func _form(data: Dictionary, number := 0, symbol: StringName = &"") -> WgSpeciesForm:
	var form := WgSpeciesForm.new()
	form.form = int(data.get("form", 0))
	if data.get("formTextId", {}) is Dictionary:
		var texts := _dict(data, "formTextId")
		if form.form != 0:
			form.name = "{text:%d:%d}" % [FORM_NAME_TEXTS, int(texts.get("name", 0))]
		if int(texts.get("description", 0)) > 0:
			form.description = (
				"{text:%d:%d}" % [FORM_DESCRIPTION_TEXTS, int(texts.get("description", 0))]
			)
	form.height = float(data.get("height", 0.0))
	form.weight = float(data.get("weight", 0.0))
	for key: String in ["type1", "type2"]:
		if str(data.get(key, "")) not in NONE:
			form.types.append(StringName(str(data[key])))
	for suffix: String in STATS:
		form.base_stats[STATS[suffix]] = int(data.get("base" + suffix, 0))
		form.effort[STATS[suffix]] = int(data.get("ev" + suffix, 0))
	form.catch_rate = int(data.get("catchRate", 0))
	form.base_experience = int(data.get("baseExperience", 0))
	form.growth_rate = int(data.get("experienceType", 0))
	form.base_friendship = int(data.get("baseLoyalty", 0))
	form.female_rate = float(data.get("femaleRate", 50.0))
	for group: Variant in _list(data, "breedGroups"):
		form.egg_groups.append(int(group))
	form.hatch_steps = int(data.get("hatchSteps", 0))
	form.baby = StringName(str(data.get("babyDbSymbol", "")))
	form.baby_form = int(data.get("babyForm", 0))
	for held in _dicts(data, "itemHeld"):
		if str(held.get("dbSymbol", "")) not in NONE:
			form.held_items.append(
				{"item": StringName(str(held["dbSymbol"])), "chance": float(held.get("chance", 0))}
			)
	for ability: Variant in _list(data, "abilities"):
		form.abilities.append(StringName(str(ability)))
	for evolution in _dicts(data, "evolutions"):
		var conditions := []
		for condition in _dicts(evolution, "conditions"):
			if not str(condition.get("type", "")) in ["id", "form"]:
				conditions.append_array(
					evolution_conditions(str(condition.get("type", "")), condition.get("value"))
				)
		form.evolutions.append(
			{
				"species": StringName(str(evolution.get("dbSymbol", ""))),
				"form": int(evolution.get("form", 0)),
				"conditions": conditions
			}
		)
	for move in _dicts(data, "moveSet"):
		if HOW.has(str(move.get("klass", ""))):
			form.moves.append(
				{
					"move": StringName(str(move.get("move", ""))),
					"how": HOW[str(move["klass"])],
					"level": int(move.get("level", 0))
				}
			)
	form.front_offset_y = int(data.get("frontOffsetY", 0))
	var resources: Variant = data.get("resources", {})
	if resources is Dictionary:
		_pictures(form, resources, number, symbol)
	return form


## The form's pictures and cry, as paths in the project's folders; an egg's
## the species does not give found as the reference finds it (`EGG_NAMES`).
func _pictures(
	form: WgSpeciesForm, resources: Dictionary, number := 0, symbol: StringName = &""
) -> void:
	for kind: StringName in [&"egg_icon", &"egg_front"]:
		var key: String = PICTURES[kind][0]
		if str(resources.get(key, "")).is_empty():
			resources = resources.duplicate()
			resources[key] = _egg_file(PICTURES[kind][1], number, form.form, symbol)
	for kind: StringName in PICTURES:
		var place: Array = PICTURES[kind]
		var variants := {
			"": [place[0], place[1]],
			"_female": [place[0] + "F", place[1]],
			"_shiny": [place[0] + "Shiny", place[2]],
			"_shiny_female": [place[0] + "ShinyF", place[2]],
		}
		for suffix: String in variants:
			var file := str(resources.get(variants[suffix][0], ""))
			if not file.is_empty():
				form.pictures[StringName(kind + suffix)] = _paths.resolve(
					&"graphics", variants[suffix][1] + file + ".png"
				)
	var cry := str(resources.get("cry", ""))
	if not cry.is_empty():
		form.pictures[&"cry"] = _paths.resolve(&"audio", "se/cries/" + cry)


## The first of `EGG_NAMES` in `folder` of the graphics; `egg` if none.
func _egg_file(folder: String, number: int, form: int, symbol: StringName) -> String:
	for pattern: String in EGG_NAMES:
		var named := pattern
		match pattern.count("%"):
			1:
				named = pattern % (number if pattern.contains("%03d") else String(symbol))
			2:
				named = (
					pattern
					% ([number, form] if pattern.contains("%03d") else [String(symbol), form])
				)
		if FileAccess.file_exists(_paths.resolve(&"graphics", folder + named + ".png")):
			return named
	return "egg"


## The generation the game follows (the `rules` config); 0: none said.
func _generation() -> int:
	return (config.get_config(&"rules") as WgRulesConfig).generation if config != null else 0


func _file(folder: String, id: StringName, what: String) -> Dictionary:
	var path := _paths.resolve(&"data", folder + "%s.json" % id)
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	var parsed: Variant = (
		parser.data if parser.parse(FileAccess.get_file_as_string(path)) == OK else null
	)
	var data: Dictionary = parsed if parsed is Dictionary else {}
	if not parsed is Dictionary or str(data.get("dbSymbol", "")) != str(id):
		if not _broken.has(path):
			_broken[path] = true
			log.error(&"studio", "%s: not a Studio %s" % [path.get_file(), what])
		return {}
	return data


func _ids(folder: String) -> Array[StringName]:
	var found: Array[StringName] = []
	var path := _paths.resolve(&"data", folder)
	if not DirAccess.dir_exists_absolute(path):
		return found
	for file in DirAccess.get_files_at(path):
		if file.ends_with(".json"):
			found.append(StringName(file.get_basename()))
	return found


static func _list(data: Dictionary, key: String) -> Array:
	var value: Variant = data.get(key, [])
	return value if value is Array else []


## The dictionaries of the list at `key`, anything else left out.
static func _dicts(data: Dictionary, key: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Variant in _list(data, key):
		if entry is Dictionary:
			found.append(entry)
	return found


## The dictionary at `key`; empty if there is none.
static func _dict(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key, {})
	return value if value is Dictionary else {}


## Studio's condition of an evolution as the engine's (feature 29): those
## of a check the engine's conditions state (`ENGINE_CHECKS`), else the one
## `evolution_condition()` gives.
static func evolution_conditions(type: String, value: Variant) -> Array[Dictionary]:
	if type == "func" and ENGINE_CHECKS.has(str(value)):
		var stated: Array[Dictionary] = []
		for condition: Dictionary in ENGINE_CHECKS[str(value)]:
			stated.append(condition.duplicate())
		return stated
	return [evolution_condition(type, value)]


## Studio's condition of an evolution as the engine's, one for one: its
## type renamed, its gender and moment named, its switch a story flag, its
## system tag (`env`) the tile data `system_tag` the player stands on.
static func evolution_condition(type: String, value: Variant) -> Dictionary:
	var named: String = EVOLUTION_TYPES.get(type, type)
	match type:
		"env":
			return {
				"type": &"tile",
				"data": &"system_tag",
				"value": _StudioTileData.TAG_NAMES.get(int(value), str(int(value)))
			}
		"gender":
			value = (
				EVOLUTION_GENDERS[int(value)]
				if int(value) > 0 and int(value) < EVOLUTION_GENDERS.size()
				else ""
			)
		"dayNight":
			value = (
				EVOLUTION_MOMENTS[int(value)]
				if int(value) >= 0 and int(value) < EVOLUTION_MOMENTS.size()
				else ""
			)
		"switch":
			value = "switch_%d" % int(value)
		"nature", "minLevel", "maxLevel", "minLoyalty", "maxLoyalty":
			value = int(value)
		"maps":
			value = (
				(value as Array).map(func(number: Variant) -> int: return int(number))
				if value is Array
				else []
			)
	return {"type": StringName(named), "value": value}
