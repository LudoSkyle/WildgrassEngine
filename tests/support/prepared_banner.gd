## A place's banner that records each time it is prepared.
extends WgLocationBanner

static var prepared := 0


static func _prepare(_services: WgServices) -> void:
	prepared += 1
