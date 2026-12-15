## What can differ from one form of a species to the next: its size, types,
## stats, breeding, abilities, evolutions, moves, pictures and cry.
class_name WgSpeciesForm
extends Resource

const _WavDecoder := preload("res://addons/wildgrass/audio/wav_decoder.gd")

## The picture kinds; each has `_shiny`, `_female` and `_shiny_female`
## variants. An egg's icon and front picture (feature 30), one each.
const KINDS: Array[StringName] = [
	&"icon", &"front", &"back", &"footprint", &"character", &"egg_icon", &"egg_front"
]

## Its number: 0, 1…
@export var form := 0
## Empty: the species'.
@export var name := ""
## Empty: the species'.
@export_multiline var description := ""
## In metres.
@export var height := 0.0
## In kilograms.
@export var weight := 0.0
## One or two type ids.
@export var types: Array[StringName] = []
## `{hp, attack, defense, special_attack, special_defense, speed}`.
@export var base_stats: Dictionary[StringName, int] = {}
## The effort it gives, as `base_stats`.
@export var effort: Dictionary[StringName, int] = {}
@export var catch_rate := 0
@export var base_experience := 0
## The experience curve's number, 0 to 5.
@export var growth_rate := 0
@export var base_friendship := 0
## Percent of females; -1: no gender.
@export var female_rate := 50.0
@export var egg_groups: Array[int] = []
@export var hatch_steps := 0
## The species and form its eggs hatch into.
@export var baby: StringName = &""
@export var baby_form := 0
## `[{item, chance}]`, held in the wild.
@export var held_items: Array[Dictionary] = []
## Ability ids: two, then the hidden one.
@export var abilities: Array[StringName] = []
## `[{species, form, conditions: [{type, value}]}]`.
@export var evolutions: Array[Dictionary] = []
## `[{move, how, level}]`: `how` is `level`, `tm`, `tutor`, `egg` or
## `evolution`.
@export var moves: Array[Dictionary] = []
## `{kind: Texture2D or path}`, the kinds of `KINDS` and their variants; and
## `cry`: an `AudioStream` or a path.
@export var pictures: Dictionary[StringName, Variant] = {}
## The front picture's lift, in pixels.
@export var front_offset_y := 0
## Called with the path of a picture or a cry that is missing.
var on_missing := Callable()

## The pictures asked of a fetcher and not given yet, by key.
var _fetching: Dictionary[StringName, bool] = {}


## The moves it learns by level at `level` exactly, in its order (feature
## 29).
func moves_at(level: int) -> Array[StringName]:
	var found: Array[StringName] = []
	for move: Dictionary in moves:
		if (
			move.get("how") == &"level"
			and int(move.get("level", 0)) == level
			and not move["move"] in found
		):
			found.append(move["move"])
	return found


## The moves it learns by evolving into it, in its order.
func evolution_moves() -> Array[StringName]:
	var found: Array[StringName] = []
	for move: Dictionary in moves:
		if move.get("how") == &"evolution" and not move["move"] in found:
			found.append(move["move"])
	return found


## True if it learns `move` in one of the ways `hows` (`level`, `tm`,
## `tutor`, `evolution`, `egg`); with none given, in any but from an egg,
## as Studio's `can_learn?` reads its moves.
func learns(move: StringName, hows: Array[StringName] = []) -> bool:
	return move in learnable(hows)


## The moves it learns in one of the ways `hows` (with none given, in any
## but from an egg), each once, in its order; by level, only those at
## `up_to_level` or below.
func learnable(hows: Array[StringName] = [], up_to_level: float = INF) -> Array[StringName]:
	var found: Array[StringName] = []
	for each: Dictionary in moves:
		var how: StringName = each.get("how", &"")
		if (how not in hows) if not hows.is_empty() else (how == &"egg"):
			continue
		if how == &"level" and int(each.get("level", 0)) > up_to_level:
			continue
		var move := StringName(str(each.get("move", "")))
		if move not in found:
			found.append(move)
	return found


## The picture of `kind` asked, else without `_female`, else without
## `_shiny`, else the plain one; null if none. A path is loaded the first
## time it shows.
func picture(kind: StringName, shiny := false, female := false) -> Texture2D:
	for key in _picture_keys(kind, shiny, female):
		var found := _loaded(key) as Texture2D
		if found != null:
			return found
	return null


## Asks `fetcher` (`Wildgrass.data.fetch()`: a path and what to call with
## the file read) for the picture `picture()` would show, so that it is
## there when it does: unless it is loaded, asked already, or not a path.
func fetch_picture(kind: StringName, shiny: bool, female: bool, fetcher: Callable) -> void:
	for key in _picture_keys(kind, shiny, female):
		if not pictures.has(key):
			continue
		var held: Variant = pictures[key]
		if held is Resource or _fetching.has(key) or not fetcher.is_valid():
			return
		var path := str(held)
		if fetcher.call(path, _fetched.bind(key, path)):
			_fetching[key] = true
		return


## True while the picture `picture()` would show is read in Godot's
## threads (`fetch_picture()`): `picture()` would read it again, at once.
func is_fetching(kind: StringName, shiny := false, female := false) -> bool:
	for key in _picture_keys(kind, shiny, female):
		if pictures.has(key):
			return _fetching.has(key)
	return false


## True if a picture of `kind` is given and there: a texture, or a file
## that exists. Nothing is loaded.
func has_picture(kind: StringName) -> bool:
	if not pictures.has(kind):
		return false
	var held: Variant = pictures[kind]
	if held is Resource:
		return true
	var path := str(held)
	return not path.is_empty() and (ResourceLoader.exists(path) or FileAccess.file_exists(path))


## Its cry; null if none.
func cry() -> AudioStream:
	return _loaded(&"cry") as AudioStream


## What `pictures[key]` holds, its path loaded once; a missing file is
## reported and forgotten.
func _loaded(key: StringName) -> Resource:
	if not pictures.has(key):
		return null
	var held: Variant = pictures[key]
	if held is Resource:
		return held
	var path := str(held)
	var found := _load(path)
	if found == null:
		pictures.erase(key)
		if on_missing.is_valid():
			on_missing.call(path)
		return null
	pictures[key] = found
	return found


## The keys `picture()` looks for, in order: with `_shiny_female`,
## `_shiny`, `_female` as asked, then plain.
func _picture_keys(kind: StringName, shiny: bool, female: bool) -> Array[StringName]:
	var names: Array[StringName] = []
	if shiny and female:
		names.append(StringName("%s_shiny_female" % kind))
	if shiny:
		names.append(StringName("%s_shiny" % kind))
	if female:
		names.append(StringName("%s_female" % kind))
	names.append(kind)
	return names


## Keeps a picture fetched, unless its key holds something else now; one
## the threads could not read is read at once, reported and forgotten if it
## still cannot be, never asked again.
func _fetched(read: Resource, key: StringName, path: String) -> void:
	_fetching.erase(key)
	if str(pictures.get(key, "")) != path:
		return
	if read != null:
		pictures[key] = read
	else:
		_loaded(key)


static func _load(path: String) -> Resource:
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		return load(path)
	if not FileAccess.file_exists(path):
		return null
	match path.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"wav":
			return _WavDecoder.load_stream(path)
	var image := Image.load_from_file(path)
	return ImageTexture.create_from_image(image) if image != null else null
