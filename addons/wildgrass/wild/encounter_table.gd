## Who lives on a terrain: wild Pokémon drawn by weight, each between two
## levels, on the tiles whose `encounter` data is `terrain`.
class_name WgEncounterTable
extends Resource

## The terrain of a tile whose `encounter` data names none (feature 31):
## a table of it is drawn there, as the reference's `RegularGround` groups.
const GROUND := &"regular_ground"

@export var id: StringName = &""
## The tiles it is drawn on: their `encounter` and `encounter_area` data.
@export var terrain: StringName = &"grass"
@export var area := 0
## Empty: a step; else what brings them out (`old_rod`, `rock_smash`…).
@export var tool: StringName = &""
## A story condition; empty: always.
@export var condition := ""
## Its own steps between two wild Pokémon, on average (feature 31); 0: the
## map's. The first table of a terrain gives its countdown's.
@export var steps := 0
## How many come out at once, for battles: 1, 2 (a double), 3 (a triple),
## 5 (a horde).
@export var count := 1
## `[{species, form, min_level, max_level, weight, shiny_rate}]`; `shiny_rate`
## 0: the config's, -1: never.
@export var pokemon: Array[Dictionary] = []


## True if it is drawn on `on_terrain`, `on_area`, with `with_tool`.
func fits(on_terrain: StringName, with_tool: StringName, on_area: int) -> bool:
	return terrain == on_terrain and tool == with_tool and area == on_area
