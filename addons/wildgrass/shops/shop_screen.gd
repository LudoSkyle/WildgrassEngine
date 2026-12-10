## A shop (feature 34): its goods with their prices, the one under the
## cursor below (its icon, name and description, how many the bag holds,
## and in a limited shop how many are left), the player's money. Confirm
## buys, asking in the message box in the reference's order and words;
## cancel leaves. The engine's scene uses Godot's default theme; a game
## points `wildgrass/screens/shop` to its own.
##
## `Wildgrass.shops.open(goods, options)` opens it; arguments: `goods` (item
## ids, or a limited shop's id), `prices` (item id -> price), `background`
## (false hides the backdrop), and the services (the engine's).
class_name WgShopScreen
extends WgScreen

const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

@export_group("Nodes")
## Hidden when the shop is opened with `background` false.
@export var background: NodePath = ^"Panel"
## The `Label` of the player's money.
@export var money: NodePath = ^"Box/Money"
## The `Tree` of the goods: their names, then their prices; only the rows
## in view, `shown_rows` at most, filled as the cursor moves.
@export var list: NodePath = ^"Box/List"
## A `ScrollBar`: where the rows in view stand in the list.
@export var scroll_bar: NodePath = ^"Box/List/Bar"
## The good under the cursor: its icon, name, description, how many the bag
## holds, how many are left; hidden while the message box asks.
@export var details: NodePath = ^"Box/Details"
@export var icon: NodePath = ^"Box/Details/Icon"
@export var good_name: NodePath = ^"Box/Details/Lines/Name"
@export var description: NodePath = ^"Box/Details/Lines/Description"
@export var held: NodePath = ^"Box/Details/Lines/Held"
@export var in_stock: NodePath = ^"Box/Details/Lines/Stock"
## The rows in view at once.
@export var shown_rows := 4

@export_group("Texts")
## The money (`{money}`), and a good's price (`{money}`).
@export var money_text := "wg.money.amount"
@export var price_text := "wg.money.amount"
## How many the bag holds, how many are left: `{count}`.
@export var held_text := "wg.shop.held"
@export var in_stock_text := "wg.shop.in_stock"
## Said on a good the money does not pay for.
@export_multiline var no_money_text := "wg.shop.no_money"
## Said when the bag takes no more of it.
@export_multiline var full_text := "wg.shop.full"
## Asked for an item bought one at a time: `{count}` (1), `{item}`,
## `{money}`; for a TM (an item of kind `tech`): `{number}`, the figures of
## its name, `{move}`, `{money}`.
@export_multiline var one_text := "wg.shop.one"
@export_multiline var tm_text := "wg.shop.tm"
## Asked with the number: `{item}`, its plural name; `{vowel}` true if its
## name begins with a vowel (a language's article).
@export_multiline var how_many_text := "wg.shop.how_many"
## Asked once the number is chosen: `{count}`, `{item}`, its name for that
## count, `{money}`, what they cost.
@export_multiline var confirm_text := "wg.shop.confirm"
## Said as the money is taken.
@export_multiline var thanks_text := "wg.shop.thanks"
## Said with the bonus: `{item}`, its name for `{count}`.
@export_multiline var bonus_text := "wg.shop.bonus"

var shops: WgShopsService
var bag: WgBagService
var dialogue: _Dialogue
var texts: _Texts
var audio: WgAudioService
var moves: WgMovesService
## The items bought, each once, in the order first bought.
var bought: Array[StringName] = []
## True if the shop closed itself, nothing left to show.
var sold_out := false

var _goods: Variant = []
var _prices: Dictionary = {}
## The lines shown: `{id, price, count}` (`WgShopsService.lines()`).
var _lines: Array[Dictionary] = []
var _cursor := 0
## The line in the list's first row.
var _first := 0
var _busy := false


func _on_open(args: Dictionary) -> void:
	shops = services.shops
	bag = services.bag
	dialogue = services.dialogue
	texts = services.texts
	audio = services.audio
	moves = services.moves
	if shops == null or bag == null or dialogue == null or texts == null:
		push_error("shop screen: no shops, bag, dialogue or texts service")
		close()
		return
	_goods = args.get("goods", [])
	_prices = args.get("prices", {})
	var backdrop := get_node_or_null(background) as CanvasItem
	if backdrop != null:
		backdrop.visible = args.get("background", true)
	bag.money_changed.connect(_show_money)
	_show_money(bag.money)
	refresh()
	if _lines.is_empty():
		close()


func _on_close() -> void:
	if bag != null and bag.money_changed.is_connected(_show_money):
		bag.money_changed.disconnect(_show_money)


func _repeats(key: String) -> bool:
	return key == "up" or key == "down"


func _on_input(event: InputEvent) -> bool:
	if _busy:
		return true
	if dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "confirm"):
		_buy()
	elif dialogue.is_action(event, "up"):
		_move(-1)
	elif dialogue.is_action(event, "down"):
		_move(1)
	else:
		return false
	return true


## The line under the cursor: `{id, price, count}`.
func selected() -> Dictionary:
	return _lines[_cursor] if _cursor < _lines.size() else {}


## The lines shown, `{id, price, count}`, in order.
func lines() -> Array[Dictionary]:
	return _lines.duplicate()


## The goods' names and prices, as written: what a look draws, and what a
## test reads.
func shown_lines() -> Array[Array]:
	var shown: Array[Array] = []
	for line in _lines:
		shown.append([_name_of(line), texts.label(price_text, {"money": line["price"]})])
	return shown


## Works the lines out again (after a purchase), the cursor kept on its
## line, held in the list.
func refresh() -> void:
	_lines = shops.lines(_goods, _prices)
	_cursor = clampi(_cursor, 0, maxi(_lines.size() - 1, 0))
	var tree := get_node_or_null(list) as Tree
	if tree != null:
		var root := tree.get_root() if tree.get_root() != null else tree.create_item()
		var rows := mini(_lines.size(), maxi(shown_rows, 1))
		while root.get_child_count() < rows:
			var row := tree.create_item(root)
			if tree.columns > 1:
				row.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
		while root.get_child_count() > rows:
			root.get_child(root.get_child_count() - 1).free()
		if tree.columns > 1:
			tree.set_column_expand(1, false)
	_show_selected(true)


func _move(step: int) -> void:
	if _lines.is_empty():
		return
	_cursor = wrapi(_cursor + step, 0, _lines.size())
	_show_selected(false)


## The rows in view kept round the cursor, as little moved as it can; the
## good under it below.
func _show_selected(again: bool) -> void:
	var tree := get_node_or_null(list) as Tree
	var rows := (
		tree.get_root().get_child_count()
		if tree != null and tree.get_root() != null
		else mini(_lines.size(), maxi(shown_rows, 1))
	)
	var first := clampi(_first, 0, maxi(_lines.size() - rows, 0))
	if _cursor < first:
		first = _cursor
	elif rows > 0 and _cursor >= first + rows:
		first = _cursor - rows + 1
	if (again or first != _first) and tree != null:
		var written := shown_lines()
		for slot in rows:
			var row := tree.get_root().get_child(slot)
			row.set_text(0, written[first + slot][0])
			if tree.columns > 1:
				row.set_text(1, written[first + slot][1])
	_first = first
	if tree != null and _cursor - _first < rows:
		tree.get_root().get_child(_cursor - _first).select(0)
	var bar := get_node_or_null(scroll_bar) as ScrollBar
	if bar != null:
		bar.max_value = _lines.size()
		bar.page = rows
		bar.value = first
		bar.visible = _lines.size() > rows
	_show_good()


## The good under the cursor: its icon, name, description, how many the
## bag holds, how many are left in a limited shop.
func _show_good() -> void:
	var line := selected()
	var item := bag.item(line["id"]) if not line.is_empty() else null
	var shown_icon := get_node_or_null(icon) as TextureRect
	if shown_icon != null:
		shown_icon.texture = item.icon if item != null else null
	var written := {
		good_name: texts.label(item.name) if item != null else "",
		description: texts.label(item.description) if item != null else "",
		held: texts.label(held_text, {"count": bag.count(line["id"])}) if item != null else "",
		in_stock: texts.label(in_stock_text, {"count": line.get("count", 0)}),
	}
	for path: NodePath in written:
		var label := get_node_or_null(path) as Label
		if label != null:
			label.text = written[path]
	var stock := get_node_or_null(in_stock) as CanvasItem
	if stock != null:
		stock.visible = int(line.get("count", WgShopsService.UNLIMITED)) != WgShopsService.UNLIMITED


func _show_money(amount: int) -> void:
	var label := get_node_or_null(money) as Label
	if label != null:
		label.text = texts.label(money_text, {"money": amount})


## Buys the good under the cursor as the reference: the money checked; an
## item not consumed one at a time, Yes or No; another, how many (1 to
## `WgShopsService.most()`, its cost beside it), then Yes or No. Bought:
## "thank you", the money taken, the `buy` sound, the items in the bag,
## the bonus; a limited shop's count down.
func _buy() -> void:
	var line := selected()
	if line.is_empty():
		return
	_busy = true
	_show_details(false)
	var count: Variant = await _asked(line)
	if count != null and not is_closed():
		await _pay(line, int(count))
	_busy = false
	if not is_closed():
		_show_details(true)


## How many the player buys, or null.
func _asked(line: Dictionary) -> Variant:
	var id: StringName = line["id"]
	var item := bag.item(id)
	var price: int = line["price"]
	if bag.money < price:
		await dialogue.say(no_money_text)
		return null
	if not item.consumed and item.kind == &"tech":
		var taught := {"number": _figures(texts.label(item.name)), "move": _move_of(item)}
		taught["money"] = price
		return 1 if await dialogue.confirm(tm_text, {"values": taught}) else null
	if not item.consumed:
		var one := {"count": 1, "item": item.name, "money": price}
		return 1 if await dialogue.confirm(one_text, {"values": one}) else null
	var most := shops.most(line)
	if most <= 0:
		await dialogue.say(full_text)
		return null
	var plural := item.name_for(2)
	var count: Variant = await (
		dialogue
		. ask_number(
			how_many_text,
			{
				"min": 1,
				"max": most,
				"default": 1,
				"cost": price,
				"values": {"item": plural, "vowel": _begins_with_vowel(texts.label(item.name))},
			}
		)
	)
	if count == null or is_closed():
		return null
	var values := {"count": count, "item": item.name_for(count), "money": count * price}
	return count if await dialogue.confirm(confirm_text, {"values": values}) else null


func _pay(line: Dictionary, count: int) -> void:
	var id: StringName = line["id"]
	var cost := count * int(line["price"])
	if not bag.can_add(id, count) or bag.money < cost:
		return
	await dialogue.say(thanks_text)
	if is_closed() or not bag.spend(cost):
		return
	if audio != null:
		audio.play(&"buy")
	bag.add(id, count)
	if id not in bought:
		bought.append(id)
	await _bonus(id, count)
	if int(line["count"]) != WgShopsService.UNLIMITED:
		shops.unstock(StringName(_goods), {id: count})
	refresh()
	if _lines.is_empty():
		sold_out = true
		close()


## The shops config's bonus: one of its item for every `every` of its kind
## bought at once, if the bag takes them.
func _bonus(id: StringName, count: int) -> void:
	var bonus := shops.config().bonus
	var every := int(bonus.get("every", 0))
	var gift := StringName(str(bonus.get("item", "")))
	if (
		every <= 0
		or bag.item(id).kind != StringName(str(bonus.get("kind", "")))
		or not bag.add(gift, count / every)
	):
		return
	var given := bag.item(gift)
	await dialogue.say(
		bonus_text, {"values": {"item": given.name_for(count / every), "count": count / every}}
	)


func _name_of(line: Dictionary) -> String:
	var item := bag.item(line["id"])
	return texts.label(item.name) if item != null else str(line["id"])


func _move_of(item: WgItem) -> String:
	var move := moves.find(StringName(str(item.data.get("move", "")))) if moves != null else null
	return texts.label(move.name) if move != null else ""


func _show_details(shown: bool) -> void:
	var node := get_node_or_null(details) as CanvasItem
	if node != null:
		node.visible = shown


## The figures of `text`: a TM's number in its name.
static func _figures(text: String) -> String:
	var kept := ""
	for letter in text:
		if letter >= "0" and letter <= "9":
			kept += letter
	return kept


## As the reference's article: the name begins with A, E, I, O, U or Y.
static func _begins_with_vowel(text: String) -> bool:
	return not text.is_empty() and text[0] in ["A", "E", "I", "O", "U", "Y"]
