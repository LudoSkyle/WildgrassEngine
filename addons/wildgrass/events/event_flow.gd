## Where a list running goes next (feature 21): into or past the block of a
## condition, an else or a choice's answer, back to a loop's start or out
## of it, to a label, into a common event it calls. Its run owns it; it
## holds its run weakly.
extends RefCounted

const _Run := preload("res://addons/wildgrass/events/event_run.gd")

## The result of the last condition at each indent.
var _branches: Dictionary[int, bool] = {}
## The answer of the last choice at each indent.
var _answers: Dictionary[int, int] = {}
var _run: WeakRef


func _init(run: _Run) -> void:
	_run = weakref(run)


## Forgets the conditions and the answers: the run starts a list.
func clear() -> void:
	_branches.clear()
	_answers.clear()


## Keeps `answer`, the choice asked at `at`, for the `WgEventWhen` there.
func record_answer(at: int, answer: int) -> void:
	_answers[at] = answer


## Skips the block after the command at the run's index: up to the next
## command at its indent.
func skip_block() -> void:
	var running := _running()
	var at := running.list[running.index].indent
	while running.index + 1 < running.list.size() and running.list[running.index + 1].indent != at:
		running.index += 1


## Records the condition at this indent; true goes into its block, false
## skips it. Returns true (the run goes on).
func branch(result: bool) -> bool:
	var running := _running()
	var at := running.list[running.index].indent
	_branches[at] = result
	if result:
		_branches.erase(at)
	else:
		skip_block()
	return true


## An else: runs its block when the condition before it failed.
func take_branch(want: bool) -> bool:
	var running := _running()
	var at := running.list[running.index].indent
	if _branches.get(at, not want) == want:
		_branches.erase(at)
		return true
	skip_block()
	return true


## A `WgEventWhen` for `answer`: runs its block when the choice before it at
## its indent answered it, else skips it.
func take_answer(answer: int) -> bool:
	var running := _running()
	var at := running.list[running.index].indent
	if _answers.get(at, -1) == answer:
		_answers.erase(at)
		return true
	skip_block()
	return true


## Goes back to the loop's start at `at` (the command before its body).
func back_to_loop(at: int) -> void:
	var running := _running()
	while running.index > 0:
		running.index -= 1
		if running.list[running.index].indent == at:
			return


## Leaves the loop holding the command at `at`: on to its repeat.
func leave_loop(at: int) -> void:
	var running := _running()
	var look := running.index
	while look + 1 < running.list.size():
		look += 1
		if running.list[look] is WgEventRepeat and running.list[look].indent < at:
			running.index = look
			return
	running.index = running.list.size()


func jump_to(label: String) -> void:
	var running := _running()
	for look in running.list.size():
		if (
			running.list[look] is WgEventLabel
			and (running.list[look] as WgEventLabel).label == label
		):
			running.index = look
			return


## Runs common event `number` first, as a list of its own (its `child`);
## refused deeper than `MAX_DEPTH` calls.
func call_common(number: int) -> void:
	var running := _running()
	if running.depth >= _Run.MAX_DEPTH:
		running.log.error(
			&"events", "common event %d: calls nested deeper than %d" % [number, _Run.MAX_DEPTH]
		)
		return
	var common: WgCommonEvent = running.events.commons.common_event(number)
	if common == null:
		return
	running.child = (running.get_script() as GDScript).new(running.events, running.depth + 1)
	running.child.setup(common.commands, running.event)


func _running() -> _Run:
	return _run.get_ref() as _Run
