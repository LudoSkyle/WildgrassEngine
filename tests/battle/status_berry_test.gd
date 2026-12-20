extends GdUnitTestSuite

# The berries curing a status (held items, batch 2): Cheri, Chesto, Pecha,
# Rawst, Aspear, Lum, with Persim (`cure_berry.gd`); Unnerve on every
# berry (`berry.gd`), Leppa Berry's too; Rest and Chesto Berry.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## Each berry and what it cures, as Studio's data says.
const CURES: Dictionary[StringName, Array] = {
	&"cheri_berry": [&"paralysis"],
	&"chesto_berry": [&"sleep"],
	&"pecha_berry": [&"poison", &"toxic"],
	&"rawst_berry": [&"burn"],
	&"aspear_berry": [&"freeze"],
	&"persim_berry": [&"confusion"],
	&"lum_berry": [&"poison", &"paralysis", &"burn", &"sleep", &"freeze", &"confusion", &"toxic"],
}

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in CURES:
		var item := WgItem.new()
		item.id = id
		item.kind = &"heal"
		item.name = String(id).capitalize()
		item.data = {"berry": {}, "statuses": CURES[id]}
		_world.items.register(item)
	var leppa := WgItem.new()
	leppa.id = &"leppa_berry"
	leppa.kind = &"pp"
	leppa.name = "Leppa Berry"
	leppa.data = {"berry": {}, "pp": 10}
	_world.items.register(leppa)


func after_test() -> void:
	_world.cleanup()


## A wild battle: the player's Pokémon holding `berry`, knowing `moves`;
## the foe with `ability`; started, nothing said yet.
func _battle(berry: StringName, ability := &"", moves: Array = [&"splash"]) -> WgBattle:
	var own := _world.make(&"plainmon", moves, 50, {"held_item": berry})
	var foe := _world.make(&"plainmon", [&"splash"], 50, {"ability": ability})
	var battle := _world.battle([own], [foe], 1)
	battle.start()
	battle.events.clear()
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## `status` given to the player's Pokémon by the foe's Thunder Wave.
func _given(battle: WgBattle, status: StringName) -> void:
	BattleStatuses.give_status(
		battle, _own(battle), status, _foe(battle), _world.moves.find(&"thunder_wave")
	)


func test_each_berry_cures_its_status_as_it_comes_then_is_used_up() -> void:
	for berry: StringName in CURES:
		for status: StringName in CURES[berry]:
			var battle := _battle(berry)
			var own := _own(battle)
			_given(battle, status)
			assert_str(own.status).override_failure_message("%s %s" % [berry, status]).is_empty()
			assert_object(own.effect(&"confusion")).is_null()
			assert_str(own.held_item).is_empty()
			assert_str(own.kept_item).is_empty()
			assert_bool(own.ate_berry).is_true()


func test_a_berry_is_kept_for_a_status_it_does_not_cure() -> void:
	var battle := _battle(&"cheri_berry")
	_given(battle, &"burn")
	assert_str(_own(battle).status).is_equal("burn")
	assert_str(_own(battle).held_item).is_equal("cheri_berry")


func test_lum_berry_cures_a_status_and_confusion_together() -> void:
	var battle := _battle(&"lum_berry")
	var own := _own(battle)
	own.held_item = &""
	BattleStatuses.give_status(battle, own, &"confusion", own)
	own.held_item = &"lum_berry"
	_given(battle, &"paralysis")
	assert_str(own.status).is_empty()
	assert_object(own.effect(&"confusion")).is_null()
	assert_array(World.keys(battle.events)).contains(["wg.battle.snapped_out"])


func test_lum_berry_given_a_status_by_no_move_is_eaten_for_nothing_as_the_reference() -> void:
	var battle := _battle(&"lum_berry")
	var own := _own(battle)
	BattleStatuses.give_status(battle, own, &"toxic")
	assert_str(own.status).is_equal("toxic")
	assert_str(own.held_item).is_empty()
	assert_bool(own.ate_berry).is_true()
	battle = _battle(&"lum_berry")
	BattleStatuses.give_status(
		battle, _own(battle), &"burn", null, _world.moves.find(&"thunder_wave")
	)
	assert_str(_own(battle).status).is_equal("burn")
	assert_str(_own(battle).held_item).is_empty()
	battle = _battle(&"lum_berry")
	BattleStatuses.give_status(battle, _own(battle), &"burn", _foe(battle))
	assert_str(_own(battle).status).is_equal("burn")
	battle = _battle(&"pecha_berry")
	BattleStatuses.give_status(battle, _own(battle), &"toxic")
	assert_str(_own(battle).status).is_empty()


func test_a_foe_with_unnerve_or_as_one_keeps_each_berry_uneaten() -> void:
	for ability: StringName in [&"unnerve", &"as_one"]:
		for berry: StringName in [&"cheri_berry", &"lum_berry", &"persim_berry"]:
			var battle := _battle(berry, ability)
			_given(battle, &"confusion" if berry == &"persim_berry" else &"paralysis")
			assert_str(_own(battle).held_item).is_equal(berry)
		var leppa := _battle(&"leppa_berry", ability)
		_own(leppa).moves[0].pp = 0
		BattleField.item_of(leppa, _own(leppa)).on_end_turn_event(leppa)
		assert_int(_own(leppa).moves[0].pp).is_equal(0)
		assert_str(_own(leppa).held_item).is_equal("leppa_berry")


func test_an_unnerving_foe_fainted_lets_it_be_eaten() -> void:
	var battle := _battle(&"cheri_berry", &"unnerve")
	_foe(battle).hp = 0
	_given(battle, &"paralysis")
	assert_str(_own(battle).held_item).is_empty()


func test_rest_makes_a_holder_of_chesto_berry_eat_it_and_wake_up() -> void:
	var battle := _battle(&"chesto_berry", &"", [&"rest"])
	var own := _own(battle)
	own.hp = 10
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(own.hp).is_equal(own.max_hp)
	assert_str(own.status).is_empty()
	assert_str(own.held_item).is_empty()


func test_rest_leaves_lum_berry_held_and_its_holder_asleep_as_the_reference() -> void:
	var battle := _battle(&"lum_berry", &"", [&"rest"])
	var own := _own(battle)
	own.hp = 10
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_str(own.status).is_equal("sleep")
	assert_str(own.held_item).is_equal("lum_berry")


func test_harvest_brings_cheri_berry_back_on_a_confused_and_paralyzed_holder() -> void:
	var battle := _battle(&"cheri_berry")
	var own := _own(battle)
	own.held_item = &""
	BattleStatuses.give_status(battle, own, &"confusion", own)
	BattleStatuses.give_status(battle, own, &"paralysis", own)
	own.held_item = &"cheri_berry"
	BattleField.item_of(battle, own).harvested(battle)
	assert_str(own.status).is_empty()
	assert_str(own.held_item).is_empty()
	assert_object(own.effect(&"confusion")).is_not_null()


func test_harvest_keeps_a_berry_with_nothing_it_cures() -> void:
	var battle := _battle(&"cheri_berry")
	var own := _own(battle)
	BattleField.item_of(battle, own).harvested(battle)
	assert_str(own.held_item).is_equal("cheri_berry")
	BattleStatuses.give_status(battle, own, &"confusion", own)
	BattleField.item_of(battle, own).harvested(battle)
	assert_str(own.held_item).is_equal("cheri_berry")
