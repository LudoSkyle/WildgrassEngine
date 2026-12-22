extends GdUnitTestSuite

# The held items strengthening their holder's moves (feature 33): the type
# items, incenses and plates, Muscle Band and Wise Glasses, the orbs and
# Soul Dew, the 18 gems, Expert Belt and the item Metronome.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const TypePower := preload("res://addons/wildgrass/battle/items/type_power.gd")
const OwnEffects := preload("res://addons/wildgrass/battle/own_effects.gd")
const Gem := preload("res://addons/wildgrass/battle/items/gem.gd")

const GEMS: Array[StringName] = [
	&"fire_gem",
	&"water_gem",
	&"electric_gem",
	&"grass_gem",
	&"ice_gem",
	&"fighting_gem",
	&"poison_gem",
	&"ground_gem",
	&"flying_gem",
	&"psychic_gem",
	&"bug_gem",
	&"rock_gem",
	&"ghost_gem",
	&"dragon_gem",
	&"dark_gem",
	&"steel_gem",
	&"fairy_gem",
	&"normal_gem",
]

## The reference's type items and their types.
const EXPECTED_TYPES: Dictionary[StringName, StringName] = {
	&"sea_incense": &"water",
	&"odd_incense": &"psychic",
	&"rock_incense": &"rock",
	&"wave_incense": &"water",
	&"rose_incense": &"grass",
	&"silk_scarf": &"normal",
	&"charcoal": &"fire",
	&"mystic_water": &"water",
	&"magnet": &"electric",
	&"miracle_seed": &"grass",
	&"never_melt_ice": &"ice",
	&"black_belt": &"fighting",
	&"sharp_beak": &"flying",
	&"poison_barb": &"poison",
	&"soft_sand": &"ground",
	&"twisted_spoon": &"psychic",
	&"silver_powder": &"bug",
	&"hard_stone": &"rock",
	&"spell_tag": &"ghost",
	&"dragon_fang": &"dragon",
	&"black_glasses": &"dark",
	&"metal_coat": &"steel",
	&"fairy_feather": &"fairy",
}

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var ids: Array[StringName] = []
	ids.append_array(OwnEffects.ITEMS.keys())
	for id in ids:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(item := &"", moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"held_item": item})


## A started battle, no critical hit, the damage's random factor at 100,
## three blows for a multi-hit move, the player's Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.config.multi_hit_counts.assign([3])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## The player's held item's effect, `item` given first.
func _holding(battle: WgBattle, item: StringName) -> WgItemEffect:
	_own(battle).held_item = item
	return BattleField.item_of(battle, _own(battle))


## The move `id` played as `type`, of `category`.
func _played(type: StringName, category := WgMove.Category.PHYSICAL, id := &"tackle") -> WgMove:
	var move := _world.moves.find(id).duplicate() as WgMove
	move.type = type
	move.category = category
	return move


# --- Types, incenses, plates ---------------------------------------------------


func test_each_type_item_strengthens_its_holder_s_moves_of_its_type_by_1_2() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	for id: StringName in TypePower.TYPES:
		var effect := _holding(battle, id)
		var type := TypePower.TYPES[id]
		var other := &"fairy" if type != &"fairy" else &"normal"
		assert_float(effect.base_power_multiplier(own, foe, _played(type), 40)).is_equal(1.2)
		assert_float(effect.base_power_multiplier(own, foe, _played(other), 40)).is_equal(1.0)
		assert_float(effect.base_power_multiplier(foe, own, _played(type), 40)).is_equal(1.0)
	assert_dict(TypePower.TYPES).is_equal(EXPECTED_TYPES)


func test_each_plate_strengthens_the_type_the_config_gives_it() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	for plate: String in battle.config.plate_types:
		var effect := _holding(battle, StringName(plate))
		var type := StringName(battle.config.plate_types[plate])
		assert_float(effect.base_power_multiplier(own, foe, _played(type), 40)).is_equal(1.2)
		var other := &"fairy" if type != &"fairy" else &"normal"
		assert_float(effect.base_power_multiplier(own, foe, _played(other), 40)).is_equal(1.0)
	assert_int(battle.config.plate_types.size()).is_equal(17)
	var flame := _holding(battle, &"flame_plate")
	battle.config.plate_types.erase("flame_plate")
	assert_float(flame.base_power_multiplier(own, foe, _played(&"fire"), 40)).is_equal(1.0)
	# A plate the config gives no type leaves a typeless move as it is.
	assert_float(flame.base_power_multiplier(own, foe, _played(&""), 40)).is_equal(1.0)


func test_a_plate_strengthens_the_damage_dealt() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var ember := _world.moves.find(&"ember")
	var plain := BattleFormulas.damage(battle, own, foe, ember, false)
	_holding(battle, &"flame_plate")
	assert_int(BattleFormulas.damage(battle, own, foe, ember, false)).is_greater(plain)


# --- Categories ----------------------------------------------------------------


func test_muscle_band_and_wise_glasses_strengthen_their_category_by_1_1() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var physical := _played(&"normal", WgMove.Category.PHYSICAL)
	var special := _played(&"normal", WgMove.Category.SPECIAL)
	var band := _holding(battle, &"muscle_band")
	assert_float(band.base_power_multiplier(own, foe, physical, 40)).is_equal(1.1)
	assert_float(band.base_power_multiplier(own, foe, special, 40)).is_equal(1.0)
	assert_float(band.base_power_multiplier(foe, own, physical, 40)).is_equal(1.0)
	var glasses := _holding(battle, &"wise_glasses")
	assert_float(glasses.base_power_multiplier(own, foe, special, 40)).is_equal(1.1)
	assert_float(glasses.base_power_multiplier(own, foe, physical, 40)).is_equal(1.0)


func test_punching_glove_strengthens_the_punches_by_1_1_and_they_touch_nothing() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var punch := _world.moves.find(&"mega_punch")
	var contact := _played(&"normal")
	contact.flags.assign([&"contact"])
	assert_bool(BattleField.makes_contact(own, punch)).is_true()
	var glove := _holding(battle, &"punching_glove")
	assert_float(glove.base_power_multiplier(own, foe, punch, 80)).is_equal(1.1)
	assert_float(glove.base_power_multiplier(own, foe, contact, 40)).is_equal(1.0)
	assert_float(glove.base_power_multiplier(foe, own, punch, 80)).is_equal(1.0)
	assert_bool(BattleField.makes_contact(own, punch)).is_false()
	assert_bool(BattleField.makes_contact(own, contact)).is_true()
	assert_bool(BattleField.makes_contact(foe, punch)).is_true()
	own.ability = &"klutz"
	assert_bool(BattleField.makes_contact(own, punch)).is_true()


func test_a_mask_strengthens_every_move_of_ogerpon_only_by_1_2() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	for mask: StringName in [&"wellspring_mask", &"hearthflame_mask", &"cornerstone_mask"]:
		var effect := _holding(battle, mask)
		own.pokemon.species = &"ogerpon"
		for type: StringName in [&"grass", &"normal"]:
			assert_float(effect.base_power_multiplier(own, foe, _played(type), 40)).is_equal(1.2)
		foe.pokemon.species = &"ogerpon"
		assert_float(effect.base_power_multiplier(foe, own, _played(&"grass"), 40)).is_equal(1.0)
		own.pokemon.species = &"plainmon"
		assert_float(effect.base_power_multiplier(own, foe, _played(&"grass"), 40)).is_equal(1.0)


# --- Orbs and Soul Dew ---------------------------------------------------------


func test_an_orb_strengthens_its_two_types_for_its_one_species() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var cases := {
		&"adamant_orb": [&"dialga", &"dragon", &"steel"],
		&"lustrous_orb": [&"palkia", &"dragon", &"water"],
		&"griseous_orb": [&"giratina", &"dragon", &"ghost"],
		&"adamant_crystal": [&"dialga", &"dragon", &"steel"],
		&"lustrous_globe": [&"palkia", &"dragon", &"water"],
		&"griseous_core": [&"giratina", &"dragon", &"ghost"],
	}
	for orb: StringName in cases:
		var expected: Array = cases[orb]
		var effect := _holding(battle, orb)
		own.pokemon.species = expected[0]
		for type: StringName in expected.slice(1):
			assert_float(effect.base_power_multiplier(own, foe, _played(type), 40)).is_equal(1.2)
		assert_float(effect.base_power_multiplier(own, foe, _played(&"fire"), 40)).is_equal(1.0)
		foe.pokemon.species = expected[0]
		assert_float(effect.base_power_multiplier(foe, own, _played(&"dragon"), 40)).is_equal(1.0)
		own.pokemon.species = &"plainmon"
		assert_float(effect.base_power_multiplier(own, foe, _played(&"dragon"), 40)).is_equal(1.0)


func test_soul_dew_strengthens_latios_only_as_the_reference() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var dew := _holding(battle, &"soul_dew")
	own.pokemon.species = &"latios"
	assert_float(dew.base_power_multiplier(own, foe, _played(&"dragon"), 40)).is_equal(1.2)
	assert_float(dew.base_power_multiplier(own, foe, _played(&"psychic"), 40)).is_equal(1.2)
	own.pokemon.species = &"latias"
	assert_float(dew.base_power_multiplier(own, foe, _played(&"psychic"), 40)).is_equal(1.0)


# --- Gems ----------------------------------------------------------------------


func test_each_gem_strengthens_its_type_by_1_3_and_is_used_up() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	for gem in GEMS:
		var type := StringName(String(gem).trim_suffix("_gem"))
		var other := &"fairy" if type != &"fairy" else &"normal"
		var effect := _holding(battle, gem)
		own.kept_item = gem
		assert_float(effect.mod3_multiplier(own, foe, _played(other), 1.0)).is_equal(1.0)
		assert_str(own.held_item).is_equal(gem)
		assert_float(effect.mod3_multiplier(own, foe, _played(type), 1.0)).is_equal(1.3)
		assert_str(own.held_item).is_equal("")


func test_a_gem_is_kept_by_a_pledge_another_s_move_or_a_typeless_move() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var effect := _holding(battle, &"fire_gem")
	var pledge := _world.moves.find(&"fire_pledge")
	assert_float(effect.mod3_multiplier(own, foe, pledge, 1.0)).is_equal(1.0)
	assert_float(effect.mod3_multiplier(foe, own, _played(&"fire"), 1.0)).is_equal(1.0)
	assert_float(effect.mod3_multiplier(own, foe, _played(&""), 1.0)).is_equal(1.0)
	assert_str(own.held_item).is_equal("fire_gem")
	assert_array(battle.events).is_empty()


func test_acrobatics_doubles_with_a_gem_of_its_type_only() -> void:
	var battle := _battle([_mon(&"flying_gem", [&"acrobatics"])], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var acrobatics := _world.moves.find(&"acrobatics")
	var procedure := battle.procedures.procedure_for(acrobatics)
	assert_int(procedure.power_of(battle, own, foe, acrobatics)).is_equal(110)
	own.held_item = &"fire_gem"
	assert_int(procedure.power_of(battle, own, foe, acrobatics)).is_equal(55)


# --- Expert Belt ---------------------------------------------------------------


func test_expert_belt_strengthens_a_super_effective_blow_by_1_2() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var belt := _holding(battle, &"expert_belt")
	var tackle := _played(&"normal")
	assert_float(belt.mod3_multiplier(own, foe, tackle, 2.0)).is_equal(1.2)
	assert_float(belt.mod3_multiplier(own, foe, tackle, 4.0)).is_equal(1.2)
	assert_float(belt.mod3_multiplier(own, foe, tackle, 1.0)).is_equal(1.0)
	assert_float(belt.mod3_multiplier(own, foe, tackle, 0.5)).is_equal(1.0)
	assert_float(belt.mod3_multiplier(foe, own, tackle, 2.0)).is_equal(1.0)
	assert_str(own.held_item).is_equal("expert_belt")


# --- Metronome -----------------------------------------------------------------


func test_metronome_adds_0_1_for_each_success_of_the_move_in_a_row_2_at_most() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var tackle := _world.moves.find(&"tackle")
	var metronome := _holding(battle, &"metronome")
	assert_float(metronome.mod2_multiplier(own, foe, tackle)).is_equal(1.0)
	own.remember(tackle, 1, true)
	assert_float(metronome.mod2_multiplier(own, foe, tackle)).is_equal_approx(1.1, 0.0001)
	assert_float(metronome.mod2_multiplier(foe, own, tackle)).is_equal(1.0)
	for turn in range(2, 10):
		own.remember(tackle, turn, true)
	assert_float(metronome.mod2_multiplier(own, foe, tackle)).is_equal_approx(1.9, 0.0001)
	own.remember(tackle, 10, true)
	assert_float(metronome.mod2_multiplier(own, foe, tackle)).is_equal(2.0)
	own.remember(tackle, 11, true)
	assert_float(metronome.mod2_multiplier(own, foe, tackle)).is_equal(2.0)


func test_metronome_s_row_holds_over_a_failure_and_breaks_on_another_success() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var tackle := _world.moves.find(&"tackle")
	var growl := _world.moves.find(&"growl")
	var metronome := _holding(battle, &"metronome")
	own.remember(tackle, 1, true)
	own.remember(tackle, 2, false)
	own.remember(growl, 3, false)
	own.remember(tackle, 4, true)
	assert_float(metronome.mod2_multiplier(own, foe, tackle)).is_equal_approx(1.2, 0.0001)
	assert_float(metronome.mod2_multiplier(own, foe, growl)).is_equal(1.0)
	own.remember(growl, 5, true)
	assert_float(metronome.mod2_multiplier(own, foe, tackle)).is_equal(1.0)


func test_metronome_strengthens_every_blow_of_one_use_alike() -> void:
	var battle := _battle([_mon(&"metronome", [&"bullet_seed"])], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	foe.max_hp = 9999
	foe.hp = 9999
	var seed := _world.moves.find(&"bullet_seed")
	var first := BattleFormulas.damage(battle, own, foe, seed, false)
	var blows := _blows(_turn(battle))
	assert_array(blows).is_equal([-first, -first, -first])
	var second := BattleFormulas.damage(battle, own, foe, seed, false)
	assert_int(second).is_greater(first)
	assert_array(_blows(_turn(battle))).is_equal([-second, -second, -second])


## The foe's HP changes in `events`.
static func _blows(events: Array[WgBattleEvent]) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler.side == 1:
			found.append(event.to - event.from)
	return found
