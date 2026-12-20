extends GdUnitTestSuite

# The Pokérus (feature 29), as the reference's: infected, cured, caught
# after a battle, passed on to the party's neighbours, its days going by.

const World := preload("res://tests/support/walking_world.gd")

## A seed whose first draw of 0 to 65535 is below 3: the Pokérus caught.
const CATCHING_SEED := 3110

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _pokerus(value: int) -> WgPokemon:
	var pokemon := WgPokemon.new()
	pokemon.pokerus = value
	return pokemon


func _random(seed_value: int) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	return random


func test_a_strain_lasts_its_number_modulo_4_plus_1_days_never_twice() -> void:
	var pokemon := WgPokemon.new()
	assert_bool(WgPokerus.infect(pokemon, 7)).is_true()
	assert_int(pokemon.pokerus).is_equal(0x74)
	assert_bool(WgPokerus.is_infected(pokemon)).is_true()
	assert_bool(WgPokerus.infect(pokemon, 3)).is_false()
	pokemon.pokerus = 0x70
	assert_bool(WgPokerus.is_cured(pokemon)).is_true()
	assert_bool(WgPokerus.infect(pokemon, 3)).is_false()
	assert_int(pokemon.pokerus).is_equal(0x70)
	var clamped := WgPokemon.new()
	WgPokerus.infect(clamped, 0)
	assert_int(clamped.pokerus).is_equal(0x12)


func test_the_infected_pass_it_on_to_their_two_neighbours_the_party_a_ring() -> void:
	var party: Array[WgPokemon] = [
		_pokerus(0x12), _pokerus(0x30), _pokerus(0), _pokerus(0), _pokerus(0x21)
	]
	var random := _random(5)
	var drawn := _random(5)
	WgPokerus.after_battle(party, [], random)
	# The first's neighbours: the last (infected) and the second (cured);
	# the last's: the fourth and the first (infected). The third, no one's.
	var fourth := drawn.randi_range(1, 15)
	(
		assert_array(party.map(func(pokemon: WgPokemon) -> int: return pokemon.pokerus))
		. is_equal([0x12, 0x30, 0, fourth << 4 | (fourth % 4 + 1), 0x21])
	)


func test_one_infected_after_the_battle_passes_it_on_not_one_infected_by_it() -> void:
	var party: Array[WgPokemon] = [_pokerus(0x12), _pokerus(0), _pokerus(0), _pokerus(0)]
	WgPokerus.after_battle(party, [], _random(1))
	assert_bool(WgPokerus.is_infected(party[1])).is_true()
	assert_bool(WgPokerus.is_infected(party[2])).is_false()
	assert_bool(WgPokerus.is_infected(party[3])).is_true()
	var alone: Array[WgPokemon] = [_pokerus(0x12)]
	WgPokerus.after_battle(alone, [], _random(1))
	assert_int(alone[0].pokerus).is_equal(0x12)
	var pair: Array[WgPokemon] = [_pokerus(0), _pokerus(0x12)]
	WgPokerus.after_battle(pair, [], _random(1))
	assert_bool(WgPokerus.is_infected(pair[0])).is_true()


func test_who_fought_catches_it_3_times_in_65536() -> void:
	var fought: Array[WgPokemon] = [_pokerus(0)]
	var drawn := _random(CATCHING_SEED)
	assert_int(drawn.randi_range(0, WgPokerus.OUT_OF - 1)).is_less(WgPokerus.CHANCE)
	var strain := drawn.randi_range(1, 15)
	WgPokerus.after_battle([], fought, _random(CATCHING_SEED))
	assert_int(fought[0].pokerus).is_equal(strain << 4 | (strain % 4 + 1))
	var missed: Array[WgPokemon] = [_pokerus(0)]
	WgPokerus.after_battle([], missed, _random(CATCHING_SEED + 1))
	assert_int(missed[0].pokerus).is_equal(0)
	# Cured or infected, it draws not: the next one draws first.
	var after_cured: Array[WgPokemon] = [_pokerus(0x30), _pokerus(0x12), _pokerus(0)]
	WgPokerus.after_battle([], after_cured, _random(CATCHING_SEED))
	(
		assert_array(after_cured.map(func(pokemon: WgPokemon) -> int: return pokemon.pokerus))
		. is_equal([0x30, 0x12, strain << 4 | (strain % 4 + 1)])
	)


func test_each_day_gone_by_takes_a_day_off_the_party_s_infected_4_at_most() -> void:
	var daytime := _world.services.daytime
	var pokerus := _world.services.pokerus
	daytime.reset()
	daytime.source = "game"
	var infected := _pokerus(0x14)
	var cured := _pokerus(0x10)
	# Days set by hand, more than a strain gives.
	var long := _pokerus(0x1F)
	var boxed := _pokerus(0x14)
	for pokemon: WgPokemon in [infected, cured, long]:
		_world.party.add(pokemon)
	daytime.advance(0.0)
	# The first day only noted.
	pokerus.tell_minute()
	assert_int(infected.pokerus).is_equal(0x14)
	daytime.advance(1441.0 / daytime.config().minutes_per_second)
	assert_int(infected.pokerus).is_equal(0x13)
	daytime.restore({"minutes": daytime.minutes() + 1440.0 * 9, "source": "game", "tone_set": ""})
	pokerus.tell_minute()
	assert_int(infected.pokerus).is_equal(0x10)
	assert_int(cured.pokerus).is_equal(0x10)
	assert_int(long.pokerus).is_equal(0x1A)
	# The clock set back, then on again to the day counted: no day more.
	var counted := daytime.minutes()
	daytime.restore({"minutes": counted - 1440.0 * 2, "source": "game", "tone_set": ""})
	pokerus.tell_minute()
	daytime.restore({"minutes": counted, "source": "game", "tone_set": ""})
	pokerus.tell_minute()
	assert_int(long.pokerus).is_equal(0x1A)
	assert_int(boxed.pokerus).is_equal(0x14)


func test_no_day_goes_by_while_the_game_s_time_stands_still() -> void:
	var daytime := _world.services.daytime
	var pokerus := _world.services.pokerus
	daytime.reset()
	daytime.source = "game"
	var infected := _pokerus(0x14)
	_world.party.add(infected)
	pokerus.tell_minute()
	daytime.paused = true
	daytime.restore(
		{"minutes": daytime.minutes() + 1440.0, "source": "game", "paused": true, "tone_set": ""}
	)
	pokerus.tell_minute()
	daytime.paused = false
	pokerus.tell_minute()
	assert_int(infected.pokerus).is_equal(0x14)


func test_the_last_day_counted_is_kept_in_the_save() -> void:
	var daytime := _world.services.daytime
	var pokerus := _world.services.pokerus
	daytime.reset()
	daytime.source = "game"
	pokerus.tell_minute()
	var saved := pokerus.state()
	assert_dict(saved).is_equal({"last_day": daytime.days(), "source": "game"})
	pokerus.reset()
	assert_dict(pokerus.state()).is_equal({"last_day": -1, "source": ""})
	pokerus.restore(saved)
	assert_dict(pokerus.state()).is_equal(saved)
	assert_bool(_world.services.save.has_part(&"pokerus")).is_true()


func test_another_source_of_the_hour_counts_its_days_afresh() -> void:
	var daytime := _world.services.daytime
	var pokerus := _world.services.pokerus
	# The game's own clock on its first day, the player's calendar decades
	# later.
	daytime.restore({"minutes": 100.0, "source": "game", "tone_set": ""})
	var infected := _pokerus(0x14)
	_world.party.add(infected)
	pokerus.tell_minute()
	daytime.source = "real"
	pokerus.tell_minute()
	assert_int(infected.pokerus).is_equal(0x14)
	assert_dict(pokerus.state()).is_equal({"last_day": daytime.days(), "source": "real"})
