## Emergency Exit and Wimp Out (design 39, batch 5), as the reference's:
## once the action is over, a holder that a move's blows brought from above
## half its HP to half or less shows its banner and leaves. In a trainer
## battle, its trainer chooses who comes (a request of `switch_requests`:
## the player is asked), its move still to come lost; once in the battle,
## as the reference's. In a wild battle it flees, "{pokemon} fled from
## battle!", and the battle is over (`foe_fled`; the player's own:
## `fled`). The blows of one move count together, the ability asked after
## the last. Not on a holder already at half or less before (the
## reference: any blow leaving it there), as the main games. Nothing when
## a trainer's holder has no one to come or rampages, when the holder is
## out of reach (Fly) or already leaves, when it holds an Eject Button, for
## Dragon Tail's or Sky Drop's blow, or when the user's Sheer Force took its move's added
## effects off. Damage that is no move's counts too (`on_post_hurt`: the
## weather, a status, recoil, Spikes), as the reference's: in the middle of
## an action, once it is over; else (the end of the turn, coming in) at
## once, its trainer's choice made with the fainted's replacements.
extends WgAbilityEffect

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")

## The holder's HP before the action's first blow on it; -1: no blow.
var _before := -1
## The turn `_before` was taken: one of a turn before (its holder knocked
## out since, never asked) is not asked; coming in asks it, forgetting it.
var _turn := 0
## True once it made its holder leave a trainer battle.
var _used := false


func on_post_damage(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or move.effect in [&"dragon_tail", &"sky_drop"]:
		return
	if holder.effect(&"out_of_reach") != null:
		return
	if (
		launcher.ability == &"sheer_force"
		and battle.procedures.procedure_for(move).has_added_effect(launcher, move)
	):
		return
	_mark(battle, lost)


## Only its holder's own damage is told it (`each_effects([battler])`).
func on_post_hurt(battle: WgBattle, _target: WgBattler, lost: int) -> void:
	if holder.effect(&"out_of_reach") != null:
		return
	_mark(battle, lost)
	if battle._acting == null:
		on_post_action_event(battle)


func _mark(battle: WgBattle, lost: int) -> void:
	if _before < 0:
		_before = holder.hp + lost
		_turn = battle.turn


func leaves_after_action(battle: WgBattle) -> bool:
	if _turn != battle.turn or _before * 2 <= holder.max_hp or holder.hp * 2 > holder.max_hp:
		return false
	if _used or battle.is_over():
		return false
	if holder.active_item(battle) == &"eject_button":
		return false
	if battle.switch_requests.any(func(asked: Dictionary) -> bool: return asked["who"] == holder):
		return false
	return battle.setup.kind != &"trainer" or _BattleTrainer.replaceable(battle, holder)


func on_post_action_event(battle: WgBattle) -> void:
	var leaves := leaves_after_action(battle)
	_before = -1
	if not leaves:
		return
	show_banner(battle)
	if battle.setup.kind == &"trainer":
		_used = true
		battle.switch_requests.append({"who": holder})
		return
	battle.say("wg.battle.fled", {"pokemon": holder.name()}, holder)
	_BattleEnd.finish(battle, &"foe_fled" if holder.side == 1 else &"fled")
