extends GdUnitTestSuite

# Pickup (design 41, batch 41): an item found as a battle is won
# (`pick_up()` of `battle_items.gd`).

const World := preload("res://tests/support/battle_world.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const PickupItems := preload("res://addons/wildgrass/battle/pickup_items.gd")
const BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.name = "Potion"
	_world.items.register(potion)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", item := &"", moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability, "held_item": item})


func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## A table of eleven rows "r<row>c<column>".
static func _grid() -> Array:
	var rows: Array = []
	for row in 11:
		var items: Array = []
		for column in 10:
			items.append("r%dc%d" % [row, column])
		rows.append(items)
	return rows


func test_pickup_reads_its_level_s_row_and_a_column_drawn() -> void:
	var battle := _battle([_mon(&"pickup")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	battle.config.pickup_items = {"common": _grid()}
	var limits := PickupItems.INDEX_LIMITS
	var rolled := {}
	for draw in 2000:
		var level: int = [1, 5, 6, 50, 55, 100][draw % 6]
		own.level = level
		var probe := RandomNumberGenerator.new()
		probe.seed = battle.random.seed
		probe.state = battle.random.state
		var roll := probe.randi_range(0, 99)
		rolled[roll] = true
		var column := 0
		while roll >= limits[column]:
			column += 1
		var row := roundi((level - 1.0) / 100.0 * 10.0)
		assert_str(Items.picked_up(battle, own)).is_equal("r%dc%d" % [row, column])
	for limit: int in limits.slice(0, 9):
		assert_bool(rolled.has(limit)).is_true()


func test_pickup_s_column_limits() -> void:
	assert_array(PickupItems.INDEX_LIMITS).is_equal([30, 40, 50, 60, 70, 80, 88, 94, 99, 100])


func test_pickup_reads_its_place_s_table() -> void:
	var battle := _battle([_mon(&"pickup")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.level = 1
	var cases := {"grass": "grass", "cave": "cave", "water": "water", "shallow_water": "water"}
	cases.merge({"": "common", "desert": "common"})
	for place: String in cases:
		battle.setup.place = StringName(place)
		var found := Items.picked_up(battle, own)
		assert_bool(StringName(found) in PickupItems.TABLES[cases[place]][0]).is_true()
	battle.setup.place = &"grass"
	battle.config.pickup_items = {
		"grass": [["mine", "mine", "mine", "mine", "mine", "mine", "mine", "mine", "mine", "mine"]]
	}
	assert_str(Items.picked_up(battle, own)).is_equal("mine")


func test_pickup_finds_one_in_ten_on_an_empty_hand() -> void:
	var battle := _battle([_mon(&"pickup"), _mon(&"pickup", &"potion"), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var found := 0
	for draw in 300:
		own.kept_item = &""
		var probe := RandomNumberGenerator.new()
		probe.seed = battle.random.seed
		probe.state = battle.random.state
		var hit := probe.randi_range(0, 99) < 10
		Items.pick_up(battle)
		assert_bool(own.kept_item.is_empty()).is_equal(not hit)
		found += 1 if hit else 0
	assert_int(found).is_greater(0)
	assert_str(battle.sides[0][1].kept_item).is_equal("potion")
	assert_str(battle.sides[0][2].kept_item).is_empty()


func test_pickup_comes_with_a_battle_won_only() -> void:
	var battle := _battle([_mon(&"pickup", &"", [&"tackle"])], [_mon()])
	battle.config.pickup_items = {
		"common": [["mine", "mine", "mine", "mine", "mine", "mine", "mine", "mine", "mine", "mine"]]
	}
	var own: WgBattler = battle.sides[0][0]
	own.level = 1
	var won := false
	for draw in 200:
		own.kept_item = &""
		for how: StringName in [&"lost", &"fled", &"caught"]:
			BattleEnd.finish(battle, how)
			assert_str(own.kept_item).is_empty()
		BattleEnd.finish(battle, &"won")
		won = won or own.kept_item == &"mine"
	assert_bool(won).is_true()
