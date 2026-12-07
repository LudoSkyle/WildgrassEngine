## What ribbons there are (feature 26): those the game registers, then its
## resources (`res://ribbons/<id>.tres`), then what sources give, every one
## read as the game starts (foundation: Data). The engine ships none.
class_name WgRibbonsService
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Catalog := preload("res://addons/wildgrass/pokemon/catalog.gd")

var _catalog: _Catalog


func _init(paths: _Paths, logger: _Log) -> void:
	_catalog = _Catalog.new(paths, logger, &"ribbons", WgRibbon, &"ribbons", "ribbon")


## Makes `ribbon` known by its id; it wins over a resource or a source's.
func register(ribbon: WgRibbon) -> void:
	_catalog.register(ribbon, ribbon.id)


## Adds an origin of ribbons: `read` is given an id the engine does not
## have and returns its `WgRibbon`, or null; `ids` returns the ids it has.
func add_source(read: Callable, ids := Callable()) -> void:
	_catalog.add_source(read, ids)


## The ribbon of that id; null, logged once, if unknown.
func find(id: StringName) -> WgRibbon:
	return _catalog.find(id) as WgRibbon


func has(id: StringName) -> bool:
	return _catalog.find(id, false) != null
