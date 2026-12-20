## Gooey, Water Compaction and Anger Point (feature 33, step 6e'), as the
## reference's: after another's move hit the holder, still standing, its
## banner then a stage changed, with its words:
## - Gooey, and Tangling Hair its row (design 41, batch 36): a contact
##   move's user, standing, -1 Speed, no launcher; nothing, unsaid, when
##   that Speed couldn't fall (`stage_changes()`: −6, Clear Body, Mist), as
##   the reference's;
## - Water Compaction: a Water move, +2 Defense;
## - Anger Point: a critical hit, Attack to +6.
## Nothing, unsaid, when that stage can't move any more.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	match name:
		&"gooey", &"tangling_hair":
			if (
				launcher.is_alive()
				and _BattleField.makes_contact(launcher, move)
				and _BattleStatuses.stage_changes(battle, launcher, &"speed", -1)
			):
				show_banner(battle)
				_BattleStatuses.change_stage(battle, launcher, &"speed", -1)
		&"water_compaction":
			if move.type == &"water" and _can_rise(&"defense"):
				show_banner(battle)
				_BattleStatuses.change_stage(battle, holder, &"defense", 2, holder)
		&"anger_point":
			if holder.critical_taken and _can_rise(&"attack"):
				show_banner(battle)
				_BattleStatuses.change_stage(
					battle, holder, &"attack", 2 * WgBattler.MOST_STAGE, holder
				)


func _can_rise(stat: StringName) -> bool:
	return holder.stages.get(stat, 0) < WgBattler.MOST_STAGE
