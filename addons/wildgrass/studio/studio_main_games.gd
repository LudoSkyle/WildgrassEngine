## The main games' values of Studio's moves where Studio's data differs
## from them (at least two of Bulbapedia, Poképédia and the Pokémon fandom
## wiki saying so, none saying otherwise).
## Each fix is a Studio key, the value Studio ships and the main games'.
## It applies only while the key holds the value Studio ships: a project
## that changed it keeps its own.
extends RefCounted

## Studio's move keys to fix, by move: `[the value Studio ships, the main
## games']`.
const MOVES: Dictionary[String, Dictionary] = {
	# Special from Generation IV to VII, its last games.
	"sonic_boom": {"category": ["physical", "special"]},
	# An ally's Special Defense, not its Special Attack.
	"aromatic_mist":
	{
		"battleStageMod":
		[
			[{"battleStage": "ATS_STAGE", "modificator": 1}],
			[{"battleStage": "DFS_STAGE", "modificator": 1}],
		],
	},
	# The Attack and Special Attack of the Grass types on the ground.
	"rototiller":
	{
		"battleStageMod":
		[
			[],
			[
				{"battleStage": "ATK_STAGE", "modificator": 1},
				{"battleStage": "ATS_STAGE", "modificator": 1},
			],
		],
	},
	# One adjacent target, not all of them.
	"night_daze": {"battleEngineAimedTarget": ["adjacent_all_pokemon", "adjacent_pokemon"]},
	# A biting move: Strong Jaw powers it up.
	"psychic_fangs": {"isBite": [false, true]},
	# Wind moves.
	"blizzard": {"isWind": [false, true]},
	"gust": {"isWind": [false, true]},
	"whirlwind": {"isWind": [false, true]},
	# A King's Rock or a Razor Fang may make their target flinch.
	"false_swipe": {"isKingRockUtility": [false, true]},
	"low_kick": {"isKingRockUtility": [false, true]},
	# On its user.
	"celebrate": {"battleEngineAimedTarget": ["adjacent_pokemon", "user"]},
	"shore_up": {"battleEngineAimedTarget": ["adjacent_pokemon", "user"]},
	# Its Speed drop is its user's, as Hammer Arm's.
	"ice_hammer": {"battleEngineMethod": ["s_basic", "s_self_stat"]},
	# A 20 % chance of a burn, paralysis or a freeze, one of them drawn;
	# Studio gives it none.
	"tri_attack":
	{
		"effectChance": [0, 20],
		"moveStatus":
		[
			[],
			[
				{"status": "BURN", "luckRate": 33},
				{"status": "PARALYZED", "luckRate": 33},
				{"status": "FROZEN", "luckRate": 34},
			],
		],
	},
	# A special move on the target's Defense, as Psyshock.
	"secret_sword": {"battleEngineMethod": ["s_basic", "s_psyshock"]},
	# 5 PP from Generation IX on.
	"recover": {"pp": [10, 5]},
	"soft_boiled": {"pp": [10, 5]},
	"milk_drink": {"pp": [10, 5]},
	"slack_off": {"pp": [10, 5]},
	# A power of 95 from Generation IX on.
	"luster_purge": {"power": [70, 95]},
	"mist_ball": {"power": [70, 95]},
}

## The moves whose fix is the ninth generation's: a game of an earlier one
## (the `rules` config) keeps Studio's value, the older one.
const FROM_NINTH: Array[String] = [
	"recover", "soft_boiled", "milk_drink", "slack_off", "luster_purge", "mist_ball"
]


## `data`, a Studio move's, with the main games' values of `MOVES` where it
## still holds Studio's, for a game of `generation` (0: none said).
static func fixed_move(data: Dictionary, generation := 0) -> Dictionary:
	var move := str(data.get("dbSymbol", ""))
	var fixes: Dictionary = MOVES.get(move, {})
	if fixes.is_empty() or (move in FROM_NINTH and generation > 0 and generation < 9):
		return data
	var fixed := data.duplicate(true)
	for key: String in fixes:
		var pair: Array = fixes[key]
		if data.has(key) and _plain(data[key]) == _plain(pair[0]):
			fixed[key] = pair[1]
	return fixed


## `value` written with its keys sorted, a whole float as an int: a JSON
## number is read as a float, the table's is an int.
static func _plain(value: Variant) -> String:
	return JSON.stringify(_whole(value), "", true)


static func _whole(value: Variant) -> Variant:
	if value is float and value == roundf(value):
		return int(value)
	if value is Array:
		return (value as Array).map(_whole)
	if value is Dictionary:
		var whole := {}
		for key: Variant in value:
			whole[key] = _whole(value[key])
		return whole
	return value
