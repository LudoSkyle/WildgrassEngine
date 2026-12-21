## The engine's tools to play a game's moments over, on the `engine` page:
## the story's flags and values, a battle to test, the party healed, a
## Pokémon given; and a key held to walk through walls, as the reference's.
extends RefCounted

const _Debug := preload("res://addons/wildgrass/debug/debug.gd")

## The page the tools stand on.
const PAGE := _Debug.ENGINE
## The highest value the story page asks.
const MAX_VALUE := 99999
## Walking through walls with the key held runs after every other
## `can_step` hook, as the Walls tool.
const HELD_PRIORITY := 1001

## The flags shown so far: one cleared stays on the page, off.
var _flags_seen: Dictionary[StringName, bool] = {}
var _debug: _Debug
var _services_ref: WeakRef
var _s: WgServices:
	get:
		return _services_ref.get_ref() as WgServices


## Adds the tools to `debug`, after the engine's others, using `services`.
func _init(debug: _Debug, services: WgServices) -> void:
	_debug = debug
	_services_ref = weakref(services)
	var hooks := services.hooks
	if hooks != null:
		hooks.add(&"can_step", &"wildgrass_debug_held_walls", _walk_through_held, HELD_PRIORITY)
		hooks.add(&"wild_encounter", &"wildgrass_debug_held_walls", _no_wild_held)
	debug.add_page(&"story_state", "wg.debug.story", {"page": PAGE, "lines": story_lines})
	debug.add_page(&"test_battle", "wg.debug.battle", {"page": PAGE, "lines": battle_lines})
	debug.add_tool(&"heal_party", "wg.debug.heal", heal, {"page": PAGE})
	debug.add_page(
		&"give_pokemon", "wg.debug.give", {"page": PAGE, "lines": give_lines, "shown": _has_species}
	)


## True while the debug tools are on and the config's `walk_through_key` is
## held.
func is_held() -> bool:
	if not _debug.is_enabled():
		return false
	var key := OS.find_keycode_from_string(_debug.config().walk_through_key)
	return key != KEY_NONE and Input.is_physical_key_pressed(key)


## The `can_step` hook: the traveller goes anywhere while the key is held.
## Bumping into nothing, it starts no event it would touch; an event it
## steps on starts, as the reference's.
func _walk_through_held(
	allowed: bool, _cell: Vector2i, _direction: Vector2i, _level: int, walker: Node
) -> bool:
	return true if walker != null and walker == _s.maps.traveller and is_held() else allowed


## The `wild_encounter` hook: no wild Pokémon while the key is held.
func _no_wild_held(pokemon: Dictionary) -> Dictionary:
	return {} if is_held() else pokemon


## A line per flag the story has set, or had this session, on or off; a
## line per value it holds. A flag turns on or off; a whole number is asked
## again, the tools closed.
func story_lines() -> Array:
	var story := _s.story
	var found := []
	for flag: String in story.state()["flags"]:
		_flags_seen[StringName(flag)] = true
	var flags := _flags_seen.keys()
	flags.sort()
	for flag: StringName in flags:
		var on := story.has(flag)
		found.append(
			{
				"label": _label("wg.debug.flag_on" if on else "wg.debug.flag_off", {"name": flag}),
				"action": toggle_flag.bind(flag)
			}
		)
	var values: Dictionary = story.state()["values"]
	var names := values.keys()
	names.sort()
	for value_name: String in names:
		var value: Variant = values[value_name]
		found.append(
			{
				"label": _label("wg.debug.value", {"name": value_name, "value": str(value)}),
				"action": ask_value.bind(StringName(value_name)) if value is int else _stay
			}
		)
	return found


## Turns `flag` on or off; the page stays open.
func toggle_flag(flag: StringName) -> bool:
	if _s.story.has(flag):
		_s.story.clear_flag(flag)
	else:
		_s.story.set_flag(flag)
	return true


## Once the tools close, asks the new value of `value_name`, from 0 (or
## below, to keep it) to `MAX_VALUE`; cancelled, it stays.
func ask_value(value_name: StringName) -> bool:
	var story := _s.story
	var dialogue := _s.dialogue
	var now := int(story.value(value_name))
	var asked := _label("wg.debug.value_ask", {"name": value_name})
	var options := {"min": mini(0, now), "max": maxi(MAX_VALUE, now), "default": now}
	_debug.then(
		func() -> void:
			var given: Variant = await dialogue.ask_number(asked, options)
			if given != null:
				story.set_value(value_name, int(given))
	)
	return false


## A line for a wild battle on the player's cell, then one per trainer.
func battle_lines() -> Array:
	var found := [{"label": _label("wg.debug.wild_here"), "action": wild_here}]
	for id: StringName in _s.battles.trainers.ids():
		found.append({"label": str(id), "action": trainer_battle.bind(id)})
	return found


## Once the tools close, a wild Pokémon of the player's cell comes out, as
## Sweet Scent brings one; none there, it is said.
func wild_here() -> bool:
	var encounters := _s.encounters
	var traveller := _s.maps.traveller as WgWalker
	var found: Dictionary = encounters.draw_here(traveller) if traveller != null else {}
	if found.is_empty():
		_say("wg.debug.no_wild")
	else:
		_debug.then(func() -> void: await encounters.meet(found))
	return false


## Once the tools close, a battle against trainer `id`, as an event would
## start it.
func trainer_battle(id: StringName) -> bool:
	var battles := _s.battles
	_debug.then(func() -> void: await battles.start_trainer(id))
	return false


## Every Pokémon of the party healed, its HP, PP and status.
func heal() -> bool:
	_s.party.heal()
	_say("wg.debug.healed")
	return false


## A line per species, giving one at the config's `give_level`.
func give_lines() -> Array:
	var found := []
	for id: StringName in _s.species.ids():
		var species := _s.species.find(id)
		found.append({"label": _label(species.name), "action": give.bind(id)})
	return found


## Gives a Pokémon of species `id` at the config's `give_level`, as a
## Pokémon received: to the party, else to the PC; said.
func give(id: StringName) -> bool:
	var species := _s.species.find(id)
	_s.party.give_pokemon(id, _debug.config().give_level)
	_say("wg.debug.given", {"pokemon": _label(species.name)})
	return false


func _has_species() -> bool:
	return not _s.species.ids().is_empty()


func _stay() -> bool:
	return true


func _label(text: String, values := {}) -> String:
	return _s.texts.label(text, values)


func _say(text: String, values := {}) -> void:
	var dialogue := _s.dialogue
	var said := _label(text, values)
	_debug.then(func() -> void: await dialogue.say(said))
