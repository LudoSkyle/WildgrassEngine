## Studio's PC as its scripts see it (`$storage`, feature 37): the boxes and
## the battle boxes. The Studio layer's; nothing of the engine depends on
## it.
extends RefCounted

const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

var _boxes: WgBoxesService
var _texts: WeakRef


func _init(boxes: WgBoxesService, texts: WgTextsService = null) -> void:
	_boxes = boxes
	_texts = weakref(texts)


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
