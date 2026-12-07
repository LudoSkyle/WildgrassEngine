## A battle's formulas and draws (feature 33), as the reference's and their
## rounding: a stat as it counts now, its stages' factors, types,
## accuracy, critical hits, the generic draw; then a move's hit on its
## target, with its words. Each takes the battle; `WgBattle.damage()` uses
## them.
extends RefCounted


## True `percent` times in 100, on the generic draw.
static func chance(battle: WgBattle, percent: float) -> bool:
	return battle.random.randf() * 100.0 < percent


## How hard `type` hits `battler`: each of its types' factors multiplied.
static func type_factor(battle: WgBattle, type: StringName, battler: WgBattler) -> float:
	if type.is_empty():
		return 1.0
	var factor := 1.0
	for defending in battler.types:
		factor *= battle.types.factor(type, [defending])
	return factor


## A stat as it counts now: its basis × its stage, then × each effect's
## modifier, rounded down at each step, as the reference's.
static func stat_of(battle: WgBattle, battler: WgBattler, stat: StringName) -> int:
	var value := floori(battler.basis(stat) * stage_factor(battler.stages.get(stat, 0)))
	for effect in battle.each_effects([battler]):
		value = floori(value * effect.stat_modifier(stat))
	return value


## A stat's stage as a factor: `(2 + s) / 2` up, `2 / (2 - s)` down.
static func stage_factor(stage: int) -> float:
	return (2.0 + stage) / 2.0 if stage >= 0 else 2.0 / (2.0 - stage)


## Accuracy and evasion's: in thirds.
static func accuracy_factor(stage: int) -> float:
	return (3.0 + stage) / 3.0 if stage >= 0 else 3.0 / (3.0 - stage)


## The chance in 100 that `move` reaches `target`: the move's accuracy ×
## one stage, the user's accuracy less the target's evasion, bounded (the
## reference multiplies the two apart). -1: it cannot miss (0 accuracy, or
## on its user).
static func chance_of_hit(
	_battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> float:
	if move.accuracy <= 0 or target == user:
		return -1.0
	var stage := clampi(
		user.stages.get(&"accuracy", 0) - target.stages.get(&"evasion", 0),
		-WgBattler.MOST_STAGE,
		WgBattler.MOST_STAGE
	)
	return move.accuracy * accuracy_factor(stage)


## True if a move of `chance` in 100 (`chance_of_hit()`) reaches its
## target, on the accuracy draw.
static func hits(battle: WgBattle, chance: float) -> bool:
	return chance < 0.0 or battle.accuracy_random.randi_range(0, 99) < chance


## True if `move` is a critical hit on `target`, by its stage.
static func is_critical(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	var stage := move.critical_rate
	for effect in battle.each_effects([user, target]):
		stage += effect.critical_count_modifier(user, target, move)
	if stage <= 0:
		return false
	var rates := battle.config.critical_rates
	var rate := rates[mini(stage, rates.size() - 1)]
	return battle.critical_random.randi_range(0, 99999) < rate


## `move` hurts `target` by `amount`: its HP, the critical hit's and (when
## `told`) the effectiveness' words, then its fainting. The HP lost.
static func hurt_by_move(
	battle: WgBattle,
	target: WgBattler,
	amount: int,
	critical: bool,
	effectiveness: float,
	told := true
) -> int:
	var said: Array[WgBattleEvent] = []
	if critical:
		said.append(WgBattleEvent.message("wg.battle.critical"))
	var values := {"pokemon": target.name()}
	if told and effectiveness > 1.0:
		said.append(WgBattleEvent.message(target.key("wg.battle.super_effective"), values, target))
	elif told and effectiveness > 0.0 and effectiveness < 1.0:
		said.append(
			WgBattleEvent.message(target.key("wg.battle.not_very_effective"), values, target)
		)
	return battle.hurt(
		target,
		amount,
		(
			&"very_effective"
			if effectiveness > 1.0
			else &"not_very_effective" if effectiveness < 1.0 else &"effective"
		),
		said
	)
