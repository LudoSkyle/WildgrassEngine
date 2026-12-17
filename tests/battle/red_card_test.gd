extends GdUnitTestSuite

# Red Card (design 39, batch 5); U-turn into it.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var card := WgItem.new()
	card.id = &"red_card"
	card.name = "Red Card"
	_world.items.register(card)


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
## player's faster, nothing said yet.
func _battle(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A Toximon holding Red Card, using `move`.
func _holder(move := &"splash", more := {}) -> WgPokemon:
	return _world.make(&"toximon", [move], 50, {"held_item": &"red_card"}.merged(more))


## A turn, the player's first move used unless forced: what is said and shown.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_a_blow_on_the_holder_drags_its_user_out_then_the_turn_goes_on() -> void:
	var battle := _battle(_party([&"tackle"], 2), [_holder()])
	var own: WgBattler = battle.sides[0][0]
	var next: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	var banner := said.find("item toximon")
	assert_int(banner).is_greater(0)
	assert_str(said[banner - 1]).is_equal("hp toximon")
	assert_int(said.find("wg.battle.dragged_out")).is_greater(banner)
	assert_array(said).contains(["wg.battle.used.wild"])
	assert_bool(own.on_field()).is_false()
	assert_bool(next.on_field()).is_true()
	assert_str(String(foe.held_item)).is_equal("")
	assert_str(String(battle.needs().get("kind", ""))).is_not_equal("replace")


func test_a_trainer_s_pokemon_is_dragged_out_too_its_words_the_foe_s() -> void:
	var battle := _battle([_holder(&"splash")], _party([&"tackle"], 2), &"trainer")
	battle.sides[0][0].stages[&"speed"] = -1
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_array(said).contains(["item toximon", "wg.battle.dragged_out.foe"])
	assert_bool(foe.on_field()).is_false()
	assert_bool((battle.sides[1][1] as WgBattler).on_field()).is_true()


func test_with_no_one_to_come_nothing_the_card_kept() -> void:
	# A wild Pokémon alone.
	var battle := _battle([_holder()], _party([&"tackle"], 1))
	assert_array(_turn(battle)).not_contains(["item toximon"])
	assert_str(String(battle.sides[0][0].held_item)).is_equal("red_card")
	# The player's last.
	battle = _battle(_party([&"tackle"], 1), [_holder()])
	assert_array(_turn(battle)).not_contains(["item toximon", "wg.battle.dragged_out"])
	assert_str(String(battle.sides[1][0].held_item)).is_equal("red_card")


func test_not_a_status_move_nor_a_holder_knocked_out() -> void:
	var battle := _battle(_party([&"growl"], 2), [_holder()])
	assert_array(_turn(battle)).not_contains(["item toximon"])
	battle = _battle(_party([&"tackle"], 2), [_holder()])
	battle.sides[1][0].hp = 1
	assert_array(_turn(battle)).not_contains(["item toximon", "wg.battle.dragged_out"])
	assert_bool((battle.sides[0][0] as WgBattler).on_field()).is_true()


func test_the_holder_s_own_blow_nothing() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 50, {"held_item": &"red_card"})] + _party([], 1),
		_party([&"splash"], 2),
		&"trainer"
	)
	var said := _turn(battle)
	assert_array(said).not_contains(["item plainmon", "wg.battle.dragged_out.foe"])
	assert_str(String(battle.sides[0][0].held_item)).is_equal("red_card")


func test_a_multi_hit_move_drags_once() -> void:
	var battle := _battle(_party([&"double_kick"], 3), [_holder()])
	var said := _turn(battle)
	assert_int(said.count("item toximon")).is_equal(1)
	assert_int(said.count("wg.battle.dragged_out")).is_equal(1)


func test_sheer_force_taking_off_an_added_effect_keeps_it_from_acting() -> void:
	var battle := _battle(_party([&"ember"], 2, {"ability": &"sheer_force"}), [_holder()])
	assert_array(_turn(battle)).not_contains(["item toximon"])
	assert_str(String(battle.sides[1][0].held_item)).is_equal("red_card")
	battle = _battle(_party([&"tackle"], 2, {"ability": &"sheer_force"}), [_holder()])
	assert_array(_turn(battle)).contains(["item toximon", "wg.battle.dragged_out"])
	# Ember without Sheer Force.
	battle = _battle(_party([&"ember"], 2), [_holder()])
	assert_array(_turn(battle)).contains(["item toximon", "wg.battle.dragged_out"])


func test_a_user_in_the_middle_of_its_rampage_stays_the_card_kept() -> void:
	var battle := _battle(_party([&"outrage"], 2), [_world.make(&"toximon", [&"splash"], 50)])
	battle.config.rampage_turns.assign([3])
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	var foe: WgBattler = battle.sides[1][0]
	foe.held_item = &"red_card"
	assert_array(_turn(battle)).not_contains(["item toximon", "wg.battle.dragged_out"])
	assert_bool(own.on_field()).is_true()
	assert_str(String(foe.held_item)).is_equal("red_card")


func test_a_user_with_guard_dog_stays_the_card_used_up() -> void:
	var battle := _battle(_party([&"tackle"], 2, {"ability": &"guard_dog"}), [_holder()])
	var said := _turn(battle)
	assert_array(said).contains(["item toximon"])
	assert_array(said).not_contains(["wg.battle.dragged_out"])
	assert_bool((battle.sides[0][0] as WgBattler).on_field()).is_true()
	assert_str(String(battle.sides[1][0].held_item)).is_equal("")


func test_a_user_with_suction_cups_stays_the_card_used_up() -> void:
	var battle := _battle(_party([&"tackle"], 2, {"ability": &"suction_cups"}), [_holder()])
	var said := _turn(battle)
	assert_array(said).contains(["item toximon"])
	assert_array(said).not_contains(["wg.battle.dragged_out"])
	assert_bool((battle.sides[0][0] as WgBattler).on_field()).is_true()
	assert_str(String(battle.sides[1][0].held_item)).is_equal("")


func test_a_user_already_leaving_meets_a_second_card_that_stays() -> void:
	var battle := _world.battle(
		_party([&"wave"], 1) + _party([&"splash"], 2), [_holder(), _holder()]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var said := World.said(battle.play_turn())
	assert_int(said.count("item toximon")).is_equal(1)
	assert_int(said.count("wg.battle.dragged_out")).is_equal(1)
	var kept := 0
	for foe: WgBattler in battle.sides[1]:
		kept += int(foe.held_item == &"red_card")
	assert_int(kept).is_equal(1)


func test_a_user_knocked_out_by_its_recoil_is_still_replaced_by_the_one_drawn() -> void:
	var battle := _battle(_party([&"double_edge"], 2), [_holder()])
	var own: WgBattler = battle.sides[0][0]
	var next: WgBattler = battle.sides[0][1]
	own.hp = 1
	var said := _turn(battle)
	assert_int(said.find("faint plainmon")).is_greater(said.find("item toximon"))
	assert_int(said.find("wg.battle.dragged_out")).is_greater(said.find("faint plainmon"))
	assert_bool(next.on_field()).is_true()
	assert_str(String(battle.needs().get("kind", ""))).is_not_equal("replace")


func test_u_turn_into_it_the_user_is_dragged_out_no_choice_asked() -> void:
	var battle := _battle(_party([&"u_turn"], 2), [_holder()])
	var next: WgBattler = battle.sides[0][1]
	var said := _turn(battle)
	assert_array(said).contains(["item toximon", "wg.battle.dragged_out", "wg.battle.used.wild"])
	assert_bool(next.on_field()).is_true()
	assert_str(String(battle.needs().get("kind", ""))).is_not_equal("replace")
	# Another's U-turn still asks the player who comes.
	battle = _battle(_party([&"u_turn"], 2), [_world.make(&"toximon", [&"splash"], 50)])
	_turn(battle)
	assert_str(String(battle.needs()["kind"])).is_equal("replace")


func test_u_turn_s_user_holding_a_red_card_stays() -> void:
	var battle := _battle(
		_party([&"u_turn"], 2, {"held_item": &"red_card"}),
		[_world.make(&"toximon", [&"splash"], 50)]
	)
	var own: WgBattler = battle.sides[0][0]
	assert_array(_turn(battle)).not_contains(["item plainmon"])
	assert_str(String(battle.needs().get("kind", ""))).is_not_equal("replace")
	assert_bool(own.on_field()).is_true()


func test_a_user_knocked_out_by_rough_skin_first_is_still_replaced() -> void:
	var battle := _battle(_party([&"jab"], 2), [_holder(&"splash", {"ability": &"rough_skin"})])
	var own: WgBattler = battle.sides[0][0]
	var next: WgBattler = battle.sides[0][1]
	own.hp = 1
	var said := _turn(battle)
	assert_int(said.find("item toximon")).is_greater(said.find("faint plainmon"))
	assert_int(said.find("wg.battle.dragged_out")).is_greater(said.find("item toximon"))
	assert_bool(next.on_field()).is_true()


func test_a_trainer_s_user_knocked_out_by_its_recoil_still_gives_its_experience() -> void:
	_world.species.find(&"plainmon").forms[0].base_experience = 100
	var battle := _battle([_holder()], _party([&"double_edge"], 2), &"trainer")
	battle.sides[0][0].stages[&"speed"] = -1
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 1
	var experience := own.pokemon.experience
	var said := _turn(battle)
	assert_array(said).contains(["item toximon", "faint plainmon", "wg.battle.dragged_out.foe"])
	assert_int(own.pokemon.experience).is_greater(experience)
	assert_bool((battle.sides[1][1] as WgBattler).on_field()).is_true()
	assert_bool(battle.is_over()).is_false()


func test_outrage_s_first_turn_drags_its_user_out_unlocked() -> void:
	var battle := _battle(_party([&"outrage"], 2), [_holder()])
	battle.config.rampage_turns.assign([3])
	var own: WgBattler = battle.sides[0][0]
	assert_array(_turn(battle)).contains(["item toximon", "wg.battle.dragged_out"])
	assert_bool(own.on_field()).is_false()
	assert_object(own.effect(&"forced_move")).is_null()
	assert_bool(battle.has_chosen()).is_false()
