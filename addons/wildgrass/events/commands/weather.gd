## Sets the weather of the maps outside (feature 17): `none`, `rain`,
## `storm`, `snow`, or any weather the game has, at its power (how many of
## its particles fall, how opaque its layer). How long it fades in: not yet.
class_name WgEventWeather
extends WgEventCommand

@export var weather: StringName = &"none"
@export_range(0, 9) var power := 5
@export var seconds := 0.0


func run(running: _Run) -> bool:
	var service := running.events.weather
	if service != null:
		service.power = power
		service.current = weather
	return true
