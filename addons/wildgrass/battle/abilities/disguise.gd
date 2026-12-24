## Disguise (design 41, batch 41), as the reference's: a move's blow (not
## through a doll, nor from a mold breaker) on its holder in form 0, its
## species having a form 1, is kept off (`blow_prevention()`): its banner, an
## eighth of its HP lost (at least 1, with no move; the `rules` config's
## `disguise_hurts`), "Its disguise served it as a decoy!" (60:364), then form
## 1, the screen told, and "{pokemon}'s disguise was busted!" (59:1910); its
## types become form 1's. It stays busted until it faints, then it is back in
## form 0, silently. Its Pokémon keeps its own form
## (`WgBattler.change_form()`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")


func blow_prevention(
	battle: WgBattle, _target: WgBattler, _amount: int, user: WgBattler, move: WgMove
) -> bool:
	if holder.look_form() != 0 or move == null:
		return false
	var species := holder.looks_like().species_data()
	if species == null or species.find_form(1) == null:
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	if battle.rules.disguise_hurts:
		battle.hurt(holder, clampi(holder.max_hp / 8, 1, holder.hp))
	battle.say("wg.battle.disguise")
	if holder.is_alive():
		_BattleForms.change(battle, holder, 1, "wg.battle.disguise.busted")
	return true


func on_post_damage_death(
	_battle: WgBattle, target: WgBattler, _lost: int, _launcher: WgBattler, _move: WgMove
) -> void:
	if target == holder and holder.look_form() != 0:
		holder.change_form(0)
