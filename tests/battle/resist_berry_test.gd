extends GdUnitTestSuite

# The berries weakening a blow (held items, batch 1): Occa to Babiri,
# Roseli and Chilan Berry (`resist_berry.gd`).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const ResistBerry := preload("res://addons/wildgrass/battle/items/resist_berry.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

## The reference's berries and the type of blow each weakens.
const TYPES: Dictionary[StringName, StringName] = {
	&"occa_berry": &"fire",
	&"passho_berry": &"water",
	&"wacan_berry": &"electric",
	&"rindo_berry": &"grass",
	&"yache_berry": &"ice",
	&"chople_berry": &"fighting",
	&"kebia_berry": &"poison",
	&"shuca_berry": &"ground",
	&"coba_berry": &"flying",
	&"payapa_berry": &"psychic",
	&"tanga_berry": &"bug",
	&"charti_berry": &"rock",
	&"kasib_berry": &"ghost",
	&"haban_berry": &"dragon",
	&"colbur_berry": &"dark",
	&"babiri_berry": &"steel",
	&"roseli_berry": &"fairy",
	&"chilan_berry": &"normal",
}

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in TYPES:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		item.data = {"berry": {}}
		_world.items.register(item)


func after_test() -> void:
	_world.cleanup()


## A wild battle: the player's Pokémon (`species`, knowing `moves`,
## faster), the foe (`foe_species`) holding `berry` with `ability`;
## no critical hit, the random factor at 100; started, nothing said yet.
func _battle(
	berry: StringName,
	ability := &"",
	moves: Array = [&"splash"],
	foe_species := &"plainmon",
	own_ability := &""
) -> WgBattle:
	var own := _world.make(&"plainmon", moves, 50, {"ability": own_ability})
	var foe := _world.make(foe_species, [&"splash"], 50, {"held_item": berry, "ability": ability})
	var battle := _world.battle([own], [foe], 1)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _turn(battle: WgBattle) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return events


## The messages' keys and the HP changes ("hp 1 -12").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"hp":
			found.append("hp %d %d" % [event.battler.side, event.to - event.from])
	return found


## The move Tackle played as `type`.
func _played(type: StringName) -> WgMove:
	var move := _world.moves.find(&"tackle").duplicate() as WgMove
	move.type = type
	return move


func test_each_berry_halves_a_super_effective_blow_of_its_type_then_is_used_up() -> void:
	for id: StringName in TYPES:
		var battle := _battle(id)
		var foe := _foe(battle)
		var effect := BattleField.item_of(battle, foe)
		assert_float(effect.mod3_multiplier(_own(battle), foe, _played(TYPES[id]), 2.0)).is_equal(
			0.5
		)
		assert_str(foe.held_item).is_equal("")
		assert_bool(foe.ate_berry).is_true()
	assert_dict(ResistBerry.TYPES).is_equal(TYPES)


func test_a_berry_is_kept_for_a_blow_not_super_effective_another_type_or_another_target() -> void:
	var battle := _battle(&"occa_berry")
	var own := _own(battle)
	var foe := _foe(battle)
	var effect := BattleField.item_of(battle, foe)
	assert_float(effect.mod3_multiplier(own, foe, _played(&"fire"), 1.0)).is_equal(1.0)
	assert_float(effect.mod3_multiplier(own, foe, _played(&"fire"), 0.5)).is_equal(1.0)
	assert_float(effect.mod3_multiplier(own, foe, _played(&"water"), 2.0)).is_equal(1.0)
	assert_float(effect.mod3_multiplier(foe, own, _played(&"fire"), 2.0)).is_equal(1.0)
	assert_str(foe.held_item).is_equal("occa_berry")
	assert_array(battle.events).is_empty()


func test_chilan_berry_halves_any_normal_blow() -> void:
	var battle := _battle(&"chilan_berry")
	var foe := _foe(battle)
	var effect := BattleField.item_of(battle, foe)
	assert_float(effect.mod3_multiplier(_own(battle), foe, _played(&"fire"), 1.0)).is_equal(1.0)
	assert_float(effect.mod3_multiplier(_own(battle), foe, _played(&"normal"), 1.0)).is_equal(0.5)
	assert_str(foe.held_item).is_equal("")


func test_ripen_quarters_the_blow_and_a_foe_with_unnerve_keeps_the_berry() -> void:
	var battle := _battle(&"occa_berry", &"ripen")
	var foe := _foe(battle)
	var effect := BattleField.item_of(battle, foe)
	assert_float(effect.mod3_multiplier(_own(battle), foe, _played(&"fire"), 2.0)).is_equal(0.25)
	for ability: StringName in [&"unnerve", &"as_one"]:
		battle = _battle(&"occa_berry", &"", [&"splash"], &"plainmon", ability)
		foe = _foe(battle)
		effect = BattleField.item_of(battle, foe)
		assert_float(effect.mod3_multiplier(_own(battle), foe, _played(&"fire"), 2.0)).is_equal(1.0)
		assert_str(foe.held_item).is_equal("occa_berry")


func test_the_berry_s_words_come_before_the_hp_fall_of_half_the_damage() -> void:
	var battle := _battle(&"", &"", [&"water_gun"], &"flamon")
	var own := _own(battle)
	var foe := _foe(battle)
	var plain := BattleFormulas.damage(battle, own, foe, _world.moves.find(&"water_gun"), false)
	foe.held_item = &"passho_berry"
	var told := _told(_turn(battle))
	var said := told.find("wg.battle.berry_weakened.wild")
	assert_int(said).is_greater(-1)
	assert_int(told.find("hp 1 %d" % -floori(plain * 0.5))).is_greater(said)
	assert_str(foe.held_item).is_equal("")


func test_a_substitute_taking_the_blow_eats_the_berry_all_the_same() -> void:
	var battle := _battle(&"passho_berry", &"", [&"water_gun"], &"flamon")
	var foe := _foe(battle)
	foe.add_effect(Substitute.new(battle, foe))
	var told := _told(_turn(battle))
	assert_array(told).contains(["wg.battle.berry_weakened.wild"])
	assert_str(foe.held_item).is_equal("")


func test_eaten_through_pluck_or_brought_back_by_harvest_it_does_nothing() -> void:
	var battle := _battle(&"occa_berry")
	var foe := _foe(battle)
	Items.eat(battle, foe, BattleBag.item_of(battle, &"occa_berry"))
	assert_bool(foe.ate_berry).is_true()
	assert_array(battle.events).is_empty()
	foe.ate_berry = false
	BattleField.item_of(battle, foe).harvested(battle)
	assert_str(foe.held_item).is_equal("occa_berry")
	assert_bool(foe.ate_berry).is_false()
