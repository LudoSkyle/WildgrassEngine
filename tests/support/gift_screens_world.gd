## A world for the mystery gifts' screens: the gifts' world, icons for its
## Pokémon and its Potion, the sounds played recorded, every wait short, and
## what the tests do on the screens and read from them.
extends "res://tests/support/gift_world.gd"

const Teller := preload("res://addons/wildgrass/mystery_gift/gift_teller.gd")
const BoxesWorld := preload("res://tests/support/boxes_screen_world.gd")

var sounds: BoxesWorld.Sounds
## Two drawings side by side: every Pokémon's icon.
var sheet: Texture2D
var potion_icon: Texture2D
## True once the player left the menu `turn_on()` opened.
var is_left := false
var _suite: GdUnitTestSuite


func _init(suite: GdUnitTestSuite) -> void:
	super(suite)
	_suite = suite
	Teller.seconds = 0.02
	sheet = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	potion_icon = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	for id: StringName in SPECIES:
		species.find(id).find_form(0).pictures[&"icon"] = sheet
	items.item(&"potion").icon = potion_icon
	items.item(&"potion").name = "Potion"
	sounds = BoxesWorld.Sounds.new(paths, logger, config, species, root)
	services.audio = sounds
	dialogue.config().letters_per_second = 0.0


func cleanup() -> void:
	Teller.seconds = 1.0
	super()


## Opens the menu, not waiting for the player to leave it.
func turn_on() -> void:
	is_left = false
	await mystery_gifts.open()
	is_left = true


## Presses `action`, every crossfade over before and after.
func press(action: String, is_repeat := false) -> void:
	screens.advance(1.0)
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	if is_repeat:
		event.set_meta(&"repeat", true)
	screens.handle_input(event)
	screens.advance(1.0)


## Types `text` on the naming screen, then Enter.
func type(text: String) -> void:
	screens.advance(1.0)
	for letter in text:
		var event := InputEventKey.new()
		event.unicode = letter.unicode_at(0)
		event.pressed = true
		screens.handle_input(event)
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	screens.handle_input(enter)


## The names of the screens open, the top one last.
func names() -> Array:
	return screens.stack().map(func(screen: WgScreen) -> StringName: return screen.screen_name)


func top() -> StringName:
	return screens.top().screen_name if screens.top() != null else &""


## What the message box says; "" when it is closed.
func box_said() -> String:
	return dialogue.box.shown_text() if dialogue.is_open() else ""


## Waits until `reached` holds, four seconds at most.
func until(reached: Callable) -> void:
	var start := Time.get_ticks_msec()
	while not reached.call() and Time.get_ticks_msec() - start < 4000:
		await _suite.get_tree().process_frame
	(
		_suite
		. assert_bool(reached.call())
		. override_failure_message("never reached: %s, said '%s'" % [names(), box_said()])
		. is_true()
	)


## Waits until the box has written `text`.
func until_said(text: String) -> void:
	await until(func() -> bool: return box_said() == text)
	await frames_pass(2)


## Waits until `screen_name` is on top, no message over it.
func until_top(screen_name: StringName) -> void:
	await until(func() -> bool: return top() == screen_name)


func frames_pass(count: int) -> void:
	for _frame in count:
		await _suite.get_tree().process_frame


## The opening on top, its animation run to its end and its message read.
func pass_opening() -> void:
	await until_top(&"mystery_gift_opening")
	(screens.top() as WgMysteryGiftOpeningScreen)._process(10.0)
	await until(func() -> bool: return dialogue.is_open())
	await frames_pass(2)
	press("ui_accept")
	await until_top(&"mystery_gift_opening")
	await frames_pass(2)
	press("ui_accept")
