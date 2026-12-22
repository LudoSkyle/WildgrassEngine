## Flash Fire (feature 33, step 6e''a), as the reference's: a Fire move of
## another, status moves too, doesn't reach the holder, unless its user
## breaks the mold: its banner, the holder thawed if frozen, then "The
## power of {pokemon}'s Fire-type moves rose!" (19:427), or "But it failed
## to affect {pokemon}!" (19:24) once already. From then, the holder's Fire
## moves × 1.5 (mod1), until it leaves the field. Before the accuracy, as
## every immunity (the reference: after it); burns from no Fire move are
## not kept off (the reference keeps them off).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## True once a Fire move fed it, until it leaves the field.
var boosted := false


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or user == holder or move.type != &"fire":
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	if holder.status == &"freeze":
		battle.cure(holder, true)
	var values := {"pokemon": holder.name()}
	battle.say("wg.battle.failed_to_affect" if boosted else "wg.battle.flash_fire", values, holder)
	boosted = true
	return true


func mod1_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _critical: bool) -> float:
	return 1.5 if boosted and user == holder and move.type == &"fire" else 1.0


func on_switch_event(_battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == holder and with != holder:
		boosted = false
