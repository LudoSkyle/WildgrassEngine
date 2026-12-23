## The procedures of the attacks of Generations VII to IX on the field, the
## team, the stats and the items (spec MOV-420 on), by name.
## `more_procedures.gd` has them registered, with how the AI weighs them.
extends RefCounted

const _AiWeighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _WallBlow := preload("res://addons/wildgrass/battle/procedures/wall_blow.gd")
const _HazardBlow := preload("res://addons/wildgrass/battle/procedures/hazard_blow.gd")
const _IceSpinner := preload("res://addons/wildgrass/battle/procedures/ice_spinner.gd")
const _HpForStats := preload("res://addons/wildgrass/battle/procedures/hp_for_stats.gd")
const _TeamHeal := preload("res://addons/wildgrass/battle/procedures/team_heal.gd")
const _EatBerries := preload("res://addons/wildgrass/battle/procedures/eat_berries.gd")
const _Coating := preload("res://addons/wildgrass/battle/procedures/coating.gd")
const _ShedTail := preload("res://addons/wildgrass/battle/procedures/shed_tail.gd")

## The part of its max HP Life Dew gives back to each.
const TEAM_HEALED := 0.25

## The status moves the AI weighs low when they would fail.
const WHILE_USABLE: Array[StringName] = [
	&"clangorous_soul", &"fillet_away", &"stuff_cheeks", &"no_retreat", &"revival_blessing"
]

const PROCEDURES: Dictionary[StringName, GDScript] = {
	&"glitzy_glow": _WallBlow,
	&"baddy_bad": _WallBlow,
	&"stone_axe": _HazardBlow,
	&"ceaseless_edge": _HazardBlow,
	&"freezy_frost": preload("res://addons/wildgrass/battle/procedures/freezy_frost.gd"),
	&"sappy_seed": preload("res://addons/wildgrass/battle/procedures/sappy_seed.gd"),
	&"sparkly_swirl": preload("res://addons/wildgrass/battle/procedures/sparkly_swirl.gd"),
	&"ice_spinner": _IceSpinner,
	&"steel_roller": _IceSpinner,
	&"eerie_spell": preload("res://addons/wildgrass/battle/procedures/eerie_spell.gd"),
	&"upper_hand": preload("res://addons/wildgrass/battle/procedures/upper_hand.gd"),
	&"clear_smog": preload("res://addons/wildgrass/battle/procedures/haze.gd"),
	&"do_nothing": preload("res://addons/wildgrass/battle/procedures/do_nothing.gd"),
	&"clangorous_soul": _HpForStats,
	&"fillet_away": _HpForStats,
	&"take_heart": preload("res://addons/wildgrass/battle/procedures/take_heart.gd"),
	&"life_dew": _TeamHeal,
	&"jungle_healing": _TeamHeal,
	&"stuff_cheeks": _EatBerries,
	&"teatime": _EatBerries,
	&"corrosive_gas": preload("res://addons/wildgrass/battle/procedures/corrosive_gas.gd"),
	&"doodle": preload("res://addons/wildgrass/battle/procedures/doodle.gd"),
	&"dragon_cheer": preload("res://addons/wildgrass/battle/procedures/dragon_cheer.gd"),
	&"order_up": preload("res://addons/wildgrass/battle/procedures/order_up.gd"),
	&"jaw_lock": preload("res://addons/wildgrass/battle/procedures/jaw_lock.gd"),
	&"no_retreat": preload("res://addons/wildgrass/battle/procedures/no_retreat.gd"),
	&"octolock": preload("res://addons/wildgrass/battle/procedures/octolock.gd"),
	&"salt_cure": _Coating,
	&"syrup_bomb": _Coating,
	&"tar_shot": preload("res://addons/wildgrass/battle/procedures/tar_shot.gd"),
	&"shed_tail": _ShedTail,
	&"revival_blessing": preload("res://addons/wildgrass/battle/procedures/revival_blessing.gd"),
}


## Gives `battles` each procedure here, and the AI's weighings of them.
static func register(battles: WgBattlesService) -> void:
	for name: StringName in PROCEDURES:
		battles.register_procedure(name, PROCEDURES[name])
	battles.register_ai_weighing(
		&"steel_roller",
		{"weigh": _while_usable, "effectiveness": true, "power": true, "always": false},
		3
	)
	for name: StringName in WHILE_USABLE:
		battles.register_ai_weighing(name, _status(_while_usable, true), 1)
	for name: StringName in [&"life_dew", &"jungle_healing"]:
		battles.register_ai_weighing(name, _status(_team_healing, false), 1)
	battles.register_ai_weighing(&"dragon_cheer", _status(_unless_focused, true), 1)
	battles.register_ai_weighing(&"octolock", _status(_unless_bound, true), 1)
	battles.register_ai_weighing(&"shed_tail", _status(_while_shed, true), 1)


## A status move's weighing: the effectiveness left out, the power (since
## its user came out) kept if `power`, counted below the level that sees
## the move's kind.
static func _status(weigh: Callable, power: bool) -> Dictionary:
	return {"weigh": weigh, "effectiveness": false, "power": power, "always": true}


## The kind's weight while the move would work (`usable()` of its
## procedure), else low, as Last Resort's.
static func _while_usable(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	if battle.procedures.procedure_for(move).usable(battle, user, move):
		return _AiWeighing.kind_weight(battle, move, user, target)
	return _AiWeighing.low_odd(battle)


## Life Dew, Jungle Healing: for its user and each of its allies on the
## field, the HP it would give back, twice, as `heal`'s weighing, none
## under Heal Block; Jungle Healing, 1 more for a status, as Rest's.
static func _team_healing(
	battle: WgBattle, move: WgMove, user: WgBattler, _target: WgBattler
) -> float:
	var weight := 0.0
	var team := _BattleTargets.allies_of(battle, user)
	team.append(user)
	for battler in team:
		if battler.max_hp > 0 and battler.effect(&"heal_block") == null:
			weight += minf(1.0 - float(battler.hp) / battler.max_hp, TEAM_HEALED) * 2.0
		if move.effect == &"jungle_healing" and not battler.status.is_empty():
			weight += 1.0
	return weight


## Dragon Cheer: low when no ally on the field can still be cheered, as the
## reference's on a target cheered already.
static func _unless_focused(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	for ally in _BattleTargets.allies_of(battle, user):
		if ally.effect(&"focus_energy") == null:
			return _AiWeighing.kind_weight(battle, move, user, target)
	return _AiWeighing.low_odd(battle)


## Octolock: low on a target Bind or its kind holds already, as Mean
## Look's on one held.
static func _unless_bound(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	if target.effect(&"bind") != null:
		return _AiWeighing.low_odd(battle)
	return _AiWeighing.kind_weight(battle, move, user, target)


## Shed Tail: low while its user can't put in its doll, or with no one to
## come.
static func _while_shed(
	battle: WgBattle, move: WgMove, user: WgBattler, target: WgBattler
) -> float:
	var procedure := battle.procedures.procedure_for(move) as _ShedTail
	if procedure != null and not procedure.refused(battle, user).is_empty():
		return _AiWeighing.low_odd(battle)
	return _AiWeighing.kind_weight(battle, move, user, target)
