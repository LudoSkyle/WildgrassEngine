## Studio's switches the engine keeps (feature 36), read from it and written
## to it as the reference's scripts set them: 23 on the bike, 17 on the Acro
## Bike, 76 held on it. The Studio layer's; nothing of the engine depends on
## it.
extends RefCounted

const BIKE := &"switch_23"
const ACRO_BIKE := &"switch_17"
const HELD := &"switch_76"

## The story holding them, while held.
var _story: WeakRef


## Makes the switches views of `ride`.
func hold(story: WgStoryService, ride: WgRideService) -> void:
	if story == null or ride == null:
		return
	for pair: Array in [[BIKE, &"bike"], [ACRO_BIKE, &"acro_bike"]]:
		var flag: StringName = pair[0]
		var bike: StringName = pair[1]
		story.hold_flag(
			flag,
			func() -> bool: return ride.mode == bike,
			func(on: bool) -> void: _ride_bike(ride, bike, on)
		)
	story.hold_flag(HELD, func() -> bool: return ride.held, func(on: bool) -> void: ride.held = on)
	_story = weakref(story)


## Gives the switches back to the story.
func release() -> void:
	var story: WgStoryService = _story.get_ref() if _story != null else null
	if story != null:
		for flag: StringName in [BIKE, ACRO_BIKE, HELD]:
			story.release_flag(flag)
	_story = null


## On: on `bike`; off: off it. The story writes only a change: off, the
## player was on it.
static func _ride_bike(ride: WgRideService, bike: StringName, on: bool) -> void:
	if on:
		ride.ride(bike)
	else:
		ride.get_off()
