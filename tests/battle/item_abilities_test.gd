extends GdUnitTestSuite

# Harvest and Symbiosis (design 41, batch 41): a berry grown back, an
# item shared with an ally.

const World := preload("res://tests/support/battle_world.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"oran_berry", &"sitrus_berry"]:
		var berry := WgItem.new()
		berry.id = id
		berry.kind = &"heal"
		berry.name = String(id).capitalize()
		berry.battle_usable = true
		berry.data = {"berry": {}, "hp": 10}
		_world.items.register(berry)
	var persim := WgItem.new()
	persim.id = &"persim_berry"
	persim.kind = &"heal"
	persim.name = "Persim Berry"
	persim.battle_usable = true
	persim.data = {"berry": {}, "statuses": [&"confusion"]}
	_world.items.register(persim)
	var leppa := WgItem.new()
	leppa.id = &"leppa_berry"
	leppa.kind = &"pp"
	leppa.name = "Leppa Berry"
	leppa.battle_usable = true
	leppa.data = {"berry": {}, "pp": 10}
	_world.items.register(leppa)
	for id: StringName in [&"leftovers", &"fire_gem", &"potion"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", item := &"", moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability, "held_item": item})


## A wild battle, `double` two a side, started, nothing said yet.
func _battle(own: Array, foe: Array, double := false, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## A turn of the player's move in `slot` (each of the player's, a double):
## the messages' keys and the banners ("ability harvest").
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	battle.events.clear()
	var events: Array[WgBattleEvent] = []
	for each: WgBattler in battle.sides[0].filter(func(b: WgBattler) -> bool: return b.on_field()):
		events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return _told(events)


static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


# --- Harvest ---------------------------------------------------------------------------


func test_harvest_grows_a_berry_used_up_back_in_the_sun() -> void:
	var battle := _battle([_mon(&"harvest")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.used_up_item = &"oran_berry"
	battle.weather = Weather.new(&"sunny", 5)
	var said := _turn(battle)
	var banner := said.find("ability harvest")
	assert_int(banner).is_greater(-1)
	assert_str(said[banner + 1]).is_equal("wg.battle.harvested")
	assert_str(own.held_item).is_equal("oran_berry")
	assert_str(own.kept_item).is_equal("oran_berry")
	assert_str(own.used_up_item).is_empty()


func test_harvest_draws_one_in_two_without_sun() -> void:
	var grown := 0
	for seed in 20:
		var battle := _battle([_mon(&"harvest")], [_mon()], false, seed)
		var own: WgBattler = battle.sides[0][0]
		own.used_up_item = &"oran_berry"
		_turn(battle)
		grown += 1 if own.held_item == &"oran_berry" else 0
	assert_int(grown).is_between(3, 17)


func test_harvest_grows_only_a_berry_on_an_empty_hand() -> void:
	var battle := _battle([_mon(&"harvest", &"potion")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	battle.weather = Weather.new(&"sunny", 5)
	own.used_up_item = &"oran_berry"
	_turn(battle)
	assert_str(own.held_item).is_equal("potion")
	own.held_item = &""
	own.used_up_item = &"leftovers"
	_turn(battle)
	assert_str(own.held_item).is_empty()


func test_a_harvested_healing_berry_is_eaten_at_once_if_low() -> void:
	var battle := _battle([_mon(&"harvest")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.used_up_item = &"sitrus_berry"
	battle.weather = Weather.new(&"sunny", 5)
	own.hp = own.max_hp / 4
	var said := _turn(battle)
	assert_int(said.find("wg.battle.harvested")).is_greater(-1)
	assert_int(own.hp).is_greater(own.max_hp / 4)
	assert_str(own.held_item).is_empty()
	assert_str(own.used_up_item).is_equal("sitrus_berry")


## A Harvest holder's effect, `berry` used up, in the sun, ready to be
## asked at a turn's end.
func _harvest(battle: WgBattle, berry: StringName) -> WgAbilityEffect:
	var own: WgBattler = battle.sides[0][0]
	own.used_up_item = berry
	battle.weather = Weather.new(&"sunny", 5)
	var harvest := own.ability_effect
	harvest.current_battle = battle
	return harvest


func test_a_harvested_persim_berry_waits_for_confusion() -> void:
	var battle := _battle([_mon(&"harvest", &"", [&"splash", &"tackle"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	_harvest(battle, &"persim_berry").on_end_turn_event(battle)
	assert_bool(own.held_item == &"persim_berry").is_true()
	own.held_item = &""
	own.used_up_item = &"persim_berry"
	Statuses.give_status(battle, own, &"confusion", null, null)
	assert_object(own.effect(&"confusion")).is_not_null()
	own.ability_effect.on_end_turn_event(battle)
	assert_object(own.effect(&"confusion")).is_null()
	assert_str(own.held_item).is_empty()


func test_a_harvested_cure_berry_cures_a_status_held() -> void:
	_world.items.find(&"persim_berry").data["statuses"] = [&"burn"]
	var battle := _battle([_mon(&"harvest", &"", [&"splash", &"tackle"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.status = &"burn"
	_harvest(battle, &"persim_berry").on_end_turn_event(battle)
	assert_str(own.held_item).is_empty()
	assert_bool(own.used_up_item == &"persim_berry").is_true()


func test_a_harvested_leppa_berry_waits_for_a_move_out_of_pp() -> void:
	var battle := _battle([_mon(&"harvest", &"", [&"splash", &"tackle"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	_harvest(battle, &"leppa_berry").on_end_turn_event(battle)
	assert_bool(own.held_item == &"leppa_berry").is_true()
	own.held_item = &""
	own.used_up_item = &"leppa_berry"
	own.moves[1].pp = 0
	own.ability_effect.on_end_turn_event(battle)
	assert_int(own.moves[1].pp).is_greater(0)
	assert_str(own.held_item).is_empty()


func test_a_fainted_harvest_grows_nothing() -> void:
	var battle := _battle([_mon(&"harvest"), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.used_up_item = &"oran_berry"
	battle.weather = Weather.new(&"sunny", 5)
	var harvest := own.ability_effect
	harvest.current_battle = battle
	own.hp = 0
	battle.events.clear()
	harvest.on_end_turn_event(battle)
	assert_array(_told(battle.events)).is_empty()
	assert_str(own.held_item).is_empty()
	own.hp = own.max_hp
	harvest.on_end_turn_event(battle)
	assert_bool(own.held_item == &"oran_berry").is_true()


# --- Symbiosis -------------------------------------------------------------------------


## A double: the player's first holding `item`, its partner of Symbiosis
## holding Leftovers.
func _pair(item := &"potion", partner_item := &"leftovers") -> WgBattle:
	return _battle(
		[_mon(&"", item, [&"splash"]), _mon(&"symbiosis", partner_item)], [_mon(), _mon()], true
	)


func test_symbiosis_gives_its_item_to_an_ally_left_with_none() -> void:
	var battle := _pair()
	var ally: WgBattler = battle.sides[0][0]
	var holder: WgBattler = battle.sides[0][1]
	battle.events.clear()
	Items.change_item(battle, ally, &"", null, null)
	var said := _told(battle.events)
	assert_array(said).contains_exactly(["ability symbiosis", "wg.battle.symbiosis"])
	var words := battle.events.filter(func(e: WgBattleEvent) -> bool: return e.kind == &"message")
	assert_str(str(words[0].values["ally"])).is_equal(ally.name())
	assert_str(str(words[0].values["item"])).is_equal("Leftovers")
	assert_str(ally.held_item).is_equal("leftovers")
	assert_str(holder.held_item).is_empty()
	assert_str(ally.kept_item).is_equal("leftovers")
	assert_str(holder.kept_item).is_empty()


func test_symbiosis_gives_nothing_to_a_foe_nor_to_an_ally_still_holding() -> void:
	var battle := _pair()
	var foe: WgBattler = battle.sides[1][0]
	var holder: WgBattler = battle.sides[0][1]
	foe.held_item = &"potion"
	Items.change_item(battle, foe, &"", null, null)
	assert_str(holder.held_item).is_equal("leftovers")
	Items.change_item(battle, battle.sides[0][0], &"oran_berry", null, null)
	assert_str(holder.held_item).is_equal("leftovers")


func test_symbiosis_gives_nothing_after_knock_off_thief_or_incinerate() -> void:
	for move_id: StringName in [&"knock_off", &"thief", &"incinerate"]:
		var battle := _pair()
		var move := _world.moves.find(move_id)
		Items.change_item(battle, battle.sides[0][0], &"", battle.sides[1][0], move)
		assert_str(battle.sides[0][1].held_item).is_equal("leftovers")


func test_symbiosis_keeps_an_item_it_can_t_lose() -> void:
	var battle := _pair()
	battle.config.held_for_good.append("leftovers")
	Items.change_item(battle, battle.sides[0][0], &"", null, null)
	assert_str(battle.sides[0][1].held_item).is_equal("leftovers")
	assert_str(battle.sides[0][0].held_item).is_empty()


func test_symbiosis_gives_nothing_to_an_ally_about_to_leave() -> void:
	var battle := _pair()
	battle.switch_requests.append({"who": battle.sides[0][0]})
	Items.change_item(battle, battle.sides[0][0], &"", null, null)
	assert_str(battle.sides[0][1].held_item).is_equal("leftovers")


func test_symbiosis_waits_for_the_blow_after_fling_or_holding_a_gem() -> void:
	var battle := _pair()
	var ally: WgBattler = battle.sides[0][0]
	var holder: WgBattler = battle.sides[0][1]
	var fling := _world.moves.find(&"fling")
	Items.change_item(battle, ally, &"", ally, fling)
	assert_str(holder.held_item).is_equal("leftovers")
	holder.ability_effect.on_post_damage(battle, battle.sides[1][0], 10, ally, fling)
	assert_str(ally.held_item).is_equal("leftovers")
	battle = _pair(&"potion", &"fire_gem")
	ally = battle.sides[0][0]
	Items.change_item(battle, ally, &"", null, null)
	assert_str(ally.held_item).is_empty()
	var tackle := _world.moves.find(&"tackle")
	var giver: WgBattler = battle.sides[0][1]
	giver.ability_effect.on_post_damage(battle, battle.sides[1][0], 10, ally, tackle)
	assert_str(ally.held_item).is_equal("fire_gem")
