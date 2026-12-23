## Ice Face, as the reference's: another's physical blow on its holder in
## form 0, its species having a form 1, is kept off (`blow_prevention()`),
## unless from a mold breaker: its banner, then form 1, unsaid. Form 0 comes
## back, its banner first, as hail or snow starts, or as the holder comes in
## in either; broken in it, it stays so. It stays broken out of the field;
## silently whole once fainted.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")


func blow_prevention(
	battle: WgBattle, _target: WgBattler, _amount: int, user: WgBattler, move: WgMove
) -> bool:
	if holder.look_form() != 0 or move == null:
		return false
	var species := holder.looks_like().species_data()
	if species == null or species.find_form(1) == null:
		return false
	if (
		move.category != WgMove.Category.PHYSICAL
		or _BattleAbilities.breaks_the_mold(battle, user, holder)
	):
		return false
	_BattleForms.change(battle, holder, 1, "", self)
	return true


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with == holder and _BattleField.feels(battle, &"hail"):
		_freeze(battle)


func on_weather_change(battle: WgBattle, felt: StringName, _last: StringName) -> void:
	if felt in [&"hail", &"snow"]:
		_freeze(battle)


func on_post_damage_death(
	_battle: WgBattle, target: WgBattler, _lost: int, _launcher: WgBattler, _move: WgMove
) -> void:
	if target == holder and holder.look_form() == 1:
		holder.change_form(0)


## Its face whole again.
func _freeze(battle: WgBattle) -> void:
	if holder.look_form() == 1:
		_BattleForms.change(battle, holder, 0, "", self)
