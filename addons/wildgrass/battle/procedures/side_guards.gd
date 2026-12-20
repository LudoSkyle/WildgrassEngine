## Moves guarding their user's side (design 41, batch 26), as the
## reference's, once per use whatever their targets: Tailwind
## (`effects/tailwind.gd`, "The Tailwind blew from behind your team!",
## 18:146) and Mist (`effects/mist.gd`, "Your team became shrouded in
## mist!", 18:142) fail, "But it failed!", while theirs is on; Lucky Chant
## (`effects/lucky_chant.gd`, "Lucky Chant shielded your team from
## critical hits!", 18:150) fails saying nothing; the foe's words one
## further. Crafty Shield (`effects/crafty_shield.gd`) guards each of its
## targets, its user and its allies, "Crafty Shield protected your team!"
## (18:211, 212 for the foe's).
extends WgMoveProcedure

const _Tailwind := preload("res://addons/wildgrass/battle/effects/tailwind.gd")
const _LuckyChant := preload("res://addons/wildgrass/battle/effects/lucky_chant.gd")
const _Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const _CraftyShield := preload("res://addons/wildgrass/battle/effects/crafty_shield.gd")

## The words of each move as it guards the player's side.
const WORDS: Dictionary[StringName, String] = {
	&"tailwind": "wg.battle.tailwind",
	&"lucky_chant": "wg.battle.lucky_chant",
	&"mist": "wg.battle.mist",
	&"crafty_shield": "wg.battle.crafty_shield",
}


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var side := user.side
	if move.effect == &"crafty_shield":
		for target in targets:
			target.add_effect(_CraftyShield.new())
	elif _BattleStatuses.side_effect(battle, side, move.effect) != null:
		if move.effect != &"lucky_chant":
			battle.say("wg.battle.failed")
		return false
	else:
		match move.effect:
			&"tailwind":
				_BattleStatuses.add_side_effect(battle, side, _Tailwind.new(side))
			&"lucky_chant":
				_BattleStatuses.add_side_effect(battle, side, _LuckyChant.new(side))
			&"mist":
				_BattleStatuses.add_side_effect(battle, side, _Mist.new(battle, side))
	animate(battle, user, move, targets)
	battle.say(WORDS[move.effect] + ("" if side == 0 else ".foe"))
	return true
