## Commanding its ally from its mouth (Commander), as the reference's: its
## holder is out of any move's reach (`out_of_reach.gd`), does nothing and
## can't leave the field, "{pokemon} can't escape!", until its ally faints.
extends "res://addons/wildgrass/battle/effects/out_of_reach.gd"

var _ally: WeakRef


func _init(ally: WgBattler) -> void:
	super([], [])
	counter = -1
	_ally = weakref(ally)


func forced_choice(_battle: WgBattle) -> WgBattleChoice:
	return WgBattleChoice.nothing()


## Its move chosen before its ally came in.
func on_move_prevention_user(
	_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	return PREVENT


func escape_refusal(battle: WgBattle, battler: WgBattler, _running: bool) -> bool:
	if battler != holder:
		return false
	battle.say("wg.battle.cant_escape", {"pokemon": battler.name()}, battler)
	return true


func on_battler_fainted(battle: WgBattle, fainted: WgBattler) -> void:
	if fainted == _ally.get_ref():
		kill()
		battle.show_reach()
