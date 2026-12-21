## The Pokédex: a row per species of the Pokédex shown, its number and name
## once seen, and beside it the species under the cursor and the counts. Up
## and down move one row, going round; left and right ten; confirm opens the
## entry of a species seen (the `buzzer` sound on another); the config's
## `list` key shows the species seen only, or every species; cancel closes.
## The pointer over a row puts the cursor there, a click opens it as
## confirm does; the right button and the wheel are cancel, up and down
## (feature 44).
## However long the list, only `shown_rows` cards are made, once, and filled
## with the rows in view as the cursor moves. The engine's scene uses
## Godot's default theme; a game's extends it (`_make_card()`,
## `_show_row()`, `_show_selected()`, `_show_species()`, `_first_in_view()`,
## `_entry_args()`) and points `wildgrass/screens/pokedex` to it.
##
## Opened by the pause menu; it reads the engine's `pokedex`, `species`,
## `texts` and `dialogue` in its `services`.
class_name WgPokedexScreen
extends WgScreen

const _Pokedex := preload("res://addons/wildgrass/pokedex/pokedex.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## True: the list stops at the last species seen; nothing seen, every row.
@export var hide_after_last_seen := true
## Rows left and right move.
@export var page := 10
## The rows in view at once: the cards made.
@export var shown_rows := 6
## The cursor moves without the `cursor` sound (the reference's list is
## silent).
@export var quiet_moves := false

@export_group("Nodes")
## The container the cards are added to.
@export var list: NodePath = ^"List/Rows"
## A `ScrollBar`: where the rows in view stand in the list.
@export var scroll_bar: NodePath = ^"List/Bar"
## A `Label`: the Pokédex's name and its counts.
@export var header: NodePath = ^"Header"
## A `TextureRect`: the species under the cursor, once seen.
@export var picture: NodePath = ^"Side/Picture"
## A `Label`: its name, once seen.
@export var species_name: NodePath = ^"Side/Name"

@export_group("Texts")
## `{number}`, `{name}`; a species never seen: `unknown_row_text`.
@export var row_text := "{number}  {name}"
@export var unknown_row_text := "{number}  -----"
## `{dex}`, `{seen}`, `{caught}`.
@export var header_text := "wg.pokedex.header"

var pokedex: _Pokedex
var species: _SpeciesData
var dialogue: _Dialogue
var texts: _Texts
## The index of the row under the cursor.
var cursor := 0
## The list shows the species seen only: the config's `seen_only` as the
## screen opens, turned by the `list` key.
var seen_only := false

var _rows: Array[Dictionary] = []
var _cards: Array[Control] = []
## The row in the first card; before the first row, the first cards are
## empty.
var _first := 0
## The cards are to be filled again, whatever the view.
var _stale := true
var _busy := false


func _on_open(_args: Dictionary) -> void:
	pokedex = services.pokedex
	species = services.species
	dialogue = services.dialogue
	texts = services.texts
	if pokedex == null or species == null or dialogue == null or texts == null:
		push_error("pokedex screen: no pokedex, species, dialogue or texts service")
		close()
		return
	seen_only = pokedex.config().seen_only
	refresh()


func _on_input(event: InputEvent) -> bool:
	if _busy:
		return true
	if dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "confirm"):
		_open_entry()
	elif dialogue.is_action(event, "up"):
		_move_round(-1)
	elif dialogue.is_action(event, "down"):
		_move_round(1)
	elif dialogue.is_action(event, "left"):
		_move_by(-page)
	elif dialogue.is_action(event, "right"):
		_move_by(page)
	elif pokedex.is_action(event, "list"):
		_turn_list()
	elif _is_switch(event):
		_switch()
	else:
		return false
	return true


## The pointer over the card at `slot`: the cursor on its row, with the
## cursor's sound; nothing where the view would move (`_first_in_view()`):
## the view moving under the pointer would bring another row under it.
func point_at(slot: int) -> void:
	var at := _first + slot
	if not _pointable(at) or at == cursor or _first_in_view(at, _first) != _first:
		return
	cursor = at
	_show_cursor()
	_play(&"cursor")


## A click on the card at `slot`: the cursor on its row, opened as confirm
## opens it.
func click_on(slot: int) -> void:
	var at := _first + slot
	if not _pointable(at):
		return
	cursor = at
	_show_cursor()
	if selected().get("seen", false):
		_play(&"confirm")
	_open_entry()


## Each row: `{species, form, number, seen, caught}`.
func rows() -> Array[Dictionary]:
	return _rows.duplicate()


## The row under the cursor, or {}.
func selected() -> Dictionary:
	return _rows[cursor] if cursor < _rows.size() else {}


## Builds the rows again from what was seen: the species seen only, or
## every species.
func refresh() -> void:
	_rows.clear()
	var last_seen := -1
	for entry in pokedex.entries():
		var row := entry.duplicate()
		row["seen"] = pokedex.is_seen(entry["species"])
		row["caught"] = pokedex.is_caught(entry["species"])
		if seen_only and not row["seen"]:
			continue
		if row["seen"]:
			last_seen = _rows.size()
		_rows.append(row)
	if hide_after_last_seen and last_seen >= 0:
		_rows.resize(last_seen + 1)
	if _cards.is_empty():
		var box := get_node_or_null(list)
		for slot in maxi(shown_rows, 1):
			var card := _make_card()
			_Pointer.listen(card, point_at.bind(slot), click_on.bind(slot))
			_cards.append(card)
			if box != null:
				box.add_child(card)
	var shown_header := get_node_or_null(header) as Label
	if shown_header != null:
		var dex := pokedex.find(pokedex.dex)
		shown_header.text = texts.label(
			header_text,
			{
				"dex": texts.label(dex.name) if dex != null else "",
				"seen": pokedex.seen_count(),
				"caught": pokedex.caught_count()
			}
		)
	cursor = clampi(cursor, 0, maxi(_rows.size() - 1, 0))
	_stale = true
	_show_cursor()


## The number shown for a row.
static func number_text(row: Dictionary) -> String:
	return "%03d" % int(row.get("number", 0))


## The rows in the cards, in order: the rows in view.
func shown() -> Array[Dictionary]:
	var in_view: Array[Dictionary] = []
	for slot in _cards.size():
		if _first + slot >= 0 and _first + slot < _rows.size():
			in_view.append(_rows[_first + slot])
	return in_view


## A card of the list, empty: made once a slot as the screen opens. The
## engine's is a button.
func _make_card() -> Control:
	var card := Button.new()
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.toggle_mode = true
	card.focus_mode = Control.FOCUS_NONE
	card.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return card


## Shows `row` on `card`, or nothing (`{}`, past the list's end). The
## engine's: the number and the name once seen, marked seen or caught.
func _show_row(card: Control, row: Dictionary) -> void:
	card.visible = not row.is_empty()
	if row.is_empty() or not card is Button:
		return
	# A species read only for a row in view with its name.
	var found := species.find(row["species"]) if row["seen"] else null
	var values := {
		"number": number_text(row), "name": texts.label(found.name) if found != null else ""
	}
	(card as Button).text = (
		("● " if row["caught"] else ("○ " if row["seen"] else "   "))
		+ texts.label(row_text if row["seen"] else unknown_row_text, values)
	)


## Shows `card` under the cursor or not; the engine's presses its button.
func _show_selected(card: Control, is_selected: bool) -> void:
	if card is Button:
		(card as Button).set_pressed_no_signal(is_selected)


## Shows the species of `row` beside the list: its picture and name once
## seen. `row` is {} with no row.
func _show_species(row: Dictionary) -> void:
	var seen: bool = row.get("seen", false) and species.has(row.get("species", &""))
	var form := species.form(row["species"], row["form"]) if seen else null
	var shown_picture := get_node_or_null(picture) as TextureRect
	if shown_picture != null:
		shown_picture.texture = form.picture(&"front") if form != null else null
	var shown_name := get_node_or_null(species_name) as Label
	if shown_name != null:
		shown_name.text = texts.label(species.find(row["species"]).name) if seen else ""


## What the entry is opened with: the list's `rows` and the `index` of the
## one under the cursor; a game's scene may give its own more.
func _entry_args() -> Dictionary:
	return {"rows": _rows.duplicate(), "index": cursor}


## The row in the first card for the cursor at `at`, the view's first row
## being `first`; below 0, the first cards stay empty. The engine's moves
## the view as little as it can to keep the cursor in it.
func _first_in_view(at: int, first: int) -> int:
	var shown_first := clampi(first, 0, maxi(_rows.size() - _cards.size(), 0))
	if at < shown_first:
		return at
	if at >= shown_first + _cards.size():
		return at - _cards.size() + 1
	return shown_first


func _move_round(step: int) -> void:
	if _rows.is_empty():
		return
	_quiet_move()
	cursor = wrapi(cursor + step, 0, _rows.size())
	_show_cursor()


func _move_by(step: int) -> void:
	if _rows.is_empty():
		return
	_quiet_move()
	cursor = clampi(cursor + step, 0, _rows.size() - 1)
	_show_cursor()


func _quiet_move() -> void:
	if quiet_moves:
		take_quietly()


## Moves the view to keep the cursor in it (`_first_in_view()`); fills the
## cards again only when the view moved.
func _show_cursor() -> void:
	var first := _first_in_view(cursor, _first)
	if first != _first or _stale:
		_first = first
		_stale = false
		for slot in _cards.size():
			var at := first + slot
			_show_row(_cards[slot], _rows[at] if at >= 0 and at < _rows.size() else {})
	for slot in _cards.size():
		_show_selected(_cards[slot], _first + slot == cursor)
	var bar := get_node_or_null(scroll_bar) as ScrollBar
	if bar != null:
		bar.max_value = _rows.size()
		bar.page = _cards.size()
		bar.value = _first
		bar.visible = _rows.size() > _cards.size()
	_show_species(selected())


## The species seen only, or every species: the cursor stays on its
## species if the other list has it, else as near as it can.
func _turn_list() -> void:
	var on: StringName = selected().get("species", &"")
	seen_only = not seen_only
	refresh()
	for at in _rows.size():
		if _rows[at]["species"] == on:
			cursor = at
			_show_cursor()
			return


func _open_entry() -> void:
	var row := selected()
	if not row.get("seen", false):
		take_quietly()
		if services.audio != null:
			services.audio.play(&"buzzer")
		return
	var entry := services.screens.open(&"pokedex_entry", _entry_args()) as WgPokedexEntryScreen
	if entry == null or entry.is_closed():
		return
	_busy = true
	await entry.closed
	_busy = false
	if not is_closed():
		cursor = entry.index
		_show_cursor()


func _takes_pointer_keys() -> bool:
	return true


## The pointer is read on a row while no entry is open.
func _pointable(at: int) -> bool:
	return not _busy and not is_closed() and at >= 0 and at < _rows.size()


func _play(role: StringName) -> void:
	if services.audio != null:
		services.audio.play(role)


func _is_switch(event: InputEvent) -> bool:
	var action := pokedex.config().switch
	return not action.is_empty() and InputMap.has_action(action) and event.is_action_pressed(action)


func _switch() -> void:
	var owned := pokedex.dexes
	if owned.size() < 2:
		return
	pokedex.dex = owned[wrapi(owned.find(pokedex.dex) + 1, 0, owned.size())]
	cursor = 0
	refresh()
