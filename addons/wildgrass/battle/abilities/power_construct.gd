## Power Construct (design 41, batch 40), as the reference's: at the end of
## a turn, its holder standing below half its HP and not in its Complete
## form (3), it takes that form: its banner, the form, then "{pokemon}
## transformed into its Complete Forme!" (59:1922), and the max HP it gains
## added to its HP. Fainting, it is back in the form it had, silently.
## Leaving the field, it stays Complete, as the reference's.
extends WgAbilityEffect

const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")

## The Complete form.
const COMPLETE := 3

## The form it had before; -1 while it never took the Complete one.
var _base := -1


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or holder.look_form() == COMPLETE or holder.hp * 2 >= holder.max_hp:
		return
	if not _has_complete():
		return
	_base = holder.look_form()
	var before := holder.max_hp
	_BattleForms.change(battle, holder, COMPLETE, "wg.battle.power_construct", self)
	holder.max_hp = _max_hp(COMPLETE)
	holder.hp += holder.max_hp - before


func on_post_damage_death(
	_battle: WgBattle, target: WgBattler, _lost: int, _launcher: WgBattler, _move: WgMove
) -> void:
	if target != holder or _base < 0:
		return
	holder.change_form(_base)
	holder.max_hp = _max_hp(_base)


## True if its species has the Complete form.
func _has_complete() -> bool:
	return holder.pokemon.species_data().forms.any(
		func(found: WgSpeciesForm) -> bool: return found.form == COMPLETE
	)


## Its Pokémon's max HP in `form`.
func _max_hp(form: int) -> int:
	var kept := holder.pokemon.form
	holder.pokemon.form = form
	var made := holder.pokemon.max_hp()
	holder.pokemon.form = kept
	return made
