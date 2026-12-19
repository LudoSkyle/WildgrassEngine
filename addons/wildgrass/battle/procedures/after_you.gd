## `after_you` (design 41, batch 15), as the reference's: its target's move
## is played next: "{pokemon} took the kind offer!" (19:1140). "But it
## failed!" if the target already moved this turn. A target not using a
## move this turn (switching, an item) changes nothing, unsaid.
extends WgMoveProcedure

const _BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var target := targets[0]
	if target.attack_order >= 0 and user.attack_order > target.attack_order:
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	if reorder(battle, targets[0]):
		battle.say(said(), {"pokemon": targets[0].name()}, targets[0])
	return true


## True if `target`'s move changed its place among the turn's actions left.
func reorder(battle: WgBattle, target: WgBattler) -> bool:
	return _BattleOrder.play_next(battle, target)


## The key said once it did.
func said() -> String:
	return "wg.battle.after_you"
