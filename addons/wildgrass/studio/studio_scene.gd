## The map's scene as Studio's scripts reach into it (`$scene`, feature
## 22): its sprites (`scene.spriteset`), the pictures among them playing on
## the screen (step 4), and the message box's window
## (`scene.message_window`). The Studio layer's; nothing of the engine
## depends on it.
extends RefCounted

## The sprites of the map's scene (`$scene.spriteset`).
var spriteset: Spriteset:
	get:
		return Spriteset.new(_events.get_ref())
## The message box's window, as Studio's scripts dress the next message
## (`$scene.message_window`).
var message_window: MessageWindow:
	get:
		return MessageWindow.new(_events.get_ref())

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)


## The map's sprites, as Studio's scripts find a picture among them.
class Spriteset:
	extends RefCounted

	var _events: WeakRef

	func _init(events: WgEventsService) -> void:
		_events = weakref(events)

	## Picture `number`'s sprite (`sprite_picture(2)`).
	func sprite_picture(number: int) -> PictureSprite:
		var events: WgEventsService = _events.get_ref()
		return PictureSprite.new(events.screen if events != null else null, number)


## A picture's sprite, as Studio's scripts wait for its GIF, hold its loop
## and move it on.
class PictureSprite:
	extends RefCounted

	## True: its GIF, once on its last frame, stays there; kept for the
	## number (`gif_loop_disabled = true`).
	var gif_loop_disabled: bool:
		get:
			return _screen != null and not _screen.is_picture_looping(_number)
		set(disabled):
			if _screen != null:
				_screen.set_picture_looping(_number, not disabled)

	var _screen: WgScreenService
	var _number: int

	func _init(screen: WgScreenService, number: int) -> void:
		_screen = screen
		_number = number

	## True on its GIF's last frame, and with no GIF (`gif_done?`).
	func gif_done() -> bool:
		return _screen == null or _screen.picture_done(_number)

	## Its GIF moved one tick at once (`update`).
	func update() -> void:
		if _screen != null:
			_screen.step_picture(_number)


## The message box's window as Studio's scripts dress the next message:
## its frame, its speaker's, its place, and whether it goes on once written.
## Each is for that message alone (the dialogue's `next_message()`), dropped
## once it is shown, as the reference drops its overwrites; given again
## before it, they add up. Studio's scripts only write them: read back, each
## is what this window was given, not the next message's. Its font, alone,
## lasts (`apply_font()`, until `reset_font()`).
class MessageWindow:
	extends RefCounted

	## The reference's places, as the box's: its left one is at the bottom
	## too.
	const PLACES: Dictionary[StringName, String] = {
		&"top": "top", &"middle": "middle", &"bottom": "bottom", &"left": "bottom"
	}

	## The next message's frame, a skin's name (`windowskin_overwrite =
	## 'm_18'`).
	var windowskin_overwrite := "":
		set(skin):
			windowskin_overwrite = skin
			_next(WgEventMessageWindow.options_for(_events.get_ref(), skin, "", false))
	## The next message's speaker's window, a skin's name.
	var nameskin_overwrite := "":
		set(skin):
			nameskin_overwrite = skin
			_next(WgEventMessageWindow.options_for(_events.get_ref(), "", skin, false))
	## True: the next message goes on once written, with no key.
	var auto_skip := false:
		set(skip):
			auto_skip = skip
			_next(WgEventMessageWindow.options_for(_events.get_ref(), "", "", skip))
	## The next message's place: `&"top"`, `&"middle"`, `&"bottom"` or
	## `&"left"` (the bottom). The reference's right and its `[x, y]` are not
	## followed: said, and the message stays where it was.
	var position_overwrite: Variant = null:
		set(place):
			position_overwrite = place
			var events: WgEventsService = _events.get_ref()
			var name := StringName(str(place))
			if PLACES.has(name):
				_next({"place": PLACES[name]})
			elif events != null:
				events.report_unsupported("a message's place %s" % [place])

	var _events: WeakRef

	func _init(events: WgEventsService) -> void:
		_events = weakref(events)

	## The lists' messages written in font `id` from now on, its file at the
	## text's size (`apply_font(5)`): the events' `message_font`. A font the
	## look has not: the text's own.
	func apply_font(id: int) -> void:
		var events: WgEventsService = _events.get_ref()
		if events != null:
			events.message_font = str(id)

	## The text's own font back (`reset_font`).
	func reset_font() -> void:
		var events: WgEventsService = _events.get_ref()
		if events != null:
			events.message_font = ""

	func _next(options: Dictionary) -> void:
		var events: WgEventsService = _events.get_ref()
		if events != null and events.dialogue != null and not options.is_empty():
			events.dialogue.next_message(options)
