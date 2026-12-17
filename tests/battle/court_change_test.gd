extends GdUnitTestSuite

# Court Change (design 39, batch 5): the effects on the two sides swapped,
# each taking its new side, then its words.

const World := preload("res://tests/support/battle_world.gd")
const Spikes := preload("res://addons/wildgrass/battle/effects/spikes.gd")
const ToxicSpikes := preload("res://addons/wildgrass/battle/effects/toxic_spikes.gd")
const StealthRock := preload("res://addons/wildgrass/battle/effects/stealth_rock.gd")
const StickyWeb := preload("res://addons/wildgrass/battle/effects/sticky_web.gd")
const Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
const PledgeField := preload("res://addons/wildgrass/battle/effects/pledge_field.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A trainer battle: a Plainmon knowing `own` against one knowing `foe`;
## started, the player's faster, nothing said yet.
func _battle(own: Array, foe: Array) -> WgBattle:
	var party := [_world.make(&"plainmon", own)]
	var battle := _world.battle(party, [_world.make(&"plainmon", foe)], 1, &"trainer")
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's move at `index`: what is said.
func _turn(battle: WgBattle, index := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(index)))
	events.append_array(battle.play_turn())
	return World.said(events)


## Spikes, Toxic Spikes and Reflect on the player's side; Stealth Rock,
## Sticky Web, Mist and a rainbow on the foe's.
static func _lay(battle: WgBattle) -> void:
	battle.side_effects[0].append(Spikes.new(0))
	battle.side_effects[0].append(ToxicSpikes.new(0))
	battle.side_effects[0].append(Wall.new(battle, &"reflect", 0, 5))
	battle.side_effects[1].append(StealthRock.new(1))
	battle.side_effects[1].append(StickyWeb.new(1))
	battle.side_effects[1].append(Mist.new(battle, 1))
	battle.side_effects[1].append(PledgeField.new(&"rainbow", 1))


func test_it_swaps_the_effects_on_the_two_sides_each_taking_its_new_one() -> void:
	var battle := _battle([&"court_change"], [&"splash"])
	_lay(battle)
	var said := _turn(battle)
	assert_int(said.find("wg.battle.court_change")).is_greater(said.find("wg.battle.used"))
	for side in 2:
		var names: Array[StringName] = []
		for effect: WgBattleEffect in battle.side_effects[side]:
			names.append(effect.name)
			assert_int(effect.get(&"side")).override_failure_message(effect.name).is_equal(side)
		var expected: Array[StringName] = [&"stealth_rock", &"sticky_web", &"mist", &"rainbow"]
		if side == 1:
			expected = [&"spikes", &"toxic_spikes", &"reflect"]
		assert_array(names).contains_exactly(expected)
	# The foe's, with its words; nothing on either side, still said.
	battle = _battle([&"splash"], [&"court_change"])
	said = _turn(battle)
	assert_array(said).contains(["wg.battle.court_change.foe"])
	assert_array(battle.side_effects[0]).is_empty()
	assert_array(battle.side_effects[1]).is_empty()


func test_each_effect_swapped_guards_and_speaks_for_its_new_side() -> void:
	var battle := _battle([&"court_change", &"rapid_spin", &"tackle"], [&"sand_attack"])
	_lay(battle)
	var said := _turn(battle)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	# Mist, the foe's, now guards the player's.
	assert_array(said).contains(["wg.battle.mist.protected"])
	assert_int(own.stages[&"accuracy"]).is_equal(0)
	# Reflect, the player's, now guards the foe's.
	var reflect: WgBattleEffect = battle.side_effects[1][2]
	var tackle := _world.moves.find(&"tackle")
	assert_float(reflect.mod1_multiplier(own, foe, tackle, false)).is_less(1.0)
	assert_float(reflect.mod1_multiplier(foe, own, tackle, false)).is_equal(1.0)
	# Stealth Rock, the foe's, taken off the player's side with its words.
	said = _turn(battle, 1)
	assert_array(said).contains(["wg.battle.stealth_rock.gone"])
	assert_array(said).not_contains(["wg.battle.stealth_rock.gone.foe"])
