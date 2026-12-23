## Aroma Veil (design 39, batch 2): a move giving a mental effect
## (`battle_mental.gd`) doesn't affect the holder nor its allies (it
## reaches allies: `reaches_allies()`), its banner then "It
## doesn't affect {pokemon}...", unless the move's user breaks the mold;
## Cursed Body disables nothing on them (`cursed_body.gd`). The allies,
## Disable, Heal Block and Cursed Body as the main games; the reference's
## keeps off its holder only, and only Studio's mental moves.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleMental := preload("res://addons/wildgrass/battle/battle_mental.gd")


func on_move_ability_immunity(
	battle: WgBattle, user: WgBattler, _target: WgBattler, move: WgMove
) -> bool:
	if not _BattleMental.gives_one(move):
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	return true


func reaches_allies() -> bool:
	return true
