## `protect` (feature 33, step 5c): Protect and its kind protect their
## user until the end of the turn ("{pokemon} protected itself!"); Endure
## leaves it 1 HP ("{pokemon} braced itself!"). "But it failed!" if no one
## acts after its user this turn; Mat Block only on its user's first turn
## out; after a row of successes, a chance of 1 in 3 to the row's power
## (the `battle` config's `protect_divisor`, `protect_row_most`), Quick
## Guard and Wide Guard never drawn, as the reference's.
extends WgMoveProcedure

const _Protect := preload("res://addons/wildgrass/battle/effects/protect.gd")
const _Endure := preload("res://addons/wildgrass/battle/effects/endure.gd")
## Never drawn.
const GUARDS: Array[StringName] = [&"quick_guard", &"wide_guard"]
## The words of those that don't say "{pokemon} protected itself!".
const WORDS: Dictionary[StringName, String] = {
	&"endure": "wg.battle.braced",
	&"quick_guard": "wg.battle.quick_guard",
	&"wide_guard": "wg.battle.wide_guard",
}


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not usable(battle, user, move):
		battle.say("wg.battle.failed")
		return false
	animate(battle, user, move, targets)
	for target in targets:
		target.add_effect(_Endure.new() if move.id == &"endure" else _Protect.new(move.id))
		battle.say(WORDS.get(move.id, "wg.battle.protect"), {"pokemon": target.name()}, target)
	return true


## True if it may work this turn, its chance drawn.
func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if move.id == &"mat_block" and not user.first_turn_out(battle.turn):
		return false
	var after := battle.fighting().any(
		func(other: WgBattler) -> bool:
			return other != user and other.is_alive() and other.attack_order > user.attack_order
	)
	if not after:
		return false
	if move.id in GUARDS:
		return true
	var row := mini(successes(user), battle.config.protect_row_most)
	return _BattleFormulas.chance(battle, 100.0 / pow(battle.config.protect_divisor, row))


## Its user's row of successes of this kind (`kind`: the moves' procedure)
## since it came out.
static func successes(user: WgBattler, kind := &"protect") -> int:
	var row := 0
	for index in range(user.history.size() - 1, -1, -1):
		var used: Dictionary = user.history[index]
		var past := used["move"] as WgMove
		if int(used["turn"]) <= user.came_out or past.effect != kind or not used["success"]:
			break
		row += 1
	return row
