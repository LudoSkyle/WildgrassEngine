## Gulp Missile, as the reference's: its holder in form 0, a blow of its Surf
## or Dive (`CATCHING`) dealt, catches a prey, unsaid: form 1 above half its
## HP, else form 2; not one transformed. Hit by another's move then, even
## knocked out, it spits it: its banner, the user loses a quarter of its max
## HP (at least 1; not with Magic Guard), then its Defense falls a stage
## (form 1) or it is paralyzed (form 2), and form 0 is back, as it leaves the
## field too (`BACK_ON_LEAVING` of `battle_forms.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The moves that catch a prey.
const CATCHING: Array[StringName] = [&"surf", &"dive"]
## The forms holding one: Gulping, Gorging.
const GULPING := 1
const GORGING := 2
## The part of the user's max HP it loses.
const PART := 4


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if launcher == null or move == null or holder.is_transformed():
		return
	if launcher == holder:
		_catch(battle, move)
	elif target == holder and holder.form in [GULPING, GORGING]:
		_spit(battle, launcher)


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)


func _catch(battle: WgBattle, move: WgMove) -> void:
	if holder.form != 0 or move.id not in CATCHING or not holder.is_alive():
		return
	var form := GULPING if holder.hp * 2 > holder.max_hp else GORGING
	if holder.pokemon.species_data().find_form(form) != null:
		_BattleForms.change(battle, holder, form)


func _spit(battle: WgBattle, launcher: WgBattler) -> void:
	var prey := holder.form
	show_banner(battle)
	if _BattleAbilities.hurt_indirectly(launcher):
		@warning_ignore("integer_division")
		battle.hurt(launcher, maxi(launcher.max_hp / PART, 1))
	if prey == GULPING:
		_BattleStatuses.change_stage(battle, launcher, &"defense", -1, holder)
	else:
		_BattleStatuses.give_status(battle, launcher, &"paralysis", holder)
	if holder.is_alive():
		_BattleForms.change(battle, holder, 0)
	else:
		holder.change_form(0)
