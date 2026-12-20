## Burn (feature 33): max HP / 8 at each end of turn (`burn_fraction`),
## halved with Heatproof; its holder's physical damage halved
## (`burn_damage`), but with Guts or Facade.
extends "res://addons/wildgrass/battle/effects/status_base.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")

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
	if not holder.is_alive() or not _BattleAbilities.hurt_indirectly(holder):
		return
	battle.say("wg.battle.hurt_by_burn", {"pokemon": holder.name()}, holder)
	_BattleAnimate.play(battle, holder, &"statuses", &"burn")
	var lost := _part(_fraction)
	# Heatproof: halved, at least 1 (step 6e).
	if holder.ability == &"heatproof":
		@warning_ignore("integer_division")
		lost = maxi(lost / 2, 1)
	battle.hurt(holder, lost)


func mod1_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _critical: bool) -> float:
	if (
		user != holder
		or move.category != WgMove.Category.PHYSICAL
		or user.ability == &"guts"
		or move.id == &"facade"
	):
		return 1.0
	return _factor
