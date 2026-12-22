## Studio's followers as the reference keeps them, on the engine's line
## (`Wildgrass.followers`): its switch 19 is the line on (`enabled`), its
## switch 29 the Let's Go mode (`follow_chosen`), both ways; its variable 19
## how many of the party follow (`pokemon_count`), its variable 18 how many
## of the project's actors do before them (`studio_line_people.gd`), its
## variable 20 how many of the other party after them (`guests`: the team
## set aside under no name), read as they are set, on a new game and on a
## load. The party follows (`follow_party`). Variable 21 above 0 has the
## commands naming the player (-1) move the line's follower `n - 1` instead,
## the line staying where it is meanwhile (`held`). In Let's Go mode the
## party screen offers Follow or Unfollow on a Pokémon not an egg, before
## Give. After a warp, switch 22 has the line keep its places once, else
## switch 18 keeps it waiting on the player's cell once. The Studio layer's;
## nothing of the engine depends on it.
extends RefCounted

const ENABLED := &"switch_19"
const LETS_GO := &"switch_29"
const PEOPLE := &"variable_18"
const POKEMON := &"variable_19"
const FRIENDS := &"variable_20"
const SELECTED := &"variable_21"
## Switch 22 (`Env_FM_REP`): at the next warp, the line keeps its places.
const KEEP_PLACES := &"switch_22"
## Switch 18 (`FM_NoReset`): at the next warp, the line is not put behind
## the player.
const NO_RESET := &"switch_18"
## The party screen's choices: Studio's texts 23:164 and 23:165.
const FOLLOW := &"studio_follow"
const UNFOLLOW := &"studio_unfollow"
const FOLLOW_TEXT := "{text:100023:164}"
const UNFOLLOW_TEXT := "{text:100023:165}"
const HOOK := &"wildgrass_studio_followers"

const _LinePeople := preload("res://addons/wildgrass/studio/studio_line_people.gd")
const _StudioFollowerTalk := preload("res://addons/wildgrass/studio/studio_follower_talk.gd")

## The people of variable 18.
var people: _LinePeople

var _followers: WeakRef
var _story: WeakRef
var _party: WeakRef
var _hooks: WeakRef
var _save: WeakRef
var _protagonists: WeakRef
## The other party, as last read.
var _friends: Array[WgPokemon] = []
var _talk: _StudioFollowerTalk


## Binds `services`' followers, story and party; talking to the line's
## Pokémon is Studio's too (`studio_follower_talk.gd`).
func _init(services: WgServices) -> void:
	var followers := services.followers
	var story := services.story
	_followers = weakref(followers)
	_story = weakref(story)
	_party = weakref(services.party)
	people = _LinePeople.new(followers, story, services.paths)
	_hooks = weakref(services.hooks)
	_talk = _StudioFollowerTalk.new(followers, services.events)
	services.hooks.add(&"interact", &"wildgrass_studio", _talk.on_interact)
	# Held weakly: the story keeps these, and the followers lead back to it.
	# Neither would be freed as the game quits, and Godot crashes.
	var line: WeakRef = weakref(followers)
	story.hold_flag(
		ENABLED,
		func() -> bool: return (line.get_ref() as WgFollowersService).enabled,
		func(on: bool) -> void: (line.get_ref() as WgFollowersService).enabled = on
	)
	story.hold_flag(
		LETS_GO,
		func() -> bool: return (line.get_ref() as WgFollowersService).follow_chosen,
		func(on: bool) -> void: (line.get_ref() as WgFollowersService).follow_chosen = on
	)
	story.changed.connect(_on_story_changed)
	services.hooks.add(&"command_player", HOOK, _command_player)
	services.hooks.add(&"followers_placed", HOOK, _placed)
	services.party.add_choice(FOLLOW, FOLLOW_TEXT, _follow, LETS_GO, &"give", _can_follow)
	services.party.add_choice(UNFOLLOW, UNFOLLOW_TEXT, _unfollow, LETS_GO, &"give", _is_followed)
	if services.protagonists != null:
		_protagonists = weakref(services.protagonists)
		services.protagonists.parts_changed.connect(_on_parts_changed)
	if services.save != null:
		_save = weakref(services.save)
		services.save.new_game_started.connect(_on_new_game_started)
		services.save.loaded.connect(_on_game_loaded)
	_on_loaded()


## Studio's own again: the switches, the hooks, the choices and the saved
## games given back.
func release() -> void:
	var story: WgStoryService = _story.get_ref()
	if story != null:
		story.release_flag(ENABLED)
		story.release_flag(LETS_GO)
	var hooks: WgHooksService = _hooks.get_ref()
	if hooks != null:
		hooks.remove(&"command_player", HOOK)
		hooks.remove(&"followers_placed", HOOK)
		hooks.remove(&"interact", &"wildgrass_studio")
	var save: WgSaveService = _save.get_ref() if _save != null else null
	if save != null:
		save.new_game_started.disconnect(_on_new_game_started)
		save.loaded.disconnect(_on_game_loaded)
	var protagonists := _set_aside()
	if protagonists != null:
		protagonists.parts_changed.disconnect(_on_parts_changed)
	var followers: WgFollowersService = _followers.get_ref()
	if followers != null:
		people.follow(0)
		followers.guests = []
		followers.held = false
	var party: WgPartyService = _party.get_ref()
	if party != null:
		party.remove_choice(FOLLOW)
		party.remove_choice(UNFOLLOW)


func _on_new_game_started(_slot: int) -> void:
	_on_new_game()


func _on_game_loaded(_slot: int) -> void:
	_on_loaded()


## A new game: the line off, as switch 19 starts; the party following,
## none of it until variable 19 says how many.
func _on_new_game() -> void:
	var followers: WgFollowersService = _followers.get_ref()
	followers.enabled = false
	_on_loaded()


func _on_loaded() -> void:
	var followers: WgFollowersService = _followers.get_ref()
	followers.follow_party = true
	followers.held = false
	for value_name: StringName in [PEOPLE, POKEMON]:
		_on_story_changed(value_name)
	people.refresh()
	_on_parts_changed()
	_on_story_changed(SELECTED)


## The other party changed: its first ones follow.
func _on_parts_changed() -> void:
	var protagonists := _set_aside()
	_friends = protagonists.pokemon_of() if protagonists != null else ([] as Array[WgPokemon])
	_on_story_changed(FRIENDS)


func _set_aside() -> WgProtagonistsService:
	return _protagonists.get_ref() if _protagonists != null else null


func _on_story_changed(value_name: StringName) -> void:
	var story: WgStoryService = _story.get_ref()
	var followers: WgFollowersService = _followers.get_ref()
	if story == null or followers == null:
		return
	match value_name:
		POKEMON:
			followers.pokemon_count = int(story.value(POKEMON))
		PEOPLE:
			people.follow(int(story.value(PEOPLE)))
		FRIENDS:
			var able := func(pokemon: WgPokemon) -> bool: return pokemon.is_alive()
			var found := _friends.filter(able).slice(0, maxi(0, int(story.value(FRIENDS))))
			if found != followers.guests:
				followers.guests = found
		SELECTED:
			followers.held = int(story.value(SELECTED)) > 0
		_:
			if value_name.begins_with("studio_actor_"):
				people.refresh()


## The reference's `get_character(-1)`: with variable 21 above 0, the
## line's follower `n - 1`, else the player; the player if there is none.
func _command_player(player: WgWalker, _event: WgEvent) -> WgWalker:
	var story: WgStoryService = _story.get_ref()
	var followers: WgFollowersService = _followers.get_ref()
	if story == null or followers == null:
		return player
	var found := followers.at(int(story.value(SELECTED)) - 1)
	return found if found != null else player


## The `followers_placed` filter, as the reference's warp ends: switch 22
## on, the line keeps its places, and it turns off; else switch 18 on, the
## line is not put behind the player, waiting on its cell (the reference's
## stays on the cells it had on the map left, which the engine has no
## place for), and it turns off. The line shown again (switch 19 on):
## switch 18 on puts it behind the player inside too, left on.
func _placed(how: StringName, _map: WgMap, why: StringName) -> StringName:
	var story: WgStoryService = _story.get_ref()
	if story == null:
		return how
	if why == &"shown":
		return &"behind" if story.has(NO_RESET) else how
	if story.has(KEEP_PLACES):
		story.clear_flag(KEEP_PLACES)
		return &"kept"
	if story.has(NO_RESET):
		story.clear_flag(NO_RESET)
		return &"waiting"
	return how


func _can_follow(pokemon: WgPokemon) -> bool:
	return not pokemon.is_egg() and not _is_followed(pokemon)


func _is_followed(pokemon: WgPokemon) -> bool:
	var followers: WgFollowersService = _followers.get_ref()
	return not pokemon.is_egg() and followers != null and followers.chosen == pokemon


func _follow(pokemon: WgPokemon) -> void:
	(_followers.get_ref() as WgFollowersService).chosen = pokemon


func _unfollow(_pokemon: WgPokemon) -> void:
	(_followers.get_ref() as WgFollowersService).chosen = null
