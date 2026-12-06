## A world for the bag screen's tests: three pockets (Medicine, Key Items,
## Berries), a usable Potion with a plural and an icon, an Antidote, and a
## Bell kept once used; and what the tests do on the screen and read from it.
extends "res://tests/support/walking_world.gd"

## The Potion's icon.
var potion_icon: Texture2D
## The suite the world is built for: `rows()` asserts through it.
var _suite: GdUnitTestSuite


func _init(suite: GdUnitTestSuite) -> void:
	super(suite)
	_suite = suite
	(
		sandbox
		. write_json(
			"config/bag.json",
			{
				"pockets":
				[
					{"id": "medicine", "name": "Medicine"},
					{"id": "key_items", "name": "Key Items"},
					{"id": "berries", "name": "Berries"},
				]
			}
		)
	)
	potion_icon = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	var potion := item(&"potion", "Potion", &"medicine", "Heals 20 HP.")
	potion.plural = "Potions"
	potion.icon = potion_icon
	potion.usable = true
	item(&"antidote", "Antidote", &"medicine", "Cures poison.")
	item(&"bell", "Bell", &"key_items", "It rings.").consumed = false


## Registers an item in `pocket`.
func item(id: StringName, item_name: String, pocket: StringName, description: String) -> WgItem:
	var made := WgItem.new()
	made.id = id
	made.name = item_name
	made.pocket = pocket
	made.description = description
	items.register(made)
	return made


## Opens the bag on `pocket`.
func open(pocket: StringName = &"medicine") -> WgBagScreen:
	return screens.open(&"bag", {"pocket": pocket}) as WgBagScreen


## Opens the bag in `mode`, with `more` arguments.
func open_in(mode: StringName, more := {}) -> WgBagScreen:
	var args := {"mode": mode}
	args.merge(more)
	return screens.open(&"bag", args) as WgBagScreen


## Presses `action` once.
func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	screens.handle_input(event)


## Writes the message under way at once.
func write() -> void:
	dialogue.box.set_process(false)
	dialogue.box.advance(10.0)


## The message as shown.
func box_text() -> String:
	return dialogue.box.shown_text()


## The choices shown.
func choices() -> Array[String]:
	var shown: Array[String] = []
	for child: Node in dialogue.box.get_node("Choices").get_children():
		if (child as Button).visible:
			shown.append((child as Button).text)
	return shown


## Moves `answer` choices down, then confirms.
func pick(answer: int) -> void:
	for step in answer:
		press("ui_down")
	press("ui_accept")


## Types `text`, a key for each letter.
func type(text: String) -> void:
	for letter in text:
		var event := InputEventKey.new()
		event.keycode = (
			OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE
		)
		event.unicode = letter.unicode_at(0)
		event.pressed = true
		screens.handle_input(event)


## The items' rows, the Cancel line aside.
func rows(screen: WgBagScreen) -> Array:
	var shown := []
	for row: TreeItem in (screen.get_node("Box/List") as Tree).get_root().get_children():
		shown.append([row.get_text(0), row.get_text(1)])
	_suite.assert_array(shown.back()).is_equal(["Cancel", ""])
	return shown.slice(0, -1)


## The items' names, the Cancel line aside.
func names(screen: WgBagScreen) -> Array:
	return rows(screen).map(func(row: Array) -> String: return row[0])


func pocket_name(screen: WgBagScreen) -> String:
	return (screen.get_node("Box/Pocket/Name") as Label).text


func selected_row(screen: WgBagScreen) -> String:
	return (screen.get_node("Box/List") as Tree).get_selected().get_text(0)


## A Potion, an Elixir and an Antidote in the bag, in that order.
func three_medicines() -> void:
	item(&"elixir", "Elixir", &"medicine", "Restores PP.")
	for id: StringName in [&"potion", &"elixir", &"antidote"]:
		bag.add(id)


## The bag's config made of `pockets` and `more` (by default Medicine and a
## pocket of the registered items), the three medicines, the Elixir usable.
func registering(
	pockets := [
		{"id": "medicine", "name": "Medicine"},
		{"id": "favourites", "name": "Favourites", "registered": true}
	],
	more := {}
) -> void:
	var bag_config := {"pockets": pockets}
	bag_config.merge(more)
	sandbox.write_json("config/bag.json", bag_config)
	three_medicines()
	(items.item(&"elixir") as WgItem).usable = true
