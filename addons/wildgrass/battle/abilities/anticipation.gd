## Anticipation (feature 33, step 6c), as the reference's: on entering,
## for each foe with a move super effective on the holder, status moves
## too, or a one-hit KO move, its banner and "{pokemon} shuddered!"
## (19:436).
extends WgAbilityEffect

const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	for foe in battle.foes_of(holder):
		if _threatens(battle, foe):
			show_banner(battle)
			battle.say("wg.battle.shuddered", {"pokemon": holder.name()}, holder)


func _threatens(battle: WgBattle, foe: WgBattler) -> bool:
	for slot in foe.moves:
		var move := battle.moves.find(slot.move) if battle.moves != null else null
		if move == null:
			continue
		if move.effect == &"ohko" or _BattleFormulas.type_factor(battle, move.type, holder) >= 2.0:
			return true
	return false
