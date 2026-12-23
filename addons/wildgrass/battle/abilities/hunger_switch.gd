## Hunger Switch, as the reference's: at the end of each turn, its holder
## goes from its form 0 to its form 1, or back, unsaid; not one transformed.
## It comes in in form 0 again (`BACK_ON_LEAVING` of `battle_forms.gd`).
extends WgAbilityEffect

const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or holder.is_transformed():
		return
	if holder.pokemon.species_data().find_form(1) != null:
		_BattleForms.change(battle, holder, 1 if holder.form == 0 else 0)
