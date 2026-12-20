## `stockpile` (design 41, batch 28): Stockpile, Spit Up, Swallow, as the
## reference's, on one count (`effects/stockpile.gd`). Stockpile adds one,
## "But it failed!" at the most. Spit Up and Swallow fail with none. Spit
## Up hits with 100 power for each, then uses them up. Swallow gives back
## a quarter, a half or all of its user's max HP for one, two or three,
## then uses them up; at full HP, "{pokemon}'s HP is full!", they stay.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Stockpile := preload("res://addons/wildgrass/battle/effects/stockpile.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
## Spit Up's power for each one stockpiled.
const POWER_EACH := 100
## Swallow's quarters of its user's max HP given back, by count.
const SWALLOWED: Array[int] = [0, 1, 2, 4]


func _init() -> void:
	sure_effect = true


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if not super(battle, user, move):
		return false
	var count := count_of(user)
	return count < _Stockpile.MOST if move.effect == &"stockpile" else count > 0


func power_of(_battle: WgBattle, user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return POWER_EACH * count_of(user)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var pile := user.effect(&"stockpile") as _Stockpile
	if move.effect == &"stockpile":
		if pile == null:
			pile = _Stockpile.new()
			user.add_effect(pile)
		pile.increase(battle)
	# Its user fainted as it hit (a Rocky Helmet): nothing left to use.
	elif pile == null:
		return true
	elif move.effect == &"swallow":
		var amount := roundi(user.max_hp * SWALLOWED[pile.count] / 4.0)
		if _BattleHealth.heal_or_say_full(battle, user, amount) > 0:
			pile.use(battle)
	else:
		pile.use(battle)
	return true


## How many `user` stockpiled.
static func count_of(user: WgBattler) -> int:
	var pile := user.effect(&"stockpile") as _Stockpile
	return pile.count if pile != null else 0
