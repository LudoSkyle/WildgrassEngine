## Tough Claws, Stakeout, Heatproof and Multiscale (feature 33, step 6e),
## as the reference's, a move's power multiplied, with no banner:
## - Tough Claws: the holder's contact moves × 1.3;
## - Stakeout: its moves × 2 on a target that came onto the field this
##   turn (the reference: only by a switch chosen);
## - Heatproof: Fire moves on the holder × 0.5, its burn halved
##   (`burn.gd`);
## - Multiscale: moves on the holder at full HP × 0.5;
## - Technician (step 6e''a): its moves of 60 power or less × 1.5, their
##   own power on that target (the reference: their data's).
## Heatproof and Multiscale unless the move's user breaks the mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func base_power_multiplier(user: WgBattler, target: WgBattler, move: WgMove, power: int) -> float:
	match name:
		&"tough_claws":
			if user == holder and move.has_flag(&"contact"):
				return 1.3
		&"stakeout":
			if user == holder and _came_out_now(target):
				return 2.0
		&"heatproof":
			if target == holder and move.type == &"fire" and not _broken(user):
				return 0.5
		&"multiscale":
			if target == holder and holder.hp >= holder.max_hp and not _broken(user):
				return 0.5
		&"technician":
			if user == holder and power <= 60:
				return 1.5
	return 1.0


func _came_out_now(target: WgBattler) -> bool:
	var battle := current_battle
	return battle != null and target != holder and target.came_out == battle.turn


func _broken(user: WgBattler) -> bool:
	return _BattleAbilities.breaks_the_mold(current_battle, user)
