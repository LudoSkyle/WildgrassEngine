## `counter`, `mirror_coat`, `metal_burst` (design 41, batch 16), as the
## main games: it hits back the last foe whose move took HP from its user
## this turn, a physical move for Counter, a special one for Mirror Coat,
## any for Metal Burst, dealing twice (Metal Burst: 1.5 times) the HP its
## user lost to that move. A blow its doll took took no HP: it doesn't
## count. "But it failed!" with no such foe, or, as the reference's, on a
## Ghost type (Counter) or a Dark type (Mirror Coat). No critical hit, no
## effectiveness.
extends "res://addons/wildgrass/battle/procedures/fixed_damage.gd"

## The category of the move each answers, by its effect; none: any.
const CATEGORIES: Dictionary[StringName, WgMove.Category] = {
	&"counter": WgMove.Category.PHYSICAL,
	&"mirror_coat": WgMove.Category.SPECIAL,
}
## The type each fails on, by its effect.
const SHIELDS: Dictionary[StringName, StringName] = {
	&"counter": &"ghost",
	&"mirror_coat": &"dark",
}
## The HP lost multiplied by, by its effect; none: 2.
const FACTORS: Dictionary[StringName, float] = {&"metal_burst": 1.5}


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]) -> bool:
	var answered := last_blow(battle, user, move)
	var attacker := WgBattler.dealer(answered) if not answered.is_empty() else null
	if attacker == null or attacker.has_type(SHIELDS.get(move.effect, &"")):
		battle.say("wg.battle.failed")
		return false
	var aimed: Array[WgBattler] = [attacker]
	return super(battle, user, move, aimed)


func fixed(battle: WgBattle, user: WgBattler, _target: WgBattler, move: WgMove) -> int:
	return floori(lost_to(battle, user, move) * FACTORS.get(move.effect, 2.0))


## The last blow of a foe's move on the field, of the category `move`
## answers, that took HP from `user` this turn (one of its
## `damage_taken`); {} if none.
static func last_blow(battle: WgBattle, user: WgBattler, move: WgMove) -> Dictionary:
	var foes := battle.foes_of(user)
	for index in range(user.damage_taken.size() - 1, -1, -1):
		var taken: Dictionary = user.damage_taken[index]
		if int(taken["turn"]) != battle.turn:
			break
		var used: WgMove = taken["move"]
		if (
			used != null
			and int(taken["lost"]) > 0
			and WgBattler.dealer(taken) in foes
			and (not CATEGORIES.has(move.effect) or used.category == CATEGORIES[move.effect])
		):
			return taken
	return {}


## The HP `user` lost to the move of its `last_blow()`, each of its hits.
static func lost_to(battle: WgBattle, user: WgBattler, move: WgMove) -> int:
	var last := last_blow(battle, user, move)
	var lost := 0
	for index in range(user.damage_taken.find(last), -1, -1):
		var taken: Dictionary = user.damage_taken[index]
		if (
			int(taken["turn"]) != battle.turn
			or taken["move"] != last["move"]
			or WgBattler.dealer(taken) != WgBattler.dealer(last)
		):
			break
		lost += int(taken["lost"])
	return lost
