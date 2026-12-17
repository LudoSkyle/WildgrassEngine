## Reflect, Light Screen and Aurora Veil (feature 33, steps 5d and 6b): on
## a side for the `battle` config's `wall_turns` (`light_clay_turns` with
## a Light Clay), the damage of the moves of its category on that side's
## Pokémon times the config's `wall_factor` (`double_wall_factor` in a
## double battle; in a triple too for Reflect and Light Screen, as the main
## games, Aurora Veil keeping the reference's single battle factor there),
## unless a critical hit or an Infiltrator's, as the reference's. Aurora
## Veil takes physical and
## special moves, but not those Reflect or Light Screen on its side
## already takes: they don't add up, as the main games' (the reference's
## do). Its words as it ends.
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
	&"aurora_veil": "wg.battle.aurora_veil.ended",
}
## The wall that takes each category, before Aurora Veil.
const BY_CATEGORY: Dictionary[WgMove.Category, StringName] = {
	WgMove.Category.PHYSICAL: &"reflect",
	WgMove.Category.SPECIAL: &"light_screen",
}

## Its side: 0 the player's, 1 the foe's.
var side := 0

var _factor := 0.5


func _init(battle: WgBattle, wall: StringName, on_side: int, turns: int) -> void:
	name = wall
	side = on_side
	counter = turns
	var beside := battle.places() == 2 or (battle.places() == 3 and wall != &"aurora_veil")
	_factor = battle.config.double_wall_factor if beside else battle.config.wall_factor
	current_battle = battle


## Court Change took it across.
func on_side_swap(to: int) -> void:
	side = to


func mod1_multiplier(user: WgBattler, target: WgBattler, move: WgMove, critical: bool) -> float:
	if target.side != side or critical or user.ability == &"infiltrator":
		return 1.0
	if name == &"aurora_veil":
		return _factor if BY_CATEGORY.has(move.category) and not _walled(move.category) else 1.0
	if not CATEGORIES.has(name) or move.category != CATEGORIES[name]:
		return 1.0
	return _factor


func on_delete(battle: WgBattle) -> void:
	if ENDED.has(name):
		battle.say(ENDED[name] + ("" if side == 0 else ".foe"))


## True if Reflect or Light Screen on its side takes `category` already.
func _walled(category: WgMove.Category) -> bool:
	var battle := current_battle
	if battle == null:
		return false
	for wall: WgBattleEffect in battle.side_effects[side]:
		if wall.name == BY_CATEGORY[category] and not wall.is_dead():
			return true
	return false
