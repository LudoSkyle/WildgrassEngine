## The mining game's record and modes as Studio's scripts read and set them
## (`PFM.game_state.mining_game`), on `Wildgrass.mining`: each of Studio's
## names, the engine's field. The Studio layer's.
extends RefCounted

var first_time: bool:
	get:
		return _mining.first_time
	set(value):
		_mining.first_time = value
var dynamite_unlocked: bool:
	get:
		return _mining.dynamite_unlocked
	set(value):
		_mining.dynamite_unlocked = value
var hard_mode: bool:
	get:
		return _mining.hard_mode
	set(value):
		_mining.hard_mode = value
var nb_game_launched: int:
	get:
		return _mining.launched
	set(value):
		_mining.launched = value
var nb_game_success: int:
	get:
		return _mining.won
	set(value):
		_mining.won = value
var nb_game_failed: int:
	get:
		return _mining.lost
	set(value):
		_mining.lost = value
var nb_items_dug: int:
	get:
		return _mining.items_dug
	set(value):
		_mining.items_dug = value
var nb_pickaxe_hit: int:
	get:
		return _mining.hits.get(&"pickaxe", 0)
	set(value):
		_mining.hits[&"pickaxe"] = value
var nb_mace_hit: int:
	get:
		return _mining.hits.get(&"mace", 0)
	set(value):
		_mining.hits[&"mace"] = value
var nb_dynamite_hit: int:
	get:
		return _mining.hits.get(&"dynamite", 0)
	set(value):
		_mining.hits[&"dynamite"] = value

var _mining: WgMiningService


func _init(mining: WgMiningService) -> void:
	_mining = mining
