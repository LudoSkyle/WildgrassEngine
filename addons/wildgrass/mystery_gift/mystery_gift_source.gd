## Where mystery gifts come from besides the game's files: extend it to ask a
## server of your own, and set it as `Wildgrass.mystery_gifts.source`. What it
## answers is checked as the game's gifts are. Its methods may be coroutines.
class_name WgMysteryGiftSource
extends RefCounted


## The gifts to choose from: an array of gifts, `{giftId, title, items,
## creatures, eggs}`; null if it cannot answer. One with a `code` is not shown.
func list_gifts() -> Variant:
	return null


## The gift `_code` opens (letters in capitals, no space around); `{}` if
## none; null if it cannot answer.
func find_by_code(_code: String) -> Variant:
	return null


## The answer awaited is no longer wanted: stop what you can. One that comes
## all the same is ignored.
func cancel() -> void:
	pass
