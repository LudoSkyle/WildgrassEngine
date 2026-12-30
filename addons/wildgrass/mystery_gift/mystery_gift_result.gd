## What came of asking for a mystery gift.
class_name WgMysteryGiftResult
extends RefCounted

enum Status {
	## Every part of it is the player's.
	RECEIVED,
	## No gift has that id or that code.
	UNKNOWN,
	## The player received it before.
	ALREADY,
	## The bag has no room for its items: nothing received.
	NO_BAG_ROOM,
	## The party and the boxes have no room for its Pokémon: nothing received.
	NO_POKEMON_ROOM,
	## It could not be given: nothing received.
	FAILED,
	## The source of the gifts did not answer.
	NO_ANSWER,
	## The question was given up (`cancel()`).
	CANCELLED,
}

var status := Status.UNKNOWN
## What was received, as `received()` of `WgMysteryGiftsService` lists it;
## empty unless `RECEIVED`.
var gift: Dictionary = {}
## True once the game is written with the gift in it. False: the player has
## the gift, and must save the game to keep it.
var is_saved := false


static func of(found: Status) -> WgMysteryGiftResult:
	var result := WgMysteryGiftResult.new()
	result.status = found
	return result


func is_received() -> bool:
	return status == Status.RECEIVED
