# Studio's script API: each public method is a command Studio's scripts call.
## Studio's words for events' scripts that switch protagonists (feature
## 50): what Studio's scripts call, on the engine's `protagonists`. A name
## is any value (Studio's scripts use texts and numbers), kept as a text;
## none (`null`) is the one unnamed place. And the word that plays a video
## (feature 51, `play_movie`). The first of Studio's words: the script
## context extends it, through the screens' words. The Studio layer's;
## nothing of the engine depends on it.
extends WgScriptContext

## The protagonist played (`Current_Player_ID`), which Studio's bindings
## make the protagonists' `current_value`.
const CURRENT_PLAYER := &"variable_51"


## Sets the parts aside under `from`, then takes back those set aside
## under `to` (a part never set aside stays new). `options`, the
## reference's keyword arguments, each true unless given false:
## `switch_bag`, `switch_party`, `switch_trainer`, `switch_appearance`,
## `switch_money`, `switch_pokedex`.
func switch_player(from: Variant, to: Variant, options := {}) -> void:
	var parts := _parts(options)
	if protagonists == null or parts.is_empty():
		return
	protagonists.set_aside(_key(from), parts)
	protagonists.take_back(_key(to), parts)


## Switches from the one played (variable 51; at 0 or unset, 1, as the
## reference counts it) to `to`, which is played from then; nothing if `to`
## is played already. `options` as `switch_player()`'s.
func switch_player_safe(to: Variant, options := {}) -> void:
	var parts := _parts(options)
	if protagonists == null or parts.is_empty():
		return
	var played: Variant = value(CURRENT_PLAYER)
	if (played is int or played is float) and played < 1:
		set_value(CURRENT_PLAYER, 1)
	if protagonists.switch_to(_key(to), parts) and protagonists.current_value == CURRENT_PLAYER:
		# The value as the script gave it: a number stays one.
		set_value(CURRENT_PLAYER, to)


## Takes the party's Pokémon at `indexes` away, kept under `id_storage`
## unless `no_save`.
func steal_pokemon(indexes: Array, id_storage: Variant = null, no_save := false) -> void:
	if protagonists != null:
		protagonists.take_pokemon(indexes, _key(id_storage), not no_save)


## Gives back the Pokémon kept under `id_storage`: the party, else the PC.
func retrieve_stolen_pokemon(id_storage: Variant = null) -> void:
	if protagonists != null:
		protagonists.give_back_pokemon(_key(id_storage))


## Studio's other spelling of `retrieve_stolen_pokemon`.
func retreive_stolen_pokemon(id_storage: Variant = null) -> void:
	retrieve_stolen_pokemon(id_storage)


func empty_and_save_bag(id_storage: Variant = null) -> void:
	_set_aside(id_storage, WgProtagonistsService.BAG)


func retrieve_saved_bag(id_storage: Variant = null) -> void:
	_take_back(id_storage, WgProtagonistsService.BAG)


func empty_and_save_party(id_storage: Variant = null) -> void:
	_set_aside(id_storage, WgProtagonistsService.PARTY)


## The party kept under `id_storage`; the one there goes to the PC.
func retrieve_saved_party(id_storage: Variant = null) -> void:
	_take_back(id_storage, WgProtagonistsService.PARTY)


## Studio's other spelling of `retrieve_saved_party`.
func retreive_saved_party(id_storage: Variant = null) -> void:
	retrieve_saved_party(id_storage)


func empty_and_save_trainer(id_storage: Variant = null) -> void:
	_set_aside(id_storage, WgProtagonistsService.TRAINER)


func retrieve_saved_trainer(id_storage: Variant = null) -> void:
	_take_back(id_storage, WgProtagonistsService.TRAINER)


func empty_and_save_pokedex(id_storage: Variant = null) -> void:
	_set_aside(id_storage, WgProtagonistsService.POKEDEX)


func retrieve_saved_pokedex(id_storage: Variant = null) -> void:
	_take_back(id_storage, WgProtagonistsService.POKEDEX)


func empty_and_save_money(id_storage: Variant = null) -> void:
	_set_aside(id_storage, WgProtagonistsService.MONEY)


func retrieve_saved_money(id_storage: Variant = null) -> void:
	_take_back(id_storage, WgProtagonistsService.MONEY)


func empty_and_save_appearance(id_storage: Variant = null) -> void:
	_set_aside(id_storage, WgProtagonistsService.LOOK)


func retrieve_saved_appearance(id_storage: Variant = null) -> void:
	_take_back(id_storage, WgProtagonistsService.LOOK)


func _set_aside(id_storage: Variant, part: StringName) -> void:
	if protagonists != null:
		protagonists.set_aside(_key(id_storage), [part])


func _take_back(id_storage: Variant, part: StringName) -> void:
	if protagonists != null:
		protagonists.take_back(_key(id_storage), [part])


## The engine's parts the options leave on, in the reference's order.
static func _parts(options: Dictionary) -> Array[StringName]:
	var flags := {
		"switch_bag": WgProtagonistsService.BAG,
		"switch_party": WgProtagonistsService.PARTY,
		"switch_trainer": WgProtagonistsService.TRAINER,
		"switch_appearance": WgProtagonistsService.LOOK,
		"switch_money": WgProtagonistsService.MONEY,
		"switch_pokedex": WgProtagonistsService.POKEDEX,
	}
	var chosen: Array[StringName] = []
	for flag: String in flags:
		if options.get(flag, true):
			chosen.append(flags[flag])
	return chosen


## A name as the engine keeps it: a text; none, the unnamed place.
static func _key(id_storage: Variant) -> String:
	if id_storage == null:
		return ""
	if id_storage is float and is_equal_approx(id_storage, roundf(id_storage)):
		return str(int(id_storage))
	return str(id_storage)


## Plays the video `filename`, its path from the Studio project's folder
## (`wildgrass/paths/studio`), as the reference's; `aliased`: drawn
## without smoothing; `skip_delay`: seconds before a key stops it, never
## by default. Waits until it closes. Godot plays Ogg Theora (`.ogv`); a
## video of another format plays nothing, logged, unless an addon reads it.
func play_movie(filename: String, aliased := false, skip_delay := INF) -> void:
	var events := _events()
	var screens := events.walkers.screens if events != null and events.walkers != null else null
	if screens == null:
		_unsupported("a video (no screens)")
		return
	var args := {
		"video": filename,
		"folder": &"studio",
		"skip_after": skip_delay if is_finite(skip_delay) else WgVideoScreen.NEVER,
		"pixelated": aliased,
	}
	var screen := screens.open(&"video", args)
	if screen != null and not screen.is_closed():
		await screen.closed
