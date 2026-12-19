## How the AI weighs a move (feature 33, step 7b), as the reference's move
## heuristics: the power curve, the move's kind, and the procedures' own
## weighings, each from an AI level. A weighing is `{weigh, effectiveness,
## power, always}`: `weigh` is `func(battle, move, user, target) -> float`;
## `effectiveness` and `power` false when it leaves them out (it weighs
## them itself); `always` true when it counts below the level that sees
## the move's kind. `Wildgrass.battles.register_ai_weighing()` adds one.
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const _Procedure := preload("res://addons/wildgrass/battle/move_procedure.gd")
const _WeatherMove := preload("res://addons/wildgrass/battle/procedures/weather.gd")

## The moves left out of the power curve: the Z-Moves, never chosen in a
## battle (their own power would stretch it), as the reference's.
const Z_MOVES: Array[StringName] = [
	&"breakneck_blitz",
	&"all_out_pummeling",
	&"supersonic_skystrike",
	&"acid_downpour",
	&"tectonic_rage",
	&"continental_crush",
	&"savage_spin_out",
	&"never_ending_nightmare",
	&"corkscrew_crash",
	&"inferno_overdrive",
	&"hydro_vortex",
	&"bloom_doom",
	&"gigavolt_havoc",
	&"shattered_psyche",
	&"subzero_slammer",
	&"devastating_drake",
	&"black_hole_eclipse",
	&"twinkle_tackle",
	&"catastropika",
	&"sinister_arrow_raid",
	&"malicious_moonsault",
	&"oceanic_operetta",
	&"splintered_stormshards",
	&"let_s_snuggle_forever",
	&"clangorous_soulblaze",
	&"guardian_of_alola",
	&"searing_sunraze_smash",
	&"menacing_moonraze_maelstrom",
	&"light_that_burns_the_sky",
	&"soul_stealing_7_star_strike",
	&"stoked_sparksurfer",
	&"extreme_evoboost",
	&"pulverizing_pancake",
	&"genesis_supernova",
	&"10_000_000_volt_thunderbolt",
]
## The blows a multi-hit move is weighed for: 3.1 on average, 4.5 with the
## Loaded Dice, 5 with Skill Link; two for `2hits`.
const MULTI_HITS := 3.1
const LOADED_DICE_HITS := 4.5
const SKILL_LINK_HITS := 5.0
## The blows Triple Kick is weighed for: six times its power.
const TRIPLE_KICK_HITS := 6.0
## How far the HP between Endeavor's target and its user moves its weight.
const ENDEAVOR_SCALE := 1.5

## The power curve of each moves service, fitted once: `{mean, std}`.
static var _curves: Dictionary[int, Dictionary] = {}


## Registers the engine's weighings on `battles`, the reference's for the
## procedures the engine has.
static func register(battles: WgBattlesService) -> void:
	var healing := {"weigh": _healing, "effectiveness": false, "power": false, "always": true}
	battles.register_ai_weighing(&"heal", healing, 1)
	battles.register_ai_weighing(&"heal_weather", healing, 1)
	battles.register_ai_weighing(
		&"heal_bell", {"weigh": _curing, "effectiveness": false, "power": false, "always": true}, 1
	)
	battles.register_ai_weighing(
		&"reflect", {"weigh": _wall, "effectiveness": false, "power": false, "always": true}, 1
	)
	battles.register_ai_weighing(
		&"weather", {"weigh": _weather, "effectiveness": true, "power": false, "always": true}, 1
	)
	battles.register_ai_weighing(
		&"weather",
		{"weigh": _weather_with_item, "effectiveness": true, "power": false, "always": true},
		3
	)
	battles.register_ai_weighing(
		&"terrain", {"weigh": _terrain, "effectiveness": true, "power": false, "always": true}, 1
	)
	battles.register_ai_weighing(
		&"terrain",
		{"weigh": _terrain_with_item, "effectiveness": true, "power": false, "always": true},
		3
	)
	battles.register_ai_weighing(
		&"multi_hit",
		{"weigh": _multi_hit, "effectiveness": true, "power": false, "always": false},
		3
	)
	battles.register_ai_weighing(
		&"2hits", {"weigh": _two_hits, "effectiveness": true, "power": false, "always": false}, 3
	)
	battles.register_ai_weighing(
		&"triple_kick",
		{"weigh": _triple_kick, "effectiveness": true, "power": false, "always": false},
		3
	)
	battles.register_ai_weighing(
		&"endeavor",
		{"weigh": _endeavor.bind(false), "effectiveness": false, "power": true, "always": false},
		1
	)
	battles.register_ai_weighing(
		&"endeavor",
		{"weigh": _endeavor.bind(true), "effectiveness": false, "power": true, "always": false},
		4
	)
	battles.register_ai_weighing(
		&"safe_guard",
		{
			"weigh": _unstackable_side.bind(&"safeguard"),
			"effectiveness": false,
			"power": true,
			"always": true
		},
		1
	)
	battles.register_ai_weighing(
		&"fake_out", {"weigh": _fake_out, "effectiveness": true, "power": true, "always": false}, 2
	)
	battles.register_ai_weighing(
		&"burn_up", {"weigh": _burn_up, "effectiveness": true, "power": true, "always": false}, 2
	)
	battles.register_ai_weighing(
		&"last_resort",
		{"weigh": _last_resort, "effectiveness": true, "power": true, "always": false},
		2
	)
	for effect: Array in [
		[&"cantflee", &"cant_escape"],
		[&"foresight", &"foresight"],
		[&"disable", &"disable"],
		[&"aqua_ring", &"aqua_ring"],
	]:
		battles.register_ai_weighing(
			effect[0],
			{
				"weigh": _unstackable.bind(effect[1]),
				"effectiveness": false,
				"power": true,
				"always": true
			},
			1
		)


## The power's weight, from 0.75 to 1: the game's damaging moves' curve, as
## the reference's (an error function centred on their median power × 1.5,
## spread by their 10th to 90th percentiles).
static func power_weight(battle: WgBattle, power: float) -> float:
	var curve := power_curve(battle)
	return 0.75 + 0.125 * (1.0 + _erf((power - float(curve["mean"])) / float(curve["std"])))


## The curve fitted on the battle's moves, once for each moves service:
## `{mean, std}`.
static func power_curve(battle: WgBattle) -> Dictionary:
	var key := battle.moves.get_instance_id() if battle.moves != null else 0
	if not _curves.has(key):
		var powers: Array[int] = []
		for move in battle.moves.all() if battle.moves != null else []:
			var id := String(move.id)
			if (
				move.power > 0
				and not id.begins_with("max_")
				and not id.begins_with("gmax_")
				and not move.id in Z_MOVES
			):
				powers.append(move.power)
		powers.sort()
		var stab := 1.5
		var mean := stab * _percentile(powers, 0.5)
		var sigma := maxf(
			stab * (_percentile(powers, 0.9) - _percentile(powers, 0.1)) / 2.5631, 20.0
		)
		_curves[key] = {"mean": mean, "std": sigma * sqrt(2.0)}
	return _curves[key]


## The weight of the move's kind, the reference's default: a status move 1;
## else the square root of its user's attack over its target's defense
## (Sp. Atk over Sp. Def for a special move), their raw stats.
static func kind_weight(
	_battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	if move.category == WgMove.Category.STATUS:
		return 1.0
	var special := move.category == WgMove.Category.SPECIAL
	var attack := float(user.basis(&"special_attack" if special else &"attack"))
	var defense := float(target.basis(&"special_defense" if special else &"defense"))
	return sqrt(attack / defense) if defense > 0.0 else 1.0


## How hard `move` of `user` hits `target`: its same type's bonus times its
## types' factor; a status move 1, or 0 if it cannot touch it.
static func effectiveness(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	var procedure: _Procedure = battle.procedures.procedure_for(move)
	var factor := procedure.effectiveness_of(battle, user, target, move)
	if move.category == WgMove.Category.STATUS:
		return 0.0 if factor == 0.0 else 1.0
	var stab := 1.0
	if not move.type.is_empty() and user.has_type(move.type):
		stab = 2.0 if user.ability == &"adaptability" else battle.config.stab
	return stab * factor


## A low weight, drawn from 0.25 to 0.5: a move whose effect is on already.
static func low_odd(battle: WgBattle) -> float:
	return battle.random.randf() * 0.25 + 0.25


## Last Resort: low while it would fail (`usable()` of its procedure), as
## the reference's; else the kind's weight.
static func _last_resort(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	if not battle.procedures.procedure_for(move).usable(battle, user, move):
		return low_odd(battle)
	return kind_weight(battle, move, user, target)


## Burn Up: the kind's weight from a user of its type, else low.
##
## Why: Better than the reference: its weighing is the wrong way round, low
## from a user of its type, the one it works from.
static func _burn_up(battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler) -> float:
	if user.has_type(move.type):
		return kind_weight(battle, move, user, target)
	return low_odd(battle)


## Fake Out: 1.5 on its user's first turn out, when it works (`usable()`
## of its procedure), else low, as the reference's.
static func _fake_out(battle: WgBattle, move: WgMove, user: WgBattler, _target: WgBattler) -> float:
	if battle.procedures.procedure_for(move).usable(battle, user, move):
		return 1.5
	return low_odd(battle)


## Heal, Recover, Roost, Synthesis…: the HP its target lacks, twice; none
## under Heal Block, nor on a foe.
static func _healing(_battle: WgBattle, _move: WgMove, user: WgBattler, target: WgBattler) -> float:
	if target.effect(&"heal_block") != null or target.side != user.side or target.max_hp <= 0:
		return 0.0
	return (1.0 - float(target.hp) / target.max_hp) * 2.0


## Heal Bell, Aromatherapy: 0.75 to 1 when its target has a status to cure.
## The reference draws it with its damage's draw.
static func _curing(battle: WgBattle, _move: WgMove, _user: WgBattler, target: WgBattler) -> float:
	if (
		target.effect(&"heal_block") != null
		or target.ability == &"soundproof"
		or not target.is_alive()
		or target.status.is_empty()
	):
		return 0.0
	return 0.75 + battle.random.randf() * 0.25


## Reflect, Light Screen, Aurora Veil: none when its wall is up, nor Aurora
## Veil out of hail; 0.8 when no foe has a move it would weaken (the
## reference turns that test around); else 0.9 to 1.
static func _wall(battle: WgBattle, move: WgMove, user: WgBattler, _target: WgBattler) -> float:
	if _BattleStatuses.side_effect(battle, user.side, move.id) != null:
		return 0.0
	if move.id == &"aurora_veil" and _BattleField.weather_felt(battle) != &"hail":
		return 0.0
	var weakened := {&"reflect": WgMove.Category.PHYSICAL, &"light_screen": WgMove.Category.SPECIAL}
	if weakened.has(move.id) and not _foes_have(battle, user, weakened[move.id]):
		return 0.8
	return 0.9 + battle.random.randf() * 0.1


## True if a foe of `user` on the field knows a move of `category`.
static func _foes_have(battle: WgBattle, user: WgBattler, category: int) -> bool:
	for foe in battle.foes_of(user):
		for slot in foe.moves:
			var known: WgMove = battle.moves.find(slot.move) if battle.moves != null else null
			if known != null and known.category == category:
				return true
	return false


## Rain Dance, Sunny Day…: 0.8, low when its weather would not start (on
## already, or refused by a primal weather).
static func _weather(battle: WgBattle, move: WgMove, _user: WgBattler, _target: WgBattler) -> float:
	var weather: StringName = _WeatherMove.WEATHERS.get(move.id, &"")
	var futile := not _Weather.appliable(battle, weather)
	return 0.8 * (low_odd(battle) if futile else 1.0)


## The same, × 1.1 when its user holds the rock that lengthens it.
static func _weather_with_item(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	var weight := _weather(battle, move, user, target)
	var rock: StringName = _Weather.ROCKS.get(_WeatherMove.WEATHERS.get(move.id, &""), &"")
	return weight * 1.1 if not rock.is_empty() and user.active_item(battle) == rock else weight


## Electric Terrain…: 0.8, low when its terrain is on already.
static func _terrain(battle: WgBattle, move: WgMove, _user: WgBattler, _target: WgBattler) -> float:
	var on := battle.terrain != null and battle.terrain.name == move.id
	return 0.8 * (low_odd(battle) if on else 1.0)


## The same, × 1.1 with the Terrain Extender.
static func _terrain_with_item(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	var weight := _terrain(battle, move, user, target)
	return weight * 1.1 if user.active_item(battle) == &"terrain_extender" else weight


## A multi-hit move: its kind, times the power of the blows it may land.
static func _multi_hit(battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler) -> float:
	var hits := MULTI_HITS
	if user.active_item(battle) == &"loaded_dice":
		hits = LOADED_DICE_HITS
	if user.ability == &"skill_link":
		hits = SKILL_LINK_HITS
	return _blows(battle, move, user, target, hits)


static func _two_hits(battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler) -> float:
	return _blows(battle, move, user, target, 2.0)


## Triple Kick: weighed for six times its power (10 + 20 + 30), as the
## reference's.
static func _triple_kick(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	return _blows(battle, move, user, target, TRIPLE_KICK_HITS)


## Endeavor, as the reference's: none on a target its type keeps it off
## (a Ghost type), low when its target has no more HP than its user, else
## the kind's weight; `scaled` (from level 4), times 0.5 to 1.5 by the HP
## between them against their mean max HP (`ENDEAVOR_SCALE`).
static func _endeavor(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler, scaled: bool
) -> float:
	if effectiveness(battle, move, user, target) == 0.0:
		return 0.0
	var gap := target.hp - user.hp
	if gap <= 0:
		return low_odd(battle)
	var weight := kind_weight(battle, move, user, target)
	if not scaled:
		return weight
	var mean := (user.max_hp + target.max_hp) / 2.0
	return weight * minf(0.5 + gap / mean * ENDEAVOR_SCALE, 1.5)


static func _blows(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler, hits: float
) -> float:
	var procedure: _Procedure = battle.procedures.procedure_for(move)
	var power := procedure.power_of(battle, user, target, move) * hits
	return (
		kind_weight(battle, move, user, target)
		* power_weight(battle, power * effectiveness(battle, move, user, target))
	)


## A move whose effect does not add up (Mean Look, Foresight, Aqua Ring):
## low when its target has it already.
static func _unstackable(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler, effect: StringName
) -> float:
	return (
		low_odd(battle)
		if target.effect(effect) != null
		else kind_weight(battle, move, user, target)
	)


## Safeguard: low when its target's side has it already, as the
## reference's.
static func _unstackable_side(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler, effect: StringName
) -> float:
	return (
		low_odd(battle)
		if _BattleStatuses.side_effect(battle, target.side, effect) != null
		else kind_weight(battle, move, user, target)
	)


static func _percentile(sorted: Array[int], fraction: float) -> float:
	if sorted.is_empty():
		return 0.0
	return float(sorted[floori((sorted.size() - 1) * fraction)])


## The error function (Abramowitz and Stegun 7.1.26, within 1.5e-7).
static func _erf(x: float) -> float:
	var sign_of := 1.0 if x >= 0.0 else -1.0
	var t := 1.0 / (1.0 + 0.3275911 * absf(x))
	var sum := 1.061405429
	for factor: float in [-1.453152027, 1.421413741, -0.284496736, 0.254829592]:
		sum = sum * t + factor
	return sign_of * (1.0 - sum * t * exp(-x * x))
