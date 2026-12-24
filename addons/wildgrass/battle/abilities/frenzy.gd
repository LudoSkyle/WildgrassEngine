## Orichalcum Pulse and Hadron Engine: as its holder comes in, its banner,
## then, its own line in place of the usual one, the sun (8 turns with a Heat
## Rock) and "{pokemon} turned the sunlight harsh, sending its ancient pulse
## into a frenzy!" (66:1686), or Electric Terrain (8 turns with a Terrain
## Extender) and "{pokemon} turned the ground into Electric Terrain,
## energizing its futuristic engine!" (66:1694). On already: "{pokemon}
## basked in the sunlight…" (66:1690), "{pokemon} used the Electric Terrain…"
## (66:1698); a primal weather refusing the sun: nothing. While it is on, its
## moves hit with 4/3 of its Attack (Orichalcum Pulse, in the sun felt) or of
## its Special Attack (Hadron Engine, grounded or not). The reference says
## neither line of the sun nor that of a terrain on already.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

const FACTOR := 5461.0 / 4096.0
## The sun, primal or not.
const SUNS: Array[StringName] = [&"sunny", &"hardsun"]


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	var started := false
	if name == &"hadron_engine":
		started = _Terrain.appliable(battle, &"electric_terrain")
	else:
		started = _Weather.appliable(battle, &"sunny")
		if not started and (battle.weather == null or battle.weather.name not in SUNS):
			return
	show_banner(battle)
	var key := "wg.battle." + name
	if not started:
		battle.say(key + ".already", {"pokemon": holder.name()}, holder)
	elif name == &"hadron_engine":
		_Terrain.start(battle, &"electric_terrain", holder, key)
	else:
		_Weather.start(battle, &"sunny", holder, key, true)


func attack_multiplier(
	user: WgBattler, _target: WgBattler, _move: WgMove, stat: StringName
) -> float:
	if user != holder:
		return 1.0
	var frenzied := false
	if name == &"hadron_engine":
		var terrain := current_battle.terrain if current_battle != null else null
		frenzied = (
			stat == &"special_attack"
			and terrain != null
			and not terrain.is_dead()
			and terrain.name == &"electric_terrain"
		)
	else:
		# The battle's sun: its holder's Utility Umbrella changes nothing.
		frenzied = (
			stat == &"attack"
			and current_battle != null
			and _BattleField.feels(current_battle, &"sunny")
		)
	return FACTOR if frenzied else 1.0
