## Studio's switches and variables the engine's state keeps, as the
## reference's: bound alike in a Studio project (`studio.gd`) and in a game
## made of one (`wildgrass_module.gd`), whose imported events read them.
## Its followers (`studio_followers.gd`); the party screen's Move Reminder
## choice under switch 47; its clock (`studio_clock.gd`), whose calendar
## dates the Pokémon made (`date` of `WgPokemonService`);
## diving and Headbutt at the action key (`studio_dive.gd`); its gender
## switch 1, read from the trainer and written to it; variable 1, the id of
## the one played, written at a new game, on a load and as the gender
## changes; variables 2 and 3, the species seen and caught (any Pokédex),
## written at each mark, at a new game, on a load and after a change of
## protagonist's parts; variable 51, the protagonist played (feature 50);
## switch 24 (Strength
## in use) turned off at each warp; what its paths cost through a cell, by
## its system tag. `release()` gives everything back. The Studio layer's;
## nothing of the engine depends on it.
extends RefCounted

const _StudioFollowers := preload("res://addons/wildgrass/studio/studio_followers.gd")
const _StudioDive := preload("res://addons/wildgrass/studio/studio_dive.gd")
const _StudioClock := preload("res://addons/wildgrass/studio/studio_clock.gd")
const _StudioTrainer := preload("res://addons/wildgrass/studio/studio_trainer.gd")

## The id of the one played (the reference's `Player_ID`).
const PLAYER_ID := &"variable_1"
## The species seen and caught, any Pokédex (`Pokedex_Seen`,
## `Pokedex_Catch`).
const SEEN := &"variable_2"
const CAUGHT := &"variable_3"
## The protagonist played (`Current_Player_ID`).
const CURRENT_PLAYER := &"variable_51"
## On while Strength is in use (common event 12); off at each warp.
const STRENGTH := &"switch_24"
## What Studio's paths cost through a cell of these system tags; others the
## engine's.
const PATH_COSTS: Dictionary[String, int] = {
	"road": 2, "sand": 4, "swamp_border": 20, "deep_swamp": 30, "mach_bike": 1000, "grass": 20
}
const HOOK := &"wildgrass_studio_bindings"
## The party screen's Move Reminder choice, shown under this switch (the
## reference's `BT_Party_Menu_Reminder`) on a Pokémon with a move to be
## reminded of; its text Studio's 9009:0.
const REMINDER_SWITCH := "switch_47"
const REMINDER := &"wildgrass_studio_reminder"
const REMINDER_TEXT := "{text:9009:0}"

var _followers: _StudioFollowers
var _clock: _StudioClock
var _story: WeakRef
var _trainer: WeakRef
var _pokedex: WeakRef
var _save: WeakRef
var _maps: WeakRef
var _hooks: WeakRef
var _party: WeakRef
var _pokemon: WeakRef
var _protagonists: WeakRef
## The protagonists' `current_value` before it was bound.
var _current_value: StringName


## Binds `services`' state to Studio's switches and variables; a service
## missing leaves its part unbound.
func _init(services: WgServices) -> void:
	var story := services.story
	_story = weakref(story)
	_trainer = weakref(services.trainer)
	_pokedex = weakref(services.pokedex)
	_save = weakref(services.save)
	_maps = weakref(services.maps)
	_hooks = weakref(services.hooks)
	_party = weakref(services.party) if services.party != null else null
	# Before the followers' choices, as the reference lists it.
	if services.party != null:
		services.party.add_choice(
			REMINDER, REMINDER_TEXT, _remind, REMINDER_SWITCH, &"give", _can_remind
		)
	if services.followers != null:
		_followers = _StudioFollowers.new(services)
	_StudioDive.install(services)
	services.hooks.add(&"path_cost", HOOK, path_cost)
	if services.daytime != null:
		_clock = _StudioClock.new(
			services.daytime, story, services.maps, services.events, services.save
		)
		_pokemon = weakref(services.pokemon)
		services.pokemon.date = _clock.date
	if services.trainer != null:
		# Held weakly, as the followers' switches (`studio_followers.gd`).
		var trainer: WeakRef = weakref(services.trainer)
		var read := func() -> bool: return (trainer.get_ref() as WgTrainerService).girl
		var write := func(on: bool) -> void: (trainer.get_ref() as WgTrainerService).girl = on
		story.hold_flag(_StudioTrainer.GENDER_SWITCH, read, write)
	story.changed.connect(_on_story_changed)
	if services.pokedex != null:
		services.pokedex.seen.connect(_on_marked)
		services.pokedex.caught.connect(_on_marked)
	if services.save != null:
		services.save.new_game_started.connect(_on_game_started)
		services.save.loaded.connect(_on_game_started)
	if services.maps != null:
		services.maps.traveller_arrived.connect(_on_warped)
	if services.protagonists != null:
		_protagonists = weakref(services.protagonists)
		_current_value = services.protagonists.current_value
		services.protagonists.current_value = CURRENT_PLAYER
		services.protagonists.parts_changed.connect(_write_all)
	_write_all()


## The `path_cost` filter hook: what Studio's paths cost through a cell, by
## its system tag (its tile data `system_tag`), as the reference weighs
## them; others the engine's.
static func path_cost(cost: int, cell: Vector2i, walker: WgWalker) -> int:
	if walker == null or walker.walkers == null:
		return cost
	var tag: Variant = walker.walkers.tiles.data(cell, &"system_tag")
	return PATH_COSTS.get(str(tag), cost) if tag != null else cost


## Gives back everything bound: the switches the story's own again, the
## hooks, the choices and the signals let go.
func release() -> void:
	var party: WgPartyService = _party.get_ref() if _party != null else null
	if party != null:
		party.remove_choice(REMINDER)
	if _followers != null:
		_followers.release()
	_followers = null
	if _clock != null:
		var maker: WgPokemonService = _pokemon.get_ref() if _pokemon != null else null
		if maker != null and maker.date == _clock.date:
			maker.date = Time.get_date_dict_from_system
		_clock.release()
	_clock = null
	var hooks: WgHooksService = _hooks.get_ref()
	if hooks != null:
		hooks.remove(&"interact", _StudioDive.HOOK)
		hooks.remove(&"path_cost", HOOK)
	var story: WgStoryService = _story.get_ref()
	if story != null:
		story.release_flag(_StudioTrainer.GENDER_SWITCH)
		story.changed.disconnect(_on_story_changed)
	var pokedex: WgPokedexService = _pokedex.get_ref()
	if pokedex != null:
		pokedex.seen.disconnect(_on_marked)
		pokedex.caught.disconnect(_on_marked)
	var save: WgSaveService = _save.get_ref()
	if save != null:
		save.new_game_started.disconnect(_on_game_started)
		save.loaded.disconnect(_on_game_started)
	var maps: WgMapsService = _maps.get_ref()
	if maps != null:
		maps.traveller_arrived.disconnect(_on_warped)
	var protagonists: WgProtagonistsService = (
		_protagonists.get_ref() if _protagonists != null else null
	)
	if protagonists != null:
		protagonists.current_value = _current_value
		protagonists.parts_changed.disconnect(_write_all)


## The Move Reminder on `pokemon` (mode 0), as the reference's party menu
## opens it.
func _remind(pokemon: WgPokemon) -> void:
	var party: WgPartyService = _party.get_ref() if _party != null else null
	if party != null:
		await party.remind(pokemon)


static func _can_remind(pokemon: WgPokemon) -> bool:
	return not pokemon.is_egg() and not pokemon.remindable_moves().is_empty()


## Variables 1 to 3 written from the trainer and the Pokédex.
func _write_all() -> void:
	_write_player_id()
	_write_counts()


func _write_player_id() -> void:
	var story: WgStoryService = _story.get_ref()
	var trainer: WgTrainerService = _trainer.get_ref()
	if story != null and trainer != null:
		story.set_value(PLAYER_ID, trainer.id)


## The species seen and caught, in any Pokédex, as the reference counts
## them.
func _write_counts() -> void:
	var story: WgStoryService = _story.get_ref()
	var pokedex: WgPokedexService = _pokedex.get_ref()
	if story != null and pokedex != null:
		story.set_value(SEEN, pokedex.seen_count(&"national"))
		story.set_value(CAUGHT, pokedex.caught_count(&"national"))


func _on_marked(_id: StringName, _form: int, first: bool) -> void:
	if first:
		_write_counts()


func _on_game_started(_slot: int) -> void:
	_write_all()


func _on_story_changed(value_name: StringName) -> void:
	if value_name == _StudioTrainer.GENDER_SWITCH:
		_write_player_id()


func _on_warped(_direction: Vector2i, _point: Node2D) -> void:
	var story: WgStoryService = _story.get_ref()
	if story != null:
		story.clear_flag(STRENGTH)
