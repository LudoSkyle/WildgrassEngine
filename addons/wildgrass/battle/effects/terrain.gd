## The terrain of a battle (feature 33, step 5e): electric, grassy, misty
## or psychic, for the `battle` config's `terrain_turns` (with a Terrain
## Extender, `terrain_extender_turns`), counting the turn it starts; on its
## last, it ends with its words, as the reference's. What it does (a
## grassy terrain's healing, a misty one's guard) comes with step 6.
extends WgBattleEffect

## Its words as it starts; as it ends, `.ended`.
const STARTED: Dictionary[StringName, String] = {
	&"electric_terrain": "wg.battle.electric_terrain",
	&"grassy_terrain": "wg.battle.grassy_terrain",
	&"misty_terrain": "wg.battle.misty_terrain",
	&"psychic_terrain": "wg.battle.psychic_terrain",
}

## Turns left, this one counted.
var turns := 0


func _init(terrain: StringName, terrain_turns: int) -> void:
	name = terrain
	turns = terrain_turns


func on_end_turn_event(battle: WgBattle) -> void:
	turns -= 1
	if turns <= 0:
		end(battle)


## It ends now, its words said (another terrain replaces it, or its turns
## ran out).
func end(battle: WgBattle) -> void:
	if battle.terrain == self:
		battle.terrain = null
	kill()
	if STARTED.has(name):
		battle.say(STARTED[name] + ".ended")
