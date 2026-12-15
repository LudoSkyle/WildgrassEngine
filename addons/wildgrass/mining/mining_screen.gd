## The mining game's screen, in Godot's theme: a wall of earth, items and
## irons buried in it, dug cell by cell before it falls, as the reference's.
## The arrows move the cursor over the wall, the confirm key hits the cell
## with the tool held, the view key (`view_action`) takes the next tool.
## There is no leaving a game. A blow takes layers off its cell and the
## four next to it; an item whose cells are all bare is dug out. Every item
## dug out, or the wall's give spent, the game ends: the items dug out go to
## the bag, the wall fallen or not.
##
## A game's scene extends it (`_show_*()`, `_opening()`) and points
## `wildgrass/screens/mining` to it. Opened by `WgMiningService.play()`,
## with `grid`, the wall, and `music`; it reads the engine's `mining`,
## `audio`, `dialogue`, `items` and `bag` in its `services`.
class_name WgMiningScreen
extends WgScreen

## Emitted each time the screen runs on (`advance()`), for its waits.
signal _ticked

## Each game's state: the words before the first blow, the blows, a blow's
## animation, the end.
enum Stage {
	OPENING,
	PLAYING,
	HITTING,
	ENDING,
}

## The cell the cursor starts on, as the reference's: the wall's middle.
const START := Vector2i(8, 6)
## The seconds a blow's animation lasts in the reference, by tool: the
## keys wait for it.
const HIT_SECONDS: Dictionary[StringName, float] = {
	&"pickaxe": 0.45, &"mace": 0.45, &"dynamite": 0.49
}
## The seconds after the blow's sound its item's (`mining_reveal`) and the
## sound of an item dug out (`mining_dug`) come.
const REVEAL_DELAY := 0.10
const DUG_DELAY := 0.07
## The seconds the ping waits for its words, and the first game's words
## for the ping's.
const PING_WAIT := 1.0
## The seconds the wall takes to fall before its words, as the reference's
## black curtain.
const FALL_SECONDS := 0.5
## Time sums meeting a wait's end within this are at it.
const TIME_SLACK := 0.000001

## The input action taking the next tool; empty: none.
@export var view_action := "ui_focus_next"
## The cells' size, in game pixels, and the wall's top left corner.
@export var cell_size := 16
@export var wall_at := Vector2(0, 32)

@export_group("Texts")
## The ping's words: `{count}`, the items in the wall.
@export var ping_text := "wg.mining.ping"
## The first game's words, in order; with the dynamite unlocked, the other
## list.
@export var first_time_texts: Array[String] = [
	"wg.mining.kit",
	"wg.mining.kit_motto",
	"wg.mining.kit_tools",
	"wg.mining.kit_use",
	"wg.mining.kit_hurry",
	"wg.mining.kit_luck",
]
@export var dynamite_texts: Array[String] = [
	"wg.mining.kit",
	"wg.mining.kit_motto",
	"wg.mining.kit_dynamite",
	"wg.mining.kit_use",
	"wg.mining.kit_hurry",
	"wg.mining.kit_luck",
]
@export var dug_out_text := "wg.mining.dug_out"
@export var fallen_text := "wg.mining.fallen"
## An item given: `{item}`, its name.
@export var obtained_text := "wg.mining.obtained"
## The start of each tool's name, the theme's look writing it: its key
## `wg.mining.<tool>`.
@export var tool_text := "wg.mining."

var grid: WgMiningGrid
var mining: WgMiningService
var stage := Stage.OPENING
## The cell the cursor is on.
var cursor := START
## The tools held, and the one in hand.
var tools: Array[StringName] = []
var tool := &"pickaxe"

## The seconds the screen has run, for its waits.
var _clock := 0.0


func _on_open(args: Dictionary) -> void:
	mining = services.mining
	if mining == null or services.dialogue == null:
		push_error("mining game: no mining or dialogue service")
		close()
		return
	grid = args.get("grid") as WgMiningGrid
	if grid == null:
		grid = mining.make_grid()
	mining.launched += 1
	tools = mining.tools()
	tool = tools[0] if not tools.is_empty() else &""
	cursor = Vector2i(mini(START.x, grid.width - 1), mini(START.y, grid.height - 1))
	var music := StringName(str(args.get("music", "")))
	if services.audio != null:
		if music.is_empty():
			services.audio.play(&"mining")
		else:
			services.audio.play_music(music)
	_show_wall()
	_show_cursor()
	_show_tool(false)
	_begin()


func _process(delta: float) -> void:
	advance(delta)


## Runs the screen `delta` seconds on: between blows, the end looked for
## first, as the reference does each frame before its animations; then its
## waits.
func advance(delta: float) -> void:
	if stage == Stage.PLAYING and (grid.is_dug_out() or grid.has_fallen()):
		_end()
	_clock += delta
	_ticked.emit()


func _on_input(event: InputEvent) -> bool:
	take_quietly()
	if stage != Stage.PLAYING:
		return true
	var dialogue := services.dialogue
	if dialogue.is_action(event, "confirm"):
		_hit()
	elif not view_action.is_empty() and event.is_action_pressed(view_action):
		_next_tool()
	elif dialogue.is_action(event, "left"):
		_move(Vector2i.LEFT)
	elif dialogue.is_action(event, "right"):
		_move(Vector2i.RIGHT)
	elif dialogue.is_action(event, "up"):
		_move(Vector2i.UP)
	elif dialogue.is_action(event, "down"):
		_move(Vector2i.DOWN)
	return true


## No key goes again while held, as the reference's.
func _repeats(_key: String) -> bool:
	return false


## The ping and its words, then, the first game, the explanations.
func _begin() -> void:
	await _opening()
	_sound(&"mining_ping")
	await _wait(PING_WAIT)
	await _say(ping_text, {"count": grid.items.size()})
	if mining.first_time:
		await _wait(PING_WAIT)
		for text in dynamite_texts if mining.dynamite_unlocked else first_time_texts:
			await _say(text)
		mining.first_time = false
	stage = Stage.PLAYING


func _move(step: Vector2i) -> void:
	cursor = (cursor + step).clamp(Vector2i.ZERO, Vector2i(grid.width - 1, grid.height - 1))
	_show_cursor()


func _next_tool() -> void:
	if tools.is_empty():
		return
	tool = tools[(tools.find(tool) + 1) % tools.size()]
	_sound(&"mining_tool")
	_show_tool(true)


func _hit() -> void:
	if tool.is_empty():
		return
	stage = Stage.HITTING
	var blow := grid.hit(cursor, tool)
	mining.hits[tool] = mining.hits.get(tool, 0) + 1
	_show_wall()
	_blow_sounds(blow)
	await _show_hit(blow)
	if stage == Stage.HITTING:
		stage = Stage.PLAYING


## The blow's sounds, as the reference's: the tool's, or the iron's on a
## bare iron; then an item under the bare cell's; then an item dug out's.
func _blow_sounds(blow: WgMiningGrid.Blow) -> void:
	var iron := blow.under != null and not blow.under.is_item
	_sound(&"mining_iron" if iron and blow.bare else StringName("mining_" + blow.tool))
	await _wait(REVEAL_DELAY)
	if blow.under != null and blow.under.is_item and blow.bare:
		_sound(&"mining_reveal")
	await _wait(DUG_DELAY)
	if not blow.found.is_empty():
		_sound(&"mining_dug")


## Every item dug out: the win's sound and words; the wall's give spent:
## its fall, then its words. Then each item dug out is said and given, and
## the screen closes.
func _end() -> void:
	stage = Stage.ENDING
	if grid.is_dug_out():
		mining.won += 1
		_sound(&"mining_win")
		await _say(dug_out_text)
	else:
		mining.lost += 1
		_sound(&"mining_fall")
		await _show_fall()
		await _say(fallen_text)
	for piece in grid.dug:
		var item: WgItem = services.items.item(piece.id) if services.items != null else null
		if services.bag != null:
			services.bag.receive(piece.id)
		await _say(obtained_text, {"item": item.name if item != null else str(piece.id)})
	mining.items_dug += grid.dug.size()
	close()


## Waits `seconds` of the screen's time.
func _wait(seconds: float) -> void:
	var until := _clock + seconds
	while _clock < until - TIME_SLACK:
		await _ticked


func _say(text: String, values := {}) -> void:
	await services.dialogue.say(text, {"values": values})


func _sound(role: StringName) -> void:
	if services.audio != null:
		services.audio.play(role)


## Overridden by a look: before the ping, its opening (the reference's black
## curtain). Godot's theme: none.
func _opening() -> void:
	pass


## Overridden by a look: shows the wall's layers and the items dug out.
func _show_wall() -> void:
	queue_redraw()


## Overridden by a look: shows the cursor on `cursor`.
func _show_cursor() -> void:
	queue_redraw()


## Overridden by a look: shows the tool in hand; `changed`, just taken.
func _show_tool(_changed: bool) -> void:
	queue_redraw()


## Overridden by a look: a blow's animation; the keys wait for it. Godot's
## theme: the reference's time.
func _show_hit(blow: WgMiningGrid.Blow) -> void:
	await _wait(HIT_SECONDS.get(blow.tool, 0.45))


## Overridden by a look: the wall falling; its words wait for it.
func _show_fall() -> void:
	await _wait(FALL_SECONDS)


## Godot's theme: the wall's cells darker the more layers they keep, a bare
## cell showing what lies under it; the give left; the tools, the one in
## hand marked; the cursor framed.
func _draw() -> void:
	if grid == null:
		return
	var font := get_theme_default_font()
	for row in grid.height:
		for column in grid.width:
			var cell := Vector2i(column, row)
			var box := Rect2(wall_at + Vector2(cell) * cell_size, Vector2.ONE * cell_size)
			draw_rect(box, _cell_color(cell))
			draw_rect(box, Color(0, 0, 0, 0.3), false)
	var left := float(grid.wall - grid.points) / maxf(grid.wall, 1)
	draw_rect(Rect2(4, 8, 200 * left, 12), Color(0.8, 0.3, 0.2))
	draw_rect(Rect2(4, 8, 200, 12), Color.WHITE, false)
	var at := Vector2(wall_at.x + grid.width * cell_size + 8, wall_at.y + 16)
	for each in tools:
		var shown := (
			services.texts.label(tool_text + str(each)) if services.texts != null else str(each)
		)
		var mark := "> " if each == tool else "  "
		draw_string(font, at, mark + shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		at.y += 20
	var frame := Rect2(
		wall_at + Vector2(cursor) * cell_size - Vector2.ONE, Vector2.ONE * (cell_size + 2)
	)
	draw_rect(frame.grow(1), Color.BLACK, false)
	draw_rect(frame, Color.WHITE, false)


func _cell_color(cell: Vector2i) -> Color:
	var layers := grid.layers_at(cell)
	if layers > 0:
		return Color(0.55, 0.4, 0.25).darkened(0.1 * layers)
	var piece := grid.piece_at(cell)
	if piece == null:
		return Color(0.75, 0.6, 0.4)
	return Color(0.3, 0.75, 0.9) if piece.is_item else Color(0.35, 0.35, 0.4)
