## Truant (design 41, batch 38), as the reference's: the holder loafs
## around every other move it tries ("{pokemon} is loafing around!"), the
## count kept from one attempt to the next, not from turn to turn; it
## starts afresh when the holder switches out.
extends WgAbilityEffect

## True once the holder tried a move: the next one is lost.
var loafing := false


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	if user != holder:
		return &""
	if loafing:
		loafing = false
		battle.say("wg.battle.loafing", {"pokemon": user.name()}, user)
		return WgBattleEffect.PREVENT
	loafing = true
	return &""


func on_switch_event(_battle: WgBattle, who: WgBattler, _with: WgBattler) -> void:
	if who == holder:
		loafing = false
