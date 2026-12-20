## Tough Claws, Stakeout, Heatproof and Multiscale (feature 33, step 6e),
## as the reference's, a move's power multiplied, with no banner:
## - Tough Claws: the holder's contact moves × 1.3;
## - Stakeout: its moves × 2 on a target that came onto the field this
##   turn (the reference: only by a switch chosen);
## - Heatproof: Fire moves on the holder × 0.5, its burn halved
##   (`burn.gd`);
## - Multiscale: moves on the holder at full HP × 0.5;
## - Technician (step 6e''a): its moves of 60 power or less × 1.5, their
##   own power on that target (the reference: their data's);
## - Reckless (design 41, batch 35): its recoil moves × 1.2, Struggle too;
## - Shadow Shield (batch 35): as Multiscale;
## - Fluffy (batch 35): contact moves on the holder × 0.5, else its Fire
##   moves × 2 (a Fire contact move: × 0.5; from a mold breaker, × 2).
## Heatproof, Multiscale, Shadow Shield and Fluffy's contact unless the
## move's user breaks the mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The procedures of the moves Reckless strengthens.
const RECOIL: Array[StringName] = [&"recoil", &"struggle"]


func base_power_multiplier(user: WgBattler, target: WgBattler, move: WgMove, power: int) -> float:
	if name == &"fluffy":
		return _fluffy(user, target, move)
	var factor := 1.0
	match name:
		&"tough_claws":
			if user == holder and move.has_flag(&"contact"):
				factor = 1.3
		&"stakeout":
			if user == holder and _came_out_now(target):
				factor = 2.0
		&"heatproof":
			if target == holder and move.type == &"fire" and not _broken(user):
				factor = 0.5
		&"multiscale", &"shadow_shield":
			if target == holder and holder.hp >= holder.max_hp and not _broken(user):
				factor = 0.5
		&"technician":
			if user == holder and power <= 60:
				factor = 1.5
		&"reckless":
			if user == holder and move.effect in RECOIL:
				factor = 1.2
	return factor


func _fluffy(user: WgBattler, target: WgBattler, move: WgMove) -> float:
	if target != holder:
		return 1.0
	if move.has_flag(&"contact") and not _broken(user):
		return 0.5
	return 2.0 if move.type == &"fire" else 1.0


func _came_out_now(target: WgBattler) -> bool:
	var battle := current_battle
	return battle != null and target != holder and target.came_out == battle.turn


func _broken(user: WgBattler) -> bool:
	return _BattleAbilities.breaks_the_mold(current_battle, user)
