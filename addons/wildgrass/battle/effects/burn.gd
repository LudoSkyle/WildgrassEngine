## Burn (feature 33): max HP / 8 at each end of turn (`burn_fraction`); its
## holder's physical damage halved (`burn_damage`), but with Guts or Facade.
extends "res://addons/wildgrass/battle/effects/status_base.gd"

var _fraction := 8
var _factor := 0.5


func _init(battle: WgBattle, battler: WgBattler) -> void:
	super(battle, battler)
	name = &"burn"
	already = "wg.battle.already.burn"
	same = [&"burn"]
	_fraction = battle.config.burn_fraction
	_factor = battle.config.burn_damage


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive():
		return
	battle.say("wg.battle.hurt_by_burn", {"pokemon": holder.name()}, holder)
	battle.hurt(holder, _part(_fraction))


func mod1_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _critical: bool) -> float:
	if (
		user != holder
		or move.category != WgMove.Category.PHYSICAL
		or user.ability == &"guts"
		or move.id == &"facade"
	):
		return 1.0
	return _factor
