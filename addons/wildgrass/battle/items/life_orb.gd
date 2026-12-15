## Life Orb (feature 33, step 6f), as the reference's: the holder's moves
## deal × 1.3 (`mod2_multiplier`). A blow it dealt another with a move
## marks it, unless the holder has Magic Guard or its Sheer Force took
## the move's added effects off; once the action is over, the holder
## still on the field loses 1/10 of its max HP, at least 1, "{pokemon} is
## hurt by its {item}!" (19:1044-1046) before it may faint (a fainted
## holder loses nothing), and the mark is cleared; not once the battle is
## over (its blow won it). Leaving the field clears the mark too. No banner.
## A blow a doll (Substitute) took marks it too, as the main games since
## the fifth generation; the reference's never does.
extends WgItemEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## The holder's damage, times this.
const FACTOR := 1.3

## True once a blow of the holder calls for the recoil.
var marked := false


func mod2_multiplier(user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return FACTOR if user == holder else 1.0


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if launcher != holder or target == holder or move == null:
		return
	if not _BattleAbilities.hurt_indirectly(holder):
		return
	if (
		holder.ability == &"sheer_force"
		and battle.procedures.procedure_for(move).has_added_effect(holder, move)
	):
		return
	marked = true


func on_post_substitute_damage(
	battle: WgBattle, target: WgBattler, taken: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, taken, launcher, move)


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)


func on_post_action_event(battle: WgBattle) -> void:
	if not marked or battle.is_over() or not holder.on_field():
		return
	marked = false
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(
			holder.key("wg.battle.hurt_by_item"),
			{"pokemon": holder.name(), "item": _Items.item_name(battle, name)},
			holder
		)
	]
	@warning_ignore("integer_division")
	battle.hurt(holder, maxi(holder.max_hp / 10, 1), &"", said)


func on_switch_event(_battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == holder and with != holder:
		marked = false
