## `substitute` (design 39, batch 1): Substitute, as the reference's. Its
## PP spent, it fails, "{pokemon} used Substitute!" said first: with a max
## HP below 4, "But it failed!"; with a quarter of its max HP or less, "But
## it does not have enough HP left to make a substitute!" (18:129); with a
## doll already, "{pokemon} already has a substitute!" (19:788). Else the
## user loses a quarter of its max HP, with no hook, for a doll of as many
## HP (`effects/substitute.gd`), shown in its place; Bind on it ends;
## "{pokemon} put in a substitute!" (19:785).
extends WgMoveProcedure

## The part of its user's max HP it costs (Shed Tail's: 2); below this max
## HP, no doll.
var part := 4


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var why := refused(battle, user)
	if why == "wg.battle.substitute.already":
		battle.say(why, {"pokemon": user.name()}, user)
	elif not why.is_empty():
		battle.say(why)
	return why.is_empty() and super(battle, user, move, targets)


## The key of why `user` can't put in a doll, "" if it can.
func refused(_battle: WgBattle, user: WgBattler) -> String:
	if user.max_hp < part:
		return "wg.battle.failed"
	if user.hp * part <= user.max_hp:
		return "wg.battle.substitute.weak"
	if user.effect(&"substitute") != null:
		return "wg.battle.substitute.already"
	return ""


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var doll := _Substitute.new(battle, user)
	battle.events.append(_Substitute.picture(user, true))
	@warning_ignore("integer_division")
	battle.hurt(user, user.max_hp / part)
	user.add_effect(doll)
	var bound := user.effect(&"bind")
	if bound != null:
		bound.kill()
	battle.say("wg.battle.substitute.put_in", {"pokemon": user.name()}, user)
	return true
