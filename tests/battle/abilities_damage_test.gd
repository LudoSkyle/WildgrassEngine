extends GdUnitTestSuite

# The abilities of step 6e''a (feature 33) that change the damage: the last
# modifier (Strong Jaw, Tinted Lens), the attack by move (Water Bubble),
# the move's own power (Technician), the added effect taken off (Sheer
# Force), a Fire move taken in (Flash Fire).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const FlashFire := preload("res://addons/wildgrass/battle/abilities/flash_fire.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


## A field effect doubling every move's power, asked before the abilities.
class Doubling:
	extends WgBattleEffect

	func base_power_multiplier(
		_user: WgBattler, _target: WgBattler, _move: WgMove, _power: int
	) -> float:
		return 2.0


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"], level := 50) -> WgPokemon:
	return _world.make(species, moves, level, more)


## A wild battle started, no critical hit, the damage's random factor at
## 100.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	return battle


## The messages' keys and the banners ("ability plainmon").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.battler.pokemon.species)
	return found


## What `hook` adds to the battle's events.
func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


func _move(battle: WgBattle, id: StringName) -> WgMove:
	return battle.moves.find(id)


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


## `user`'s `id` on `target`, `power` (the move's if -1), then the same
## with `holder`'s ability gone.
func _with_and_without(
	battle: WgBattle,
	holder: WgBattler,
	user: WgBattler,
	target: WgBattler,
	id: StringName,
	power := -1
) -> Array[int]:
	var move := _move(battle, id)
	var kept := holder.ability
	var with := BattleFormulas.damage(battle, user, target, move, false, power)
	holder.ability = &""
	var without := BattleFormulas.damage(battle, user, target, move, false, power)
	holder.ability = kept
	return [with, without]


## `id` used by `user` on `target`, its procedure's whole chain.
func _use(battle: WgBattle, user: WgBattler, target: WgBattler, id: StringName) -> bool:
	var move := _move(battle, id)
	var on: Array[WgBattler] = [target]
	return battle.procedures.procedure_for(move).proceed(battle, user, move, on)


# --- The last modifier -------------------------------------------------------------------


func test_strong_jaw_strengthens_its_biting_moves_last() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"strong_jaw"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var jaw := _ability(battle, own)
	var fang := _move(battle, &"hyper_fang")
	assert_float(jaw.mod3_multiplier(own, foe, fang, 1.0)).is_equal(1.5)
	assert_float(jaw.mod3_multiplier(own, foe, _move(battle, &"crunch"), 1.0)).is_equal(1.0)
	assert_float(jaw.mod3_multiplier(foe, own, fang, 1.0)).is_equal(1.0)
	# Not very effective, as Tinted Lens wants: still 1.5.
	assert_float(jaw.mod3_multiplier(own, foe, fang, 0.5)).is_equal(1.5)
	# Last: after the types' factors, each rounded down.
	var both := _with_and_without(battle, own, own, foe, &"hyper_fang")
	assert_int(both[0]).is_equal(floori(both[1] * 1.5))
	assert_int(both[0]).is_greater(both[1])


func test_tinted_lens_doubles_what_is_not_very_effective() -> void:
	var battle := _battle(
		[_mon(&"flamon", {"ability": &"tinted_lens"})], [_mon(&"aquamon"), _mon(&"aquamon")]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var lens := _ability(battle, own)
	var ember := _move(battle, &"ember")
	for effectiveness: float in [0.5, 0.25]:
		assert_float(lens.mod3_multiplier(own, foe, ember, effectiveness)).is_equal(2.0)
	for effectiveness: float in [0.0, 1.0, 2.0]:
		assert_float(lens.mod3_multiplier(own, foe, ember, effectiveness)).is_equal(1.0)
	assert_float(lens.mod3_multiplier(foe, own, ember, 0.5)).is_equal(1.0)
	# Ember on a Water type: halved, then doubled back.
	var both := _with_and_without(battle, own, own, foe, &"ember")
	assert_int(both[0]).is_equal(both[1] * 2)
	both = _with_and_without(battle, own, own, foe, &"tackle")
	assert_int(both[0]).is_equal(both[1])
	# The Water type's move on the holder: not its.
	both = _with_and_without(battle, own, foe, own, &"ember")
	assert_int(both[0]).is_equal(both[1])


# --- Attack and power -----------------------------------------------------------------------


func test_water_bubble_doubles_its_water_and_halves_fire_on_it() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"water_bubble"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var bubble := _ability(battle, own)
	var water_gun := _move(battle, &"water_gun")
	var ember := _move(battle, &"ember")
	assert_float(bubble.attack_multiplier(own, foe, water_gun, &"special_attack")).is_equal(2.0)
	assert_float(bubble.attack_multiplier(own, foe, ember, &"special_attack")).is_equal(1.0)
	assert_float(bubble.attack_multiplier(own, foe, _move(battle, &"tackle"), &"attack")).is_equal(
		1.0
	)
	assert_float(bubble.attack_multiplier(foe, own, water_gun, &"special_attack")).is_equal(1.0)
	assert_float(bubble.base_power_multiplier(foe, own, ember, 40)).is_equal(0.5)
	assert_float(bubble.base_power_multiplier(foe, own, water_gun, 40)).is_equal(1.0)
	assert_float(bubble.base_power_multiplier(own, foe, ember, 40)).is_equal(1.0)
	foe.ability = &"mold_breaker"
	assert_float(bubble.base_power_multiplier(foe, own, ember, 40)).is_equal(1.0)
	foe.ability = &""
	# In the damage: the attack doubled, the Fire on it halved.
	var both := _with_and_without(battle, own, own, foe, &"water_gun")
	assert_int(both[0]).is_greater_equal(both[1] * 2 - 2)
	assert_int(both[0]).is_greater(both[1])
	both = _with_and_without(battle, own, foe, own, &"ember")
	assert_int(both[0]).is_less(both[1])


func test_water_bubble_keeps_burns_off() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"water_bubble"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	(
		assert_array(
			_told_by(battle, func() -> void: Statuses.give_status(battle, foe, &"burn", own))
		)
		. is_equal(["ability plainmon", "wg.battle.cannot.burn.wild"])
	)
	assert_str(foe.status).is_empty()
	assert_bool(Statuses.give_status(battle, foe, &"paralysis", own)).is_true()
	# Burned through a mold breaker: cured after the action.
	battle.cure(foe)
	own.ability = &"mold_breaker"
	assert_bool(Statuses.give_status(battle, foe, &"burn", own)).is_true()
	var bubble := _ability(battle, foe)
	assert_array(_told_by(battle, bubble.on_post_action_event.bind(battle))).is_equal(
		["ability plainmon", "wg.battle.cured.burn.wild"]
	)
	assert_str(foe.status).is_empty()


func test_technician_strengthens_its_moves_of_60_power_or_less() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"technician"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var technician := _ability(battle, own)
	var tackle := _move(battle, &"tackle")
	for power: int in [40, 60]:
		assert_float(technician.base_power_multiplier(own, foe, tackle, power)).is_equal(1.5)
	assert_float(technician.base_power_multiplier(own, foe, tackle, 61)).is_equal(1.0)
	assert_float(technician.base_power_multiplier(foe, own, tackle, 40)).is_equal(1.0)
	# The move's own power on that target, not its data's.
	var both := _with_and_without(battle, own, own, foe, &"mega_punch", 60)
	assert_int(both[0]).is_greater(both[1])
	both = _with_and_without(battle, own, own, foe, &"tackle", 80)
	assert_int(both[0]).is_equal(both[1])
	# Its own power, before another effect doubles it.
	battle.field_effects.append(Doubling.new())
	both = _with_and_without(battle, own, own, foe, &"tackle")
	assert_int(both[0]).is_greater(both[1])


# --- Added effects -----------------------------------------------------------------------


func test_a_move_has_an_added_effect_sheer_force_takes_off() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var found := {}
	for id: StringName in [
		&"ember",
		&"bite",
		&"tri_attack",
		&"psybeam",
		&"mud_slap",
		&"power_up_punch",
		&"fire_fang",
		&"tackle",
		&"close_combat",
		&"charm_hit",
		&"flare_strike",
		&"growl",
	]:
		var move := _move(battle, id)
		found[id] = battle.procedures.procedure_for(move).has_added_effect(own, move)
	(
		assert_dict(found)
		. is_equal(
			{
				&"ember": true,
				&"bite": true,
				&"tri_attack": true,
				&"psybeam": true,
				&"mud_slap": true,
				&"power_up_punch": true,
				&"fire_fang": true,
				&"tackle": false,
				&"close_combat": false,
				&"charm_hit": false,
				&"flare_strike": false,
				&"growl": false,
			}
		)
	)


func test_sheer_force_strengthens_its_moves_and_takes_their_effect_off() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"sheer_force"})], [_mon(), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var sheer := _ability(battle, own)
	var ember := _move(battle, &"ember")
	assert_float(sheer.base_power_multiplier(own, foe, ember, 40)).is_equal(1.3)
	assert_float(sheer.base_power_multiplier(own, foe, _move(battle, &"tackle"), 40)).is_equal(1.0)
	assert_float(sheer.base_power_multiplier(foe, own, ember, 40)).is_equal(1.0)
	var both := _with_and_without(battle, own, own, foe, &"ember")
	assert_int(both[0]).is_greater(both[1])
	# Its stages and statuses taken off; its damage still dealt.
	assert_bool(_use(battle, own, foe, &"mud_slap")).is_true()
	assert_bool(_use(battle, own, foe, &"fire_fang")).is_true()
	assert_bool(_use(battle, own, foe, &"power_up_punch")).is_true()
	assert_int(foe.stages[&"accuracy"]).is_equal(0)
	assert_str(foe.status).is_empty()
	assert_int(own.stages[&"attack"]).is_equal(0)
	assert_int(foe.hp).is_less(foe.max_hp)
	# A move it doesn't boost keeps its effect: Close Combat's drop.
	assert_bool(_use(battle, own, foe, &"close_combat")).is_true()
	assert_int(own.stages[&"defense"]).is_equal(-1)
	# Without it, they come.
	own.ability = &""
	foe.hp = foe.max_hp
	_use(battle, own, foe, &"mud_slap")
	_use(battle, own, foe, &"power_up_punch")
	assert_int(foe.stages[&"accuracy"]).is_equal(-1)
	assert_int(own.stages[&"attack"]).is_equal(1)
	# The holder as a target: the other's effects come.
	own.ability = &"sheer_force"
	_use(battle, foe, own, &"mud_slap")
	assert_int(own.stages[&"accuracy"]).is_equal(-1)


# --- Fire taken in --------------------------------------------------------------------------


func test_flash_fire_takes_a_fire_move_in_and_strengthens_its_own() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"flash_fire"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var fire := _ability(battle, foe) as FlashFire
	var ember := _move(battle, &"ember")
	assert_float(fire.mod1_multiplier(foe, own, ember, false)).is_equal(1.0)
	assert_array(_told_by(battle, _use.bind(battle, own, foe, &"ember"))).is_equal(
		["ability plainmon", "wg.battle.flash_fire.wild"]
	)
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_array(_told_by(battle, _use.bind(battle, own, foe, &"ember"))).is_equal(
		["ability plainmon", "wg.battle.failed_to_affect.wild"]
	)
	assert_int(foe.hp).is_equal(foe.max_hp)
	# From then, its own Fire moves × 1.5.
	assert_float(fire.mod1_multiplier(foe, own, ember, false)).is_equal(1.5)
	assert_float(fire.mod1_multiplier(foe, own, _move(battle, &"tackle"), false)).is_equal(1.0)
	assert_float(fire.mod1_multiplier(own, foe, ember, false)).is_equal(1.0)
	# Aimed at another: not its.
	assert_bool(fire.on_move_prevention_target(battle, own, own, ember)).is_false()
	# Another move, its own Fire, a mold breaker's: they hit.
	_use(battle, own, foe, &"tackle")
	assert_int(foe.hp).is_less(foe.max_hp)
	foe.hp = foe.max_hp
	_use(battle, foe, foe, &"ember")
	assert_int(foe.hp).is_less(foe.max_hp)
	foe.hp = foe.max_hp
	own.ability = &"mold_breaker"
	assert_array(_told_by(battle, _use.bind(battle, own, foe, &"ember"))).not_contains(
		["wg.battle.failed_to_affect.wild"]
	)
	assert_int(foe.hp).is_less(foe.max_hp)


func test_flash_fire_thaws_its_holder_and_ends_as_it_leaves() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"flash_fire"}), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var fire := _ability(battle, foe) as FlashFire
	foe.status = &"freeze"
	assert_array(_told_by(battle, _use.bind(battle, own, foe, &"ember"))).is_equal(
		["ability plainmon", "wg.battle.thawed.wild", "wg.battle.flash_fire.wild"]
	)
	assert_str(foe.status).is_empty()
	# The battle's start (the same one in and out): kept.
	fire.on_switch_event(battle, foe, foe)
	assert_bool(fire.boosted).is_true()
	fire.on_switch_event(battle, own, own)
	assert_bool(fire.boosted).is_true()
	# Leaving: gone, then taken in anew.
	fire.on_switch_event(battle, foe, battle.sides[1][1])
	assert_bool(fire.boosted).is_false()
	assert_array(_told_by(battle, _use.bind(battle, own, foe, &"ember"))).is_equal(
		["ability plainmon", "wg.battle.flash_fire.wild"]
	)
