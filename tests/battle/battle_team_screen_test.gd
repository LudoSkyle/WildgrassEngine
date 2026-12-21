extends GdUnitTestSuite

# The party screen a battle opens (feature 33) shows the battle's own
# Pokémon, in its order: a team chosen (the `team` option), not the party's
# whole, for a switch and for an item used on one.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The party of three, the battle fought by the third then the first, an
## ally's Pokémon beside them; the battle stopped as its party screen opens
## after `inputs`: its places'.
func _shown_after(inputs: Array[String]) -> Array:
	var first := _world.make(&"plainmon", [&"tackle"], 50)
	_world.add_party(
		[first, _world.make(&"aquamon", [&"tackle"], 100), _world.make(&"flamon", [&"tackle"], 20)]
	)
	var side: Array[WgPokemon] = [
		_world.party.at(2), first, _world.make(&"aquamon", [&"tackle"], 30)
	]
	var setup := WgBattleSetup.wild(side, [_world.make(&"flamon", [&"swords_dance"], 5)])
	setup.trainer_indexes[0].assign([0, 0, 1])
	var battle := _world.battles.create(setup)
	battle.config.critical_rates.assign([0])
	_world.inputs.assign(inputs)
	_world.stop_on = WgPartyScreen
	await _world.play(battle)
	var top := _world.screens.top()
	assert_object(top).is_instanceof(WgPartyScreen)
	return top.get_node("Places").get_children().map(
		func(place: Node) -> WgPokemon: return (place as WgPartyPlace).pokemon
	)


func test_a_switch_shows_the_battle_s_team_not_the_whole_party() -> void:
	# POKÉMON.
	var shown := await _shown_after(["ui_down", "ui_accept"])
	assert_array(shown).is_equal([_world.party.at(2), _world.party.at(0)])


func test_an_item_shows_the_battle_s_team_not_the_whole_party() -> void:
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.kind = &"heal"
	potion.name = "Potion"
	potion.pocket = &"medicine"
	potion.battle_usable = true
	potion.data = {"hp": 20}
	_world.items.register(potion)
	_world.bag.add(&"potion", 1)
	_world.bag.config().battle_pockets.assign(["medicine"])
	# BAG, the potion.
	var shown := await _shown_after(["ui_right", "ui_accept", "ui_accept"])
	assert_array(shown).is_equal([_world.party.at(2), _world.party.at(0)])


func test_one_of_the_team_fainted_is_refused_though_the_party_s_at_its_place_is_not() -> void:
	# The first, second of the team, fainted; the party's second is not.
	var shown := await _shown_after(["ui_down", "ui_accept"])
	var screen := _world.screens.top() as WgPartyScreen
	(shown[1] as WgPokemon).hp = 0
	# The second; Switch.
	_world.press("ui_right")
	_world.press("ui_accept")
	await _written()
	_world.press("ui_accept")
	assert_str(await _written()).is_equal("Plainmon has no energy left to battle!")
	assert_bool(screen.is_closed()).is_false()


## The message box's words, written at once, a few frames on.
func _written() -> String:
	for _frame in 3:
		await await_idle_frame()
	var box := _world.dialogue.box
	if box == null or _world.screens.top() != box:
		return ""
	box.set_process(false)
	box.advance(10.0)
	return box.shown_text()
