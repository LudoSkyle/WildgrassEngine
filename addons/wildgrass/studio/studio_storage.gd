# gdlint: disable=max-public-methods
# Studio's `$storage` API: each public method is a word Studio's scripts call.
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

## The box stored to first (`current_box`).
var current_box: int:
	get:
		return _boxes.current if _boxes != null else 0
	set(value):
		if _boxes != null:
			_boxes.current = value
## The battle box shown (`current_battle_box`).
var current_battle_box: int:
	get:
		return _boxes.current_battle if _boxes != null else 0
	set(value):
		if _boxes != null:
			_boxes.current_battle = value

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


## Stores `pokemon` (Studio's or the engine's) as the reference's `store`:
## the current box, else the first with room; true if it found room.
func store(pokemon: Variant) -> bool:
	return _boxes != null and _boxes.store(_StudioPokemon.engine_of(pokemon)) >= 0


## How many boxes (`box_count`, `max_box`).
func box_count() -> int:
	return _boxes.count() if _boxes != null else 0


func max_box() -> int:
	return box_count()


## Box `index`'s Pokémon, as Studio's views, null in an empty place
## (`get_box_content`, `get_box`); an index past the last wraps, as the
## reference's.
func get_box_content(index: int) -> Array:
	var box := _box(index)
	var found := []
	for slot in _boxes.size() if box >= 0 else 0:
		found.append(_view(_boxes.at(box, slot)))
	return found


func get_box(index: int) -> Array:
	return get_box_content(index)


## Box `index`'s name (`get_box_name`); set (`set_box_name`), empty its
## first name again.
func get_box_name(index: int) -> String:
	var box := _box(index)
	return _boxes.name(box) if box >= 0 else ""


func set_box_name(index: int, name: Variant) -> void:
	var box := _box(index)
	if box >= 0:
		_boxes.rename(box, str(name))


## Box `index`'s wallpaper, 1 to the config's (`get_box_theme`,
## `set_box_theme`); another is refused.
func get_box_theme(index: int) -> int:
	var box := _box(index)
	return _boxes.wallpaper(box) if box >= 0 else 0


func set_box_theme(index: int, theme: int) -> void:
	var box := _box(index)
	if box >= 0:
		_boxes.set_wallpaper(box, theme)


## Takes the Pokémon out of the current box at `slot`, Studio's view of it,
## null if none (`remove_pokemon_at`, `remove`).
func remove_pokemon_at(slot: int) -> _StudioPokemon:
	return _view(_boxes.take(_boxes.current, slot)) if _boxes != null else null


func remove(slot: int) -> _StudioPokemon:
	return remove_pokemon_at(slot)


## True if the current box holds a Pokémon at `slot`
## (`slot_contain_pokemon?`).
func slot_contain_pokemon(slot: int) -> bool:
	return info(slot) != null


## The current box's Pokémon at `slot`, Studio's view, null if none
## (`info`).
func info(slot: int) -> _StudioPokemon:
	return _view(_boxes.at(_boxes.current, slot)) if _boxes != null else null


## Puts `pokemon` in the current box at `slot`, healed if the config says
## so (`store_pokemon_at`); false for a place taken or none.
# Better than the reference: its own puts it over the one there, lost.
func store_pokemon_at(pokemon: Variant, slot: int) -> bool:
	return _boxes != null and _boxes.put(_boxes.current, slot, _StudioPokemon.engine_of(pokemon))


## How many Pokémon the boxes hold, the battle boxes not counted
## (`count_pokemon`); without `include_dead`, those able to fight only.
func count_pokemon(include_dead := true) -> int:
	var count := 0
	for box in box_count():
		for slot in _boxes.size():
			var stored := _boxes.at(box, slot)
			if stored != null and (include_dead or stored.is_alive()):
				count += 1
	return count


## Calls `block` with each Pokémon of the boxes, Studio's view of it
## (`each_pokemon`).
func each_pokemon(block: Callable) -> void:
	for box in box_count():
		for slot in _boxes.size():
			var stored := _boxes.at(box, slot)
			if stored != null:
				block.call(_view(stored))


## Adds a box named `name` after the last (`add_box`).
func add_box(name: Variant = "") -> void:
	if _boxes != null:
		_boxes.add_box(str(name))


## Removes box `index` (`delete_box`): only an empty one, not the last.
# Better than the reference: its own removes a box with its Pokémon.
func delete_box(index: int) -> bool:
	return _boxes != null and _boxes.remove_box(index)


## Box `index` wrapped within the boxes, as the reference's; -1 without
## them.
func _box(index: int) -> int:
	var count := box_count()
	return posmod(index, count) if count > 0 else -1


func _view(pokemon: WgPokemon) -> _StudioPokemon:
	return _StudioPokemon.new(pokemon, _texts.get_ref()) if pokemon != null else null
