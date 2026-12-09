extends GdUnitTestSuite

# A double battle played on the battle screen (feature 33, step 8): the
# two wild foes sliding in together, each place where the reference puts
# it, each of the player's Pokémon choosing in turn, Cancel taking back the
# one before's, the targets in the box, the party refusing both on the
# field. The logic: double_battle_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World
## What each menu, move and target chosen showed: `[phase, prompt, index]`.
var _picks: Array = []
## The places shown as the player's two were sent out.
var _places := {}
## The targets' labels, and whether dimmed, when one was chosen.
var _grid: Array = []


func before_test() -> void:
	_picks.clear()
	_places.clear()
	_grid.clear()
	_world = World.new(self)
	var pound := WgMove.new()
	pound.id = &"pound"
	pound.name = "Pound"
	pound.type = &"normal"
	pound.category = WgMove.Category.PHYSICAL
	pound.power = 40
	pound.accuracy = 0
	pound.pp = 10
	pound.target = &"adjacent_pokemon"
	_world.moves.register(pound)
	_world.opened = _watch


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Records what the screen shows as the player picks and as their two come.
func _watch(screen: WgBattleScreen) -> void:
	screen.picked.connect(
		func(index: int) -> void:
			var prompt := screen.get_node(screen.prompt) as Label
			_picks.append([screen.phase, prompt.text if screen.phase == &"menu" else "", index])
			if screen.phase == &"targets":
				for path in screen.target_labels:
					var label := screen.get_node(path) as Label
					_grid.append([label.text, label.modulate.a < 1.0])
	)
	screen.said.connect(
		func(text: String) -> void:
			if not text.begins_with("Go!") and not text.begins_with("A wild"):
				return
			_places[text.left(4)] = screen.clock
			for slot in 4:
				_places["%s %d" % [text.left(4), slot]] = [
					screen._picture(slot).visible,
					screen._picture(slot).position,
					screen._bar(slot).visible,
					screen._bar(slot).position
				]
	)


func _double(foes: Array) -> WgBattle:
	var battle := _world.battle(_world.party.all(), foes)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	return battle


func _party(count := 2) -> void:
	var members := [
		_world.make(&"plainmon", [&"pound"], 100),
		_world.make(&"aquamon", [&"pound"], 100),
		_world.make(&"leafmon", [&"pound"], 100)
	]
	_world.add_party(members.slice(0, count))


func _foes() -> Array:
	return [_world.make(&"flamon", [&"tackle"], 2), _world.make(&"birdmon", [&"tackle"], 2)]


func test_both_wild_foes_slide_in_together_each_place_the_reference_s() -> void:
	_party()
	# Plainmon: FIGHT, Pound, the first foe; Aquamon: FIGHT, Pound, the
	# second.
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"]
	)
	var battle := _double(_foes())
	var screen_places: Array[Vector2] = []
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(_world.heard.slice(0, 2)).is_equal(
		["A wild Flamon and Birdmon appeared!", "Go! Plainmon and Aquamon!"]
	)
	var screen := WgBattleScreen.new()
	screen_places.assign(screen.double_anchors)
	var bars: Array[Vector2] = []
	bars.assign(screen.double_bars)
	screen.free()
	# The two foes came in together: both shown as the first words are
	# said, in one slide's time.
	assert_float(_places["A wi"]).is_less(WgBattleScreen.INTRO_SLIDE * 1.5)
	for slot: int in [1, 3]:
		assert_array(_places["A wi %d" % slot]).is_equal(
			[true, screen_places[slot], true, bars[slot]]
		)
	for slot: int in [0, 2]:
		assert_bool(_places["A wi %d" % slot][0]).is_false()
		assert_array(_places["Go!  %d" % slot]).is_equal(
			[true, screen_places[slot], true, bars[slot]]
		)
	assert_array(_world.fake_audio.played.slice(0, 5)).is_equal(
		["play battle_start", "memorize", "play wild_battle", "cry flamon", "cry birdmon"]
	)
	assert_array(_world.heard).contains(["The wild Flamon fainted!", "The wild Birdmon fainted!"])


func test_each_chooses_in_turn_cancel_takes_back_the_one_before_s() -> void:
	_party()
	# Plainmon chooses; Aquamon's menu: Cancel, Plainmon chooses again,
	# then Aquamon.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_cancel"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_right", "ui_accept"])
	assert_str(await _world.play(_double(_foes()))).is_equal("won")
	var menus := _picks.filter(func(pick: Array) -> bool: return pick[0] == &"menu")
	assert_array(menus).is_equal(
		[
			[&"menu", "What will Plainmon do?", 0],
			[&"menu", "What will Aquamon do?", -1],
			[&"menu", "What will Plainmon do?", 0],
			[&"menu", "What will Aquamon do?", 0]
		]
	)
	assert_array(_world.fake_audio.played).contains(["play cancel"])


func test_the_targets_in_the_box_those_out_of_reach_dimmed_the_buzzer() -> void:
	_party()
	# Plainmon: FIGHT, Pound; on the first foe, down to itself: refused;
	# right, down: its partner. Aquamon: FIGHT, Pound, the first foe.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_down", "ui_right", "ui_down", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	# Then each on the foe left.
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept"])
	var battle := _double(_foes())
	assert_str(await _world.play(battle)).is_equal("won")
	assert_array(_grid.slice(0, 4)).is_equal(
		[["Flamon", false], ["Birdmon", false], ["Plainmon", true], ["Aquamon", false]]
	)
	var targets := _picks.filter(func(pick: Array) -> bool: return pick[0] == &"targets")
	# The second turn, the first foe fallen: on the second, the first it may
	# hit.
	assert_array(targets.map(func(pick: Array) -> int: return pick[2])).is_equal([3, 0, 1, 1])
	assert_array(_world.fake_audio.played).contains(["play buzzer"])
	assert_array(_world.heard).contains(["Plainmon used Pound!"])
	assert_int(battle.sides[0][1].hp).is_less(battle.sides[0][1].max_hp)


func test_the_party_refuses_each_one_on_the_field() -> void:
	_party(3)
	# POKÉMON; Aquamon, out: Switch, refused; back to the menu; then each
	# fights.
	_world.inputs.assign(
		["ui_down", "ui_accept", "ui_right", "ui_accept", "ui_accept", "ui_accept", "ui_cancel"]
	)
	_world.inputs.append_array(["ui_up", "ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_right", "ui_accept"])
	assert_str(await _world.play(_double(_foes()))).is_equal("won")
	assert_array(_world.boxed).contains(["Aquamon is already in battle!"])


func test_a_wild_double_from_an_encounter_with_another_both_seen() -> void:
	_party()
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"]
	)
	var found := {
		"species": &"flamon",
		"level": 2,
		"nature": &"hardy",
		"others": [{"species": &"birdmon", "level": 2, "nature": &"hardy"}]
	}
	var result := await _world.run(
		func() -> StringName: return await _world.battles.start_wild(found)
	)
	assert_str(result).is_equal("won")
	assert_str(_world.heard[0]).is_equal("A wild Flamon and Birdmon appeared!")
	assert_array([_world.pokedex.is_seen(&"flamon"), _world.pokedex.is_seen(&"birdmon")]).is_equal(
		[true, true]
	)


func test_an_item_from_the_bag_is_the_choosing_one_s_then_the_other_s_menu() -> void:
	_party()
	var item := WgItem.new()
	item.id = &"x_attack"
	item.kind = &"stat_boost"
	item.name = "X Attack"
	item.pocket = &"items"
	item.battle_usable = true
	item.consumed = true
	item.data = {"stat": &"attack", "count": 2}
	_world.items.register(item)
	_world.bag.add(&"x_attack", 2)
	_world.bag.config().battle_pockets.assign(["items"])
	# Each: BAG, the X Attack; then each fights.
	_world.inputs.assign(["ui_right", "ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_left", "ui_accept", "ui_accept", "ui_accept"])
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_right", "ui_accept"])
	var battle := _double(_foes())
	assert_str(await _world.play(battle)).is_equal("won")
	var menus := _picks.filter(func(pick: Array) -> bool: return pick[0] == &"menu")
	assert_array(menus.slice(0, 2)).is_equal(
		[[&"menu", "What will Plainmon do?", 1], [&"menu", "What will Aquamon do?", 1]]
	)
	(
		assert_array([battle.sides[0][0].stages[&"attack"], battle.sides[0][1].stages[&"attack"]])
		. is_equal([2, 2])
	)
	assert_int(_world.bag.count(&"x_attack")).is_equal(0)
