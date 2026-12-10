## How Studio's message window comes and goes in battle (feature 33,
## step 9), as the reference's: as it shows, its frame is there at once and
## its words fade in in `WORDS_IN`; as it goes, all of it fades out in
## `WINDOW_OUT`, then is hidden. Shown again while it goes, it is whole at
## once. The screen's clock drives it.
extends RefCounted

## The reference's speeds: 1440 of opacity a second in, 2880 out.
const WORDS_IN := 255.0 / 1440.0
const WINDOW_OUT := 255.0 / 2880.0

## The words' share of their opacity (1: whole); the seconds since the
## window began to go (-1: it does not go); whether the box stays once it
## is gone (the buttons or the moves shown meanwhile); whether the window
## showed at the last tick.
var _words := 1.0
var _going := -1.0
var _box_stays := false
var _shown_before := false
var _screen: WgBattleScreen


func _init(screen: WgBattleScreen) -> void:
	_screen = screen


## The time moves by `seconds`.
func advance(seconds: float) -> void:
	_words = minf(_words + seconds / WORDS_IN, 1.0)
	if _going >= 0.0:
		_going += seconds


## The window's opacity as it is now; a window shown since the last tick
## starts to fade in; one gone out is hidden.
func place() -> void:
	var written := _screen._node(_screen.message)
	if _going >= WINDOW_OUT:
		_going = -1.0
		if _box_stays:
			written.visible = false
		else:
			_screen._node(_screen.box).visible = false
	var shown := _shown()
	if shown and not _shown_before:
		_words = 0.0
	_shown_before = shown
	written.modulate.a = 1.0 - _going / WINDOW_OUT if _going >= 0.0 else 1.0
	for part: Node in [written] + written.get_children():
		if part.name != &"Window" and part is CanvasItem:
			(part as CanvasItem).self_modulate.a = _words


## Whether the box goes as the window fades out: true if the window shows
## (else it goes at once).
func box_goes() -> bool:
	if _going >= 0.0:
		_box_stays = false
		return true
	if not _shown():
		return false
	_going = 0.0
	_box_stays = false
	return true


## The box shows: a window going stays whole if it shows new words; else
## it goes on fading, over the buttons or the moves, the box staying.
func box_shown() -> void:
	if _going < 0.0:
		return
	var written := _screen._node(_screen.message)
	if written.visible:
		_going = -1.0
		return
	written.visible = true
	_box_stays = true


## Whether the window shows, going or not.
func _shown() -> bool:
	return _screen._node(_screen.box).visible and _screen._node(_screen.message).visible
