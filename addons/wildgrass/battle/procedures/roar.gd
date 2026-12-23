## `roar` and `dragon_tail` (feature 33, step 5f): Roar, Whirlwind; Dragon
## Tail, Circle Throw (`basic` first). Its target leaves, one of its side
## drawn to come, "{pokemon} was dragged out!", even held (Wrap, Mean
## Look), but not one anchored (`HELD_FAST_BY`, or rooted by Ingrain, or its
## commander in its mouth). A wild Pokémon alone is blown away when its level is not above the
## user's: the battle ends. Roar and Whirlwind (status moves) against a
## lone wild Pokémon end the battle from either side, as the main games;
## with several wild Pokémon, the player's side's fail and a wild one's
## drag one of the player's out. With no one to come, or a target of a
## higher level, Roar fails, said (the reference: nothing). A target
## already leaving (its Eject Button) is not dragged, as the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The abilities that keep their holder from being made to leave (Mold
## Breaker ignores them).
const HELD_FAST_BY: Array[StringName] = [&"suction_cups", &"guard_dog"]


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if (
		move.category == WgMove.Category.STATUS
		and not targets.any(_can_leave.bind(battle, user, move))
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not target.is_alive() or _held_fast(battle, user, target):
			continue
		if battle.switch_requests.any(
			func(asked: Dictionary) -> bool: return asked["who"] == target
		):
			continue
		if _blown_away(battle, user, target, move):
			battle.switch_requests.append({"who": target, "away": true})
		else:
			battle.switch_requests.append({"who": target, "dragged": true})
	return true


## True if `target` can be made to leave: blown away, or one of its
## trainer's able to come (`bench()` of `battle_trainer.gd`); never one
## held fast, nor a wild one among several.
static func _can_leave(target: WgBattler, battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if _held_fast(battle, user, target):
		return false
	if battle.setup.kind != &"trainer" and (target.side == 1 or _lone_wild(battle)):
		return _blown_away(battle, user, target, move)
	return not _BattleTrainer.bench(battle, target).is_empty()


## A target the battle ends with: a wild foe, its level not above `user`'s;
## for Roar and Whirlwind, either side's target, the wild Pokémon alone.
static func _blown_away(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if battle.setup.kind == &"trainer" or target.level > user.level:
		return false
	if move.category == WgMove.Category.STATUS:
		return _lone_wild(battle)
	return target.side == 1


## True in a wild battle against one wild Pokémon.
static func _lone_wild(battle: WgBattle) -> bool:
	return battle.setup.kind != &"trainer" and battle.sides[1].size() == 1


## True if `target` is anchored: one of `HELD_FAST_BY` (unless `user`
## breaks the mold), rooted by Ingrain, or commanded.
static func _held_fast(battle: WgBattle, user: WgBattler, target: WgBattler) -> bool:
	if target.effect(&"ingrain") != null or target.effect(&"commanded") != null:
		return true
	return (
		target.ability in HELD_FAST_BY
		and not _BattleAbilities.breaks_the_mold(battle, user, target)
	)
