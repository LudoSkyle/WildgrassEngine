## The choices of a question in the message box (feature 4): a button each
## beside the model, those that fit shown, the selected one pointed at, a
## pick refused when disabled. Each takes the box; it holds nothing.
extends RefCounted

const _MessageTags := preload("res://addons/wildgrass/dialogue/message_tags.gd")
const _MessagePointer := preload("res://addons/wildgrass/dialogue/message_pointer.gd")
const _Layout := preload("res://addons/wildgrass/dialogue/message_layout.gd")


## Takes the model out of the choices, kept in the box, and hides the
## choices and their cursor.
static func prepare(box: WgMessageBox) -> void:
	box._model = first_button(box._choices)
	if box._model != null:
		box._choice_list = box._model.get_parent() as Control
		# Kept hidden in the box, out of the list: freed with it, the box
		# kept between conversations holds no node out of the tree.
		box._choice_list.remove_child(box._model)
		box._model.hide()
		box.add_child(box._model)
	box._cursor = box.get_node_or_null(box.choice_cursor) as Control
	if box._cursor != null:
		box._cursor.hide()
	box._choices.hide()


## Shows a button for each answer, those that fit, the default selected;
## the cancel answer given when the box has no choices to show.
static func open(box: WgMessageBox) -> void:
	if box._choices == null or box._model == null:
		box.dialogue.log.error(&"dialogue", "%s: no choices to show a question in" % box.name)
		box._answer(int(box._options["cancel"]))
		return
	for index in box._answers.size():
		var button := box._model.duplicate() as Button
		button.show()
		_MessageTags.write_choice(button, box._answers[index]["text"])
		button.disabled = box._answers[index]["disabled"]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.pressed.connect(box._pick.bind(index))
		_MessagePointer.listen_choice(box, button, index)
		box._choice_list.add_child(button)
		box._buttons.append(button)
	box._choices.show()
	box._room = box.dialogue.config().max_choices
	if box.arrange:
		box._room = mini(box._room, rows_that_fit(box))
	box._first_shown = 0
	var chosen := clampi(int(box._options.get("default", 0)), 0, box._answers.size() - 1)
	box._select(chosen, false)
	if box.arrange:
		place(box)


## Frees the buttons and hides the choices and their cursor.
static func close(box: WgMessageBox) -> void:
	for button in box._buttons:
		button.queue_free()
		box._choice_list.remove_child(button)
	box._buttons.clear()
	if box._cursor != null:
		box._cursor.hide()
	if box._choices != null:
		box._choices.hide()


## Selects a choice, keeping it among those shown.
static func select(box: WgMessageBox, index: int, announce: bool) -> void:
	box._selected = index
	var room := box._room
	if box._selected < box._first_shown:
		box._first_shown = box._selected
	elif box._selected >= box._first_shown + room:
		box._first_shown = box._selected - room + 1
	for i in box._buttons.size():
		box._buttons[i].visible = i >= box._first_shown and i < box._first_shown + room
		box._buttons[i].set_pressed_no_signal(i == box._selected)
	if box._cursor != null:
		box._point_at.call_deferred(box._selected)
	if announce:
		box.dialogue.choice_moved.emit(box._selected)


## Puts the cursor at the left of choice `index`, once the choices are laid
## out, its middle at the choice's.
static func point_at(box: WgMessageBox, index: int) -> void:
	var cursor := box._cursor
	if (
		cursor == null
		or index != box._selected
		or index >= box._buttons.size()
		or not is_instance_valid(box._buttons[index])
	):
		return
	var button := box._buttons[index]
	var parent := cursor.get_parent() as CanvasItem
	var left := (
		button.get_global_rect().position
		+ Vector2(-cursor.size.x, (button.size.y - cursor.size.y) / 2.0)
	)
	cursor.global_position = left
	cursor.show()
	if parent != null and not parent.is_visible_in_tree():
		cursor.hide()


## A key while choosing: confirm, cancel if the question has a cancel
## answer, up and down round the choices. True if the key is one of those.
static func press(box: WgMessageBox, event: InputEvent) -> bool:
	var dialogue := box.dialogue
	if dialogue.is_action(event, "confirm"):
		box._pick(box._selected)
	elif dialogue.is_action(event, "cancel"):
		if int(box._options["cancel"]) >= 0:
			box._answer(int(box._options["cancel"]))
	elif dialogue.is_action(event, "up"):
		box._select(posmod(box._selected - 1, box._answers.size()))
	elif dialogue.is_action(event, "down"):
		box._select(posmod(box._selected + 1, box._answers.size()))
	else:
		return false
	return true


## Answers choice `index` while choosing; a disabled one is refused, its
## button left as it was.
static func pick(box: WgMessageBox, index: int) -> void:
	if box.state != WgMessageBox.State.CHOOSING:
		return
	if box._answers[index]["disabled"]:
		box._buttons[index].set_pressed_no_signal(index == box._selected)
		box.dialogue.choice_refused.emit(index)
		return
	box.dialogue.choice_made.emit(index)
	box._answer(index)


## Rows of choices between the frame and the edge of the screen, at least one.
static func rows_that_fit(box: WgMessageBox) -> int:
	var row := box._buttons[0].get_combined_minimum_size().y
	var list := box._choice_list
	var gap := float(list.get_theme_constant(&"separation")) if list is BoxContainer else 0.0
	var area := box._frame.get_rect()
	var below := str(box._options.get("place", "bottom")) == "top"
	var space := (
		(box.size.y - area.end.y if below else area.position.y) - box.margin - box.beside_gap
	)
	return maxi(1, floori((space + gap) / (row + gap)))


## Against the frame's right edge: above it, below when the box is at the top;
## at the screen's top left, `margin` in, while the dialogue config's
## `choices_on_top` holds.
static func place(box: WgMessageBox) -> void:
	_Layout.beside(box, box._choices)
	var on_top := box.dialogue.config().choices_on_top
	if not on_top.is_empty() and box.services != null and box.services.story.check(on_top):
		box._choices.position = Vector2(box.margin, box.margin)


## The first `Button` under `node`, at any depth; null without.
static func first_button(node: Node) -> Button:
	for child: Node in node.get_children():
		if child is Button:
			return child
		var deeper := first_button(child)
		if deeper != null:
			return deeper
	return null
