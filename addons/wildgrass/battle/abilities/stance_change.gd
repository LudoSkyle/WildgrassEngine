## Stance Change (design 41, batch 41), as the reference's: as its holder
## tries a move of its own choosing, a move of some power (its power as
## played on its first target) turns it to form 0 (Blade), King's Shield
## to form 1 (Shield); a change shows its banner, the new form, then
## "Changed to Blade Forme!" or "Changed to Shield Forme!" (18:252,
## 18:253). It keeps its form as it leaves the field. Its Pokémon keeps its
## own (`WgBattler.change_form()`).
extends WgAbilityEffect

const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")

## The form a damaging move turns it to, and King's Shield's.
const BLADE := 0
const SHIELD := 1


func on_move_prevention_user(
	battle: WgBattle, _user: WgBattler, targets: Array[WgBattler], move: WgMove
) -> StringName:
	if _power(battle, targets, move) > 0:
		_turn(battle, BLADE, "wg.battle.stance_change.blade")
	if move.id == &"king_s_shield":
		_turn(battle, SHIELD, "wg.battle.stance_change.shield")
	return &""


## The power of `move` as played on the first of `targets` (none: its own).
func _power(battle: WgBattle, targets: Array[WgBattler], move: WgMove) -> int:
	if targets.is_empty():
		return move.power
	return battle.procedures.procedure_for(move).power_of(battle, holder, targets[0], move)


func _turn(battle: WgBattle, form: int, said: String) -> void:
	if holder.look_form() == form:
		return
	var species := holder.looks_like().species_data()
	if species == null or species.find_form(form) == null:
		return
	show_banner(battle)
	holder.change_form(form)
	battle.events.append(WgBattleEvent.of(&"form", holder))
	battle.say(said)
