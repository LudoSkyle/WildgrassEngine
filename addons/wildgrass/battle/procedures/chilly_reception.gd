## `chilly_reception` (wave 4): Chilly Reception starts snow, "It started to
## snow!", for 5 turns (8 with an Icy Rock), then its user leaves as
## U-turn's: the player chooses who comes, a trainer's draws one, nothing
## holds it (Wrap, Mean Look); with no one to come, it stays. Snow on
## already keeps its turns, a primal weather refuses it with its words: its
## user leaves all the same.
##
## Why: Better than the reference: its move brings hail; the main games',
## snow (Bulbapedia, Poképédia).
extends WgMoveProcedure

const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
## The weather it starts.
const WEATHER := &"snow"


## On the whole field: no target to reach or miss.
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	animate(battle, user, move, targets)
	_Weather.start(battle, WEATHER, user)
	if not battle.switch_requests.any(func(asked: Dictionary) -> bool: return asked["who"] == user):
		battle.switch_requests.append({"who": user})
	return true
