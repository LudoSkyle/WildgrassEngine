extends GdUnitTestSuite

# Schooling (feature 33, step 6d''): a battler's form changed in battle,
# its stats, types, weight and picture that form's, its Pokémon keeping
# its own; on entering, at the end of turn, and leaving the field.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _school(level := 30, more := {"ability": &"schooling"}) -> WgPokemon:
	return _world.make(&"schoolmon", [&"splash"], level, more)


## The messages' keys, the banners ("ability schoolmon") and the forms
## ("form schoolmon 1").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.battler.pokemon.species)
		elif event.kind == &"form":
			found.append("form %s %d" % [event.battler.pokemon.species, event.battler.form])
	return found


func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


func test_a_battler_changes_form_its_pokemon_keeping_its_own() -> void:
	var battle := _world.battle([_world.make(&"plainmon")], [_school(30, {})], 1, &"wild")
	battle.start()
	var foe: WgBattler = battle.sides[1][0]
	var attack := foe.basis(&"attack")
	var hp := foe.hp
	foe.change_form(1)
	assert_int(foe.form).is_equal(1)
	assert_int(foe.basis(&"attack")).is_greater(attack)
	assert_int(foe.basis(&"speed")).is_equal(foe.pokemon.stat(&"speed"))
	assert_array(foe.types).is_equal([&"ice"])
	assert_float(foe.weight()).is_equal_approx(78.6, 0.001)
	assert_int(foe.form_data().form).is_equal(1)
	assert_int(foe.hp).is_equal(hp)
	assert_int(foe.pokemon.form).is_equal(0)
	assert_float(foe.pokemon.form_data().weight).is_equal_approx(0.3, 0.001)
	foe.picture(&"front")
	assert_int(foe.pokemon.form).is_equal(0)
	# A level's refresh keeps its form's stats.
	foe.refresh()
	assert_int(foe.basis(&"attack")).is_greater(attack)
	assert_int(foe.pokemon.form).is_equal(0)
	foe.change_form(0)
	assert_int(foe.basis(&"attack")).is_equal(attack)
	assert_array(foe.types).is_equal([&"water"])
	battle.write_back_party()
	assert_int(foe.pokemon.form).is_equal(0)
	# A Pokémon in another form enters in it.
	var formed := _school(30, {})
	formed.form = 1
	var other := _world.battle([_world.make(&"plainmon")], [formed], 1, &"wild")
	assert_int(other.sides[1][0].form).is_equal(1)
	assert_array(other.sides[1][0].types).is_equal([&"ice"])


func test_schooling_forms_a_school_on_entering_from_level_20() -> void:
	var battle := _world.battle([_world.make(&"plainmon")], [_school(20)], 1, &"wild")
	var told := _told(battle.start())
	assert_array(told.slice(2)).is_equal(
		["ability schoolmon", "form schoolmon 1", "wg.battle.schooling.wild"]
	)
	assert_int(battle.sides[1][0].form).is_equal(1)
	var young := _world.battle([_world.make(&"plainmon")], [_school(19)], 1, &"wild")
	assert_array(_told(young.start()).slice(2)).is_empty()
	assert_int(young.sides[1][0].form).is_equal(0)


func test_schooling_stops_under_a_quarter_of_its_hp_at_the_end_of_turn() -> void:
	var battle := _world.battle([_world.make(&"plainmon")], [_school()], 1, &"wild")
	battle.start()
	var foe: WgBattler = battle.sides[1][0]
	var school := BattleField.ability_of(battle, foe)
	# A quarter: still a school; nothing said.
	foe.max_hp = 100
	foe.hp = 25
	assert_array(_told_by(battle, school.on_end_turn_event.bind(battle))).is_empty()
	foe.hp -= 1
	assert_array(_told_by(battle, school.on_end_turn_event.bind(battle))).is_equal(
		["ability schoolmon", "form schoolmon 0", "wg.battle.schooling.ended.wild"]
	)
	assert_int(foe.form).is_equal(0)
	assert_array(_told_by(battle, school.on_end_turn_event.bind(battle))).is_empty()
	foe.hp = foe.max_hp
	assert_array(_told_by(battle, school.on_end_turn_event.bind(battle))).is_equal(
		["ability schoolmon", "form schoolmon 1", "wg.battle.schooling.wild"]
	)
	# Fainted: nothing.
	foe.hp = 0
	assert_array(_told_by(battle, school.on_end_turn_event.bind(battle))).is_empty()
	assert_int(foe.form).is_equal(1)


func test_schooling_ends_silently_leaving_the_field() -> void:
	var battle := _world.battle(
		[_school(), _world.make(&"plainmon")], [_world.make(&"plainmon")], 1, &"wild"
	)
	var told := _told(battle.start())
	assert_array(told).contains(["wg.battle.schooling"])
	var own: WgBattler = battle.sides[0][0]
	var other: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var school := BattleField.ability_of(battle, own)
	assert_array(_told_by(battle, school.on_switch_event.bind(battle, own, other))).is_equal(
		["form schoolmon 0"]
	)
	assert_int(own.form).is_equal(0)
	# Already in form 0, or another leaving: nothing.
	assert_array(_told_by(battle, school.on_switch_event.bind(battle, own, other))).is_empty()
	own.change_form(1)
	own.hp = 1
	assert_array(_told_by(battle, school.on_switch_event.bind(battle, foe, other))).is_empty()
	assert_int(own.form).is_equal(1)


func test_a_switch_in_battle_ends_the_school_and_brings_it_back() -> void:
	var battle := _world.battle(
		[_school(), _world.make(&"plainmon", [&"splash"])],
		[_world.make(&"plainmon", [&"splash"])],
		1,
		&"wild"
	)
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	assert_int(own.form).is_equal(1)
	battle.choose(WgBattleChoice.switch_to(1))
	var told := _told(battle.play_turn())
	assert_array(told).contains(["form schoolmon 0"])
	assert_int(own.form).is_equal(0)
	battle.choose(WgBattleChoice.switch_to(0))
	told = _told(battle.play_turn())
	assert_array(told).contains(["ability schoolmon", "form schoolmon 1", "wg.battle.schooling"])
	assert_int(own.form).is_equal(1)
