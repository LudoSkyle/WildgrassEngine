## The bag screen's search (feature 8): the letters typed, what they find in
## the pockets shown and the cursor in it. The screen lists what is found.
extends RefCounted

## True while letters are typed.
var is_on := false
## The letters as typed.
var typed := PackedStringArray()
## The cursor's line in what is found.
var line := 0

var _screen: WgBagScreen
## The letters looked for: a letter forgiven is empty, any.
var _letters := PackedStringArray()
var _found: Array[StringName] = []
## True while `_found` holds what a letter typed just found.
var _found_ready := false


func _init(screen: WgBagScreen) -> void:
	_screen = screen


func start() -> void:
	is_on = true
	typed.clear()
	_letters.clear()
	line = 0


func stop() -> void:
	is_on = false


## The items the letters find; none before the first letter.
func found() -> Array[StringName]:
	# A letter typed found already: not found again.
	if not _found_ready:
		_found = _find(_letters) if not _letters.is_empty() else ([] as Array[StringName])
	_found_ready = false
	return _found


## A key while searching: a letter typed (a space too, before it confirms),
## Backspace; confirm (Enter), cancel, up and down; the others do nothing.
func input(event: InputEvent) -> void:
	var key := event as InputEventKey
	# A modifier alone types nothing, and a game may give it a key's role
	# (Studio's left Shift cancels): an upper case letter is typed with it.
	if key != null and key.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]:
		return
	if key != null and key.pressed:
		if key.keycode == KEY_BACKSPACE:
			if not typed.is_empty():
				typed.remove_at(typed.size() - 1)
				_letters.remove_at(_letters.size() - 1)
				_screen.refresh()
			return
		if key.unicode >= 32 and not key.ctrl_pressed and not key.meta_pressed:
			if not key.echo:
				_screen._type(char(key.unicode))
			return
	var dialogue := _screen.dialogue
	if dialogue.is_action(event, "cancel"):
		_screen._end_search(&"")
	elif dialogue.is_action(event, "confirm"):
		_screen._end_search(_screen.selected())
	elif dialogue.is_action(event, "up"):
		_screen._move(-1)
	elif dialogue.is_action(event, "down"):
		_screen._move(1)


## Types `letter`; one that would leave nothing found stands for any. False
## past the longest search.
func type(letter: String) -> bool:
	if typed.size() >= WgBagScreen.SEARCH_LENGTH:
		return false
	var letters := _letters.duplicate()
	letters.append(letter)
	_found = _find(letters)
	if _found.is_empty():
		letters[letters.size() - 1] = ""
		_found = _find(letters)
	typed.append(letter)
	_letters = letters
	line = 0
	_found_ready = true
	return true


func _find(letters: PackedStringArray) -> Array[StringName]:
	return _screen._kept(_screen.bag.find(letters, _screen.pockets))
