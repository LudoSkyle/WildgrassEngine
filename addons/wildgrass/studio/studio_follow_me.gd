# gdlint: disable=max-public-methods
# Studio's line API: each public method is a word Studio's scripts call.
## The followers' line as Studio's scripts call it (feature 22): turned off
## for a scene and back as it was, and who follows, each of the party as
## Studio's view of a Pokémon. The Studio layer's; nothing of the engine
## depends on it.
extends RefCounted

const _Line := preload("res://addons/wildgrass/studio/studio_followers.gd")
const _LinePeople := preload("res://addons/wildgrass/studio/studio_line_people.gd")
const _StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")
const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

## The reference's switch 98 (`FM_WasEnabled`): the line was on when a
## scene turned it off.
const WAS_ON := &"switch_98"

## The line on (`enabled`, switch 19).
var enabled: bool:
	get:
		var followers := _followers()
		return followers != null and followers.enabled
	set(value):
		var followers := _followers()
		if followers != null:
			followers.enabled = value
## How many of the project's actors follow (`human_count`, variable 18).
var human_count: int:
	get:
		return int(_story().value(_Line.PEOPLE))
	set(value):
		_story().set_value(_Line.PEOPLE, value)
## How many of the party follow (`pokemon_count`, variable 19).
var pokemon_count: int:
	get:
		return int(_story().value(_Line.POKEMON))
	set(value):
		_story().set_value(_Line.POKEMON, value)
## How many of the other party follow (`other_pokemon_count`, variable 20).
var other_pokemon_count: int:
	get:
		return int(_story().value(_Line.FRIENDS))
	set(value):
		_story().set_value(_Line.FRIENDS, value)
## The follower the player's commands move, counted from 1 (0: none), at
## most the line's last (`selected_follower`, variable 21).
var selected_follower: int:
	get:
		return int(_story().value(_Line.SELECTED))
	set(value):
		var followers := _followers()
		var most := followers.line.size() if followers != null else 0
		_story().set_value(_Line.SELECTED, clampi(value, 0, most))
## Let's Go mode (`lets_go_mode=`, switch 29).
var lets_go_mode: bool:
	get:
		return in_lets_go_mode()
	set(value):
		var followers := _followers()
		if followers != null:
			followers.follow_chosen = value

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)


## The line off if it is on, remembered (switch 98); the player leads no
## one any more.
func smart_disable() -> void:
	var followers := _followers()
	if followers == null or not followers.enabled:
		return
	var events: WgEventsService = _events.get_ref()
	if events.walkers != null:
		events.walkers.let_go(events.maps.traveller as WgWalker)
	_story().set_flag(WAS_ON)
	followers.enabled = false


## The line as `smart_disable()` found it.
func smart_enable() -> void:
	var followers := _followers()
	if followers != null:
		followers.enabled = _story().has(WAS_ON)


## Nothing to do: the line follows by itself.
func update() -> void:
	pass


## The line back on the player's cell.
func reset_position() -> void:
	var followers := _followers()
	if followers != null:
		followers.put_back()


## The reference's `in_lets_go_mode?`: switch 29, the chosen one following
## alone.
func in_lets_go_mode() -> bool:
	var followers := _followers()
	return followers != null and followers.follow_chosen


## The party's Pokémon that follow outside Let's Go mode: the first of
## variable 19's count alive, not eggs.
func player_pokemon_entities() -> Array:
	var followers := _followers()
	var party: WgPartyService = (_events.get_ref() as WgEventsService).party
	if followers == null or party == null:
		return []
	return _views(party.alive(followers.pokemon_count))


## The one chosen in Let's Go mode (`$storage.lets_go_follower`), if it is
## alive and in the party: none or one.
func player_pokemon_lets_go_entity() -> Array:
	var followers := _followers()
	var party: WgPartyService = (_events.get_ref() as WgEventsService).party
	if followers == null or party == null or followers.chosen == null:
		return []
	var chosen := followers.chosen
	return _views([chosen] if chosen.is_alive() and party.all().has(chosen) else [])


## The project's actors in the line (variable 18), each with its
## `character_name`.
func human_entities() -> Array:
	var followers := _followers()
	return (
		followers.line.filter(
			func(follower: WgFollower) -> bool: return follower is _LinePeople.Person
		)
		if followers != null
		else []
	)


## The other party's Pokémon that follow (variable 20).
func other_pokemon_entities() -> Array:
	var followers := _followers()
	return _views(followers.guests) if followers != null else []


## Those that follow, in line: the people, the party's as the mode says,
## the other party's.
func follower_entities() -> Array:
	var followers := _followers()
	if followers == null:
		return []
	return human_entities() + _views(followers.followed()) + other_pokemon_entities()


## The line's follower at `index`, the first at 0, as a character; the
## player without one there.
func get_follower(index: int) -> _StudioCharacter:
	var events: WgEventsService = _events.get_ref()
	var followers := _followers()
	var found := followers.at(index) if followers != null else null
	var walker: WgWalker = found if found != null else events.maps.traveller as WgWalker
	return _StudioCharacter.new(walker, events) if walker != null else null


## Calls `block` with each follower, as a character.
func each_follower(block: Callable) -> void:
	var followers := _followers()
	for index in followers.line.size() if followers != null else 0:
		block.call(get_follower(index))


## True if `character` (as a script has it) follows in the line
## (`is_player_follower?`).
func is_player_follower(character: _StudioCharacter) -> bool:
	var followers := _followers()
	return followers != null and character != null and followers.line.has(character.walker)


## Puts each follower on its place, at once: `places` lists a column, a row
## and a direction (2, 4, 6, 8) for each, one list each or all in one. It
## stays there until the one before it steps.
func set_positions(places: Array) -> void:
	var listed := []
	for place: Variant in places:
		if place is Array:
			listed.append_array(place)
		else:
			listed.append(place)
	var followers := _followers()
	var count := followers.line.size() if followers != null else 0
	for index in mini(count, floori(listed.size() / 3.0)):
		var character := get_follower(index)
		character.moveto(int(listed[index * 3]), int(listed[index * 3 + 1]))
		character.direction = int(listed[index * 3 + 2])


## Whether the followers show the ground's particles.
func set_player_follower_particles(shown: bool) -> void:
	var followers := _followers()
	for follower: WgFollower in followers.line if followers != null else ([] as Array[WgFollower]):
		follower.ground_particles = shown


## Nothing to do: the line keeps its places through a battle.
func save_follower_positions() -> void:
	pass


## Nothing to do: see `save_follower_positions()`.
func reload_position_after_battle() -> void:
	pass


func _views(found: Array) -> Array:
	var events := _events.get_ref() as WgEventsService
	var texts: WgTextsService = events.texts
	var party: WgPartyService = events.party
	var view := func(pokemon: WgPokemon) -> Variant:
		return _StudioPokemon.new(pokemon, texts, party)
	return found.map(view)


func _followers() -> WgFollowersService:
	var events: WgEventsService = _events.get_ref()
	return events.followers if events != null else null


func _story() -> WgStoryService:
	return (_events.get_ref() as WgEventsService).story
