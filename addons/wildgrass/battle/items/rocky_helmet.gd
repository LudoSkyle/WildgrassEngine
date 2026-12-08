## Rocky Helmet (feature 33, step 6f), as the reference's: each blow of a
## contact move on the holder (standing or knocked out), its user
## standing and not the holder: the item's banner, the user loses 1/6 of
## its max HP, at least 1 (`helmet_damage()` of `battle_items.gd`), then
## "{pokemon} was hurt by the Rocky Helmet!" (19:424-426, the reference
## says nothing) before it may faint. Not a user with Magic Guard (the
## reference hurts it). A Magician user that took the helmet on that
## blow is still hurt, the helmet's effect asked after the abilities.
extends WgItemEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if not launcher.is_alive() or not _BattleField.makes_contact(launcher, move):
		return
	if not _BattleAbilities.hurt_indirectly(launcher):
		return
	show_banner(battle)
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(
			launcher.key("wg.battle.rocky_helmet"), {"pokemon": launcher.name()}, launcher
		)
	]
	battle.hurt(launcher, _Items.helmet_damage(launcher), &"", said)


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)
