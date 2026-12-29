## The bag: its pockets, the items of one with their counts, the icon and
## description of the item under the cursor. On an item, the message box asks
## what to do: Use, Give, Register or Unregister, Toss, Cancel. The sort key (the
## bag config's `sort` action) asks how to sort the pocket, or to search the
## bag by typing letters; the info key (`info`) shows the description, or
## hides it (`WgBagConfig.info`). A `registered`
## pocket, the Favourites, lists the items registered, in the `menu` mode with
## the bag config's `register`. The engine's scene uses Godot's default theme;
## a game points `wildgrass/screens/bag` to its own.
##
## `Wildgrass.screens.open(&"bag")`; arguments: `pocket`, the id of the pocket
## shown first (where the screen was left in its mode, else the first one, see
## `WgBagConfig.remember_place`); `mode`: `menu` (the default), `hold`, to
## choose an item a Pokémon can hold (feature 25), or `plant`, a berry to
## plant (feature 28): confirm on one closes with its id as `result`,
## another is refused with the `buzzer` sound, cancel closes with none; or
## `battle` (feature 33): the bag config's `battle_pockets`, only the items
## `battle_usable`; confirm closes with the item's id as `result` unless
## `refusal` (`func(id) -> String`, the battle's) gives a key, said in the
## message box, the bag left open; or `sell` (feature 34): the bag config's
## `sell_pockets`, each item's selling price shown, confirm on one sells it
## (`Wildgrass.shops`); `pockets`, the ids of the pockets shown,
## in order (all of them); `bag`, `dialogue`, `texts`, `audio`, `party`, `screens`,
## `events`, the services (the engine's), and what the party screen is given
## for Give. An item used that starts a common event (feature 32) closes it.
## The pointer moving over a line puts the cursor there, a click acts as
## confirm; over a pocket, it is shown; the right button and the wheel are
## cancel, up and down (`core/screens/pointer.gd`).
class_name WgBagScreen
extends WgScreen

const _Bag := preload("res://addons/wildgrass/bag/bag.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

## The most letters a search takes.
const SEARCH_LENGTH := 25

@export_group("Nodes")
## The `Label` of the pocket's name.
@export var pocket_name: NodePath = ^"Box/Pocket/Name"
## The `Tree` of the pocket's items: their names, then their counts; only
## the rows in view, `shown_rows` at most, filled as the cursor moves.
@export var list: NodePath = ^"Box/List"
## A `ScrollBar`: where the rows in view stand in the pocket.
@export var scroll_bar: NodePath = ^"Box/List/Bar"
## The `TextureRect` of the icon of the item under the cursor.
@export var icon: NodePath = ^"Box/Details/Icon"
## The `Label` of its description.
@export var description: NodePath = ^"Box/Details/Description"
## Hidden while the message box asks, which covers it.
@export var details: NodePath = ^"Box/Details"
## The `Label` of the letters typed, shown while searching.
@export var search: NodePath = ^"Box/Search"
## In the `sell` mode, the selling price of the item under the cursor.
@export var price: NodePath = ^"Box/Details/Price"
## The least width of the counts' column; a longer count widens it.
@export var count_width := 40
## The rows in view at once: the reference shows nine buttons; the
## engine's scene, in Godot's default theme, has room for four.
@export var shown_rows := 4

@export_group("Texts")
## Asked with the choices; `{item}` is its name.
@export_multiline var selected_text := "wg.bag.selected"
@export var use_choice := "wg.bag.use"
@export var give_choice := "wg.bag.give"
@export var toss_choice := "wg.bag.toss"
@export var register_choice := "wg.bag.register"
@export var unregister_choice := "wg.bag.unregister"
@export var cancel_choice := "wg.cancel"
## The list's last line: confirm on it closes the bag.
@export var cancel_line := "wg.cancel"
## `{item}` is its plural name.
@export_multiline var toss_count_text := "wg.bag.toss_count"
## `{count}`, and `{item}`, its name for that count.
@export_multiline var toss_confirm_text := "wg.bag.toss_confirm"
## Asked with the ways to sort.
@export_multiline var sort_text := "wg.bag.sort"
@export var by_name_choice := "wg.bag.by_name"
@export var by_number_choice := "wg.bag.by_number"
## Said once sorted.
@export_multiline var sorted_by_name_text := "wg.bag.sorted_by_name"
@export_multiline var sorted_by_number_text := "wg.bag.sorted_by_number"
@export var favourites_first_choice := "wg.bag.favourites_first"
@export var search_choice := "wg.bag.search"
## Shown in place of the pocket's name while searching.
@export var searching_text := "wg.bag.searching"
## Asked with the keys and Favourite; `{item}` is its name.
@export_multiline var register_text := "wg.bag.register_where"
@export var up_choice := "wg.bag.on_up"
@export var left_choice := "wg.bag.on_left"
@export var down_choice := "wg.bag.on_down"
@export var right_choice := "wg.bag.on_right"
@export var favourite_choice := "wg.bag.favourite"
## The selling price shown; values `{money}`.
@export var price_text := "wg.money.amount"
## Selling: how many, the most what the bag holds; values `{item}` (its
## plural), `{vowel}`.
@export_multiline var sell_count_text := "wg.shop.sell_how_many"
## Selling: Yes or No; values `{count}`, `{item}`, `{money}`.
@export_multiline var sell_confirm_text := "wg.shop.sell_confirm"
## Sold; values `{count}`, `{item}`, `{money}`.
@export_multiline var sold_text := "wg.shop.sold"
## An item at a selling price of 0; values `{item}`, `{count}` (1).
@export_multiline var cannot_sell_text := "wg.shop.cannot_sell"

var bag: _Bag
var dialogue: _Dialogue
var texts: _Texts
var audio: WgAudioService
var party: WgPartyService
var screens: WgScreensService
## The events service: a use leaving a common event wanted closes the
## screen, back to the map (feature 32).
var events: WgEventsService
## In the `sell` mode, what pays for the items.
var shops: WgShopsService
## `menu`, `hold` or `plant`.
var mode: StringName = &"menu"
## True once closed after a use that starts a common event: back to the
## map (feature 32).
var left_for_map := false
## In the `battle` mode, why an item cannot be used now: `func(id:
## StringName) -> String`, a key or "" (`battle_bag.gd`'s `item_refusal`).
var refusal := Callable()
## In the `hold`, `plant` and `battle` modes, the item chosen; empty if none.
var result: StringName = &""
## The ids of the pockets, in order.
var pockets: Array[StringName] = []
## The id of the pocket shown.
var pocket: StringName = &""
## What a sale is paid in (the `sell` mode, `WgShopsService.currency`);
## empty: money.
var currency := &""

## The cursor's line in the pocket shown.
var _cursor := 0
## While searching: the letters as typed, the letters looked for (a letter
## forgiven is empty: any), and the cursor in what is found.
var _searching := false
var _typed := PackedStringArray()
var _letters := PackedStringArray()
var _found_line := 0
var _shown: Array[StringName] = []
## The line in the list's first row.
var _first := 0
## True once the list changed: its rows to fill again.
var _rows_stale := true
## True while `_shown` holds what a letter typed just found.
var _found_ready := false
var _busy := false
var _missing_actions: Array[String] = []


func _on_open(args: Dictionary) -> void:
	bag = services.bag
	dialogue = services.dialogue
	texts = services.texts
	if bag == null or dialogue == null or texts == null:
		push_error("bag screen: no bag, dialogue or texts service")
		close()
		return
	audio = services.audio
	party = services.party
	screens = services.screens
	events = services.events
	shops = services.shops
	mode = StringName(args.get("mode", &"menu"))
	currency = StringName(str(args.get("currency", "")))
	if mode == &"sell" and shops == null:
		bag.log.error(&"bag", "no shops service to sell to")
		close()
		return
	refusal = args.get("refusal", Callable())
	var registering := bag.config().register and mode == &"menu"
	var wanted: Array = args.get("pockets", [])
	# Selling, unless pockets are given: no pocket that reveals, the key items.
	var hidden := mode == &"sell" and wanted.is_empty() and bag.config().sell_pockets.is_empty()
	for entry: Dictionary in bag.config().pockets:
		if (
			(registering or not entry.get("registered", false))
			and not (hidden and entry.get("reveal", false))
		):
			pockets.append(StringName(str(entry["id"])))
	if wanted.is_empty() and mode == &"battle":
		wanted = bag.config().battle_pockets
	if wanted.is_empty() and mode == &"sell":
		wanted = bag.config().sell_pockets
	if not wanted.is_empty():
		var kept: Array[StringName] = []
		for id: Variant in wanted:
			if StringName(str(id)) in pockets:
				kept.append(StringName(str(id)))
			else:
				bag.log.warn(&"bag", "no pocket '%s' to show" % id)
		pockets = kept
	if pockets.is_empty():
		bag.log.warn(&"bag", "the bag has no pocket to show")
		close()
		return
	# The pocket asked, else where this mode was left, else the first.
	var left := bag.place(mode) if bag.config().remember_place else {}
	var first := StringName(args.get("pocket", left.get("pocket", "")))
	pocket = first if first in pockets else pockets[0]
	if StringName(left.get("pocket", "")) == pocket:
		_cursor = int(left["line"])
	var tree := get_node_or_null(list) as Tree
	if tree != null:
		_Pointer.listen_rows(tree, _point_slot, _click_slot)
	if tree != null and tree.columns > 1:
		tree.set_column_expand(1, false)
	var bar := get_node_or_null(scroll_bar) as Control
	if tree != null and bar != null and bar.get_parent() == tree:
		# The rows stop short of the bar drawn over the list's right edge.
		var panel := tree.get_theme_stylebox(&"panel").duplicate() as StyleBox
		panel.content_margin_right = (
			maxf(panel.content_margin_right, 0.0)
			+ maxf(bar.size.x, bar.get_combined_minimum_size().x)
			+ 2
		)
		tree.add_theme_stylebox_override(&"panel", panel)
	bag.changed.connect(_on_bag_changed)
	bag.sorted.connect(_on_bag_sorted)
	bag.registered_changed.connect(refresh)
	refresh()


func _on_close() -> void:
	if bag == null:
		return
	if bag.changed.is_connected(_on_bag_changed):
		bag.changed.disconnect(_on_bag_changed)
		bag.sorted.disconnect(_on_bag_sorted)
		bag.registered_changed.disconnect(refresh)
	# Closed before showing a pocket: nothing to keep.
	if not pocket.is_empty() and bag.config().remember_place:
		bag.set_place(mode, pocket, _cursor)


## Left and right turn a pocket at a time, held or not.
func _repeats(key: String) -> bool:
	return key == "up" or key == "down"


func _on_input(event: InputEvent) -> bool:
	if _busy:
		return true
	if _searching:
		_search_input(event)
		return true
	if dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "confirm"):
		_act()
	elif dialogue.is_action(event, "up"):
		_move(-1)
	elif dialogue.is_action(event, "down"):
		_move(1)
	elif dialogue.is_action(event, "left"):
		_turn(-1)
	elif dialogue.is_action(event, "right"):
		_turn(1)
	elif _is_bag_action(event, "sort"):
		_sort()
	elif _is_bag_action(event, "info"):
		bag.set_info(&"compact" if bag.info() == &"wide" else &"wide")
		_show_info()
	else:
		return false
	return true


## The pointer over line `line` of the list, the Cancel line last: the
## cursor there, with its sound.
func point_at(line: int) -> void:
	if not _pointable(line) or line == _line():
		return
	_set_line(line)
	_show_selected()
	_play(&"cursor")


## A click on line `line`: the cursor there, then as confirm.
func click_on(line: int) -> void:
	if not _pointable(line):
		return
	_set_line(line)
	_show_selected()
	_play(&"confirm")
	_act()


## The pointer over, or a click on, pocket `at` of those shown: shown.
func point_at_pocket(at: int) -> void:
	if not _pointable(0) or at < 0 or at >= pockets.size() or pockets[at] == pocket:
		return
	_turn(at - pockets.find(pocket))
	_play(&"cursor")


## The id of the item under the cursor; none on the Cancel line.
func selected() -> StringName:
	return _shown[_line()] if _line() < _shown.size() else &""


## The lines of the list shown, as written: the items' names, then the
## Cancel line; what a look draws, and what a test reads.
func shown_lines() -> Array[String]:
	var lines: Array[String] = []
	for id in _shown:
		lines.append(texts.label(bag.item(id).name))
	lines.append(texts.label(cancel_line))
	return lines


## The pocket's name as shown, or what a search shows in its place.
func shown_pocket_name() -> String:
	return texts.label(
		searching_text if _searching else bag.config().pocket(pocket).get("name", String(pocket))
	)


## True while letters are typed to search the bag.
func is_searching() -> bool:
	return _searching


## Shows the pocket, or what is found, again: called whenever the bag
## changes.
func refresh() -> void:
	if _searching:
		# A letter typed found already: not found again.
		if not _found_ready:
			_shown = (
				_kept(bag.find(_letters, pockets))
				if not _letters.is_empty()
				else ([] as Array[StringName])
			)
		_found_ready = false
		_draw_list()
		return
	_shown = _kept(bag.items(pocket))
	_draw_list()


## In the `battle` mode, only the items usable in a battle.
func _kept(ids: Array[StringName]) -> Array[StringName]:
	if mode != &"battle":
		return ids
	return ids.filter(
		func(id: StringName) -> bool: return bag.item(id) != null and bag.item(id).battle_usable
	)


## The items in the list's rows, the first row's first; the Cancel line
## is none.
func shown() -> Array[StringName]:
	var tree := get_node_or_null(list) as Tree
	var rows := tree.get_root().get_child_count() if tree != null and tree.get_root() != null else 0
	return _shown.slice(_first, mini(_first + rows, _shown.size()))


## Shows `_shown`, then the Cancel line: the pocket, or what is found.
func _draw_list() -> void:
	if _searching:
		_found_line = clampi(_found_line, 0, _shown.size())
	else:
		_cursor = clampi(_cursor, 0, _shown.size())
	var name_label := get_node_or_null(pocket_name) as Label
	if name_label != null:
		name_label.text = texts.label(
			(
				searching_text
				if _searching
				else bag.config().pocket(pocket).get("name", String(pocket))
			)
		)
	var typed := get_node_or_null(search) as Label
	if typed != null:
		typed.visible = _searching
		typed.text = "".join(_typed)
	var tree := get_node_or_null(list) as Tree
	if tree != null:
		var root := tree.get_root() if tree.get_root() != null else tree.create_item()
		# Only the rows in view: the reference fills nine buttons.
		var rows := mini(_shown.size() + 1, maxi(shown_rows, 1))
		while root.get_child_count() < rows:
			var row := tree.create_item(root)
			if tree.columns > 1:
				row.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
		while root.get_child_count() > rows:
			root.get_child(root.get_child_count() - 1).free()
		if tree.columns > 1:
			# The column as wide as the longest count of the list, each
			# measured once: a pocket holds few different ones.
			var font := tree.get_theme_font(&"font")
			var font_size := tree.get_theme_font_size(&"font_size")
			var widest := float(count_width)
			var measured: Dictionary[String, bool] = {}
			for id in _shown:
				var count := _count_text(id)
				if not measured.has(count):
					measured[count] = true
					widest = maxf(
						widest,
						(
							font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
							+ 2 * tree.get_theme_constant(&"h_separation")
						)
					)
			tree.set_column_custom_minimum_width(1, ceili(widest))
	_rows_stale = true
	_show_selected()


## `×N`, or nothing for an item one holds once.
func _count_text(id: StringName) -> String:
	var item := bag.item(id)
	return "×%d" % bag.count(id) if item.consumed or item.stacks else ""


## Moves the view to keep the cursor in it, as little as it can; fills the
## rows again only when the view moved. The Cancel line ends the list.
func _show_rows() -> void:
	var tree := get_node_or_null(list) as Tree
	var lines := _shown.size() + 1
	var rows := (
		tree.get_root().get_child_count()
		if tree != null and tree.get_root() != null
		else mini(lines, maxi(shown_rows, 1))
	)
	var line := _line()
	var first := clampi(_first, 0, maxi(lines - rows, 0))
	if line < first:
		first = line
	elif line >= first + rows:
		first = line - rows + 1
	if (_rows_stale or first != _first) and tree != null:
		for slot in rows:
			var at := first + slot
			var row := tree.get_root().get_child(slot)
			if at < _shown.size():
				row.set_text(0, texts.label(bag.item(_shown[at]).name))
				if tree.columns > 1:
					row.set_text(1, _count_text(_shown[at]))
			else:
				row.set_text(0, texts.label(cancel_line))
				if tree.columns > 1:
					row.set_text(1, "")
	_first = first
	_rows_stale = false
	var bar := get_node_or_null(scroll_bar) as ScrollBar
	if bar != null:
		bar.max_value = lines
		bar.page = rows
		bar.value = first
		bar.visible = lines > rows


## Moves the cursor, round the items and the Cancel line.
func _move(step: int) -> void:
	_set_line(wrapi(_line() + step, 0, _shown.size() + 1))
	_show_selected()


## The cursor's line in the list shown: the pocket's, or what is found.
func _line() -> int:
	return _found_line if _searching else _cursor


func _set_line(line: int) -> void:
	if _searching:
		_found_line = line
	else:
		_cursor = line


func _turn(step: int) -> void:
	pocket = pockets[wrapi(pockets.find(pocket) + step, 0, pockets.size())]
	_cursor = 0
	_first = 0
	refresh()


func _show_selected() -> void:
	var id := selected()
	var item := bag.item(id) if not id.is_empty() else null
	_show_rows()
	var tree := get_node_or_null(list) as Tree
	if (
		tree != null
		and tree.get_root() != null
		and _line() - _first < tree.get_root().get_child_count()
	):
		tree.get_root().get_child(_line() - _first).select(0)
	var shown_icon := get_node_or_null(icon) as TextureRect
	if shown_icon != null:
		shown_icon.texture = item.icon if item != null else null
	var shown_description := get_node_or_null(description) as Label
	if shown_description != null:
		shown_description.text = texts.label(item.description) if item != null else ""
	var shown_price := get_node_or_null(price) as Label
	if shown_price != null:
		shown_price.visible = mode == &"sell" and item != null
		if shown_price.visible:
			shown_price.text = texts.label(
				shops.money_text(price_text), {"money": shops.sell_price(id)}
			)
	_show_info()


## The description shown only when the bag shows the item `wide`.
func _show_info() -> void:
	var shown_description := get_node_or_null(description) as CanvasItem
	if shown_description != null:
		shown_description.visible = bag.info() == &"wide"


## Asks what to do with the item under the cursor, and does it; on the
## Cancel line, closes.
func _act() -> void:
	var id := selected()
	if id.is_empty():
		close()
		return
	var item := bag.item(id)
	if mode == &"battle":
		var refused := str(refusal.call(id)) if refusal.is_valid() else ""
		if refused.is_empty():
			result = id
			close()
			return
		_busy = true
		await dialogue.say(refused, {"values": {"player": _player_name(), "item": item.name}})
		_busy = false
		return
	if mode == &"hold" or mode == &"plant":
		if item.holdable if mode == &"hold" else item.data.has("berry"):
			result = id
			close()
		else:
			take_quietly()
			if audio != null:
				audio.play(&"buzzer")
		return
	if mode == &"sell":
		_busy = true
		_show_details(false)
		await _sell(id, item)
		_show_details(true)
		_busy = false
		return
	var choices: Array = []
	var answers: Array[StringName] = []
	if bag.can_use(id):
		choices.append(use_choice)
		answers.append(&"use")
	if item.holdable and _can_give():
		choices.append(give_choice)
		answers.append(&"give")
	if bag.is_registered(id):
		choices.append(unregister_choice)
		answers.append(&"unregister")
	elif bag.config().register and item.usable:
		choices.append(register_choice)
		answers.append(&"register")
	if item.consumed:
		choices.append(toss_choice)
		answers.append(&"toss")
	choices.append(cancel_choice)
	answers.append(&"cancel")
	_busy = true
	_show_details(false)
	var picked := await _choose(selected_text, choices, {"item": item.name})
	match answers[picked] if picked >= 0 else &"cancel":
		&"use":
			await bag.use(id)
			if events != null and events.commons.is_common_wanted():
				left_for_map = true
				close()
				return
		&"give":
			await _give(id)
		&"register":
			await _register(id, item)
		&"unregister":
			bag.unregister(id)
		&"toss":
			await _toss(id, item)
	_show_details(true)
	_busy = false


## The player's name, for a refusal's words.
func _player_name() -> String:
	var player: WgTrainerService = services.trainer if services != null else null
	return str(player.name) if player != null else ""


## True if a Pokémon of the party, not an egg, could hold an item, and the
## party screen can open.
func _can_give() -> bool:
	if party == null or screens == null or screens.scene_path(&"party").is_empty():
		return false
	for pokemon: WgPokemon in party.all():
		if not pokemon.is_egg():
			return true
	return false


## Opens the party screen to choose who holds the item, and waits for it.
func _give(id: StringName) -> void:
	var opened: WgScreen = screens.open(&"party", {"mode": &"give", "item": id})
	if opened != null and not opened.is_closed():
		await opened.closed


## Asks where to register the item: a key, or a favourite; the cancel
## key registers nothing.
func _register(id: StringName, item: WgItem) -> void:
	var keys: Array[StringName] = [&"up", &"left", &"down", &"right", &""]
	var picked := await _choose(
		register_text,
		[up_choice, left_choice, down_choice, right_choice, favourite_choice],
		{"item": item.name},
		keys.size()
	)
	if picked >= 0 and picked < keys.size():
		bag.register(id, keys[picked])


## Asks how to sort the pocket shown, sorts it and says so (favourites
## first says nothing), or searches; the sorts need two items, the search
## one in the pockets shown; with neither, refused with the `buzzer` sound.
func _sort() -> void:
	var choices: Array = []
	var ways: Array[StringName] = []
	if _shown.size() >= 2:
		choices.append_array([by_name_choice, by_number_choice])
		ways.append_array([&"name", &"number"])
		if bag.config().register and not bag.config().pocket(pocket).get("registered", false):
			choices.append(favourites_first_choice)
			ways.append(&"favourites")
	if not bag.find(PackedStringArray([""]), pockets).is_empty():
		choices.append(search_choice)
		ways.append(&"search")
	if choices.is_empty():
		# The buzzer alone: the key refused is taken without its own sound.
		take_quietly()
		if audio != null:
			audio.play(&"buzzer")
		return
	choices.append(cancel_choice)
	# The message box, above, takes the keys meanwhile.
	_show_details(false)
	var picked := await _choose(sort_text, choices)
	if picked >= 0 and picked < ways.size() and ways[picked] == &"search":
		_show_details(true)
		_start_search()
		return
	if picked >= 0 and picked < ways.size():
		bag.sort(pocket, ways[picked])
		if ways[picked] != &"favourites":
			await dialogue.say(
				sorted_by_name_text if ways[picked] == &"name" else sorted_by_number_text
			)
	_show_details(true)


func _start_search() -> void:
	_searching = true
	_typed.clear()
	_letters.clear()
	_found_line = 0
	_first = 0
	refresh()


## Leaves the search: on `id`, in its pocket, the cursor on it; with none,
## where the bag was.
func _end_search(id: StringName) -> void:
	_searching = false
	_first = 0
	if not id.is_empty():
		pocket = bag.item(id).pocket
		_cursor = bag.items(pocket).find(id)
	refresh()


## A key while searching: a letter typed (a space too, before it confirms),
## Backspace; confirm (Enter), cancel, up and down; the others do nothing.
func _search_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	# A modifier alone types nothing, and a game may give it a key's role
	# (Studio's left Shift cancels): an upper case letter is typed with it.
	if key != null and key.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]:
		return
	if key != null and key.pressed:
		if key.keycode == KEY_BACKSPACE:
			if not _typed.is_empty():
				_typed.remove_at(_typed.size() - 1)
				_letters.remove_at(_letters.size() - 1)
				refresh()
			return
		if key.unicode >= 32 and not key.ctrl_pressed and not key.meta_pressed:
			if not key.echo:
				_type(char(key.unicode))
			return
	if dialogue.is_action(event, "cancel"):
		_end_search(&"")
	elif dialogue.is_action(event, "confirm"):
		_end_search(selected())
	elif dialogue.is_action(event, "up"):
		_move(-1)
	elif dialogue.is_action(event, "down"):
		_move(1)


## Types `letter`; one that would leave nothing found stands for any.
func _type(letter: String) -> void:
	if _typed.size() >= SEARCH_LENGTH:
		return
	var letters := _letters.duplicate()
	letters.append(letter)
	var found := _kept(bag.find(letters, pockets))
	if found.is_empty():
		letters[letters.size() - 1] = ""
		found = _kept(bag.find(letters, pockets))
	_typed.append(letter)
	_letters = letters
	_found_line = 0
	_first = 0
	# Found once, not again to show it.
	_shown = found
	_found_ready = true
	refresh()


## Asks `text` (its placeholders `values`) with `choices`, returning the
## one taken: in the message box (`Wildgrass.dialogue.ask()`). `cancel`, what
## the cancel key answers (the last choice without it). A look asks its own
## way.
func _choose(text: String, choices: Array, values := {}, cancel := -1) -> int:
	var options := {"values": values}
	if cancel >= 0:
		options["cancel"] = cancel
	return await dialogue.ask(text, choices, options)


## True if `event` presses the bag config's action `key`; an action Godot
## does not have is logged once, an empty one does nothing.
func _is_bag_action(event: InputEvent, key: String) -> bool:
	var action: String = bag.config().actions.get(key, "")
	if action.is_empty():
		return false
	if not InputMap.has_action(action):
		if action not in _missing_actions:
			_missing_actions.append(action)
			bag.log.warn(&"bag", "no input action '%s' (bag config, actions.%s)" % [action, key])
		return false
	return event.is_action_pressed(action)


func _show_details(shown: bool) -> void:
	var node := get_node_or_null(details) as CanvasItem
	if node != null:
		node.visible = shown


## How many, unless there is one, then Yes or No.
func _toss(id: StringName, item: WgItem) -> void:
	var count := 1
	if bag.count(id) > 1:
		var asked: Variant = await dialogue.ask_number(
			toss_count_text,
			{"min": 1, "max": bag.count(id), "default": 1, "values": {"item": item.name_for(2)}}
		)
		if asked == null:
			return
		count = asked
	if await dialogue.confirm(
		toss_confirm_text, {"values": {"item": item.name_for(count), "count": count}}
	):
		bag.remove(id, count)


## Sells `id`, as the reference: refused at a selling price of 0; else how
## many, from 1, the money it brings beside the number, then Yes or No. The
## money full, the `buzzer` sound.
func _sell(id: StringName, item: WgItem) -> void:
	var paid := shops.sell_price(id)
	if paid <= 0:
		await dialogue.say(cannot_sell_text, {"values": {"item": item.name, "count": 1}})
		return
	var most := shops.most_sold(id)
	if most <= 0:
		take_quietly()
		if audio != null:
			audio.play(&"buzzer")
		return
	var vowel := WgShopScreen.begins_with_vowel(texts.label(item.name))
	var options := shops.cost_options(paid)
	options.merge({"min": 1, "max": most, "default": 1})
	options["values"] = {"item": item.name_for(2), "vowel": vowel}
	var asked: Variant = await dialogue.ask_number(sell_count_text, options)
	if asked == null:
		return
	var count := int(asked)
	var values := {"count": count, "item": item.name_for(count), "money": count * paid}
	var confirmed := shops.money_text(sell_confirm_text)
	if await dialogue.confirm(confirmed, {"values": values}) and shops.sell(id, count):
		await dialogue.say(shops.money_text(sold_text), {"values": values})


func _on_bag_changed(_id: StringName, _count: int) -> void:
	refresh()


func _on_bag_sorted(_pocket: StringName) -> void:
	refresh()


func _takes_pointer_keys() -> bool:
	return true


## The line a row of the list shows, `slot` the row's place in it.
func _line_at(slot: int) -> int:
	return _first + slot


func _point_slot(slot: int) -> void:
	point_at(_line_at(slot))


func _click_slot(slot: int) -> void:
	click_on(_line_at(slot))


## The pointer is read on a line of the list, nothing running, not while
## letters are typed.
func _pointable(line: int) -> bool:
	return not _busy and not _searching and not is_closed() and line >= 0 and line <= _shown.size()


func _play(role: StringName) -> void:
	if audio != null:
		audio.play(role)
