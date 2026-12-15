## A walker's sheet animation (`WgWalker.animate_sheet`): the cells of its
## sheet shown tick by tick, as the reference's, and the last one held.
extends RefCounted

## A tick: RPG Maker's 60 a second.
const TICK := 1.0 / 60.0

## The cell of the sheet the animation shows.
var cell := Vector2i.ZERO
## The cell an animation that ended `hold_last` keeps showing while its
## walker stands; x -1: none.
var held_cell := Vector2i(-1, -1)

## The animation under way, as `start` set it; empty: none.
var _animation := {}
## Time not yet counted in ticks.
var _time := 0.0
## Shows a cell of the sheet: the walker faces its row.
var _show: Callable
## The animation ended on a column, the one its walker shows at rest.
var _rest: Callable
## The animation ended.
var _ended: Callable


func _init(show: Callable, rest: Callable, ended: Callable) -> void:
	_show = show
	_rest = rest
	_ended = ended


## Shows `cells` in turn, each for `ticks`, the first at once, with
## `WgWalker.animate_sheet`'s options; nothing held any more.
func start(cells: Array[Vector2i], ticks: int, options: Dictionary) -> void:
	held_cell = Vector2i(-1, -1)
	_animation = {
		"cells": cells.duplicate(),
		"delay": maxi(ticks, 1),
		"repeat": options.get("repeat", false),
		"last_frame_delay": bool(options.get("last_frame_delay", false)),
		"reset_at_end": bool(options.get("reset_at_end", false)),
		"hold_last": bool(options.get("hold_last", false)),
		"counter": -1,
		"index": 0,
	}
	_time = 0.0
	_tick()


## Ends the animation where it is, nothing held.
func stop() -> void:
	_animation = {}
	held_cell = Vector2i(-1, -1)


## True while an animation runs.
func is_running() -> bool:
	return not _animation.is_empty()


## True while an animation runs that ends: not one repeating for ever.
func is_ending() -> bool:
	return is_running() and not (_animation["repeat"] is bool and _animation["repeat"])


## Counts `delta` seconds in ticks.
func advance(delta: float) -> void:
	if not is_running():
		return
	_time += delta
	while is_running() and _time >= TICK * 0.999:
		_time -= TICK
		_tick()


## A tick, as the reference's: a new cell each `delay` ticks; at the end,
## again if it repeats, else the last cell kept (or the first,
## `reset_at_end`).
func _tick() -> void:
	var animation := _animation
	animation["counter"] += 1
	if animation["counter"] % animation["delay"] != 0:
		return
	var cells: Array[Vector2i] = animation["cells"]
	if animation["index"] < cells.size():
		_show_cell(cells[animation["index"]])
	animation["index"] += 1
	if animation["index"] < cells.size():
		return
	var repeat: Variant = animation["repeat"]
	var held: bool = repeat - 1 == 0 if repeat is int else bool(repeat)
	if animation["last_frame_delay"] and animation["index"] == cells.size() and held:
		return
	if repeat is bool and repeat:
		animation["index"] = 0
		return
	if repeat is int and repeat > 0:
		animation["repeat"] = repeat - 1
		if repeat - 1 > 0:
			animation["index"] = 0
			return
	if animation["reset_at_end"]:
		_show_cell(cells[0])
	else:
		_rest.call(cell.x)
		if animation["hold_last"]:
			held_cell = cell
	_animation = {}
	_ended.call()


func _show_cell(shown: Vector2i) -> void:
	cell = shown
	_show.call(shown)
