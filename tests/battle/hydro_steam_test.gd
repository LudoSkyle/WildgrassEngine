extends GdUnitTestSuite

# Hydro Steam, the Water move the sun strengthens (`OWN_FACTORS` of
# `effects/weather.gd`).

const Newer := preload("res://tests/support/newer_battle.gd")
const World := preload("res://tests/support/battle_world.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _newer: Newer
var _steam: WgMove
var _surf: WgMove


func before_test() -> void:
	_newer = Newer.new(self)
	var umbrella := WgItem.new()
	umbrella.id = &"utility_umbrella"
	_newer.world.items.register(umbrella)
	var plain := {"effect": &"basic"}
	_steam = _newer.move(&"hydro_steam", &"water", 40, plain)
	_surf = _newer.move(&"plain_wave", &"water", 40, plain)


func after_test() -> void:
	_newer.free_all()


## A battle in `weather`, `own` and `foe` holding these items.
func _battle(weather: StringName, own := &"", foe := &"") -> WgBattle:
	var battle := _newer.duel(
		[&"hydro_steam"], &"plainmon", &"plainmon", {"held_item": own}, {"held_item": foe}
	)
	if not weather.is_empty():
		battle.weather = Weather.new(weather, 5)
		battle.weather.current_battle = battle
	return battle


## The weather's factor on `used` of the player's.
static func _factor(battle: WgBattle, used: WgMove) -> float:
	return battle.weather.mod1_multiplier(battle.sides[0][0], battle.sides[1][0], used, false)


func test_the_sun_strengthens_hydro_steam_where_it_weakens_any_water_move() -> void:
	var sun := _battle(&"sunny")
	assert_float(_factor(sun, _steam)).is_equal(1.5)
	assert_float(_factor(sun, _surf)).is_equal(0.5)
	var usual := Newer.damage(_battle(&""), _steam)
	assert_int(Newer.damage(sun, _steam)).is_greater(usual)
	assert_int(Newer.damage(sun, _surf)).is_less(usual)


func test_the_sun_strengthens_hydro_steam_of_another_type() -> void:
	var electric := _steam.duplicate() as WgMove
	electric.type = &"electric"
	assert_float(_factor(_battle(&"sunny"), electric)).is_equal(1.5)


func test_hydro_steam_in_the_rain_or_the_sand_is_a_water_move() -> void:
	assert_float(_factor(_battle(&"rain"), _steam)).is_equal(1.5)
	assert_float(_factor(_battle(&"sandstorm"), _steam)).is_equal(1.0)


func test_a_sheltered_user_s_hydro_steam_is_weakened_as_any_water_move() -> void:
	var battle := _battle(&"sunny", &"utility_umbrella")
	assert_float(_factor(battle, _steam)).is_equal(0.5)
	# An umbrella that does not work shelters no one.
	(battle.sides[0][0] as WgBattler).ability = &"klutz"
	assert_float(_factor(battle, _steam)).is_equal(1.5)


func test_on_a_sheltered_target_hydro_steam_has_no_factor() -> void:
	assert_float(_factor(_battle(&"sunny", &"", &"utility_umbrella"), _steam)).is_equal(1.0)
	var both := _battle(&"sunny", &"utility_umbrella", &"utility_umbrella")
	assert_float(_factor(both, _steam)).is_equal(1.0)


func test_hydro_steam_has_no_factor_when_the_sun_is_not_felt() -> void:
	var battle := _battle(&"sunny")
	(battle.weather as Weather).felt = false
	assert_float(_factor(battle, _steam)).is_equal(1.0)


func test_extremely_harsh_sunlight_evaporates_hydro_steam() -> void:
	var battle := _battle(&"hardsun")
	var foe: WgBattler = battle.sides[1][0]
	var events := Newer.play(battle, _steam, [foe])
	assert_array(World.keys(events)).contains(["wg.battle.hardsun.evaporated"])
	assert_array(Newer.lost(events, foe)).is_empty()
