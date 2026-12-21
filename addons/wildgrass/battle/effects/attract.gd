## Attract's love (design 39, batch 2), as the reference's: its holder,
## trying a move aimed at the one it loves, "{pokemon} is in love with
## {loved}!" (19:333), then half the time "{pokemon} is immobilized by
## love!" (19:336) and the move is not used. Over, unsaid, as the one it
## loves leaves the field or faints, as the main games (the reference's
## stays); taken by a cure, "{pokemon} got over its infatuation." (19:339).
## Gone when its holder leaves.
extends WgBattleEffect

const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

## In 100, the chance its holder can't move.
const IMMOBILIZED := 50.0

## The one it loves; null once gone.
var loved: WgBattler:
	get:
		return _loved.get_ref() as WgBattler

var _loved: WeakRef
## True once the one it loves left the field or fainted, unsaid.
var _left := false


func _init(by: WgBattler) -> void:
	name = &"attract"
	_loved = weakref(by)


## Over for good once the one it loves left the field: back at the front
## from a rotation's back (feature 46) or from its ball, it is not loved
## again.
func is_dead() -> bool:
	var by := loved
	_left = _left or by == null or not by.on_field() or not by.is_alive()
	return super() or _left


func on_move_prevention_user(
	battle: WgBattle, _user: WgBattler, targets: Array[WgBattler], _move: WgMove
) -> StringName:
	var by := loved
	if by not in targets:
		return &""
	battle.say("wg.battle.attract.in_love", {"pokemon": holder.name(), "loved": by.name()}, holder)
	if not _BattleFormulas.chance(battle, IMMOBILIZED):
		return &""
	battle.say("wg.battle.attract.immobilized", {"pokemon": holder.name()}, holder)
	return PREVENT


func on_delete(battle: WgBattle) -> void:
	if _killed:
		battle.say("wg.battle.attract.over", {"pokemon": holder.name()}, holder)
