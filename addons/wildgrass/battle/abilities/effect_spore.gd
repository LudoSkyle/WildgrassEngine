## Effect Spore (feature 33, step 6d'), as the reference's: a contact move
## of another, the holder still standing, gives its user a status 3 times
## in 10 (a draw of 0 to 9: 0 poison, 1 sleep, 2 paralysis), its banner
## then the status' words. Not to a user fainted, of the Grass type, with
## Overcoat or Safety Goggles; nothing drawn then. Nor when the status
## drawn can't be had (one already, a type it never reaches): nothing said.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const STATUSES: Array[StringName] = [&"poison", &"sleep", &"paralysis"]


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if not launcher.is_alive() or not _BattleField.makes_contact(launcher, move):
		return
	if (
		(launcher.has_type(&"grass") and battle.rules.grass_powder_immunity)
		or launcher.ability == &"overcoat"
		or launcher.active_item(battle) == &"safety_goggles"
	):
		return
	var drawn := battle.random.randi_range(0, 9)
	if drawn >= STATUSES.size():
		return
	var status := STATUSES[drawn]
	if not _BattleStatuses.can_have(battle, launcher, status):
		return
	show_banner(battle)
	_BattleStatuses.give_status(battle, launcher, status, holder)
