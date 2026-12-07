## Rattled (feature 33, step 6d'), as the reference's: a Ghost, Dark or
## Bug move of another, the holder still standing, gives it a stage of
## Speed, its banner first. Intimidate lowering its Attack does too
## (`intimidate.gd`).
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const TYPES: Array[StringName] = [&"ghost", &"dark", &"bug"]


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if move.type in TYPES:
		rattle(battle)


## Its banner, then a stage of Speed.
func rattle(battle: WgBattle) -> void:
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"speed", 1, holder)
