extends GdUnitTestSuite

# The tables' animations on the battle screen (feature 47, PR 4): a sheet
# standing on its Pokémon's foot, an effect turned for a foe's, and a
# terrain's veil fading in under the pictures, staying, fading out as the
# terrain ends, popping from nothing for another; the battle never waiting
# for it.

const World := preload("res://tests/support/battle_screen_world.gd")
const _Player := preload("res://addons/wildgrass/battle/battle_animation_player.gd")

var _world: World
## The animations' folder in the sandbox.
var _folder := ""
## What each tick of the screen showed: `{"seconds": its length,
## "cells": each cell shown,
## `[position, rotation]`, "own" and "foe": the pictures' places, "veil":
## the veil's opacity, -1 with none shown, "veil_size": its picture's size,
## "veil_at": its top left,
## "under": whether it is drawn under both pictures}`.
var _seen: Array[Dictionary] = []


func before_test() -> void:
	_seen.clear()
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_folder = _world.sandbox.root + "graphics/animations/"
	DirAccess.make_dir_recursive_absolute(_folder)
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.ticked.connect(func(seconds: float) -> void: _see(screen, seconds))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _see(screen: WgBattleScreen, seconds: float) -> void:
	var cells := []
	var layer := screen.get_node_or_null(^"Animations")
	if layer != null:
		for sprite in layer.get_children():
			if sprite is Sprite2D and (sprite as Sprite2D).visible:
				cells.append([(sprite as Sprite2D).position, (sprite as Sprite2D).rotation_degrees])
	var veil := screen.get_node_or_null(^"TerrainVeil") as Sprite2D
	var own := screen._picture(0)
	var foe := screen._picture(1)
	(
		_seen
		. append(
			{
				"seconds": seconds,
				"cells": cells,
				"own": own.position,
				"foe": foe.position,
				"veil": veil.modulate.a if veil != null and veil.visible else -1.0,
				"veil_size": veil.texture.get_size() if veil != null else Vector2.ZERO,
				"veil_at":
				veil.position + veil.get_rect().position if veil != null else Vector2.ONE,
				"under":
				(
					veil != null
					and veil.get_index() < own.get_index()
					and veil.get_index() < foe.get_index()
				),
			}
		)
	)


static func _with_cells(seen: Array[Dictionary]) -> Array[Dictionary]:
	return seen.filter(
		func(tick: Dictionary) -> bool: return not (tick["cells"] as Array).is_empty()
	)


static func _cells(numbers: Array) -> PackedFloat32Array:
	var all := PackedFloat32Array()
	for cell: PackedFloat32Array in numbers:
		all.append_array(cell)
	return all


## A full form of `frames`, `more` its other fields, saved as `file`.
func _form(file: String, frames: Array, more := {}) -> void:
	var animation := WgBattleAnimation.new()
	var image := Image.create(192 * 2, 192, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	animation.sheet = ImageTexture.create_from_image(image)
	animation.frames.assign(frames)
	for field: String in more:
		animation.set(field, more[field])
	ResourceSaver.save(animation, _folder + file)


## A flat picture of `size`, saved as `file`: a terrain's veil.
func _picture(file: String, size: Vector2i) -> void:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.4, 0.8, 0.2))
	image.save_png(_folder + file)


func _table(table: Dictionary) -> void:
	_world.sandbox.write_json("config/battle_animations.json", table)


## The player's Plainmon paralysing a wild Flamon, then downing it.
func _paralysed() -> StringName:
	_world.moves.find(&"thunder_wave").accuracy = 0
	_world.add_party([_world.make(&"plainmon", [&"thunder_wave", &"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"])
	return await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))


func test_a_foot_anchored_cell_stands_on_its_picture_s_bottom() -> void:
	var whole := WgBattleAnimation.cell_of(0, Vector2(3, -2), WgBattleAnimation.Focus.USER)
	var half := WgBattleAnimation.cell_of(1, Vector2(3, -2), WgBattleAnimation.Focus.USER)
	half[WgBattleAnimation.ZOOM_Y] = -0.5
	var screen := WgBattleAnimation.cell_of(0, Vector2.ZERO, WgBattleAnimation.Focus.SCREEN)
	var frame := _cells([whole, half, screen])
	_form("para.tres", [frame, frame], {"anchor": WgBattleAnimation.Anchor.FOOT})
	_table({"statuses": {"paralysis": "para.tres"}})
	assert_str(await _paralysed()).is_equal("won")
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_greater(0)
	for tick in shown:
		var cells: Array = tick["cells"]
		# The picture's bottom where it stands; the cell 192 high, half up,
		# or 96 high (turned over), 48 up.
		assert_object(cells[0][0]).is_equal(tick["foe"] + Vector2(3, -2) - Vector2(0, 96))
		assert_object(cells[1][0]).is_equal(tick["foe"] + Vector2(3, -2) - Vector2(0, 48))
		# A screen cell where it is.
		assert_object(cells[2][0]).is_equal(_Player.SCREEN_POINT)


func test_an_effect_s_row_is_turned_for_a_foe_s_pokemon() -> void:
	var cell := WgBattleAnimation.cell_of(0, Vector2(10, -6), WgBattleAnimation.Focus.USER)
	cell[WgBattleAnimation.ANGLE] = 30.0
	var frame := _cells([cell])
	_form("flinch.tres", [frame, frame], {"reverse": WgBattleAnimation.Reverse.TURN_CELLS})
	_table({"effects": {"flinch": "flinch.tres"}})
	_world.moves.find(&"fake_out").power = 1
	_world.add_party([_world.make(&"plainmon", [&"fake_out", &"tackle"], 100)])
	# Fake Out, then Tackle.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"])
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))).is_equal(
		"won"
	)
	var shown := _with_cells(_seen)
	assert_int(shown.size()).is_greater(0)
	for tick in shown:
		var drawn: Array = tick["cells"][0]
		assert_object(drawn[0]).is_equal(tick["foe"] + Vector2(0, -24) - Vector2(10, -6))
		assert_float(drawn[1]).is_equal_approx(-210.0, 0.001)


## The player's Plainmon starting Electric Terrain, then downing the wild
## Flamon; the battle's result.
func _electrified(turns := 5) -> StringName:
	_world.add_party([_world.make(&"plainmon", [&"electric_terrain", &"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.config.terrain_turns = turns
	return await _world.play(battle)


## Where the veil first shows, -1 if never.
func _veiled_at() -> int:
	for at in _seen.size():
		if _seen[at]["veil"] >= 0.0:
			return at
	return -1


## True if the veil went from tick `at` to the next by that tick's share
## of its fade, `way` up (1) or down (−1); hidden once gone.
func _faded(at: int, way: float) -> bool:
	var now: float = _seen[at]["veil"]
	var next: float = _seen[at + 1]["veil"]
	# Over 0.3 seconds, as the reference's.
	var expected := clampf(now + way * _seen[at]["seconds"] / 0.3, 0.0, 1.0)
	if next < 0.0:
		return expected < 0.001
	return absf(next - expected) < 0.001


func test_a_terrain_s_veil_fades_in_under_the_pictures_and_stays() -> void:
	_picture("electric.png", Vector2i(448, 364))
	_table({"terrains": {"electric_terrain": "electric.png"}})
	assert_str(await _electrified()).is_equal("won")
	var first := _veiled_at()
	assert_int(first).is_greater(0)
	assert_object(_seen[first]["veil_size"]).is_equal(Vector2(448, 364))
	# From the screen's top left.
	assert_object(_seen[first]["veil_at"]).is_equal(Vector2.ZERO)
	# Over its 0.3 seconds, not at once.
	assert_float(_seen[first]["veil"]).is_equal(0.0)
	assert_float(_seen[first + 1]["veil"]).is_between(0.01, 0.99)
	for at in range(first, _seen.size() - 1):
		assert_bool(_seen[at]["under"]).is_true()
		assert_bool(_faded(at, 1.0)).is_true()
	assert_float(_seen[-1]["veil"]).is_equal(1.0)


func test_the_battle_does_not_wait_for_a_terrain_s_veil() -> void:
	_picture("electric.png", Vector2i(448, 364))
	_table({"terrains": {"electric_terrain": "electric.png"}})
	assert_str(await _electrified()).is_equal("won")
	var veiled := _seen.size()
	_world.root.free()
	_world.cleanup()
	_world = World.new(self)
	_seen.clear()
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.ticked.connect(func(seconds: float) -> void: _see(screen, seconds))
	assert_str(await _electrified()).is_equal("won")
	assert_int(_veiled_at()).is_equal(-1)
	assert_int(_seen.size()).is_equal(veiled)


func test_a_terrain_s_veil_fades_out_as_it_ends() -> void:
	_picture("electric.png", Vector2i(448, 364))
	_table({"terrains": {"electric_terrain": "electric.png"}})
	assert_str(await _electrified(1)).is_equal("won")
	var first := _veiled_at()
	assert_int(first).is_greater(0)
	var gone := first
	while gone < _seen.size() and _seen[gone]["veil"] >= 0.0:
		gone += 1
	assert_int(gone).is_less(_seen.size())
	var top := gone - 1
	while _seen[top]["veil"] < 1.0:
		top -= 1
	# Down over its 0.3 seconds as it came, hidden then.
	assert_int(gone - top).is_greater(2)
	for at in range(top, gone - 1):
		assert_bool(_faded(at, -1.0)).is_true()
	for at in range(gone, _seen.size()):
		assert_float(_seen[at]["veil"]).is_equal(-1.0)


func test_another_terrain_s_veil_pops_from_nothing_in_place_of_the_one_shown() -> void:
	_picture("electric.png", Vector2i(448, 364))
	_picture("grassy.png", Vector2i(320, 240))
	_table({"terrains": {"electric_terrain": "electric.png", "grassy_terrain": "grassy.png"}})
	_world.add_party([_world.make(&"plainmon", [&"grassy_terrain", &"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"])
	var foe := _world.make(&"flamon", [&"tackle"], 5, {"ability": &"electric_surge"})
	assert_str(await _world.play(_world.wild(foe))).is_equal("won")
	var changed := -1
	for at in range(1, _seen.size()):
		if _seen[at]["veil_size"] == Vector2(320, 240) and changed == -1:
			changed = at
	assert_int(changed).is_greater(0)
	assert_object(_seen[changed - 1]["veil_size"]).is_equal(Vector2(448, 364))
	assert_float(_seen[changed - 1]["veil"]).is_equal(1.0)
	assert_float(_seen[changed]["veil"]).is_equal(0.0)
	assert_bool(_faded(changed, 1.0)).is_true()
