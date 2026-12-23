extends GdUnitTestSuite

# Sky Drop (design 39): its user carries its target up, both out of reach,
# the target's moves failing; the next turn it frees and hits it.

const World := preload("res://tests/support/battle_world.gd")
const SkyDropMove := preload("res://addons/wildgrass/battle/procedures/sky_drop.gd")
const SkyDropped := preload("res://addons/wildgrass/battle/effects/sky_dropped.gd")
const SmackDownMove := preload("res://addons/wildgrass/battle/procedures/smack_down.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const OutOfReach := preload("res://addons/wildgrass/battle/effects/out_of_reach.gd")

var _world: World
## The last turn's events.
var _events: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


## A battle of `kind`, started, nothing said yet: the player's `own` (made,
## or a plainmon knowing Sky Drop and Splash), faster, against `foe` (made,
## or a leafmon knowing Tackle).
func _battle(own: Array = [], foe: Array = [], kind := &"wild") -> WgBattle:
	if own.is_empty():
		own = [_world.make(&"plainmon", [&"sky_drop", &"splash"])]
	if foe.is_empty():
		foe = [_world.make(&"leafmon", [&"tackle"])]
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.active(0).stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's first move used unless forced: what is said and shown.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	_events = events
	return World.said(events)


func test_it_carries_its_target_up_then_frees_and_hits_it_the_next_turn() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	var said := _turn(battle)
	var carried := _events.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.sky_drop.at_wild"
	)
	assert_int(carried.size()).is_equal(1)
	assert_dict(carried[0].values).is_equal({"pokemon": own.name(), "target": foe.name()})
	assert_object(own.effect(&"out_of_reach")).is_not_null()
	assert_object(foe.effect(&"out_of_reach")).is_instanceof(SkyDropped)
	# Reached by the moves reaching a Pokémon flying.
	for battler: WgBattler in [own, foe]:
		var away := battler.effect(&"out_of_reach") as OutOfReach
		assert_bool(away.reaching.has(&"gust")).is_true()
	assert_bool(SkyDropMove.carries(own, foe)).is_true()
	# The foe's Tackle fails, said after its "used".
	var used := said.find("wg.battle.used.wild")
	assert_int(used).is_greater(-1)
	assert_str(said[used + 1]).is_equal("wg.battle.failed")
	assert_int(said.count("wg.battle.used.wild")).is_equal(1)
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_int(own.hp).is_equal(own.max_hp)
	said = _turn(battle)
	var freed := said.find("wg.battle.freed_from_sky_drop.wild")
	assert_int(freed).is_greater(-1)
	assert_int(said.find("hp leafmon")).is_greater(freed)
	assert_int(foe.hp).is_less(foe.max_hp)
	# Free, the foe's Tackle lands.
	assert_array(said).contains(["hp plainmon"])
	for battler: WgBattler in [own, foe]:
		assert_object(battler.effect(&"out_of_reach")).is_null()
	assert_object(own.effect(&"forced_move")).is_null()
	assert_object(own.effect(&"sky_drop")).is_null()


func test_its_second_turn_hits_only_the_one_it_carries() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	assert_bool(SkyDropMove.carries(own, own)).is_false()
	# As if another stood in its target's place.
	own.effect(&"sky_drop").set(&"_target", null)
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.freed_from_sky_drop.wild"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_object(own.effect(&"forced_move")).is_null()


func test_a_trainer_s_carries_the_player_s_which_can_t_escape() -> void:
	var own := [_world.make(&"plainmon", [&"splash"]), _world.make(&"aquamon")]
	var foe := [_world.make(&"leafmon", [&"sky_drop"])]
	var battle := _battle(own, foe, &"trainer")
	battle.active(0).stages[&"speed"] = -1
	assert_array(_turn(battle)).contains(["wg.battle.sky_drop.foe"])
	var carried := battle.active(0)
	var hold := carried.effect(&"out_of_reach")
	battle.events.clear()
	assert_bool(hold.escape_refusal(battle, carried, false)).is_true()
	assert_array(World.said(battle.events)).is_equal(["wg.battle.cant_escape"])
	assert_bool(hold.escape_refusal(battle, battle.active(1), false)).is_false()


func test_it_fails_on_its_own_side_out_of_reach_a_doll_or_200_kg() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	assert_bool(SkyDropMove.can_lift(battle, own, foe)).is_true()
	assert_bool(SkyDropMove.can_lift(battle, own, own)).is_false()
	foe.add_effect(OutOfReach.new([], []))
	assert_bool(SkyDropMove.can_lift(battle, own, foe)).is_false()
	var species: WgSpecies = _world.species.find(&"leafmon")
	battle = _battle()
	species.forms[0].weight = 199.9
	assert_bool(SkyDropMove.can_lift(battle, battle.active(0), battle.active(1))).is_true()
	species.forms[0].weight = 200.0
	assert_bool(SkyDropMove.can_lift(battle, battle.active(0), battle.active(1))).is_false()
	species.forms[0].weight = 10.0
	battle = _battle()
	foe = battle.active(1)
	foe.add_effect(Substitute.new(battle, foe))
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.sky_drop.at_wild"])
	assert_object(battle.active(0).effect(&"forced_move")).is_null()


func test_a_flying_type_or_levitate_is_carried_but_not_affected() -> void:
	var foes := [
		_world.make(&"birdmon", [&"tackle"]),
		_world.make(&"leafmon", [&"tackle"], 50, {"ability": &"levitate"})
	]
	for made: WgPokemon in foes:
		var battle := _battle([], [made])
		var foe := battle.active(1)
		assert_array(_turn(battle)).contains(["wg.battle.sky_drop.at_wild"])
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.no_effect.wild"])
		assert_array(said).not_contains(["wg.battle.freed_from_sky_drop.wild"])
		assert_array(said).contains(["hp plainmon"])
		assert_int(foe.hp).is_equal(foe.max_hp)
		assert_object(foe.effect(&"out_of_reach")).is_null()
		assert_object(battle.active(0).effect(&"sky_drop")).is_null()


func test_its_carrier_fainting_drops_its_target() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	battle.events.clear()
	battle.hurt(own, own.hp)
	var said := World.said(battle.events)
	assert_array(said).contains(["wg.battle.crashed.wild"])
	assert_int(said.find("wg.battle.crashed.wild")).is_less(said.find("wg.battle.fainted"))
	assert_object(foe.effect(&"out_of_reach")).is_null()


func test_its_target_fainting_ends_its_charge() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	battle.events.clear()
	battle.hurt(foe, foe.hp)
	var said := World.said(battle.events)
	assert_array(said).contains(["wg.battle.crashed"])
	assert_array(said).not_contains(["wg.battle.crashed.wild"])
	for effect_name: StringName in [&"forced_move", &"out_of_reach", &"sky_drop"]:
		assert_object(own.effect(effect_name)).is_null()


func test_only_its_carrier_s_or_its_target_s_faint_drops_it() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	battle.events.clear()
	foe.effect(&"out_of_reach").on_battler_fainted(battle, foe)
	own.effect(&"sky_drop").on_battler_fainted(battle, own)
	assert_array(battle.events).is_empty()
	assert_bool(SkyDropMove.carries(own, foe)).is_true()


func test_freed_its_target_says_nothing_as_its_carrier_faints_then() -> void:
	var battle := _battle()
	var own := battle.active(0)
	_turn(battle)
	own.hp = 1
	var said := _turn(battle)
	assert_bool(own.is_alive()).is_false()
	assert_array(said).not_contains(["wg.battle.crashed.wild"])


func test_asleep_or_frozen_by_the_turn_s_end_its_carrier_drops_its_target() -> void:
	for status: StringName in [&"sleep", &"freeze"]:
		var battle := _battle()
		var own := battle.active(0)
		var foe := battle.active(1)
		_turn(battle)
		battle.events.clear()
		own.status = status
		own.effect(&"sky_drop").on_end_turn_event(battle)
		assert_array(World.said(battle.events)).is_equal(
			["reach plainmon", "reach leafmon", "wg.battle.crashed", "wg.battle.crashed.wild"]
		)
		assert_object(own.effect(&"forced_move")).is_null()
		assert_object(foe.effect(&"out_of_reach")).is_null()
	var awake := _battle()
	_turn(awake)
	awake.events.clear()
	awake.active(0).effect(&"sky_drop").on_end_turn_event(awake)
	assert_array(awake.events).is_empty()
	assert_bool(SkyDropMove.carries(awake.active(0), awake.active(1))).is_true()


func test_smack_down_leaves_its_carrier_and_its_target_up() -> void:
	var own := [_world.make(&"birdmon", [&"sky_drop"])]
	var battle := _battle(own, [_world.make(&"crowmon", [&"tackle"])])
	var carrier := battle.active(0)
	var carried := battle.active(1)
	_turn(battle)
	var smack := _world.moves.find(&"smack_down")
	var both: Array[WgBattler] = [carrier, carried]
	SmackDownMove.new().deal_effect(battle, carried, smack, both)
	for battler in both:
		assert_object(battler.effect(&"smack_down")).is_null()


func test_emergency_exit_is_not_set_off_by_it() -> void:
	var foe := [_world.make(&"leafmon", [&"tackle"], 50, {"ability": &"emergency_exit"})]
	var battle := _battle([], foe)
	var holder := battle.active(1)
	_turn(battle)
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2 + 1
	var said := _turn(battle)
	assert_int(holder.hp).is_less_equal(holder.max_hp / 2)
	assert_array(said).not_contains(["wg.battle.fled.wild"])
	assert_bool(holder.on_field()).is_true()
