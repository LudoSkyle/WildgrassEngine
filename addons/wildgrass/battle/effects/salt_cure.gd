## Salt Cure's (spec MOV-441), as the reference's: at each end of turn its
## holder loses 1/8 of its max HP, 1/4 of the Water or Steel type (at least
## 1), "{pokemon} is hurt by Salt Cure!"; nothing with Magic Guard. Gone
## when its holder leaves, not passed by Baton Pass.
extends WgBattleEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
## The part of its holder's max HP lost each turn; of `WORSE_FOR`'s types.
const PART := 8
const WORSE_PART := 4
const WORSE_FOR: Array[StringName] = [&"water", &"steel"]

var move: WgMove


func _init(used: WgMove) -> void:
	name = &"salt_cure"
	move = used


func on_end_turn_event(battle: WgBattle) -> void:
	if not _BattleAbilities.hurt_indirectly(holder):
		return
	var part := WORSE_PART if WORSE_FOR.any(holder.has_type) else PART
	battle.say("wg.battle.hurt_by", {"pokemon": holder.name(), "move": move.name}, holder)
	@warning_ignore("integer_division")
	battle.hurt(holder, maxi(holder.max_hp / part, 1))
