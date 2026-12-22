## The debug tools for battles: a key each to win, lose, flee or catch at
## once (the config's `win_key`, `lose_key`, `flee_key`, `catch_key`), and
## on the Test a battle page a wild battle against foes chosen.
extends RefCounted

const _BattleForced := preload("res://addons/wildgrass/battle/battle_screen_forced.gd")
const _Debug := preload("res://addons/wildgrass/debug/debug.gd")
const _PickLines := preload("res://addons/wildgrass/debug/pick_lines.gd")

## The page the chosen battle stands on.
const PAGE := &"test_battle"

## The foes chosen: `{"species", "level"}`; the second with no species in
## a single battle.
var foes: Array[Dictionary] = [{"species": &"", "level": 0}, {"species": &"", "level": 0}]

var _debug: _Debug
var _services_ref: WeakRef
var _s: WgServices:
	get:
		return _services_ref.get_ref() as WgServices


## Adds the tools to `debug`, using `services`.
func _init(debug: _Debug, services: WgServices) -> void:
	_debug = debug
	_services_ref = weakref(services)
	services.screens.input_taken.connect(_on_input_taken)
	debug.add_page(
		&"choose_battle",
		"wg.debug.battle.choose",
		{"page": PAGE, "lines": foe_lines, "shown": _has_species}
	)


## The two foes, each its species and its level, then Start.
func foe_lines() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for index in foes.size():
		var species := _species_of(index)
		var values := {"number": index + 1, "value": _species_name(species)}
		(
			found
			. append(
				{
					"label": _label("wg.debug.battle.foe", values),
					"lines": species_lines.bind(index),
				}
			)
		)
		if not species.is_empty():
			values["value"] = _level_of(index)
			(
				found
				. append(
					{
						"label": _label("wg.debug.battle.level", values),
						"action": _ask_level.bind(index),
					}
				)
			)
	found.append({"label": "wg.debug.battle.start", "action": start})
	return found


## Every species for foe `index`; none first for the second.
func species_lines(index: int) -> Array[Dictionary]:
	var choose := func(id: StringName) -> StringName: return set_foe(index, id)
	var found: Array[Dictionary] = []
	if index > 0:
		found.append({"label": "wg.debug.edit.none", "action": choose.bind(&"")})
	found.append_array(_PickLines.species(_s, choose))
	return found


## Foe `index` is a `species` (empty: none, a single battle).
func set_foe(index: int, species: StringName) -> StringName:
	foes[index]["species"] = species
	return _Debug.BACK


## Once the tools close, a wild battle against the foes chosen, two at a
## time with a second one; lost, the player is not sent back. With no
## Pokémon able to fight, it is said.
func start() -> bool:
	var able := _s.party.all().any(
		func(pokemon: WgPokemon) -> bool: return pokemon.hp > 0 and not pokemon.is_egg()
	)
	if not able:
		var dialogue := _s.dialogue
		var said := _label("wg.debug.battle.none_able")
		_debug.then(func() -> void: await dialogue.say(said))
		return false
	var found := {"species": _species_of(0), "level": _level_of(0), "can_lose": true}
	if not _species_of(1).is_empty():
		found["others"] = [{"species": _species_of(1), "level": _level_of(1)}]
	var battles := _s.battles
	_debug.then(func() -> void: await battles.start_wild(found))
	return false


## Ends the battle on screen as `how` (`won`, `lost`, `fled`, `caught`);
## while its turn plays, at the next choice.
func end_battle(how: StringName) -> void:
	var open := _s.screens.stack().filter(
		func(screen: WgScreen) -> bool: return screen is WgBattleScreen
	)
	if not open.is_empty():
		_BattleForced.end(open[0], how)


## A key pressed in a battle, on its screen or one over it.
func _on_input_taken(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not _debug.is_enabled():
		return
	var config := _debug.config()
	var keys := {
		config.win_key: &"won",
		config.lose_key: &"lost",
		config.flee_key: &"fled",
		config.catch_key: &"caught",
	}
	for name: String in keys:
		if OS.find_keycode_from_string(name) == key.physical_keycode:
			end_battle(keys[name])
			return


## Asks foe `index`'s level over the tools; its page stays.
func _ask_level(index: int) -> bool:
	var asked: Variant = await _s.dialogue.ask_number(
		_label("wg.debug.edit.level_ask"),
		{"min": 1, "max": _s.pokemon.level_limit, "default": _level_of(index)}
	)
	if asked != null:
		foes[index]["level"] = int(asked)
	return true


## The first foe is the first species, by number, until one is chosen.
func _species_of(index: int) -> StringName:
	var chosen: StringName = foes[index]["species"]
	return _s.species.all()[0].id if chosen.is_empty() and index == 0 else chosen


## The config's `give_level` until one is chosen, up to the level limit.
func _level_of(index: int) -> int:
	var chosen: int = foes[index]["level"]
	return mini(chosen if chosen > 0 else _debug.config().give_level, _s.pokemon.level_limit)


func _species_name(id: StringName) -> String:
	var found := _s.species.find(id) if not id.is_empty() else null
	return _label(found.name if found != null else "wg.debug.edit.none")


func _has_species() -> bool:
	return not _s.species.ids().is_empty()


func _label(text: String, values := {}) -> String:
	return _s.texts.label(text, values)
