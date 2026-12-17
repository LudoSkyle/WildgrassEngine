extends GdUnitTestSuite

# Spikes (design 39, batch 5): layers on the foes' side, hurting who comes in.

const World := preload("res://tests/support/battle_world.gd")
const Spikes := preload("res://addons/wildgrass/battle/effects/spikes.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## `count` Plainmons knowing `moves` (with `more`).
func _party(moves: Array, count: int, more := {}) -> Array:
	var party := []
	for _index in count:
		party.append(_world.make(&"plainmon", moves, 50, more))
	return party


## A battle of `kind`, a `double` or not: the player's `own` against `foe`;
## started, the player's faster unless `own_first` is false, nothing said yet.
func _battle(
	own: Array, foe: Array, kind := &"trainer", own_first := true, double := false
) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1 if own_first else -1
	battle.events.clear()
	return battle


## A turn, the player's move `index` used unless forced: what is said.
func _turn(battle: WgBattle, index := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(index)))
	events.append_array(battle.play_turn())
	return World.said(events)


## `layers` of spikes on `side`.
static func _lay(battle: WgBattle, side: int, layers := 1) -> void:
	var spikes := Spikes.new(side)
	spikes.layers = layers
	battle.side_effects[side].append(spikes)


## The player's first switches to its second: the HP it lost, and what is said.
static func _switched_in(battle: WgBattle) -> Array:
	var coming: WgBattler = battle.sides[0][1]
	var hp := coming.hp
	battle.choose(WgBattleChoice.switch_to(1))
	var said := World.said(battle.play_turn())
	return [hp - coming.hp, said]


func test_spikes_lay_up_to_three_layers_on_the_foes_side() -> void:
	var battle := _battle(_party([&"spikes"], 1), _party([&"splash"], 1))
	for layers in 3:
		assert_array(_turn(battle)).contains(["wg.battle.spikes.foe"])
		var spikes := battle.side_effects[1][0] as Spikes
		assert_int(spikes.layers).is_equal(layers + 1)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.spikes.foe"])
	assert_int((battle.side_effects[1][0] as Spikes).layers).is_equal(3)
	assert_array(battle.side_effects[0]).is_empty()
	# The foe's, on the player's side.
	battle = _battle(_party([&"splash"], 1), _party([&"spikes"], 1))
	assert_array(_turn(battle)).contains(["wg.battle.spikes"])
	assert_array(battle.side_effects[0]).has_size(1)
	assert_array(battle.side_effects[1]).is_empty()


func test_one_coming_in_loses_an_eighth_a_sixth_a_quarter_at_least_one() -> void:
	for layers: int in [1, 2, 3]:
		var battle := _battle(_party([&"splash"], 2), _party([&"splash"], 1))
		_lay(battle, 0, layers)
		var coming: WgBattler = battle.sides[0][1]
		var hurt := _switched_in(battle)
		@warning_ignore("integer_division")
		assert_int(hurt[0]).is_equal(coming.max_hp / (10 - 2 * layers))
		var said: Array = hurt[1]
		assert_int(said.find("wg.battle.spikes.hurt")).is_greater(said.find("hp plainmon"))
	var battle := _battle(_party([&"splash"], 2), _party([&"splash"], 1))
	_lay(battle, 0)
	(battle.sides[0][1] as WgBattler).max_hp = 5
	(battle.sides[0][1] as WgBattler).hp = 5
	assert_int(_switched_in(battle)[0]).is_equal(1)


func test_only_one_coming_in_on_their_side_is_hurt() -> void:
	var battle := _battle(_party([&"splash"], 2), _party([&"splash"], 1))
	_lay(battle, 1, 3)
	assert_int(_switched_in(battle)[0]).is_equal(0)


func test_one_off_the_ground_magic_guard_or_heavy_duty_boots_is_not_hurt() -> void:
	var cases: Array[Dictionary] = [
		{"species": &"birdmon"},
		{"ability": &"levitate"},
		{"held_item": &"air_balloon"},
		{"ability": &"magic_guard"},
		{"held_item": &"heavy_duty_boots"},
	]
	for more in cases:
		var species: StringName = more.get("species", &"plainmon")
		more.erase("species")
		var own := [
			_world.make(&"plainmon", [&"splash"]), _world.make(species, [&"splash"], 50, more)
		]
		var battle := _battle(own, _party([&"splash"], 1))
		_lay(battle, 0)
		var hurt := _switched_in(battle)
		assert_int(hurt[0]).is_equal(0)
		assert_array(hurt[1]).not_contains(["wg.battle.spikes.hurt"])
	# An Iron Ball holds a Flying type down.
	var own := [
		_world.make(&"plainmon", [&"splash"]),
		_world.make(&"birdmon", [&"splash"], 50, {"held_item": &"iron_ball"})
	]
	var battle := _battle(own, _party([&"splash"], 1))
	_lay(battle, 0)
	assert_int(_switched_in(battle)[0]).is_greater(0)


func test_spikes_hurt_before_intimidate_and_one_knocked_out_scares_none() -> void:
	var own := [
		_world.make(&"plainmon", [&"splash"]),
		_world.make(&"plainmon", [&"splash"], 50, {"ability": &"intimidate"})
	]
	var battle := _battle(own, _party([&"splash"], 1))
	_lay(battle, 0)
	var said: Array = _switched_in(battle)[1]
	assert_int(said.find("ability plainmon")).is_greater(said.find("wg.battle.spikes.hurt"))
	own = [
		_world.make(&"plainmon", [&"splash"]),
		_world.make(&"plainmon", [&"splash"], 50, {"ability": &"intimidate"})
	]
	battle = _battle(own, _party([&"splash"], 1))
	_lay(battle, 0)
	(battle.sides[0][1] as WgBattler).hp = 1
	said = _switched_in(battle)[1]
	assert_array(said).contains(["wg.battle.spikes.hurt", "wg.battle.fainted"])
	assert_array(said).not_contains(["ability plainmon"])


func test_a_trainer_s_one_knocked_out_coming_in_gives_its_experience_and_the_next_comes() -> void:
	_world.species.find(&"plainmon").forms[0].base_experience = 100
	var battle := _battle(_party([&"tackle"], 1), _party([&"splash"], 4))
	_lay(battle, 1)
	for index in 3:
		(battle.sides[1][index] as WgBattler).hp = 1
	var said := _turn(battle)
	assert_int(said.count("wg.battle.spikes.hurt.foe")).is_equal(3)
	assert_int(said.count("wg.battle.gained")).is_equal(3)
	assert_int(said.rfind("wg.battle.gained")).is_less(said.rfind("send_out plainmon"))
	assert_bool((battle.sides[1][3] as WgBattler).on_field()).is_true()
	assert_bool(battle.is_over()).is_false()


func test_the_last_knocked_out_coming_in_ends_the_battle() -> void:
	var battle := _battle(_party([&"tackle"], 1), _party([&"splash"], 2))
	_lay(battle, 1)
	(battle.sides[1][0] as WgBattler).hp = 1
	(battle.sides[1][1] as WgBattler).hp = 1
	_turn(battle)
	assert_str(String(battle.result)).is_equal("won")
	# The player's.
	battle = _battle(_party([&"splash"], 2), _party([&"tackle"], 1), &"trainer", false)
	_lay(battle, 0)
	(battle.sides[0][0] as WgBattler).hp = 1
	(battle.sides[0][1] as WgBattler).hp = 1
	_turn(battle)
	assert_array(World.said(battle.replace(1))).contains(["wg.battle.spikes.hurt"])
	assert_str(String(battle.result)).is_equal("lost")


func test_the_player_s_one_knocked_out_coming_in_is_replaced_again() -> void:
	var battle := _battle(_party([&"splash"], 3), _party([&"tackle"], 1), &"trainer", false)
	_lay(battle, 0)
	(battle.sides[0][0] as WgBattler).hp = 1
	(battle.sides[0][1] as WgBattler).hp = 1
	_turn(battle)
	battle.replace(1)
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
	assert_array(World.said(battle.replace(2))).contains(["wg.battle.spikes.hurt"])
	assert_bool((battle.sides[0][2] as WgBattler).on_field()).is_true()


func test_each_coming_in_is_hurt_in_a_double() -> void:
	var battle := _battle(_party([&"wave"], 2), _party([&"splash"], 4), &"trainer", true, true)
	_lay(battle, 1)
	(battle.sides[1][0] as WgBattler).hp = 1
	(battle.sides[1][1] as WgBattler).hp = 1
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	assert_int(World.said(events).count("wg.battle.spikes.hurt.foe")).is_equal(2)
	for index: int in [2, 3]:
		var coming: WgBattler = battle.sides[1][index]
		assert_bool(coming.on_field()).is_true()
		assert_bool(coming.hp < coming.max_hp).is_true()


func test_spikes_are_laid_whatever_the_foe_does() -> void:
	for move: StringName in [&"protect", &"dig", &"substitute"]:
		var battle := _battle(
			_party([&"spikes"], 1), [_world.make(&"plainmon", [move])], &"trainer", false
		)
		assert_array(_turn(battle)).contains(["wg.battle.spikes.foe"])
		assert_array(battle.side_effects[1]).has_size(1)
