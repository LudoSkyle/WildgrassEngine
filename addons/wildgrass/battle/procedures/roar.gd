## `roar` and `dragon_tail` (feature 33, step 5f): Roar, Whirlwind; Dragon
## Tail, Circle Throw (`basic` first). Its target leaves, one of its side
## drawn to come, "{pokemon} was dragged out!", even held (Wrap, Mean
## Look). A wild Pokémon alone is blown away when its level is not above
## the user's: the battle ends. With no one to come, or a wild Pokémon of a
## higher level, Roar fails, said (the reference: nothing).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if move.category == WgMove.Category.STATUS and not targets.any(_can_leave.bind(battle, user)):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not target.is_alive():
			continue
		if _blown_away(battle, user, target):
			battle.switch_requests.append({"who": target, "away": true})
		else:
			battle.switch_requests.append({"who": target, "dragged": true})
	return true


## True if `target` can be made to leave: blown away, or one of its side
## able to come.
static func _can_leave(target: WgBattler, battle: WgBattle, user: WgBattler) -> bool:
	if battle.setup.kind != &"trainer" and target.side == 1:
		return _blown_away(battle, user, target)
	for other: WgBattler in battle.sides[target.side]:
		if other.is_alive() and not other.on_field() and not other.pokemon.is_egg():
			return true
	return false


## A wild foe, its level not above `user`'s.
static func _blown_away(battle: WgBattle, user: WgBattler, target: WgBattler) -> bool:
	return battle.setup.kind != &"trainer" and target.side == 1 and target.level <= user.level
