## Poison Point (feature 33, step 6d'), as the reference's: a contact move
## of another, the holder still standing, poisons its user 3 times in 10,
## its banner then the poison's words. Drawn only when the user, standing,
## could be poisoned.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if (
		not _BattleField.makes_contact(launcher, move)
		or not _BattleStatuses.can_have(launcher, &"poison")
	):
		return
	if battle.random.randi_range(0, 99) >= 30:
		return
	show_banner(battle)
	_BattleStatuses.give_status(battle, launcher, &"poison", holder)
