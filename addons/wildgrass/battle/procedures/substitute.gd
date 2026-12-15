## `substitute` (design 39, batch 1): Substitute, as the reference's. Its
## PP spent, it fails, "{pokemon} used Substitute!" said first: with a max
## HP below 4, "But it failed!"; with a quarter of its max HP or less, "But
## it does not have enough HP left to make a substitute!" (18:129); with a
## doll already, "{pokemon} already has a substitute!" (19:788). Else the
## user loses a quarter of its max HP, with no hook, for a doll of as many
## HP (`effects/substitute.gd`), shown in its place; Bind on it ends;
## "{pokemon} put in a substitute!" (19:785).
extends WgMoveProcedure

## Below this max HP, no doll.
const LEAST_MAX_HP := 4


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if user.max_hp < LEAST_MAX_HP:
		battle.say("wg.battle.failed")
		return false
	if user.hp * LEAST_MAX_HP <= user.max_hp:
		battle.say("wg.battle.substitute.weak")
		return false
	if user.effect(&"substitute") != null:
		battle.say("wg.battle.substitute.already", {"pokemon": user.name()}, user)
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var doll := _Substitute.new(battle, user)
	battle.events.append(_Substitute.picture(user, true))
	battle.hurt(user, doll.hp)
	user.add_effect(doll)
	var bound := user.effect(&"bind")
	if bound != null:
		bound.kill()
	battle.say("wg.battle.substitute.put_in", {"pokemon": user.name()}, user)
	return true
