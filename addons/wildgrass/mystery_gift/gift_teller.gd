## What the mystery gifts' screens say in the message box: a wait while a gift
## is looked for, why one is refused, and one received, its opening shown.
extends RefCounted

const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")

const SAVING_TEXT := "wg.gift.saving"
const NOT_SAVED_TEXT := "wg.save.failed"
## What each answer but `RECEIVED` and `CANCELLED` says.
const PROBLEMS: Dictionary[WgMysteryGiftResult.Status, String] = {
	WgMysteryGiftResult.Status.UNKNOWN: "wg.gift.invalid_code",
	WgMysteryGiftResult.Status.ALREADY: "wg.gift.already",
	WgMysteryGiftResult.Status.NO_BAG_ROOM: "wg.gift.no_bag_room",
	WgMysteryGiftResult.Status.NO_POKEMON_ROOM: "wg.shop.no_room",
	WgMysteryGiftResult.Status.FAILED: "wg.gift.failed",
	WgMysteryGiftResult.Status.NO_ANSWER: "wg.gift.no_answer",
}

## The seconds a wait and the save's message last at least, as the reference's.
static var seconds := 1.0

## True while `wait_for()` waits: the cancel key gives up.
var is_waiting := false
## True once the player gave up the last wait.
var gave_up := false

## Held weakly: the screen holds this.
var _screen: WeakRef
var _dialogue: _Dialogue
var _gifts: WgMysteryGiftsService


func _init(screen: WgScreen) -> void:
	_screen = weakref(screen)
	_dialogue = screen.services.dialogue
	_gifts = screen.services.mystery_gifts


## Says `text`, left on screen, while `work` answers, `seconds` at least; what
## it answered. Given up, at once.
func wait_for(text: String, work: Callable) -> Variant:
	is_waiting = true
	gave_up = false
	await _dialogue.say(text, {"hold": true})
	if gave_up or is_over():
		_end_wait()
		return null
	var start := Time.get_ticks_msec()
	var found: Variant = await work.call()
	while not gave_up and not is_over() and Time.get_ticks_msec() - start < seconds * 1000.0:
		await (_screen.get_ref() as WgScreen).get_tree().process_frame
	_end_wait()
	return found


## Takes the wait's message away; one said since by something else stays.
func _end_wait() -> void:
	is_waiting = false
	if not _dialogue.is_busy():
		_dialogue.close()


## Gives up what `wait_for()` waits for.
func give_up() -> void:
	if not is_waiting or gave_up:
		return
	gave_up = true
	_gifts.cancel()


## Called as the screen closes: gives up, the wait's message with it. The
## screen freed, nothing would take it away.
func stop() -> void:
	if not is_waiting:
		return
	give_up()
	if is_waiting:
		_dialogue.close()


## True once the screen is closed or gone: nothing more is said.
func is_over() -> bool:
	var screen := _screen.get_ref() as WgScreen
	return screen == null or screen.is_closed() or not screen.is_inside_tree()


## Says why `result` gave nothing.
func say_problem(result: WgMysteryGiftResult) -> void:
	await _dialogue.say(PROBLEMS.get(result.status, "wg.gift.failed"))


## Says the game is saved, shows the gift opening, then says if it was not.
func show_received(result: WgMysteryGiftResult) -> void:
	if result.is_saved:
		await _dialogue.say(SAVING_TEXT, {"auto": maxf(seconds, 0.01)})
	if is_over():
		return
	var screens := (_screen.get_ref() as WgScreen).services.screens
	var opening := screens.open(&"mystery_gift_opening", {"gift": result.gift})
	if opening != null and not opening.is_closed():
		await opening.closed
	if not result.is_saved and not is_over():
		await _dialogue.say(NOT_SAVED_TEXT)
