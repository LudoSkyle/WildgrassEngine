## Yawn's drowsiness (design 39, batch 3), as the reference's: at the end
## of the next turn, its holder falls asleep (`give_status()`, Yawn's user
## the launcher: Insomnia, Sweet Veil… keep it awake with their words;
## Safeguard, raised since, does not). It
## ends unsaid when its holder has a status by then, or stands on Electric
## or Misty Terrain; gone when its holder leaves.
extends WgBattleEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The terrains that end it.
const WAKING_TERRAINS: Array[StringName] = [&"electric_terrain", &"misty_terrain"]

## True once its sleep is given, its last turn: Safeguard lets it through.
var due := false

## Yawn's user.
var _origin: WeakRef


func _init(origin: WgBattler) -> void:
	name = &"drowsiness"
	counter = 2
	_origin = weakref(origin)


func on_end_turn_event(battle: WgBattle) -> void:
	if counter != 1:
		return
	var terrain := battle.terrain
	if (
		(
			terrain != null
			and terrain.name in WAKING_TERRAINS
			and _BattleField.on_terrain(battle, holder)
		)
		or not holder.status.is_empty()
	):
		kill()
		return
	due = true
	_BattleStatuses.give_status(battle, holder, &"sleep", _origin.get_ref() as WgBattler)
