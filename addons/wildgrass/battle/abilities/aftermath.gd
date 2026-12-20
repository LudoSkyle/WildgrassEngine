## Aftermath (design 41, batch 39), as the reference's: its holder fainted
## by another's contact move, that one standing loses a quarter of its HP
## (at least 1), unsaid, after the holder's banner; not while a Pokémon on
## the field has Damp, nor on a user with Magic Guard.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or move == null:
		return
	if not _BattleField.makes_contact(launcher, move) or not launcher.is_alive():
		return
	if not _BattleAbilities.hurt_indirectly(launcher):
		return
	if battle.fighting().any(func(battler: WgBattler) -> bool: return battler.ability == &"damp"):
		return
	show_banner(battle)
	@warning_ignore("integer_division")
	battle.hurt(launcher, maxi(launcher.max_hp / 4, 1))
