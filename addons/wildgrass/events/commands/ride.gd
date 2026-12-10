## Changes the player's ride (feature 36): `surf` (onto the water ahead),
## `land` (onto the land ahead), `bike` or `acro_bike` (on it), or empty (off
## the bike). What cannot be is logged by the ride, and the list goes on.
class_name WgEventRide
extends WgEventCommand

@export var mode: StringName = &""


func run(running: _Run) -> bool:
	var ride := running.events.ride
	if ride == null:
		return true
	match mode:
		&"surf":
			ride.surf()
		&"land":
			ride.land()
		&"":
			ride.get_off()
		_:
			ride.ride(mode)
	return true
