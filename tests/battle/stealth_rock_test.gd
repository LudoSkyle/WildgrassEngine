extends GdUnitTestSuite

# Stealth Rock (design 39, batch 5): pointed stones on the foes' side,
# hurting who comes in by how hard Rock hits it.

const World := preload("res://tests/support/battle_world.gd")
const StealthRock := preload("res://addons/wildgrass/battle/effects/stealth_rock.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# The main games' Rock, for these tests.
	var rock: WgType = _world.types.find(&"rock")
	(
		rock
		. damage
		. assign(
			{
				&"fire": 2.0,
				&"ice": 2.0,
				&"flying": 2.0,
				&"bug": 2.0,
				&"fighting": 0.5,
				&"ground": 0.5,
				&"steel": 0.5,
			}
		)
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## `count` Plainmons knowing `moves` (with `more`).
func _party(moves: Array, count: int, more := {}) -> Array:
	var party := []
	for _index in count:
		party.append(_world.make(&"plainmon", moves, 50, more))
	return party


## A battle of `kind`: the player's `own` against `foe`; started, the
## player's faster unless `own_first` is false, nothing said yet.
func _battle(own: Array, foe: Array, kind := &"trainer", own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1 if own_first else -1
	battle.events.clear()
	return battle


## A turn, the player's first move used unless forced: what is said.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


## Stealth Rock on `side`.
static func _lay(battle: WgBattle, side: int) -> void:
	battle.side_effects[side].append(StealthRock.new(side))


## The player's first switches to its second: the HP it lost, and what is said.
static func _switched_in(battle: WgBattle) -> Array:
	var coming: WgBattler = battle.sides[0][1]
	var hp := coming.hp
	battle.choose(WgBattleChoice.switch_to(1))
	var said := World.said(battle.play_turn())
	return [hp - coming.hp, said]


## The player's Plainmon, then `species` with `more`, against a Plainmon;
## the stones on the player's side.
func _coming(species: StringName, more := {}) -> WgBattle:
	var own := [_world.make(&"plainmon", [&"splash"]), _world.make(species, [&"splash"], 50, more)]
	var battle := _battle(own, _party([&"splash"], 1))
	_lay(battle, 0)
	return battle


func test_stealth_rock_is_laid_once_on_the_foes_side() -> void:
	var battle := _battle(_party([&"stealth_rock"], 1), _party([&"splash"], 1))
	assert_array(_turn(battle)).contains(["wg.battle.stealth_rock.foe"])
	assert_array(battle.side_effects[1]).has_size(1)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.stealth_rock.foe"])
	assert_array(battle.side_effects[1]).has_size(1)
	assert_array(battle.side_effects[0]).is_empty()
	# The foe's, on the player's side.
	battle = _battle(_party([&"splash"], 1), _party([&"stealth_rock"], 1))
	assert_array(_turn(battle)).contains(["wg.battle.stealth_rock"])
	assert_array(battle.side_effects[0]).has_size(1)
	assert_array(battle.side_effects[1]).is_empty()


func test_stealth_rock_is_laid_whatever_the_foe_does() -> void:
	for move: StringName in [&"protect", &"dig", &"substitute"]:
		var battle := _battle(
			_party([&"stealth_rock"], 1), [_world.make(&"plainmon", [move])], &"trainer", false
		)
		assert_array(_turn(battle)).contains(["wg.battle.stealth_rock.foe"])
		assert_array(battle.side_effects[1]).has_size(1)


func test_one_coming_in_loses_an_eighth_times_how_hard_rock_hits_it() -> void:
	# Its types: the eighth's factor.
	var cases: Array[Array] = [
		[[&"normal"], 1.0],
		[[&"steel"], 0.5],
		[[&"steel", &"ground"], 0.25],
		[[&"fire"], 2.0],
		[[&"fire", &"flying"], 4.0],
	]
	for case in cases:
		var battle := _coming(&"plainmon")
		var coming: WgBattler = battle.sides[0][1]
		coming.types.assign(case[0])
		var hurt := _switched_in(battle)
		var lost := floori(coming.max_hp * (case[1] as float) / 8.0)
		assert_int(hurt[0]).override_failure_message(str(case)).is_equal(lost)
		var said: Array = hurt[1]
		assert_int(said.find("wg.battle.stealth_rock.hurt")).is_greater(said.find("hp plainmon"))
	# At least 1.
	var battle := _coming(&"plainmon")
	(battle.sides[0][1] as WgBattler).max_hp = 5
	(battle.sides[0][1] as WgBattler).hp = 5
	assert_int(_switched_in(battle)[0]).is_equal(1)


func test_off_the_ground_too_but_not_with_magic_guard_or_heavy_duty_boots() -> void:
	var battle := _coming(&"birdmon")
	var coming: WgBattler = battle.sides[0][1]
	@warning_ignore("integer_division")
	assert_int(_switched_in(battle)[0]).is_equal(coming.max_hp / 4)
	for more: Dictionary in [{"ability": &"magic_guard"}, {"held_item": &"heavy_duty_boots"}]:
		battle = _coming(&"plainmon", more)
		var hurt := _switched_in(battle)
		assert_int(hurt[0]).is_equal(0)
		assert_array(hurt[1]).not_contains(["wg.battle.stealth_rock.hurt"])


func test_only_one_coming_in_on_their_side_is_hurt_a_trainer_s_too() -> void:
	var battle := _battle(_party([&"splash"], 2), _party([&"splash"], 1))
	_lay(battle, 1)
	assert_int(_switched_in(battle)[0]).is_equal(0)
	var foes := _party([&"splash"], 2)
	battle = _battle(_party([&"tackle"], 1), foes)
	(battle.sides[1][0] as WgBattler).hp = 1
	_lay(battle, 1)
	assert_array(_turn(battle)).contains(["wg.battle.stealth_rock.hurt.foe"])
	var next: WgBattler = battle.sides[1][1]
	assert_int(next.hp).is_less(next.max_hp)


func test_emergency_exit_brought_to_half_as_it_comes_in_leaves_at_once() -> void:
	var own := [
		_world.make(&"plainmon", [&"splash"]),
		_world.make(&"plainmon", [&"splash"], 50, {"ability": &"emergency_exit"}),
		_world.make(&"plainmon", [&"splash"]),
	]
	var battle := _battle(own, _party([&"growl"], 1), &"trainer", false)
	_lay(battle, 0)
	var holder: WgBattler = battle.sides[0][1]
	@warning_ignore("integer_division")
	holder.hp = holder.max_hp / 2 + holder.max_hp / 8
	var said: Array = _switched_in(battle)[1]
	assert_int(said.find("ability plainmon")).is_greater(said.find("wg.battle.stealth_rock.hurt"))
	assert_array(said).not_contains(["wg.battle.used.foe"])
	assert_str(String(battle.needs()["kind"])).is_equal("replace")
