## `helping_hand` (feature 33, step 8): Helping Hand readies its user to
## help its ally, "{pokemon} is ready to help {other}!": the ally's moves
## have 1.5 times their power until the end of the turn. "But it failed!"
## in a single battle, or when the ally used it itself this turn; an ally
## already helped is not helped twice ("It doesn't affect {pokemon}..."),
## as the reference's. With no ally, it has no target.
extends WgMoveProcedure

const _HelpingHand := preload("res://addons/wildgrass/battle/effects/helping_hand.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not battle.setup.double or targets.all(_helping):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return target.effect(_HelpingHand.MARK) != null or super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		user.add_effect(_HelpingHand.new(&"helping_hand"))
		target.add_effect(_HelpingHand.new(_HelpingHand.MARK))
		battle.say("wg.battle.helping_hand", {"pokemon": user.name(), "other": target.name()}, user)
	return true


## True if `battler` used Helping Hand itself this turn.
static func _helping(battler: WgBattler) -> bool:
	return battler.effect(&"helping_hand") != null
