extends GdUnitTestSuite

# The held items a blow reads (feature 33, step 6fa): `mod2_multiplier`,
# `use_up()`, Life Orb, the Choice items and Assault Vest, Wide Lens, Sea
# Incense and Sharp Beak, Electric Gem, Focus Sash, Rocky Helmet.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const LifeOrb := preload("res://addons/wildgrass/battle/items/life_orb.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [
		&"life_orb",
		&"choice_band",
		&"choice_specs",
		&"choice_scarf",
		&"assault_vest",
		&"wide_lens",
		&"sea_incense",
		&"sharp_beak",
		&"electric_gem",
		&"focus_sash",
		&"rocky_helmet",
		&"leftovers",
	]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Pokémon of `species` with `ability`, knowing `moves`, holding `item`.
func _mon(
	item := &"", moves: Array = [&"splash"], ability := &"", species := &"plainmon", level := 50
) -> WgPokemon:
	return _world.make(species, moves, level, {"ability": ability, "held_item": item})


## A started battle, no critical hit, the damage's random factor at 100,
## three blows for a multi-hit move, the player's Pokémon faster.
func _battle(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.config.multi_hit_counts.assign([3])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's first move chosen: its events.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## The messages' keys, the banners ("item 0 life_orb": the player's side)
## and the HP changes ("hp 0 -12").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"item", &"ability"]:
			found.append("%s %d %s" % [event.kind, event.battler.side, event.what])
		elif event.kind == &"hp":
			found.append("hp %d %d" % [event.battler.side, event.to - event.from])
	return found


## The first event said with `key`.
static func _said(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


# --- use_up() and mod2_multiplier --------------------------------------------


func test_use_up_empties_the_item_and_its_own_kept_one() -> void:
	var battle := _battle([_mon(&"leftovers")], [_mon()])
	var own := _own(battle)
	Items.use_up(battle, own)
	assert_str(own.held_item).is_equal("")
	assert_str(own.kept_item).is_equal("")


func test_use_up_of_an_item_given_in_battle_keeps_its_own() -> void:
	var battle := _battle([_mon(&"leftovers")], [_mon()])
	var own := _own(battle)
	Items.change_item(battle, own, &"electric_gem", null, null)
	Items.use_up(battle, own)
	assert_str(own.held_item).is_equal("")
	assert_str(own.kept_item).is_equal("leftovers")


func test_the_helmet_takes_a_sixth_of_the_max_hp_at_least_1() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own := _own(battle)
	own.max_hp = 125
	assert_int(Items.helmet_damage(own)).is_equal(20)
	own.max_hp = 5
	assert_int(Items.helmet_damage(own)).is_equal(1)


# --- Life Orb ------------------------------------------------------------------


func test_life_orb_strengthens_the_holder_s_moves_after_the_critical_hit() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var tackle := _move(&"tackle")
	var plain := BattleFormulas.damage(battle, own, foe, tackle, false)
	var critical := BattleFormulas.damage(battle, own, foe, tackle, true)
	own.held_item = &"life_orb"
	assert_int(BattleFormulas.damage(battle, own, foe, tackle, false)).is_equal(floori(plain * 1.3))
	assert_int(BattleFormulas.damage(battle, own, foe, tackle, true)).is_equal(
		floori(critical * 1.3)
	)
	assert_int(BattleFormulas.damage(battle, foe, own, tackle, false)).is_equal(plain)


func test_life_orb_hurts_its_holder_a_tenth_once_its_action_is_over() -> void:
	var battle := _battle([_mon(&"life_orb", [&"tackle"])], [_mon(&"", [&"splash"])])
	var own := _own(battle)
	var events := _turn(battle)
	var told := _told(events)
	var hurt := told.find("wg.battle.hurt_by_item")
	assert_int(hurt).is_greater(told.find("wg.battle.used"))
	assert_int(hurt).is_less(told.find("wg.battle.used.wild"))
	@warning_ignore("integer_division")
	assert_str(told[hurt - 1]).is_equal("hp 0 %d" % -(own.max_hp / 10))
	assert_dict(_said(events, "wg.battle.hurt_by_item").values).is_equal(
		{"pokemon": own.name(), "item": "Life Orb"}
	)
	assert_bool((BattleField.item_of(battle, own) as LifeOrb).marked).is_false()


func test_life_orb_hurts_nothing_without_a_blow_dealt() -> void:
	for moves: Array in [[&"splash"], [&"tackle"]]:
		var battle := _battle(
			[_mon(&"life_orb", moves)], [_mon(&"", [&"splash"], &"", &"spookmon")]
		)
		var told := _told(_turn(battle))
		assert_array(told).not_contains(["wg.battle.hurt_by_item"])


func test_life_orb_spares_magic_guard_and_a_sheer_force_boost() -> void:
	var guarded := _battle([_mon(&"life_orb", [&"tackle"], &"magic_guard")], [_mon()])
	assert_array(_told(_turn(guarded))).not_contains(["wg.battle.hurt_by_item"])
	var boosted := _battle([_mon(&"life_orb", [&"ember"], &"sheer_force")], [_mon()])
	assert_array(_told(_turn(boosted))).not_contains(["wg.battle.hurt_by_item"])
	var plain := _battle([_mon(&"life_orb", [&"tackle"], &"sheer_force")], [_mon()])
	assert_array(_told(_turn(plain))).contains(["wg.battle.hurt_by_item"])
	var added := _battle([_mon(&"life_orb", [&"ember"])], [_mon()])
	assert_array(_told(_turn(added))).contains(["wg.battle.hurt_by_item"])


func test_life_orb_hurts_once_for_a_multi_hit_move() -> void:
	var battle := _battle([_mon(&"life_orb", [&"fury_jab"])], [_mon()])
	var told := _told(_turn(battle))
	var hurts := told.filter(func(key: String) -> bool: return key == "wg.battle.hurt_by_item")
	assert_int(hurts.size()).is_equal(1)


func test_life_orb_can_knock_its_holder_out() -> void:
	var battle := _battle([_mon(&"life_orb", [&"tackle"]), _mon()], [_mon()])
	_own(battle).hp = 1
	var told := _told(_turn(battle))
	assert_int(_own(battle).hp).is_equal(0)
	assert_int(told.find("wg.battle.fainted")).is_greater(told.find("wg.battle.hurt_by_item"))


func test_life_orb_says_nothing_once_its_blow_won_the_battle() -> void:
	var battle := _battle([_mon(&"life_orb", [&"tackle"])], [_mon()])
	_foe(battle).hp = 1
	var told := _told(_turn(battle))
	assert_bool(battle.is_over()).is_true()
	assert_array(told).not_contains(["wg.battle.hurt_by_item"])
	assert_int(_own(battle).hp).is_equal(_own(battle).max_hp)


func test_life_orb_marks_only_another_s_blow_by_the_holder_s_move() -> void:
	var battle := _battle([_mon(&"life_orb")], [_mon()])
	var own := _own(battle)
	var orb := BattleField.item_of(battle, own) as LifeOrb
	var tackle := _move(&"tackle")
	orb.on_post_damage(battle, own, 10, own, tackle)
	orb.on_post_damage(battle, _foe(battle), 10, _foe(battle), tackle)
	orb.on_post_damage(battle, _foe(battle), 10, own, null)
	assert_bool(orb.marked).is_false()
	orb.on_post_damage_death(battle, _foe(battle), 10, own, tackle)
	assert_bool(orb.marked).is_true()


func test_life_orb_s_mark_ends_as_its_holder_leaves() -> void:
	var battle := _battle([_mon(&"life_orb"), _mon()], [_mon()])
	var own := _own(battle)
	var orb := BattleField.item_of(battle, own) as LifeOrb
	orb.marked = true
	orb.on_switch_event(battle, own, own)
	orb.on_switch_event(battle, _foe(battle), _foe(battle))
	assert_bool(orb.marked).is_true()
	orb.on_switch_event(battle, own, battle.sides[0][1])
	assert_bool(orb.marked).is_false()
	orb.marked = true
	own.position = -1
	var hp := own.hp
	orb.on_post_action_event(battle)
	assert_int(own.hp).is_equal(hp)
	own.position = 0
	own.hp = 0
	orb.on_post_action_event(battle)
	assert_int(own.hp).is_equal(0)


# --- Choice items, Assault Vest, Wide Lens, Sea Incense, Sharp Beak --------


func test_the_choice_items_and_assault_vest_raise_one_stat_by_half() -> void:
	var stats: Dictionary[StringName, StringName] = {
		&"choice_band": &"attack",
		&"choice_specs": &"special_attack",
		&"choice_scarf": &"speed",
		&"assault_vest": &"special_defense",
	}
	for item: StringName in stats:
		var battle := _battle([_mon(item)], [_mon()])
		var own := _own(battle)
		own.stages[&"speed"] = 0
		for stat: StringName in stats.values():
			var expected := 180 if stat == stats[item] else 120
			assert_int(BattleFormulas.stat_of(battle, own, stat)).is_equal(expected)
		assert_int(BattleFormulas.stat_of(battle, _foe(battle), stats[item])).is_equal(120)


func test_wide_lens_raises_the_holder_s_chance_to_hit() -> void:
	var battle := _battle([_mon(&"wide_lens")], [_mon()])
	var tackle := _move(&"tackle")
	var chance := BattleFormulas.chance_of_hit(battle, _own(battle), _foe(battle), tackle)
	assert_float(chance).is_equal_approx(110.0, 0.001)
	var foe_chance := BattleFormulas.chance_of_hit(battle, _foe(battle), _own(battle), tackle)
	assert_float(foe_chance).is_equal_approx(100.0, 0.001)


func test_sea_incense_and_sharp_beak_strengthen_their_type_as_played() -> void:
	var battle := _battle([_mon(&"sea_incense")], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var water_gun := _move(&"water_gun")
	var effect := BattleField.item_of(battle, own)
	assert_float(effect.base_power_multiplier(own, foe, water_gun, 40)).is_equal(1.2)
	assert_float(effect.base_power_multiplier(foe, own, water_gun, 40)).is_equal(1.0)
	assert_float(effect.base_power_multiplier(own, foe, _move(&"tackle"), 40)).is_equal(1.0)
	var played := _move(&"tackle").duplicate() as WgMove
	played.type = &"water"
	assert_float(effect.base_power_multiplier(own, foe, played, 40)).is_equal(1.2)
	var boosted := BattleFormulas.damage(battle, own, foe, water_gun, false)
	own.held_item = &""
	assert_int(BattleFormulas.damage(battle, own, foe, water_gun, false)).is_less(boosted)
	own.held_item = &"sharp_beak"
	effect = BattleField.item_of(battle, own)
	assert_float(effect.base_power_multiplier(own, foe, _move(&"wing_attack"), 60)).is_equal(1.2)
	assert_float(effect.base_power_multiplier(own, foe, water_gun, 40)).is_equal(1.0)


# --- Electric Gem --------------------------------------------------------------


func test_the_gem_strengthens_its_first_move_of_its_type_and_is_used_up() -> void:
	var battle := _battle([_mon(&"", [&"thunder_shock"])], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	var shock := _move(&"thunder_shock")
	var plain := BattleFormulas.damage(battle, own, foe, shock, false)
	own.held_item = &"electric_gem"
	own.kept_item = &"electric_gem"
	battle.events.clear()
	assert_int(BattleFormulas.damage(battle, own, foe, shock, false)).is_equal(floori(plain * 1.3))
	assert_array(_told(battle.events)).is_equal(["item 0 electric_gem"])
	assert_str(own.held_item).is_equal("")
	assert_str(own.kept_item).is_equal("")
	assert_int(BattleFormulas.damage(battle, own, foe, shock, false)).is_equal(plain)


func test_the_gem_is_kept_on_another_type_another_s_move_or_an_immunity() -> void:
	var battle := _battle(
		[_mon(&"electric_gem", [&"thunder_shock"])], [_mon(&"", [&"thunder_shock"], &"", &"mudmon")]
	)
	var own := _own(battle)
	var foe := _foe(battle)
	BattleFormulas.damage(battle, own, foe, _move(&"tackle"), false)
	BattleFormulas.damage(battle, foe, own, _move(&"thunder_shock"), false)
	var told := _told(_turn(battle))
	assert_str(own.held_item).is_equal("electric_gem")
	assert_array(told).not_contains(["item 0 electric_gem"])


# --- Focus Sash ----------------------------------------------------------------


func test_focus_sash_leaves_its_holder_1_hp_then_its_banner_words_and_is_used_up() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"focus_sash", [&"splash"])])
	var foe := _foe(battle)
	_move(&"tackle").power = 400
	var events := _turn(battle)
	var told := _told(events)
	assert_int(foe.hp).is_equal(1)
	var from := told.find("hp 1 %d" % -(foe.max_hp - 1))
	assert_int(from).is_greater(-1)
	assert_array(told.slice(from + 1, from + 3)).is_equal(
		["item 1 focus_sash", "wg.battle.endured.wild"]
	)
	assert_str(foe.held_item).is_equal("")
	assert_str(foe.kept_item).is_equal("")


func test_focus_sash_does_nothing_below_full_hp_or_for_a_blow_it_survives() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"focus_sash", [&"splash"])])
	var foe := _foe(battle)
	var tackle := _move(&"tackle")
	var said: Array[WgBattleEvent] = []
	var sash := BattleField.item_of(battle, foe)
	assert_int(sash.damage_from_move(battle, foe, foe.hp - 1, _own(battle), tackle, said)).is_equal(
		foe.hp - 1
	)
	assert_int(sash.damage_from_move(battle, foe, foe.hp, _own(battle), null, said)).is_equal(
		foe.hp
	)
	assert_int(sash.damage_from_move(battle, _own(battle), 999, foe, tackle, said)).is_equal(999)
	foe.hp -= 1
	assert_int(sash.damage_from_move(battle, foe, 999, _own(battle), tackle, said)).is_equal(999)
	assert_array(said).is_empty()
	assert_str(foe.held_item).is_equal("focus_sash")


func test_focus_sash_is_kept_when_sturdy_held_the_blow_back() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"focus_sash", [&"splash"], &"sturdy")])
	_move(&"tackle").power = 400
	var told := _told(_turn(battle))
	assert_int(_foe(battle).hp).is_equal(1)
	assert_str(_foe(battle).held_item).is_equal("focus_sash")
	assert_array(told).contains(["ability 1 sturdy"])
	assert_array(told).not_contains(["item 1 focus_sash"])


func test_focus_sash_holds_the_first_lethal_blow_of_many_only() -> void:
	var battle := _battle([_mon(&"", [&"fury_jab"])], [_mon(&"focus_sash", [&"splash"])])
	_move(&"fury_jab").power = 400
	_turn(battle)
	assert_int(_foe(battle).hp).is_equal(0)
	assert_str(_foe(battle).held_item).is_equal("")


func test_a_magician_finds_no_sash_once_it_held_the_blow_back() -> void:
	var battle := _battle([_mon(&"", [&"tackle"], &"magician")], [_mon(&"focus_sash", [&"splash"])])
	_move(&"tackle").power = 400
	var told := _told(_turn(battle))
	assert_int(_foe(battle).hp).is_equal(1)
	assert_str(_foe(battle).held_item).is_equal("")
	assert_str(_own(battle).held_item).is_equal("")
	assert_array(told).not_contains(["ability 0 magician"])


func test_unburden_tells_the_sash_used_up_after_its_words() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"focus_sash", [&"splash"], &"unburden")])
	_move(&"tackle").power = 400
	var told := _told(_turn(battle))
	var from := told.find("hp 1 %d" % -(_foe(battle).max_hp - 1))
	assert_int(from).is_greater(-1)
	assert_array(told.slice(from + 1, from + 4)).is_equal(
		["item 1 focus_sash", "wg.battle.endured.wild", "ability 1 unburden"]
	)
	assert_int(told.count("ability 1 unburden")).is_equal(1)


func test_focus_sash_at_1_max_hp_is_used_up_as_it_holds() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"focus_sash", [&"splash"])])
	var foe := _foe(battle)
	foe.max_hp = 1
	foe.hp = 1
	var told := _told(_turn(battle))
	assert_int(foe.hp).is_equal(1)
	assert_str(foe.held_item).is_equal("")
	assert_array(told).contains(["item 1 focus_sash", "wg.battle.endured.wild"])


# --- Rocky Helmet --------------------------------------------------------------


func test_rocky_helmet_hurts_a_contact_move_s_user_its_banner_then_its_words() -> void:
	var battle := _battle([_mon(&"", [&"scratch"])], [_mon(&"rocky_helmet", [&"splash"])])
	var own := _own(battle)
	var told := _told(_turn(battle))
	var from := told.find("item 1 rocky_helmet")
	assert_int(from).is_greater(-1)
	@warning_ignore("integer_division")
	assert_array(told.slice(from + 1, from + 3)).is_equal(
		["hp 0 %d" % -(own.max_hp / 6), "wg.battle.rocky_helmet"]
	)
	assert_str(_foe(battle).held_item).is_equal("rocky_helmet")


func test_rocky_helmet_spares_a_move_without_contact_and_magic_guard() -> void:
	var swift := _battle([_mon(&"", [&"swift"])], [_mon(&"rocky_helmet", [&"splash"])])
	assert_array(_told(_turn(swift))).not_contains(["item 1 rocky_helmet"])
	var guarded := _battle(
		[_mon(&"", [&"scratch"], &"magic_guard")], [_mon(&"rocky_helmet", [&"splash"])]
	)
	assert_array(_told(_turn(guarded))).not_contains(["item 1 rocky_helmet"])
	var long_reach := _battle(
		[_mon(&"", [&"scratch"], &"long_reach")], [_mon(&"rocky_helmet", [&"splash"])]
	)
	assert_array(_told(_turn(long_reach))).not_contains(["item 1 rocky_helmet"])


func test_rocky_helmet_hurts_at_each_blow_and_stops_a_fainted_user() -> void:
	var battle := _battle([_mon(&"", [&"fury_jab"]), _mon()], [_mon(&"rocky_helmet", [&"splash"])])
	var own := _own(battle)
	@warning_ignore("integer_division")
	own.hp = own.max_hp / 6 + 1
	var told := _told(_turn(battle))
	var helmets := told.filter(func(key: String) -> bool: return key == "item 1 rocky_helmet")
	assert_int(helmets.size()).is_equal(2)
	assert_int(own.hp).is_equal(0)


func test_rocky_helmet_hurts_even_as_its_holder_faints() -> void:
	var battle := _battle([_mon(&"", [&"scratch"])], [_mon(&"rocky_helmet"), _mon()], &"trainer")
	_foe(battle).hp = 1
	var told := _told(_turn(battle))
	assert_array(told).contains(["item 1 rocky_helmet", "wg.battle.rocky_helmet"])


func test_rocky_helmet_hurts_its_own_holder_nothing() -> void:
	var battle := _battle([_mon()], [_mon(&"rocky_helmet")])
	var foe := _foe(battle)
	var helmet := BattleField.item_of(battle, foe)
	var hp := foe.hp
	helmet.on_post_damage(battle, foe, 10, foe, _move(&"scratch"))
	helmet.on_post_damage(battle, foe, 10, null, _move(&"scratch"))
	helmet.on_post_damage(battle, foe, 10, _own(battle), null)
	helmet.on_post_damage(battle, _own(battle), 10, foe, _move(&"scratch"))
	helmet.on_post_damage(battle, _own(battle), 10, _own(battle), _move(&"scratch"))
	assert_int(foe.hp).is_equal(hp)
	assert_int(_own(battle).hp).is_equal(_own(battle).max_hp)
	_own(battle).hp = 0
	helmet.on_post_damage(battle, foe, 10, _own(battle), _move(&"scratch"))
	assert_array(battle.events).is_empty()


func test_a_magician_taking_the_helmet_is_still_hurt_by_it() -> void:
	var battle := _battle(
		[_mon(&"", [&"scratch"], &"magician")], [_mon(&"rocky_helmet", [&"splash"])]
	)
	var own := _own(battle)
	var told := _told(_turn(battle))
	assert_str(own.held_item).is_equal("rocky_helmet")
	assert_int(told.find("item 1 rocky_helmet")).is_greater(told.find("ability 0 magician"))
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 6)
