## A world for the tests of Studio's words in events' scripts (feature 22):
## its script context is Studio's, maps 19 and 20 are numbered, the player
## stands on a 12 × 12 map; and the events and scripts the tests run there.
extends "res://tests/support/walking_world.gd"

const EventTests := preload("res://tests/events/events_test.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")

## The player, at (5, 6), facing up.
var player: WgWalker
## A blank 64 × 64 sheet, each event's.
var sheet: Texture2D


func _init(parent: Node) -> void:
	super(parent, {"numbers": {"19": "hub", "20": "harbour"}})
	sandbox.set_setting(WgScriptContext.SETTING, _Studio.SCRIPT_CONTEXT)
	map({Vector2i(9, 9): T.WALL}, Vector2i(12, 12))
	player = walker(Vector2i(5, 6), WgPlayerInput.new())
	player.facing = Vector2i.UP
	maps.traveller = player
	sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


## An event numbered `number` on `cell`, facing `facing`, with one page.
func event_at(cell: Vector2i, number := 1, facing := Vector2i.DOWN) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = walkers
	event.position = tiles.center_of(cell)
	var page := EventTests.page([], {"direction": facing})
	page.sheet = sheet
	event.pages = [page]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	maps.current.entities_node().add_child(event)
	event.set_process(false)
	events.refresh(event)
	return event


## Runs `source` as a list of `event` would, and waits for it.
func run_script(source: String, event: WgEvent = null) -> void:
	var run := _Run.new(events)
	run.setup([] as Array[WgEventCommand], event)
	await run.run_script(source)


## Whether `source` holds, checked as a list of `event` would.
func holds(source: String, event: WgEvent) -> bool:
	var run := _Run.new(events)
	run.setup([] as Array[WgEventCommand], event)
	return run.check_script(source)


## The lines logged that contain `text`.
func logged_lines(text: String) -> Array:
	return logged.filter(func(line: String) -> bool: return line.contains(text))


## Presses `action` once.
func press(action: String) -> void:
	var pressed := InputEventAction.new()
	pressed.action = action
	pressed.pressed = true
	screens.handle_input(pressed)
