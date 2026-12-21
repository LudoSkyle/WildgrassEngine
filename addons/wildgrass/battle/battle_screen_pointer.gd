## The battle screen's pointer (feature 44): the menu's, the moves' and the
## targets' controls wired through `core/screens/pointer.gd` as the screen
## opens, every look's. The pointer moving over one puts the cursor there,
## a click confirms it; only in the phase that shows it, the box shown.
## Holds nothing.
extends RefCounted

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")
const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")
const _ScreenRotationChoice := preload(
	"res://addons/wildgrass/battle/battle_screen_rotation_choice.gd"
)


## Wires the controls the menu, the moves, the targets and a rotation
## battle's names show.
static func wire(screen: WgBattleScreen) -> void:
	var groups: Dictionary[StringName, Array] = {
		&"menu": screen.menu_labels,
		&"moves": screen.move_labels,
		&"targets": _ScreenPlaces.grid_labels(screen),
	}
	for what: StringName in groups:
		var labels: Array = groups[what]
		for at in labels.size():
			var control := screen.get_node_or_null(labels[at]) as Control
			if control != null:
				_Pointer.listen(
					control, screen.point_at.bind(what, at), screen.click_on.bind(what, at)
				)
	# A rotation battle's names above the moves (feature 46): a click shows
	# that one's moves.
	for at in screen.rotation_labels.size():
		var named := screen.get_node_or_null(screen.rotation_labels[at]) as Control
		if named != null:
			_Pointer.listen(
				named, func() -> void: pass, _ScreenRotationChoice.click_on.bind(screen, at)
			)


## The cursor on place `at` of `what` (`menu`, `moves`, `targets`), with
## the cursor's sound; nothing if it is there already or cannot go.
static func point_at(screen: WgBattleScreen, what: StringName, at: int) -> void:
	if _at(screen, what) != at and _go(screen, what, at):
		screen._sound(&"cursor")


## A click on place `at` of `what`: the cursor there, confirmed as the
## confirm key would. A target out of reach: the buzzer.
static func click_on(screen: WgBattleScreen, what: StringName, at: int) -> void:
	if not _pointable(screen, what):
		return
	if not _go(screen, what, at):
		if what == &"targets":
			screen._sound(&"buzzer")
		return
	screen._sound(&"confirm")
	screen.picked.emit(at)


static func _pointable(screen: WgBattleScreen, what: StringName) -> bool:
	return screen.phase == what and screen._node(screen.box).visible and not screen._freed


static func _at(screen: WgBattleScreen, what: StringName) -> int:
	match what:
		&"menu":
			return screen._menu_at
		&"moves":
			return screen._move_at
	return screen._target_at


## Puts the cursor of `what` on `at` and shows it; false if it cannot go.
static func _go(screen: WgBattleScreen, what: StringName, at: int) -> bool:
	if not _pointable(screen, what) or at < 0:
		return false
	match what:
		&"menu":
			if at >= screen.menu_labels.size():
				return false
			screen._menu_at = at
			screen._show_cursor(screen.menu_cursor, screen.menu_labels, at)
		&"moves":
			if at >= screen._choosing.moves.size():
				return false
			screen._move_at = at
			screen._show_move(screen._choosing)
		_:
			var labels := _ScreenPlaces.grid_labels(screen)
			if at >= labels.size():
				return false
			var there := screen.battle.active(
				_ScreenPlaces.grid_side(screen, at), _ScreenPlaces.grid_position(screen, at)
			)
			if there == null or there not in screen._targets:
				return false
			screen._target_at = at
			screen._show_cursor(screen.target_cursor, labels, at)
	return true
