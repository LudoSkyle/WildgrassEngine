## `disable` (design 39, batch 1): Disable. Its target's last move tried,
## worked or not, even before a switch, is refused for 4 turns (the effect
## Cursed Body gives), "{pokemon}'s {move} was disabled!". "But it
## failed!" on a target that tried no move, or is already disabled, as the
## reference's; and on one whose last move it doesn't know (Struggle),
## which the reference "disables" with nothing ever refused.
extends WgMoveProcedure

const _Disable := preload("res://addons/wildgrass/battle/effects/disable.gd")


func reach(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> StringName:
	var reason := super(battle, user, target, move)
	if reason != &"":
		return reason
	if disabled_move(target) == null:
		battle.say("wg.battle.failed")
		return &"blocked"
	return &""


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var disabled := disabled_move(target)
		target.add_effect(_Disable.new(disabled))
		battle.say("wg.battle.disabled", {"pokemon": target.name(), "move": disabled.name}, target)
	return true


## The move Disable would refuse `target`: its last move tried, if it knows
## it; null if none, or if it is already disabled.
static func disabled_move(target: WgBattler) -> WgMove:
	if target.effect(&"disable") != null:
		return null
	var last := target.last_used().get("move") as WgMove
	if last == null:
		return null
	for slot in target.moves:
		if slot.move == last.id:
			return last
	return null
