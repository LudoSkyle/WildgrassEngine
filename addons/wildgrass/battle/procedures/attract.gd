## `attract` (Attract, design 39, batch 2), as the reference's: its target,
## of the other gender (neither one genderless) and not in love already,
## falls in love with its user, "{pokemon} fell in love!" (19:327); else
## "It doesn't affect…", before its ability (Oblivious) is asked. A target
## holding a Destiny Knot makes its user fall in love with it too, the
## item's banner then the same words, unless its user is in love already.
extends WgMoveProcedure

const _Attract := preload("res://addons/wildgrass/battle/effects/attract.gd")
const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if not may_love(user, target) or target.effect(&"attract") != null:
		return true
	return super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		fall(battle, target, user)
		if target.active_item(battle) == &"destiny_knot" and user.effect(&"attract") == null:
			var banner := WgBattleEvent.of(&"item", target)
			banner.what = target.held_item
			battle.events.append(banner)
			fall(battle, user, target)
	return true


## `who` falls in love with `loved`: "{pokemon} fell in love!".
static func fall(battle: WgBattle, who: WgBattler, loved: WgBattler) -> void:
	who.add_effect(_Attract.new(loved))
	_BattleAnimate.play(battle, who, &"statuses", &"attract")
	battle.say("wg.battle.attract.fell", {"pokemon": who.name()}, who)


## True if `one` and `other` are of two genders, neither genderless.
static func may_love(one: WgBattler, other: WgBattler) -> bool:
	var genders := [one.gender(), other.gender()]
	return WgPokemon.Gender.NONE not in genders and genders[0] != genders[1]
