## `fusion_flare` (design 41, batch 5), as the reference's, Fusion Bolt's
## too (`fusion_bolt.gd`): twice the power when the Pokémon acting just
## before its user this turn, on either side, chose the other Fusion move
## (`partner()`) and its last success was that move, on any turn.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(battle: WgBattle, user: WgBattler, _target: WgBattler) -> bool:
	for side in 2:
		for other: WgBattler in battle.sides[side]:
			# On the field this turn, fainted since too; its user can't act
			# right before itself.
			if other.last_battle_turn != battle.turn:
				continue
			var last: WgMove = other.last_used(true).get("move")
			if (
				other.planned_move != null
				and other.planned_move.id == partner()
				and other.attack_order + 1 == user.attack_order
				and last != null
				and last.id == partner()
			):
				return true
	return false


## The other Fusion move.
func partner() -> StringName:
	return &"fusion_bolt"
