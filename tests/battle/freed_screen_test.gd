extends GdUnitTestSuite

# A battle screen freed as the game quits mid-battle (feature 33): as the
# player chooses or as it plays, it lets its battle go. The screen itself:
# battle_screen_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The battle of a screen the player reached a choice on (`presses` from
## the menu; `over`, a screen opened over it), the screen then freed with
## the game's tree, held weakly; nothing heard, chosen, played or left
## over as it goes.
func _freed_at(presses: Array[String], double := false, over: Script = null) -> WeakRef:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	_world.party.at(0).hp -= 30
	var foes := [_world.make(&"flamon", [&"tackle"], 5)]
	if double:
		_world.add_party([_world.make(&"aquamon", [&"tackle"], 30)])
		foes.append(_world.make(&"birdmon", [&"tackle"], 5))
	var battle := _world.battle(_world.party.all(), foes)
	battle.setup.double = double
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	for action in presses:
		_world.press(action)
	if over != null:
		assert_object(_world.screens.stack().back()).is_instanceof(over)
	var kept: WeakRef = weakref(battle)
	var heard := _world.fake_audio.played.duplicate()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var turn := battle.turn
	var choosing: WgBattler = battle.needs().get("battler")
	_world.root.free()
	assert_array(_world.fake_audio.played).is_equal(heard)
	assert_bool(battle.has_chosen()).is_false()
	assert_int(battle.turn).is_equal(turn)
	assert_object(battle.needs().get("battler")).is_same(choosing)
	assert_float(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)).is_equal(orphans)
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)
	return kept


func test_a_screen_freed_on_the_menu_lets_its_battle_go() -> void:
	assert_object(_freed_at([]).get_ref()).is_null()


func test_a_screen_freed_on_the_moves_lets_its_battle_go() -> void:
	assert_object(_freed_at(["ui_accept"]).get_ref()).is_null()


func test_a_screen_freed_on_a_double_s_targets_lets_its_battle_go() -> void:
	assert_object(_freed_at(["ui_accept", "ui_accept"], true).get_ref()).is_null()


func test_a_screen_freed_on_the_party_lets_its_battle_go() -> void:
	assert_object(_freed_at(["ui_down", "ui_accept"], false, WgPartyScreen).get_ref()).is_null()


func test_a_screen_freed_on_the_bag_lets_its_battle_go() -> void:
	assert_object(_freed_at(["ui_right", "ui_accept"], false, WgBagScreen).get_ref()).is_null()


func test_a_screen_freed_on_the_party_for_a_potion_lets_its_battle_go() -> void:
	_bag_item(&"potion", &"heal", &"medicine", {"hp": 20})
	_world.bag.config().battle_pockets.assign(["medicine"])
	var presses: Array[String] = ["ui_right", "ui_accept", "ui_accept"]
	assert_object(_freed_at(presses, false, WgPartyScreen).get_ref()).is_null()


func test_a_screen_freed_as_the_battles_play_it_lets_its_battle_go() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	var kept: WeakRef = weakref(battle)
	# Not waited for: it plays on as the test drives the screens.
	_world.battles.play(battle)
	for _step in 400:
		var top := _world.screens.top()
		if top is WgBattleScreen and (top as WgBattleScreen).phase == &"menu":
			break
		if top is WgBattleScreen:
			(top as WgBattleScreen).advance(0.1)
		elif top is WgBattleTransition:
			(top as WgBattleTransition).advance(0.1)
	assert_str((_world.screens.top() as WgBattleScreen).phase).is_equal(&"menu")
	battle = null
	var heard := _world.fake_audio.played.duplicate()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_world.root.free()
	assert_float(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)).is_equal(orphans)
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)
	assert_array(_world.fake_audio.played).is_equal(heard)
	assert_object(kept.get_ref()).is_null()


func test_a_screen_freed_on_a_forced_party_lets_its_battle_go() -> void:
	var weak := _world.make(&"plainmon", [&"tackle"], 5)
	_world.add_party([weak, _world.make(&"aquamon", [&"water_gun"], 100)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 60)])
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	_world.press("ui_accept")
	_world.press("ui_accept")
	for _step in 800:
		if _world.screens.top() is WgPartyScreen:
			break
		screen.advance(0.1)
	assert_object(_world.screens.top()).is_instanceof(WgPartyScreen)
	assert_str(battle.needs()["kind"]).is_equal(&"replace")
	var kept: WeakRef = weakref(battle)
	battle = null
	var heard := _world.fake_audio.played.duplicate()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_world.root.free()
	assert_array(_world.fake_audio.played).is_equal(heard)
	assert_float(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)).is_equal(orphans)
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)
	assert_object(kept.get_ref()).is_null()


## An item of the bag's `pocket`, usable in a battle, `count` of it.
func _bag_item(
	id: StringName, kind: StringName, pocket: StringName, data := {}, count := 1
) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.kind = kind
	item.name = String(id).capitalize()
	item.pocket = pocket
	item.battle_usable = true
	item.data = data
	_world.items.register(item)
	_world.bag.add(id, count)
	for species: WgSpecies in _world.species.all():
		species.forms[0].catch_rate = 45
	return item


## Frees the game's tree there and then: the battle let go (a frame later:
## the dialogue lets its last question go then), nothing more heard nor
## said, no node left over, the party and the boxes as they were.
func _lets_go(kept: WeakRef) -> void:
	var heard := _world.fake_audio.played.duplicate()
	var said := _world.heard.duplicate()
	var party := _world.party.all()
	var boxed: WgPokemon = _world.boxes.at(0, 0)
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_world.root.free()
	assert_array(_world.fake_audio.played).is_equal(heard)
	assert_array(_world.heard).is_equal(said)
	assert_array(_world.party.all()).is_equal(party)
	assert_object(_world.boxes.at(0, 0)).is_same(boxed)
	assert_float(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)).is_equal(orphans)
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)
	await await_idle_frame()
	assert_object(kept.get_ref()).is_null()


## The battle `making` makes played, `presses` on the menu one by one, the
## bag's first item taken, until the line said begins with `line`; then
## freed. Made here: an argument would keep it.
func _freed_saying(making: Callable, presses: Array[String], line: String) -> void:
	var battle: WgBattle = making.call()
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	screen.said.connect(func(text: String) -> void: _world.heard.append(text))
	screen.run()
	for _step in 3000:
		if not _world.heard.is_empty() and str(_world.heard.back()).begins_with(line):
			break
		var top := _world.screens.top()
		if top is WgBagScreen:
			_world.press("ui_accept")
		elif screen.phase == &"menu" and not presses.is_empty():
			_world.press(presses.pop_front())
		screen.advance(0.02)
	assert_str(_world.heard.back()).starts_with(line)
	assert_str(screen.phase).is_equal(&"message")
	var kept: WeakRef = weakref(battle)
	battle = null
	await _lets_go(kept)


## The battle `making` makes played with `inputs` until a screen of `over`
## comes up over it; then freed.
func _freed_under(making: Callable, inputs: Array[String], over: Script) -> void:
	var battle: WgBattle = making.call()
	_world.inputs.assign(inputs)
	_world.stop_on = over
	await _world.play(battle)
	assert_object(_world.screens.top()).is_instanceof(over)
	var kept: WeakRef = weakref(battle)
	battle = null
	await _lets_go(kept)


func test_a_screen_freed_as_a_message_is_written_plays_nothing_more() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var making := func() -> WgBattle: return _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	# No Plainmon sent out after.
	await _freed_saying(making, [], "A wild Flamon appeared")


func test_a_screen_freed_as_a_pokemon_is_sent_out_hears_no_cry() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var making := func() -> WgBattle: return _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	await _freed_saying(making, [], "Go! Plainmon")


func test_a_screen_freed_as_the_player_runs_away_lets_its_battle_go() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var making := func() -> WgBattle: return _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	await _freed_saying(making, ["ui_down", "ui_right", "ui_accept"], "You got away")


func test_a_screen_freed_as_a_ball_flies_lets_its_battle_go() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	_bag_item(&"poke_ball", &"ball", &"balls")
	_world.bag.config().battle_pockets.assign(["balls"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	screen.run()
	var presses: Array[String] = ["ui_right", "ui_accept"]
	for _step in 3000:
		if (
			presses.is_empty()
			and _world.screens.top() == screen
			and screen._node(screen.ball).visible
		):
			break
		if _world.screens.top() is WgBagScreen:
			_world.press("ui_accept")
		elif screen.phase == &"menu" and not presses.is_empty():
			_world.press(presses.pop_front())
		screen.advance(0.02)
	assert_bool(presses.is_empty()).is_true()
	assert_bool(screen._node(screen.ball).visible).is_true()
	var kept: WeakRef = weakref(battle)
	battle = null
	await _lets_go(kept)


## A battle against a level 5 Flamon a master ball in the bag catches, its
## entry shown.
func _catching() -> WgBattle:
	_world.screens.register(
		&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn"
	)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_bag_item(&"master_ball", &"ball", &"balls", {"always": true})
	_world.bag.config().battle_pockets.assign(["balls"])
	return _world.wild(_world.make(&"flamon", [&"tackle"], 5))


func test_a_screen_freed_as_a_pokemon_is_caught_lets_its_battle_go() -> void:
	await _freed_saying(_catching, ["ui_right", "ui_accept"], "Gotcha")


func test_a_screen_freed_under_a_caught_pokemon_s_entry_lets_its_battle_go() -> void:
	await _freed_under(_catching, ["ui_right", "ui_accept", "ui_accept"], WgPokedexEntryScreen)


func test_a_screen_freed_as_a_caught_pokemon_s_nickname_is_asked_lets_its_battle_go() -> void:
	# BAG, the ball; the entry left.
	await _freed_under(_catching, ["ui_right", "ui_accept", "ui_accept"], WgMessageBox)


func test_a_screen_freed_under_a_caught_pokemon_s_naming_lets_its_battle_go() -> void:
	_world.nickname = "Sparky"
	# BAG, the ball; Yes to a nickname. Neither named nor kept.
	await _freed_under(
		_catching, ["ui_right", "ui_accept", "ui_accept", "ui_accept"], WgNamingScreen
	)


## A battle against a level 10 Flamon at 1 HP, worth 100 base experience.
func _fainting() -> WgBattle:
	_world.species.find(&"flamon").forms[0].base_experience = 100
	var battle := _world.wild(_world.make(&"flamon", [&"splash"], 10))
	battle.sides[1][0].hp = 1
	return battle


func test_a_screen_freed_under_the_level_up_screen_lets_its_battle_go() -> void:
	_world.screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	await _freed_under(_fainting, ["ui_accept", "ui_accept"], WgLevelUpScreen)


func test_a_transition_freed_as_it_plays_lets_its_battle_go() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	_world.battles.play(battle)
	var transition := _world.screens.top() as WgBattleTransition
	assert_object(transition).is_not_null()
	transition.advance(0.5)
	var kept: WeakRef = weakref(battle)
	battle = null
	transition = null
	var heard := _world.fake_audio.played.duplicate()
	_world.root.free()
	assert_array(_world.fake_audio.played).is_equal(heard)
	assert_object(kept.get_ref()).is_null()
	assert_array(_world.screens.stack()).is_empty()
	# The next root, freed after the test.
	_world.root = Node2D.new()
	add_child(_world.root)
