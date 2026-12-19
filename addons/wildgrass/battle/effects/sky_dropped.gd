## Carried up by Sky Drop (design 39), as the reference's: its holder is out
## of reach (`out_of_reach.gd`: the moves reaching a Pokémon flying), its
## moves fail, "But it failed!" after "used", and it can neither run nor
## switch out, "{pokemon} can't escape!", while its carrier carries it
## (`effects/sky_drop.gd`). Its carrier fainting drops it, "{pokemon} kept
## going and crashed!".
extends "res://addons/wildgrass/battle/effects/out_of_reach.gd"

## The Pokémon that carries it.
var carrier: WgBattler:
	get:
		return _carrier.get_ref() as WgBattler if _carrier != null else null

var _carrier: WeakRef


func _init(by: WgBattler, reaching: Array, through: Array) -> void:
	super(reaching, through)
	_carrier = weakref(by)


func is_dead() -> bool:
	if super():
		return true
	return carrier == null or carrier.effect(&"sky_drop") == null


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	battle.say("wg.battle.used", {"pokemon": user.name(), "move": move.name}, user)
	battle.say("wg.battle.failed")
	return PREVENT


func escape_refusal(battle: WgBattle, battler: WgBattler, _running: bool) -> bool:
	if battler != holder:
		return false
	battle.say("wg.battle.cant_escape", {"pokemon": battler.name()}, battler)
	return true


func on_battler_fainted(battle: WgBattle, fainted: WgBattler) -> void:
	if fainted != carrier:
		return
	kill()
	battle.show_reach()
	battle.say("wg.battle.crashed", {"pokemon": holder.name()}, holder)
