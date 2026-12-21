extends GdUnitTestSuite

# Studio's script words for tools (feature 31): fishing and smashing as the
# reference's scripts ask, rods only in water faced, the system tag faced.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")
const StudioWildBattle := preload("res://addons/wildgrass/studio/studio_wild_battle.gd")
const StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")

var _world: World
var _player: WgWalker
var _node: WgEncounters
var _met: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_met = []
	var magikarp := WgSpecies.new()
	magikarp.id = &"magikarp"
	magikarp.name = "Magikarp"
	var form := WgSpeciesForm.new()
	form.female_rate = -1.0
	form.base_stats.assign(
		{
			&"hp": 40,
			&"attack": 40,
			&"defense": 40,
			&"speed": 40,
			&"special_attack": 40,
			&"special_defense": 40
		}
	)
	form.abilities.assign([&"swift_swim"])
	magikarp.forms.append(form)
	_world.species.register(magikarp)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	# A pond, 3 to 8, and one cell alone.
	var cells := {}
	for x in range(3, 9):
		for y in range(3, 9):
			cells[Vector2i(x, y)] = T.POND
	cells[Vector2i(10, 1)] = T.POND
	cells[Vector2i(1, 10)] = T.SEA
	_world.map(cells, Vector2i(12, 12))
	_player = _world.walker(Vector2i(2, 5), WgPlayerInput.new())
	_world.maps.traveller = _player
	_player.turn(Vector2i.RIGHT)
	_player.advance(0.3)
	_node = WgEncounters.new()
	var rod := WgEncounterTable.new()
	rod.id = &"rod"
	rod.terrain = &"pond"
	rod.tool = &"old_rod"
	rod.pokemon.assign([{"species": &"magikarp", "min_level": 5}])
	_node.tables.append(rod)
	_world.maps.current.add_child(_node)
	_world.party.add(_world.pokemon.make(&"magikarp", 10, {"nature": &"hardy"}))
	_world.encounters.start = func(pokemon: Dictionary) -> void:
		_met.append("%s %d" % [pokemon["species"], pokemon["level"]])
	_world.encounters.seed(4)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_reference_s_script_words_fish_and_smash() -> void:
	var words := StudioWildBattle.new(_world.encounters, _player)
	(
		assert_array(
			[words.any_fish(&"normal"), words.any_fish(&"super"), words.any_hidden_pokemon(&"rock")]
		)
		. is_equal([true, false, false])
	)
	assert_object(words.any_fish(&"normal", true)).is_null()
	assert_str(_world.encounters.pending["species"]).is_equal("magikarp")
	var bites := 0
	for _try in 1000:
		bites += 1 if words.check_fishing_chances(&"normal") else 0
	assert_int(bites).is_between(260, 400)
	assert_bool(StudioWildBattle.new(null, _player).any_fish(&"normal")).is_false()


func test_rock_smash_on_regular_ground_and_rods_only_in_water_faced() -> void:
	_player.place_at(Vector2i(1, 5))
	_player.turn(Vector2i.LEFT)
	_player.advance(0.3)
	assert_array(_world.encounters.faced(_player)).is_equal([WgEncounterTable.GROUND, 0])
	var rock := WgEncounterTable.new()
	rock.id = &"rock"
	rock.terrain = WgEncounterTable.GROUND
	rock.tool = &"rock_smash"
	rock.pokemon.assign([{"species": &"magikarp", "min_level": 7}])
	var land_rod := WgEncounterTable.new()
	land_rod.id = &"land_rod"
	land_rod.terrain = WgEncounterTable.GROUND
	land_rod.tool = &"old_rod"
	land_rod.pokemon.assign([{"species": &"magikarp", "min_level": 9}])
	_node.tables.append_array([rock, land_rod])
	var words := StudioWildBattle.new(_world.encounters, _player)
	assert_bool(words.any_hidden_pokemon(&"rock")).is_true()
	assert_int(_world.encounters.draw_facing(_player, &"rock_smash")["level"]).is_equal(7)
	_world.encounters.take_pending()
	# The reference's rods fish only in water faced: a pond or the sea.
	assert_bool(_world.encounters.can_draw_facing(_player, &"old_rod")).is_true()
	assert_bool(words.any_fish(&"normal")).is_false()
	assert_that(words.any_fish(&"normal", true)).is_equal(false)
	assert_dict(_world.encounters.pending).is_empty()
	_player.place_at(Vector2i(2, 5))
	_player.turn(Vector2i.RIGHT)
	_player.advance(0.3)
	assert_bool(words.any_fish(&"normal")).is_true()
	var sea := WgEncounterTable.new()
	sea.id = &"sea"
	sea.terrain = &"ocean"
	sea.tool = &"good_rod"
	sea.pokemon.assign([{"species": &"magikarp", "min_level": 11}])
	_node.tables.append(sea)
	_player.place_at(Vector2i(1, 9))
	_player.turn(Vector2i.DOWN)
	_player.advance(0.3)
	assert_bool(words.any_fish(&"super")).is_true()


func test_the_system_tag_faced_by_the_reference_s_number() -> void:
	var tiles := FakeTiles.new(_world.logger, _world.config, _world.hooks, _world.maps)
	tiles.tags[_player.cell + _player.facing] = "headbutt"
	_world.events.tiles = tiles
	var seen := StudioCharacter.new(_player, _world.events)
	assert_int(seen.front_system_tag).is_equal(388)
	_player.turn(Vector2i.LEFT)
	_player.advance(0.3)
	assert_int(seen.front_system_tag).is_equal(0)


class FakeTiles:
	extends WgTilesService
	var tags := {}

	func data(cell: Vector2i, _data_name: StringName) -> Variant:
		return tags.get(cell)


func test_start_battle_and_init_battle_as_the_reference_s() -> void:
	var called := []
	var call_wild := func(...args: Array) -> void: called.append(args)
	var words := StudioWildBattle.new(
		_world.encounters, _player, _world.events, Callable(), call_wild
	)
	words.start_battle(&"magikarp")
	words.start_battle(&"magikarp", 12, &"magikarp", 13)
	assert_array(called).is_equal([[&"magikarp", 70], [&"magikarp", 12, &"magikarp", 13]])
	# Kept for the next event's wild battle: by number, then a Pokémon ready.
	(_world.species.find(&"magikarp") as WgSpecies).number = 129
	words.init_battle(129, 12, &"magikarp", 13)
	assert_dict(_world.encounters.take_pending()).is_equal(
		{"species": &"magikarp", "level": 12, "others": [{"species": &"magikarp", "level": 13}]}
	)
	var ready := _world.pokemon.make(&"magikarp", 30)
	words.init_battle(ready)
	assert_dict(_world.encounters.take_pending()).is_equal(
		{"pokemon": ready, "species": &"magikarp"}
	)
	# No battle to play: logged, nothing else.
	StudioWildBattle.new(_world.encounters, _player, _world.events).start_battle(&"magikarp")
	assert_array(_world.logged).is_not_empty()


func test_available_the_amount_and_the_fishing_chain_as_the_reference_s() -> void:
	var words := StudioWildBattle.new(_world.encounters, _player, _world.events)
	assert_bool(words.available()).is_false()
	var ground := WgEncounterTable.new()
	ground.id = &"ground"
	ground.terrain = WgEncounterTable.GROUND
	ground.count = 3
	ground.steps = 30
	ground.pokemon.assign([{"species": &"magikarp", "min_level": 5, "max_level": 9}])
	_node.tables.append(ground)
	assert_bool(words.available()).is_true()
	# Under a Repel, all below the party's first's level 10: none.
	_world.encounters.repel_steps = 50
	assert_bool(words.available()).is_false()
	ground.pokemon[0]["max_level"] = 10
	assert_bool(words.available()).is_true()
	ground.pokemon[0]["max_level"] = 9
	# A roaming Pokémon there comes out under a Repel.
	var roaming := _world.pokemon.make(&"magikarp", 40)
	_world.encounters.roaming.add(roaming, [_world.maps.current_id], WgEncounterTable.GROUND)
	assert_bool(words.available()).is_true()
	_world.encounters.roaming.remove(roaming)
	_world.encounters.draw_facing(_player, &"old_rod")
	assert_bool(words.available()).is_true()
	_world.party.at(0).set_hp(0)
	assert_bool(words.available()).is_false()
	# The amount: the group's count, raised by a trainer beside the player.
	var horde := WgEncounterTable.new()
	horde.id = &"horde"
	horde.count = 5
	_world.encounters.register(horde)
	_world.encounters.allied = func() -> Array: return [&"ally"]
	var amounts := [
		words.encounter_amount(_node.tables[0]),
		words.encounter_amount(ground),
		words.encounter_amount(&"horde"),
		words.encounter_amount(&"none"),
	]
	assert_array(amounts).is_equal([2, 3, 5, 1])
	# The fishing chain, 20 at most; ended; the countdowns drawn again.
	_world.encounters.fishing_chain = 25
	assert_int(words.compute_fishing_chain()).is_equal(20)
	words.reset_encounters_history()
	assert_int(words.compute_fishing_chain()).is_equal(0)
	_world.encounters.seed(9)
	_world.encounters.redraw()
	var before := _world.encounters.countdown(WgEncounterTable.GROUND)
	_world.encounters.seed(11)
	words.load_groups()
	var drawn := _world.encounters.countdown(WgEncounterTable.GROUND)
	_world.encounters.seed(11)
	_world.encounters.redraw()
	assert_array([drawn == before, drawn]).is_equal(
		[false, _world.encounters.countdown(WgEncounterTable.GROUND)]
	)
	# `is_roaming?` as `roaming?`.
	var roamer := _world.pokemon.make(&"magikarp", 40)
	assert_bool(words.is_roaming(roamer)).is_false()
	_world.encounters.roaming.add(roamer, [&"route_5"])
	assert_bool(words.is_roaming(roamer)).is_true()
