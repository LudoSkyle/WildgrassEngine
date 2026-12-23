## Defeatist, Rivalry, Slow Start, Wonder Skin and Merciless (design 41,
## batch 41), as the reference's, with no banner nor words:
## - Defeatist: the holder's moves × 0.5 below half its max HP;
## - Rivalry: its moves × 1.25 on a target of its gender, × 0.75 on one of
##   the other; × 1 if either has none;
## - Slow Start: its Attack and Speed × 0.5 for its first 4 turns on the
##   field (the turn it comes in on counts as none, as the reference's);
## - Wonder Skin: the chance of a status move reaching the holder × 0.5,
##   unless the move's user breaks the mold;
## - Merciless: its moves always critical hits on a poisoned target.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## Slow Start's turns on the field with its stats halved.
const SLOW_TURNS := 5


func base_power_multiplier(user: WgBattler, target: WgBattler, _move: WgMove, _power: int) -> float:
	if user != holder:
		return 1.0
	match name:
		&"defeatist":
			@warning_ignore("integer_division")
			if user.hp < user.max_hp / 2:
				return 0.5
		&"rivalry":
			return _rivalry(user, target)
	return 1.0


func stat_modifier(stat: StringName) -> float:
	if name != &"slow_start" or stat not in [&"attack", &"speed"]:
		return 1.0
	var battle := current_battle
	var turns := battle.turn - holder.came_out if battle != null else 0
	return 0.5 if turns < SLOW_TURNS else 1.0


func chance_of_hit_multiplier(user: WgBattler, target: WgBattler, move: WgMove) -> float:
	if (
		name == &"wonder_skin"
		and target == holder
		and move.category == WgMove.Category.STATUS
		and not _BattleAbilities.breaks_the_mold(current_battle, user, holder)
	):
		return 0.5
	return 1.0


func forces_critical_hit(user: WgBattler, target: WgBattler, _move: WgMove) -> bool:
	return name == &"merciless" and user == holder and target.status in [&"poison", &"toxic"]


func _rivalry(user: WgBattler, target: WgBattler) -> float:
	var own := user.gender()
	var other := target.gender()
	if own == WgPokemon.Gender.NONE or other == WgPokemon.Gender.NONE:
		return 1.0
	return 1.25 if own == other else 0.75
