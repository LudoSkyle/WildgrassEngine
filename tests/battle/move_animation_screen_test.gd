extends GdUnitTestSuite

# The move animations on the battle screen (feature 47): the file the
# `battle_animations` config names for a move, found in the graphics
# folder's `animations/`, played on the screen's clock over the pictures,
# the bars gone meanwhile; a sheet alone, a full form moving a picture, a
# scene; nothing and no wait for a move the table does not name.

const World := preload("res://tests/support/battle_screen_world.gd")
const _Player := preload("res://addons/wildgrass/battle/battle_animation_player.gd")

var _world: World
## The animations' folder in the sandbox.
var _folder := ""
## What each tick of the screen showed: `{"cells": the cells shown, each
## `[position, region]`, "bars": whether a bar showed, "foe": the foe's
## picture's place, "foe_scale": its scale}`.
var _seen: Array[Dictionary] = []


func before_test() -> void:
	_seen.clear()
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_folder = _world.sandbox.root + "graphics/animations/"
	DirAccess.make_dir_recursive_absolute(_folder)
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.ticked.connect(func(_seconds: float) -> void: _see(screen))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _see(screen: WgBattleScreen) -> void:
	var cells := []
	var layer := screen.get_node_or_null(^"Animations")
	if layer != null:
		for sprite in layer.get_children():
			if sprite is Sprite2D and (sprite as Sprite2D).visible:
				var cell := sprite as Sprite2D
				cells.append(
					[
						cell.position,
						cell.region_rect,
						cell.material,
						cell.flip_h,
						cell.rotation_degrees,
						cell.modulate.a
					]
				)
	var bars := false
	for slot in screen.bars.size():
		var bar := screen._bar(slot)
		bars = bars or bar != null and bar.shown
	var foe := screen._picture(1)
	var own := screen._picture(0)
	var flash := layer.get_node_or_null(^"Flash") as ColorRect if layer != null else null
	_seen.append(
		{
			"cells": cells,
			"bars": bars,
			"own_bar": screen._bar(0).shown,
			"foe": foe.position,
			"foe_scale": foe.scale,
			"own": own.position,
			"own_shown": own.visible,
			"foe_tint": _tint(foe),
			"flash": flash.color if flash != null else Color(0, 0, 0, 0)
		}
	)


static func _tint(picture: Sprite2D) -> Color:
	var material := picture.material as ShaderMaterial
	return material.get_shader_parameter(&"tint") if material != null else Color(0, 0, 0, 0)


func _table(moves: Dictionary) -> void:
	_world.sandbox.write_json("config/battle_animations.json", {"moves": moves})


## A sheet of `cells` cells of 192 across, each drawn, saved as `file`.
func _sheet(file: String, cells: int) -> void:
	var image := Image.create(192 * cells, 192, false, Image.FORMAT_RGBA8)
	for at in cells:
		image.set_pixel(192 * at + 96, 96, Color.WHITE)
	image.save_png(_folder + file)


## The player's Plainmon tackling a wild Flamon down at once; the battle's
## result.
func _tackle() -> StringName:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	return await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))


static func _with_cells(seen: Array[Dictionary]) -> Array[Dictionary]:
	return seen.filter(
		func(tick: Dictionary) -> bool: return not (tick["cells"] as Array).is_empty()
	)


func test_a_sheet_named_for_a_move_plays_on_its_target_the_bars_gone() -> void:
	_sheet("hit.png", 4)
	_table({"tackle": {"target": "hit.png", "sound": "hit"}})
	assert_str(await _tackle()).is_equal("won")
	var shown := _with_cells(_seen)
	# 4 cells at 20 a second, the screen stepped 0.1 s at a time: the first
	# and the third seen.
	assert_int(shown.size()).is_equal(2)
	var regions := []
	for tick in shown:
		assert_bool(tick["bars"]).is_false()
		assert_int((tick["cells"] as Array).size()).is_equal(1)
		regions.append(tick["cells"][0][1])
	assert_array(regions).is_equal([Rect2(0, 0, 192, 192), Rect2(192 * 2, 0, 192, 192)])
	# Centred on the foe's picture: its 64 by 48 picture's middle.
	var centre: Vector2 = shown[0]["foe"] + Vector2(0, -24)
	assert_object(shown[0]["cells"][0][0]).is_equal(centre)
	var played: Array = _world.fake_audio.played
	assert_int(played.find("effect hit")).is_less(played.find("play move_effective"))
	assert_int(played.find("effect hit")).is_greater(-1)
	# Done, the cells are gone.
	assert_array(_seen[-1]["cells"]).is_empty()


func test_a_move_the_table_does_not_name_plays_nothing_and_waits_for_nothing() -> void:
	_sheet("hit.png", 4)
	_table({"ember": {"target": "hit.png"}})
	assert_str(await _tackle()).is_equal("won")
	var named := _seen.size()
	assert_array(_with_cells(_seen)).is_empty()
	_world.cleanup()
	_world.root.free()
	_world = World.new(self)
	_seen.clear()
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.ticked.connect(func(_seconds: float) -> void: _see(screen))
	assert_str(await _tackle()).is_equal("won")
	assert_int(_seen.size()).is_equal(named)
	(
		assert_array(
			_world.fake_audio.played.filter(
				func(sound: String) -> bool: return sound.begins_with("effect")
			)
		)
		. is_empty()
	)


func test_a_move_with_no_row_plays_its_category_s_default_a_status_one_none() -> void:
	_sheet("hit.png", 4)
	_world.sandbox.write_json(
		"config/battle_animations.json",
		{"defaults": {"physical": {"target": "hit.png", "sound": "hit"}}}
	)
	# Growl first, the foe's too: no hit. Then Tackle.
	_world.add_party([_world.make(&"plainmon", [&"growl", &"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"])
	var foe := _world.make(&"flamon", [&"growl"], 5)
	assert_str(await _world.play(_world.wild(foe))).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_equal(2)
	assert_int(_world.fake_audio.played.count("effect hit")).is_equal(1)
	assert_object(shown[0]["cells"][0][0]).is_equal(shown[0]["foe"] + Vector2(0, -24))


func test_a_missing_file_plays_nothing_and_is_reported() -> void:
	_table({"tackle": {"target": "gone.png"}})
	var missing: Array[String] = []
	_world.paths.asset_missing.connect(
		func(path: String, _requester: String) -> void: missing.append(path)
	)
	assert_str(await _tackle()).is_equal("won")
	assert_array(_with_cells(_seen)).is_empty()
	assert_array(missing).is_equal([_folder + "gone.png"])


func test_a_full_form_moves_the_target_s_picture_then_puts_it_back() -> void:
	var animation := WgBattleAnimation.new()
	var image := Image.create(192, 192, false, Image.FORMAT_RGBA8)
	image.set_pixel(96, 96, Color.WHITE)
	image.save_png(_folder + "hit.png")
	animation.sheet = ImageTexture.create_from_image(image)
	var picture := WgBattleAnimation.cell_of(
		WgBattleAnimation.TARGET_PICTURE, Vector2(10, 0), WgBattleAnimation.Focus.TARGET
	)
	picture[WgBattleAnimation.ZOOM_X] = 2.0
	var screen_cell := WgBattleAnimation.cell_of(0, Vector2(4, 6), WgBattleAnimation.Focus.SCREEN)
	var both := PackedFloat32Array(picture)
	both.append_array(screen_cell)
	animation.frames.assign([both, both, both, both])
	animation.hue = 90
	animation.timings.assign([{"frame": 0, "sound": "ping"}, {"frame": 2, "sound": "pong"}])
	ResourceSaver.save(animation, _folder + "move.tres")
	_table({"tackle": {"target": "move.tres"}})
	var before := Vector2.ZERO
	assert_str(await _tackle()).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_greater(0)
	before = _seen[0]["foe"]
	for tick in shown:
		assert_object(tick["foe"]).is_equal(before + Vector2(10, 0))
		assert_object(tick["foe_scale"]).is_equal(Vector2(2, 1))
		# The picture's cell takes no sprite; the screen's stands on its point.
		assert_int((tick["cells"] as Array).size()).is_equal(1)
		assert_object(tick["cells"][0][0]).is_equal(_Player.SCREEN_POINT + Vector2(4, 6))
		# Its hue turned by a shader.
		assert_object(tick["cells"][0][2]).is_instanceof(ShaderMaterial)
	var last := -1
	for at in _seen.size():
		if not (_seen[at]["cells"] as Array).is_empty():
			last = at
	var after: Dictionary = _seen[last + 1]
	assert_object(after["foe"]).is_equal(before)
	assert_object(after["foe_scale"]).is_equal(Vector2.ONE)
	var played: Array = _world.fake_audio.played
	assert_int(played.find("effect ping")).is_greater(-1)
	assert_int(played.find("effect pong")).is_greater(played.find("effect ping"))


func test_a_scene_plays_moving_the_target_s_picture_and_sounding() -> void:
	var root := WgBattleAnimationScene.new()
	root.name = "Hit"
	var animator := AnimationPlayer.new()
	animator.name = "AnimationPlayer"
	root.add_child(animator)
	animator.owner = root
	var moving := Animation.new()
	moving.length = 0.25
	var offset := moving.add_track(Animation.TYPE_VALUE)
	moving.track_set_path(offset, ^".:target_offset")
	moving.track_insert_key(offset, 0.0, Vector2(5, 0))
	moving.track_insert_key(offset, 0.25, Vector2(5, 0))
	var calls := moving.add_track(Animation.TYPE_METHOD)
	moving.track_set_path(calls, ^".")
	moving.track_insert_key(calls, 0.0, {"method": &"sound", "args": [&"boom"]})
	var library := AnimationLibrary.new()
	library.add_animation(&"player", moving)
	animator.add_animation_library(&"", library)
	animator.root_node = ^".."
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	ResourceSaver.save(packed, _folder + "hit.tscn")
	_table({"tackle": {"target": "hit.tscn"}})
	var moved := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.ticked.connect(
			func(_seconds: float) -> void: moved.append(screen._picture(1).position)
		)
	assert_str(await _tackle()).is_equal("won")
	var still: Vector2 = moved[0]
	assert_array(moved).contains([still + Vector2(5, 0)])
	assert_int(moved.find(still + Vector2(5, 0))).is_greater(0)
	# Back once it ended.
	var back := moved.slice(moved.find(still + Vector2(5, 0))).find(still)
	assert_int(back).is_greater(0)
	assert_array(_world.fake_audio.played).contains(["effect boom"])


func test_a_screen_cell_turns_through_its_point_for_a_foe() -> void:
	var animation := WgBattleAnimation.new()
	var focus := WgBattleAnimation.Focus.SCREEN
	var point := _Player._point(null, animation, focus, Vector2(10, 4), {}, false)
	assert_object(point).is_equal(Vector2(170, 140))
	# Through (160, 110), the reference's turn (220 - y) of its point: on
	# the player's picture as on the foe's, not 48 pixels over it.
	point = _Player._point(null, animation, focus, Vector2(10, 4), {}, true)
	assert_object(point).is_equal(Vector2(150, 80))


## A full form of `frames`, `more` its other fields, saved as `file`.
func _form(file: String, frames: Array, more := {}) -> void:
	var animation := WgBattleAnimation.new()
	var image := Image.create(192 * 2, 192, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	animation.sheet = ImageTexture.create_from_image(image)
	animation.frames.assign(frames)
	for field: String in more:
		if animation.get(field) is Array:
			(animation.get(field) as Array).assign(more[field])
		else:
			animation.set(field, more[field])
	ResourceSaver.save(animation, _folder + file)


## The wild Flamon's Quick Attack first, then the player's Tackle downing
## it; the battle's result.
func _quick_attacked() -> StringName:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	return await _world.play(_world.wild(_world.make(&"flamon", [&"quick_attack"], 5)))


static func _cells(numbers: Array) -> PackedFloat32Array:
	var all := PackedFloat32Array()
	for cell: PackedFloat32Array in numbers:
		all.append_array(cell)
	return all


func test_a_foe_s_animation_is_turned_on_its_target_with_its_cells() -> void:
	var on_target := WgBattleAnimation.cell_of(0, Vector2(10, -6), WgBattleAnimation.Focus.TARGET)
	on_target[WgBattleAnimation.ANGLE] = 30.0
	on_target[WgBattleAnimation.OPACITY] = 0.5
	var between := WgBattleAnimation.cell_of(1, Vector2(10, 0), WgBattleAnimation.Focus.BETWEEN)
	var picture := WgBattleAnimation.cell_of(
		WgBattleAnimation.USER_PICTURE, Vector2(8, 0), WgBattleAnimation.Focus.USER
	)
	var frame := _cells([on_target, between, picture])
	_form(
		"quick.tres",
		[frame, frame, frame, frame],
		{"reverse": WgBattleAnimation.Reverse.TURN_CELLS, "anchor": WgBattleAnimation.Anchor.TOP}
	)
	_table({"quick_attack": {"target": "quick.tres"}})
	assert_str(await _quick_attacked()).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_greater(0)
	var still: Vector2 = _seen[0]["foe"]
	for tick in shown:
		var cells: Array = tick["cells"]
		assert_int(cells.size()).is_equal(2)
		# On the player's picture, its top: its middle 24 up, an eighth of
		# its 48 more; the offset turned, the cell too.
		assert_object(cells[0][0]).is_equal(tick["own"] + Vector2(0, -30) - Vector2(10, -6))
		assert_float(cells[0][4]).is_equal_approx(-210.0, 0.001)
		assert_float(cells[0][5]).is_equal_approx(0.5, 0.001)
		assert_bool(cells[0][3]).is_false()
		# Between them: the standard line turned onto the foe's to the
		# player's.
		var from: Vector2 = WgBattleScreen.ANCHORS[1]
		assert_object((cells[1][0] as Vector2).round()).is_equal(from + Vector2(-10, 0))
		# The foe's own picture moved, its offset turned.
		assert_object(tick["foe"]).is_equal(still + Vector2(-8, 0))
	var last := -1
	for at in _seen.size():
		if not (_seen[at]["cells"] as Array).is_empty():
			last = at
	assert_object(_seen[last + 1]["foe"]).is_equal(still)


func test_a_mirrored_animation_mirrors_its_cells_for_a_foe() -> void:
	var cell := WgBattleAnimation.cell_of(0, Vector2(10, 0), WgBattleAnimation.Focus.TARGET)
	cell[WgBattleAnimation.ANGLE] = 30.0
	_form(
		"quick.tres",
		[cell, cell, cell],
		{"reverse": WgBattleAnimation.Reverse.MIRROR, "anchor": WgBattleAnimation.Anchor.BOTTOM}
	)
	_table({"quick_attack": {"target": "quick.tres"}})
	assert_str(await _quick_attacked()).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_greater(0)
	var cell_seen: Array = shown[0]["cells"][0]
	assert_bool(cell_seen[3]).is_true()
	assert_float(cell_seen[4]).is_equal_approx(-30.0, 0.001)
	assert_object(cell_seen[0]).is_equal(shown[0]["own"] + Vector2(0, -18) - Vector2(10, 0))


func test_an_animation_never_turned_plays_as_drawn_for_a_foe() -> void:
	var cell := WgBattleAnimation.cell_of(0, Vector2(10, 0), WgBattleAnimation.Focus.TARGET)
	cell[WgBattleAnimation.ANGLE] = 30.0
	_form("never.tres", [cell, cell, cell], {"reverse": WgBattleAnimation.Reverse.NEVER})
	_table({"quick_attack": {"target": "never.tres"}})
	assert_str(await _quick_attacked()).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_greater(0)
	var cell_seen: Array = shown[0]["cells"][0]
	assert_bool(cell_seen[3]).is_false()
	assert_float(cell_seen[4]).is_equal_approx(-30.0, 0.001)
	assert_object(cell_seen[0]).is_equal(shown[0]["own"] + Vector2(0, -24) + Vector2(10, 0))


func test_its_timings_flash_the_screen_and_the_picture_hide_it_and_its_cells_blend() -> void:
	var added := WgBattleAnimation.cell_of(0, Vector2.ZERO, WgBattleAnimation.Focus.TARGET)
	added[WgBattleAnimation.BLEND] = WgBattleAnimation.Blend.ADD
	var taken := WgBattleAnimation.cell_of(1, Vector2.ZERO, WgBattleAnimation.Focus.USER)
	taken[WgBattleAnimation.BLEND] = WgBattleAnimation.Blend.SUBTRACT
	var frame := _cells([added, taken])
	_form(
		"hit.tres",
		[frame, frame, frame, frame, frame, frame],
		{
			"timings":
			[
				{"frame": 0, "flash": "screen", "color": Color.RED, "seconds": 0.2},
				{"frame": 0, "flash": "picture", "color": Color.BLUE, "seconds": 0.2},
			]
		}
	)
	_form(
		"hide.tres",
		[frame, frame, frame, frame],
		{"timings": [{"frame": 0, "flash": "hide", "seconds": 0.15}]}
	)
	_table({"tackle": {"target": "hit.tres", "user": "hide.tres"}})
	assert_str(await _tackle()).is_equal("won")
	var shown := _with_cells(_seen)
	# The user's part first: its picture hidden a while, then back.
	assert_bool(shown[0]["own_shown"]).is_false()
	var blends := []
	var flashed := false
	var tinted := false
	for tick in shown:
		for cell: Array in tick["cells"]:
			if cell[2] is CanvasItemMaterial:
				blends.append((cell[2] as CanvasItemMaterial).blend_mode)
		flashed = flashed or (tick["flash"] as Color).r > 0.0 and (tick["flash"] as Color).a > 0.0
		tinted = (
			tinted or (tick["foe_tint"] as Color).b > 0.0 and (tick["foe_tint"] as Color).a > 0.0
		)
	assert_array(blends).contains(
		[CanvasItemMaterial.BLEND_MODE_ADD, CanvasItemMaterial.BLEND_MODE_SUB]
	)
	assert_bool(flashed).is_true()
	assert_bool(tinted).is_true()
	assert_bool(_seen[-1]["own_shown"]).is_true()
	assert_float((_seen[-1]["flash"] as Color).a).is_equal(0.0)


func test_a_sheet_named_for_the_user_plays_on_the_user_first() -> void:
	_sheet("hit.png", 2)
	_sheet("swing.png", 2)
	_table({"tackle": {"user": "swing.png", "target": "hit.png"}})
	assert_str(await _tackle()).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_equal(2)
	# The user's part on the player's picture, then the target's on the foe's.
	assert_object(shown[0]["cells"][0][0]).is_equal(shown[0]["own"] + Vector2(0, -24))
	assert_object(shown[1]["cells"][0][0]).is_equal(shown[1]["foe"] + Vector2(0, -24))


func test_a_spread_move_plays_its_user_s_part_once_and_its_target_s_on_each_foe() -> void:
	_world._move(&"wave", &"water", WgMove.Category.SPECIAL, 200, {"target": &"adjacent_all_foe"})
	_world.add_party(
		[_world.make(&"plainmon", [&"wave"], 100), _world.make(&"aquamon", [&"wave"], 100)]
	)
	_sheet("swing.png", 2)
	_sheet("hit.png", 2)
	_table({"wave": {"user": "swing.png", "target": "hit.png"}})
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	var battle := _world.battle(
		_world.party.all(),
		[_world.make(&"flamon", [&"tackle"], 2), _world.make(&"birdmon", [&"tackle"], 2)]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	assert_str(await _world.play(battle)).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_equal(2)
	# The user's part once, on the first's picture.
	assert_int((shown[0]["cells"] as Array).size()).is_equal(1)
	# The target's on both foes at once.
	assert_int((shown[1]["cells"] as Array).size()).is_equal(2)
	assert_bool(shown[1]["cells"][0][0] == shown[1]["cells"][1][0]).is_false()


func test_a_spread_move_draws_its_screen_cells_sounds_and_flashes_once() -> void:
	_world._move(&"wave", &"water", WgMove.Category.SPECIAL, 200, {"target": &"adjacent_all_foe"})
	_world.add_party(
		[_world.make(&"plainmon", [&"wave"], 100), _world.make(&"aquamon", [&"wave"], 100)]
	)
	var on_target := WgBattleAnimation.cell_of(0, Vector2.ZERO, WgBattleAnimation.Focus.TARGET)
	var on_screen := WgBattleAnimation.cell_of(1, Vector2.ZERO, WgBattleAnimation.Focus.SCREEN)
	var frame := _cells([on_target, on_screen])
	_form(
		"wave.tres",
		[frame, frame],
		{
			"timings":
			[
				{
					"frame": 0,
					"sound": "boom",
					"flash": "screen",
					"color": Color.RED,
					"seconds": 0.1
				},
				{"frame": 0, "flash": "picture", "color": Color.BLUE, "seconds": 0.1},
			]
		}
	)
	_table({"wave": {"target": "wave.tres"}})
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	var battle := _world.battle(
		_world.party.all(),
		[_world.make(&"flamon", [&"tackle"], 2), _world.make(&"birdmon", [&"tackle"], 2)]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	assert_str(await _world.play(battle)).is_equal("won")
	var shown := _with_cells(_seen)
	# A cell on each foe, the screen's once.
	assert_int((shown[0]["cells"] as Array).size()).is_equal(3)
	var screen_cells := (shown[0]["cells"] as Array).filter(
		func(cell: Array) -> bool: return cell[0] == _Player.SCREEN_POINT
	)
	assert_int(screen_cells.size()).is_equal(1)
	assert_int(_world.fake_audio.played.count("effect boom")).is_equal(1)


func test_the_user_s_bar_comes_back_once_its_animation_ends() -> void:
	_sheet("hit.png", 4)
	_table({"tackle": {"target": "hit.png"}})
	assert_str(await _tackle()).is_equal("won")
	var last := -1
	for at in _seen.size():
		if not (_seen[at]["cells"] as Array).is_empty():
			last = at
	assert_bool(_seen[last]["own_bar"]).is_false()
	assert_bool(_seen[last + 1]["own_bar"]).is_true()


# --- The other tables ----------------------------------------------------------------


## The wild Flamon using `move` first, then down at once: the battle's
## result.
func _foe_first(move: StringName) -> StringName:
	var used := _world.moves.find(move)
	used.priority = 1
	used.accuracy = 0
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	return await _world.play(_world.wild(_world.make(&"flamon", [move], 5)))


func test_a_stat_s_row_plays_its_back_file_on_the_player_s_pokemon_the_bars_kept() -> void:
	_sheet("down.png", 2)
	_sheet("down_back.png", 4)
	_world.sandbox.write_json(
		"config/battle_animations.json",
		{"stats": {"fall": "down.png", "fall_back": "down_back.png"}}
	)
	assert_str(await _foe_first(&"growl")).is_equal("won")
	var shown := _with_cells(_seen)
	# Its 4 cells, not the 2 of the foe's file.
	assert_int(shown.size()).is_equal(2)
	assert_object(shown[0]["cells"][0][0]).is_equal(shown[0]["own"] + Vector2(0, -24))
	# The bars as they were: the foe's up, the player's gone with the move.
	var first := _seen.find(shown[0])
	for tick in shown:
		assert_bool(tick["bars"]).is_true()
		assert_bool(tick["own_bar"]).is_equal(_seen[first - 1]["own_bar"])


func test_a_row_with_no_back_file_plays_its_own_on_the_player_s_side() -> void:
	_sheet("down.png", 2)
	_world.sandbox.write_json("config/battle_animations.json", {"stats": {"fall": "down.png"}})
	assert_str(await _foe_first(&"growl")).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_equal(1)
	assert_object(shown[0]["cells"][0][0]).is_equal(shown[0]["own"] + Vector2(0, -24))


func test_a_weather_s_row_plays_at_the_screen_s_point() -> void:
	_sheet("rain.png", 2)
	_world.sandbox.write_json("config/battle_animations.json", {"weathers": {"rain": "rain.png"}})
	assert_str(await _foe_first(&"rain_dance")).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_equal(1)
	assert_object(shown[0]["cells"][0][0]).is_equal(_Player.SCREEN_POINT)


func test_a_row_the_table_does_not_name_plays_nothing_and_waits_for_nothing() -> void:
	_sheet("up.png", 2)
	_world.sandbox.write_json("config/battle_animations.json", {"stats": {"rise": "up.png"}})
	assert_str(await _foe_first(&"growl")).is_equal("won")
	var named := _seen.size()
	assert_array(_with_cells(_seen)).is_empty()
	_world.cleanup()
	_world.root.free()
	_world = World.new(self)
	_seen.clear()
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.ticked.connect(func(_seconds: float) -> void: _see(screen))
	assert_str(await _foe_first(&"growl")).is_equal("won")
	assert_int(_seen.size()).is_equal(named)


func test_a_row_plays_as_drawn_on_a_foe_never_turned() -> void:
	var cell := WgBattleAnimation.cell_of(0, Vector2(10, -6), WgBattleAnimation.Focus.USER)
	cell[WgBattleAnimation.ANGLE] = 30.0
	var frame := _cells([cell])
	_form("para.tres", [frame, frame], {"reverse": WgBattleAnimation.Reverse.TURN_CELLS})
	_world.sandbox.write_json(
		"config/battle_animations.json", {"statuses": {"paralysis": "para.tres"}}
	)
	_world.moves.find(&"thunder_wave").accuracy = 0
	_world.add_party([_world.make(&"plainmon", [&"thunder_wave", &"tackle"], 100)])
	# Thunder Wave, then Tackle.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"])
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))).is_equal(
		"won"
	)
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_greater(0)
	for tick in shown:
		var drawn: Array = tick["cells"][0]
		assert_object(drawn[0]).is_equal(tick["foe"] + Vector2(0, -24) + Vector2(10, -6))
		assert_float(drawn[4]).is_equal_approx(-30.0, 0.001)


## A full form `file` putting its target's picture at the screen's point
## by (70, −36), then by (78, −35), a screen's cell beside it: the
## reference's generic hit, its shake.
func _at_a_point(file: String) -> void:
	var frames := []
	for place: Vector2 in [Vector2(70, -36), Vector2(70, -36), Vector2(78, -35), Vector2(78, -35)]:
		var picture := WgBattleAnimation.cell_of(
			WgBattleAnimation.TARGET_PICTURE, place, WgBattleAnimation.Focus.SCREEN
		)
		var beside := WgBattleAnimation.cell_of(0, Vector2.ZERO, WgBattleAnimation.Focus.SCREEN)
		frames.append(_cells([beside, picture]))
	_form(file, frames)


func test_a_screen_picture_cell_puts_a_lone_target_s_foot_at_its_point() -> void:
	_at_a_point("point.tres")
	_table({"tackle": {"target": "point.tres"}})
	assert_str(await _tackle()).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_equal(2)
	# (160, 160) and its offset: 14 from where it stands, then its shake.
	assert_object(shown[0]["foe"]).is_equal(Vector2(230, 124))
	assert_object(shown[1]["foe"]).is_equal(Vector2(238, 125))
	var last := _seen.find(shown[-1])
	assert_object(_seen[last + 1]["foe"]).is_equal(_seen[0]["foe"])


func test_a_screen_picture_cell_turned_moves_the_picture_from_where_it_stands() -> void:
	_at_a_point("point.tres")
	_table({"quick_attack": {"target": "point.tres"}})
	assert_str(await _quick_attacked()).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_equal(2)
	var still: Vector2 = _seen[0]["own"]
	# Its first place where it stands, then its shake turned.
	assert_object(shown[0]["own"]).is_equal(still)
	assert_object(shown[1]["own"]).is_equal(still - Vector2(8, 1))


func test_a_screen_picture_cell_on_several_targets_moves_each_from_where_it_stands() -> void:
	_world._move(&"wave", &"water", WgMove.Category.SPECIAL, 200, {"target": &"adjacent_all_foe"})
	_world.add_party(
		[_world.make(&"plainmon", [&"wave"], 100), _world.make(&"aquamon", [&"wave"], 100)]
	)
	_at_a_point("point.tres")
	_table({"wave": {"target": "point.tres"}})
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	var battle := _world.battle(
		_world.party.all(),
		[_world.make(&"flamon", [&"tackle"], 2), _world.make(&"birdmon", [&"tackle"], 2)]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	var places: Array[Vector2] = []
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.ticked.connect(func(_seconds: float) -> void: _foes_at(screen, places))
	assert_str(await _world.play(battle)).is_equal("won")
	assert_int(places.size()).is_equal(4)
	# Each where it stands, its own place, not the screen's point; then
	# shaken by 8 and 1.
	assert_object(places[0]).is_equal(Vector2(202, 133))
	assert_bool(places[1] == places[0]).is_false()
	assert_object(places[2] - places[0]).is_equal(Vector2(8, 1))
	assert_object(places[3] - places[1]).is_equal(Vector2(8, 1))


## The foes' pictures' places while a cell is drawn.
static func _foes_at(screen: WgBattleScreen, places: Array[Vector2]) -> void:
	var foes := [screen._picture(1).position, screen._picture(3).position]
	var layer := screen.get_node_or_null(^"Animations")
	if layer == null:
		return
	for node in layer.get_children():
		if node is Sprite2D and (node as Sprite2D).visible:
			places.append_array(foes)
			return
