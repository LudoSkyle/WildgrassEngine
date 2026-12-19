## Battle Bond (feature 33, step 6e'''b): the holder's move knocked a foe
## out, the holder standing and the battle going on, in form 0 and its
## species having a form 1: its banner, then form 1, the screen told (a
## `form` event), no words. Knocked out in form 1 (by a blow, or seen as
## it is replaced), it is back in form 0, silently, and never changes
## again this battle. Leaving the field standing, it keeps its form. Its
## Pokémon keeps its own (`WgBattler.change_form()`).
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

## True once knocked out: no more change this battle.
var spent := false


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, _move: WgMove
) -> void:
	if target == holder:
		_spend()
	elif launcher == holder and _bonds(battle):
		show_banner(battle)
		holder.change_form(1)
		battle.events.append(WgBattleEvent.of(&"form", holder))


func on_switch_event(_battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == holder and with != holder and not holder.is_alive():
		_spend()


func _bonds(battle: WgBattle) -> bool:
	if spent or holder.look_form() != 0 or not holder.is_alive():
		return false
	var species := holder.looks_like().species_data()
	return species != null and species.find_form(1) != null and _BattleField.can_go_on(battle)


func _spend() -> void:
	spent = true
	if holder.look_form() == 1:
		holder.change_form(0)
