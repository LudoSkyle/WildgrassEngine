## The reference's switches and variables for battles (feature 33): the
## battle config's source in a Studio project, and what the map importer
## writes into the game's `battle.json`.
extends RefCounted

## The reference's switches and variables for battles: no escape, no
## experience, its scaled and hard ways; the return point a defeat sends the
## player to (set by the nurse's common event), then common event 3; no
## catching (feature 33), and what the balls read: a cave or water under
## the player, the night's switch; the transition's id (step 9); the
## switches of a battle's result: won 37, lost 36, the player fled 35 (a
## roar too), the wild foe fled 34, a catch 38 (step 10); variable 36, Studio's trainer fighting
## beside the player in the wild (`trainer_<number>`).
const BATTLE := {
	"no_escape_flag": "switch_41",
	"no_experience_flag": "switch_42",
	"scaled_experience_flag": "switch_50",
	"hard_experience_flag": "switch_40",
	"return_map_variable": "variable_47",
	"return_x_variable": "variable_48",
	"return_y_variable": "variable_49",
	"defeat_common_event": 3,
	"no_catch_flag": "switch_43",
	"cave_condition": "on:system_tag=cave",
	"surfing_condition": "ride:surf",
	"night_condition": "switch_12",
	"transition_variable": "variable_31",
	"background_kept_condition": "switch_49",
	"no_ball_flag": "switch_45",
	"wild_ally_variable": "variable_36",
	"wild_second_ally_variable": "variable_38",
	"wild_ally_format": "trainer_%d",
	"result_flags":
	{
		"won": "switch_37",
		"lost": "switch_36",
		"fled": "switch_35",
		"blown_away": "switch_35",
		"foe_fled": "switch_34",
		"caught": "switch_38",
	},
}

## A doll's pictures (Substitute) inside the project's graphics folder,
## where it keeps its Pokémon's.
const SUBSTITUTE := {
	"substitute_front": "pokedex/pokefront/substitute.png",
	"substitute_back": "pokedex/pokeback/substitute.png",
}

## The reference's Nuzlocke mode (feature 33): on while switch 16 is, a
## defeat allowed while switch 46 is.
const NUZLOCKE := {"on_flag": "switch_16", "defeat_allowed_flag": "switch_46"}


## The battle config's source: `BATTLE`, and `SUBSTITUTE` in the project's
## graphics folder (`paths`).
static func battle(paths: WgPathsService) -> Dictionary:
	var given := BATTLE.duplicate(true)
	for field: String in SUBSTITUTE:
		given[field] = paths.resolve(&"graphics", str(SUBSTITUTE[field]))
	return given
