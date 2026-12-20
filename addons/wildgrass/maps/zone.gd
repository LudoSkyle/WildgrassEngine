## What the maps of a zone share (`WgMap.zone`): its name and its banner,
## where it is on the world maps, its wild Pokémon.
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
## The world maps it is on (`WgWorldMap`'s ids); entering it makes the first
## the player's.
@export var world_maps: Array[StringName] = []
## The player's cell on the world map while in it; (-1, -1): its first cell
## on the grid.
@export var position := Vector2i(-1, -1)
## Where Fly lands (feature 42): `{"map": <map id>, "cell": Vector2i}`;
## empty, Fly cannot go there.
@export var fly_point: Dictionary = {}
## The maps it covers.
@export var maps: Array[StringName] = []
## Its wild Pokémon: encounter tables' ids, all of them whatever their
## conditions (`WgZonesService.habitat`).
@export var encounters: Array[StringName] = []
