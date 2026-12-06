## A control that is not a screen, though it has a `_prepare()`.
extends Control

static var prepared := 0


static func _prepare(_services: WgServices) -> void:
	prepared += 1
