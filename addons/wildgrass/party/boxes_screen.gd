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
## repeats. Cancel stops a move or clears the marks, else closes.
##
## Three ways of choosing, the `boxes` config's `switch_mode` key going to
## the next. One at a time: confirm on a Pokémon asks what to do with it,
## in the message box: move it (the next confirm swaps it with the place
## under the cursor, refused if the party would lose its last able
## Pokémon), see its summary, give it an item, take its own, or, in a box
## while the party has an able one, release it; with Pokémon marked, what
## to do with them. Quick: confirm lifts a Pokémon, the next lays it down.
## Grouped: confirm marks Pokémon, in any box and the party, and
## `move_marked` lays them down from the cursor into free places.
##
## Three views, `switch_view` going to the next: the Pokémon; their
## items, where confirm lifts a Pokémon's item and the next gives it to the
## Pokémon under the cursor, swapped with its own; and, while the `boxes`
## config has battle boxes, a battle box in place of the party, its name
## shown, `previous_battle` and `next_battle` showing another.
##
## With the cursor in the box, `details` shows the details panel
## (`WgBoxDetails`): the Pokémon under the cursor, followed as it moves;
## leaving the box hides it, and it opens hidden. Elsewhere, the buzzer.
##
## On the box's name: name it, choose its wallpaper (left and right show
## them, confirm keeps one, cancel the one it had), add a box, sort this box
## or all, remove it while it is empty and not the last.
##
## `Wildgrass.screens.open(&"boxes")`. The audio roles `pc_on` and `pc_off`
## play as it opens and closes; opened with `{"start_sound": false}`, only
## `pc_off`. The engine's scene uses Godot's default
## theme; a game points `wildgrass/screens/boxes` to its own.
class_name WgBoxesScreen
extends WgScreen

## Where the cursor stands: a box's place, the box's name, a party's place,
## a battle box's.
enum Zone { BOX, NAME, PARTY, BATTLE }
## What the screen does: looking, moving Pokémon or an item, choosing a
## wallpaper.
enum Step { NORMAL, MOVE, MOVE_ITEM, WALLPAPER }
## How Pokémon are chosen: one at a time with its choices, quickly (lifted
## and laid down), or grouped (marked, then moved).
enum Mode { ONE, QUICK, GROUPED }
## What the places show and move: the Pokémon, their items, or the
## Pokémon with a battle box in place of the party.
enum View { POKEMON, ITEM, BATTLE }

const _BoxMoves := preload("res://addons/wildgrass/party/box_moves.gd")

@export_group("Nodes")
## The `Control` the box's places go in.
@export var box_places: NodePath = ^"Box/Places"
## The `Label` of the box's name.
@export var box_name: NodePath = ^"Box/Name"
## The `ColorRect` colored as the box's wallpaper.
@export var wallpaper: NodePath = ^"Box/Wallpaper"
## The `Control` the party's places go in, a battle box's in the battle
## view.
@export var party_places: NodePath = ^"Party"
## The `Label` of the battle box's name, shown in the battle view only.
@export var battle_name: NodePath = ^"BattleName"
## The details panel: a `WgBoxDetails`.
@export var details: NodePath = ^"Details"
## Put over the place under the cursor, or the box's name.
@export var cursor: NodePath = ^"Cursor"
## The `Label` that says what the player is asked; hidden when nothing is.
@export var prompt: NodePath = ^"Prompt"
## The `Label` of the keys and what they do.
@export var keys: NodePath = ^"Keys"
## The `Label` of the view shown, and of the way of choosing.
@export var view_label: NodePath = ^"View"
@export var mode_label: NodePath = ^"Mode"
## A place: a `WgBoxPlace`.
@export var place_scene: PackedScene = preload("res://addons/wildgrass/party/box_place.tscn")

@export_group("Layout")
## A box's places in a row: the reference's 6.
@export var columns := 6
## From one box's place to the next, across and down.
@export var place_step := Vector2(26, 26)
## Where each party's place stands, in order: two staggered columns; a
## battle box's too.
@export var party_positions: Array[Vector2] = [
	Vector2(0, 0), Vector2(28, 10), Vector2(0, 34), Vector2(28, 44), Vector2(0, 68), Vector2(28, 78)
]
## The box's backdrop for each wallpaper, from 1, wrapping past the last.
@export var wallpaper_colors: Array[Color] = [
	Color(0.25, 0.45, 0.3), Color(0.45, 0.35, 0.2), Color(0.25, 0.35, 0.55), Color(0.5, 0.3, 0.45)
]

## Impossible choices (Take without an item, Release, removing a box)
## shown greyed, never taken, as the reference; left out when false.
@export var grey_impossible := false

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
## The keys in the battle view.
@export var battle_keys_text := "wg.pc.keys_battle"
## The keys while a Pokémon or an item is moved, or a wallpaper chosen.
@export var moving_keys_text := "wg.pc.keys_moving"
## The keys while Pokémon are marked.
@export var marking_keys_text := "wg.pc.keys_marking"
## Asked with the marked Pokémon's choices; `{count}`, how many.
@export_multiline var selected_count_text := "wg.pc.selected_count"
## `{count}`, each.
@export_multiline var move_where_count_text := "wg.pc.move_where_count"
@export_multiline var release_count_text := "wg.pc.release_count_ask"
## Asked while an item is moved.
@export_multiline var item_where_text := "wg.party.move_item_where"
## Each view's name, in `View`'s order; each way of choosing's, in `Mode`'s.
@export
var view_names: Array[String] = ["wg.pc.view_pokemon", "wg.pc.view_items", "wg.pc.view_battle"]
@export var mode_names: Array[String] = ["wg.pc.mode_one", "wg.pc.mode_quick", "wg.pc.mode_grouped"]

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
## The battle box shown: the one shown last (`Wildgrass.boxes.current_battle`).
var battle := 0
var zone := Zone.BOX
## The place under the cursor, in its zone.
var index := 0
var step := Step.NORMAL
## The way of choosing and the view: one at a time and the Pokémon, as it
## opens.
var mode := Mode.ONE
var view := View.POKEMON
## The details panel is shown.
var details_shown := false

var _box_places: Array[WgBoxPlace] = []
var _party_places: Array[WgBoxPlace] = []
## The places picked: lifted to be moved, or marked; an item's place
## while it is moved. Each `Vector3i(zone, box, slot)`, a battle box's with
## its battle box, a party's with -1.
var _selection: Array[Vector3i] = []
## The box's place at the end of the row the cursor left the box from: the
## way back from the party.
var _row_end := 0
## The column the cursor left the box's top row from, for the box's name.
var _name_column := 0
## The wallpaper the box had while one is chosen.
var _wallpaper_was := 0
var _busy := false
var _moves: _BoxMoves


## Reads its sounds as the game starts: opening reads none.
static func _prepare(services: WgServices) -> void:
	if services.audio != null:
		for role: StringName in [&"pc_on", &"pc_off", &"buzzer"]:
			services.audio.prepare(role)


func _on_open(args: Dictionary) -> void:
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
	_moves = _BoxMoves.new(party, boxes)
	if _box_places.is_empty():
		_build()
	box = clampi(boxes.current, 0, boxes.count() - 1)
	battle = clampi(boxes.current_battle, 0, maxi(boxes.battle_count() - 1, 0))
	zone = Zone.BOX
	index = 0
	_row_end = columns - 1
	details_shown = false
	var panel := get_node_or_null(details) as WgBoxDetails
	if panel != null:
		panel.services = services
	party.changed.connect(_fill)
	boxes.changed.connect(_fill)
	_fill()
	_reset()
	if audio != null and args.get("start_sound", true):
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
	elif _is_key(event, "switch_view"):
		_switch_view()
	elif _is_key(event, "switch_mode"):
		_switch_mode()
	elif _is_key(event, "move_marked"):
		_move_marked()
	elif _is_key(event, "previous_battle"):
		_show_battle(battle - 1)
	elif _is_key(event, "next_battle"):
		_show_battle(battle + 1)
	elif _is_key(event, "details"):
		_toggle_details()
	else:
		return false
	_show_cursor()
	return true


## The Pokémon under the cursor; null on the box's name or an empty place.
func pokemon_under_cursor() -> WgPokemon:
	return _moves.at(_place(zone, index))


## The box's places, then the party's, as many as a battle box's if more:
## made once.
func _build() -> void:
	var holder := get_node_or_null(box_places)
	for slot in boxes.size():
		var place := place_scene.instantiate() as WgBoxPlace
		place.position = Vector2(slot % columns, slot / columns) * place_step
		(holder if holder != null else self).add_child(place)
		_box_places.append(place)
	holder = get_node_or_null(party_places)
	var right := party.config().size
	if boxes.battle_count() > 0:
		right = maxi(right, boxes.battle_size())
	for slot in right:
		var place := place_scene.instantiate() as WgBoxPlace
		if slot < party_positions.size():
			place.position = party_positions[slot]
		(holder if holder != null else self).add_child(place)
		_party_places.append(place)


## Fills the places with the box shown and the party or the battle box
## shown, as they are now.
func _fill() -> void:
	for slot in _box_places.size():
		_box_places[slot].show_pokemon(boxes.at(box, slot))
		_box_places[slot].picked = _place(Zone.BOX, slot) in _selection
		_box_places[slot].dimmed = view == View.ITEM
	var side := _side()
	for slot in _party_places.size():
		_party_places[slot].visible = slot < _side_size()
		_party_places[slot].show_pokemon(_moves.at(_place(side, slot)))
		_party_places[slot].picked = _place(side, slot) in _selection
		_party_places[slot].dimmed = view == View.ITEM
	_set_label(box_name, boxes.name(box))
	_set_label(battle_name, boxes.battle_name(battle))
	var named := get_node_or_null(battle_name) as CanvasItem
	if named != null:
		named.visible = view == View.BATTLE
	_show_wallpaper(boxes.wallpaper(box))
	_show_details()


## Shows wallpaper `number`, from 1: the box's backdrop colored. A look
## draws its own.
func _show_wallpaper(number: int) -> void:
	var backdrop := get_node_or_null(wallpaper) as ColorRect
	if backdrop != null and not wallpaper_colors.is_empty():
		backdrop.color = wallpaper_colors[(maxi(number, 1) - 1) % wallpaper_colors.size()]


## Place `slot` of zone `where`: in the box shown for a box's, the battle
## box shown for a battle box's.
func _place(where: Zone, slot: int) -> Vector3i:
	var shown := box if where == Zone.BOX else battle if where == Zone.BATTLE else -1
	return Vector3i(where, shown, slot)


## The zone on the right: the party, or the battle box in the battle view.
func _side() -> Zone:
	return Zone.BATTLE if view == View.BATTLE else Zone.PARTY


## How many places a box has, or a battle box.
func _slots_in(where: Zone) -> int:
	return boxes.size() if where == Zone.BOX else boxes.battle_size()


## How many places the right shows: the party's, or a battle box's.
func _side_size() -> int:
	return boxes.battle_size() if view == View.BATTLE else party.config().size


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
		_:
			index = wrapi(index - 2, 0, _side_size())


func _down() -> void:
	match zone:
		Zone.BOX:
			index = index + columns if index + columns < boxes.size() else index % columns
		Zone.NAME:
			zone = Zone.BOX
			index = _name_column
		_:
			index = wrapi(index + 2, 0, _side_size())


func _left() -> void:
	match zone:
		Zone.BOX:
			if index % columns == 0:
				_row_end = index + columns - 1
				zone = _side()
				index = mini(_party_row(index) * 2 + 1, _side_size() - 1)
			else:
				index -= 1
		Zone.NAME:
			_show_box(box - 1)
		_:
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
				zone = _side()
				index = _party_row(index) * 2
			else:
				index += 1
		Zone.NAME:
			_show_box(box + 1)
		_:
			if index % 2 == 1 or index + 1 >= _side_size():
				zone = Zone.BOX
				index = _row_end - (columns - 1)
			else:
				index += 1


func _rows() -> int:
	return ceili(float(boxes.size()) / columns)


## The party's row facing the box's place `slot`: its row's middle over
## the party's rows, as the reference's; a battle box's the same.
func _party_row(slot: int) -> int:
	var party_rows := ceili(_side_size() / 2.0)
	return floori((slot / columns + 0.5) * party_rows / _rows())


## Shows box `shown`, wrapping: the current box now.
func _show_box(shown: int) -> void:
	box = wrapi(shown, 0, boxes.count())
	boxes.current = box
	_fill()


## Shows battle box `shown`, wrapping, in the battle view; else the buzzer.
func _show_battle(shown: int) -> void:
	if view != View.BATTLE:
		_buzz()
		return
	battle = wrapi(shown, 0, boxes.battle_count())
	boxes.current_battle = battle
	_fill()


## Stops a move, or clears the marks (what is moved is picked too); with
## neither, closes, in every way of choosing.
func _back() -> void:
	if not _selection.is_empty():
		_reset()
		_fill()
		return
	take_quietly()
	close()


func _confirm() -> void:
	if zone == Zone.NAME:
		await _hold(_box_options)
	elif view == View.ITEM:
		_confirm_item()
	elif step == Step.MOVE or (mode == Mode.QUICK and not _selection.is_empty()):
		await _hold(_lay_down)
	elif mode == Mode.GROUPED:
		_mark()
	elif not _selection.is_empty():
		await _hold(_ask_group)
	elif pokemon_under_cursor() == null:
		_buzz()
	elif mode == Mode.QUICK:
		_pick()
	else:
		await _hold(_ask_what)


## Runs `act`, the keys held until it ends.
func _hold(act: Callable) -> void:
	_busy = true
	await act.call()
	_busy = false


## Asks what to do with the Pokémon under the cursor, and does it.
func _ask_what() -> void:
	var pokemon := pokemon_under_cursor()
	var choices: Array = [move_choice]
	var acts: Array[Callable] = [_pick]
	if screens != null and not screens.scene_path(&"summary").is_empty():
		_offer(choices, acts, summary_choice, _summary, true)
	_offer(choices, acts, give_choice, _give, true)
	_offer(choices, acts, take_choice, _take, not pokemon.held_item.is_empty())
	_offer(choices, acts, release_choice, _release, zone != Zone.PARTY and party.alive_count() > 0)
	var picked := await _choose(
		selected_text, choices, {"pokemon": pokemon.display_name()}, choices.size()
	)
	if picked >= 0 and picked < acts.size():
		await acts[picked].call()


## Asks what to do with the Pokémon marked, and does it.
func _ask_group() -> void:
	var choices: Array = [move_choice]
	var acts: Array[Callable] = [_pick_group]
	if screens != null and not screens.scene_path(&"summary").is_empty():
		_offer(choices, acts, summary_choice, _summary_group, true)
	var in_boxes := _selection.all(func(place: Vector3i) -> bool: return place.x != Zone.PARTY)
	_offer(choices, acts, release_choice, _release_group, in_boxes and party.alive_count() > 0)
	var picked := await _choose(
		selected_count_text, choices, {"count": _selection.size()}, choices.size()
	)
	if picked >= 0 and picked < acts.size():
		await acts[picked].call()


## Adds choice `text`, doing `act`, when `possible`; else greyed (shown,
## never taken) with `grey_impossible`, left out without.
func _offer(
	choices: Array, acts: Array[Callable], text: String, act: Callable, possible: bool
) -> void:
	if possible or grey_impossible:
		choices.append(text if possible else {"text": text, "disabled": true})
		acts.append(act)


## Lifts the Pokémon under the cursor: the next confirm lays it down.
func _pick() -> void:
	_selection = [_place(zone, index)]
	step = Step.MOVE
	_ask(move_where_text, {"pokemon": texts.label(pokemon_under_cursor().display_name())})
	_show_keys()
	_fill()


## Lifts the Pokémon marked: the next confirm lays them down.
func _pick_group() -> void:
	step = Step.MOVE
	_ask(move_where_count_text, {"count": _selection.size()})
	_show_keys()


## Marks the Pokémon under the cursor, or unmarks it; an empty place buzzes.
func _mark() -> void:
	var place := _place(zone, index)
	if place in _selection:
		_selection.erase(place)
	elif pokemon_under_cursor() == null:
		_buzz()
		return
	else:
		_selection.append(place)
	_show_keys()
	_fill()


## `move_marked`: the Pokémon marked laid down from the cursor, quick or
## grouped; else the buzzer.
func _move_marked() -> void:
	if step != Step.NORMAL or mode == Mode.ONE or zone == Zone.NAME or _selection.is_empty():
		_buzz()
		return
	await _hold(_lay_down)


## Lays the Pokémon lifted or marked down from the cursor: one swapped with
## the place under it, several into free places.
func _lay_down() -> void:
	if _selection.size() > 1:
		await _lay_group()
		return
	var from := _selection[0]
	var lifted := _moves.at(from)
	var under := pokemon_under_cursor()
	var after := _moves.party_after(from, _place(zone, index), lifted, under)
	if not _moves.keeps_healthy(after):
		await dialogue.say(keep_healthy_text)
		return
	_moves.apply(from, _place(zone, index), lifted, under)
	_reset()
	_fill()


## Lays the Pokémon picked down from the cursor into free places of its
## zone, the places they leave free too, in order of their places (boxes,
## then the party or the battle boxes): in a box or a battle box, from the
## place under the cursor on, wrapping; in the party, after the last.
## Refused, the buzzer, the move going on, if the places lack; said, if the
## party would be left empty or lose its last able Pokémon.
func _lay_group() -> void:
	var picked := _selection.duplicate()
	picked.sort()
	var lifted: Array[WgPokemon] = []
	for place: Vector3i in picked:
		lifted.append(_moves.at(place))
	var after := party.all()
	for place: Vector3i in picked:
		if place.x == Zone.PARTY:
			after.erase(_moves.at(place))
	var slots: Array[int] = []
	if zone == Zone.PARTY:
		after.append_array(lifted)
		if after.size() > party.config().size:
			_buzz()
			return
	else:
		slots = _free_slots()
		if slots.size() < lifted.size():
			_buzz()
			return
	if not _moves.keeps_healthy(after):
		await dialogue.say(keep_healthy_text)
		return
	_reset()
	for taken in picked.size():
		var place: Vector3i = picked[taken]
		if place.x == Zone.PARTY:
			party.remove(party.all().find(lifted[taken]))
		else:
			_moves.take(place)
	for laid in lifted.size():
		if zone == Zone.PARTY:
			party.put(party.size(), lifted[laid])
		else:
			_moves.put(_place(zone, slots[laid]), lifted[laid])
	_fill()


## The places of the box or the battle box under the cursor free from it
## on, wrapping: empty, or left by a Pokémon picked.
func _free_slots() -> Array[int]:
	var slots: Array[int] = []
	var count := _slots_in(zone)
	for step_on in count:
		var place := _place(zone, (index + step_on) % count)
		if _moves.at(place) == null or place in _selection:
			slots.append(place.z)
	return slots


## The summary of the first Pokémon marked, the marked to browse.
func _summary_group() -> void:
	var picked := _selection.duplicate()
	picked.sort()
	var list: Array[WgPokemon] = []
	for place: Vector3i in picked:
		list.append(_moves.at(place))
	var opened := screens.open(&"summary", {"pokemon": list[0], "list": list})
	if opened != null and not opened.is_closed():
		await opened.closed


## Releases the Pokémon marked, all in boxes or battle boxes, asked first.
func _release_group() -> void:
	if not await _agree(release_count_text, {"count": _selection.size()}):
		return
	var picked := _selection.duplicate()
	_reset()
	for place: Vector3i in picked:
		_moves.take(place)
	_fill()


## The summary of the Pokémon under the cursor, the others of its party, box
## or battle box to browse.
func _summary() -> void:
	var list: Array[WgPokemon] = party.all()
	if zone != Zone.PARTY:
		list.clear()
		for slot in _slots_in(zone):
			var pokemon := _moves.at(_place(zone, slot))
			if pokemon != null:
				list.append(pokemon)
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


## Releases the Pokémon under the cursor, in a box or a battle box, asked
## first; its item goes with it, as the reference's.
func _release() -> void:
	var values := {"values": {"pokemon": pokemon_under_cursor().display_name()}}
	if not await _agree(release_text, values["values"]):
		return
	await dialogue.say(released_text, values)
	_moves.take(_place(zone, index))
	await dialogue.say(bye_text, values)


## Asks what to do with the box shown, and does it. A Pokémon being moved
## is put back first, the marks cleared.
func _box_options() -> void:
	_reset()
	_fill()
	var choices: Array = [name_choice, wallpaper_choice, add_choice, sort_choice, sort_all_choice]
	var acts: Array[Callable] = [_rename, _start_wallpaper, _add_box, _sort, boxes.sort_all]
	_offer(choices, acts, remove_choice, _remove_box, boxes.filled(box) == 0 and boxes.count() > 1)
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
	if not await _agree(remove_text, {"box": boxes.name(box)}):
		return
	if boxes.remove_box(box):
		_show_box(boxes.current)


func _start_wallpaper() -> void:
	step = Step.WALLPAPER
	_wallpaper_was = boxes.wallpaper(box)
	_ask(wallpaper_text, {"box": boxes.name(box)})
	_show_keys()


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


## Confirm in the item view: lifts the item of the Pokémon under the
## cursor, or lays the one lifted down.
func _confirm_item() -> void:
	if step == Step.MOVE_ITEM:
		_lay_item()
		return
	var pokemon := pokemon_under_cursor()
	if pokemon == null or pokemon.is_egg() or pokemon.held_item.is_empty():
		_buzz()
		return
	_selection = [_place(zone, index)]
	step = Step.MOVE_ITEM
	_ask(item_where_text)
	_show_keys()
	_fill()


## Gives the item lifted to the Pokémon under the cursor, swapped with its
## own; on its own place, put back. An empty place or an egg buzzes.
func _lay_item() -> void:
	var source := _moves.at(_selection[0])
	var target := pokemon_under_cursor()
	if target == null or target.is_egg():
		_buzz()
		return
	var held := target.held_item
	target.held_item = source.held_item
	source.held_item = held
	_reset()
	_fill()


## The next view, the battle view skipped without battle boxes; refused
## while Pokémon are picked: marked or moved. The cursor on the right goes
## to the party or the battle box shown.
func _switch_view() -> void:
	if not _selection.is_empty():
		_buzz()
		return
	view = wrapi(view + 1, 0, View.size()) as View
	if view == View.BATTLE and boxes.battle_count() == 0:
		view = View.POKEMON
	if zone == Zone.PARTY or zone == Zone.BATTLE:
		zone = _side()
		index = mini(index, _side_size() - 1)
	_reset()
	_fill()


## The next way of choosing, the marks kept; refused while something is
## moved.
func _switch_mode() -> void:
	if step != Step.NORMAL:
		_buzz()
		return
	mode = wrapi(mode + 1, 0, Mode.size()) as Mode
	_show_modes()


func _show_modes() -> void:
	_set_label(view_label, texts.label(view_names[view]) if view < view_names.size() else "")
	_set_label(mode_label, texts.label(mode_names[mode]) if mode < mode_names.size() else "")


func _show_keys() -> void:
	var shown := battle_keys_text if view == View.BATTLE else keys_text
	if step != Step.NORMAL:
		shown = moving_keys_text
	elif not _selection.is_empty():
		shown = marking_keys_text
	_set_label(keys, texts.label(shown))


## Back to looking: nothing lifted or marked, nothing asked.
func _reset() -> void:
	_selection.clear()
	step = Step.NORMAL
	_show_keys()
	_show_modes()
	var node := get_node_or_null(prompt) as CanvasItem
	if node != null:
		node.hide()
	_show_cursor()


func _show_cursor() -> void:
	_show_details()
	var mark := get_node_or_null(cursor) as Control
	if mark == null:
		return
	var over: Control = null
	match zone:
		Zone.BOX:
			over = _box_places[index] if index < _box_places.size() else null
		Zone.PARTY, Zone.BATTLE:
			over = _party_places[index] if index < _party_places.size() else null
		Zone.NAME:
			over = get_node_or_null(box_name) as Control
	if over == null:
		return
	mark.global_position = over.global_position - Vector2(1, 1)
	mark.size = over.size + Vector2(2, 2)


## Shows the details panel or hides it, with the cursor in the box; else
## the buzzer.
func _toggle_details() -> void:
	if zone != Zone.BOX:
		_buzz()
		return
	details_shown = not details_shown
	_show_details()


## Shows the details panel with the Pokémon under the cursor while it is
## shown and the cursor in the box; else hides it. A look slides it.
func _show_details() -> void:
	if zone != Zone.BOX:
		details_shown = false
	var panel := get_node_or_null(details) as WgBoxDetails
	if panel == null:
		return
	panel.show_panel(details_shown)
	if details_shown:
		panel.show_pokemon(pokemon_under_cursor())


## Asks `text` (its placeholders `values`) with `choices`, returning the
## one taken, -1 if none: in the message box (`Wildgrass.dialogue.ask()`).
## `cancel`, what the cancel key answers. A look asks its own way.
func _choose(text: String, choices: Array, values: Dictionary, cancel: int) -> int:
	return await dialogue.ask(text, choices, {"values": values, "cancel": cancel})


## Asks `text` (its placeholders `values`) yes or no: true for yes. In the
## message box (`Wildgrass.dialogue.confirm()`); a look asks its own way.
func _agree(text: String, values: Dictionary) -> bool:
	return await dialogue.confirm(text, {"values": values})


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


## True if `event` presses the `boxes` config's key `key`, an action of the
## input map (none: never).
func _is_key(event: InputEvent, key: String) -> bool:
	var action := str(boxes.config().actions.get(key, ""))
	return InputMap.has_action(action) and event.is_action_pressed(action)


func _set_label(path: NodePath, text: String) -> void:
	var node := get_node_or_null(path) as Label
	if node != null:
		node.text = text
