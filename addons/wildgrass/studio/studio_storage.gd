## Studio's PC as its scripts see it (`$storage`, feature 37): the boxes and
## the battle boxes. The Studio layer's; nothing of the engine depends on
## it.
extends RefCounted

const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

## The one of the party chosen to follow in Let's Go mode, Studio's view
## of it, or null (`lets_go_follower`): the line's `chosen`. Set to a view,
## a Pokémon or null.
var lets_go_follower: Variant:
	get:
		var followers: WgFollowersService = _followers.get_ref()
		var chosen := followers.chosen if followers != null else null
		return _StudioPokemon.new(chosen, _texts.get_ref()) if chosen != null else null
	set(value):
		var followers: WgFollowersService = _followers.get_ref()
		if followers != null:
			followers.chosen = value.pokemon if value is _StudioPokemon else value as WgPokemon

var _boxes: WgBoxesService
var _texts: WeakRef
var _followers: WeakRef


func _init(
	boxes: WgBoxesService, texts: WgTextsService = null, followers: WgFollowersService = null
) -> void:
	_boxes = boxes
	_texts = weakref(texts)
	_followers = weakref(followers)


## True if `test`, given each Pokémon of the boxes as Studio's view of it,
## is true for one (`any_pokemon?`); the battle boxes are not looked at, as
## the reference's.
func any_pokemon(test: Callable) -> bool:
	if _boxes == null:
		return false
	for box in _boxes.count():
		for slot in _boxes.size():
			var stored := _boxes.at(box, slot)
			if stored != null and test.call(_StudioPokemon.new(stored, _texts.get_ref())):
				return true
	return false


## True if a Pokémon of a box or a battle box can fight: not an egg, some
## HP left (`any_pokemon_alive?`).
func any_pokemon_alive() -> bool:
	if _boxes == null:
		return false
	for box in _boxes.count():
		for slot in _boxes.size():
			var stored := _boxes.at(box, slot)
			if stored != null and stored.is_alive():
				return true
	for box in _boxes.battle_count():
		for slot in _boxes.battle_size():
			var stored := _boxes.battle_at(box, slot)
			if stored != null and stored.is_alive():
				return true
	return false
