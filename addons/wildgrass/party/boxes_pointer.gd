## The pointer on the PC's box screen (feature 45). The pointer moving over
## a place, the box's or the party's, or over the box's name puts the cursor
## there; a left click there does what confirm does there. A click on the
## view's or the way's mark goes to the next, as their keys; on a box's
## arrow, the box before or after; on a battle box's, the battle box before
## or after. While a wallpaper is chosen, a click on a place or the name
## keeps it. Nothing is read while the screen is busy (`_pointer_waits()`).
##
## The wheel and the right button come as keys (`pointer.gd`), each read by
## its own function here: the wheel changes box (the owner's choice, 20/12),
## the right button is cancel (the owner's choice, 20/12).
extends RefCounted

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")


## Wires the screen's places and its parts (`_pointer_parts()`), once, as
## they are made.
static func wire(screen: WgBoxesScreen) -> void:
	for slot in screen._box_places.size():
		_Pointer.listen(
			screen._box_places[slot],
			point_at.bind(screen, true, slot),
			click_on.bind(screen, true, slot)
		)
	for slot in screen._party_places.size():
		_Pointer.listen(
			screen._party_places[slot],
			point_at.bind(screen, false, slot),
			click_on.bind(screen, false, slot)
		)
	var clicks := {
		"view": screen._switch_view,
		"mode": screen._switch_mode,
		"box_before": click_box.bind(screen, -1),
		"box_after": click_box.bind(screen, 1),
		"battle_before": click_battle.bind(screen, -1),
		"battle_after": click_battle.bind(screen, 1),
	}
	var parts := screen._pointer_parts()
	var name_part := parts.get("name") as Control
	if name_part != null:
		_Pointer.listen(name_part, point_at_name.bind(screen), click_on_name.bind(screen))
	for part: String in clicks:
		var control := parts.get(part) as Control
		if control != null:
			_Pointer.listen(control, _no_point, click_part.bind(screen, clicks[part]))


## True if `event` is a key the pointer gave: its wheel or right button
## (`WgScreenRegistry.handle_pointer_key()`).
static func is_pointer(event: InputEvent) -> bool:
	return event.has_meta(&"pointer")


## The pointer's key `event`: a notch of the wheel, or the right button.
static func on_key(screen: WgBoxesScreen, event: InputEvent) -> bool:
	if screen.dialogue.is_action(event, "up"):
		return wheel(screen, -1)
	if screen.dialogue.is_action(event, "down"):
		return wheel(screen, 1)
	return right_click(screen, event)


## A notch of the wheel, `notch` -1 up, 1 down: the box before or after,
## wrapping, as the reference; the wallpaper before or after while one is
## chosen.
static func wheel(screen: WgBoxesScreen, notch: int) -> bool:
	if screen.step == WgBoxesScreen.Step.WALLPAPER:
		screen._box_menu.turn_wallpaper(notch)
	else:
		screen._show_box(screen.box + notch)
	return true


## The right button: cancel, as its key, stopping a move, clearing the
## marks or closing. The reference moves the marked Pokémon with it.
static func right_click(screen: WgBoxesScreen, event: InputEvent) -> bool:
	return screen._on_key(event)


## The pointer over place `slot`, in the box or on the right (the party or
## the battle box shown): the cursor there, with its sound.
static func point_at(screen: WgBoxesScreen, in_box: bool, slot: int) -> void:
	var where := WgBoxesScreen.Zone.BOX if in_box else screen._side()
	if not _free(screen) or (screen.zone == where and screen.index == slot):
		return
	_go(screen, where, slot)
	_play(screen, &"cursor")


## A click on place `slot`: the cursor there, then confirm, with its sound,
## or the buzzer alone for a choice refused.
static func click_on(screen: WgBoxesScreen, in_box: bool, slot: int) -> void:
	if _keeps_wallpaper(screen) or not _pointable(screen):
		return
	_go(screen, WgBoxesScreen.Zone.BOX if in_box else screen._side(), slot)
	_confirm(screen)


## The pointer over the box's name: the cursor on it, with its sound.
static func point_at_name(screen: WgBoxesScreen) -> void:
	if not _free(screen) or screen.zone == WgBoxesScreen.Zone.NAME:
		return
	_go(screen, WgBoxesScreen.Zone.NAME, 0)
	_play(screen, &"cursor")


## A click on the box's name: the box's choices, as confirm on it.
static func click_on_name(screen: WgBoxesScreen) -> void:
	if _keeps_wallpaper(screen) or not _pointable(screen):
		return
	_go(screen, WgBoxesScreen.Zone.NAME, 0)
	_confirm(screen)


## A click on a box's arrow: the box `step` away, wrapping, as left and
## right on the name.
static func click_box(screen: WgBoxesScreen, step: int) -> void:
	screen._show_box(screen.box + step)
	_play(screen, &"cursor")


## A click on a battle box's arrow: the battle box `step` away, as its key.
static func click_battle(screen: WgBoxesScreen, step: int) -> void:
	screen._show_battle(screen.battle + step)


## A click on a part: `act` done, as its key, while the screen may.
static func click_part(screen: WgBoxesScreen, act: Callable) -> void:
	if not _free(screen):
		return
	act.call()
	screen._show_cursor()


## While a wallpaper is chosen, a click keeps it, as confirm: true then.
static func _keeps_wallpaper(screen: WgBoxesScreen) -> bool:
	if screen.step != WgBoxesScreen.Step.WALLPAPER or not _pointable(screen):
		return false
	screen._reset()
	_play(screen, &"confirm")
	return true


## The cursor on place `slot` of zone `where`: the way back from the party
## and the column for the name kept as the keys keep them.
static func _go(screen: WgBoxesScreen, where: WgBoxesScreen.Zone, slot: int) -> void:
	if screen.zone == WgBoxesScreen.Zone.BOX:
		if where == WgBoxesScreen.Zone.NAME:
			screen._name_column = screen.index % screen.columns
		elif where != WgBoxesScreen.Zone.BOX:
			screen._row_end = screen.index - screen.index % screen.columns + screen.columns - 1
	screen.zone = where
	screen.index = slot
	screen._show_cursor()


static func _confirm(screen: WgBoxesScreen) -> void:
	screen._quiet = false
	screen._confirm()
	if not screen._quiet:
		_play(screen, &"confirm")


## The pointer is read while the screen is open and not busy.
static func _pointable(screen: WgBoxesScreen) -> bool:
	return not screen.is_closed() and not screen._pointer_waits()


## And no wallpaper is chosen: then only a click keeping it is read.
static func _free(screen: WgBoxesScreen) -> bool:
	return _pointable(screen) and screen.step != WgBoxesScreen.Step.WALLPAPER


## A mark or an arrow has no cursor: the pointer over it does nothing.
static func _no_point() -> void:
	pass


static func _play(screen: WgBoxesScreen, role: StringName) -> void:
	if screen.audio != null:
		screen.audio.play(role)
