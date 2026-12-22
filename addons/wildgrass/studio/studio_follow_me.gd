## The followers' line as Studio's scripts call it (feature 22): turned off
## for a scene and back as it was, and who follows, each of the party as
## Studio's view of a Pokémon. The Studio layer's; nothing of the engine
## depends on it.
extends RefCounted

const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

## The reference's switch 98 (`FM_WasEnabled`): the line was on when a
## scene turned it off.
const WAS_ON := &"switch_98"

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


## Those that follow, as the mode says (`followed()`): the people of
## Studio's actors and the other party have none (variables 18 and 20).
func follower_entities() -> Array:
	var followers := _followers()
	return _views(followers.followed()) if followers != null else []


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
