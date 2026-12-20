## Stockpile's count (design 41, batch 28), as the reference's: up to
## `MOST`, each one raising its holder's Defense and Special Defense by a
## stage, "{pokemon} stockpiled {count}!" first. Spit Up and Swallow use
## it up (`use()`): the stages it gave taken back, "{pokemon}'s stockpiled
## effect wore off!". Gone when its holder leaves; not passed by Baton
## Pass (the stages are).
extends WgBattleEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
## The most it counts.
const MOST := 3
## The stats each one raises.
const RAISED: Array[StringName] = [&"defense", &"special_defense"]

## How many its holder stockpiled.
var count := 0
## The stages it gave, by stat: none past the most, Contrary's turned.
var _given: Dictionary[StringName, int] = {}


func _init() -> void:
	name = &"stockpile"


## One more, its words said, then its stages.
func increase(battle: WgBattle) -> void:
	count += 1
	battle.say("wg.battle.stockpiled", {"pokemon": holder.name(), "count": count}, holder)
	for stat in RAISED:
		var before: int = holder.stages[stat]
		_BattleStatuses.change_stage(battle, holder, stat, 1)
		_given[stat] = _given.get(stat, 0) + holder.stages[stat] - before


## Used up: the stages it gave taken back, its words said, gone.
func use(battle: WgBattle) -> void:
	for stat in RAISED:
		_BattleStatuses.change_stage(battle, holder, stat, -_given.get(stat, 0), holder)
	battle.say("wg.battle.stockpile.ended", {"pokemon": holder.name()}, holder)
	_BattleStatuses.remove_effect(battle, holder.effects, self)
