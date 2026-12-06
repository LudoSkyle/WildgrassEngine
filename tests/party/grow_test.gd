extends GdUnitTestSuite

# Growing a level (feature 29): a Pokémon's level and stats, the party's
# `grow` (sound, message, the stats screen), the engine's screen and
# Studio's look of it.

const World := preload("res://tests/support/walking_world.gd")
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
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _pichu(level: int) -> WgPokemon:
	var made := _world.pokemon.make(
		&"pichu",
		level,
		{
			"nature": &"hardy",
			"ivs":
			{
				&"hp": 31,
				&"attack": 31,
				&"defense": 31,
				&"speed": 31,
				&"special_attack": 31,
				&"special_defense": 31
			}
		}
	)
	_world.party.add(made)
	return made


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _write() -> void:
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)


func test_a_level_up_gives_its_stats_before_and_after_the_hp_lost_kept() -> void:
	var pichu := _pichu(10)
	pichu.set_hp(pichu.max_hp() - 5)
	var before := pichu.grown_stats()
	var grown := pichu.level_up()
	assert_int(pichu.level).is_equal(11)
	assert_int(pichu.experience).is_equal(WgExperience.total(pichu.form_data().growth_rate, 11))
	assert_array(grown["before"]).is_equal(before)
	assert_array(grown["after"]).is_equal(pichu.grown_stats())
	(
		assert_array(
			[
				grown["after"][0],
				grown["after"][1],
				grown["after"][2],
				grown["after"][3],
				grown["after"][4],
				grown["after"][5]
			]
		)
		. is_equal(
			[
				pichu.max_hp(),
				pichu.stat(&"attack"),
				pichu.stat(&"defense"),
				pichu.stat(&"special_attack"),
				pichu.stat(&"special_defense"),
				pichu.stat(&"speed")
			]
		)
	)
	assert_int(pichu.hp).is_equal(pichu.max_hp() - 5)


func test_a_fainted_one_grows_still_fainted_and_none_past_the_limit() -> void:
	var pichu := _pichu(10)
	pichu.set_hp(0)
	pichu.level_up()
	assert_array([pichu.level, pichu.hp]).is_equal([11, 0])
	_world.pokemon.level_limit = 11
	assert_dict(pichu.level_up()).is_empty()
	assert_int(pichu.level).is_equal(11)
	assert_dict(WgPokemon.new().level_up()).is_empty()


func test_growing_says_it_shows_the_stats_until_confirmed_a_level_at_a_time() -> void:
	var pichu := _pichu(10)
	var gained := [-1]
	var grow := func() -> void: gained[0] = await _world.party.grow(pichu, 2)
	grow.call()
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("Pichu grew to Lv. 11!")
	_press("ui_accept")
	await await_idle_frame()
	var screen := _world.screens.top() as WgLevelUpScreen
	assert_object(screen).is_not_null()
	assert_array([screen.pokemon, screen.after, pichu.level]).is_equal(
		[pichu, pichu.grown_stats(), 11]
	)
	# Cancel does not close it; confirm does, and the next level comes.
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()
	_press("ui_accept")
	await await_idle_frame()
	_write()
	_press("ui_accept")
	await await_idle_frame()
	(_world.screens.top() as WgLevelUpScreen).close()
	await await_idle_frame()
	assert_array([gained[0], pichu.level]).is_equal([2, 12])


func test_growing_stops_at_the_limit_and_says_nothing_there() -> void:
	var pichu := _pichu(10)
	_world.pokemon.level_limit = 10
	assert_int(await _world.party.grow(pichu, 3)).is_equal(0)
	assert_bool(_world.dialogue.is_busy()).is_false()


func test_the_level_up_sound_plays_and_the_message_waits_for_it() -> void:
	var pichu := _pichu(10)
	var played := []
	var audio := FakeAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	audio.played = played
	_world.party.audio = audio
	_world.party.grow(pichu)
	assert_array(played).is_equal([&"level_up"])
	_write()
	# Held until the jingle ends: confirm does nothing before.
	_press("ui_accept")
	await await_idle_frame()
	assert_object(_world.screens.top()).is_not_instanceof(WgLevelUpScreen)
	audio.jingle_finished.emit(&"level_up")
	_press("ui_accept")
	await await_idle_frame()
	assert_object(_world.screens.top()).is_instanceof(WgLevelUpScreen)
	_world.screens.top().close()
	await await_idle_frame()


## The audio service as `grow` asks it: what it plays, a jingle playing.
class FakeAudio:
	extends WgAudioService
	var played: Array = []

	func play(role: StringName) -> void:
		played.append(role)

	func is_jingle_playing() -> bool:
		return true


func test_the_screen_shows_each_stat_s_words_and_new_value_with_its_gain() -> void:
	var pichu := _pichu(10)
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
	var rows := screen.get_node(screen.stats).get_children()
	var row_words := func(row: Node) -> Array:
		return [(row.get_node("Name") as Label).text, (row.get_node("Value") as Label).text]
	assert_array(rows.map(row_words)).is_equal(
		[
			["MAX HP", "32 (+2)"],
			["ATTACK", "21 (+1)"],
			["DEFENSE", "15 (+0)"],
			["SP. ATK", "19 (+1)"],
			["SP. DEF", "19 (+1)"],
			["SPEED", "27 (+2)"]
		]
	)
	assert_str((screen.get_node(screen.pokemon_name) as Label).text).is_equal("Pichu")
	var icon := (screen.get_node(screen.icon) as TextureRect).texture as AtlasTexture
	assert_array([icon.atlas, icon.region]).is_equal([_sheet, Rect2(0, 0, 16, 16)])
	assert_str(WgLevelUpScreen.gain(7, 9)).is_equal("7 (+-2)")
	screen.close()
	# A screen given nothing to show closes.
	(
		assert_bool(
			(
				_world
				. screens
				. open(&"level_up", {"pokemon": pichu, "before": [1], "after": []})
				. is_closed()
			)
		)
		. is_true()
	)


func test_studio_s_window_where_the_reference_places_it_its_icon_moving() -> void:
	var pichu := _pichu(10)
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


## Pichu evolves into Pikachu from level `level`.
func _pikachu_from(level: int) -> void:
	var species := WgSpecies.new()
	species.id = &"pikachu"
	species.name = "Pikachu"
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 35,
			&"attack": 55,
			&"defense": 40,
			&"speed": 90,
			&"special_attack": 50,
			&"special_defense": 50
		}
	)
	form.abilities.assign([&"static"])
	form.female_rate = -1.0
	species.forms.append(form)
	_world.species.register(species)
	_world.species.find(&"pichu").forms[0].evolutions.assign(
		[{"species": &"pikachu", "form": 0, "conditions": [{"type": &"min_level", "value": level}]}]
	)


## Grows, every message read and every screen confirmed; the levels gained.
func _grow(pokemon: WgPokemon, levels: int) -> int:
	var gained := [null]
	var growing := func() -> void: gained[0] = await _world.party.grow(pokemon, levels)
	growing.call()
	for _frame in 300:
		if gained[0] != null:
			break
		await await_idle_frame()
		if _world.screens.top() is WgLevelUpScreen:
			_press("ui_accept")
		elif (
			_world.dialogue.is_open()
			and _world.dialogue.box != null
			and _world.dialogue.box.state != WgMessageBox.State.IDLE
		):
			_write()
			_press("ui_accept")
	return gained[0]


func test_it_evolves_on_the_way_and_grows_on_as_its_evolution() -> void:
	_pikachu_from(11)
	var pichu := _pichu(10)
	assert_int(await _grow(pichu, 2)).is_equal(2)
	assert_array([pichu.species, pichu.level]).is_equal([&"pikachu", 12])


func test_at_the_limit_it_gains_nothing_but_may_still_evolve() -> void:
	_pikachu_from(10)
	var pichu := _pichu(10)
	_world.pokemon.level_limit = 10
	assert_int(await _grow(pichu, 3)).is_equal(0)
	assert_array([pichu.species, pichu.level]).is_equal([&"pikachu", 10])


func test_at_the_limit_an_evolution_cancelled_is_not_asked_again() -> void:
	_pikachu_from(10)
	_world.screens.register(&"evolution", "res://addons/wildgrass/party/evolution_screen.tscn")
	var pichu := _pichu(10)
	_world.pokemon.level_limit = 10
	var gained := [null]
	var growing := func() -> void: gained[0] = await _world.party.grow(pichu, 3)
	growing.call()
	var said := []
	for _frame in 300:
		if gained[0] != null:
			break
		await await_idle_frame()
		var evolving := _world.screens.stack().filter(
			func(each: WgScreen) -> bool: return each is WgEvolutionScreen
		)
		if not evolving.is_empty() and (evolving[0] as WgEvolutionScreen).clock >= 0.0:
			_press("ui_cancel")
		elif (
			_world.dialogue.is_open()
			and _world.dialogue.box != null
			and _world.dialogue.box.state != WgMessageBox.State.IDLE
		):
			_write()
			if said.is_empty() or said.back() != _world.dialogue.box.shown_text():
				said.append(_world.dialogue.box.shown_text())
			if _world.dialogue.box.state != WgMessageBox.State.HELD:
				_press("ui_accept")
	assert_array([gained[0], pichu.species]).is_equal([0, &"pichu"])
	assert_array(said).is_equal(["What? Pichu is evolving!", "Huh? Pichu stopped evolving!"])
