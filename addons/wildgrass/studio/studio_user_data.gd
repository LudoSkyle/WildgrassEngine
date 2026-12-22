## What Studio's scripts keep for the game (`$user_data[:key]`, feature 22),
## kept in the story: a flag, a number or a text under `user_data.<key>`, a
## Pokémon as its data under `user_data_pokemon.<key>`. A list is kept item
## by item, each under its own key (`battle_arena_win.3`). The Studio layer's;
## nothing of the engine depends on it.
extends RefCounted

## The story's names of what Studio's scripts keep.
const PREFIX := "user_data."
const POKEMON_PREFIX := "user_data_pokemon."
const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)


## What `key` keeps: a number, a text, true for a flag, a Pokémon as Studio's
## scripts see it, null if nothing (a flag kept false reads null too, false
## alike in a test). A Pokémon is the party's one of the same code if there
## is one, else the roaming one, else a copy of the one kept: keep it again
## to keep a change.
func value(key: String) -> Variant:
	var events: WgEventsService = _events.get_ref()
	var story := events.story
	if story.has_value(StringName(POKEMON_PREFIX + key)):
		var found := _pokemon(events, str(story.value(StringName(POKEMON_PREFIX + key))))
		return _StudioPokemon.new(found, events.texts, events.party) if found != null else null
	if story.has_value(StringName(PREFIX + key)):
		return story.value(StringName(PREFIX + key))
	return true if story.has(StringName(PREFIX + key)) else null


## Keeps `kept` under `key`, what it kept before gone: a bool as a flag, a
## number or a text as a value, a Pokémon (the engine's or Studio's view) as
## its data; null keeps nothing. Anything else is refused, logged.
func set_value(key: String, kept: Variant) -> void:
	var events: WgEventsService = _events.get_ref()
	var pokemon := _StudioPokemon.engine_of(kept)
	var kind := typeof(kept)
	if (
		pokemon == null
		and not kind in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME]
	):
		var type := (kept as Object).get_class() if kept is Object else type_string(kind)
		events.log.error(
			&"events",
			"user_data: '%s' cannot keep a %s: a flag, a number, a text or a Pokémon" % [key, type]
		)
		return
	var story := events.story
	var named := StringName(PREFIX + key)
	var data: Variant = JSON.stringify(pokemon.to_data()) if pokemon != null else null
	story.set_value(StringName(POKEMON_PREFIX + key), data)
	if kind == TYPE_BOOL and kept:
		story.set_flag(named)
	else:
		story.clear_flag(named)
	story.set_value(named, kept if data == null and kind != TYPE_BOOL else null)


## The party's Pokémon of the kept one's code, else the roaming one, else
## the kept one made again; null if the text holds none.
func _pokemon(events: WgEventsService, text: String) -> WgPokemon:
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		return null
	var made := WgPokemon.from_data(data)
	if events.party != null:
		for member in events.party.all():
			if member.code == made.code:
				return member
	var roaming: WgRoamer = (
		events.encounters.roaming.find(made) if events.encounters != null else null
	)
	if roaming != null:
		return roaming.pokemon
	if events.pokemon != null:
		events.pokemon.bind(made)
	return made


## A battle against `roamer` is over (the roaming Pokémon's `fought`): each
## Pokémon kept of its code keeps it as the battle left it, as the
## reference's, whose `$user_data` holds the roaming Pokémon itself; so a
## fainted one, roaming no more, still reads fainted.
func keep_roamer(roamer: WgRoamer, _result: StringName) -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null:
		return
	var story := events.story
	var values: Dictionary = story.state().get("values", {})
	for value_name: String in values:
		if not value_name.begins_with(POKEMON_PREFIX):
			continue
		var data: Variant = JSON.parse_string(str(values[value_name]))
		if data is Dictionary and int((data as Dictionary).get("code", -1)) == roamer.pokemon.code:
			story.set_value(StringName(value_name), JSON.stringify(roamer.pokemon.to_data()))
