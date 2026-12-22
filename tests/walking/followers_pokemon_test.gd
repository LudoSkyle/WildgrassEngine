extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const DressingFollower := preload("res://tests/support/dressing_follower.gd")

var _world: World
var _player: WgWalker
var _plain: Texture2D
var _shiny: Texture2D
var _shiny_female: Texture2D
var _alolan: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_plain = _texture()
	_shiny = _texture()
	_shiny_female = _texture()
	_alolan = _texture()
	var vulpix := WgSpecies.new()
	vulpix.id = &"vulpix"
	vulpix.forms.append(WgSpeciesForm.new())
	vulpix.forms[0].pictures[&"character"] = _plain
	vulpix.forms[0].pictures[&"character_shiny"] = _shiny
	vulpix.forms[0].pictures[&"character_shiny_female"] = _shiny_female
	vulpix.forms.append(WgSpeciesForm.new())
	vulpix.forms[1].form = 1
	vulpix.forms[1].pictures[&"character"] = _alolan
	_world.species.register(vulpix)
	var ghost := WgSpecies.new()
	ghost.id = &"ghost"
	ghost.forms.append(WgSpeciesForm.new())
	_world.species.register(ghost)
	_world.map({}, Vector2i(20, 20))
	_player = _world.walker(Vector2i(5, 5))
	_world.maps.traveller = _player


func after_test() -> void:
	_world.followers.reset()
	_world.root.free()
	_world.cleanup()


static func _texture() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(128, 128, false, Image.FORMAT_RGBA8))


## Saves `node` as a scene in the sandbox; returns its path.
func _scene(node: Node, file: String) -> String:
	for child: Node in node.get_children():
		child.owner = node
	var packed := PackedScene.new()
	packed.pack(node)
	node.free()
	var path := _world.sandbox.root + file
	ResourceSaver.save(packed, path)
	return path


func _sheet(follower: WgFollower) -> Texture2D:
	return (follower.get_node("Sprite") as WgCharacterSprite).sheet


func test_the_engines_pokemon_shows_its_sheet_stepping_at_the_end_of_the_line() -> void:
	var friend := WgFollower.new()
	_world.followers.add(friend)
	var pokemon := _world.followers.follow_pokemon(&"vulpix")
	var person := WgFollower.new()
	_world.followers.add(person)
	assert_array(_world.followers.line).is_equal([friend, person, pokemon])
	assert_object(_world.followers.pokemon).is_same(pokemon)
	assert_bool(pokemon.always_stepping).is_true()
	assert_bool(pokemon.prints).is_false()
	assert_that(pokemon.species).is_equal(&"vulpix")
	var sprite := pokemon.get_node("Sprite") as WgCharacterSprite
	assert_object(sprite.sheet).is_same(_plain)
	assert_float(sprite.fps).is_equal(6.0)
	assert_object(pokemon.get_parent()).is_same(_player.get_parent())
	assert_bool(pokemon.visible).is_false()


func test_the_form_shiny_and_female_pick_their_pictures() -> void:
	assert_object(_sheet(_world.followers.follow_pokemon(&"vulpix", 0, true))).is_same(_shiny)
	assert_object(_sheet(_world.followers.follow_pokemon(&"vulpix", 0, true, true))).is_same(
		_shiny_female
	)
	assert_object(_sheet(_world.followers.follow_pokemon(&"vulpix", 0, false, true))).is_same(
		_plain
	)
	var alolan := _world.followers.follow_pokemon(&"vulpix", 1)
	assert_object(_sheet(alolan)).is_same(_alolan)
	assert_int(alolan.form).is_equal(1)
	# No form 7: form 0, and it says so.
	assert_int(_world.followers.follow_pokemon(&"vulpix", 7).form).is_equal(0)


func test_a_new_pokemon_takes_the_place_of_the_one_following_which_is_freed() -> void:
	var first := _world.followers.follow_pokemon(&"vulpix")
	var changes := [0]
	_world.followers.line_changed.connect(func() -> void: changes[0] += 1)
	var second := _world.followers.follow_pokemon(&"vulpix", 1)
	assert_bool(is_instance_valid(first)).is_false()
	assert_array(_world.followers.line).is_equal([second])
	_world.followers.stop_pokemon()
	assert_bool(is_instance_valid(second)).is_false()
	assert_array(_world.followers.line).is_empty()
	assert_object(_world.followers.pokemon).is_null()
	assert_int(changes[0]).is_greater(1)


func test_an_unknown_species_or_one_without_a_sheet_is_logged_and_nobody_follows() -> void:
	var nodes := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var before := _world.followers.follow_pokemon(&"vulpix")
	assert_object(_world.followers.follow_pokemon(&"missingno")).is_null()
	assert_bool(is_instance_valid(before)).is_false()
	assert_object(_world.followers.follow_pokemon(&"ghost")).is_null()
	assert_float(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)).is_equal(nodes)
	assert_array(_world.followers.line).is_empty()
	assert_array(_world.logged).contains(
		[
			"ERROR no species 'missingno' to follow",
			"ERROR 'ghost' has no character picture to follow with"
		]
	)


func test_a_games_scene_and_its_own_dressing() -> void:
	var scaled := WgFollower.new()
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	sprite.scale = Vector2(0.9, 0.9)
	scaled.add_child(sprite)
	_world.followers.pokemon_scene = _scene(scaled, "scaled.tscn")
	var pokemon := _world.followers.follow_pokemon(&"vulpix")
	assert_object(_sheet(pokemon)).is_same(_plain)
	assert_float((pokemon.get_node("Sprite") as Node2D).scale.x).is_equal_approx(0.9, 0.001)
	var own := DressingFollower.new()
	_world.followers.pokemon_scene = _scene(own, "own.tscn")
	var dressed := _world.followers.follow_pokemon(&"vulpix", 1, true, false)
	assert_array(dressed.get(&"dressed")).is_equal([1, true, false])
	_world.followers.pokemon_scene = _scene(Node2D.new(), "wrong.tscn")
	assert_object(_world.followers.follow_pokemon(&"vulpix")).is_null()
	assert_str(_world.logged.back()).contains("must be a scene whose root is a WgFollower")


func test_the_part_saves_the_line_and_puts_it_back_hidden() -> void:
	var friend := WgFollower.new()
	friend.name = "Friend"
	var friend_path := _scene(friend, "friend.tscn")
	_world.followers.add((load(friend_path) as PackedScene).instantiate())
	var coded := WgFollower.new()
	coded.name = "Coded"
	_world.followers.add(coded)
	_world.followers.follow_pokemon(&"vulpix", 1, true, true)
	_world.followers.enabled = false
	var saved := _world.followers.state()
	assert_dict(saved).is_equal(
		{
			"enabled": false,
			"people": [friend_path],
			"party": false,
			"count": 1,
			"chosen_only": false,
			"chosen": -1,
			"pokemon": {"species": "vulpix", "form": 1, "shiny": true, "female": true}
		}
	)
	assert_str(_world.logged.back()).contains("Coded was made in code: it is not saved")
	_world.followers.restore(JSON.parse_string(JSON.stringify(saved)))
	assert_bool(_world.followers.enabled).is_false()
	assert_object(_world.followers.line[0].get_parent()).is_null()
	saved["enabled"] = true
	_world.followers.restore(JSON.parse_string(JSON.stringify(saved)))
	var line := _world.followers.line
	assert_int(line.size()).is_equal(2)
	assert_str(line[0].scene_file_path).is_equal(friend_path)
	assert_that(line[1].species).is_equal(&"vulpix")
	assert_array([line[1].form, line[1].shiny, line[1].female]).is_equal([1, true, true])
	assert_bool(is_instance_valid(coded)).is_false()
	assert_object(line[1].get_parent()).is_same(_player.get_parent())
	assert_that(line[1].cell).is_equal(Vector2i(5, 5))
	assert_bool(line[1].visible).is_false()


func test_a_new_game_empties_the_line_and_turns_following_on() -> void:
	var pokemon := _world.followers.follow_pokemon(&"vulpix")
	var friend := WgFollower.new()
	_world.followers.add(friend)
	_world.followers.enabled = false
	_world.followers.reset()
	assert_array(_world.followers.line).is_empty()
	assert_bool(is_instance_valid(pokemon)).is_false()
	assert_bool(is_instance_valid(friend)).is_false()
	assert_bool(_world.followers.enabled).is_true()
	_world.followers.restore({"people": ["res://nowhere.tscn"]})
	assert_array(_world.followers.line).is_empty()
	assert_str(_world.logged.back()).contains(
		"the saved follower 'res://nowhere.tscn' is not a WgFollower scene"
	)


## A Pokémon of the party, written by hand.
func _member(form := 0, shiny := false, female := false) -> WgPokemon:
	var made := WgPokemon.new()
	made.species = &"vulpix"
	made.form = form
	made.set_shiny(shiny)
	made.gender = WgPokemon.Gender.FEMALE if female else WgPokemon.Gender.MALE
	made.level = 5
	made.hp = 10
	return made


func test_following_the_party_s_first_alive_off_by_default_and_saved() -> void:
	var plain := _member()
	_world.party.add(plain)
	assert_bool(_world.followers.follow_party).is_false()
	assert_object(_world.followers.pokemon).is_null()
	_world.followers.follow_party = true
	var first := _world.followers.pokemon
	assert_that(first.species).is_equal(&"vulpix")
	assert_object(_sheet(first)).is_same(_plain)
	_world.party.add(_member(0, true, true))
	assert_object(_world.followers.pokemon).is_same(first)
	_world.party.swap(0, 1)
	assert_object(_sheet(_world.followers.pokemon)).is_same(_shiny_female)
	_world.party.at(0).steps_left = 5
	_world.party.at(1).set_hp(0)
	_world.party.add(_member(1))
	assert_object(_sheet(_world.followers.pokemon)).is_same(_alolan)
	_world.party.remove(2)
	assert_object(_world.followers.pokemon).is_null()
	_world.party.heal()
	assert_object(_sheet(_world.followers.pokemon)).is_same(_plain)
	plain.gender = WgPokemon.Gender.FEMALE
	_world.party.swap(1, 1)
	assert_bool(_world.followers.pokemon.female).is_true()
	var saved: Variant = JSON.parse_string(JSON.stringify(_world.followers.state()))
	assert_bool(saved["party"]).is_true()
	_world.followers.reset()
	assert_bool(_world.followers.follow_party).is_false()
	assert_object(_world.followers.pokemon).is_null()
	_world.followers.restore(saved)
	assert_bool(_world.followers.follow_party).is_true()
	assert_object(_sheet(_world.followers.pokemon)).is_same(_plain)
	_world.followers.follow_party = false
	_world.party.reset()
	assert_object(_sheet(_world.followers.pokemon)).is_same(_plain)


func test_the_line_is_put_back_on_the_player_s_cell_hidden() -> void:
	var pokemon := _world.followers.follow_pokemon(&"vulpix")
	pokemon.place_at(Vector2i(9, 9))
	pokemon.show()
	_world.followers.put_back()
	assert_that(pokemon.cell).is_equal(_player.cell)
	assert_bool(pokemon.visible).is_false()


## The party's Pokémon the line shows, in order.
func _shown() -> Array:
	return _world.followers.line.map(func(shown: WgFollower) -> Variant: return shown.party_pokemon)


func test_the_party_s_first_count_alive_follow_in_its_order() -> void:
	var first := _member()
	var egg := _member()
	egg.steps_left = 5
	var fainted := _member()
	fainted.set_hp(0)
	var second := _member(1)
	var third := _member(0, true, true)
	for member: WgPokemon in [first, egg, fainted, second, third]:
		_world.party.add(member)
	assert_array(_world.party.alive(2)).is_equal([first, second])
	assert_array(_world.party.alive()).is_equal([first, second, third])
	assert_array(_world.party.alive(0)).is_empty()
	_world.followers.follow_party = true
	assert_int(_world.followers.pokemon_count).is_equal(1)
	assert_array(_shown()).is_equal([first])
	var leading := _world.followers.pokemon
	_world.followers.pokemon_count = 3
	assert_array(_world.followers.followed()).is_equal([first, second, third])
	assert_array(_shown()).is_equal([first, second, third])
	# The one already following walks on; those joining wait on the cell.
	assert_object(_world.followers.at(0)).is_same(leading)
	assert_object(_sheet(_world.followers.at(1))).is_same(_alolan)
	assert_object(_sheet(_world.followers.at(2))).is_same(_shiny_female)
	assert_object(_world.followers.at(3)).is_null()
	assert_object(_world.followers.at(-1)).is_null()
	_world.followers.pokemon_count = 9
	assert_array(_shown()).is_equal([first, second, third])
	# The same look, another Pokémon: it follows in its place.
	var twin := _member()
	_world.party.put(0, twin)
	twin.gender = first.gender
	twin.set_shiny(first.is_shiny())
	_world.party.swap(0, 0)
	assert_object(_shown()[0]).is_same(twin)
	_world.party.put(0, first)
	# Its species changed (an evolution): made again, here with no picture.
	first.species = &"ghost"
	_world.party.swap(0, 0)
	assert_array(_shown()).is_empty()
	first.species = &"vulpix"
	_world.party.swap(0, 0)
	assert_array(_shown()).is_equal([first, second, third])
	# Better than the reference: a fainted lead does not hide the line.
	first.set_hp(0)
	_world.party.swap(0, 0)
	_world.followers.pokemon_count = 1
	assert_array(_shown()).is_equal([second])
	_world.followers.pokemon_count = -2
	assert_int(_world.followers.pokemon_count).is_equal(0)
	assert_array(_world.followers.line).is_empty()
	_world.followers.follow_party = false
	_world.followers.pokemon_count = 2
	assert_array(_world.followers.followed()).is_empty()
	assert_array(_world.followers.line).is_empty()


func test_the_chosen_one_follows_alone_kept_while_fainted_or_away() -> void:
	var first := _member()
	var chosen := _member(1)
	_world.party.add(first)
	_world.party.add(chosen)
	_world.followers.follow_party = true
	_world.followers.follow_chosen = true
	assert_array(_world.followers.line).is_empty()
	_world.followers.chosen = chosen
	assert_array(_shown()).is_equal([chosen])
	chosen.set_hp(0)
	_world.party.swap(0, 0)
	assert_array(_world.followers.line).is_empty()
	assert_object(_world.followers.chosen).is_same(chosen)
	_world.party.heal()
	assert_array(_shown()).is_equal([chosen])
	_world.party.remove(1)
	assert_array(_world.followers.line).is_empty()
	assert_object(_world.followers.chosen).is_same(chosen)
	_world.party.add(chosen)
	assert_array(_shown()).is_equal([chosen])
	chosen.steps_left = 3
	_world.party.swap(0, 0)
	assert_array(_world.followers.line).is_empty()
	chosen.steps_left = 0
	_world.followers.follow_chosen = false
	assert_array(_shown()).is_equal([first])
	_world.followers.chosen = null
	_world.followers.follow_chosen = true
	assert_array(_world.followers.line).is_empty()


func test_the_count_and_the_chosen_one_are_saved_by_its_place() -> void:
	var first := _member()
	var chosen := _member(1)
	_world.party.add(first)
	_world.party.add(chosen)
	_world.followers.follow_party = true
	_world.followers.pokemon_count = 2
	_world.followers.chosen = chosen
	_world.followers.follow_chosen = true
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_world.followers.state()))
	assert_array([int(saved["count"]), saved["chosen_only"], int(saved["chosen"])]).is_equal(
		[2, true, 1]
	)
	assert_bool(saved.has("pokemon")).is_false()
	_world.followers.reset()
	(
		assert_array(
			[
				_world.followers.pokemon_count,
				_world.followers.follow_chosen,
				_world.followers.chosen,
				_world.followers.follow_party
			]
		)
		. is_equal([1, false, null, false])
	)
	_world.followers.restore(saved)
	assert_object(_world.followers.chosen).is_same(chosen)
	assert_array(_shown()).is_equal([chosen])
	_world.followers.follow_chosen = false
	assert_array(_shown()).is_equal([first, chosen])
	# A save made before them: one follows, none chosen.
	_world.followers.restore({"party": true})
	(
		assert_array(
			[
				_world.followers.pokemon_count,
				_world.followers.follow_chosen,
				_world.followers.chosen
			]
		)
		. is_equal([1, false, null])
	)
	assert_array(_shown()).is_equal([first])
	_world.followers.restore({"party": true, "chosen": 5})
	assert_object(_world.followers.chosen).is_null()


## Vulpix (form 0) evolves after `steps` steps of the player.
func _counting_steps(steps := 1000) -> void:
	_world.species.find(&"vulpix").forms[0].evolutions.assign(
		[{"species": &"ghost", "form": 0, "conditions": [{"type": &"steps", "value": steps}]}]
	)


## Each step of the player ended, counted or not.
func _walk(steps: int) -> void:
	for index in steps:
		_world.walkers.traveller_stepped.emit(index % 2 == 0)


func test_the_party_s_followers_whose_evolution_counts_steps_count_each_step() -> void:
	_counting_steps()
	var first := _member()
	var second := _member()
	_world.party.add(first)
	_world.party.add(second)
	_walk(2)
	assert_array([first.evolution_count, second.evolution_count]).is_equal([0, 0])
	_world.followers.follow_party = true
	_walk(3)
	assert_array([first.evolution_count, second.evolution_count]).is_equal([3, 0])
	_world.followers.pokemon_count = 2
	_walk(1)
	assert_array([first.evolution_count, second.evolution_count]).is_equal([4, 1])
	_world.followers.enabled = false
	_walk(1)
	assert_array([first.evolution_count, second.evolution_count]).is_equal([4, 1])
	_world.followers.enabled = true
	# A fainted one does not follow: it counts nothing.
	first.set_hp(0)
	_world.party.swap(0, 0)
	_walk(1)
	assert_array([first.evolution_count, second.evolution_count]).is_equal([4, 2])


func test_only_the_chosen_one_counts_and_only_if_its_evolution_counts_steps() -> void:
	_counting_steps()
	var first := _member()
	var chosen := _member()
	_world.party.add(first)
	_world.party.add(chosen)
	_world.followers.follow_party = true
	_world.followers.follow_chosen = true
	_world.followers.chosen = chosen
	_walk(2)
	assert_array([first.evolution_count, chosen.evolution_count]).is_equal([0, 2])
	# Its form has no evolutions of its own: form 0's, as the config says.
	chosen.form = 1
	_walk(1)
	assert_int(chosen.evolution_count).is_equal(3)
	_world.party.config().evolutions_of = "own"
	_walk(1)
	assert_int(chosen.evolution_count).is_equal(3)
	_world.party.config().evolutions_of = "own_or_zero"
	# An evolution by another condition counts no steps.
	_world.species.find(&"vulpix").forms[0].evolutions.assign(
		[{"species": &"ghost", "form": 0, "conditions": [{"type": &"min_level", "value": 9}]}]
	)
	_walk(1)
	assert_int(chosen.evolution_count).is_equal(3)


func test_an_evolution_by_steps_holds_once_its_count_reached_the_number() -> void:
	_counting_steps(3)
	var vulpix := _member()
	_world.party.add(vulpix)
	_world.followers.follow_party = true
	_walk(2)
	assert_dict(_world.party.evolution_of(vulpix)).is_empty()
	_walk(1)
	assert_that(_world.party.evolution_of(vulpix).get("species")).is_equal(&"ghost")
	assert_int(WgPokemon.from_data(vulpix.to_data()).evolution_count).is_equal(3)


func test_guests_follow_after_the_party_s_the_able_ones_and_are_not_saved() -> void:
	var mine := _member()
	_world.party.add(mine)
	_world.followers.follow_party = true
	var friend := _member()
	var fainted := _member()
	fainted.hp = 0
	_world.followers.guests = [fainted, friend] as Array[WgPokemon]
	var shown := func() -> Array:
		return _world.followers.line.map(
			func(follower: WgFollower) -> WgPokemon: return follower.party_pokemon
		)
	assert_array(shown.call()).is_equal([mine, friend])
	var kept := _world.followers.at(1)
	# The party changing makes none of them again, and stands before them.
	var second := _member()
	_world.party.add(second)
	_world.followers.pokemon_count = 2
	assert_array(shown.call()).is_equal([mine, second, friend])
	assert_object(_world.followers.at(2)).is_same(kept)
	assert_array(_world.followers.followed()).is_equal([mine, second])
	# Held, the line keeps its looks: only those too many leave.
	_world.followers.held = true
	second.form = 1
	_world.party.changed.emit()
	assert_int(_world.followers.at(1).form).is_equal(0)
	_world.followers.guests = [] as Array[WgPokemon]
	assert_array(shown.call()).is_equal([mine, second])
	_world.followers.held = false
	assert_int(_world.followers.at(1).form).is_equal(1)
	_world.followers.guests = [friend] as Array[WgPokemon]
	_world.followers.restore(_world.followers.state())
	assert_array(shown.call()).is_equal([mine, second])
	_world.followers.guests = [friend] as Array[WgPokemon]
	_world.followers.at(2).free()
	await get_tree().process_frame
	assert_array(shown.call()).is_equal([mine, second])
