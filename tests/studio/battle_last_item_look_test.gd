extends GdUnitTestSuite

# The last item used on Studio's battle screen (feature 33, step 9), as
# the reference's: the X button on the menu with its name, its panel over
# the bars, used again from it.

const World := preload("res://tests/support/battle_screen_world.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const BitmapFont := preload("res://tests/support/studio_bitmap_font.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const LastItem := preload("res://addons/wildgrass/studio/look/studio_battle_last_item.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _picture(picture_name: String) -> Texture2D:
	return Look.picture(_look(), _look().interface_folder, picture_name)


## An X Attack in the bag, `count` of it, the last used if `last`.
func _x_attack(count: int, last := true) -> WgItem:
	var item := WgItem.new()
	item.id = &"x_attack"
	item.kind = &"stat_boost"
	item.name = "X Attack"
	item.description = "Raises the Attack of a Pokémon in battle, and some more words to wrap."
	item.battle_usable = true
	item.data = {"stat": &"attack"}
	item.icon = ImageTexture.create_from_image(Image.create(24, 24, false, Image.FORMAT_RGBA8))
	_world.items.register(item)
	if count > 0:
		_world.bag.add(item.id, count)
	if last:
		_world.bag.set_last_battle_item(item.id)
	return item


## The screen opened on a wild battle, run until the player chooses.
func _choosing() -> WgStudioBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	battle.config.critical_rates.assign([0])
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	return screen


func _button_word(screen: WgStudioBattleScreen) -> String:
	return (screen.get_node(String(screen.menu) + "/ButtonX/Word") as Label).text


func _panel(screen: WgStudioBattleScreen) -> Control:
	return screen.get_node(screen.last_item) as Control


func _red(id: int) -> int:
	return Image.load_from_file(_world.sandbox.root + "skins/_colors.png").get_pixel(id, 1).r8


func test_the_x_button_on_the_menu_says_the_last_item_s_name_none_without() -> void:
	var screen := _choosing()
	# The menu in.
	screen.advance(0.2)
	var button := screen.get_node(String(screen.menu) + "/ButtonX") as TextureRect
	var key := button.get_node(^"Key") as TextureRect
	(
		assert_array(
			[
				button.global_position,
				button.texture,
				(key.texture as AtlasTexture).region,
				_button_word(screen)
			]
		)
		. is_equal([Vector2(12, 214), _picture("battle/button_x"), Rect2(16, 32, 16, 16), "None"])
	)
	# Read each time the menu shows.
	_x_attack(1)
	_world.press("ui_accept")
	# The buttons out, then the moves.
	screen.advance(0.1)
	_world.press("ui_cancel")
	screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	assert_str(_button_word(screen)).is_equal("X Attack")


func test_x_shows_the_last_item_over_the_bars_where_the_reference_writes_it() -> void:
	var look := _look()
	var path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s %d" % [path, Look.font_size(look, "0")]] = BitmapFont.make()
	var item := _x_attack(3)
	var screen := _choosing()
	var panel := _panel(screen)
	# Under the description, over the bars.
	assert_int(panel.get_index()).is_equal(screen.get_node(screen.description).get_index() - 1)
	assert_bool(panel.visible).is_false()
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"last_item")
	assert_array(_world.fake_audio.played).contains(["play confirm"])
	assert_bool(screen._bar(0).visible).is_true()
	screen.advance(0.05)
	assert_float(panel.modulate.a).is_equal_approx(0.5, 0.001)
	screen.advance(0.05)
	var labels := {}
	for part: String in ["Name", "Count", "Text", "Use"]:
		labels[part] = panel.get_node(part) as Label
	(
		assert_array(labels.values().map(func(written: Label) -> String: return written.text))
		. is_equal(["X Attack", "3", Text.wrapped(look, item.description, 284), "Use"])
	)
	assert_str((labels["Text"] as Label).text).contains("\n")
	for written: Label in labels.values():
		assert_int(written.get_theme_color(&"font_color").r8).is_equal(_red(0))
	var name_y: float = (labels["Name"] as Label).position.y
	(
		assert_array(
			labels.values().map(
				func(written: Label) -> Vector2: return written.position - Vector2(0, name_y)
			)
		)
		. is_equal([Vector2(14, 0), Vector2(287, 0), Vector2(14, 21), Vector2(151, 75)])
	)
	var key := panel.get_node(^"Key") as TextureRect
	(
		assert_array(
			[
				(panel.get_node(^"Background") as TextureRect).texture,
				(panel.get_node(^"Box") as TextureRect).texture,
				(panel.get_node(^"Box") as Control).position,
				(panel.get_node(^"Icon") as TextureRect).texture,
				(panel.get_node(^"Icon") as Control).position,
				key.position,
				(key.texture as AtlasTexture).region,
			]
		)
		. is_equal(
			[
				_picture("battle/background"),
				_picture("battle/last_item_box"),
				Vector2(0, 61),
				item.icon,
				Vector2(240, 63),
				Vector2(129, 149),
				Rect2(16, 32, 16, 16),
			]
		)
	)
	# The name's box at y 74, as the description's.
	var twin := screen._frame.label(
		panel, LastItem.NAME_AT, 0, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", false, 16
	)
	assert_float(name_y).is_equal(twin.position.y)
	twin.free()


func test_confirm_or_x_again_uses_it_cancel_takes_it_away() -> void:
	_x_attack(2)
	var screen := _choosing()
	var panel := _panel(screen)
	_world.press("ui_focus_next")
	# The keys wait for it to come in.
	_world.press("ui_cancel")
	assert_str(screen.phase).is_equal(&"last_item")
	screen.advance(0.1)
	_world.press("ui_cancel")
	assert_str(screen.phase).is_equal(&"menu")
	assert_bool(screen._bar(0).shown).is_false()
	# Fading out: the menu waits for it.
	_world.press("ui_accept")
	assert_str(screen.phase).is_equal(&"menu")
	screen.advance(0.1)
	assert_bool(panel.visible).is_false()
	_world.press("ui_focus_next")
	screen.advance(0.1)
	_world.press("ui_focus_next")
	for _step in 100:
		screen.advance(0.1)
		if screen.phase == &"menu":
			break
	# Used on the Pokémon choosing, one gone from the bag.
	assert_int(_world.bag.count(&"x_attack")).is_equal(1)
	assert_int(screen.battle.sides[0][0].stages[&"attack"]).is_greater(0)


func test_none_kept_none_left_or_the_bars_up_the_x_key_does_nothing() -> void:
	_x_attack(0)
	var screen := _choosing()
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"menu")
	assert_array(_world.fake_audio.played).contains(["play buzzer"])
	_world.bag.set_last_battle_item(&"")
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"menu")
	_world.bag.add(&"x_attack")
	_world.bag.set_last_battle_item(&"x_attack")
	# The player's bars shown: X does nothing.
	_world.press(screen.battle.config.bars_action)
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"menu")
	assert_bool(_panel(screen).visible).is_false()
