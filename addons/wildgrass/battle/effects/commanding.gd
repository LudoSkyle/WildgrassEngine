## Commanding its ally from its mouth (Commander), as the reference's: its
## holder is out of any move's reach (`out_of_reach.gd`) and does nothing, so
## that it can't leave the field, until its ally faints.
## A sandstorm, poison… still hurt it.
extends "res://addons/wildgrass/battle/effects/out_of_reach.gd"

var _ally: WeakRef


func _init(ally: WgBattler) -> void:
	super([], [])
	counter = -1
	sheltered = false
	_ally = weakref(ally)


## Only its ally's faint frees it (`on_battler_fainted()`), not its own
## charge given up (Dig) nor Gravity.
func kill() -> void:
	if not (_ally.get_ref() as WgBattler).is_alive():
		super()


func forced_choice(_battle: WgBattle) -> WgBattleChoice:
	return WgBattleChoice.nothing()


## Its move chosen before its ally came in.
func on_move_prevention_user(
	_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	return PREVENT


func on_battler_fainted(battle: WgBattle, _fainted: WgBattler) -> void:
	kill()
	battle.show_reach()
