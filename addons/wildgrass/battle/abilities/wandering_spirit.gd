## Wandering Spirit, as the reference's: another's contact move hitting its
## holder, fainted or not, swaps their abilities (`swap_abilities()`, Skill
## Swap's words), the move's user standing and the battle going on; not one
## who has it already, nor when either's can't be changed or taken
## (`can_change()`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if not _BattleField.makes_contact(launcher, move) or not launcher.is_alive():
		return
	if launcher.ability == name or not battle.goes_on():
		return
	if not _BattleAbilities.can_change(launcher, holder):
		return
	if not _BattleAbilities.can_change(holder, launcher):
		return
	_BattleAbilities.swap_abilities(battle, holder, launcher)


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)
