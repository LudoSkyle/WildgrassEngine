## A Studio project's items (`Data/Studio/items/<dbSymbol>.json`), read as
## they are the first time they are asked for: a source of the items service.
## An item's name, description and plural are Studio texts.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")

## Studio's pockets, in Studio's order: its number (`socket`), the engine's
## pocket, its name among Studio's texts; giving a key item shows it; the
## Favourites list the items registered; TMs and berries sorted by number go
## by Studio's numbers, as the games keep them.
const POCKETS: Array[Dictionary] = [
	{"id": "items", "name": "{text:100015:4}", "socket": 1},
	{"id": "balls", "name": "{text:100015:1}", "socket": 2},
	{"id": "medicine", "name": "{text:100015:0}", "socket": 6},
	{"id": "tms", "name": "{text:100015:5}", "socket": 3, "numbered": true},
	{"id": "key_items", "name": "{text:100015:8}", "socket": 5, "reveal": true},
	{"id": "berries", "name": "{text:100015:3}", "socket": 4, "numbered": true},
	{"id": "favourites", "name": "{text:9000:151}", "socket": 8, "registered": true},
]
## The pockets the bag shows in a battle (feature 33), as the reference's.
const BATTLE_POCKETS: Array[String] = ["items", "balls", "medicine", "berries"]
## The item files, inside the data folder: `<id>.json`.
const FOLDER := "Studio/items/"
## The item icons, inside the graphics folder: `<icon>.png`.
const ICONS := "icons/"
const BALLS := "ball/"
## Studio's berries' short names ("Oran"), by `berry_line`.
const BERRY_TEXTS := 100040
## Studio's watering cans: the engine's kind `watering_can` (feature 28).
const WATERING_CANS: Array[String] = ["sprayduck", "wailmer_pail", "squirt_bottle", "sprinklotad"]
const NAME_TEXTS := 100012
const DESCRIPTION_TEXTS := 100013
const PLURAL_TEXTS := 9001
## Studio's moves' names.
const MOVE_NAME_TEXTS := 100006
## Fields every Studio item has; the others go to `data`.
const FIELDS: Array[String] = [
	"klass",
	"id",
	"dbSymbol",
	"icon",
	"price",
	"socket",
	"position",
	"isLimited",
	"isMapUsable",
	"isHoldable",
	"isBattleUsable",
	"isAllowingMega",
]
## The balls' catch rules (feature 33), by Studio's id: `<rule>_ball`.
const CATCH_RULES: Array[StringName] = [
	&"beast",
	&"dive",
	&"dream",
	&"dusk",
	&"fast",
	&"heavy",
	&"level",
	&"love",
	&"lure",
	&"moon",
	&"nest",
	&"net",
	&"quick",
	&"repeat",
	&"timer",
]
## The balls whose rule already gives what Studio's rate says: their rate
## 1, else counted twice (Studio's Dive Ball says 3.5, its rule ×3.5 on
## water; its Dream Ball 255, its rule ×4 asleep).
const RULE_RATES: Array[StringName] = [&"dive", &"dream"]
## A Studio rate this high, for a ball without a rule: it always catches.
const ALWAYS_RATE := 255.0
## What the reference's balls do once they caught.
const CAUGHT_FRIENDSHIP: Dictionary[StringName, int] = {&"friend_ball": 200}
const CAUGHT_HEAL: Array[StringName] = [&"heal_ball"]
const THIEVES: Array[StringName] = [&"rocket_ball"]
## Studio's items of the bare kind `HealingItem` the engine uses in a
## battle (feature 33), by id.
const BATTLE_KINDS: Dictionary[StringName, StringName] = {
	&"dire_hit": &"focus", &"guard_spec": &"mist"
}

## Studio's statuses an item cures, as the engine's; confusion a battle's
## (feature 33), flinch left out.
const STATUSES: Dictionary[String, StringName] = {
	"POISONED": &"poison",
	"PARALYZED": &"paralysis",
	"BURN": &"burn",
	"ASLEEP": &"sleep",
	"FROZEN": &"freeze",
	"TOXIC": &"toxic",
	"DEATH": &"fainted",
	"CONFUSED": &"confusion",
}
## Studio's stats an item boosts, as the engine's; their stages a battle's
## (feature 33).
const STATS: Dictionary[String, StringName] = {
	"HP": &"hp",
	"ATK": &"attack",
	"DFE": &"defense",
	"SPD": &"speed",
	"ATS": &"special_attack",
	"DFS": &"special_defense",
	"ATK_STAGE": &"attack",
	"DFE_STAGE": &"defense",
	"SPD_STAGE": &"speed",
	"ATS_STAGE": &"special_attack",
	"DFS_STAGE": &"special_defense",
	"ACC_STAGE": &"accuracy",
	"EVA_STAGE": &"evasion",
}
## Studio's mints, by id: the nature each gives.
const MINTS: Array[StringName] = [
	&"lonely",
	&"adamant",
	&"naughty",
	&"brave",
	&"bold",
	&"impish",
	&"lax",
	&"relaxed",
	&"modest",
	&"mild",
	&"rash",
	&"quiet",
	&"calm",
	&"gentle",
	&"careful",
	&"sassy",
	&"timid",
	&"hasty",
	&"jolly",
	&"naive",
	&"serious",
]
## Studio's kinds of items that work on a Pokémon or start a common event
## as the engine's kinds: the engine's kind and its fields, read from
## Studio's.
const EFFECTS: Dictionary[StringName, StringName] = {
	&"constant_heal": &"heal",
	&"rate_heal": &"heal",
	&"status_heal": &"heal",
	&"status_constant_heal": &"heal",
	&"status_rate_heal": &"heal",
	&"pp_heal": &"pp",
	&"all_pp_heal": &"all_pp",
	&"pp_increase": &"pp_up",
	&"ev_boost": &"ev",
	&"level_increase": &"level_increase",
	&"exp_give": &"experience",
	&"repel": &"repel",
	&"event": &"event",
	&"stat_boost": &"stat_boost",
	&"fleeing": &"fleeing",
}
## Studio's items the reference works by their id, as the engine's kinds
## and fields: Honey brings a wild Pokémon out; Sacred Ash revives the whole
## party, its PP left as the main games' (the reference's restores them);
## the Ability Capsule swaps the first and second abilities, refused to
## Zygarde, Greninja and Rockruff with Own Tempo; the Ability Patch, the
## hidden one and the first. Gracidea makes Shaymin Sky at dawn or by day,
## not frozen; the Reveal Glass turns the forces of nature Therian and back;
## the Prison Bottle makes Hoopa Unbound.
const BY_ID: Dictionary[StringName, Dictionary] = {
	&"honey": {"kind": &"honey", "fields": {}},
	&"sacred_ash": {"kind": &"revive_all", "fields": {"pp": false}},
	&"ability_capsule":
	{
		"kind": &"ability",
		"fields": {"swap": "first", "refused": ["zygarde", "greninja", "rockruff:own_tempo"]}
	},
	&"ability_patch": {"kind": &"ability", "fields": {"swap": "hidden"}},
	&"gracidea":
	{
		"kind": &"form",
		"fields":
		{
			"species": ["shaymin"],
			"form": 1,
			"moments": ["dawn", "day"],
			"not_frozen": true,
			"not_fainted": true,
		}
	},
	&"reveal_glass":
	{
		"kind": &"form",
		"fields":
		{"species": ["tornadus", "thundurus", "landorus", "enamorus"], "form": 1, "back": true}
	},
	&"prison_bottle":
	{"kind": &"form", "fields": {"species": ["hoopa"], "form": 1, "back": true, "days": 3}},
}
## Facing a pond, the sea or rapids: the reference's water to fish in.
const FACING_WATER := (
	"faces:system_tag=pond|faces:system_tag=sea|"
	+ "faces:system_tag=rapids_left|faces:system_tag=rapids_right|"
	+ "faces:system_tag=rapids_up|faces:system_tag=rapids_down"
)
## The reference's conditions of the items that start a common event
## (feature 32), by common event: the bikes, not surfing, on one or
## outdoors or in a cave (switches 23 or 17, 20, 21); the Escape Rope and
## Dig, in a cave; the rods, facing a pond, the sea or rapids.
const EVENT_CONDITIONS: Dictionary[int, String] = {
	11: "!ride:surf,switch_23|switch_20|switch_21",
	33: "!ride:surf,switch_17|switch_20|switch_21",
	13: "switch_21",
	14: "switch_21",
	22: FACING_WATER,
	23: FACING_WATER,
	24: FACING_WATER,
}

@warning_ignore("shadowed_global_identifier") var log: _Log

var _paths: _Paths


func _init(paths: _Paths, logger: _Log) -> void:
	_paths = paths
	log = logger


## The engine's kind and fields of a Studio item that works on a Pokémon or
## starts a common event, from its kind (Studio's `klass`), id (a mint) and
## fields; {} if none.
static func effect(kind: StringName, id: StringName, data: Dictionary) -> Dictionary:
	var friendship := -int(data.get("loyalty_malus", 0))
	if String(id).ends_with("_mint") and StringName(String(id).trim_suffix("_mint")) in MINTS:
		return {
			"kind": &"nature", "fields": {"nature": StringName(String(id).trim_suffix("_mint"))}
		}
	if BY_ID.has(id):
		return BY_ID[id].duplicate(true)
	if BATTLE_KINDS.has(id):
		return {"kind": BATTLE_KINDS[id], "fields": {"friendship": friendship}}
	match EFFECTS.get(kind, &""):
		&"heal":
			var statuses: Array[StringName] = []
			for status: Variant in data.get("status_list", []):
				if STATUSES.has(str(status)):
					statuses.append(STATUSES[str(status)])
			return {
				"kind": &"heal",
				"fields":
				{
					"hp": int(data.get("hp_count", 0)),
					"hp_rate": float(data.get("hp_rate", 0.0)),
					"statuses": statuses,
					"friendship": friendship
				}
			}
		&"pp", &"all_pp":
			return {
				"kind": EFFECTS[kind],
				"fields": {"pp": int(data.get("pp_count", 0)), "friendship": friendship}
			}
		&"pp_up":
			return {
				"kind": &"pp_up",
				"fields": {"max": bool(data.get("is_max", false)), "friendship": friendship}
			}
		&"ev":
			return {
				"kind": &"ev",
				"fields":
				{
					"stat": STATS.get(str(data.get("stat", "")), &""),
					"count": int(data.get("count", 0)),
					"friendship": friendship
				}
			}
		&"level_increase":
			return {
				"kind": &"level_increase",
				"fields": {"levels": int(data.get("level_count", 1)), "friendship": friendship}
			}
		&"experience":
			return {"kind": &"experience", "fields": {"experience": int(data.get("exp_count", 0))}}
		&"repel":
			return {"kind": &"repel", "fields": {"steps": int(data.get("repel_count", 0))}}
		&"event":
			var number := int(data.get("event_id", 0))
			return {
				"kind": &"event",
				"fields": {"common_event": number, "condition": EVENT_CONDITIONS.get(number, "")}
			}
		&"stat_boost":
			return {
				"kind": &"stat_boost",
				"fields":
				{
					"stat": STATS.get(str(data.get("stat", "")), &""),
					"count": int(data.get("count", 1)),
					"friendship": friendship
				}
			}
		&"fleeing":
			return {"kind": &"fleeing", "fields": {}}
	return {}


## What a Studio ball `id` adds to its data (feature 33): its `catch_rule`
## from its id, its `catch_rate` (Studio's), 1 for a rule that already
## gives it; `always` for a rate of 255 without a rule (the Master Ball);
## what it does once it caught; `thief` for one that catches a trainer's.
static func ball(id: StringName, data: Dictionary) -> Dictionary:
	var added := {}
	var rule := (
		StringName(String(id).trim_suffix("_ball")) if String(id).ends_with("_ball") else &""
	)
	var rate := float(data.get("catch_rate", 1.0))
	if rule in CATCH_RULES:
		added["catch_rule"] = rule
		if rule in RULE_RATES:
			rate = 1.0
	elif rate >= ALWAYS_RATE:
		added["always"] = true
	added["catch_rate"] = rate
	if CAUGHT_FRIENDSHIP.has(id):
		added["caught_friendship"] = CAUGHT_FRIENDSHIP[id]
	if id in CAUGHT_HEAL:
		added["caught_heal"] = true
	if id in THIEVES:
		added["thief"] = true
	return added


## The bag's pockets of a Studio project, as the bag config has them.
static func pockets() -> Array:
	var shown := []
	for pocket: Dictionary in POCKETS:
		var kept := pocket.duplicate()
		kept.erase("socket")
		shown.append(kept)
	return shown


## Every item id of the project, by its file.
func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	var path := _paths.resolve(&"data", FOLDER)
	if not DirAccess.dir_exists_absolute(path):
		return found
	# Numbers counted: tm99 before tm100, as a player reads them.
	var files: Array[String] = []
	files.assign(DirAccess.get_files_at(path))
	var natural := func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0
	files.sort_custom(natural)
	for file in files:
		if file.ends_with(".json"):
			found.append(StringName(file.get_basename()))
	return found


## The item of `id`, or null if the project has none.
func read(id: StringName) -> WgItem:
	var path := _paths.resolve(&"data", FOLDER + "%s.json" % id)
	if not FileAccess.file_exists(path):
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var data: Dictionary = parsed if parsed is Dictionary else {}
	if not parsed is Dictionary or str(data.get("dbSymbol", "")) != str(id):
		log.error(&"studio", "%s: not a Studio item" % path)
		return null
	var item := WgItem.new()
	item.id = id
	item.kind = StringName(str(data.get("klass", "Item")).trim_suffix("Item").to_snake_case())
	var number := int(data.get("id", 0))
	item.name = "{text:%d:%d}" % [NAME_TEXTS, number]
	# A TM's name tells its move, as the reference's ("TM01 Work Up").
	var taught := _move_number(str(data.get("move", ""))) if item.kind == &"tech" else 0
	if taught > 0:
		item.name += " {text:%d:%d}" % [MOVE_NAME_TEXTS, taught]
	item.description = "{text:%d:%d}" % [DESCRIPTION_TEXTS, number]
	item.plural = "{text:%d:%d}" % [PLURAL_TEXTS, number]
	item.pocket = _pocket(int(data.get("socket", 0)))
	item.position = int(data.get("position", 0))
	item.price = int(data.get("price", 0))
	item.consumed = bool(data.get("isLimited", true))
	# Studio's only limit is the bag's: a key item given twice is held twice.
	item.stacks = true
	item.usable = bool(data.get("isMapUsable", false))
	item.holdable = bool(data.get("isHoldable", false))
	item.battle_usable = bool(data.get("isBattleUsable", false))
	# A Mega Bracelet's, Mega Glasses' (feature 33, step 11).
	if bool(data.get("isAllowingMega", false)):
		item.data["allows_mega"] = true
	if data.has("icon"):
		item.icon_path = _paths.resolve(&"graphics", ICONS + "%s.png" % data["icon"])
		item.on_missing_icon = _paths.report_missing.bind("item %s" % id)
	for key: String in data:
		if key not in FIELDS:
			item.data[key.to_snake_case()] = data[key]
	# Studio's number of the item: a script may name it by it.
	item.data["number"] = number
	# Its effect on a Pokémon as the engine's kind (Studio's kind given up).
	var works := effect(item.kind, id, item.data)
	if not works.is_empty():
		item.kind = works["kind"]
		item.data.merge(works["fields"], true)
	if item.kind == &"ball":
		item.data.merge(ball(id, item.data), true)
		# Its sheet in battle (feature 33, step 9), read once it is thrown;
		# a missing one is reported.
		if data.has("spriteFilename"):
			var sheet := _paths.resolve(&"graphics", BALLS + "%s.png" % data["spriteFilename"])
			if _paths.exists(sheet):
				item.data["ball_sheet"] = sheet
			else:
				_paths.report_missing(sheet, "ball %s" % id)
	# A berry as the engine's berry trees read it (feature 28): its growth
	# and drain rate in hours, its yields.
	if bool(data.get("isBerry", false)) and data.get("berryData") is Dictionary:
		var berry: Dictionary = data["berryData"]
		item.data["berry"] = {
			"growth_hours": float(berry.get("growth", 0)),
			"drain_hours": float(berry.get("drainRate", 0)),
			"min_yield": int(berry.get("minYield", 1)),
			"max_yield": int(berry.get("maxYield", 1)),
			"tag": "{text:%d:%d}" % [BERRY_TEXTS, berry_line(number)]
		}
		# Natural Gift's type and power (design 41, batch 8).
		if str(berry.get("naturalGiftType", "__undef__")) != "__undef__":
			item.data["berry"]["natural_gift_type"] = str(berry["naturalGiftType"])
		if berry.has("naturalGiftPower"):
			item.data["berry"]["natural_gift_power"] = int(berry["naturalGiftPower"])
	if str(id) in WATERING_CANS:
		item.kind = &"watering_can"
	return item


## The line of Studio's berries' short names of item `number`, as the
## reference counts it: the first berries from 149, the later ones from 686.
static func berry_line(number: int) -> int:
	if number < 213:
		return number - 149
	if number > 685:
		return number - 622
	return 0


## Studio's number of move `id`; 0 if the project has none.
func _move_number(id: String) -> int:
	var path := _paths.resolve(&"data", "Studio/moves/%s.json" % id)
	var parsed: Variant = (
		JSON.parse_string(FileAccess.get_file_as_string(path))
		if not id.is_empty() and FileAccess.file_exists(path)
		else null
	)
	return int((parsed as Dictionary).get("id", 0)) if parsed is Dictionary else 0


static func _pocket(socket: int) -> StringName:
	for pocket: Dictionary in POCKETS:
		if int(pocket["socket"]) == socket:
			return StringName(str(pocket["id"]))
	return &""
