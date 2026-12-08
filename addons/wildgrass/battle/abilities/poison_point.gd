## Poison Point (feature 33, step 6d'), Static and Flame Body (step 6e'),
## as the reference's: a contact move of another, the holder still
## standing, gives its user a status 3 times in 10 (Poison Point: poison;
## Static: paralysis; Flame Body: a burn), its banner then the status'
## words. Drawn only when the user, standing, could have it.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The status each gives.
const STATUSES: Dictionary[StringName, StringName] = {
	&"poison_point": &"poison",
	&"static": &"paralysis",
	&"flame_body": &"burn",
}


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	var status: StringName = STATUSES.get(name, &"poison")
	if (
		not _BattleField.makes_contact(launcher, move)
		or not _BattleStatuses.can_have(launcher, status)
	):
		return
	if battle.random.randi_range(0, 99) >= 30:
		return
	show_banner(battle)
	_BattleStatuses.give_status(battle, launcher, status, holder)
