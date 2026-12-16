## Rough Skin and Iron Barbs (design 39, batch 5), as the reference's:
## each blow of a contact move on the holder (standing or knocked out):
## the ability's banner, the user loses 1/8 of its max HP, at least 1,
## then "{pokemon} was hurt!" (19:430) before it may faint. Not a user
## with Magic Guard, as the main games (the reference hurts it), as Rocky
## Helmet.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

## The part of the user's max HP it loses.
const PART := 8


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or move == null:
		return
	if not _BattleField.makes_contact(launcher, move):
		return
	if not _BattleAbilities.hurt_indirectly(launcher):
		return
	show_banner(battle)
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(
			launcher.key("wg.battle.rough_skin"), {"pokemon": launcher.name()}, launcher
		)
	]
	@warning_ignore("integer_division")
	battle.hurt(launcher, maxi(launcher.max_hp / PART, 1), &"", said)


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)
