## A battle's formulas and draws (feature 33), as the reference's and their
## rounding: a stat as it counts now, its stages' factors, types,
## accuracy, critical hits, the generic draw; then a move's hit on its
## target, with its words, and its damage (`damage()`). Each takes the
## battle.
extends RefCounted

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleIllusion := preload("res://addons/wildgrass/battle/battle_illusion.gd")
const _BattleGrowth := preload("res://addons/wildgrass/battle/battle_growth.gd")
const _Ruin := preload("res://addons/wildgrass/battle/abilities/ruin.gd")
const _Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

## The reference gives no recoil after a blow a doll took (Substitute), the
## main games do: true gives theirs, the doll's damage counted.
const RECOIL_FROM_A_DOLL := false
## The reference gives no drain's HP after a blow a doll took, the main
## games do: true gives theirs, the doll's damage counted.
const DRAIN_FROM_A_DOLL := true
## The abilities whose holder's moves of `SCRAPPY_TYPES` hit a Ghost type, as
## a neutral one.
const SCRAPPY: Array[StringName] = [&"scrappy", &"mind_s_eye"]
const SCRAPPY_TYPES: Array[StringName] = [&"normal", &"fighting"]
## The abilities whose holder's moves pass over the target's evasion.
const KEEN: Array[StringName] = [&"keen_eye", &"mind_s_eye"]


## True `percent` times in 100, on the generic draw.
static func chance(battle: WgBattle, percent: float) -> bool:
	return battle.random.randf() * 100.0 < percent


## How hard `type` hits `battler`: each of its types' factors multiplied
## (`type_factors()`), of a move of `user` if given.
static func type_factor(
	battle: WgBattle, type: StringName, battler: WgBattler, user: WgBattler = null
) -> float:
	return product(type_factors(battle, type, battler, user))


## How hard `type` hits each of `battler`'s types, in their order, as its
## effects may replace one (Foresight's Ghost hit by Normal); none for no
## type. `user`: the move's, read for Scrappy.
static func type_factors(
	battle: WgBattle, type: StringName, battler: WgBattler, user: WgBattler = null
) -> Array[float]:
	var factors: Array[float] = []
	if type.is_empty():
		return factors
	var effects := battle.each_effects([battler])
	var grounded := type == &"ground" and battle.is_grounded(battler)
	# Scrappy (design 41, batch 37) and Mind's Eye: their Normal and Fighting moves hit a
	# Ghost type as a neutral one, as the reference's.
	var scrappy := user != null and user.ability in SCRAPPY and type in SCRAPPY_TYPES
	for defending in battler.types:
		var one := battle.types.factor(type, [defending])
		if grounded and defending == &"flying":
			one = 1.0
		if scrappy and defending == &"ghost":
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
	# No Guard (design 41, batch 37), its user's or its target's: it cannot
	# miss, as the reference's.
	if user.ability == &"no_guard" or target.ability == &"no_guard":
		return -1.0
	var evasion: int = target.stages.get(&"evasion", 0)
	# Identified (Foresight, Miracle Eye): its evasion raised no longer
	# counts.
	if target.effect(&"foresight") != null or target.effect(&"miracle_eye") != null:
		evasion = mini(evasion, 0)
	# Keen Eye, Mind's Eye: none of it counts, raised or lowered; Unaware (batch 37)
	# too, unless the target breaks the mold.
	if user.ability in KEEN or _unaware(battle, user, target):
		evasion = 0
	var accuracy: int = user.stages.get(&"accuracy", 0)
	# A target's Unaware: the user's accuracy stages do not count.
	if _unaware(battle, target, user):
		accuracy = 0
	var stage := clampi(accuracy - evasion, -WgBattler.MOST_STAGE, WgBattler.MOST_STAGE)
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


## True if `move` is a critical hit on `target` unless kept off
## (`critical_prevented()`): forced by an effect (Laser Focus), else drawn
## by its stage.
static func is_critical(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if critical_prevented(battle, user, target, move):
		return false
	# One pass over the effects, as before it: each asking draws its speed
	# ties, so another would change the battle's draws.
	var stage := move.critical_rate
	for effect in battle.each_effects([user, target]):
		if effect.forces_critical_hit(user, target, move):
			return true
		stage += effect.critical_count_modifier(user, target, move)
	if stage <= 0:
		return false
	var rates := battle.config.critical_rates
	var rate := rates[mini(stage, rates.size() - 1)]
	return battle.critical_random.randi_range(0, 99999) < rate


## `move` of `user` hurts `target` by `amount`, as the target's effects
## hold it back (`held_back()`): its HP, the critical hit's (naming the
## target when the move strikes several it reached, as the reference's)
## and (when `told`: a move's last blow on it) the effectiveness' words,
## then its fainting. The HP lost.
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
	if doll_blow(battle, user, move, target, amount, critical, effectiveness):
		return 0
	if kept_off(battle, user, move, target, amount, critical, effectiveness):
		return 0
	battle.blows.append(
		{"target": target, "critical": critical, "effectiveness": effectiveness, "last": told}
	)
	var said: Array[WgBattleEvent] = []
	var values := {"pokemon": target.name()}
	if (
		critical
		and battle.procedures != null
		and battle.procedures.procedure_for(move).reached_several
	):
		said.append(WgBattleEvent.message(target.key("wg.battle.critical_on"), values, target))
	elif critical:
		said.append(WgBattleEvent.message("wg.battle.critical"))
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
		said,
		user,
		move
	)
	after_blow(battle, user, move, target, lost, critical)
	return lost


## True if `target`'s doll (Substitute) takes the blow of `move` of `user`,
## as the reference's: `amount`, at most the doll's HP, goes to the doll,
## with no critical hit's nor effectiveness' words, nothing after the
## blow (`after_blow()`), and the blow is kept in `battle.blows` with the
## doll's damage (`substitute`); the user's effects are told
## (`on_post_substitute_damage`: Life Orb). A user with Infiltrator hits
## through it (the doll's test).
static func doll_blow(
	battle: WgBattle,
	user: WgBattler,
	move: WgMove,
	target: WgBattler,
	amount: int,
	critical: bool,
	effectiveness: float
) -> bool:
	if not _Substitute.meets(user, target, move):
		return false
	var doll := target.effect(&"substitute") as _Substitute
	var taken := mini(amount, doll.hp)
	var blow := {"target": target, "critical": critical, "effectiveness": effectiveness}
	blow["substitute"] = taken
	battle.blows.append(blow)
	doll.take(battle, taken)
	for effect in battle.each_effects([user]):
		if effect.holder == user:
			effect.on_post_substitute_damage(battle, target, taken, user, move)
	return true


## True if one of `target`'s effects keeps the blow of `move` of `user`
## off (`blow_prevention()`: Disguise), as the reference's: the blow is
## kept in `battle.blows`, `kept_off`, with no HP of the move's, no
## critical hit's nor effectiveness' words and nothing after it.
static func kept_off(
	battle: WgBattle,
	user: WgBattler,
	move: WgMove,
	target: WgBattler,
	amount: int,
	critical: bool,
	effectiveness: float
) -> bool:
	for effect in battle.each_effects([target]):
		if effect.blow_prevention(battle, target, amount, user, move):
			battle.blows.append(
				{
					"target": target,
					"critical": critical,
					"effectiveness": effectiveness,
					"kept_off": true
				}
			)
			return true
	return false


## True if the action's latest blow is its move's last one on its target
## (`told`: a multi-hit move's last; any other move's), as the reference's
## `last_hit?` (Berserk, Color Change: design 41, batch 40).
static func last_blow(battle: WgBattle) -> bool:
	return battle.blows.is_empty() or bool((battle.blows.back() as Dictionary).get("last", true))


## True if the action's last blow went to a doll, or was kept off
## (`kept_off()`): no recoil after it.
static func doll_took(battle: WgBattle) -> bool:
	if battle.blows.is_empty():
		return false
	var last := battle.blows.back() as Dictionary
	return last.has("substitute") or last.has("kept_off")


## The damage the action's last blow dealt, for a recoil or a drain: `lost`,
## or, when a doll took it, the doll's if `from_a_doll`, else 0; nothing
## from a blow kept off.
static func dealt_for(battle: WgBattle, lost: int, from_a_doll: bool) -> int:
	if not doll_took(battle):
		return lost
	return int((battle.blows.back() as Dictionary).get("substitute", 0)) if from_a_doll else 0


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
	_BattleIllusion.after_blow(battle, user, move, target)
	_BattleGrowth.after_blow(user, move, critical)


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


## The damage of `move` of `user` on `target` in `battle`, the
## reference's formula and its rounding at each step: at least 1, at most
## the target's HP. `power`: the move's, unless given; `defended`: the
## target's stat it hits (Psyshock's defense), else its category's;
## `defense_stages` false leaves that stat's stages out (Sacred Sword);
## `factors`: how hard it hits each of the target's types, else as its
## effects say (`type_factors()`); `attacker`: whose attacking stat and
## its stages it reads, the user's unless given (Foul Play: the target's;
## a critical hit then leaves all its stages out, as the reference's);
## `attacking`: the attacker's stat it reads, else its category's (Body
## Press: its Defense; a critical hit leaves its stages out too). A
## move reaching several deals the `battle` config's `spread_factor` of it
## (a double, step 8). On a doll it meets (`meets()` of
## `effects/substitute.gd`), at most the doll's HP, as the reference's.
static func damage(  # gdlint: ignore=function-arguments-number
	battle: WgBattle,
	user: WgBattler,
	target: WgBattler,
	move: WgMove,
	critical: bool,
	power := -1,
	defended := &"",
	defense_stages := true,
	factors: Array[float] = [],
	attacker: WgBattler = null,
	attacking := &""
) -> int:
	var physical := move.category == WgMove.Category.PHYSICAL
	var stats_from := user if attacker == null else attacker
	var attack_stat := &"attack" if physical else &"special_attack"
	var defense_stat := (
		defended if not defended.is_empty() else &"defense" if physical else &"special_defense"
	)
	# The effects still change it as its category's (Choice Band, a burn).
	var read_stat := attacking if not attacking.is_empty() else attack_stat
	var attack_stage: int = stats_from.stages.get(read_stat, 0)
	var defense_stage: int = target.stages.get(defense_stat, 0) if defense_stages else 0
	if critical:
		attack_stage = (
			maxi(attack_stage, 0) if stats_from == user and read_stat == attack_stat else 0
		)
		defense_stage = mini(defense_stage, 0)
	else:
		# Unaware (design 41, batch 37), as the reference's: its holder
		# hit, the attacking stat's stages do not count (Foul Play's too);
		# its holder hitting, the defending stat's; not on a critical hit.
		if _unaware(battle, target, user):
			attack_stage = 0
		if _unaware(battle, user, target):
			defense_stage = 0
	var attack := floori(stats_from.basis(read_stat) * stage_factor(attack_stage))
	for effect in battle.each_effects([user]):
		attack = floori(attack * effect.stat_modifier(attack_stat))
	var defense := floori(target.basis(defense_stat) * stage_factor(defense_stage))
	for effect in battle.each_effects([target]):
		defense = floori(defense * effect.stat_modifier(defense_stat))
	var both := battle.each_effects([user, target])
	for effect in both:
		attack = floori(attack * effect.attack_multiplier(user, target, move, attack_stat))
		defense = floori(defense * effect.defense_multiplier(user, target, move, defense_stat))
	attack = floori(attack * _Ruin.factor(battle, user, attack_stat))
	defense = floori(defense * _Ruin.factor(battle, target, defense_stat))
	defense = maxi(defense, 1)
	var mod1 := 1.0
	var own_power := move.power if power < 0 else power
	var base_power := own_power
	if battle._spread:
		mod1 *= battle.config.spread_factor
	for effect in both:
		mod1 *= effect.mod1_multiplier(user, target, move, critical)
		base_power = floori(
			base_power * effect.base_power_multiplier(user, target, move, own_power)
		)
	@warning_ignore("integer_division")
	var dealt := user.level * 2 / 5 + 2
	dealt = floori(dealt * base_power)
	@warning_ignore("integer_division")
	dealt = floori(dealt * attack) / 50
	dealt = floori(float(dealt) / defense)
	dealt = floori(dealt * mod1) + 2
	if critical:
		dealt = floori(dealt * battle.config.critical_factor)
		# Sniper: × 1.5 more, as the reference's.
		if user.ability == &"sniper":
			dealt = floori(dealt * 1.5)
	for effect in both:
		dealt = floori(dealt * effect.mod2_multiplier(user, target, move))
	dealt *= battle.damage_random.randi_range(battle.config.random_min, battle.config.random_max)
	@warning_ignore("integer_division")
	dealt /= 100
	if not move.type.is_empty() and user.has_type(move.type):
		# Adaptability: × 2, as the reference's (step 6e).
		dealt = floori(dealt * (2.0 if user.ability == &"adaptability" else battle.config.stab))
	if factors.is_empty():
		factors = type_factors(battle, move.type, target, user)
	for factor in factors:
		dealt = floori(dealt * factor)
	dealt = floori(dealt * mod3(both, user, target, move, factors))
	var most := target.hp
	if _Substitute.meets(user, target, move):
		most = (target.effect(&"substitute") as _Substitute).hp
	return clampi(dealt, 1, maxi(most, 1))


## True if `holder`'s Unaware leaves `other`'s stages out (design 41, batch
## 37): unless `other` breaks the mold.
static func _unaware(battle: WgBattle, holder: WgBattler, other: WgBattler) -> bool:
	return holder.ability == &"unaware" and not _BattleAbilities.breaks_the_mold(battle, other)
