## A map's wild encounters: put one anywhere in a map scene. Its tables are
## drawn on the tiles whose `encounter` data they name.
class_name WgEncounters
extends Node

## The steps between two wild Pokémon, on average, for the tables that give
## none (feature 31): each terrain's countdown is drawn as `rand(steps) +
## rand(steps) + 1`, the reference's. 0: none come out by a step.
@export var steps := 0
## The map's own tables.
@export var tables: Array[WgEncounterTable] = []
## Tables found by id (`Wildgrass.encounters.find()`).
@export var table_ids: Array[StringName] = []
