## Crafty Shield (design 41, batch 26): its holder guarded till the end of
## the turn, as Protect: a status move of another, but Curse, is kept off,
## "Crafty Shield protected {pokemon}!" (19:803), as the reference's.
## Feint lifts it (`feint.gd`).
## Why: Better than the reference: it lasts the turn, as the main games
## and Poképédia say; the reference's lasts till its holder leaves, yet its
## own Feint lifts it with Protect, as a guard for the turn.
extends WgBattleEffect


func _init() -> void:
	name = &"crafty_shield"
	counter = 1


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if (
		target != holder
		or user == target
		or move.category != WgMove.Category.STATUS
		or move.id == &"curse"
	):
		return false
	battle.say("wg.battle.crafty_shield.protected", {"pokemon": target.name()}, target)
	return true
