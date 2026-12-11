## What the maps of a zone share (`WgMap.zone`): its name and its banner.
class_name WgZone
extends Resource

@export var id: StringName = &""
## A label: the place's name the banner shows; empty, no banner.
@export var name := ""
## The banner's style, for a game's banner to draw (wood, metal, cave…).
@export var banner: StringName = &""
## False: arriving shows no banner, its name still the place's (the
## summary's memo): a Studio zone without a panel (feature 30).
@export var shows_banner := true
## The weather put on (`WgWeatherService.current`, at power 9) as the player
## enters the zone, and kept after it, as the reference's forced weather:
## `none` takes it off; empty, the weather on stays.
@export var weather: StringName = &""
