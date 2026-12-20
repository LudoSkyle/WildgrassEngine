extends GdUnitTestSuite

# Heals that land later and heals with their own share (design 41, batch
# 27): Wish, Healing Wish, Lunar Dance, Roost, Shore Up, Floral Healing,
# Purify.

const World := preload("res://tests/support/battle_world.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const LaterHeals := preload("res://addons/wildgrass/battle/procedures/later_heals.gd")
const SharedHeals := preload("res://addons/wildgrass/battle/procedures/shared_heals.gd")
const Purify := preload("res://addons/wildgrass/battle/procedures/purify.gd")
const HealingWish := preload("res://addons/wildgrass/battle/effects/healing_wish.gd")
const Roost := preload("res://addons/wildgrass/battle/effects/roost.gd")
const Wish := preload("res://addons/wildgrass/battle/effects/wish.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	for move: Array in [
		[&"wish", &"normal", &"user"],
		[&"healing_wish", &"psychic", &"user"],
		[&"lunar_dance", &"psychic", &"user"],
		[&"roost", &"flying", &"user"],
		[&"shore_up", &"ground", &"user"],
		[&"floral_healing", &"fairy", &"adjacent_pokemon"],
		[&"purify", &"poison", &"adjacent_pokemon"],
	]:
		_world._move(
			move[0],
			move[1],
			status,
			0,
			{"accuracy": 0, "target": move[2], "effect": move[0], "flags": [&"heal"]}
		)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, species := &"plainmon") -> WgPokemon:
	return _world.make(species, known, 50)


## A battle started (wild unless `kind`), the player's first faster.
func _battle(own: Array, foe: Array, kind := &"wild", double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.setup.double = double
	battle.start()
	battle.events.clear()
	for battler: WgBattler in battle.fighting():
		battler.set_basis(&"speed", 500 if battler.side == 0 else 100)
	return battle


## A turn, the player using its move in `slot`: the keys said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return World.keys(events)


## The values said with `key` in `battle`'s events since `from`; {} if none.
static func _values(events: Array[WgBattleEvent], key: String) -> Dictionary:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event.values
	return {}


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	var cases := {
		&"wish": LaterHeals,
		&"healing_wish": LaterHeals,
		&"lunar_dance": LaterHeals,
		&"roost": SharedHeals,
		&"shore_up": SharedHeals,
		&"floral_healing": SharedHeals,
		&"purify": Purify,
	}
	for id: StringName in cases:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(cases[id])
		assert_object(MoreProcedures.PROCEDURES[id]).is_same(cases[id])


# --- Wish -----------------------------------------------------------------------


func test_wish_heals_its_place_at_the_end_of_the_next_turn_half_its_user_s_max_hp() -> void:
	var battle := _battle([_mon([&"wish", &"splash"])], [_mon([&"splash"])])
	var own := battle.active(0)
	own.hp = 1
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.wish"])
	assert_int(own.hp).is_equal(1)
	var events := battle.choose(WgBattleChoice.use(1))
	events.append_array(battle.play_turn())
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + own.max_hp / 2)
	assert_that(_values(events, "wg.battle.wish")).is_equal({"pokemon": own.name()})
	assert_array(World.keys(events)).not_contains(["wg.battle.hp_restored"])
	assert_array(battle.place_effects_at(0, 0)).is_empty()


func test_wish_fails_while_one_waits_there_and_says_the_hp_is_full_at_full_hp() -> void:
	var battle := _battle([_mon([&"wish"])], [_mon([&"splash"])])
	_turn(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.wish"])
	assert_int(said.find("wg.battle.hp_full")).is_greater(said.find("wg.battle.failed"))
	assert_int(battle.place_effects_at(0, 0).size()).is_equal(0)


func test_the_one_standing_in_the_place_gets_the_wish_its_wisher_named() -> void:
	var battle := _battle([_mon([&"wish"]), _mon([&"splash"], &"leafmon")], [_mon([&"splash"])])
	var wisher := battle.active(0)
	wisher.max_hp = 300
	var wish := Wish.new(wisher)
	assert_int(wish.amount).is_equal(150)
	battle.place_effects_at(0, 0).append(wish)
	var next: WgBattler = battle.sides[0][1]
	next.hp = 1
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	assert_object(battle.active(0)).is_same(next)
	assert_int(next.hp).is_equal(mini(151, next.max_hp))
	assert_that(_values(events, "wg.battle.wish")).is_equal({"pokemon": wisher.name()})


func test_a_fallen_place_takes_no_wish_and_a_foe_s_wish_says_so() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"wish"])])
	var foe := battle.active(1)
	foe.hp = 1
	_turn(battle)
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	assert_that(_values(events, "wg.battle.wish.wild")).is_equal({"pokemon": foe.name()})
	var gone := Wish.new(foe)
	foe.hp = 0
	battle.events.clear()
	gone.on_delete(battle)
	assert_array(battle.events).is_empty()


# --- Healing Wish, Lunar Dance -------------------------------------------------


func test_healing_wish_faints_its_user_and_heals_the_next_to_come() -> void:
	var battle := _battle(
		[_mon([&"healing_wish"]), _mon([&"splash"], &"leafmon")], [_mon([&"splash"])]
	)
	var user := battle.active(0)
	var next: WgBattler = battle.sides[0][1]
	next.hp = 1
	next.status = &"poison"
	next.moves[0].pp = 0
	var said := _turn(battle)
	assert_bool(user.is_alive()).is_false()
	assert_array(said).contains(["wg.battle.fainted"])
	assert_array(said).not_contains(["wg.battle.healing_wish"])
	var events := battle.replace(1)
	assert_int(next.hp).is_equal(next.max_hp)
	assert_str(String(next.status)).is_empty()
	# Its PP stay: Lunar Dance's only.
	assert_int(next.moves[0].pp).is_equal(0)
	var keys := World.keys(events)
	assert_that(_values(events, "wg.battle.healing_wish")).is_equal({"pokemon": next.name()})
	assert_int(keys.find("wg.battle.hp_restored")).is_greater(keys.find("wg.battle.healing_wish"))
	assert_int(keys.find("wg.battle.cured.poison")).is_greater(keys.find("wg.battle.hp_restored"))
	assert_array(battle.place_effects_at(0, 0)).is_empty()


func test_lunar_dance_gives_its_pp_back_too_and_heals_a_full_one_all_the_same() -> void:
	var battle := _battle(
		[_mon([&"lunar_dance"]), _mon([&"splash", &"tackle"], &"leafmon")], [_mon([&"splash"])]
	)
	var next: WgBattler = battle.sides[0][1]
	for slot in next.moves:
		slot.pp = 0
	_turn(battle)
	var events := battle.replace(1)
	assert_that(_values(events, "wg.battle.lunar_dance")).is_equal({"pokemon": next.name()})
	for slot in next.moves:
		assert_int(slot.pp).is_equal(slot.max_pp)
	# At full HP, the gift is spent all the same, as the reference's.
	assert_array(World.keys(events)).contains(["wg.battle.hp_full"])
	assert_array(battle.place_effects_at(0, 0)).is_empty()


func test_healing_wish_fails_with_no_one_to_come() -> void:
	var battle := _battle([_mon([&"healing_wish"])], [_mon([&"splash"])])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_bool(battle.active(0).is_alive()).is_true()
	assert_array(battle.place_effects_at(0, 0)).is_empty()


func test_a_trainer_s_next_one_is_healed_as_it_comes() -> void:
	var foes := [_mon([&"healing_wish"]), _mon([&"splash"], &"leafmon")]
	var battle := _battle([_mon([&"splash"])], foes, &"trainer")
	var next: WgBattler = battle.sides[1][1]
	next.hp = 1
	var said := _turn(battle)
	assert_object(battle.active(1)).is_same(next)
	assert_int(next.hp).is_equal(next.max_hp)
	assert_array(said).contains(["wg.battle.healing_wish.foe"])


func test_the_gift_waits_for_one_coming_in_its_place_only() -> void:
	var battle := _battle(
		[_mon([&"splash"]), _mon([&"splash"], &"leafmon")], [_mon([&"splash"])], &"wild", true
	)
	var own := battle.active(0, 0)
	var ally := battle.active(0, 1)
	var gift := HealingWish.new(&"healing_wish", own)
	battle.place_effects_at(0, 0).append(gift)
	ally.hp = 1
	# The battle's start, a Mega Evolution: the same one, nothing.
	gift.on_switch_event(battle, own, own)
	gift.on_switch_event(battle, ally, ally)
	gift.on_switch_event(battle, own, ally)
	assert_int(ally.hp).is_equal(1)
	assert_array(battle.place_effects_at(0, 0)).contains([gift])
	var foe := battle.active(1)
	foe.position = 0
	gift.on_switch_event(battle, own, foe)
	assert_array(battle.place_effects_at(0, 0)).contains([gift])


# --- Roost -------------------------------------------------------------------------


func test_roost_heals_half_and_takes_flying_away_till_the_end_of_the_turn() -> void:
	var battle := _battle([_mon([&"roost"], &"crowmon")], [_mon([&"earthquake"])])
	var own := battle.active(0)
	own.hp = 1
	SharedHeals.new().deal_effect(battle, own, _world.moves.find(&"roost"), [own])
	@warning_ignore("integer_division")
	var healed := 1 + own.max_hp / 2
	assert_int(own.hp).is_equal(healed)
	assert_array(own.types).is_equal([&"normal"])
	own.effects.clear()
	own.set_types([&"normal", &"flying"])
	own.hp = 1
	var said := _turn(battle)
	# The foe's Earthquake, after the Roost, hit it; Flying back at the end.
	assert_array(said).not_contains(["wg.battle.no_effect"])
	assert_int(own.hp).is_less(healed)
	assert_object(own.effect(&"roost")).is_null()
	assert_array(own.types).is_equal([&"normal", &"flying"])


func test_a_pure_flying_type_is_left_normal_its_added_type_kept() -> void:
	var battle := _battle([_mon([&"roost"], &"birdmon")], [_mon([&"splash"])])
	var own := battle.active(0)
	own.add_type(&"ghost")
	own.hp = 1
	var roost := _world.moves.find(&"roost")
	SharedHeals.new().deal_effect(battle, own, roost, [own])
	assert_array(own.types).is_equal([&"normal", &"ghost"])
	(own.effect(&"roost") as Roost).on_delete(battle)
	assert_array(own.types).is_equal([&"flying", &"ghost"])


func test_roost_at_full_hp_fails_and_keeps_flying() -> void:
	var battle := _battle([_mon([&"roost"], &"birdmon")], [_mon([&"splash"])])
	var own := battle.active(0)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.hp_full"])
	assert_object(own.effect(&"roost")).is_null()
	assert_array(own.types).is_equal([&"flying"])
	# Within the turn too.
	SharedHeals.new().deal_effect(battle, own, _world.moves.find(&"roost"), [own])
	assert_object(own.effect(&"roost")).is_null()
	assert_array(own.types).is_equal([&"flying"])


func test_a_type_change_since_roost_stays_and_one_not_flying_keeps_its_types() -> void:
	var battle := _battle([_mon([&"roost"], &"birdmon")], [_mon([&"splash"])])
	var own := battle.active(0)
	own.hp = 1
	var roost := _world.moves.find(&"roost")
	SharedHeals.new().deal_effect(battle, own, roost, [own])
	own.set_types([&"water"])
	(own.effect(&"roost") as Roost).on_delete(battle)
	assert_array(own.types).is_equal([&"water"])
	own.effects.clear()
	own.hp = 1
	SharedHeals.new().deal_effect(battle, own, roost, [own])
	assert_object(own.effect(&"roost")).is_null()
	assert_array(own.types).is_equal([&"water"])


# --- Shore Up, Floral Healing ----------------------------------------------------


func test_shore_up_heals_two_thirds_in_a_sandstorm_half_otherwise() -> void:
	var battle := _battle([_mon([&"shore_up"], &"crowmon")], [_mon([&"splash"])])
	var own := battle.active(0)
	var shore_up := _world.moves.find(&"shore_up")
	var heal := SharedHeals.new()
	own.hp = 1
	heal.deal_effect(battle, own, shore_up, [own])
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + own.max_hp / 2)
	battle.weather = Weather.new(&"sandstorm", 5)
	own.hp = 1
	heal.deal_effect(battle, own, shore_up, [own])
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + own.max_hp * 2 / 3)
	battle.weather = Weather.new(&"rain", 5)
	own.hp = 1
	heal.deal_effect(battle, own, shore_up, [own])
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + own.max_hp / 2)
	# Its Flying type stays: Roost's only.
	assert_array(own.types).is_equal([&"normal", &"flying"])


func test_floral_healing_heals_two_thirds_on_grassy_terrain_half_otherwise() -> void:
	var battle := _battle([_mon([&"floral_healing"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	var floral := _world.moves.find(&"floral_healing")
	var heal := SharedHeals.new()
	foe.hp = 1
	heal.deal_effect(battle, own, floral, [foe])
	@warning_ignore("integer_division")
	assert_int(foe.hp).is_equal(1 + foe.max_hp / 2)
	battle.terrain = Terrain.new(&"grassy_terrain", 5, battle)
	foe.hp = 1
	heal.deal_effect(battle, own, floral, [foe])
	@warning_ignore("integer_division")
	assert_int(foe.hp).is_equal(1 + foe.max_hp * 2 / 3)
	# Shore Up, not on terrain; Floral Healing, not in a sandstorm.
	own.hp = 1
	heal.deal_effect(battle, own, _world.moves.find(&"shore_up"), [own])
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + own.max_hp / 2)
	battle.terrain = Terrain.new(&"misty_terrain", 5, battle)
	battle.weather = Weather.new(&"sandstorm", 5)
	foe.hp = 1
	heal.deal_effect(battle, own, floral, [foe])
	@warning_ignore("integer_division")
	assert_int(foe.hp).is_equal(1 + foe.max_hp / 2)


# --- Purify ----------------------------------------------------------------------


func test_purify_cures_its_target_then_heals_its_user() -> void:
	var battle := _battle([_mon([&"purify"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.hp = 1
	foe.status = &"burn"
	var said := _turn(battle)
	assert_str(String(foe.status)).is_empty()
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + own.max_hp / 2)
	assert_int(said.find("wg.battle.hp_restored")).is_greater(
		said.find("wg.battle.cured.burn.wild")
	)


func test_purify_at_full_hp_says_so() -> void:
	var battle := _battle([_mon([&"purify"])], [_mon([&"splash"])])
	battle.active(1).status = &"burn"
	var said := _turn(battle)
	assert_int(said.find("wg.battle.hp_full")).is_greater(said.find("wg.battle.cured.burn.wild"))


func test_purify_fails_on_one_with_no_status() -> void:
	var battle := _battle([_mon([&"purify"])], [_mon([&"splash"])])
	var own := battle.active(0)
	own.hp = 1
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_int(own.hp).is_equal(1)
