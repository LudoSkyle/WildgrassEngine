extends GdUnitTestSuite

# Attract (design 39, batch 2): who falls in love, the love stopping a move
# aimed at the loved one half the time, its end, and the Destiny Knot.

const World := preload("res://tests/support/battle_world.gd")
const Attract := preload("res://addons/wildgrass/battle/effects/attract.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

const MALE := WgPokemon.Gender.MALE
const FEMALE := WgPokemon.Gender.FEMALE

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Pokémon of `gender` knowing `moves`.
func _mon(gender: WgPokemon.Gender, moves: Array = [&"splash"], more := {}) -> WgPokemon:
	var made := _world.make(&"plainmon", moves, 50, more)
	made.gender = gender
	return made


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## A wild battle started, no critical hit.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## A turn, the player's choice made: what is said and shown.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return World.said(events)


## The next `randf()` of `random` times 100, leaving it as it is.
static func _next(random: RandomNumberGenerator) -> float:
	var probe := RandomNumberGenerator.new()
	probe.seed = random.seed
	probe.state = random.state
	return probe.randf() * 100.0


# --- Falling in love -----------------------------------------------------------------


func test_attract_makes_a_foe_of_the_other_gender_fall_in_love_with_its_user() -> void:
	var battle := _battle([_mon(MALE, [&"attract"])], [_mon(FEMALE)])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.attract.fell.wild"])
	var love := _foe(battle).effect(&"attract")
	assert_object(love).is_not_null()
	assert_object(love.get(&"loved")).is_same(_own(battle))


func test_the_same_gender_a_genderless_one_or_one_in_love_already_isn_t_affected() -> void:
	for genders: Array in [[MALE, MALE], [FEMALE, FEMALE], [WgPokemon.Gender.NONE, FEMALE]]:
		var battle := _battle([_mon(genders[0], [&"attract"])], [_mon(genders[1])])
		var said := _turn(battle)
		assert_array(said).override_failure_message(str(genders)).contains(
			["wg.battle.no_effect.wild"]
		)
		assert_object(_foe(battle).effect(&"attract")).is_null()
	var twice := _battle([_mon(MALE, [&"attract"])], [_mon(FEMALE)])
	_turn(twice)
	var said := _turn(twice)
	assert_array(said).contains(["wg.battle.no_effect.wild"])
	assert_array(said).not_contains(["wg.battle.attract.fell.wild"])


func test_attract_goes_past_a_doll() -> void:
	var battle := _battle([_mon(MALE, [&"attract"])], [_mon(FEMALE)])
	var foe := _foe(battle)
	foe.add_effect(Substitute.new(battle, foe))
	assert_array(_turn(battle)).contains(["wg.battle.attract.fell.wild"])


func test_a_destiny_knot_makes_its_user_fall_in_love_too_unless_it_is_already() -> void:
	var battle := _battle(
		[_mon(MALE, [&"attract"])], [_mon(FEMALE, [&"splash"], {"held_item": &"destiny_knot"})]
	)
	var own := _own(battle)
	var foe := _foe(battle)
	var said := _turn(battle)
	var fell := said.find("wg.battle.attract.fell.wild")
	var knotted := [
		"wg.battle.attract.fell.wild",
		"item plainmon",
		"animation plainmon",
		"wg.battle.attract.fell"
	]
	assert_array(said.slice(fell, fell + 4)).is_equal(knotted)
	assert_object(own.effect(&"attract").get(&"loved")).is_same(foe)
	# Already in love: the knot does nothing more.
	var other := _battle(
		[_mon(MALE, [&"attract"])], [_mon(FEMALE, [&"splash"], {"held_item": &"destiny_knot"})]
	)
	var lover := _own(other)
	lover.add_effect(Attract.new(_foe(other)))
	var attract := _world.moves.find(&"attract")
	var targets: Array[WgBattler] = [_foe(other)]
	other.events.clear()
	other.procedures.procedure_for(attract).deal_effect(other, lover, attract, targets)
	assert_array(World.said(other.events)).is_equal(
		["animation plainmon", "wg.battle.attract.fell.wild"]
	)


# --- The love ------------------------------------------------------------------------


func test_in_love_half_the_time_it_can_t_use_a_move_aimed_at_the_one_it_loves() -> void:
	var battle := _battle([_mon(MALE, [&"attract"])], [_mon(FEMALE)])
	_turn(battle)
	var own := _own(battle)
	var foe := _foe(battle)
	var love := foe.effect(&"attract")
	var tackle := _world.moves.find(&"tackle")
	var seen := {}
	for draw in 200:
		if seen.size() == 2:
			break
		var stopped := _next(battle.random) < 50.0
		seen[stopped] = true
		battle.events.clear()
		var got := love.on_move_prevention_user(battle, foe, [own], tackle)
		var said := World.keys(battle.events)
		if stopped:
			assert_str(got).is_equal(WgBattleEffect.PREVENT)
			assert_array(said).is_equal(
				["wg.battle.attract.in_love.wild", "wg.battle.attract.immobilized.wild"]
			)
		else:
			assert_str(got).is_empty()
			assert_array(said).is_equal(["wg.battle.attract.in_love.wild"])
	assert_int(seen.size()).is_equal(2)
	assert_dict(battle.events[0].values).is_equal({"pokemon": foe.name(), "loved": own.name()})


func test_a_move_not_aimed_at_the_loved_one_is_not_stopped_nor_drawn_as_the_reference() -> void:
	var battle := _battle([_mon(MALE, [&"attract"])], [_mon(FEMALE)])
	_turn(battle)
	var foe := _foe(battle)
	var state := battle.random.state
	battle.events.clear()
	var got := foe.effect(&"attract").on_move_prevention_user(
		battle, foe, [foe], _world.moves.find(&"splash")
	)
	assert_str(got).is_empty()
	assert_array(battle.events).is_empty()
	assert_int(battle.random.state).is_equal(state)


func test_in_love_its_turn_says_so_before_its_move() -> void:
	var battle := _battle([_mon(MALE, [&"attract"])], [_mon(FEMALE, [&"tackle"])])
	_turn(battle)
	assert_array(_turn(battle)).contains(["wg.battle.attract.in_love.wild"])


func test_the_love_ends_unsaid_as_the_loved_one_leaves_or_faints_as_the_main_games() -> void:
	var battle := _battle([_mon(MALE, [&"attract"]), _mon(MALE)], [_mon(FEMALE)])
	_turn(battle)
	var foe := _foe(battle)
	var said := _turn(battle, WgBattleChoice.switch_to(1))
	assert_object(foe.effect(&"attract")).is_null()
	assert_array(said).not_contains(["wg.battle.attract.over.wild"])
	var fainted := _battle([_mon(MALE, [&"attract"])], [_mon(FEMALE)])
	_turn(fainted)
	_own(fainted).hp = 0
	assert_object(_foe(fainted).effect(&"attract")).is_null()


func test_a_cure_taking_it_says_it_got_over_it() -> void:
	var battle := _battle([_mon(MALE, [&"attract"])], [_mon(FEMALE)])
	_turn(battle)
	var foe := _foe(battle)
	foe.effect(&"attract").kill()
	battle.events.clear()
	BattleField.count_down(battle)
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.attract.over.wild"])
