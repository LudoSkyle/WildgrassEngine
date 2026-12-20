## The pointer on the summary (feature 45). While moves are picked, or one
## is chosen for an item, the pointer moving over a move puts the cursor on
## it, with its sound, and a left click there does what confirm does: holds
## the move or swaps it with the one held, or chooses it. The wheel and the
## right button come as keys (`pointer.gd`): up and down, the Pokémon before
## and after or the cursor's rows, and back.
extends RefCounted

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## A move's place on the engine's page, from its corner (`MOVE_PLACES`).
const MOVE_SIZE := Vector2(150, 28)


## The engine's page: a place made over each move's corner, which the
## pointer reads; a look wires its own (`listen_move()`).
static func wire(screen: WgSummaryScreen) -> void:
	var holder := screen.get_node_or_null(screen.page)
	if holder == null:
		return
	for at in WgSummaryScreen.MOVE_PLACES.size():
		var place := Control.new()
		place.name = "MovePointer%d" % at
		place.position = WgSummaryScreen.MOVE_PLACES[at]
		place.size = MOVE_SIZE
		holder.add_child(place)
		listen_move(screen, place, at)


## Wires `place` as move `at`'s.
static func listen_move(screen: WgSummaryScreen, place: Control, at: int) -> void:
	_Pointer.listen(place, point_at.bind(screen, at), click_on.bind(screen, at))


## The pointer over move `at`: the cursor on it, with its sound.
static func point_at(screen: WgSummaryScreen, at: int) -> void:
	if not _pointable(screen, at) or at == screen.move_cursor:
		return
	screen.move_cursor = at
	screen._show_page()
	_play(screen, &"cursor")


## A click on move `at`: the cursor on it, then confirm, with its sound.
static func click_on(screen: WgSummaryScreen, at: int) -> void:
	if not _pointable(screen, at):
		return
	screen.move_cursor = at
	var confirm := InputEventAction.new()
	confirm.action = str(screen.dialogue.config().actions["confirm"])
	confirm.pressed = true
	_play(screen, &"confirm")
	screen._on_input(confirm)


## Moves are read while picked or one is chosen, on the page that lists
## them, on a move the Pokémon has.
static func _pointable(screen: WgSummaryScreen, at: int) -> bool:
	return (
		(screen.picking or screen.choosing_move)
		and not screen.is_closed()
		and screen.page_shown in [&"moves", &"contest"]
		and at < screen.pokemon.moves.size()
	)


static func _play(screen: WgSummaryScreen, role: StringName) -> void:
	if screen.audio != null:
		screen.audio.play(role)
