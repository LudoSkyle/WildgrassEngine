## A battle's formulas and draws (feature 33), as the reference's and their
## rounding: a stat as it counts now, its stages' factors, types,
## accuracy, critical hits, the generic draw; then a move's hit on its
## target, with its words. Each takes the battle; `WgBattle.damage()` uses
## them.
extends RefCounted


## True `percent` times in 100, on the generic draw.
static func chance(battle: WgBattle, percent: float) -> bool:
	return battle.random.randf() * 100.0 < percent


## How hard `type` hits `battler`: each of its types' factors multiplied
## (`type_factors()`).
static func type_factor(battle: WgBattle, type: StringName, battler: WgBattler) -> float:
	return product(type_factors(battle, type, battler))


## How hard `type` hits each of `battler`'s types, in their order, as its
## effects may replace one (Foresight's Ghost hit by Normal); none for no
## type.
static func type_factors(battle: WgBattle, type: StringName, battler: WgBattler) -> Array[float]:
	var factors: Array[float] = []
	if type.is_empty():
		return factors
	var effects := battle.each_effects([battler])
	var grounded := type == &"ground" and battle.is_grounded(battler)
	for defending in battler.types:
		var one := battle.types.factor(type, [defending])
		if grounded and defending == &"flying":
			one = 1.0
		for effect in effects:
			var replaced := effect.type_factor(type, defending)
			if replaced >= 0.0:
				one = replaced
		factors.append(one)
	return factors


## The damage's last modifier, each of `effects`' `mod3_multiplier()`
## (Strong Jaw, Tinted Lens), as the reference's `calc_mod3`; `factors`:
## how hard `move` hits each of `target`'s types.
static func mod3(
	effects: Array[WgBattleEffect],
	user: WgBattler,
	target: WgBattler,
	move: WgMove,
	factors: Array[float]
) -> float:
	var result := 1.0
	var effectiveness := product(factors)
	for effect in effects:
		result *= effect.mod3_multiplier(user, target, move, effectiveness)
	return result


## `factors` multiplied; 1 for none.
static func product(factors: Array[float]) -> float:
	var all := 1.0
	for factor in factors:
		all *= factor
	return all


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
## reference multiplies the two apart; Keen Eye's user ignores evasion),
## times the effects' (Hustle). -1: it cannot miss (0 accuracy, or on its
## user).
static func chance_of_hit(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> float:
	if move.accuracy <= 0 or target == user:
		return -1.0
	var evasion: int = target.stages.get(&"evasion", 0)
	# Identified (Foresight): its evasion raised no longer counts.
	if target.effect(&"foresight") != null:
		evasion = mini(evasion, 0)
	# Keen Eye: none of it counts, raised or lowered.
	if user.ability == &"keen_eye":
		evasion = 0
	var stage := clampi(
		user.stages.get(&"accuracy", 0) - evasion, -WgBattler.MOST_STAGE, WgBattler.MOST_STAGE
	)
	var chance := move.accuracy * accuracy_factor(stage)
	for effect in battle.each_effects([user, target]):
		chance *= effect.chance_of_hit_multiplier(user, target, move)
	return chance


## True if a move of `chance` in 100 (`chance_of_hit()`) reaches its
## target, on the accuracy draw.
static func hits(battle: WgBattle, chance: float) -> bool:
	return chance < 0.0 or battle.accuracy_random.randi_range(0, 99) < chance


## True if an effect keeps any critical hit of `move` off `target` (Shell
## Armor), before a draw.
static func critical_prevented(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	for effect in battle.each_effects([user, target]):
		if effect.prevents_critical_hit(user, target, move):
			return true
	return false


## True if `move` is a critical hit on `target`, by its stage, unless kept
## off (`critical_prevented()`).
static func is_critical(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if critical_prevented(battle, user, target, move):
		return false
	var stage := move.critical_rate
	for effect in battle.each_effects([user, target]):
		stage += effect.critical_count_modifier(user, target, move)
	if stage <= 0:
		return false
	var rates := battle.config.critical_rates
	var rate := rates[mini(stage, rates.size() - 1)]
	return battle.critical_random.randi_range(0, 99999) < rate


## `move` of `user` hurts `target` by `amount`, as the target's effects
## hold it back (`held_back()`): its HP, the critical hit's and (when
## `told`) the effectiveness' words, then its fainting. The HP lost.
static func hurt_by_move(
	battle: WgBattle,
	user: WgBattler,
	move: WgMove,
	target: WgBattler,
	amount: int,
	critical: bool,
	effectiveness: float,
	told := true
) -> int:
	battle.blows.append({"target": target, "critical": critical, "effectiveness": effectiveness})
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
	var lost := battle.hurt(
		target,
		held_back(battle, user, move, target, amount, said),
		(
			&"very_effective"
			if effectiveness > 1.0
			else &"not_very_effective" if effectiveness < 1.0 else &"effective"
		),
		said
	)
	after_blow(battle, user, move, target, lost, critical)
	return lost


## After a blow of `move` of `user` took `lost` HP from `target`
## (`critical`: a critical hit, kept in its `critical_taken`): the effects
## of both are asked, `on_post_damage` if it stands, else
## `on_post_damage_death`.
static func after_blow(
	battle: WgBattle, user: WgBattler, move: WgMove, target: WgBattler, lost: int, critical := false
) -> void:
	target.critical_taken = critical
	for effect in battle.each_effects([user, target]):
		if target.is_alive():
			effect.on_post_damage(battle, target, lost, user, move)
		else:
			effect.on_post_damage_death(battle, target, lost, user, move)


## The damage `move` of `user` deals `target`, as the target's effects
## change it (Endure); their words go in `said`.
static func held_back(
	battle: WgBattle,
	user: WgBattler,
	move: WgMove,
	target: WgBattler,
	amount: int,
	said: Array[WgBattleEvent]
) -> int:
	for effect in battle.each_effects([target]):
		amount = effect.damage_from_move(battle, target, amount, user, move, said)
	return amount
