## A screen that records each time it is prepared.
extends WgScreen

## The services given to each preparation, any scene of this script.
static var prepared: Array = []


static func _prepare(services: WgServices) -> void:
	prepared.append(services)
