## Studio's transition into a battle (feature 33, step 9), drawn over the
## map as the reference's, chosen by the battle's id (Studio's variable 31)
## among a wild battle's and a trainer's; an id it does not know plays its
## kind's default. A wild battle's default is the reference's first games':
## six flashes, white then black, then its picture sheet
## (`transitions/rby_wild`, 10 × 3 cells) over the whole screen, then
## black; its second and fourth games' are the same with their own sheet;
## its third and fourth games' flash the same, then the map splits in
## lines going either way, or, in a cave, a picture goes black as its
## pixels say, the fourth games' map zooming meanwhile, or, on the sea,
## the map waves; the fifth generation's, the map pinched then zoomed.
## A trainer's default is the reference's first games': the screen going
## black a cell of `transitions/rby_trainer` at a time, as each cell's
## red and green say, then black; its id 0, the sixth generation's: the
## screen going black in tiles of `transitions/black_out00` to `05`, a
## column at a time from the right; its third games' and the Battle
## Frontier's flash as the wild ones, then a picture goes black as its
## pixels say, as the caves'; its fourth games' flash twice, then a
## sheet's cell grows and turns, then its cells play, then a second
## sheet's; Red's flash as the wild ones over a ball, then Crystal's
## sheet; the fifth generation's, the map zoomed a little, then pinched;
## the gym leaders', Diamond's and the fourth games', the trainer's bar,
## the VS beating, its mugshot and its name, then white; Team Rocket's,
## strobes, the map opening on its backgrounds, its mugshot and name
## passing, then white. It stays black:
## the battle screen opens over it.
class_name WgStudioBattleTransition
extends WgBattleTransition

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Split := preload("res://addons/wildgrass/studio/look/studio_transition_split.gd")
const _Cave := preload("res://addons/wildgrass/studio/look/studio_transition_cave.gd")
const _Sea := preload("res://addons/wildgrass/studio/look/studio_transition_sea.gd")
const _Pinch := preload("res://addons/wildgrass/studio/look/studio_transition_pinch.gd")
const _Spin := preload("res://addons/wildgrass/studio/look/studio_transition_spin.gd")
const _Gym := preload("res://addons/wildgrass/studio/look/studio_transition_gym.gd")
const _Rocket := preload("res://addons/wildgrass/studio/look/studio_transition_rocket.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## A wild battle's default, and a trainer's.
const WILD := &"first_wild"
const TRAINER := &"first_trainer"
## The reference's ones by their id, each kind its own.
const WILD_IDS: Dictionary[int, StringName] = {
	0: &"first_wild",
	1: &"gold_wild",
	2: &"crystal_wild",
	3: &"ruby_wild",
	4: &"diamond_wild",
	5: &"heartgold_wild",
	6: &"heartgold_cave_wild",
	7: &"heartgold_sea_wild",
	8: &"black_white_wild",
	9: &"diamond_cave_wild",
	10: &"ruby_cave_wild",
	11: &"black_white_sea_wild",
	12: &"diamond_sea_wild",
}
const TRAINER_IDS: Dictionary[int, StringName] = {
	0: &"sixth_trainer",
	1: &"diamond_trainer",
	3: &"diamond_gym_trainer",
	4: &"heartgold_trainer",
	5: &"ruby_trainer",
	6: &"frontier_vertical_trainer",
	7: &"frontier_horizontal_trainer",
	8: &"red_trainer",
	9: &"black_white_trainer",
	10: &"heartgold_gym_trainer",
	11: &"rocket_trainer",
}
## The ones of a picture sheet, as the first games' wild one: their
## flashes, their count and their strongest alpha; each one's sheet and
## how long its cells play, each the nearest to the time passed, as the
## reference's; its cells; black after it.
const FLASH_SECONDS := 1.5
const FLASH_HALVES := 6
const FLASH_ALPHA := 180
const SHEETS: Dictionary[StringName, Array] = {
	&"first_wild": ["transitions/rby_wild", 0.5],
	&"gold_wild": ["transitions/gold_wild", 1.0],
	&"crystal_wild": ["transitions/crystal_wild", 0.5],
	&"heartgold_wild": ["transitions/heartgold_soulsilver_wild", 1.5],
	&"heartgold_cave_wild": ["transitions/heartgold_soulsilver_cave_wild", 1.5],
	&"red_trainer": ["transitions/crystal_wild", 1.0],
}
## Red's: a ball the whole time, under its sheet, three quarters as big
## in the screen's middle.
const BALL_PICTURE := "transitions/pokeball_gold"
const BALL_ZOOM := 0.75
## The gym leaders': each one's VS, Diamond's and the fourth games'; its
## name's color.
const GYMS: Dictionary[StringName, String] = {
	&"diamond_gym_trainer": "transitions/vs_white",
	&"heartgold_gym_trainer": "transitions/vs_red_crossed",
}
const GYM_NAME_COLOR := 10
## Team Rocket's: its two backgrounds and its strobes; its flashes' count
## as the strobes run.
const ROCKET_PICTURES: Array[String] = [
	"transitions/hgss_bg_1", "transitions/hgss_bg_2", "transitions/hgss_strobes"
]
const ROCKET_FLASH_HALVES := 2
const SHEET_CELLS := Vector2i(10, 3)
const BLACK_SECONDS := 0.25
## The ones splitting the map after their flashes: each one's lines to a
## band; how long the halves take to go; the picture under them.
const SPLITS: Dictionary[StringName, int] = {&"ruby_wild": 1, &"diamond_wild": 6}
const SPLIT_SECONDS := 0.7
const SPLIT_PICTURE := "transitions/black_screen"
## The caves' after their flashes, and the trainer ones going black as
## theirs: each one's picture and whether its map zooms; how long they
## take.
const CAVES: Dictionary[StringName, Array] = {
	&"ruby_cave_wild": ["transitions/ruby_saphir_wild", false],
	&"diamond_cave_wild": ["transitions/diamant_perle_wild", true],
	&"ruby_trainer": ["transitions/ruby_saphir_trainer", false],
	&"frontier_vertical_trainer": ["transitions/battle_frontier_vertical", false],
	&"frontier_horizontal_trainer": ["transitions/battle_frontier_horizontal", false],
}
const CAVE_SECONDS := 1.0
## The sea's after their flashes: whether each one's map sways (else it
## ripples), and the pictures over it.
const SEAS: Dictionary[StringName, Array] = {
	&"heartgold_sea_wild":
	[
		true,
		[
			"transitions/heartgold_soulsilver_sea_wild_01",
			"transitions/heartgold_soulsilver_sea_wild_02",
			"transitions/black_screen",
		],
	],
	&"diamond_sea_wild": [true, ["transitions/diamant_perle_sea_wild"]],
	&"black_white_sea_wild": [false, []],
}
## The fourth games' trainer ones: each one's two sheets; their flashes
## and their count.
const SPINS: Dictionary[StringName, Array] = {
	&"diamond_trainer":
	["transitions/diamant_perle_trainer_01", "transitions/diamant_perle_trainer_02"],
	&"heartgold_trainer":
	["transitions/heartgold_soulsilver_trainer_01", "transitions/heartgold_soulsilver_trainer_02"],
}
const SPIN_FLASH_SECONDS := 0.7
const SPIN_FLASH_HALVES := 2
## The first games' trainer one: its picture, each cell's time to go
## black; how long they take; black after.
const CELLS_PICTURE := "transitions/rby_trainer"
const CELLS_SECONDS := 2.75
## The sixth generation's trainer one: its tiles, how long they take, and
## the pictures each tile goes through, the last black.
const TILES := Vector2i(10, 8)
const TILE_SECONDS := 1.2
const TILE_STEPS := 6
const TILE_PICTURE := "transitions/black_out%02d"
## The screen.
const SCREEN := Vector2(320, 240)
## Time sums drift: its end this close to it.
const EPSILON := 0.0001

var look: WgStudioLookConfig
var _sheet: TextureRect
var _atlas := AtlasTexture.new()
var _cell := Vector2()
var _tiles: Control
var _tile_pictures: Array[Texture2D] = []
var _cells: TextureRect
var _times := PackedFloat32Array()
var _cells_image: Image
var _split: _Split
var _cave: _Cave
var _sea: _Sea
var _pinch: _Pinch
var _spin: _Spin
var _ball: TextureRect
var _gym: _Gym
var _rocket: _Rocket


## Reads its pictures as the game starts (foundation: Screens).
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	for sheet: Array in SHEETS.values():
		_Look.picture(look_config, look_config.interface_folder, sheet[0])
	_Look.picture(look_config, look_config.interface_folder, CELLS_PICTURE)
	_Look.picture(look_config, look_config.interface_folder, BALL_PICTURE)
	for vs: String in GYMS.values() + ROCKET_PICTURES:
		_Look.picture(look_config, look_config.interface_folder, vs)
	_Look.picture(look_config, look_config.interface_folder, SPLIT_PICTURE)
	for cave: Array in CAVES.values():
		_Look.picture(look_config, look_config.interface_folder, cave[0])
	for sea: Array in SEAS.values():
		for picture_name: String in sea[1]:
			_Look.picture(look_config, look_config.interface_folder, picture_name)
	for spin: Array in SPINS.values():
		for picture_name: String in spin:
			_Look.picture(look_config, look_config.interface_folder, picture_name)
	for step in TILE_STEPS:
		_Look.picture(look_config, look_config.interface_folder, TILE_PICTURE % step)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	battle = args.get("battle") as WgBattle
	_sheet = TextureRect.new()
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.visible = false
	var sheet := (
		_Look.picture(look, look.interface_folder, SHEETS[style()][0])
		if SHEETS.has(style())
		else null
	)
	if sheet != null:
		_atlas.atlas = sheet
		_cell = Vector2(sheet.get_size()) / Vector2(SHEET_CELLS)
		_sheet.texture = _atlas
		# The screen's width, in its middle.
		_sheet.size = _cell * SCREEN.x / _cell.x
		_sheet.position.y = (SCREEN.y - _sheet.size.y) / 2.0
	add_child(_sheet)
	move_child(_sheet, 0)
	if style() == &"first_trainer":
		_open_cells()
	if SPLITS.has(style()):
		_split = _Split.new()
		_split.name = "Split"
		_split.setup(SPLITS[style()], _Look.picture(look, look.interface_folder, SPLIT_PICTURE))
		add_child(_split)
		move_child(_split, 0)
	if CAVES.has(style()):
		var cave: Array = CAVES[style()]
		_cave = _Cave.new()
		_cave.name = "Cave"
		_cave.setup(_Look.picture(look, look.interface_folder, cave[0]), cave[1])
		add_child(_cave)
		move_child(_cave, 0)
	if SEAS.has(style()):
		var sea: Array = SEAS[style()]
		var pictures: Array[Texture2D] = []
		for picture_name: String in sea[1]:
			pictures.append(_Look.picture(look, look.interface_folder, picture_name))
		_sea = _Sea.new()
		_sea.name = "Sea"
		_sea.setup(sea[0], pictures)
		add_child(_sea)
		move_child(_sea, 0)
	if style() == &"red_trainer":
		_open_ball()
	if GYMS.has(style()):
		_open_gym()
	if style() == &"rocket_trainer":
		_open_rocket()
	if style() in [&"black_white_wild", &"black_white_trainer"]:
		_pinch = _Pinch.new()
		_pinch.name = "Pinch"
		_pinch.setup(trainer())
		add_child(_pinch)
		move_child(_pinch, 0)
	if SPINS.has(style()):
		var sheets: Array[Texture2D] = []
		for picture_name: String in SPINS[style()]:
			sheets.append(_Look.picture(look, look.interface_folder, picture_name))
		_spin = _Spin.new()
		_spin.name = "Spin"
		_spin.setup(sheets)
		add_child(_spin)
		move_child(_spin, 0)
	for step in TILE_STEPS:
		_tile_pictures.append(_Look.picture(look, look.interface_folder, TILE_PICTURE % step))
	_tiles = Control.new()
	_tiles.name = "Tiles"
	_tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tile := SCREEN / Vector2(TILES)
	for column in TILES.x:
		for row in TILES.y:
			var made := TextureRect.new()
			made.name = "%d_%d" % [column, row]
			made.mouse_filter = Control.MOUSE_FILTER_IGNORE
			made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			made.position = Vector2(column, row) * tile
			made.size = tile
			_tiles.add_child(made)
	add_child(_tiles)
	super._on_open(args)


## The gym leaders' bar, VS, mugshot and name, of its first trainer.
func _open_gym() -> void:
	var trainer := _first_trainer()
	_gym = _Gym.new()
	_gym.name = "Gym"
	var hgss := style() == &"heartgold_gym_trainer"
	_gym.setup(
		trainer.vs_bar,
		_Look.picture(look, look.interface_folder, GYMS[style()]),
		trainer.mugshot,
		hgss
	)
	add_child(_gym)
	move_child(_gym, 0)
	_gym.written = _trainer_name(_gym, _Gym.name_y(hgss), trainer)


## Team Rocket's strobes, map halves, backgrounds, mugshot and name, of its
## first trainer.
func _open_rocket() -> void:
	var trainer := _first_trainer()
	var pictures: Array[Texture2D] = []
	for picture_name in ROCKET_PICTURES:
		pictures.append(_Look.picture(look, look.interface_folder, picture_name))
	_rocket = _Rocket.new()
	_rocket.name = "Rocket"
	_rocket.setup(pictures.slice(0, 2), pictures[2], trainer.mugshot)
	add_child(_rocket)
	move_child(_rocket, 0)
	_rocket.written = _trainer_name(_rocket, _Rocket.NAME_Y, trainer)


## Its battle's first trainer; none: a trainer of nothing.
func _first_trainer() -> WgTrainer:
	var trainers := battle.setup.trainers
	return trainers[0] if not trainers.is_empty() else WgTrainer.new()


## `trainer`'s name under `parent` on line `y`, as Studio writes it.
func _trainer_name(parent: Control, y: float, trainer: WgTrainer) -> Label:
	var written := _Frame.new(look, services.texts).label(
		parent, Vector2(0, y), 0, HORIZONTAL_ALIGNMENT_LEFT, GYM_NAME_COLOR
	)
	written.name = "Name"
	written.text = services.texts.label(trainer.name)
	return written


## Red's ball, under its sheet.
func _open_ball() -> void:
	_ball = TextureRect.new()
	_ball.name = "Ball"
	_ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ball.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ball.texture = _Look.picture(look, look.interface_folder, BALL_PICTURE)
	if _ball.texture != null:
		_ball.size = _ball.texture.get_size() * BALL_ZOOM
		_ball.position = (SCREEN - _ball.size) / 2.0
	add_child(_ball)
	move_child(_ball, 0)


## The first games' trainer one's cells, the screen's width in its middle,
## each pixel of its picture a cell; each cell's time to go black.
func _open_cells() -> void:
	_cells = TextureRect.new()
	_cells.name = "Cells"
	_cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cells.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cells.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_cells)
	var picture := _Look.picture(look, look.interface_folder, CELLS_PICTURE)
	if picture == null:
		return
	var image := picture.get_image()
	for y in image.get_height():
		for x in image.get_width():
			_times.append(cell_time(image.get_pixel(x, y)))
	_cells_image = Image.create(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	_cells.texture = ImageTexture.create_from_image(_cells_image)
	_cells.size = Vector2(image.get_size()) * SCREEN.x / image.get_width()
	_cells.position.y = (SCREEN.y - _cells.size.y) / 2.0


## When a cell of the first games' trainer one goes black, 0 to 1 of the
## way: its red, then its green a 256th as much.
static func cell_time(color: Color) -> float:
	return color.r + color.g / 256.0


## The one it plays: its id's, else its kind's default.
func style() -> StringName:
	if trainer():
		return TRAINER_IDS.get(id(), TRAINER)
	return WILD_IDS.get(id(), WILD)


func length() -> float:
	if style() == &"sixth_trainer":
		return TILE_SECONDS
	if style() == &"first_trainer":
		return CELLS_SECONDS + BLACK_SECONDS
	if GYMS.has(style()):
		return _Gym.SECONDS
	if style() == &"rocket_trainer":
		return _Rocket.SECONDS
	return _flash_seconds() + _cells_seconds() + BLACK_SECONDS


## How long its flashes take: the fourth games' trainer ones', none for
## the fifth generation's, else the wild ones'.
func _flash_seconds() -> float:
	if style() == &"black_white_trainer":
		return 0.0
	return SPIN_FLASH_SECONDS if SPINS.has(style()) else FLASH_SECONDS


## How long its part after its flashes plays.
func _cells_seconds() -> float:
	if SPLITS.has(style()):
		return SPLIT_SECONDS
	if CAVES.has(style()):
		return CAVE_SECONDS
	if SEAS.has(style()):
		return _Sea.SECONDS
	if style() in [&"black_white_wild", &"black_white_trainer"]:
		return _Pinch.length_of(trainer())
	if SPINS.has(style()):
		return _Spin.SECONDS
	return SHEETS[style()][1]


func draw_at(seconds: float) -> void:
	var shown := get_node_or_null(veil) as ColorRect
	if shown == null:
		return
	if style() == &"sixth_trainer":
		# Black at its end, as its last tiles.
		shown.color = Color(0, 0, 0, 1.0 if seconds >= TILE_SECONDS - EPSILON else 0.0)
		for column in TILES.x:
			var step := tile_step(seconds / TILE_SECONDS, column)
			for row in TILES.y:
				var tile := _tiles.get_child(column * TILES.y + row) as TextureRect
				tile.texture = _tile_pictures[step] if step >= 0 else null
		return
	if style() == &"first_trainer":
		_draw_cells(seconds)
		shown.color = Color(0, 0, 0, 1.0 if seconds >= CELLS_SECONDS else 0.0)
		return
	if _gym != null:
		_gym.show_at(seconds)
		shown.color = _Gym.veil_at(seconds)
		return
	if _rocket != null:
		_rocket.show_at(seconds)
		shown.color = (
			flash_at(seconds, _Rocket.STROBES, ROCKET_FLASH_HALVES)
			if seconds < _Rocket.STROBES
			else _Rocket.veil_at(seconds)
		)
		return
	var flash := _flash_seconds()
	for part: Control in [_sheet, _split, _cave, _sea, _pinch, _spin]:
		if part != null:
			part.visible = seconds >= flash
	if seconds < flash:
		var halves := SPIN_FLASH_HALVES if SPINS.has(style()) else FLASH_HALVES
		shown.color = flash_at(seconds, flash, halves)
		return
	shown.color = Color(0, 0, 0, 1.0 if seconds >= flash + _cells_seconds() else 0.0)
	_draw_after_flashes(seconds - flash)


## Its flashes `seconds` in, `halves` of them, white then black, in
## `flash`, as the reference's.
static func flash_at(seconds: float, flash: float, halves: int) -> Color:
	var wave := sin(seconds / flash * halves / 2.0 * TAU)
	var lit := 1.0 if wave > 0.0 else 0.0
	return Color(lit, lit, lit, int(snappedf(wave * wave, 0.01) * FLASH_ALPHA) / 255.0)


## Its sheet's cells, its split, its cave's, its sea's, its pinch or its
## spin, `passed` after its flashes.
func _draw_after_flashes(passed: float) -> void:
	if _split != null:
		_split.show_at(minf(passed / SPLIT_SECONDS, 1.0))
	elif _cave != null:
		_cave.show_at(minf(passed / CAVE_SECONDS, 1.0))
	elif _sea != null:
		_sea.show_at(minf(passed, _Sea.SECONDS))
	elif _pinch != null:
		_pinch.show_at(passed)
	elif _spin != null:
		_spin.show_at(passed)
	else:
		var cells := SHEET_CELLS.x * SHEET_CELLS.y
		var at := roundi(minf(passed / _cells_seconds(), 1.0) * (cells - 1))
		_atlas.region = Rect2(Vector2(at % SHEET_CELLS.x, at / SHEET_CELLS.x) * _cell, _cell)


func _draw_cells(seconds: float) -> void:
	if _cells_image == null:
		return
	var at := seconds / CELLS_SECONDS
	var width := _cells_image.get_width()
	for index in _times.size():
		var black := _times[index] < at
		_cells_image.set_pixel(
			index % width, index / width, Color.BLACK if black else Color(0, 0, 0, 0)
		)
	_cells.texture = ImageTexture.create_from_image(_cells_image)


## The picture of the tile in `column` (from the left) `at` of the way, 0
## to 1: none yet, then each of `black_out05` to `00`, the right first.
static func tile_step(at: float, column: int) -> int:
	var passed := at * (TILES.x + TILE_STEPS) - (TILES.x - column)
	if passed < 0.0:
		return -1
	return maxi(TILE_STEPS - 1 - int(passed), 0)
