extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Generation := preload("res://tests/support/generation.gd")
const PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")
const G := WgPokemon.Gender


## A maker whose draws are written by the test, in order; none left: 0.
class ScriptedMaker:
	extends PokemonMaker
	var rolls: Array[int] = []
	var asked: Array[String] = []

	func draw(from: int, to: int) -> int:
		asked.append("%d-%d" % [from, to])
		return rolls.pop_front() if not rolls.is_empty() else 0


var _world: World
var _maker: ScriptedMaker


func before_test() -> void:
	_world = World.new(self)
	_maker = ScriptedMaker.new(
		_world.logger,
		_world.config,
		_world.species,
		_world.natures,
		_world.moves,
		_world.bag,
		_world.trainer,
		_world.zones
	)
	_maker.now = func() -> int: return 1700000000
	_maker.reset()
	_world.trainer.reset()
	_world.trainer.boy_id = 4242
	_species(&"pichu", 50.0)
	for pair: Array in [
		[&"hardy", 0, {}],
		[&"lonely", 1, {&"attack": 110, &"defense": 90}],
		[&"brave", 2, {&"attack": 110, &"speed": 90}]
	]:
		var nature := WgNature.new()
		nature.id = pair[0]
		nature.number = pair[1]
		nature.stats.assign(pair[2])
		_world.natures.register(nature)
	for pair: Array in [
		[&"thunder_shock", 30],
		[&"charm", 20],
		[&"tail_whip", 30],
		[&"sweet_kiss", 10],
		[&"nasty_plot", 20],
		[&"thunderbolt", 15]
	]:
		var move := WgMove.new()
		move.id = pair[0]
		move.pp = pair[1]
		_world.moves.register(move)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _species(id: StringName, female_rate: float, forms := 1) -> WgSpecies:
	var species := WgSpecies.new()
	species.id = id
	species.name = "Pichu"
	for number in forms:
		var form := WgSpeciesForm.new()
		form.form = number
		form.base_stats.assign(
			{
				&"hp": 20,
				&"attack": 40,
				&"defense": 15,
				&"speed": 60,
				&"special_attack": 35,
				&"special_defense": 35
			}
		)
		form.growth_rate = WgExperience.Growth.NORMAL
		form.base_friendship = 70
		form.female_rate = female_rate
		form.abilities.assign([&"static", &"static", &"lightning_rod"])
		form.held_items.assign(
			[{"item": &"oran_berry", "chance": 50.0}, {"item": &"sitrus_berry", "chance": 5.0}]
		)
		(
			form
			. moves
			. assign(
				[
					{"move": &"thunder_shock", "how": &"level", "level": 1},
					{"move": &"charm", "how": &"level", "level": 1},
					{"move": &"tail_whip", "how": &"level", "level": 5},
					{"move": &"sweet_kiss", "how": &"level", "level": 8},
					{"move": &"nasty_plot", "how": &"level", "level": 13},
					{"move": &"thunderbolt", "how": &"tm", "level": 0},
					{"move": &"charm", "how": &"level", "level": 10},
				]
			)
		)
		species.forms.append(form)
	_world.species.register(species)
	return species


## Rolls in the maker's order: code, gender, the six IVs, held item, ability.
func _rolls(
	code: int, gender := 0, ivs: Array[int] = [31, 30, 29, 28, 27, 26], item := 99, ability := 0
) -> Array[int]:
	var rolls: Array[int] = [code, gender]
	rolls.append_array(ivs)
	rolls.append_array([item, ability])
	return rolls


func test_made_in_the_reference_s_order() -> void:
	_maker.rolls = _rolls(0x00020123)
	var pichu := _maker.make(&"pichu", 10)
	assert_array(_maker.asked).is_equal(
		["0-4294967294", "0-99", "0-31", "0-31", "0-31", "0-31", "0-31", "0-31", "0-99", "0-99"]
	)
	assert_array([pichu.species, pichu.form, pichu.level, pichu.experience, pichu.code]).is_equal(
		[&"pichu", 0, 10, 1000, 0x00020123]
	)
	assert_bool(pichu.is_shiny()).is_false()
	assert_int(pichu.gender).is_equal(G.FEMALE)
	assert_that(pichu.ivs).is_equal(
		{
			&"hp": 31,
			&"attack": 30,
			&"defense": 29,
			&"speed": 28,
			&"special_attack": 27,
			&"special_defense": 26
		}
	)
	assert_that(pichu.evs).is_equal(
		{
			&"hp": 0,
			&"attack": 0,
			&"defense": 0,
			&"speed": 0,
			&"special_attack": 0,
			&"special_defense": 0
		}
	)
	assert_int(pichu.nature).is_equal(2)
	assert_int(pichu.friendship).is_equal(70)
	assert_int(pichu.hp).is_equal(pichu.max_hp())
	assert_str(pichu.held_item).is_empty()
	assert_array([pichu.ability, pichu.ability_index]).is_equal([&"static", 0])
	(
		assert_array(
			[
				pichu.ball,
				pichu.caught_at,
				pichu.caught_level,
				pichu.caught_in,
				pichu.trainer_id,
				pichu.trainer_name
			]
		)
		. is_equal([&"poke_ball", 1700000000, 10, &"", 4242, "Alex"])
	)
	assert_bool(pichu.caught_by_player).is_true()
	assert_array(_world.logged).is_empty()


func test_the_stats_follow_the_reference_s_formulas() -> void:
	_maker.rolls = _rolls(0x00010000)
	var pichu := _maker.make(&"pichu", 50, {"evs": {&"hp": 252, &"attack": 7}})
	# HP: (31 + 40 + 63) * 50 / 100 + 10 + 50;
	# attack, lonely: ((80 + 1 + 30) * 50 / 100 + 5) * 110 / 100.
	assert_int(pichu.max_hp()).is_equal(127)
	assert_int(pichu.stat(&"hp")).is_equal(127)
	assert_int(pichu.stat(&"attack")).is_equal(66)
	# Defense, lonely 90: ((30 + 29) * 50 / 100 + 5) * 90 / 100 = 30.
	assert_int(pichu.stat(&"defense")).is_equal(30)
	assert_int(pichu.stat(&"speed")).is_equal(79)


func test_shedinja_has_1_hp() -> void:
	_species(&"shedinja", -1.0)
	_maker.rolls = _rolls(0)
	assert_int(_maker.make(&"shedinja", 50).max_hp()).is_equal(1)


func test_a_code_whose_low_16_bits_are_below_16_is_shiny() -> void:
	_maker.rolls = _rolls(0xABCD000F)
	assert_bool(_maker.make(&"pichu", 5).is_shiny()).is_true()
	_maker.rolls = _rolls(0xABCD0010)
	assert_bool(_maker.make(&"pichu", 5).is_shiny()).is_false()


func test_the_shiny_charm_gives_two_more_tries() -> void:
	_world.bag._counts[&"shiny_charm"] = 1
	_maker.rolls = [0x1000, 0x2000, 0x3000, 0]
	assert_int(_maker.make(&"pichu", 5).code).is_equal(0x3000)
	_maker.rolls = [0x1000, 0x0005, 0x3000, 0]
	assert_int(_maker.make(&"pichu", 5).code).is_equal(0x0005)


func test_a_shiny_rate_decides_from_the_code_rewritten_only_when_it_disagrees() -> void:
	# [rate, code drawn, shiny, code kept]
	var cases := [
		[2, 0x12347FFF, true, 0x12340000],
		[2, 0x12348000, false, 0x12348000],
		[4096, 0xABCD000F, true, 0xABCD000F],
		[4096, 0xABCD0010, false, 0xABCD0010],
		[8192, 0xABCD000F, false, 0xABCDFFFF],
		[8192, 0xABCD0007, true, 0xABCD0007],
		[1, 0xABCDFFFF, true, 0xABCD0000],
		[-1, 0xABCD0000, false, 0xABCDFFFF],
		[1 << 20, 0xABCD0000, true, 0xABCD0000],
		[1 << 20, 0xABCD0001, false, 0xABCDFFFF],
	]
	for case: Array in cases:
		_maker.rolls = _rolls(case[1])
		var made := _maker.make(&"pichu", 5, {"shiny_rate": case[0]})
		assert_array([case[0], made.is_shiny(), made.code]).is_equal([case[0], case[2], case[3]])


func test_the_shiny_rate_unsaid_is_the_generation_s() -> void:
	for case: Array in [[5, 0x0008, false], [5, 0x0007, true], [6, 0x000F, true]]:
		Generation.follow(_world, case[0])
		_maker.rolls = _rolls(case[1])
		assert_bool(_maker.make(&"pichu", 5).is_shiny()).is_equal(case[2])


func test_the_shiny_charm_gives_its_tries_at_any_rate() -> void:
	_world.bag._counts[&"shiny_charm"] = 1
	_maker.rolls = [0x9000, 0x9000, 0x7000, 0]
	var made := _maker.make(&"pichu", 5, {"shiny_rate": 2})
	assert_array([made.is_shiny(), made.code]).is_equal([true, 0])
	_maker.rolls = [0x9000, 0x9000, 0x9000, 0]
	assert_bool(_maker.make(&"pichu", 5, {"shiny_rate": 2}).is_shiny()).is_false()


func test_shiny_forced_either_way() -> void:
	_maker.rolls = _rolls(0x12345678)
	var shiny := _maker.make(&"pichu", 5, {"shiny": true})
	assert_bool(shiny.is_shiny()).is_true()
	assert_int(shiny.code).is_equal(0x12340000)
	_maker.rolls = _rolls(0x12340003)
	var plain := _maker.make(&"pichu", 5, {"shiny": false})
	assert_bool(plain.is_shiny()).is_false()
	assert_int(plain.code).is_equal(0x1234FFFF)


func test_the_level_is_at_least_1_and_not_bounded_by_the_limit() -> void:
	_maker.rolls = _rolls(0)
	assert_int(_maker.make(&"pichu", 0).level).is_equal(1)
	_maker.rolls = _rolls(0)
	assert_int(_maker.make(&"pichu", 120).level).is_equal(120)


func test_female_below_the_rate_male_from_it() -> void:
	_species(&"azurill", 75.0)
	_maker.rolls = _rolls(0, 74)
	assert_int(_maker.make(&"azurill", 5).gender).is_equal(G.FEMALE)
	_maker.rolls = _rolls(0, 75)
	assert_int(_maker.make(&"azurill", 5).gender).is_equal(G.MALE)
	_species(&"bulbasaur", 12.5)
	_maker.rolls = _rolls(0, 12)
	assert_int(_maker.make(&"bulbasaur", 5).gender).is_equal(G.FEMALE)
	_maker.rolls = _rolls(0, 13)
	assert_int(_maker.make(&"bulbasaur", 5).gender).is_equal(G.MALE)


func test_the_rate_wins_over_a_gender_given_at_minus_1_0_and_100() -> void:
	for pair: Array in [
		[&"magnemite", -1.0, G.NONE], [&"tauros", 0.0, G.MALE], [&"chansey", 100.0, G.FEMALE]
	]:
		_species(pair[0], pair[1])
		_maker.rolls = _rolls(0, 0)
		assert_int(_maker.make(pair[0], 5).gender).is_equal(pair[2])
		_maker.rolls = _rolls(0)
		(
			assert_int(
				(
					_maker
					. make(pair[0], 5, {"gender": G.FEMALE if pair[2] != G.FEMALE else G.MALE})
					. gender
				)
			)
			. is_equal(pair[2])
		)
	_maker.rolls = _rolls(0, 0)
	assert_int(_maker.make(&"pichu", 5, {"gender": G.MALE}).gender).is_equal(G.MALE)


func test_the_nature_from_the_code_s_high_bits_modulo_the_count() -> void:
	_maker.rolls = _rolls(0x00070000)
	assert_int(_maker.make(&"pichu", 5).nature).is_equal(1)
	_maker.rolls = _rolls(0x00070000)
	assert_int(_maker.make(&"pichu", 5, {"nature": 4}).nature).is_equal(1)
	_maker.rolls = _rolls(0x00070000)
	assert_int(_maker.make(&"pichu", 5, {"nature": &"brave"}).nature).is_equal(2)


func test_the_moves_learnt_by_level_the_last_four_in_level_order() -> void:
	_maker.rolls = _rolls(0)
	var at_10 := _maker.make(&"pichu", 10)
	(
		assert_array(at_10.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"thunder_shock", &"tail_whip", &"sweet_kiss", &"charm"])
	)
	(
		assert_array(at_10.moves.map(func(slot: WgMoveSlot) -> int: return slot.pp))
		. is_equal([30, 30, 10, 20])
	)
	assert_array(at_10.learnt_moves).contains_exactly_in_any_order(
		[&"thunder_shock", &"tail_whip", &"sweet_kiss", &"charm"]
	)
	_maker.rolls = _rolls(0)
	var at_4 := _maker.make(&"pichu", 4)
	(
		assert_array(at_4.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"thunder_shock", &"charm"])
	)
	_maker.rolls = _rolls(0)
	var at_20 := _maker.make(&"pichu", 20)
	(
		assert_array(at_20.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tail_whip", &"sweet_kiss", &"charm", &"nasty_plot"])
	)


func test_moves_given_replace_from_the_first() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 4, {"moves": [&"thunderbolt", &"charm", &"nasty_plot"]})
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"thunderbolt", &"charm", &"nasty_plot"])
	)
	assert_bool(&"thunderbolt" in pichu.learnt_moves).is_true()


func test_a_move_given_empty_takes_its_place_away_those_after_moving_up() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 10, {"moves": [&"", null, &"nasty_plot"]})
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tail_whip", &"nasty_plot", &"charm"])
	)
	# Past its last move: nothing to take away.
	_maker.rolls = _rolls(0)
	var young := _maker.make(&"pichu", 1, {"moves": [null, null, null, &""]})
	_maker.rolls = _rolls(0)
	var as_made := _maker.make(&"pichu", 1)
	(
		assert_array(young.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal(as_made.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
	)
	assert_int(young.moves.size()).is_less(4)


func test_a_move_given_already_known_moves_there_and_the_one_there_takes_its_place() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 10, {"moves": [&"charm"]})
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"charm", &"tail_whip", &"sweet_kiss", &"thunder_shock"])
	)
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> int: return slot.pp))
		. is_equal([20, 30, 10, 30])
	)


func test_a_move_given_already_known_past_the_last_stays_where_it_is() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 4, {"moves": [null, null, &"thunder_shock"]})
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"thunder_shock", &"charm"])
	)


func test_a_move_given_twice_is_known_once_at_its_last_place() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 10, {"moves": [&"thunderbolt", &"thunderbolt"]})
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tail_whip", &"thunderbolt", &"sweet_kiss", &"charm"])
	)


func test_the_held_item_walks_down_the_chances() -> void:
	for pair: Array in [
		[49, &"oran_berry"], [50, &"sitrus_berry"], [54, &"sitrus_berry"], [55, &""]
	]:
		_maker.rolls = _rolls(0, 0, [0, 0, 0, 0, 0, 0], pair[0])
		assert_str(_maker.make(&"pichu", 5).held_item).is_equal(pair[1])
	_maker.rolls = _rolls(0)
	assert_str(_maker.make(&"pichu", 5, {"held_item": &"light_ball"}).held_item).is_equal(
		"light_ball"
	)


func test_the_ability_49_49_2() -> void:
	for pair: Array in [
		[48, 0, &"static"],
		[49, 1, &"static"],
		[97, 1, &"static"],
		[98, 2, &"lightning_rod"],
		[99, 2, &"lightning_rod"]
	]:
		_maker.rolls = _rolls(0, 0, [0, 0, 0, 0, 0, 0], 99, pair[0])
		var pichu := _maker.make(&"pichu", 5)
		assert_array([pichu.ability_index, pichu.ability]).is_equal([pair[1], pair[2]])
	_maker.rolls = _rolls(0)
	assert_str(_maker.make(&"pichu", 5, {"ability": &"lightning_rod"}).ability).is_equal(
		"lightning_rod"
	)


func test_options_given_are_not_drawn() -> void:
	_maker.rolls = [0x00000100]
	var given := (
		_maker
		. make(
			&"pichu",
			7,
			{
				"gender": G.MALE,
				"ivs":
				{
					&"hp": 1,
					&"attack": 2,
					&"defense": 3,
					&"speed": 4,
					&"special_attack": 5,
					&"special_defense": 40
				},
				"held_item": &"",
				"ability": &"static",
				"friendship": 300,
				"nickname": "Zap",
				"ball": &"great_ball",
				"caught_at": 5,
				"caught_level": 3,
				"caught_in": &"route_1",
				"trainer_name": "Prof",
				"trainer_id": 1,
			}
		)
	)
	assert_array(_maker.asked).is_equal(["0-4294967294"])
	assert_int(given.ivs[&"special_defense"]).is_equal(31)
	assert_int(given.friendship).is_equal(255)
	(
		assert_array(
			[
				given.nickname,
				given.ball,
				given.caught_at,
				given.caught_level,
				given.caught_in,
				given.trainer_name,
				given.trainer_id
			]
		)
		. is_equal(["Zap", &"great_ball", 5, 3, &"route_1", "Prof", 1])
	)
	assert_bool(given.caught_by_player).is_false()
	_maker.rolls = _rolls(0)
	assert_bool(_maker.make(&"pichu", 7, {"trainer_name": "Prof"}).caught_by_player).is_false()
	assert_str(given.display_name()).is_equal("Zap")


func test_a_form_the_species_has_not_is_form_0() -> void:
	_species(&"rotom", -1.0, 3)
	_maker.rolls = _rolls(0)
	assert_int(_maker.make(&"rotom", 5, {"form": 2}).form).is_equal(2)
	_maker.rolls = _rolls(0)
	assert_int(_maker.make(&"rotom", 5, {"form": 7}).form).is_equal(0)
	assert_array(_world.logged).is_empty()


func test_set_form_to_one_its_species_has_its_ability_following() -> void:
	var rotom := _species(&"rotom", -1.0, 3)
	rotom.forms[2].abilities.assign([&"levitate", &"motor_drive", &"heatproof"])
	_maker.rolls = _rolls(0, 0, [31, 30, 29, 28, 27, 26], 99, 60)
	var made := _maker.make(&"rotom", 5)
	assert_that(made.ability).is_equal(&"static")
	assert_bool(made.set_form(2)).is_true()
	assert_int(made.form).is_equal(2)
	assert_that(made.ability).is_equal(&"motor_drive")
	assert_bool(made.set_form(7)).is_false()
	assert_int(made.form).is_equal(2)
	_maker.rolls = _rolls(0)
	var given := _maker.make(&"rotom", 5, {"ability": "pressure"})
	assert_bool(given.set_form(2)).is_true()
	assert_that(given.ability).is_equal(&"pressure")


func test_unown_s_form_follows_its_code_meowstic_s_its_gender() -> void:
	_species(&"unown", -1.0, 28)
	_maker.rolls = _rolls(30)
	assert_int(_maker.make(&"unown", 5).form).is_equal(2)
	_maker.rolls = _rolls(30)
	assert_int(_maker.make(&"unown", 5, {"form": 5}).form).is_equal(5)
	_species(&"meowstic", 50.0, 2)
	_maker.rolls = _rolls(0, 10)
	assert_int(_maker.make(&"meowstic", 5).form).is_equal(1)
	_maker.rolls = _rolls(0, 90)
	assert_int(_maker.make(&"meowstic", 5).form).is_equal(0)


## Keldeo of two forms, form 1's abilities its own; Secret Sword a move.
func _keldeo() -> void:
	var keldeo := _species(&"keldeo", -1.0, 2)
	keldeo.forms[1].abilities.assign([&"justified", &"justified", &"justified"])
	var move := WgMove.new()
	move.id = &"secret_sword"
	move.pp = 10
	_world.moves.register(move)


func test_keldeo_s_form_follows_secret_sword_learnt_forgotten_or_replaced() -> void:
	_keldeo()
	_maker.rolls = _rolls(0)
	var keldeo := _maker.make(&"keldeo", 5)
	assert_array([keldeo.form, keldeo.ability]).is_equal([0, &"static"])
	assert_bool(keldeo.learn(&"secret_sword")).is_true()
	assert_array([keldeo.form, keldeo.ability]).is_equal([1, &"justified"])
	keldeo.forget(&"secret_sword")
	assert_array([keldeo.form, keldeo.ability]).is_equal([0, &"static"])
	assert_bool(keldeo.replace_move(1, &"secret_sword")).is_true()
	(
		assert_array(keldeo.moves.map(func(slot: WgMoveSlot) -> Array: return [slot.move, slot.pp]))
		. is_equal([[&"thunder_shock", 30], [&"secret_sword", 10], [&"tail_whip", 30]])
	)
	assert_array([keldeo.form, keldeo.ability]).is_equal([1, &"justified"])
	assert_bool(&"nasty_plot" in keldeo.learnt_moves).is_false()
	assert_bool(keldeo.replace_move(1, &"nasty_plot")).is_true()
	assert_array([keldeo.form, keldeo.ability]).is_equal([0, &"static"])
	assert_bool(&"nasty_plot" in keldeo.learnt_moves).is_true()
	for refused: Array in [[-1, &"charm"], [3, &"charm"], [0, &"missingno"]]:
		assert_bool(keldeo.replace_move(refused[0], refused[1])).is_false()
	assert_int(keldeo.moves.size()).is_equal(3)


func test_keldeo_made_or_set_takes_the_form_its_moves_give_form_0_if_its_species_has_not_it(
) -> void:
	_keldeo()
	_maker.rolls = _rolls(0)
	var made := _maker.make(&"keldeo", 5, {"form": 1})
	assert_array([made.form, made.ability]).is_equal([0, &"static"])
	_maker.rolls = _rolls(0)
	var sworded := _maker.make(&"keldeo", 5, {"moves": [&"secret_sword"]})
	assert_array([sworded.form, sworded.ability]).is_equal([1, &"justified"])
	assert_bool(made.set_form(1)).is_true()
	assert_int(made.form).is_equal(0)
	# A rule giving a form the species has not: form 0.
	_maker.move_form_rules[&"pichu"] = func(_pokemon: WgPokemon) -> int: return 1
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 5)
	pichu.form = 3
	assert_bool(pichu.learn(&"nasty_plot")).is_true()
	assert_int(pichu.form).is_equal(0)


func test_a_group_s_form_of_minus_1_is_drawn_among_its_species_forms_below_30() -> void:
	var vivillon := _species(&"vivillon", 50.0, 4)
	vivillon.forms[3].form = 30
	_maker.rolls.assign([2, 0])
	assert_int(_maker.group_form(&"vivillon", -1)).is_equal(2)
	assert_int(_maker.group_form(&"vivillon", -1)).is_equal(0)
	# Drawn among forms 0, 1 and 2: the 30th, a mega's, never.
	assert_array(_maker.asked).is_equal(["0-2", "0-2"])
	_maker.asked.clear()
	assert_int(_maker.group_form(&"vivillon", 1)).is_equal(1)
	assert_int(_maker.group_form(&"vivillon", 30)).is_equal(30)
	# A species with a form rule, or one unknown: -1 kept, for make().
	_maker.form_rules[&"vivillon"] = func(_pokemon: WgPokemon) -> int: return 1
	assert_int(_maker.group_form(&"vivillon", -1)).is_equal(-1)
	assert_int(_maker.group_form(&"nobody", -1)).is_equal(-1)
	assert_array(_maker.asked).is_empty()


func test_the_zone_it_is_caught_in_is_the_current_one() -> void:
	var zone := WgZone.new()
	zone.id = &"pallet"
	_world.zones.register(zone)
	var map := _world.map()
	map.zone = &"pallet"
	_world.maps.current = map
	_maker.rolls = _rolls(0)
	assert_str(_maker.make(&"pichu", 5).caught_in).is_equal("pallet")


func test_an_unknown_species_is_logged_and_makes_none() -> void:
	assert_object(_maker.make(&"missingno", 5)).is_null()
	assert_array(_world.logged).is_equal(["ERROR unknown species 'missingno'"])


func test_hp_at_0_ends_the_status_and_heal_restores_all() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 10)
	pichu.status = &"burn"
	pichu.moves[0].pp = 3
	pichu.set_hp(0)
	assert_array([pichu.hp, pichu.status]).is_equal([0, &""])
	assert_bool(pichu.is_alive()).is_false()
	pichu.status = &"sleep"
	pichu.status_count = 2
	pichu.heal()
	assert_array([pichu.hp, pichu.status, pichu.status_count, pichu.moves[0].pp]).is_equal(
		[pichu.max_hp(), &"", 0, 30]
	)
	pichu.steps_left = 10
	assert_bool(pichu.is_egg()).is_true()
	assert_bool(pichu.is_alive()).is_false()
	pichu.steps_left = 0
	pichu.set_hp(9999)
	assert_int(pichu.hp).is_equal(pichu.max_hp())
	assert_bool(pichu.is_alive()).is_true()


func test_learn_as_when_growing_the_oldest_forgotten() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 10)
	assert_bool(pichu.learn(&"charm")).is_false()
	assert_bool(pichu.learn(&"thunderbolt")).is_true()
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tail_whip", &"sweet_kiss", &"charm", &"thunderbolt"])
	)
	assert_bool(pichu.knows(&"thunder_shock")).is_false()
	assert_bool(&"thunder_shock" in pichu.learnt_moves).is_true()
	assert_bool(pichu.learn(&"hyper_beam")).is_false()
	pichu.forget(&"charm")
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tail_whip", &"sweet_kiss", &"thunderbolt"])
	)


func test_set_level_within_the_limit_its_experience_that_level_s() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 10)
	pichu.set_level(20)
	assert_array([pichu.level, pichu.experience]).is_equal([20, 8000])
	_maker.level_limit = 30
	pichu.set_level(50)
	assert_array([pichu.level, pichu.experience]).is_equal([30, 27000])
	pichu.set_level(-3)
	assert_int(pichu.level).is_equal(1)


func test_experience_gained_grows_level_after_level_the_hp_lost_kept() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 10)
	pichu.hp -= 5
	var stats := pichu.grown_stats()
	var grown := pichu.gain_experience(800)
	# 1000 + 800: past 1331 (level 11) and 1728 (12), short of 2197 (13).
	assert_array([pichu.level, pichu.experience]).is_equal([12, 1800])
	(
		assert_array(grown.map(func(level: Dictionary) -> int: return level["level"]))
		. is_equal([11, 12])
	)
	assert_array(grown[0]["before"]).is_equal(stats)
	assert_array(grown[1]["before"]).is_equal(grown[0]["after"])
	assert_array(grown[1]["after"]).is_equal(pichu.grown_stats())
	assert_int(pichu.max_hp() - pichu.hp).is_equal(5)
	# Its HP at each level: the HP lost still lost.
	assert_array([grown[0]["hp"], grown[1]["hp"]]).is_equal(
		[int(grown[0]["after"][0]) - 5, pichu.hp]
	)
	assert_float(pichu.experience_share()).is_equal_approx(72.0 / 469.0, 0.0001)
	assert_array(pichu.gain_experience(0)).is_empty()
	assert_array(pichu.gain_experience(-50)).is_empty()
	assert_int(pichu.experience).is_equal(1800)


func test_experience_stops_at_the_level_limit_s() -> void:
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 28)
	_maker.level_limit = 30
	assert_int(pichu.gain_experience(1000000).size()).is_equal(2)
	assert_array([pichu.level, pichu.experience]).is_equal([30, 27000])
	assert_float(pichu.experience_share()).is_equal(1.0)
	assert_array(pichu.gain_experience(5)).is_empty()
	assert_int(pichu.experience).is_equal(27000)


func test_the_level_limit_is_the_config_s_and_kept_by_the_save() -> void:
	_world.sandbox.write_json("config/pokemon.json", {"max_level": 70})
	_world.config.register(&"pokemon", WgPokemonConfig, "pokemon")
	_maker.reset()
	assert_int(_maker.level_limit).is_equal(70)
	_maker.level_limit = 80
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_maker.state()))
	_maker.reset()
	_maker.restore(saved)
	assert_int(_maker.level_limit).is_equal(80)


func test_a_pokemon_written_by_hand_works_once_bound() -> void:
	var pichu := WgPokemon.new()
	pichu.species = &"pichu"
	pichu.level = 50
	assert_int(pichu.max_hp()).is_equal(0)
	assert_bool(_maker.bind(pichu)).is_true()
	assert_int(pichu.max_hp()).is_equal(80)
	assert_str(pichu.display_name()).is_equal("Pichu")
	pichu.species = &"missingno"
	assert_bool(_maker.bind(pichu)).is_false()


func test_codes_are_drawn_on_32_bits_below_0xffffffff() -> void:
	_world.pokemon.random.seed = 11
	var high := 0
	for _try in 400:
		var code := _world.pokemon.draw(0, PokemonMaker.CODE_RANGE - 1)
		assert_bool(code >= 0 and code < 0xFFFFFFFF).is_true()
		high = maxi(high, code)
	assert_int(high).is_greater(0x80000000)
	assert_int(_world.pokemon.draw(3, 3)).is_equal(3)


func test_a_move_the_game_has_not_is_left_out() -> void:
	_world.species.find(&"pichu").forms[0].moves.push_front(
		{"move": &"kings_shield", "how": &"level", "level": 9}
	)
	_maker.rolls = _rolls(0)
	var pichu := _maker.make(&"pichu", 10)
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"thunder_shock", &"tail_whip", &"sweet_kiss", &"charm"])
	)
	assert_array(_world.logged).is_equal(["ERROR unknown move 'kings_shield'"])


func test_the_engine_s_maker_draws_by_its_generator() -> void:
	_world.pokemon.random.seed = 3
	var first := _world.pokemon.make(&"pichu", 5)
	_world.pokemon.random.seed = 3
	var again := _world.pokemon.make(&"pichu", 5)
	assert_array([first.code, first.ivs, first.gender]).is_equal(
		[again.code, again.ivs, again.gender]
	)


func test_an_egg_shows_its_form_s_egg_else_the_game_s_never_its_species() -> void:
	var form := _world.species.form(&"pichu", 0)
	var pictures := {}
	var kinds: Array[StringName] = [
		&"icon", &"icon_shiny", &"front", &"egg_icon", &"egg_icon_shiny", &"egg_front"
	]
	for kind: StringName in kinds:
		pictures[kind] = ImageTexture.create_from_image(
			Image.create(8, 8, false, Image.FORMAT_RGBA8)
		)
		form.pictures[kind] = pictures[kind]
	var pichu := _world.pokemon.make(&"pichu", 5)
	pichu.code = 3
	assert_object(pichu.picture(&"icon")).is_same(pictures[&"icon_shiny"])
	# An egg, shiny or not: its form's egg, one picture, never a shiny egg.
	pichu.steps_left = 100
	assert_array([pichu.picture(&"icon"), pichu.picture(&"front")]).is_equal(
		[pictures[&"egg_icon"], pictures[&"egg_front"]]
	)
	# None in its form: the game's, else none.
	form.pictures.erase(&"egg_icon")
	assert_object(pichu.picture(&"icon")).is_null()
	var path := _world.sandbox.root + "egg.png"
	Image.create(6, 6, false, Image.FORMAT_RGBA8).save_png(path)
	(_world.config.get_config(&"pokemon") as WgPokemonConfig).egg_pictures = {"icon": path}
	var fresh := PokemonMaker.new(
		_world.logger,
		_world.config,
		_world.species,
		_world.natures,
		_world.moves,
		_world.bag,
		_world.trainer,
		_world.zones
	)
	fresh.bind(pichu)
	assert_object(pichu.picture(&"icon")).is_not_null()
	assert_int(pichu.picture(&"icon").get_width()).is_equal(6)
	assert_object(pichu.picture(&"icon")).is_same(pichu.picture(&"icon"))
	# Hatched: its own.
	pichu.steps_left = 0
	assert_object(pichu.picture(&"front")).is_same(pictures[&"front"])


func test_a_ribbon_is_worn_once_and_taken_off_with_its_title() -> void:
	var pichu := WgPokemon.new()
	(
		assert_array(
			[pichu.add_ribbon(&"effort"), pichu.add_ribbon(&"effort"), pichu.add_ribbon(&"")]
		)
		. is_equal([true, false, false])
	)
	pichu.add_ribbon(&"champion")
	pichu.title_ribbon = &"champion"
	assert_array([pichu.has_ribbon(&"effort"), pichu.has_ribbon(&"")]).is_equal([true, false])
	pichu.remove_ribbon(&"effort")
	assert_array([pichu.ribbons, pichu.title_ribbon]).is_equal([[&"champion"], &"champion"])
	pichu.remove_ribbon(&"champion")
	assert_array([pichu.ribbons, pichu.title_ribbon]).is_equal([[], &""])


func test_a_pokemon_keeps_its_friendship_within_its_bounds_whoever_sets_it() -> void:
	var pokemon := WgPokemon.new()
	pokemon.friendship = WgPokemon.MOST_FRIENDSHIP - 2
	pokemon.friendship += 10
	assert_int(pokemon.friendship).is_equal(WgPokemon.MOST_FRIENDSHIP)
	pokemon.friendship = 3
	pokemon.friendship -= 10
	assert_int(pokemon.friendship).is_equal(0)
	# A save written by hand, or by an older game, is kept within too.
	assert_int(WgPokemon.from_data({"friendship": 999}).friendship).is_equal(255)


func test_a_game_s_own_values_come_back_from_the_save_in_their_types() -> void:
	var pokemon := WgPokemon.new()
	pokemon.extra = {
		&"language": &"fr", "count": 3, "share": 2.0, "cell": Vector2i(1, 2), 7: [1, {"a": true}]
	}
	var saved: Variant = JSON.parse_string(JSON.stringify(pokemon.to_data()))
	var back := WgPokemon.from_data(saved)
	assert_str(var_to_str(back.extra)).is_equal(var_to_str(pokemon.extra))


func test_a_pokemon_with_none_of_the_game_s_values_saves_none_an_older_or_wrong_save_reads_none(
) -> void:
	assert_bool(WgPokemon.new().to_data().has("extra")).is_false()
	for data: Dictionary in [{}, {"extra": null}, {"extra": 3}, {"extra": {}}]:
		assert_dict(WgPokemon.from_data(data).extra).is_empty()


func test_a_copy_of_a_pokemon_has_its_own_game_s_values() -> void:
	var pokemon := WgPokemon.new()
	pokemon.extra = {"parents": ["fr"]}
	var copy := WgPokemon.from_data(pokemon.to_data())
	(copy.extra["parents"] as Array).append("de")
	copy.extra["new"] = 1
	assert_dict(pokemon.extra).is_equal({"parents": ["fr"]})
	assert_dict(WgPokemon.new().extra).is_empty()
