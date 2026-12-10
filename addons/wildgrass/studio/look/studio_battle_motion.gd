## How Studio's battle screen moves its buttons and moves (feature 33,
## step 9), as the reference's: each panel comes in from the right edge as
## it shows, and goes back out to it as the choice made on it is done, in
## `SLIDE` either way, a whole pixel at a time. The screen's clock drives
## it.
extends RefCounted

## The reference's move, in and out.
const SLIDE := 0.1

## Each sliding panel's seconds since it began to come in (-1: not yet),
## whether it showed at the last tick, and the seconds since it began to
## go out, while it goes.
var _slides: Dictionary[NodePath, float] = {}
var _shown_before: Dictionary[NodePath, bool] = {}
var _leaving: Dictionary[NodePath, float] = {}
var _screen: WgBattleScreen


## `panels` slide; `still` ones only tell whether they showed.
func _init(screen: WgBattleScreen, panels: Array[NodePath], still: Array[NodePath]) -> void:
	_screen = screen
	for panel: NodePath in panels + still:
		_shown_before[panel] = false
	for panel: NodePath in panels:
		_slides[panel] = -1.0


## The time moves by `seconds`: a panel shown since the last tick starts
## to come in, from its beginning.
func advance(seconds: float) -> void:
	for panel: NodePath in _slides:
		if _slides[panel] >= 0.0:
			_slides[panel] += seconds
	for panel: NodePath in _leaving:
		_leaving[panel] += seconds


## A panel shown since the last tick starts to come in; each is placed.
func place() -> void:
	for panel: NodePath in _shown_before:
		var shown := _screen._node(panel).visible
		if shown and not _shown_before[panel] and _slides.has(panel):
			_slides[panel] = 0.0
		_shown_before[panel] = shown
	for panel: NodePath in _slides:
		var share := 1.0
		if _leaving.has(panel):
			share = 1.0 - _leaving[panel] / SLIDE
		elif _slides[panel] >= 0.0:
			share = _slides[panel] / SLIDE
		# As the reference's discreet move: the pixel cut down.
		(_screen.get_node(panel) as Control).position.x = int(
			_screen.size.x * (1.0 - clampf(share, 0.0, 1.0))
		)


## Whether `panel` showed at the last tick: one just shown is not yet.
func shown_before(panel: NodePath) -> bool:
	return _shown_before[panel]


## Whether `panel` is going out.
func leaving(panel: NodePath) -> bool:
	return _leaving.has(panel)


## `panel` goes out to the right edge, then is hidden: shown again, it
## comes in.
func way_out(panel: NodePath) -> void:
	_leaving[panel] = 0.0
	await _screen._wait(SLIDE)
	_leaving.erase(panel)
	_screen._node(panel).visible = false
	place()
