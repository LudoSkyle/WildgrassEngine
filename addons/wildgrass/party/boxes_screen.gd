## The PC's box screen (feature 37), as the reference's: a box of
## `Wildgrass.boxes` on the left, its name above it, the party's places on
## the right in two staggered columns. Its places are made once, as it
## opens; a box shown, a Pokémon moved, only fills them again.
##
## Inside the box, left and right step, past an edge into the party's
## nearer column; down wraps to the top row; up from the top row goes to the
## box's name. On the name, left and right change the box shown (the
## current box, wrapping) and confirm asks what to do with the box. In the
## party, up and down wrap; sideways goes back to the box's row. No key
## repeats. Cancel stops a move, else closes.
##
## Confirm on a Pokémon asks what to do with it, in the message box: move
## it (the next confirm swaps it with the place under the cursor, refused if
## the party would lose its last able Pokémon), see its summary, give it an
## item, take its own, or, in a box while the party has an able one,
## release it. On the box's name: name it, choose its wallpaper (left and
## right show them, confirm keeps one, cancel the one it had), add a box,
## sort this box or all, remove it while it is empty and not the last.
##
## `Wildgrass.screens.open(&"boxes")`. The audio roles `pc_on` and `pc_off`
## play as it opens and closes. The engine's scene uses Godot's default
## theme; a game points `wildgrass/screens/boxes` to its own.
class_name WgBoxesScreen
extends WgScreen

## Where the cursor stands: a box's place, the box's name, a party's place.
enum Zone { BOX, NAME, PARTY }
## What the screen does: looking, moving a Pokémon, choosing a wallpaper.
enum Step { NORMAL, MOVE, WALLPAPER }

@export_group("Nodes")
## The `Control` the box's places go in.
@export var box_places: NodePath = ^"Box/Places"
## The `Label` of the box's name.
@export var box_name: NodePath = ^"Box/Name"
## The `ColorRect` colored as the box's wallpaper.
@export var wallpaper: NodePath = ^"Box/Wallpaper"
## The `Control` the party's places go in.
@export var party_places: NodePath = ^"Party"
## Put over the place under the cursor, or the box's name.
@export var cursor: NodePath = ^"Cursor"
## The `Label` that says what the player is asked; hidden when nothing is.
@export var prompt: NodePath = ^"Prompt"
## The `Label` of the keys and what they do.
@export var keys: NodePath = ^"Keys"
## A place: a `WgBoxPlace`.
@export var place_scene: PackedScene = preload("res://addons/wildgrass/party/box_place.tscn")

@export_group("Layout")
## A box's places in a row: the reference's 6.
@export var columns := 6
## From one box's place to the next, across and down.
@export var place_step := Vector2(26, 26)
## Where each party's place stands, in order: two staggered columns.
@export var party_positions: Array[Vector2] = [
	Vector2(0, 0), Vector2(28, 10), Vector2(0, 34), Vector2(28, 44), Vector2(0, 68), Vector2(28, 78)
]
## The box's backdrop for each wallpaper, from 1, wrapping past the last.
@export var wallpaper_colors: Array[Color] = [
	Color(0.25, 0.45, 0.3), Color(0.45, 0.35, 0.2), Color(0.25, 0.35, 0.55), Color(0.5, 0.3, 0.45)
]

@export_group("Texts")
## Asked with a Pokémon's choices; `{pokemon}` is its name.
@export_multiline var selected_text := "wg.pc.selected"
@export var move_choice := "wg.party.move"
@export var summary_choice := "wg.party.summary"
@export var give_choice := "wg.party.give"
@export var take_choice := "wg.party.take"
@export var release_choice := "wg.pc.release"
## `{pokemon}`.
@export_multiline var move_where_text := "wg.pc.move_where"
@export_multiline var keep_healthy_text := "wg.pc.keep_healthy"
## `{pokemon}`, each.
@export_multiline var release_text := "wg.pc.release_ask"
@export_multiline var released_text := "wg.pc.released"
@export_multiline var bye_text := "wg.pc.bye"
## `{pokemon}`, `{item}`; `{item2}` given in place of `{item}`.
@export_multiline var given_text := "wg.party.given"
@export_multiline var swapped_text := "wg.party.swapped_item"
@export_multiline var taken_text := "wg.party.taken"
@export_multiline var egg_text := "wg.party.egg_holds_nothing"
## Asked with the box's choices; `{box}` is its name.
@export_multiline var box_text := "wg.pc.box_options"
@export var name_choice := "wg.pc.name"
@export var wallpaper_choice := "wg.pc.wallpaper"
@export var add_choice := "wg.pc.add_box"
@export var sort_choice := "wg.pc.sort_box"
@export var sort_all_choice := "wg.pc.sort_all"
@export var remove_choice := "wg.pc.remove_box"
## The naming screen's phrase, naming a box or a new one.
@export var name_phrase := "wg.pc.name_phrase"
## `{box}`, each.
@export_multiline var wallpaper_text := "wg.pc.wallpaper_ask"
@export_multiline var remove_text := "wg.pc.remove_ask"
@export var keys_text := "wg.pc.keys"
## The keys while a Pokémon is moved or a wallpaper chosen.
@export var moving_keys_text := "wg.pc.keys_moving"

var party: WgPartyService
var boxes: WgBoxesService
var bag: WgBagService
var dialogue: WgDialogueService
var texts: WgTextsService
var items: WgItemsService
## The audio service (`Wildgrass.audio`): any object answering it.
var audio: WgAudioService
var screens: WgScreensService
## The box shown: the current box.
var box := 0
var zone := Zone.BOX
## The place under the cursor, in its zone.
var index := 0
var step := Step.NORMAL

var _box_places: Array[WgBoxPlace] = []
var _party_places: Array[WgBoxPlace] = []
## The Pokémon being moved: its zone, box and place; `_picked_slot` -1: none.
var _picked_zone := Zone.BOX
var _picked_box := 0
var _picked_slot := -1
## The box's place at the end of the row the cursor left the box from: the
## way back from the party.
var _row_end := 0
## The column the cursor left the box's top row from, for the box's name.
var _name_column := 0
## The wallpaper the box had while one is chosen.
var _wallpaper_was := 0
var _busy := false


func _on_open(_args: Dictionary) -> void:
	party = services.party
	boxes = services.boxes
	bag = services.bag
	dialogue = services.dialogue
	texts = services.texts
	items = services.items
	audio = services.audio
	screens = services.screens
	if party == null or boxes == null or dialogue == null or texts == null:
		push_error("boxes screen: no party, boxes, dialogue or texts service")
		close()
		return
	if _box_places.is_empty():
		_build()
	box = clampi(boxes.current, 0, boxes.count() - 1)
	zone = Zone.BOX
	index = 0
	_row_end = columns - 1
	party.changed.connect(_fill)
	boxes.changed.connect(_fill)
	_fill()
	_reset()
	if audio != null:
		audio.play(&"pc_on")


func _on_close() -> void:
	if party != null and party.changed.is_connected(_fill):
		party.changed.disconnect(_fill)
	if boxes != null and boxes.changed.is_connected(_fill):
		boxes.changed.disconnect(_fill)
	if audio != null and boxes != null:
		audio.play(&"pc_off")


func _repeats(_key: String) -> bool:
	return false


func _on_input(event: InputEvent) -> bool:
	if _busy:
		return true
	if step == Step.WALLPAPER:
		return _choose_wallpaper(event)
	if dialogue.is_action(event, "cancel"):
		_back()
	elif dialogue.is_action(event, "confirm"):
		_confirm()
	elif dialogue.is_action(event, "up"):
		_up()
	elif dialogue.is_action(event, "down"):
		_down()
	elif dialogue.is_action(event, "left"):
		_left()
	elif dialogue.is_action(event, "right"):
		_right()
	else:
		return false
	_show_cursor()
	return true


## The Pokémon under the cursor; null on the box's name or an empty place.
func pokemon_under_cursor() -> WgPokemon:
	return _at(zone, box, index)


## The box's places, then the party's: made once.
func _build() -> void:
	var holder := get_node_or_null(box_places)
	for slot in boxes.size():
		var place := place_scene.instantiate() as WgBoxPlace
		place.position = Vector2(slot % columns, slot / columns) * place_step
		(holder if holder != null else self).add_child(place)
		_box_places.append(place)
	holder = get_node_or_null(party_places)
	for slot in party.config().size:
		var place := place_scene.instantiate() as WgBoxPlace
		if slot < party_positions.size():
			place.position = party_positions[slot]
		(holder if holder != null else self).add_child(place)
		_party_places.append(place)


## Fills the places with the box shown and the party, as they are now.
func _fill() -> void:
	for slot in _box_places.size():
		_box_places[slot].show_pokemon(boxes.at(box, slot))
		_box_places[slot].picked = _is_picked(Zone.BOX, slot)
	for slot in _party_places.size():
		_party_places[slot].show_pokemon(party.at(slot))
		_party_places[slot].picked = _is_picked(Zone.PARTY, slot)
	_set_label(box_name, boxes.name(box))
	_show_wallpaper(boxes.wallpaper(box))


## Shows wallpaper `number`, from 1: the box's backdrop colored. A look
## draws its own.
func _show_wallpaper(number: int) -> void:
	var backdrop := get_node_or_null(wallpaper) as ColorRect
	if backdrop != null and not wallpaper_colors.is_empty():
		backdrop.color = wallpaper_colors[(maxi(number, 1) - 1) % wallpaper_colors.size()]


func _is_picked(where: Zone, slot: int) -> bool:
	return (
		_picked_slot == slot
		and _picked_zone == where
		and (where == Zone.PARTY or _picked_box == box)
	)


func _at(where: Zone, in_box: int, slot: int) -> WgPokemon:
	match where:
		Zone.BOX:
			return boxes.at(in_box, slot)
		Zone.PARTY:
			return party.at(slot)
	return null


func _up() -> void:
	match zone:
		Zone.BOX:
			if index < columns:
				_name_column = index
				zone = Zone.NAME
			else:
				index -= columns
		Zone.NAME:
			zone = Zone.BOX
			index = _name_column + (_rows() - 1) * columns
		Zone.PARTY:
			index = wrapi(index - 2, 0, _party_places.size())


func _down() -> void:
	match zone:
		Zone.BOX:
			index = index + columns if index + columns < boxes.size() else index % columns
		Zone.NAME:
			zone = Zone.BOX
			index = _name_column
		Zone.PARTY:
			index = wrapi(index + 2, 0, _party_places.size())


func _left() -> void:
	match zone:
		Zone.BOX:
			if index % columns == 0:
				_row_end = index + columns - 1
				zone = Zone.PARTY
				index = _party_row(index) * 2 + 1
			else:
				index -= 1
		Zone.NAME:
			_show_box(box - 1)
		Zone.PARTY:
			if index % 2 == 0:
				zone = Zone.BOX
				index = _row_end
			else:
				index -= 1


func _right() -> void:
	match zone:
		Zone.BOX:
			if index % columns == columns - 1:
				_row_end = index
				zone = Zone.PARTY
				index = _party_row(index) * 2
			else:
				index += 1
		Zone.NAME:
			_show_box(box + 1)
		Zone.PARTY:
			if index % 2 == 1:
				zone = Zone.BOX
				index = _row_end - (columns - 1)
			else:
				index += 1


func _rows() -> int:
	return ceili(float(boxes.size()) / columns)


## The party's row facing the box's place `slot`: its row's middle over
## the party's rows, as the reference's.
func _party_row(slot: int) -> int:
	var party_rows := ceili(_party_places.size() / 2.0)
	return floori((slot / columns + 0.5) * party_rows / _rows())


## Shows box `shown`, wrapping: the current box now.
func _show_box(shown: int) -> void:
	box = wrapi(shown, 0, boxes.count())
	boxes.current = box
	_fill()


func _back() -> void:
	if step == Step.MOVE:
		_reset()
		_fill()
		return
	take_quietly()
	close()


func _confirm() -> void:
	if zone == Zone.NAME:
		_busy = true
		await _box_options()
		_busy = false
		return
	if step == Step.MOVE:
		_busy = true
		await _lay_down()
		_busy = false
		return
	if pokemon_under_cursor() == null:
		_buzz()
		return
	_busy = true
	await _ask_what()
	_busy = false


## Asks what to do with the Pokémon under the cursor, and does it.
func _ask_what() -> void:
	var pokemon := pokemon_under_cursor()
	var choices: Array = [move_choice]
	var acts: Array[Callable] = [_pick]
	if screens != null and not screens.scene_path(&"summary").is_empty():
		choices.append(summary_choice)
		acts.append(_summary)
	choices.append(give_choice)
	acts.append(_give)
	if not pokemon.held_item.is_empty():
		choices.append(take_choice)
		acts.append(_take)
	if zone == Zone.BOX and party.alive_count() > 0:
		choices.append(release_choice)
		acts.append(_release)
	var picked := await _choose(
		selected_text, choices, {"pokemon": pokemon.display_name()}, choices.size()
	)
	if picked >= 0 and picked < acts.size():
		await acts[picked].call()


## Lifts the Pokémon under the cursor: the next confirm lays it down.
func _pick() -> void:
	_picked_zone = zone
	_picked_box = box
	_picked_slot = index
	step = Step.MOVE
	_ask(move_where_text, {"pokemon": texts.label(pokemon_under_cursor().display_name())})
	_set_label(keys, texts.label(moving_keys_text))
	_fill()


## Lays the Pokémon lifted down under the cursor, swapped with the one
## there; on its own place, put back. Refused, said, the move going on, if
## the party would be left empty or lose its last able Pokémon.
func _lay_down() -> void:
	var lifted := _at(_picked_zone, _picked_box, _picked_slot)
	var under := pokemon_under_cursor()
	var after := _party_after(lifted, under)
	if after.is_empty() or (party.alive_count() > 0 and _able(after) == 0):
		await dialogue.say(keep_healthy_text)
		return
	_apply(lifted, under)
	_reset()
	_fill()


## Who is in the party once the Pokémon lifted is laid down under the
## cursor: between a box and the party, the one leaving the party is out,
## the one coming in is in.
func _party_after(lifted: WgPokemon, under: WgPokemon) -> Array[WgPokemon]:
	var after := party.all()
	if (_picked_zone == Zone.PARTY) != (zone == Zone.PARTY):
		var from_party := _picked_zone == Zone.PARTY
		after.erase(lifted if from_party else under)
		var coming := under if from_party else lifted
		if coming != null:
			after.append(coming)
	return after


func _able(among: Array[WgPokemon]) -> int:
	return among.filter(func(pokemon: WgPokemon) -> bool: return pokemon.is_alive()).size()


## Moves the Pokémon lifted under the cursor, as `_party_after()` plans it:
## a Pokémon laid in a box healed (`Wildgrass.boxes.put()`).
func _apply(lifted: WgPokemon, under: WgPokemon) -> void:
	if _picked_zone == Zone.BOX and zone == Zone.BOX:
		boxes.swap(_picked_box, _picked_slot, box, index)
	elif _picked_zone == Zone.PARTY and zone == Zone.PARTY:
		if under != null:
			party.swap(_picked_slot, index)
		else:
			party.remove(_picked_slot)
			party.put(party.size(), lifted)
	elif _picked_zone == Zone.PARTY:
		if under != null:
			boxes.take(box, index)
			party.put(_picked_slot, under)
		else:
			party.remove(_picked_slot)
		boxes.put(box, index, lifted)
	else:
		boxes.take(_picked_box, _picked_slot)
		if under != null:
			party.put(index, lifted)
			boxes.put(_picked_box, _picked_slot, under)
		else:
			party.put(party.size(), lifted)


func _summary() -> void:
	var list: Array[WgPokemon] = party.all()
	if zone == Zone.BOX:
		list.clear()
		for slot in boxes.size():
			if boxes.at(box, slot) != null:
				list.append(boxes.at(box, slot))
	var opened := screens.open(&"summary", {"pokemon": pokemon_under_cursor(), "list": list})
	if opened != null and not opened.is_closed():
		await opened.closed
	_fill()


## Gives the Pokémon an item chosen in the bag, the one it held back in
## the bag; an egg holds nothing.
func _give() -> void:
	var pokemon := pokemon_under_cursor()
	if pokemon.is_egg():
		await dialogue.say(egg_text)
		return
	if bag == null or screens == null:
		return
	var opened := (
		screens.open(&"bag", {"mode": &"hold", "pockets": party.config().hold_pockets})
		as WgBagScreen
	)
	if opened == null:
		return
	if not opened.is_closed():
		await opened.closed
	var given := opened.result
	var held := pokemon.held_item
	if given.is_empty() or given == held or not bag.remove(given, 1):
		return
	pokemon.held_item = given
	_fill()
	var values := {"pokemon": pokemon.display_name(), "item": _item_name(given)}
	if not held.is_empty():
		bag.add(held, 1)
		values = {
			"pokemon": pokemon.display_name(), "item": _item_name(held), "item2": _item_name(given)
		}
	await dialogue.say(swapped_text if not held.is_empty() else given_text, {"values": values})


## Puts the Pokémon's item back in the bag.
func _take() -> void:
	var pokemon := pokemon_under_cursor()
	var held := pokemon.held_item
	if bag == null or not bag.add(held, 1):
		_buzz()
		return
	pokemon.held_item = &""
	_fill()
	await dialogue.say(
		taken_text, {"values": {"pokemon": pokemon.display_name(), "item": _item_name(held)}}
	)


## Releases the box's Pokémon under the cursor, asked first; its item goes
## with it, as the reference's.
func _release() -> void:
	var values := {"values": {"pokemon": pokemon_under_cursor().display_name()}}
	if not await dialogue.confirm(release_text, values):
		return
	await dialogue.say(released_text, values)
	boxes.take(box, index)
	await dialogue.say(bye_text, values)


## Asks what to do with the box shown, and does it. A Pokémon being moved
## is put back first.
func _box_options() -> void:
	if step == Step.MOVE:
		_reset()
		_fill()
	var choices: Array = [name_choice, wallpaper_choice, add_choice, sort_choice, sort_all_choice]
	var acts: Array[Callable] = [_rename, _start_wallpaper, _add_box, _sort, boxes.sort_all]
	if boxes.filled(box) == 0 and boxes.count() > 1:
		choices.append(remove_choice)
		acts.append(_remove_box)
	var picked := await _choose(box_text, choices, {"box": boxes.name(box)}, choices.size())
	if picked >= 0 and picked < acts.size():
		await acts[picked].call()


## Names the box shown on the naming screen; left as it was shown, it
## keeps its name (a key, said in the language played).
func _rename() -> void:
	var shown := boxes.name(box)
	var given := await _ask_name(shown)
	if given != shown and not given.is_empty():
		boxes.rename(box, given)


## Adds a box after the last, named on the naming screen, and shows it.
func _add_box() -> void:
	var shown := boxes.name(boxes.count())
	var given := await _ask_name(shown)
	_show_box(boxes.add_box(given if given != shown else ""))


## The name typed on the naming screen, from `shown`; `shown` without one.
func _ask_name(shown: String) -> String:
	var opened := (
		(
			screens.open(&"naming", {"name": shown, "max": 12, "phrase": texts.label(name_phrase)})
			as WgNamingScreen
		)
		if screens != null
		else null
	)
	if opened == null:
		return shown
	if not opened.is_closed():
		await opened.closed
	return opened.result


func _sort() -> void:
	boxes.sort(box)


func _remove_box() -> void:
	if not await dialogue.confirm(remove_text, {"values": {"box": boxes.name(box)}}):
		return
	if boxes.remove_box(box):
		_show_box(boxes.current)


func _start_wallpaper() -> void:
	step = Step.WALLPAPER
	_wallpaper_was = boxes.wallpaper(box)
	_ask(wallpaper_text, {"box": boxes.name(box)})
	_set_label(keys, texts.label(moving_keys_text))


## Left and right show the wallpapers, wrapping; confirm keeps the one
## shown, cancel puts back the one it had.
func _choose_wallpaper(event: InputEvent) -> bool:
	var shown := boxes.wallpaper(box)
	var count := boxes.config().wallpapers
	if dialogue.is_action(event, "left"):
		boxes.set_wallpaper(box, wrapi(shown - 2, 0, count) + 1)
	elif dialogue.is_action(event, "right"):
		boxes.set_wallpaper(box, wrapi(shown, 0, count) + 1)
	elif dialogue.is_action(event, "confirm"):
		_reset()
	elif dialogue.is_action(event, "cancel"):
		boxes.set_wallpaper(box, _wallpaper_was)
		_reset()
	else:
		return false
	return true


## Back to looking: nothing lifted, nothing asked.
func _reset() -> void:
	_picked_slot = -1
	step = Step.NORMAL
	_set_label(keys, texts.label(keys_text))
	var node := get_node_or_null(prompt) as CanvasItem
	if node != null:
		node.hide()
	_show_cursor()


func _show_cursor() -> void:
	var mark := get_node_or_null(cursor) as Control
	if mark == null:
		return
	var over: Control = null
	match zone:
		Zone.BOX:
			over = _box_places[index] if index < _box_places.size() else null
		Zone.PARTY:
			over = _party_places[index] if index < _party_places.size() else null
		Zone.NAME:
			over = get_node_or_null(box_name) as Control
	if over == null:
		return
	mark.global_position = over.global_position - Vector2(1, 1)
	mark.size = over.size + Vector2(2, 2)


## Asks `text` (its placeholders `values`) with `choices`, returning the
## one taken, -1 if none: in the message box (`Wildgrass.dialogue.ask()`).
## `cancel`, what the cancel key answers. A look asks its own way.
func _choose(text: String, choices: Array, values: Dictionary, cancel: int) -> int:
	return await dialogue.ask(text, choices, {"values": values, "cancel": cancel})


func _item_name(id: StringName) -> String:
	var item := items.item(id) if items != null else null
	return item.name if item != null else String(id)


func _ask(text: String, values := {}) -> void:
	_set_label(prompt, texts.label(text, values))
	var node := get_node_or_null(prompt) as CanvasItem
	if node != null:
		node.show()


## The `buzzer` alone: the key refused is taken without its own sound.
func _buzz() -> void:
	take_quietly()
	if audio != null:
		audio.play(&"buzzer")


func _set_label(path: NodePath, text: String) -> void:
	var node := get_node_or_null(path) as Label
	if node != null:
		node.text = text
