## The trainers the player fights (feature 33, step 7),
## `Wildgrass.battles.trainers`: those the game registers, then its
## resources (`res://trainers/<id>.tres`), then what sources give (an
## import's), every one read as the game starts (foundation: Data).
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Catalog := preload("res://addons/wildgrass/pokemon/catalog.gd")

var _catalog: _Catalog


func _init(paths: _Paths, logger: _Log) -> void:
	_catalog = _Catalog.new(paths, logger, &"trainers", WgTrainer, &"battle", "trainer")


## Makes `trainer` known by its id; it wins over a resource or a source's.
func register(trainer: WgTrainer) -> void:
	_catalog.register(trainer, trainer.id)


## Adds an origin of trainers: `read` is given an id the engine does not
## have and returns its `WgTrainer`, or null; `ids` returns the ids it has.
func add_source(read: Callable, ids := Callable()) -> void:
	_catalog.add_source(read, ids)


## The trainer of that id; null, logged once, if unknown.
func find(id: StringName) -> WgTrainer:
	return _catalog.find(id) as WgTrainer


## The id of every trainer known, none read.
func ids() -> Array[StringName]:
	return _catalog.ids()
