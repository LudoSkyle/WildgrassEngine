extends GdUnitTestSuite

# Studio's look of growing (features 27 and 29): the level-up window, the
# move teaching screen and the evolution's background, where the reference
# places each part.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const StudioEvolution := preload("res://addons/wildgrass/studio/look/studio_evolution_screen.gd")
const StudioLevelUp := preload("res://addons/wildgrass/studio/look/studio_level_up_screen.gd")

var _world: World
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	# Two drawings side by side, 16 pixels each.
	_sheet = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	var species := WgSpecies.new()
	species.id = &"pichu"
	species.name = "Pichu"
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 20,
			&"attack": 40,
			&"defense": 15,
			&"speed": 60,
			&"special_attack": 35,
			&"special_defense": 35
		}
	)
	form.abilities.assign([&"static"])
	form.female_rate = -1.0
	form.pictures[&"icon"] = _sheet
	species.forms.append(form)
	_world.species.register(species)
	for id: StringName in [&"tackle", &"growl", &"cut", &"surf"]:
		var move := WgMove.new()
		move.id = id
		move.name = String(id).capitalize()
		move.pp = 10 + id.length()
		move.power = 40
		move.accuracy = 100
		move.type = &"electric"
		move.description = "%s's words." % id
		_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _pichu(moves: Array) -> WgPokemon:
	var made := _world.pokemon.make(&"pichu", 10, {"nature": &"hardy"})
	made.moves.clear()
	for id: StringName in moves:
		made.moves.append(WgMoveSlot.of(id, 5))
	_world.party.add(made)
	return made


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	# Any crossfade over: the key reaches the screen, one it starts ends.
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)
	_world.screens.advance(1.0)


func test_studio_s_window_where_the_reference_places_it_its_icon_moving() -> void:
	var pichu := _pichu([&"tackle"])
	_world.screens.register(
		&"level_up", "res://addons/wildgrass/studio/look/studio_level_up_screen.tscn"
	)
	var screen := (
		_world.screens.open(
			&"level_up",
			{
				"pokemon": pichu,
				"before": [30, 20, 15, 18, 18, 25],
				"after": [32, 21, 15, 19, 19, 27]
			}
		)
		as WgLevelUpScreen
	)
	assert_object(screen).is_instanceof(StudioLevelUp)
	var window := screen.get_node("Panel") as Panel
	assert_array([window.position, window.size]).is_equal([Vector2(178, 60), Vector2(140, 180)])
	var name_label := screen.get_node(screen.pokemon_name) as Label
	var rows := screen.get_node(screen.stats).get_children()
	assert_array([(screen.get_node(screen.icon) as Control).position, rows.size()]).is_equal(
		[Vector2(16, 8), 6]
	)
	assert_float(name_label.position.x).is_equal(16 + 34 + 0.0)
	var first := rows[0].get_node("Value") as Label
	var last := rows[5].get_node("Value") as Label
	assert_array([first.horizontal_alignment, last.position.y - first.position.y]).is_equal(
		[HORIZONTAL_ALIGNMENT_RIGHT, 80.0]
	)
	var cut := (screen.get_node(screen.icon) as TextureRect).texture as AtlasTexture
	var drawn := cut.region
	# A drawing every 10 frames of 60, well: the second one after 0.2 s.
	screen._process(0.2)
	assert_array([drawn, cut.region]).is_equal([Rect2(0, 0, 16, 16), Rect2(16, 0, 16, 16)])
	screen.close()


func test_studio_s_screen_where_the_reference_places_each_part_the_marked_one_green() -> void:
	var folder := _world.sandbox.root + "interface/"
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	DirAccess.make_dir_recursive_absolute(folder + "skill_learn")
	var plain := Image.create(4, 2, false, Image.FORMAT_RGBA8)
	plain.fill(Color.WHITE)
	plain.set_pixel(0, 0, Color(1, 1, 1, 0))
	plain.save_png(folder + "skill_learn/move_selector.png")
	var pichu := _pichu([&"tackle", &"growl", &"cut"])
	_world.screens.register(
		&"move_teaching", "res://addons/wildgrass/studio/look/studio_move_teaching_screen.tscn"
	)
	var screen := (
		_world.screens.open(&"move_teaching", {"pokemon": pichu, "move": &"surf"})
		as WgMoveTeachingScreen
	)
	assert_object(screen).is_instanceof(WgStudioMoveTeachingScreen)
	var at := func(path: String) -> Vector2: return (screen.get_node(path) as Control).position
	(
		assert_array(
			[
				at.call("Frame"),
				at.call("Info/Type"),
				at.call("Info/Category"),
				at.call("New/Selector"),
				at.call("New/Type"),
				at.call("Known/Move1/Selector"),
				at.call("Known/Move2/Type")
			]
		)
		. is_equal(
			[
				Vector2(3, 8),
				Vector2(175, 17),
				Vector2(175, 33),
				Vector2(96, 131),
				Vector2(190, 135),
				Vector2(166, 156),
				Vector2(28, 190)
			]
		)
	)
	var words := func(path: String) -> String: return (screen.get_node(path) as Label).text
	(
		assert_array(
			[
				words.call("Known/Move0/Pp"),
				words.call("New/Pp"),
				words.call("Info/Power"),
				words.call("New/Label")
			]
		)
		. is_equal(["5 / 5", "14 / 14", "40", "New Move!"])
	)
	assert_bool((screen.get_node("Known/Move3") as CanvasItem).visible).is_false()
	# The cursor's selector, the marked one's green.
	(
		assert_array(
			[
				(screen.get_node("New/Selector") as CanvasItem).visible,
				(screen.get_node("Known/Move0/Selector") as CanvasItem).visible
			]
		)
		. is_equal([true, false])
	)
	screen.choosing = true
	_press("ui_down")
	(
		assert_array(
			[
				(screen.get_node("New/Selector") as CanvasItem).visible,
				(screen.get_node("Known/Move0/Selector") as CanvasItem).visible
			]
		)
		. is_equal([false, true])
	)
	_press("ui_up")
	screen.mark(1)
	var marked := screen.get_node("Known/Move1/Selector") as TextureRect
	assert_bool(marked.visible).is_true()
	var green := marked.texture.get_image()
	assert_array([green.get_pixel(1, 1), green.get_pixel(0, 0).a]).is_equal(
		[Color8(0, 200, 0), 0.0]
	)
	screen.mark(-1)
	assert_object(marked.texture.get_image().get_pixel(1, 1)).is_equal(Color.WHITE)
	assert_bool(marked.visible).is_false()
	# "New Move!" blinks.
	var label := screen.get_node("New/Label") as CanvasItem
	screen._process(0.6)
	assert_bool(label.visible).is_false()
	screen._process(0.5)
	assert_bool(label.visible).is_true()
	screen.close()


# Feature 45: a move takes the pointer at its selector's place, the
# selector shown or not; a click chooses it.
func test_studio_s_moves_take_the_pointer_where_their_selector_stands() -> void:
	var folder := _world.sandbox.root + "interface/"
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	DirAccess.make_dir_recursive_absolute(folder + "skill_learn")
	var plain := Image.create(80, 30, false, Image.FORMAT_RGBA8)
	plain.save_png(folder + "skill_learn/move_selector.png")
	var pichu := _pichu([&"tackle", &"growl", &"cut"])
	_world.screens.register(
		&"move_teaching", "res://addons/wildgrass/studio/look/studio_move_teaching_screen.tscn"
	)
	var screen := (
		_world.screens.open(&"move_teaching", {"pokemon": pichu, "move": &"surf"})
		as WgMoveTeachingScreen
	)
	_world.screens.advance(1.0)
	var answers := []
	var waiting := func() -> void: answers.append(await screen.choose())
	waiting.call()
	Mouse.move_onto(screen.get_node("Known/Move1/Hit") as Control)
	assert_int(screen.cursor).is_equal(1)
	Mouse.press_on(screen.get_node("Known/Move2/Hit") as Control)
	assert_array(answers).is_equal([2])
	screen.close()


func test_studio_s_background_by_the_tag_under_the_player_snow_and_ice_each_their_own() -> void:
	(
		assert_array(
			[
				StudioEvolution.background_name("", true),
				StudioEvolution.background_name("", false),
				StudioEvolution.background_name("grass", false),
				StudioEvolution.background_name("tall_grass", true),
				StudioEvolution.background_name("snow", true),
				StudioEvolution.background_name("ice", true),
				StudioEvolution.background_name("road", true)
			]
		)
		. is_equal(
			[
				"back_grass",
				"back_building",
				"back_tall_grass",
				"back_taller_grass",
				"back_snow",
				"back_ice",
				"back_grass"
			]
		)
	)
	var look := WgStudioLookConfig.new()
	look.interface_folder = _world.sandbox.root + "graphics/interface/"
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/battlebacks")
	Image.create(320, 240, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "graphics/battlebacks/back_cave.png"
	)
	assert_object(StudioEvolution.background_picture(look, "back_cave")).is_not_null()
	assert_object(StudioEvolution.background_picture(look, "back_sea")).is_null()


func test_evolutions_one_after_another_go_from_one_to_the_next_then_away_with_what_is_beneath(
) -> void:
	_world.screens.set_scene(
		&"evolution", "res://addons/wildgrass/studio/look/studio_evolution_screen.tscn"
	)
	var pichu := _pichu([&"tackle"])
	var args := {"pokemon": pichu, "into": _world.species.find(&"pichu")}
	# Beneath, as the battle's screen: one of 16 ticks too.
	var beneath := _world.screens.open(&"evolution", args)
	_world.screens.advance(1.0)
	var first := _world.screens.open(&"evolution", args)
	_world.screens.advance(1.0)
	# The first closes and the next opens in that frame, under the first
	# fading away: from one to the other over 16 ticks, the one beneath
	# never on top.
	first.close()
	var second := _world.screens.open(&"evolution", args)
	assert_array([_world.screens.top() == second, first.visible]).is_equal([true, false])
	# Its first step taken in this frame, as the reference's first after its
	# freeze.
	var ticks := 1
	while _world.screens.is_crossfading():
		assert_object(_world.screens.top()).is_same(second)
		_world.screens.advance(1.0 / 60.0)
		ticks += 1
	assert_array([ticks, first.is_closed()]).is_equal([16, true])
	# The last closes with the one beneath: 16 ticks from it to the map.
	second.close()
	beneath.close()
	assert_bool(beneath.is_closed()).is_true()
	ticks = 1
	while _world.screens.is_crossfading():
		assert_object(_world.screens.top()).is_same(second)
		_world.screens.advance(1.0 / 60.0)
		ticks += 1
	assert_int(ticks).is_equal(16)
	assert_array(_world.screens.stack()).is_empty()
