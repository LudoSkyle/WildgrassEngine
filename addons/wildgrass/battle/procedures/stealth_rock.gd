## `stealth_rock` (design 39, batch 5): Stealth Rock, as the reference's:
## pointed stones on the foes' side, "Pointed stones float in the air
## around the opposing team!"; once, a second "But it failed!". It reaches
## its side whatever its foes do (Protect, Dig, a doll).
extends WgMoveProcedure

const _StealthRock := preload("res://addons/wildgrass/battle/effects/stealth_rock.gd")


## Sent back (Magic Coat), it lands on its user's side (`thrower()`).
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var side := 1 - thrower(battle, user, move, targets).side
	if _BattleStatuses.side_effect(battle, side, &"stealth_rock") != null:
		battle.say("wg.battle.failed")
		return false
	animate(battle, user, move, targets)
	scatter(battle, side)
	return true


## Pointed stones around `side`, with their words; nothing if they are
## there already.
static func scatter(battle: WgBattle, side: int) -> void:
	if _BattleStatuses.side_effect(battle, side, &"stealth_rock") != null:
		return
	_BattleStatuses.add_side_effect(battle, side, _StealthRock.new(side))
	battle.say("wg.battle.stealth_rock" + ("" if side == 0 else ".foe"))
