## The box's own choices on the PC's box screen (`WgBoxesScreen`), asked on
## its name: name it, choose its wallpaper, add a box, sort this box or all,
## remove it. The screen asks and shows; this changes the boxes.
extends RefCounted

var _screen: WgBoxesScreen
## The wallpaper the box had while one is chosen.
var _wallpaper_was := 0


func _init(screen: WgBoxesScreen) -> void:
	_screen = screen


## Asks what to do with the box shown, and does it. A Pokémon being moved
## is put back first, the marks cleared.
func ask() -> void:
	var boxes := _screen.boxes
	var box := _screen.box
	_screen._reset()
	_screen._fill()
	var choices: Array = [
		_screen.name_choice,
		_screen.wallpaper_choice,
		_screen.add_choice,
		_screen.sort_choice,
		_screen.sort_all_choice,
	]
	var acts: Array[Callable] = [rename, start_wallpaper, add_box, sort, boxes.sort_all]
	_screen._offer(
		choices,
		acts,
		_screen.remove_choice,
		remove_box,
		boxes.filled(box) == 0 and boxes.count() > 1
	)
	var picked := await _screen._choose(
		_screen.box_text, choices, {"box": boxes.name(box)}, choices.size()
	)
	if picked >= 0 and picked < acts.size():
		await acts[picked].call()


## Names the box shown on the naming screen; left as it was shown, it
## keeps its name (a key, said in the language played).
func rename() -> void:
	var shown := _screen.boxes.name(_screen.box)
	var given := await _ask_name(shown)
	if given != shown and not given.is_empty():
		_screen.boxes.rename(_screen.box, given)


## Adds a box after the last, named on the naming screen, and shows it.
func add_box() -> void:
	var boxes := _screen.boxes
	var shown := boxes.name(boxes.count())
	var given := await _ask_name(shown)
	_screen._show_box(boxes.add_box(given if given != shown else ""))


## Sorts the box shown.
func sort() -> void:
	_screen.boxes.sort(_screen.box)


## Removes the box shown, asked first, and shows the current box.
func remove_box() -> void:
	var boxes := _screen.boxes
	if not await _screen._agree(_screen.remove_text, {"box": boxes.name(_screen.box)}):
		return
	if boxes.remove_box(_screen.box):
		_screen._show_box(boxes.current)


## Starts choosing the box's wallpaper, the one it has kept for cancel.
func start_wallpaper() -> void:
	_screen.step = WgBoxesScreen.Step.WALLPAPER
	_wallpaper_was = _screen.boxes.wallpaper(_screen.box)
	_screen._ask(_screen.wallpaper_text, {"box": _screen.boxes.name(_screen.box)})
	_screen._show_keys()


## Left and right show the wallpapers, wrapping; confirm keeps the one
## shown, cancel puts back the one it had. False for any other key.
func choose_wallpaper(event: InputEvent) -> bool:
	var dialogue := _screen.dialogue
	if dialogue.is_action(event, "left"):
		turn_wallpaper(-1)
	elif dialogue.is_action(event, "right"):
		turn_wallpaper(1)
	elif dialogue.is_action(event, "confirm"):
		_screen._reset()
	elif dialogue.is_action(event, "cancel"):
		_screen.boxes.set_wallpaper(_screen.box, _wallpaper_was)
		_screen._reset()
	else:
		return false
	return true


## Shows the wallpaper `step` from the one shown, wrapping: left and right,
## or a notch of the pointer's wheel.
func turn_wallpaper(step: int) -> void:
	var boxes := _screen.boxes
	var count := boxes.config().wallpapers
	boxes.set_wallpaper(_screen.box, wrapi(boxes.wallpaper(_screen.box) - 1 + step, 0, count) + 1)


## The name typed on the naming screen, from `shown`; `shown` without one.
func _ask_name(shown: String) -> String:
	var screens := _screen.screens
	var phrase := _screen.texts.label(_screen.name_phrase)
	var opened := (
		(screens.open(&"naming", {"name": shown, "max": 12, "phrase": phrase}) as WgNamingScreen)
		if screens != null
		else null
	)
	if opened == null:
		return shown
	if not opened.is_closed():
		await opened.closed
	return opened.result
