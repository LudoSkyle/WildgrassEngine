extends GdUnitTestSuite

# The evolution screen (feature 29): what it says and plays, its
# animation, cancel unless forced, nothing changed before it ends, the
# moves taught over it. Studio's look of it: tests/studio/growing_look_test.gd.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _audio: FakeAudio
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_sheet = ImageTexture.create_from_image(Image.create(64, 48, false, Image.FORMAT_RGBA8))
	for id: StringName in [&"nincada", &"ninjask"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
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
		form.abilities.assign([&"speed_boost"])
		form.female_rate = -1.0
		form.pictures[&"front"] = (
			_sheet
			if id == &"nincada"
			else ImageTexture.create_from_image(Image.create(40, 40, false, Image.FORMAT_RGBA8))
		)
		species.forms.append(form)
		_world.species.register(species)
	_world.species.find(&"ninjask").forms[0].moves.assign(
		[{"move": &"screech", "how": &"evolution", "level": 0}]
	)
	for move_id: StringName in [&"tackle", &"screech"]:
		var move := WgMove.new()
		move.id = move_id
		move.name = String(move_id).capitalize()
		move.pp = 20
		_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.screens.register(&"evolution", "res://addons/wildgrass/party/evolution_screen.tscn")
	_audio = FakeAudio.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = _audio
	_world.party.audio = _audio


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _nincada() -> WgPokemon:
	var made := _world.pokemon.make(&"nincada", 20, {"nature": &"hardy", "moves": [&"tackle"]})
	_world.party.add(made)
	return made


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The message under way once written.
func _written() -> String:
	for _frame in 3:
		await await_idle_frame()
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	return box.shown_text()


func _screen() -> WgEvolutionScreen:
	var open := _world.screens.stack().filter(
		func(each: WgScreen) -> bool: return each is WgEvolutionScreen
	)
	return open[0] if not open.is_empty() else null


func test_it_says_plays_and_evolves_once_the_animation_ends_the_moves_taught_over_it() -> void:
	var nincada := _nincada()
	var result := [null]
	var evolving := func() -> void:
		result[0] = await _world.party.evolve(
			nincada, {"species": &"ninjask", "form": 0, "conditions": []}
		)
	evolving.call()
	assert_str(await _written()).is_equal("What? Nincada is evolving!")
	var screen := _screen()
	assert_object(screen).is_not_null()
	# Written, the box stays and the animation runs; nothing changed yet.
	await await_idle_frame()
	assert_float(screen.clock).is_greater_equal(0.0)
	assert_array(_audio.played).is_equal(["memorize", "play evolve", "cry nincada 0"])
	screen._process(2.0)
	assert_str(nincada.species).is_equal("nincada")
	screen._process(3.0)
	assert_str(await _written()).is_equal("Congratulations! Your Nincada evolved into Ninjask!")
	assert_array(_audio.played.slice(3)).is_equal(["play evolved", "cry ninjask 0"])
	assert_str(nincada.species).is_equal("nincada")
	_press("ui_accept")
	# Evolved; its evolution move taught, the box above the screen.
	assert_str(await _written()).is_equal("Ninjask learned Screech!")
	assert_str(nincada.species).is_equal("ninjask")
	(
		assert_bool(
			(
				_world.dialogue.box.get_index() > screen.get_index()
				and _world.dialogue.box.get_parent() == screen.get_parent()
			)
		)
		. is_true()
	)
	assert_bool(screen.is_closed()).is_false()
	_press("ui_accept")
	for _frame in 3:
		await await_idle_frame()
	assert_array([result[0], is_instance_valid(screen), _audio.played.back()]).is_equal(
		[true, false, "restore"]
	)


func test_cancel_stops_it_before_the_white_goes_unless_forced() -> void:
	var nincada := _nincada()
	var result := [null]
	var evolving := func() -> void:
		result[0] = await _world.party.evolve(
			nincada, {"species": &"ninjask", "form": 0, "conditions": []}
		)
	evolving.call()
	await _written()
	var screen := _screen()
	await await_idle_frame()
	screen._process(1.5)
	_press("ui_cancel")
	assert_str(await _written()).is_equal("Huh? Nincada stopped evolving!")
	(
		assert_array(
			[
				(screen.get_node("Old") as CanvasItem).modulate.a,
				(screen.get_node("New") as CanvasItem).modulate.a
			]
		)
		. is_equal([1.0, 0.0])
	)
	_press("ui_accept")
	for _frame in 3:
		await await_idle_frame()
	(
		assert_array([result[0], nincada.species, is_instance_valid(screen), _audio.played.back()])
		. is_equal([false, &"nincada", false, "restore"])
	)
	# Too late once the white goes; forced, never.
	for forced: bool in [false, true]:
		result[0] = null
		var running := func() -> void:
			result[0] = await _world.party.evolve(
				nincada, {"species": &"ninjask", "form": 0, "conditions": []}, forced
			)
		running.call()
		await _written()
		screen = _screen()
		await await_idle_frame()
		screen._process(1.0 if forced else 3.6)
		_press("ui_cancel")
		screen._process(5.0)
		assert_str(await _written()).is_equal("Congratulations! Your Nincada evolved into Ninjask!")
		_press("ui_accept")
		if not forced:
			await _written()
			_press("ui_accept")
		for _frame in 3:
			await await_idle_frame()
		assert_bool(result[0]).is_true()
		nincada.evolve_into(&"nincada")


func test_the_right_button_cancels_it_through_its_message_held_over_it() -> void:
	var nincada := _nincada()
	var result := [null]
	var evolving := func() -> void:
		result[0] = await _world.party.evolve(
			nincada, {"species": &"ninjask", "form": 0, "conditions": []}
		)
	evolving.call()
	await _written()
	var screen := _screen()
	await await_idle_frame()
	assert_object(_world.screens.top()).is_same(_world.dialogue.box)
	screen._process(1.5)
	assert_bool(_key(MOUSE_BUTTON_RIGHT)).is_true()
	assert_str(await _written()).is_equal("Huh? Nincada stopped evolving!")
	_press("ui_accept")
	for _frame in 3:
		await await_idle_frame()
	assert_array([result[0], nincada.species]).is_equal([false, &"nincada"])


func test_the_animation_whitens_alternates_and_shows_the_new_one() -> void:
	var nincada := _nincada()
	var screen := (
		_world.screens.open(
			&"evolution",
			{"pokemon": nincada, "into": _world.species.find(&"ninjask"), "into_form": 0}
		)
		as WgEvolutionScreen
	)
	var old := screen.get_node("Old") as TextureRect
	var fresh := screen.get_node("New") as TextureRect
	var light := screen.get_node("Light") as CanvasItem
	var white := func(item: CanvasItem) -> float:
		return (item.material as ShaderMaterial).get_shader_parameter(&"white")
	assert_array([old.texture, fresh.texture.get_size()]).is_equal([_sheet, Vector2(40, 40)])
	var states := []
	for seconds: float in [0.0, 0.5, 1.0, 1.5, 2.0, 4.0, 4.5]:
		screen.draw_at(seconds)
		states.append(
			[
				snappedf(old.modulate.a, 0.01),
				snappedf(white.call(old), 0.01),
				snappedf(fresh.modulate.a, 0.01),
				snappedf(white.call(fresh), 0.01),
				snappedf(light.modulate.a, 0.01)
			]
		)
	assert_array(states).is_equal(
		[
			[1.0, 0.0, 0.0, 1.0, 0.0],
			[1.0, 0.5, 0.0, 1.0, 0.1],
			[1.0, 1.0, 0.0, 1.0, 0.2],
			[0.0, 1.0, 1.0, 1.0, 0.2],
			[1.0, 1.0, 0.0, 1.0, 0.2],
			[0.0, 0.0, 1.0, 0.5, 0.1],
			[0.0, 0.0, 1.0, 0.0, 0.0]
		]
	)
	screen.close()
	# Nothing to show: it closes.
	assert_bool(_world.screens.open(&"evolution", {"pokemon": nincada}).is_closed()).is_true()


func test_without_a_background_it_is_black_hiding_what_is_under_it() -> void:
	var nincada := _nincada()
	var args := {"pokemon": nincada, "into": _world.species.find(&"ninjask")}
	var screen := _world.screens.open(&"evolution", args)
	var backdrop := screen.get_node("Backdrop") as ColorRect
	# Under the rest, opaque, over the whole screen: nothing of the battle
	# under it shows.
	(
		assert_array(
			[backdrop.visible, backdrop.get_index(), backdrop.color, backdrop.size == screen.size]
		)
		. is_equal([true, 0, Color.BLACK, true])
	)
	screen.close()
	args["background"] = _sheet
	screen = _world.screens.open(&"evolution", args)
	assert_bool((screen.get_node("Backdrop") as CanvasItem).visible).is_false()
	assert_object((screen.get_node("Background") as TextureRect).texture).is_same(_sheet)


## The audio service as the screen asks it: what it was asked, in order.
class FakeAudio:
	extends WgAudioService
	var played: Array = []

	func memorize() -> void:
		played.append("memorize")

	func restore() -> void:
		played.append("restore")

	func play(role: StringName) -> void:
		played.append("play %s" % role)

	func cry(species: StringName, form := 0, _volume := 1.0, _force := false) -> bool:
		played.append("cry %s %d" % [species, form])
		return true

	func is_jingle_playing() -> bool:
		return false


## The pointer's `button` as the engine gives it; true if taken.
func _key(button: MouseButton) -> bool:
	return Mouse.key(_world.screens, _world.dialogue, button)
