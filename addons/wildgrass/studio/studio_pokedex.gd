# gdlint: disable=max-public-methods
# Studio's `$pokedex` API: each public method is a word Studio's scripts call.
## The Pokédex as Studio's scripts call it (`$pokedex`): a species marked
## seen or asked whether caught, the Pokédex shown (`variant`) and the player's (`seen_variants`),
## the species seen counted. A species is its symbol. The Studio layer's;
## nothing of the engine depends on it.
extends RefCounted

## While off, the Pokédex marks nothing a script does not force (Studio's
## switch 100).
const ENABLED_FLAG := &"switch_100"
## While on, every species is open to the Pokédex (Studio's switch 99).
const NATIONAL_FLAG := &"switch_99"

## The Pokédex shown; set to one the player lacks, it is theirs, last. An
## unknown one changes nothing.
var variant: StringName:
	get:
		return _pokedex.dex
	set(value):
		_pokedex.add_dex(value)
		_pokedex.dex = value
## The player's Pokédexes, in order (a copy).
var seen_variants: Array[StringName]:
	get:
		return _pokedex.dexes
## Every species open to the Pokédex (`national?`, Studio's switch 99);
## set on, the national Pokédex is the player's and shown; off, it is taken
## from them, their first shown (a Pokédex they lack is never shown).
var national: bool:
	get:
		return _story.has(NATIONAL_FLAG)
	set(value):
		if value:
			_story.set_flag(NATIONAL_FLAG)
			variant = &"national"
			return
		_story.clear_flag(NATIONAL_FLAG)
		_pokedex.remove_dex(&"national")

var _pokedex: WgPokedexService
var _story: WgStoryService


func _init(pokedex: WgPokedexService, story: WgStoryService) -> void:
	_pokedex = pokedex
	_story = story


## Marks form `form` of species `id` seen. Unless `forced`, only while the
## Pokédex is on, and for a species of the Pokédex shown or with switch 99.
func mark_seen(id: StringName, form := 0, forced := false) -> void:
	if not forced and (not enabled() or not creature_unlocked(id)):
		return
	_pokedex.see(id, form)


## Marks form `form` of species `id` caught, so seen (`mark_captured`), for
## a species of the Pokédex shown or with switch 99, the Pokédex on or off.
func mark_captured(id: StringName, form := 0) -> void:
	if creature_unlocked(id):
		_pokedex.catch(id, form)


## Form `form` of species `id` as never seen nor caught, every form with -1
## (`unmark_seen`).
func unmark_seen(id: StringName, form := -1) -> void:
	_pokedex.unsee(id, form)


## Form `form` of species `id` as never caught, still seen, every form with
## -1 (`unmark_captured`).
func unmark_captured(id: StringName, form := -1) -> void:
	_pokedex.uncatch(id, form)


## True if species `id` is open to the Pokédex: switch 99, or in the one
## shown (`creature_unlocked?`).
func creature_unlocked(id: StringName) -> bool:
	if _story.has(NATIONAL_FLAG) or _pokedex.dex == &"national":
		return true
	var shown := _pokedex.find(_pokedex.dex)
	return shown != null and shown.has(id)


## The Pokédex marks what it sees (Studio's switch 100): `enable`,
## `disable`, `enabled?`.
func enable() -> void:
	_story.set_flag(ENABLED_FLAG)


func disable() -> void:
	_story.clear_flag(ENABLED_FLAG)


func enabled() -> bool:
	return _story.has(ENABLED_FLAG)


## True if species `id` was seen (`creature_seen?`, `has_seen?`); with
## `form`, that form.
func has_seen(id: StringName, form := -1) -> bool:
	return _pokedex.is_seen(id, form)


func has_captured(id: StringName, form := -1) -> bool:
	return creature_caught(id, form)


## The forms of species `id` seen, one bit each (`form_seen`, `get_forms`):
## forms 0 and 2, 5.
func form_seen(id: StringName) -> int:
	return _bits(_pokedex.forms_seen(id))


func get_forms(id: StringName) -> int:
	return form_seen(id)


func form_caught(id: StringName) -> int:
	return _bits(_pokedex.forms_caught(id))


## Takes Pokédex `id` from the player (`seen_variants.delete(id)`); their
## last one stays.
func delete_seen_variant(id: StringName) -> void:
	_pokedex.remove_dex(id)


## True if species `id` was caught (`creature_caught?`); with `form`, that
## form.
func creature_caught(id: StringName, form := -1) -> bool:
	return _pokedex.is_caught(id, form)


## How many of species `id` were defeated (`creature_fought`).
func creature_fought(id: StringName) -> int:
	return _pokedex.defeated(id)


## Sets how many of species `id` were defeated, while the Pokédex is on
## (`set_creature_fought`).
func set_creature_fought(id: StringName, count: int) -> void:
	if enabled():
		_pokedex.set_defeated(id, count)


## One more of species `id` defeated, while the Pokédex is on
## (`increase_creature_fought`, `pokemon_fought_inc`).
func increase_creature_fought(id: StringName) -> void:
	set_creature_fought(id, creature_fought(id) + 1)


func pokemon_fought_inc(id: StringName) -> void:
	increase_creature_fought(id)


## One more of species `id` caught, while the Pokédex is on
## (`increase_creature_caught_count`, `pokemon_captured_inc`).
func increase_creature_caught_count(id: StringName) -> void:
	if enabled():
		_pokedex.count_caught(id)


func pokemon_captured_inc(id: StringName) -> void:
	increase_creature_caught_count(id)


## How many of species `id` were caught (`creature_caught_count`).
func creature_caught_count(id: StringName) -> int:
	return _pokedex.times_caught(id)


## Sets how many of species `id` were caught (`set_creature_caught_count`).
func set_creature_caught_count(id: StringName, count: int) -> void:
	_pokedex.set_times_caught(id, count)


## How many species were seen, in any Pokédex (`creature_seen`,
## `pokemon_seen`).
func pokemon_seen() -> int:
	return _pokedex.seen_count(&"national")


## How many species were caught, in any Pokédex (`creature_caught`,
## `pokemon_captured`).
func pokemon_captured() -> int:
	return _pokedex.caught_count(&"national")


## How many species of Pokédex `dex` (empty: the one shown) were seen
## (`variant_creature_seen`); an unknown one counts none.
func variant_creature_seen(dex: StringName = &"") -> int:
	return _pokedex.seen_count(dex if not dex.is_empty() else _pokedex.dex)


func variant_creature_caught(dex: StringName = &"") -> int:
	return _pokedex.caught_count(dex if not dex.is_empty() else _pokedex.dex)


## `forms` as one bit each.
static func _bits(forms: Array[int]) -> int:
	var bits := 0
	for form in forms:
		bits |= 1 << form
	return bits
