extends GdUnitTestSuite

# RPG Maker's Show Animation (feature 48): an animation played once on a
# character of the map, its cells over it or at the screen's point, its
# sounds and flashes; moved on by the overlays' clock, by hand.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const CharacterAnimation := preload("res://addons/wildgrass/overlays/character_animation.gd")
const STEP := 1.0 / 20.0

var _world: World
var _overlays: WgOverlaysService
var _player: WgWalker
var _heard: Heard


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	var frames := SpriteFrames.new()
	frames.add_frame(&"default", _texture(Vector2i(16, 32)))
	_player = _world.walker(Vector2i(4, 4), null, frames)
	_world.maps.traveller = _player
	_overlays = _world.services.overlays
	var services := _world.services
	_heard = Heard.new(services.paths, services.log, services.config, services.species, _world.root)
	_overlays.audio = _heard


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


static func _texture(size: Vector2i) -> Texture2D:
	return ImageTexture.create_from_image(Image.create(size.x, size.y, false, Image.FORMAT_RGBA8))


## An animation of `frames` frames at 20 a second, each a cell of pattern 0
## at `offset` from `focus`, on a sheet of one 8 × 8 cell.
static func _animation(
	frames: int, offset := Vector2.ZERO, focus := WgBattleAnimation.Focus.TARGET
) -> WgBattleAnimation:
	var made := WgBattleAnimation.new()
	made.sheet = _texture(Vector2i(8, 8))
	made.cell_size = Vector2i(8, 8)
	made.fps = 20.0
	for _frame in frames:
		made.frames.append(WgBattleAnimation.cell_of(0, offset, focus))
	return made


func _cell(played: Node2D, at := 0) -> Sprite2D:
	return played.get_child(at) as Sprite2D


## Runs a list of `commands` as an event's, once.
func _run(commands: Array[WgEventCommand]) -> void:
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(2, 2))
	event.pages = [Events.page(commands, {"trigger": WgEventPage.Trigger.AUTORUN})]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(STEP / 3.0)
	event.pages = []
	_world.events.refresh(event)


func test_the_command_plays_on_the_character_over_its_picture_and_the_list_goes_on() -> void:
	var shown := WgEventCharacterAnimation.new()
	shown.character = -1
	shown.animation = _animation(3, Vector2(4, -2))

	_run([shown, Events.switch_on(9)] as Array[WgEventCommand])

	assert_bool(_world.story.has(&"switch_9")).is_true()
	assert_int(_overlays.animations().size()).is_equal(1)
	var played := _overlays.animations()[0]
	assert_object(played.get_parent()).is_same(_player)
	assert_bool(_cell(played).visible).is_true()
	assert_vector(_cell(played).global_position).is_equal(_player.global_position + Vector2(4, -2))
	assert_bool(_cell(played, 1).visible).is_false()
	assert_int(played.z_index).is_greater(0)
	assert_bool(played.z_as_relative).is_false()


func test_a_character_missing_or_no_animation_plays_nothing() -> void:
	var shown := WgEventCharacterAnimation.new()
	shown.character = 7
	shown.animation = _animation(3)
	var none := WgEventCharacterAnimation.new()
	none.character = -1

	_run([shown, none, Events.switch_on(9)] as Array[WgEventCommand])

	assert_bool(_world.story.has(&"switch_9")).is_true()
	assert_array(_overlays.animations()).is_empty()


func test_its_cells_stand_on_the_picture_by_its_anchor_or_at_the_screen_s_point() -> void:
	var top := _animation(1)
	top.anchor = WgBattleAnimation.Anchor.TOP
	_overlays.animate(_player, top)
	var played := _overlays.animations()[0] as CharacterAnimation
	var centre := _player.global_position

	assert_vector(played.point_of(WgBattleAnimation.Focus.TARGET, Vector2.ZERO)).is_equal(
		centre - Vector2(0, 4)
	)
	top.anchor = WgBattleAnimation.Anchor.BOTTOM
	assert_vector(played.point_of(WgBattleAnimation.Focus.TARGET, Vector2(1, 1))).is_equal(
		centre + Vector2(1, 5)
	)
	# The reference's screen point: the middle, 104 over the bottom.
	assert_vector(played.point_of(WgBattleAnimation.Focus.SCREEN, Vector2(2, 0))).is_equal(
		Vector2(162, 136)
	)


func test_it_ends_after_its_frames_and_is_freed_a_still_map_holding_it() -> void:
	_overlays.animate(_player, _animation(3))
	var played := _overlays.animations()[0]

	_overlays.paused = func() -> bool: return true
	_overlays.advance(STEP * 5)
	assert_int(_overlays.animations().size()).is_equal(1)
	_overlays.paused = func() -> bool: return false
	_overlays.advance(STEP * 2)
	assert_int(_overlays.animations().size()).is_equal(1)
	_overlays.advance(STEP)

	assert_array(_overlays.animations()).is_empty()
	assert_bool(played.is_queued_for_deletion()).is_true()


func test_a_new_animation_replaces_the_one_playing_and_a_load_stops_them() -> void:
	_overlays.animate(_player, _animation(3))
	var first := _overlays.animations()[0]

	_overlays.animate(_player, _animation(3))

	assert_int(_overlays.animations().size()).is_equal(1)
	assert_object(_overlays.animations()[0]).is_not_same(first)
	assert_bool(first.is_queued_for_deletion()).is_true()
	assert_object(first.get_parent()).is_null()
	_overlays.reset()
	assert_array(_overlays.animations()).is_empty()
	first.free()


func test_its_timings_sound_and_flash_the_screen() -> void:
	var animation := _animation(2)
	(
		animation
		. timings
		. assign(
			[
				{"frame": 0, "sound": "ping", "volume": 0.5, "pitch": 1.2},
				{"frame": 1, "flash": "screen", "color": Color.RED, "seconds": 0.5},
			]
		)
	)

	_overlays.animate(_player, animation)
	assert_array(_heard.played).is_equal([["ping", 0.5, 1.2]])
	assert_object(_world.screen.flash_color).is_not_equal(Color.RED)
	_overlays.advance(STEP)

	assert_object(_world.screen.flash_color).is_equal(Color.RED)


func test_the_character_flashes_or_hides_and_comes_back_as_it_was() -> void:
	var picture := _player.get_node(^"Sprite") as AnimatedSprite2D
	var own := CanvasItemMaterial.new()
	picture.material = own
	var animation := _animation(1)
	animation.timings.assign(
		[{"frame": 0, "flash": "picture", "color": Color.WHITE, "seconds": 0.4}]
	)

	_overlays.animate(_player, animation)
	var played := _overlays.animations()[0]
	var tinted := picture.material as ShaderMaterial
	assert_object(tinted).is_not_null()
	assert_float((tinted.get_shader_parameter(&"tint") as Color).a).is_equal(1.0)
	assert_bool(_cell(played).visible).is_true()
	_overlays.advance(0.1)
	# Its frame over, its cells go; the flash goes on.
	assert_bool(_cell(played).visible).is_false()
	assert_float((tinted.get_shader_parameter(&"tint") as Color).a).is_equal_approx(0.75, 0.001)
	_overlays.advance(0.3)
	assert_object(picture.material).is_same(own)
	assert_array(_overlays.animations()).is_empty()

	animation.timings.assign([{"frame": 0, "flash": "hide", "seconds": 0.2}])
	_overlays.animate(_player, animation)
	assert_bool(picture.visible).is_false()
	_overlays.reset()
	assert_bool(picture.visible).is_true()


class Heard:
	extends WgAudioService
	var played: Array = []

	func effect(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
		played.append([str(sound_name), volume, pitch])


func test_a_frame_with_fewer_cells_hides_the_others_a_battle_picture_cell_draws_none() -> void:
	var animation := _animation(2, Vector2(1, 0))
	var picture_cell := WgBattleAnimation.cell_of(WgBattleAnimation.TARGET_PICTURE, Vector2.ZERO)
	var first := picture_cell.duplicate()
	first.append_array(animation.frames[0])
	first.append_array(WgBattleAnimation.cell_of(0, Vector2(9, 0)))
	animation.frames[0] = first

	_overlays.animate(_player, animation)
	var played := _overlays.animations()[0]
	assert_vector(_cell(played).global_position).is_equal(_player.global_position + Vector2(1, 0))
	assert_bool(_cell(played, 1).visible).is_true()
	_overlays.advance(STEP)

	assert_bool(_cell(played).visible).is_true()
	assert_bool(_cell(played, 1).visible).is_false()
