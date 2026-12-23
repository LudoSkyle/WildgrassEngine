## Protosynthesis and Quark Drive, as the reference's: in the sun felt
## (Protosynthesis) or on Electric Terrain, grounded or not (Quark Drive), as
## the holder comes in or as either starts: its banner, its words; else by its
## Booster Energy, used up: the item's banner, its words. Then its highest
## stat, its stages counted, not its items (of a tie, the first of `STATS`),
## is × 1.3, Speed × 1.5: "{pokemon}'s Attack was heightened!". By the item,
## until it leaves the field; else until the sun or the terrain ends, said,
## its Booster Energy then used. Not one transformed.
## Why: The reference changes the stat raised as a weather changes, and says
## nothing as it ends, though it has the words.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")

const BOOSTER := &"booster_energy"
## The stats it may raise, in the order that breaks a tie.
const STATS: Array[StringName] = [
	&"attack", &"defense", &"special_attack", &"special_defense", &"speed"
]

## The stat raised (empty: none), and whether by the item.
var _stat: StringName = &""
var _by_item := false


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == holder and with != holder:
		_stat = &""
	elif with == holder:
		_settle(battle)


func on_weather_change(battle: WgBattle, _felt: StringName, _last: StringName) -> void:
	_settle(battle)


func on_terrain_change(battle: WgBattle, _terrain: StringName, _last: StringName) -> void:
	_settle(battle)


func stat_modifier(stat: StringName) -> float:
	if stat != _stat:
		return 1.0
	return 1.5 if stat == &"speed" else 1.3


## Its raise ended or begun, by the field and its item as they are.
func _settle(battle: WgBattle) -> void:
	var around := _is_around(battle)
	if not _stat.is_empty() and not _by_item and not around:
		_stat = &""
		battle.say("wg.battle.%s.ended" % name, {"pokemon": holder.name()}, holder)
	if not _stat.is_empty() or holder.is_transformed():
		return
	_by_item = not around
	if around:
		show_banner(battle)
		battle.say("wg.battle.%s" % name, {"pokemon": holder.name()}, holder)
	elif holder.active_item(battle) == BOOSTER:
		var banner := WgBattleEvent.of(&"item", holder)
		banner.what = BOOSTER
		battle.events.append(banner)
		_BattleItems.use_up(battle, holder)
		battle.say("wg.battle.%s.booster" % name, {"pokemon": holder.name()}, holder)
	else:
		return
	_stat = _highest()
	battle.say("wg.battle.heightened.%s" % _stat, {"pokemon": holder.name()}, holder)


## True if what raises it is on the field.
func _is_around(battle: WgBattle) -> bool:
	if name == &"protosynthesis":
		return _BattleField.weather_felt(battle) == &"sunny"
	return battle.terrain != null and battle.terrain.name == &"electric_terrain"


func _highest() -> StringName:
	var best := STATS[0]
	for stat in STATS:
		if _worth(stat) > _worth(best):
			best = stat
	return best


func _worth(stat: StringName) -> int:
	return floori(holder.basis(stat) * _BattleFormulas.stage_factor(holder.stages[stat]))
