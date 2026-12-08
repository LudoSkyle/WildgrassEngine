## The map's scene as Studio's scripts reach into it (`$scene`, feature
## 22): its sprites (`scene.spriteset`), the pictures among them playing on
## the screen (step 4). The Studio layer's; nothing of the engine depends on
## it.
extends RefCounted

## The sprites of the map's scene (`$scene.spriteset`).
var spriteset: Spriteset:
	get:
		return Spriteset.new(_events.get_ref())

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
