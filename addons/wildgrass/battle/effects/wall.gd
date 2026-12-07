## Reflect and Light Screen (feature 33, step 5d): on a side for the
## `battle` config's `wall_turns` (`light_clay_turns` with a Light Clay),
## the damage of the moves of its category on that side's Pokémon times
## the config's `wall_factor`, unless a critical hit or an Infiltrator's,
## as the reference's. Its words as it ends.
extends WgBattleEffect

## The category each wall weakens.
const CATEGORIES: Dictionary[StringName, WgMove.Category] = {
	&"reflect": WgMove.Category.PHYSICAL,
	&"light_screen": WgMove.Category.SPECIAL,
}
## Its words as it ends, on the player's side (the foe's: `.foe`).
const ENDED: Dictionary[StringName, String] = {
	&"reflect": "wg.battle.reflect.ended",
	&"light_screen": "wg.battle.light_screen.ended",
}

## Its side: 0 the player's, 1 the foe's.
var side := 0

var _factor := 0.5


func _init(battle: WgBattle, wall: StringName, on_side: int, turns: int) -> void:
	name = wall
	side = on_side
	counter = turns
	_factor = battle.config.wall_factor


func mod1_multiplier(user: WgBattler, target: WgBattler, move: WgMove, critical: bool) -> float:
	if (
		target.side != side
		or critical
		or user.ability == &"infiltrator"
		or not CATEGORIES.has(name)
		or move.category != CATEGORIES[name]
	):
		return 1.0
	return _factor


func on_delete(battle: WgBattle) -> void:
	if ENDED.has(name):
		battle.say(ENDED[name] + ("" if side == 0 else ".foe"))
