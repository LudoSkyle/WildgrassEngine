## Weakness Policy (held items, batch 4), as the reference's: a blow of a
## move on its standing holder that hits it super effectively shows the
## item's banner, raises its Attack and Special Attack two stages each,
## then the policy is used up, even with both stats already at their
## highest.
extends WgItemEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## The stats it raises.
const STATS: Array[StringName] = [&"attack", &"special_attack"]
## The stages each rises.
const STAGES := 2


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or move == null or not _super_effective(battle):
		return
	show_banner(battle)
	for stat in STATS:
		_BattleStatuses.change_stage(battle, holder, stat, STAGES)
	_Items.use_up(battle, holder)


## True if the blow its holder just took hit it super effectively.
func _super_effective(battle: WgBattle) -> bool:
	for index in range(battle.blows.size() - 1, -1, -1):
		var blow := battle.blows[index]
		if blow["target"] == holder:
			return float(blow["effectiveness"]) > 1.0
	return false
