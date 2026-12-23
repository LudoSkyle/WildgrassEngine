## Forecast and Flower Gift (design 41, batch 40), as the reference's: the
## holder takes the form the weather felt gives (`weather_felt()`) as it
## comes onto the field and as that weather changes (Air Lock too), its
## banner then the form, unsaid; about to lose its ability, it takes form 0
## back, without its banner. A form its species doesn't have is form 0.
## - Forecast: the sun, form 2 (Fire); rain, form 3 (Water); hail or snow,
##   form 6 (Ice); else form 0.
## - Flower Gift: the sun, form 1 (Sunshine), else form 0. In the sun, its
##   holder's and its allies' Attack and Sp. Def ×1.5 (`reaches_allies()`),
##   the Sp. Def not against a mold breaker's move.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")

## Each one's forms by the weather felt; any other weather, form 0.
const FORMS: Dictionary[StringName, Dictionary] = {
	&"forecast": {&"sunny": 2, &"rain": 3, &"hail": 6, &"snow": 6},
	&"flower_gift": {&"sunny": 1},
}
## Flower Gift's factor in the sun.
const FACTOR := 1.5


func reaches_allies() -> bool:
	return name == &"flower_gift"


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with == holder:
		_take(battle, _wanted(battle), true)


## Rotated in (feature 46): the form the weather felt gives, its banner
## first, as when the weather changes; a state, not an effect of coming
## in, so a rotation brings it.
func rotated_in(battle: WgBattle) -> void:
	_take(battle, _wanted(battle), true)


func on_weather_change(battle: WgBattle, _felt: StringName, _last: StringName) -> void:
	_take(battle, _wanted(battle), true)


## Its Utility Umbrella got or lost: the form follows at once.
func on_post_item_change(
	battle: WgBattle, target: WgBattler, _item: StringName, _launcher: WgBattler, _move: WgMove
) -> void:
	if target == holder:
		_take(battle, _wanted(battle), true)


func on_pre_ability_change(battle: WgBattle, _ability: StringName, target: WgBattler) -> void:
	if target == holder:
		_take(battle, 0, false)


func stat_modifier(stat: StringName) -> float:
	if name != &"flower_gift" or _BattleField.weather_felt(current_battle, holder) != &"sunny":
		return 1.0
	if stat == &"attack":
		return FACTOR
	if stat != &"special_defense":
		return 1.0
	var acting := current_battle._acting
	if acting != null and _BattleAbilities.breaks_the_mold(current_battle, acting, holder):
		return 1.0
	return FACTOR


func _wanted(battle: WgBattle) -> int:
	var forms: Dictionary = FORMS.get(name, {})
	return forms.get(_BattleField.weather_felt(battle, holder), 0)


## Takes `form` (form 0 if its species lacks it), its banner first if
## `shown`; nothing if it is in it.
func _take(battle: WgBattle, form: int, shown: bool) -> void:
	var like := holder.shown_like() if holder.is_transformed() else holder.pokemon
	if not like.species_data().forms.any(
		func(found: WgSpeciesForm) -> bool: return found.form == form
	):
		form = 0
	if form == holder.look_form():
		return
	_BattleForms.change(battle, holder, form, "", self if shown else null)
