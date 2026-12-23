## Cotton Down, as the reference's: each blow of another's move on its
## holder, still standing, lowers by one the Speed of every other Pokémon on
## the field, ally or foe, its banner first; those whose Speed can't fall
## (`stage_changes()`) are left alone, unsaid, and nothing with none.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	var slowed := battle.fighting().filter(
		func(each: WgBattler) -> bool:
			return (
				each != holder and _BattleStatuses.stage_changes(battle, each, &"speed", -1, holder)
			)
	)
	if slowed.is_empty():
		return
	show_banner(battle)
	for each: WgBattler in slowed:
		_BattleStatuses.change_stage(battle, each, &"speed", -1, holder)
