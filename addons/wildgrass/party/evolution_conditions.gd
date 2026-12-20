## Whether a Pokémon evolves (feature 29): its form's evolutions, the first
## whose conditions all hold, each condition by its type, as the engine
## names them (`WgSpeciesForm.evolutions`). Used by `Wildgrass.party`.
##
## Types: `min_level`, `max_level`, `min_friendship`, `max_friendship`
## (numbers); `held_item` (an item id); `knows` (a move id); `gender`
## (`male`, `female`); `weather` (a weather id, the one shown); `moment` (a
## moment of the day, `Wildgrass.daytime.moment()`, or a list of them); `maps` (map ids, or
## numbers of the map config); `flag` (a story flag); `nature` (its
## number); `stone` (the item used), `trade`, `trade_with` (the species
## traded with): those three make an evolution for that reason only;
## `check` (a name: a method of the party config's `evolution_checks`
## script, else the `evolution_check` hook); `mega` (never, outside
## battle); `critical_hits`, `move_hits` (with `move`), `knocked_out`
## (with `species` and `item`), `recoil`: its `evolution_count` reached
## the number, as its battles counted it (`battle_growth.gd`); `steps`:
## likewise, as the line of followers counted the traveller's steps
## (`WgFollowersService.step()`); `moon` (a phase of the moon,
## `WgMoon.phase()` of
## `Wildgrass.daytime.moon_day()`, or a list of them); `items` (with
## `item`): the party's bag holds that many, used up as it evolves;
## `tile` (with `data`): the traveller stands on a cell whose tile data
## `data` is that value. Another type asks the `evolution_check` hook;
## unanswered, it is false, logged once.
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")

## The reasons to evolve, and the condition an evolution needs for each: an
## evolution with one of these conditions is for its reason only.
const REASONS: Dictionary[StringName, StringName] = {
	&"level": &"", &"stone": &"stone", &"trade": &"trade", &"trade_with": &"trade_with"
}
const GENDERS: Dictionary[String, WgPokemon.Gender] = {
	"male": WgPokemon.Gender.MALE, "female": WgPokemon.Gender.FEMALE
}

@warning_ignore("shadowed_global_identifier") var log: _Log
var hooks: _Hooks
## The services some conditions read; null: those conditions are false.
var daytime: WgDaytimeService
var weather: WgWeatherService
var maps: WgMapsService
var story: WgStoryService
var tiles: WgTilesService

var _warned: Dictionary[String, bool] = {}
var _checks: Object
var _checks_path := ""


func _init(logger: _Log, hook_registry: _Hooks) -> void:
	log = logger
	hooks = hook_registry


## The first evolution of `form`'s list (`own_or_zero`: form 0's when its
## own has none; `zero`: form 0's always) whose conditions all hold for
## `pokemon`, `reason` and `given` (the stone used, the species traded
## with); `{}` if none. The evolution as the form lists it, `{species,
## form, conditions}`.
func evolution_of(
	pokemon: WgPokemon,
	reason: StringName,
	given: StringName,
	config: WgPartyConfig,
	party: WgPartyService
) -> Dictionary:
	if pokemon == null or pokemon.is_egg() or not REASONS.has(reason):
		return {}
	if not config.everstone.is_empty() and pokemon.held_item == StringName(config.everstone):
		return {}
	var needed: StringName = REASONS[reason]
	for evolution: Dictionary in evolutions_listed(pokemon, config):
		var conditions: Array = evolution.get("conditions", [])
		if not _for_reason(conditions, needed):
			continue
		if conditions.all(
			func(condition: Dictionary) -> bool:
				return _holds(condition, pokemon, reason, given, config, party)
		):
			return evolution
	return {}


## The evolutions `pokemon`'s form lists, as `evolution_of()` reads them
## (`own_or_zero`: form 0's when its own has none; `zero`: form 0's
## always); empty for an unknown species or form.
static func evolutions_listed(pokemon: WgPokemon, config: WgPartyConfig) -> Array[Dictionary]:
	var species := pokemon.species_data() if pokemon != null else null
	var form := pokemon.form_data() if species != null else null
	if form == null:
		return []
	var zero := species.find_form(0)
	if (
		config.evolutions_of == "zero"
		or config.evolutions_of == "own_or_zero" and form.evolutions.is_empty()
	):
		form = zero if zero != null else form
	return form.evolutions


## True if one of `pokemon`'s evolutions (`evolutions_listed()`) has a
## condition of `type`, one that counts what `pokemon` does (`steps`).
static func counts(pokemon: WgPokemon, type: StringName, config: WgPartyConfig) -> bool:
	for evolution: Dictionary in evolutions_listed(pokemon, config):
		for condition: Dictionary in evolution.get("conditions", []):
			if StringName(str(condition.get("type", ""))) == type:
				return true
	return false


## True if `conditions` are for `needed`, a reason's condition: they hold
## it (none needed: any). Another reason's condition holds for its reason
## only: `_holds()` makes it false.
static func _for_reason(conditions: Array, needed: StringName) -> bool:
	var is_needed := func(condition: Dictionary) -> bool:
		return StringName(str(condition.get("type", ""))) == needed
	return needed.is_empty() or conditions.any(is_needed)


# One return per case of a single match: a table would read worse.
# gdlint: disable=max-returns
## True if `condition` holds for `pokemon`, its evolution being for
## `reason` (`_for_reason()`).
func _holds(
	condition: Dictionary,
	pokemon: WgPokemon,
	reason: StringName,
	given: StringName,
	config: WgPartyConfig,
	party: WgPartyService
) -> bool:
	var value: Variant = condition.get("value")
	var type := StringName(str(condition.get("type", "")))
	match type:
		&"min_level":
			return pokemon.level >= int(value)
		&"max_level":
			return pokemon.level <= int(value)
		&"min_friendship":
			return pokemon.friendship >= int(value)
		&"max_friendship":
			return pokemon.friendship <= int(value)
		&"held_item":
			return not pokemon.held_item.is_empty() and pokemon.held_item == StringName(str(value))
		&"knows":
			return pokemon.knows(StringName(str(value)))
		&"gender":
			return GENDERS.has(str(value)) and pokemon.gender == GENDERS[str(value)]
		&"nature":
			return pokemon.nature == int(value)
		&"weather":
			return weather != null and weather.shown() == StringName(str(value))
		&"moment":
			var moments: Array = value if value is Array else [value]
			var each_moment := func(moment: Variant) -> bool:
				return daytime.moment() == StringName(str(moment))
			return daytime != null and moments.any(each_moment)
		&"moon":
			var phases: Array = value if value is Array else [value]
			var each_phase := func(phase: Variant) -> bool:
				return WgMoon.phase(daytime.moon_day()) == StringName(str(phase))
			return daytime != null and phases.any(each_phase)
		&"items":
			return (
				party != null
				and party.bag != null
				and party.bag.has(StringName(str(condition.get("item", ""))), int(value))
			)
		&"tile":
			return _stands_on(StringName(str(condition.get("data", ""))), value)
		&"maps":
			return _on_map(value)
		&"flag":
			return story != null and bool(story.has(StringName(str(value))))
		&"stone", &"trade_with", &"trade":
			return reason == type and (type == &"trade" or given == StringName(str(value)))
		&"mega":
			return false
		&"critical_hits", &"move_hits", &"knocked_out", &"recoil", &"steps":
			return pokemon.evolution_count >= int(value)
		&"check":
			var named := str(value)
			var checks := _checks_of(config)
			if checks != null and checks.has_method(named):
				return bool(checks.call(named, pokemon, party))
	var said: Variant = (
		hooks.filter(&"evolution_check", null, [pokemon, condition]) if hooks != null else null
	)
	if said == null:
		_warn_once("an evolution's condition %s is not known: false" % JSON.stringify(condition))
		return false
	return bool(said)


# gdlint: enable=max-returns


## True if the map shown is one of `listed`: map ids, or numbers of the map
## config.
func _on_map(listed: Variant) -> bool:
	if maps == null or not listed is Array:
		return false
	var here: StringName = maps.current_id
	for entry: Variant in listed:
		var named: StringName = (
			maps.map_of_number(int(entry))
			if entry is int or entry is float
			else StringName(str(entry))
		)
		if not named.is_empty() and named == here:
			return true
	return false


## True if the traveller stands on a cell whose tile data `data_name` is
## `value`.
func _stands_on(data_name: StringName, value: Variant) -> bool:
	var walker: WgWalker = (
		maps.traveller as WgWalker if maps != null and is_instance_valid(maps.traveller) else null
	)
	if tiles == null or walker == null:
		return false
	var found: Variant = tiles.data(walker.cell, data_name)
	return found != null and str(found) == str(value)


## The party config's `evolution_checks` script, made once.
func _checks_of(config: WgPartyConfig) -> Object:
	if config.evolution_checks != _checks_path:
		_checks_path = config.evolution_checks
		var script := (
			load(_checks_path) as GDScript
			if not _checks_path.is_empty() and ResourceLoader.exists(_checks_path)
			else null
		)
		_checks = script.new() if script != null else null
		if script == null and not _checks_path.is_empty():
			_warn_once("evolution_checks: no script at %s" % _checks_path)
	return _checks


func _warn_once(message: String) -> void:
	if _warned.has(message):
		return
	_warned[message] = true
	if log != null:
		log.warn(&"party", message)
