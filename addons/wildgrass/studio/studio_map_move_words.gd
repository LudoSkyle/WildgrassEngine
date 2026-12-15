## Studio's words for events' scripts of the moves used on the map (feature
## 36): the script context extends it, its own file being full. The Studio
## layer's; nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_screen_words.gd"

const _Pokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")
const _Party := preload("res://addons/wildgrass/studio/studio_party.gd")
const _Input := preload("res://addons/wildgrass/studio/studio_input.gd")
const _Character := preload("res://addons/wildgrass/studio/studio_character.gd")
## Studio's variable of the Pokémon chosen in the party menu (`Party_Menu_Sel`).
const CHOSEN := &"variable_43"

## Studio's keys, as its scripts read them (`Input`): `input.press(&"B")`,
## `input.trigger(&"UP")`.
var input: _Input:
	get:
		return _Input.new(_events())


## The reference's `pokemon_index`: the Pokémon chosen in the party menu
## (variable 43) unless below 0, else the index `method` of the party's words
## gives: `has_skill`, the first one knowing the move `argument`. -1 if none.
## Variable 43 never set is none chosen (the reference's reads 0: the first).
func pokemon_index(method: StringName, argument: Variant = null, _index: Variant = true) -> int:
	var chosen := int(value(CHOSEN)) if _story().has_value(CHOSEN) else -1
	if chosen >= 0:
		return chosen
	var found: Variant = false
	match method:
		&"has_skill":
			found = _Party.new(party, null, _events().moves).has_skill(argument, true)
		_:
			_unsupported("pokemon_index with %s" % method)
	return int(found) if found is int else -1


## The reference's `hm_bar_animation_on_map`: the field move bar (screen
## `field_move`) for `pokemon` (as Studio's scripts see it, or the engine's),
## the script waiting until it closes. Without a Pokémon it closes at once.
func hm_bar_animation_on_map(pokemon: Variant) -> void:
	var shown: Variant = pokemon
	if shown is _Pokemon:
		shown = (shown as _Pokemon).pokemon
	var events := _events()
	var screens: WgScreensService = (
		events.walkers.screens if events != null and events.walkers != null else null
	)
	if screens == null:
		_unsupported("the field move bar (no screens)")
		return
	var screen := screens.open(&"field_move", {"pokemon": shown as WgPokemon})
	if screen != null and not screen.is_closed():
		await screen.closed


## The reference's `set_appearance`, in a route's step: the character moving
## (else this event) shows the game's character sheet `character_name` (see
## `studio_character.gd`).
func set_appearance(character_name: String, character_hue := 0) -> void:
	var found: WgWalker = moving if moving != null else this
	if found != null:
		_Character.new(found, _events()).set_appearance(character_name, character_hue)
