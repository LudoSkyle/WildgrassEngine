## Regenerator (feature 33, step 6c), as the reference's: leaving the
## field, not fainted, it gets back 1/3 of its max HP, with no banner nor
## words, Heal Block or not.
extends WgAbilityEffect

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who != holder or who == with or not who.is_alive():
		return
	if not _BattleHealth.can_heal(battle, who, false):
		return
	@warning_ignore("integer_division")
	who.hp = mini(who.hp + who.max_hp / 3, who.max_hp)
