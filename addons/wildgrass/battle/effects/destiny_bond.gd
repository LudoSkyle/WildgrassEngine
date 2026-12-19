## Destiny Bond's bond (design 41, batch 16), as the reference's: a foe's
## move knocking its holder out, "{pokemon} took its attacker down with
## it!" (19:629) and that foe faints too, after the blow. Gone as its
## holder tries a move.
extends WgBattleEffect

const _AfterFaint := preload("res://addons/wildgrass/battle/effects/after_faint.gd")


func _init() -> void:
	name = &"destiny_bond"


func on_move_prevention_user(
	_battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	if user == holder:
		kill()
	return &""


func on_battler_fainted(battle: WgBattle, fainted: WgBattler) -> void:
	if fainted != holder:
		return
	var dealer := _AfterFaint.dealer_of(battle, fainted)
	if dealer == null or dealer in battle.allies_of(fainted):
		return
	dealer.add_effect(Bond.new(fainted))


## The faint of the foe that knocked the holder out, after the blow.
class Bond:
	extends "res://addons/wildgrass/battle/effects/after_faint.gd"

	func act(battle: WgBattle, fainted: WgBattler, launcher: WgBattler, _move: WgMove) -> void:
		battle.say("wg.battle.destiny_bond.taken", {"pokemon": fainted.name()}, fainted)
		battle.hurt(launcher, launcher.hp)
