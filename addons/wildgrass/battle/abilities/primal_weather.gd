## Desolate Land, Primordial Sea and Delta Stream (design 41, batch 30), as
## the reference's: as its holder comes in (or Mega Evolves), its banner
## and its primal weather for good (`effects/weather.gd`), unless that
## weather is on already. As its holder leaves, faints or loses the
## ability, its weather goes on while another battler on the field has the
## same ability; else the fastest battler on the field with another primal
## ability brings its own (banner and words); else the weather ends, with
## its words.
extends WgAbilityEffect

const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

## The weather each ability brings.
const WEATHERS: Dictionary[StringName, StringName] = {
	&"desolate_land": &"hardsun",
	&"primordial_sea": &"hardrain",
	&"delta_stream": &"strong_winds",
}


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == holder and who != with:
		leave(battle)
	elif with == holder:
		_bring(battle, self)


func on_battler_fainted(battle: WgBattle, fainted: WgBattler) -> void:
	if fainted == holder:
		leave(battle)


func on_pre_ability_change(battle: WgBattle, _ability: StringName, target: WgBattler) -> void:
	if target == holder:
		leave(battle)


## `effect`'s banner, then its ability's weather, unless that weather is on
## or refused (`appliable()`): then nothing, unsaid.
static func _bring(battle: WgBattle, effect: WgAbilityEffect) -> void:
	var weather: StringName = WEATHERS.get(effect.name, &"")
	if weather.is_empty() or not _Weather.appliable(battle, weather):
		return
	effect.show_banner(battle)
	_Weather.start(battle, weather, effect.holder)


## Its weather passed on or ended as its holder goes (a rotation battle's
## rotation too, feature 46), if it is on and no other battler on the
## field keeps it.
func leave(battle: WgBattle) -> void:
	var weather: StringName = WEATHERS.get(name, &"")
	if battle.weather == null or battle.weather.name != weather:
		return
	var others := battle.fighting().filter(_is_other)
	if others.any(_keeps):
		return
	var next: WgAbilityEffect = null
	var fastest := -1
	for other: WgBattler in others:
		var own := _BattleField.ability_of(battle, other)
		if own == null or not WEATHERS.has(own.name):
			continue
		var speed := _BattleFormulas.stat_of(battle, other, &"speed")
		if speed > fastest:
			next = own
			fastest = speed
	if next != null:
		_bring(battle, next)
	else:
		_Weather.end(battle)


func _is_other(battler: WgBattler) -> bool:
	return battler != holder


func _keeps(battler: WgBattler) -> bool:
	return battler.ability == name
