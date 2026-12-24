## Catching (feature 33, step 4), as the reference's catch handler: the
## rate, the balls' rules, the critical capture, the shakes. Better where it
## is wrong: one shake test for a critical capture; the Beast Ball's ×5
## against Ultra Beasts; the Master Ball always catches.
extends RefCounted


## The balls' rules, by the ball data's `catch_rule`: the species' rate
## through the ball, `func(battle, target, ball, rate) -> float`.
## `Wildgrass.battles.add_catch_rule()` registers them. The rates a generation
## changes are the `rules` config's.
static func register(battles: WgBattlesService) -> void:
	battles.add_catch_rule(
		&"dive",
		func(battle: WgBattle, _target: WgBattler, _ball: WgItem, rate: float) -> float:
			return rate * (3.5 if battle.setup.fishing or battle.setup.surfing else 1.0)
	)
	battles.add_catch_rule(
		&"dusk",
		func(battle: WgBattle, _target: WgBattler, _ball: WgItem, rate: float) -> float:
			return (
				rate
				* (
					battle.rules.dusk_ball_rate
					if battle.setup.in_cave or battle.setup.night
					else 1.0
				)
			)
	)
	battles.add_catch_rule(
		&"fast",
		func(_battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
			var form := target.pokemon.form_data()
			return (
				rate
				* (4.0 if form != null and int(form.base_stats.get(&"speed", 0)) >= 100 else 1.0)
			)
	)
	battles.add_catch_rule(&"heavy", _heavy)
	battles.add_catch_rule(&"level", _level)
	battles.add_catch_rule(&"love", _love)
	battles.add_catch_rule(
		&"lure",
		func(battle: WgBattle, _target: WgBattler, _ball: WgItem, rate: float) -> float:
			return rate * (battle.rules.lure_ball_rate if battle.setup.fishing else 1.0)
	)
	battles.add_catch_rule(&"moon", _moon)
	battles.add_catch_rule(
		&"nest",
		func(_battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
			if target.level >= 30:
				return rate
			@warning_ignore("integer_division")
			return rate * clampf(int((41 - target.level) * 4096 / 10.0) / 4096.0, 1.0, 4.0)
	)
	battles.add_catch_rule(
		&"net",
		func(battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
			var met := target.has_type(&"water") or target.has_type(&"bug")
			return rate * (battle.rules.net_ball_rate if met else 1.0)
	)
	battles.add_catch_rule(
		&"quick",
		func(battle: WgBattle, _target: WgBattler, _ball: WgItem, rate: float) -> float:
			return rate * (battle.rules.quick_ball_rate if battle.turn == 0 else 1.0)
	)
	battles.add_catch_rule(
		&"repeat",
		func(battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
			var caught := battle.setup.caught
			var met := caught.is_valid() and bool(caught.call(target.pokemon.species))
			return rate * (battle.rules.repeat_ball_rate if met else 1.0)
	)
	battles.add_catch_rule(
		&"timer",
		func(battle: WgBattle, _target: WgBattler, _ball: WgItem, rate: float) -> float:
			return rate * minf(1.0 + battle.turn * battle.rules.timer_ball_step, 4.0)
	)
	battles.add_catch_rule(
		&"dream",
		func(battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
			return rate * (battle.rules.dream_ball_rate if target.status == &"sleep" else 1.0)
	)


## Added, not multiplied, by weight: the `rules` config's `heavy_ball_added`
## (−20 up to 204.7 kg, then +20, +30, +40); kept in 1–255.
static func _heavy(battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
	var form := target.pokemon.form_data()
	var weight := form.weight if form != null else 0.0
	var added := 0
	var weights := battle.rules.heavy_ball_weights
	for index in weights.size():
		if weight >= weights[index]:
			added = battle.rules.heavy_ball_added[index]
	return clampf(rate + added, 1.0, 255.0)


## ×8, ×4, ×2 when the player's battler is at least 4 times, at least twice,
## above the foe's level.
static func _level(battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
	var own := battle.active(0)
	if own == null:
		return rate
	if target.level * 4 <= own.level:
		return rate * 8.0
	if target.level * 2 <= own.level:
		return rate * 4.0
	return rate * (2.0 if target.level < own.level else 1.0)


## ×8 against the same species of the other gender.
static func _love(battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
	var own := battle.active(0)
	if own == null or own.pokemon.species != target.pokemon.species:
		return rate
	var genders := [own.pokemon.gender, target.pokemon.gender]
	if WgPokemon.Gender.NONE in genders or genders[0] == genders[1]:
		return rate
	return rate * 8.0


## ×4 if its own form evolves with a Moon Stone (the reference reads the
## species' first form).
static func _moon(_battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
	var form := target.pokemon.form_data()
	if form == null:
		return rate
	for evolution: Dictionary in form.evolutions:
		var conditions: Variant = evolution.get("conditions", [])
		for entry: Variant in conditions if conditions is Array else []:
			var condition: Dictionary = entry if entry is Dictionary else {}
			if (
				str(condition.get("type", "")) == "stone"
				and str(condition.get("value", "")) == "moon_stone"
			):
				return rate * 4.0
	return rate


## The Pokémon's rate (`catch_rate()`: its own, else its form's) through
## `ball`: a tenth for an Ultra Beast, five times by the Beast Ball (its
## rule `beast`); else the ball's rule, if any.
static func species_rate(
	battle: WgBattle, target: WgBattler, ball: WgItem, rules: Dictionary[StringName, Callable]
) -> float:
	var rate := float(target.pokemon.catch_rate())
	if battle.safari != null:
		rate = battle.safari.catch_rate(rate)
	var rule := StringName(str(ball.data.get("catch_rule", "")))
	if String(target.pokemon.species) in battle.config.ultra_beasts:
		return rate * (5.0 if rule == &"beast" else 0.1)
	if rule == &"beast":
		return rate * 0.1
	if rules.has(rule):
		return float(rules[rule].call(battle, target, ball, rate))
	return rate


## The reference's `a`: `floor((3M − 2H) × rate × ball × status / 3M)`.
static func final_rate(
	battle: WgBattle, target: WgBattler, ball: WgItem, rules: Dictionary[StringName, Callable]
) -> int:
	var rate := species_rate(battle, target, ball, rules)
	var bonus := float(ball.data.get("catch_rate", 1.0))
	var status := (
		float(battle.config.catch_status_rates.get(String(target.status), 1.0))
		if not target.status.is_empty()
		else 1.0
	)
	var most := target.max_hp * 3.0
	return floori((most - 2.0 * target.hp) * rate * bonus / most * status)


## The throw at `target`: `{shakes, caught, critical}`, drawn on the
## battle's generic draw.
static func throw(
	battle: WgBattle, target: WgBattler, ball: WgItem, rules: Dictionary[StringName, Callable]
) -> Dictionary:
	if bool(ball.data.get("always", false)):
		return {"shakes": 3, "caught": true, "critical": false}
	var a := final_rate(battle, target, ball, rules)
	var factor := 0.0
	var counts := battle.config.critical_capture_counts
	for index in counts.size():
		if battle.setup.caught_count >= counts[index]:
			factor = battle.config.critical_capture_factors[index]
	# A critical capture: one shake test, as the main games (the reference
	# catches at once).
	if battle.random.randi_range(0, 255) < a * factor / 6.0:
		var held := _shake(battle, a)
		return {"shakes": 1 if held else 0, "caught": held, "critical": true}
	if a >= 255:
		return {"shakes": 3, "caught": true, "critical": false}
	var shakes := 0
	for test in 4:
		if not _shake(battle, a):
			break
		shakes += 1
	return {"shakes": mini(shakes, 3), "caught": shakes == 4, "critical": false}


## One shake test: `rand(65536) < floor(65536 / (255 / a)^0.1875)`.
static func _shake(battle: WgBattle, a: int) -> bool:
	if a <= 0:
		return false
	if a >= 255:
		return true
	return battle.random.randi_range(0, 65535) < floori(65536.0 / pow(255.0 / a, 0.1875))
