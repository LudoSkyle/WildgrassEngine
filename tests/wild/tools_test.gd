extends GdUnitTestSuite

# Tools (feature 31): a rod's bite as the reference's, a rod, Rock Smash or
# Headbutt drawing from the cell faced, the Pokémon kept for an event's wild
# battle; the reference's script words for them.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")
const Events := preload("res://tests/events/events_test.gd")
const StudioWildBattle := preload("res://addons/wildgrass/studio/studio_wild_battle.gd")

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


func _bites(count: int, rod := &"old_rod") -> int:
	var bites := 0
	for _try in count:
		bites += 1 if _world.encounters.fishing_bite(_player, rod) else 0
	return bites


func test_a_bite_by_the_rod_the_lead_and_the_cells_around() -> void:
	# One cell around is not the pond (the player's): 30 % × 1.1.
	assert_int(_bites(2000)).is_between(590, 730)
	assert_int(_bites(2000, &"super_rod")).is_between(1240, 1400)
	_world.party.at(0).ability = &"sticky_hold"
	assert_int(_bites(2000)).is_between(910, 1070)
	# Three or more around not its water: always.
	_player.place_at(Vector2i(10, 2))
	_player.turn(Vector2i.UP)
	_player.advance(0.3)
	assert_int(_bites(50)).is_equal(50)


func test_a_tool_draws_from_the_cell_faced_kept_for_the_wild_battle() -> void:
	(
		assert_array(
			[
				_world.encounters.can_draw_facing(_player, &"old_rod"),
				_world.encounters.can_draw_facing(_player, &"good_rod")
			]
		)
		. is_equal([true, false])
	)
	assert_dict(_world.encounters.draw_facing(_player, &"old_rod")).contains_key_value(
		"species", &"magikarp"
	)
	assert_str(_world.encounters.pending["species"]).is_equal("magikarp")
	assert_str(_world.encounters.take_pending()["species"]).is_equal("magikarp")
	assert_dict(_world.encounters.pending).is_empty()
	_player.turn(Vector2i.LEFT)
	_player.advance(0.3)
	assert_bool(_world.encounters.can_draw_facing(_player, &"old_rod")).is_false()
	assert_dict(_world.encounters.draw_facing(_player, &"old_rod")).is_empty()


func test_an_event_s_wild_battle_meets_the_one_kept_and_nothing_else() -> void:
	_world.encounters.draw_facing(_player, &"old_rod")
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(1, 1))
	var ended := WgEventSetLocalSwitch.new()
	ended.letter = "D"
	var battle := WgEventWildBattle.new()
	battle.can_flee = false
	battle.can_lose = true
	var rules := []
	_world.encounters.start = func(pokemon: Dictionary) -> void:
		_met.append("%s %d" % [pokemon["species"], pokemon["level"]])
		rules.append([pokemon.get("can_flee"), pokemon.get("can_lose")])
	var commands: Array[WgEventCommand] = [battle, WgEventWildBattle.new(), ended]
	event.pages = [
		Events.page(commands, {"trigger": WgEventPage.Trigger.AUTORUN}),
		Events.page([], {"condition": "local:D"})
	]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	for _frame in 10:
		_world.events.advance(1.0 / 60.0)
		await get_tree().process_frame
	assert_array(_met).is_equal(["magikarp 5"])
	# The event's rules go to the battle.
	assert_array(rules).is_equal([[false, true]])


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


func test_a_tile_naming_no_terrain_is_regular_ground_for_rock_smash_but_never_fished() -> void:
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
	var StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")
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
