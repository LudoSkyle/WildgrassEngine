## Comatose (design 41, batch 10), as the reference's: its holder acts
## asleep for every reader (`acts_asleep()` of `WgBattle`: Snore, Dream
## Eater, Wake-Up Slap) and no major status reaches it: "But it failed!",
## no banner, even from a mold breaker. Nothing is said as it comes in.
extends WgAbilityEffect

## The statuses it keeps off.
const KEPT: Array[StringName] = [&"poison", &"toxic", &"burn", &"paralysis", &"freeze", &"sleep"]


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, _launcher: WgBattler, _move: WgMove
) -> StringName:
	if target != holder or status not in KEPT:
		return &""
	battle.say("wg.battle.failed")
	return PREVENT
