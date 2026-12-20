## A world for the PC's box screen's tests (feature 37): Pichu, Eevee and
## Ralts with a two-drawing icon, a front picture, a number and a type, a
## Potion and an Oran Berry to hold, the screen's keys in the `boxes`
## config; and what the tests do on the screen and read from it.
extends "res://tests/support/walking_world.gd"

## The `boxes` config's keys, actions added to the input map for the test.
const VIEW_KEY := "test_pc_view"
const MODE_KEY := "test_pc_mode"
const MARKED_KEY := "test_pc_marked"
const PREVIOUS_KEY := "test_pc_previous_battle"
const NEXT_KEY := "test_pc_next_battle"
const DETAILS_KEY := "test_pc_details"
const KEYS: Array[String] = [VIEW_KEY, MODE_KEY, MARKED_KEY, PREVIOUS_KEY, NEXT_KEY, DETAILS_KEY]
## Each species' number (Ralts' made short) and types.
const NUMBERS := {&"pichu": 172, &"eevee": 133, &"ralts": 28}
const TYPES := {&"pichu": [&"electric"], &"eevee": [&"normal"], &"ralts": [&"psychic", &"fairy"]}

## The keys taken with their own sound (not quietly), in order.
var loud: Array[String] = []
## Two drawings side by side, 16 pixels each: every species' icon.
var sheet: Texture2D
## Every species' front picture, and every egg's.
var front: Texture2D
var egg_front: Texture2D
## The suite the world is built for: `choose()` asserts through it.
var _suite: GdUnitTestSuite
var _names := Translation.new()


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []
	var prepared: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)

	func prepare(role: StringName) -> void:
		prepared.append(role)


func _init(suite: GdUnitTestSuite) -> void:
	super(suite)
	_suite = suite
	trainer.reset()
	pokemon.reset()
	sandbox.write_json(
		"config/bag.json",
		{"pockets": [{"id": "medicine", "name": "Medicine"}, {"id": "berries", "name": "Berries"}]}
	)
	sandbox.write_json("config/party.json", {"hold_pockets": ["berries", "medicine"]})
	var actions := {
		"switch_view": VIEW_KEY,
		"switch_mode": MODE_KEY,
		"move_marked": MARKED_KEY,
		"previous_battle": PREVIOUS_KEY,
		"next_battle": NEXT_KEY,
		"details": DETAILS_KEY,
	}
	sandbox.write_json("config/boxes.json", {"actions": actions})
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_names.locale = "en"
	for id: String in ["pichu", "eevee", "ralts"]:
		_names.add_message("test.species.%s" % id, id.capitalize())
	TranslationServer.add_translation(_names)
	sheet = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	front = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	egg_front = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	for id: StringName in [&"electric", &"normal", &"psychic", &"fairy"]:
		var type := WgType.new()
		type.id = id
		type.name = String(id).capitalize()
		types.register(type)
	var ability := WgAbility.new()
	ability.id = &"static"
	ability.name = "Static"
	abilities.register(ability)
	for id: StringName in [&"pichu", &"eevee", &"ralts"]:
		_species(id)
	var move := WgMove.new()
	move.id = &"tackle"
	move.pp = 30
	moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	nature.name = "Hardy"
	natures.register(nature)
	for item: Array in [
		[&"potion", "Potion", &"medicine"], [&"oran_berry", "Oran Berry", &"berries"]
	]:
		var made := WgItem.new()
		made.id = item[0]
		made.name = item[1]
		made.pocket = item[2]
		made.holdable = true
		items.register(made)
	var taken := loud
	screens.input_taken.connect(
		func(event: InputEvent) -> void:
			if not event.has_meta(&"quiet") and event is InputEventAction:
				taken.append(str((event as InputEventAction).action))
	)


func cleanup() -> void:
	for action: String in KEYS:
		InputMap.erase_action(action)
	TranslationServer.remove_translation(_names)
	super()


## A Pokémon of `species`: `options` its `held` item, `hp`, `egg` steps.
func made(species_id: StringName, options := {}) -> WgPokemon:
	var made_one := pokemon.make(species_id, 10, {"moves": [&"tackle"]})
	made_one.held_item = options.get("held", &"")
	if options.has("hp"):
		made_one.hp = options["hp"]
	made_one.steps_left = options.get("egg", 0)
	# Its code drawn at random: never shiny unless a test makes it so.
	made_one.set_shiny(false)
	return made_one


## Pokémon of the party, in order: species, or `[species, options]`.
func fill_party(listed: Array) -> void:
	for entry: Variant in listed:
		var given: Array = entry if entry is Array else [entry]
		party.add(made(given[0], given[1] if given.size() > 1 else {}))


## A Pokémon put in `box` at `slot`, healed as it is stored.
func stored(box: int, slot: int, species_id: StringName, options := {}) -> WgPokemon:
	var made_one := made(species_id, options)
	boxes.put(box, slot, made_one)
	return made_one


func open() -> WgBoxesScreen:
	return screens.open(&"boxes") as WgBoxesScreen


func press(action: String, times := 1) -> void:
	for _time in times:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		screens.handle_input(event)


## Writes the message under way at once.
func write() -> void:
	dialogue.box.set_process(false)
	dialogue.box.advance(10.0)


func box_text() -> String:
	return dialogue.box.shown_text()


## The choices asked, those scrolled out of the box's room too.
func choices() -> Array[String]:
	var asked: Array[String] = []
	for button: Node in dialogue.box.get_node("Choices").find_children("*", "Button", true, false):
		if (button as Button).toggle_mode:
			asked.append((button as Button).text)
	return asked


## Asks what to do with what the cursor is on, then takes the choice
## `what`, its words; lets what follows begin.
func choose(what: String) -> void:
	press("ui_accept")
	write()
	var at := choices().find(what)
	(
		_suite
		. assert_int(at)
		. override_failure_message("no choice %s in %s" % [what, choices()])
		. is_greater_equal(0)
	)
	press("ui_down", at)
	press("ui_accept")
	await settle()


## Answers the message shown, written at once.
func answer() -> void:
	write()
	press("ui_accept")
	await settle()


func settle() -> void:
	for _frame in 3:
		await _suite.get_tree().process_frame


## Where the cursor is: `box 7`, `party 2` or `name`.
func where(screen: WgBoxesScreen) -> String:
	match screen.zone:
		WgBoxesScreen.Zone.BOX:
			return "box %d" % screen.index
		WgBoxesScreen.Zone.PARTY:
			return "party %d" % screen.index
		WgBoxesScreen.Zone.BATTLE:
			return "battle %d" % screen.index
	return "name"


func box_place(screen: WgBoxesScreen, slot: int) -> WgBoxPlace:
	return screen.get_node("Box/Places").get_child(slot) as WgBoxPlace


func party_place(screen: WgBoxesScreen, slot: int) -> WgBoxPlace:
	return screen.get_node("Party").get_child(slot) as WgBoxPlace


func held(place: WgBoxPlace) -> bool:
	return (place.get_node("Held") as CanvasItem).visible


func prompt(screen: WgBoxesScreen) -> String:
	var shown := screen.get_node("Prompt") as Label
	return shown.text if shown.visible else ""


func label(screen: WgBoxesScreen, path: String) -> String:
	return (screen.get_node(path) as Label).text


func species_of(listed: Array[WgPokemon]) -> Array:
	return listed.map(func(one: WgPokemon) -> StringName: return one.species)


## Lifts the Pokémon under the cursor (its Move).
func lift() -> void:
	await choose("Move")


## An audio service that records what it plays, in place of the game's.
func sounds() -> Sounds:
	var recording := Sounds.new(paths, logger, config, species, root)
	services.audio = recording
	return recording


## Presses the `switch_mode` key until the screen chooses `wanted`'s way.
func choose_mode(screen: WgBoxesScreen, wanted: WgBoxesScreen.Mode) -> void:
	for _time in 3:
		if screen.mode == wanted:
			return
		press(MODE_KEY)


## Marks, in the grouped way, the box shown's places `slots`.
func mark(screen: WgBoxesScreen, slots: Array) -> void:
	choose_mode(screen, WgBoxesScreen.Mode.GROUPED)
	screen.zone = WgBoxesScreen.Zone.BOX
	for slot: int in slots:
		screen.index = slot
		press("ui_accept")


func _species(id: StringName) -> void:
	var made_species := WgSpecies.new()
	made_species.id = id
	made_species.name = "test.species.%s" % id
	made_species.number = NUMBERS[id]
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 40,
			&"attack": 40,
			&"defense": 40,
			&"speed": 40,
			&"special_attack": 40,
			&"special_defense": 40
		}
	)
	form.abilities.assign([&"static"])
	form.female_rate = -1.0
	form.pictures[&"icon"] = sheet
	form.pictures[&"egg_icon"] = sheet
	form.pictures[&"front"] = front
	form.pictures[&"egg_front"] = egg_front
	form.types.assign(TYPES[id])
	made_species.forms.append(form)
	species.register(made_species)
