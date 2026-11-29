extends GdUnitTestSuite

# The introduction (feature 24, step 1): the player's look, its graphic,
# money and the battles' music; lists built by the tests.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")

var _world: World
var _player: WgWalker
var _own: Texture2D
var _sheets: Dictionary[String, Texture2D] = {}


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 5), WgPlayerInput.new())
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	_own = _texture("own")
	sprite.sheet = _own
	_player.add_child(sprite)
	_player.sprite = ^"Sprite"
	_world.maps.traveller = _player
	for name: String in ["boy_walk", "boy_run", "girl_walk", "girl_run", "hero"]:
		_sheets[name] = _texture(name)
	_world.trainer.reset()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A sheet saved as a resource: the save names it by its path.
func _texture(name: String) -> Texture2D:
	var path := _world.sandbox.root + "%s.tres" % name
	ResourceSaver.save(ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8)), path)
	return load(path)


func _look() -> WgPlayerLook:
	var made := WgPlayerLook.new()
	made.boy = {&"walk": _sheets["boy_walk"], &"run": _sheets["boy_run"]}
	made.girl = {&"walk": _sheets["girl_walk"], &"run": _sheets["girl_run"]}
	return made


func _shown() -> Texture2D:
	return (_player.get_node("Sprite") as WgCharacterSprite).sheet


func _run_list(commands: Array[WgEventCommand]) -> void:
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(1, 1))
	event.pages = [Events.page(commands, {"trigger": WgEventPage.Trigger.AUTORUN})]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(1.0 / 60.0)


func test_the_look_shows_the_sheet_of_the_player_s_state_and_gender() -> void:
	var looks := _world.player_look
	looks.set_look(_look())
	assert_object(_shown()).is_same(_sheets["boy_walk"])
	_world.trainer.girl = true
	looks.advance()
	assert_object(_shown()).is_same(_sheets["girl_walk"])
	_player.step(Vector2i.RIGHT, true)
	looks.advance()
	assert_object(_shown()).is_same(_sheets["girl_run"])
	# Stopped, it stands as it walks, though its last step was a run.
	_player.advance(1.0)
	looks.advance()
	assert_object(_shown()).is_same(_sheets["girl_walk"])
	# A look with no sheet for running shows its walk's.
	var walking := WgPlayerLook.new()
	walking.girl = {&"walk": _sheets["girl_walk"]}
	looks.set_look(walking)
	assert_object(_shown()).is_same(_sheets["girl_walk"])
	looks.set_look(null)
	assert_object(_shown()).is_same(_own)


func test_a_graphic_set_shows_until_the_look_is_set_or_its_state_changes() -> void:
	var looks := _world.player_look
	_run_list([_graphic(_sheets["hero"])] as Array[WgEventCommand])
	looks.advance()
	assert_object(_shown()).is_same(_sheets["hero"])
	looks.set_look(_look())
	assert_object(_shown()).is_same(_sheets["boy_walk"])
	looks.show_graphic(null)
	assert_object(_shown()).is_null()
	_player.step(Vector2i.RIGHT, true)
	looks.advance()
	assert_object(_shown()).is_same(_sheets["boy_run"])


func test_the_look_is_saved_and_a_new_game_shows_the_player_s_own_sheet() -> void:
	var looks := _world.player_look
	looks.set_look(_look())
	looks.show_graphic(_sheets["hero"])
	var saved := looks.state()
	looks.reset()
	assert_object(_shown()).is_same(_own)
	looks.restore(saved)
	assert_object(_shown()).is_same(_sheets["hero"])
	assert_object(looks.look.sheet(true, &"run")).is_same(_sheets["girl_run"])


func test_money_given_taken_and_by_a_variable() -> void:
	_world.story.set_value(&"variable_4", 250)
	# None to take: none below nothing.
	_run_list([_money(10, true), _money(3000), _money(500, true), _money(4, false, true)] as Array[WgEventCommand])
	assert_int(_world.bag.money).is_equal(2750)


func test_the_battles_music_is_kept_and_saved() -> void:
	var music := WgEventBattleMusic.new()
	music.music = &"Wild Battle.ogg"
	music.volume = 0.9
	_run_list([music] as Array[WgEventCommand])
	var audio := _world.audio
	assert_dict(audio.battle_music).is_equal({"name": &"Wild Battle.ogg", "volume": 0.9, "pitch": 1.0})
	var saved := audio.battle_state()
	audio.reset_battle()
	assert_dict(audio.battle_music).is_empty()
	audio.restore_battle(JSON.parse_string(JSON.stringify(saved)))
	assert_dict(audio.battle_music).is_equal({"name": &"Wild Battle.ogg", "volume": 0.9, "pitch": 1.0})


static func _graphic(sheet: Texture2D) -> WgEventPlayerGraphic:
	var made := WgEventPlayerGraphic.new()
	made.sheet = sheet
	return made


static func _money(amount: int, take := false, by_variable := false) -> WgEventChangeMoney:
	var made := WgEventChangeMoney.new()
	made.take = take
	made.by_variable = by_variable
	if by_variable:
		made.variable = amount
	else:
		made.amount = amount
	return made
