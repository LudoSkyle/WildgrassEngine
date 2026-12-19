## Grudge's (design 41, batch 18), as the reference's: another's move
## knocking its holder out loses all its PP, after the blow: "{pokemon}'s
## {move} lost all of its PP due to the grudge!" (19:635), said even for a
## move called by another, which has no slot. Gone as its holder tries a
## move.
extends WgBattleEffect

const _AfterFaint := preload("res://addons/wildgrass/battle/effects/after_faint.gd")


func _init() -> void:
	name = &"grudge"


## Asked of its holder's effects only: its holder tries a move.
func on_move_prevention_user(
	_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	kill()
	return &""


func on_battler_fainted(battle: WgBattle, fainted: WgBattler) -> void:
	if fainted != holder:
		return
	var dealer := _AfterFaint.dealer_of(battle, fainted)
	if dealer != null:
		dealer.add_effect(Drain.new(fainted))


## The PP lost by the move that knocked the holder out, after the blow.
class Drain:
	extends "res://addons/wildgrass/battle/effects/after_faint.gd"

	func act(battle: WgBattle, _fainted: WgBattler, launcher: WgBattler, move: WgMove) -> void:
		for slot in launcher.moves:
			if slot.move == move.id:
				slot.pp = 0
				break
		battle.say(
			"wg.battle.grudge.taken", {"pokemon": launcher.name(), "move": move.name}, launcher
		)
