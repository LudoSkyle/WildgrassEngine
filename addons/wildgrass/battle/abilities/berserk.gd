## Berserk (design 41, batch 40), as the reference's: another's move
## bringing its holder from above half its HP to half or less, at its last
## blow and the holder standing, its Sp. Atk rises by one, its banner
## first; nothing, unsaid, when it couldn't rise (`stage_changes()`). Not
## when the user's Sheer Force took the move's added effects off. The HP
## before is the holder's before the move's first blow on it.
extends WgAbilityEffect

const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The holder's HP before the move's first blow on it.
var _before := 0


func on_post_damage(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if _blows_on_holder(battle) == 1:
		_before = holder.hp + lost
	if not _BattleFormulas.last_blow(battle) or holder.hp * 2 > holder.max_hp:
		return
	if _before * 2 <= holder.max_hp:
		return
	if (
		launcher.ability == &"sheer_force"
		and battle.procedures.procedure_for(move).has_added_effect(launcher, move)
	):
		return
	if not _BattleStatuses.stage_changes(battle, holder, &"special_attack", 1, holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"special_attack", 1, holder)


## How many of the action's blows reached the holder, not a doll nor kept off.
func _blows_on_holder(battle: WgBattle) -> int:
	var count := 0
	for blow: Dictionary in battle.blows:
		if blow.get("target") == holder and not blow.has("substitute") and not blow.has("kept_off"):
			count += 1
	return count
