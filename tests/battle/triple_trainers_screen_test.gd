extends GdUnitTestSuite

# Trainers fighting three at a time on the battle screen (feature 33, a
# triple): `start_trainer` with a third trainer (`third`), or one whose
# `triple` is on; their pictures, their words, the money won; the box's
# third line coming up as the reference's; a wild encounter of three. The
# logic: triple_trainers_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")
const ScreenMessage := preload("res://addons/wildgrass/battle/battle_screen_message.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var blast := WgMove.new()
	blast.id = &"blast"
	blast.name = "Blast"
	blast.type = &"normal"
	blast.category = WgMove.Category.PHYSICAL
	blast.power = 40
	blast.accuracy = 0
	blast.pp = 10
	blast.target = &"all_foe"
	_world.moves.register(blast)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A trainer registered: `title` `name`, its `species` at level 2, its
## `money`.
func _trainer(title: String, name: String, species: Array, money: int) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = StringName(name.to_lower())
	trainer.title = title
	trainer.name = name
	trainer.money = money
	trainer.picture = _world.picture
	for id: StringName in species:
		trainer.party.append({"species": id, "level": 2, "moves": [&"tackle"]})
	_world.battles.trainers.register(trainer)
	return trainer


## The player's Plainmon, strong, using Blast on every foe at once.
func _party() -> void:
	_world.add_party([_world.make(&"plainmon", [&"blast"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])


func _start(id: StringName, options := {}) -> StringName:
	return await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(id, options)
	)


## Records, at the challenge, each trainer picture's `[shown, place]`, and
## the battle.
func _pictures(seen: Array) -> void:
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.said.connect(
			func(text: String) -> void:
				if text.begins_with("You are challenged"):
					seen.append(screen.battle)
					for path in screen.trainer_pictures:
						var sprite := screen.get_node(path) as Sprite2D
						seen.append([sprite.visible, sprite.position])
		)


func test_three_trainers_come_together_each_picture_at_a_quarter_of_the_screen() -> void:
	_trainer("Twins", "Amy", [&"flamon"], 10)
	_trainer("Ace", "Lou", [&"birdmon"], 20)
	_trainer("Kid", "Kim", [&"icemon"], 30)
	_party()
	var seen := []
	_pictures(seen)
	_world.bag.add_money(1000)
	assert_str(await _start(&"amy", {"with": &"lou", "third": &"kim"})).is_equal("won")
	assert_bool((seen[0] as WgBattle).setup.triple).is_true()
	(
		assert_array(seen.slice(1))
		. is_equal(
			[
				# At the screen's quarters, in the middle of the band.
				[true, Vector2(80, 119)],
				[true, Vector2(160, 119)],
				[true, Vector2(240, 119)]
			]
		)
	)
	(
		assert_array(_world.heard)
		. contains(
			[
				"You are challenged by Twins Amy, Ace Lou and Kid Kim!",
				# Sent together: one box, a line each, as the reference's.
				"Twins Amy sent out Flamon!\nAce Lou sent out Birdmon!\nKid Kim sent out Icemon!",
				"You defeated Twins Amy!\nYou defeated Ace Lou!\nYou defeated Kid Kim!",
				"Red received $120 for winning!"
			]
		)
	)
	assert_int(_world.bag.money).is_equal(1120)


func test_a_lone_trainer_of_three_stands_in_the_middle_and_sends_its_three_together() -> void:
	var amy := _trainer("Twins", "Amy", [&"flamon", &"birdmon", &"icemon"], 10)
	amy.triple = true
	amy.double = true
	_party()
	var seen := []
	_pictures(seen)
	assert_str(await _start(&"amy")).is_equal("won")
	assert_bool((seen[0] as WgBattle).setup.triple).is_true()
	# One artwork, in the middle.
	assert_array(seen.slice(1, 3)).is_equal([[true, Vector2(160, 119)], [false, Vector2.ZERO]])
	assert_array(_world.heard).contains(
		[
			"You are challenged by Twins Amy!",
			"Twins Amy sent out Flamon, Birdmon, and Icemon!",
			"You defeated Twins Amy!"
		]
	)


func test_a_trainer_of_three_beside_a_plain_one_fights_double() -> void:
	var amy := _trainer("Twins", "Amy", [&"flamon", &"birdmon"], 10)
	amy.triple = true
	_trainer("Ace", "Lou", [&"icemon"], 20)
	_party()
	var seen := []
	_pictures(seen)
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _start(&"amy", {"with": &"lou"})).is_equal("won")
	var setup := (seen[0] as WgBattle).setup
	assert_array([setup.triple, setup.double]).is_equal([false, true])


func test_beside_an_ally_a_trainer_of_three_deals_the_player_s_at_the_ends() -> void:
	var amy := _trainer("Twins", "Amy", [&"flamon", &"birdmon", &"icemon"], 10)
	amy.triple = true
	_trainer("Ace", "Lou", [&"aquamon"], 0)
	_world.add_party(
		[_world.make(&"plainmon", [&"blast"], 100), _world.make(&"leafmon", [&"blast"], 100)]
	)
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	var places := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.said.connect(
			func(_text: String) -> void:
				if places.is_empty() and screen.battle.active(0, 2) != null:
					for position in 3:
						places.append(screen.battle.active(0, position).pokemon.species)
		)
	assert_str(await _start(&"amy", {"ally": &"lou"})).is_equal("won")
	assert_array(places).is_equal([&"plainmon", &"aquamon", &"leafmon"])


func test_a_third_line_comes_up_at_confirm_the_box_sliding_a_line() -> void:
	_trainer("Twins", "Amy", [&"flamon"], 10)
	_trainer("Ace", "Lou", [&"birdmon"], 20)
	_trainer("Kid", "Kim", [&"icemon"], 30)
	_party()
	var seen := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		var shown := screen.get_node(screen.message) as Label
		var prompt := screen.get_node(screen.prompt) as CanvasItem
		var from := shown.position.y
		screen.ticked.connect(
			func(_seconds: float) -> void:
				if not shown.text.contains("Lou sent out"):
					return
				var clip := shown.material as ShaderMaterial
				var top: Variant = clip.get_shader_parameter(&"top") if clip != null else null
				var at := [shown.text, shown.visible_characters, prompt.visible]
				seen.append(at + [from - shown.position.y, top, shown.get_global_rect().position.y])
		)
	assert_str(await _start(&"amy", {"with": &"lou", "third": &"kim"})).is_equal("won")
	var first := "Twins Amy sent out Flamon!"
	var second := "Ace Lou sent out Birdmon!"
	var third := "Kid Kim sent out Icemon!"
	var pages := []
	for each: Array in seen:
		if pages.is_empty() or pages.back() != each[0]:
			pages.append(each[0])
	assert_array(pages).is_equal(
		[first + "\n" + second, "\n".join([first, second, third]), second + "\n" + third]
	)
	var before: Array = seen.filter(func(each: Array) -> bool: return each[0] == pages[0]).back()
	# Written, the prompt waits for Confirm.
	assert_array(before.slice(1, 3)).is_equal([-1, true])
	var gone := []
	for each: Array in seen.filter(func(each: Array) -> bool: return each[0] == pages[1]):
		# The third unwritten, no prompt, the text's top cutting the line going.
		assert_array(each.slice(1, 3)).is_equal([first.length() + 1 + second.length(), false])
		assert_float(each[4]).is_equal(each[5] + each[3])
		gone.append(each[3])
	# 60 pixels a second, the reference's: 6 a tick of 0.1.
	var moved := gone.filter(func(offset: float) -> bool: return offset > 0.0)
	assert_array(moved.slice(0, 2)).is_equal([6.0, 12.0])
	var after: Array = seen.filter(func(each: Array) -> bool: return each[0] == pages[2])[0]
	# Back in its place, the line before above, the third written from its start.
	assert_array([after[2], after[3], after[4]]).is_equal([false, 0.0, null])
	assert_int(after[1]).is_greater_equal(second.length() + 1)


func test_a_horde_of_five_fights_three_at_a_time_a_fallen_one_s_place_taken() -> void:
	_party()
	_world.inputs.append_array(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	var found := {"species": &"flamon", "level": 2, "others": []}
	for id: StringName in [&"birdmon", &"icemon", &"aquamon", &"mudmon"]:
		(found["others"] as Array).append({"species": id, "level": 2})
	var seen := []
	_world.opened = func(screen: WgBattleScreen) -> void: seen.append(screen.battle)
	var result := await _world.run(
		func() -> StringName: return await _world.battles.start_wild(found)
	)
	assert_str(result).is_equal("won")
	assert_str(_world.heard[0]).is_equal("A wild Flamon, Birdmon and Icemon appeared!")
	var battle := seen[0] as WgBattle
	var foes := []
	for pokemon: WgPokemon in battle.setup.sides[1]:
		foes.append(pokemon.species)
	assert_array(foes).is_equal([&"flamon", &"birdmon", &"icemon", &"aquamon", &"mudmon"])
	assert_bool(battle.setup.triple).is_true()
	# The three fall to Blast; the two others come, each in a fallen one's
	# place, then fall in turn.
	var came := _world.heard.filter(
		func(line: String) -> bool:
			return line in ["A wild Aquamon appeared!", "A wild Mudmon appeared!"]
	)
	assert_int(came.size()).is_equal(2)
	for battler: WgBattler in battle.sides[1]:
		assert_bool(battler.is_alive()).is_false()
	(
		assert_array(_world.logged.filter(func(line: String) -> bool: return "horde" in line))
		. is_empty()
	)


func test_three_pokemon_ready_each_keeps_what_the_battle_did_to_it() -> void:
	_party()
	var ready := []
	for id: StringName in [&"flamon", &"birdmon", &"icemon"]:
		ready.append(_world.make(id, [&"tackle"], 2))
	var found := {"pokemon": ready[0], "others": [{"pokemon": ready[1]}, {"pokemon": ready[2]}]}
	var result := await _world.run(
		func() -> StringName: return await _world.battles.start_wild(found)
	)
	assert_str(result).is_equal("won")
	var hps := []
	for pokemon: WgPokemon in ready:
		hps.append(pokemon.hp)
	assert_array(hps).is_equal([0, 0, 0])
