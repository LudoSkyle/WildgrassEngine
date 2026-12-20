## Mummy (design 41, batch 40), as the reference's: another's contact move
## hitting its holder, fainted or not, gives that one Mummy, standing, the
## battle going on and its own ability changeable (`can_change()`), not
## Mummy already: the holder's banner, then the user's banners and "{pokemon}'s
## Ability became Mummy!" (19:463), as `give_ability()`.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or move == null:
		return
	if not _BattleField.makes_contact(launcher, move) or not launcher.is_alive():
		return
	if launcher.ability == name or not _BattleAbilities.can_change(launcher, null):
		return
	if not battle.goes_on():
		return
	show_banner(battle)
	_BattleAbilities.give_ability(
		battle, launcher, name, "wg.battle.mummy", {"pokemon": launcher.name()}
	)


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)
