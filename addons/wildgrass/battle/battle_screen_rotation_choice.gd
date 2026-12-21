## How the player chooses a rotation on the battle screen (feature 46), the
## only code that knows it (design 46, Q2): the names of the three above the
## moves, the left one, the front one, the right one, the one whose moves
## are shown lit; left and right past the moves (the look's
## `_leaves_the_moves()`: the engine's, past their left column and past
## their right column) go to the next one in the row, round; a click on a
## name shows its moves. A move chosen from another's moves is a rotation with
## that move. The moves show the front's first each time. While another's
## moves show, the screen's `_choosing` is that one. Each takes the screen.
extends RefCounted

const _BattleRotation := preload("res://addons/wildgrass/battle/battle_rotation.gd")

## The ring's place of each name in the row: the left one, the front, the
## right one.
const ROW: Array[int] = [1, 0, 2]


## The moves open for `own`, its front: the front's shown, the names shown
## above them in a rotation battle (hidden in any other); a look without
## them shows none.
static func open(screen: WgBattleScreen, own: WgBattler) -> void:
	screen._ring_at = 0
	screen._choosing = own
	var row := screen.get_node_or_null(screen.rotation_row) as CanvasItem
	if row == null:
		return
	row.visible = screen.battle.setup.rotation
	if row.visible:
		screen._show_ring(own)


## The moves closed: `own` choosing again, the names hidden.
static func close(screen: WgBattleScreen, own: WgBattler) -> void:
	screen._choosing = own
	var row := screen.get_node_or_null(screen.rotation_row) as CanvasItem
	if row != null:
		row.visible = false


## The way of the rotation the moves shown ask (`left`, `right`); empty for
## the front's.
static func way(screen: WgBattleScreen) -> StringName:
	match screen._ring_at:
		1:
			return _BattleRotation.LEFT
		2:
			return _BattleRotation.RIGHT
	return &""


## Left or right past the moves, as the look says
## (`WgBattleScreen._leaves_the_moves()`): the next one's moves in the row,
## true; else false.
static func input(screen: WgBattleScreen, event: InputEvent) -> bool:
	if not screen.battle.setup.rotation:
		return false
	var own := screen.battle.active(0)
	var at := screen._move_at
	var step := 0
	if screen.dialogue.is_action(event, "left") and screen._leaves_the_moves(&"left", at):
		step = -1
	elif screen.dialogue.is_action(event, "right") and screen._leaves_the_moves(&"right", at):
		step = 1
	if step == 0:
		return false
	var place := ROW.find(screen._ring_at)
	for _tried in 2:
		place = posmod(place + step, ROW.size())
		if _show(screen, own, ROW[place]):
			screen._sound(&"cursor")
			return true
	return false


## A click on the name at `at` in the row: its moves shown.
static func click_on(screen: WgBattleScreen, at: int) -> void:
	if screen.phase != &"moves" or screen._freed or at < 0 or at >= ROW.size():
		return
	if _show(screen, screen.battle.active(0), ROW[at]):
		screen._sound(&"cursor")


## The moves of `own`'s ring place `ring_at` shown, if one stands there
## that may come; false if not.
static func _show(screen: WgBattleScreen, own: WgBattler, ring_at: int) -> bool:
	var shown := own
	if ring_at > 0:
		var coming := screen.battle.ring(own.side)[ring_at]
		if coming == null or not screen.battle.can_rotate(own, coming.ring):
			return false
		shown = coming
	screen._ring_at = ring_at
	screen._choosing = shown
	screen._move_at = clampi(screen._move_at, 0, maxi(shown.moves.size() - 1, 0))
	for at in 4:
		var slot: WgMoveSlot = shown.moves[at] if at < shown.moves.size() else null
		var move: WgMove = screen._find_move(slot.move) if slot != null else null
		var text := "-" if slot == null else String(slot.move)
		screen._set_text(screen.move_labels[at], screen._label(move.name) if move != null else text)
	screen._show_move(shown)
	screen._node(screen.mega_button).visible = ring_at == 0 and screen.battle.can_mega_evolve(own)
	screen._show_ring(own)
	return true


## The names of `own`'s three in the row, the shown one's lit, the others
## as a target out of reach; a place with none, empty: the engine's look
## (`WgBattleScreen._show_ring()`).
static func show_names(screen: WgBattleScreen, own: WgBattler) -> void:
	var three := screen.battle.ring(own.side)
	for at in ROW.size():
		var ring_at := ROW[at]
		var battler: WgBattler = three[ring_at]
		var standing := battler != null and battler.is_alive()
		screen._set_text(
			screen.rotation_labels[at], screen._label(battler.name()) if standing else ""
		)
		var label := screen.get_node_or_null(screen.rotation_labels[at]) as CanvasItem
		if label != null:
			label.modulate = Color.WHITE if ring_at == screen._ring_at else screen.unreachable
