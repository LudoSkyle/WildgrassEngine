## Studio's other battle animations as the engine's (feature 47), as the
## reference plays them: its status, stat and shiny sheets written as full
## forms standing on the Pokémon's foot, its weathers' animations made
## scenes, its terrains' pictures their veils, copied to the game's
## `graphics/animations` with their sounds; the `battle_animations`
## config's `statuses`, `stats`, `effects`' `shiny`, `weathers` and
## `terrains` (`rows()`, which the move animations' `write_config()` writes).
extends RefCounted

const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _StudioSave := preload("res://addons/wildgrass/studio/studio_save.gd")

## The sheets, by their file in Studio's `graphics/animations` (the game's
## too): their cells across and down, the seconds they play (each cell in
## turn, the last at the end), where each cell's bottom stands from the
## Pokémon's foot, their zoom, and the sound they start with (Studio's
## `audio/se/moves`), as the reference's.
const SHEETS := {
	"status/poison.png": [Vector2i(12, 10), 1.2, Vector2(-3, 3), 1.0, "poison"],
	"status/sleep-front.png": [Vector2i(12, 10), 1.0, Vector2(-40, 3), 1.0, "asleep"],
	"status/sleep-back.png": [Vector2i(12, 10), 1.0, Vector2(58, -15), 1.0, "asleep"],
	"status/freeze.png": [Vector2i(16, 15), 1.0, Vector2(-3, 31), 1.0, "freeze"],
	"status/burn.png": [Vector2i(9, 8), 1.0, Vector2(2, 44), 1.0, "burn"],
	"status/paralysis.png": [Vector2i(10, 8), 1.0, Vector2(0, 3), 1.0, "paralysis"],
	"status/confusion.png": [Vector2i(12, 12), 2.0, Vector2(-4, -29), 0.5, "confusion"],
	"status/attract.png": [Vector2i(18, 17), 1.0, Vector2.ZERO, 1.0, "attract"],
	"stat_up.png": [Vector2i(12, 10), 1.5, Vector2(-2, 10), 0.75, ""],
	"stat_down.png": [Vector2i(12, 10), 1.5, Vector2(-2, 10), 0.75, ""],
	# Its cells, 150 high, centred 20 above the foot: their bottom 55 under.
	"shiny.png": [Vector2i(12, 10), 1.5, Vector2(-5, 55), 1.0, ""],
}
## The weathers' scenes: the pictures (Studio's `graphics/animations/weather`)
## and the sound (Studio's `audio/se`) each uses. The reference's harsh sun
## plays the sun's, its heavy rain the rain's picture.
const WEATHERS := {
	"rain": [["rain_drop.png"], "rain_battle"],
	"hardrain": [["rain_drop.png"], "rain_battle"],
	"sunny": [["hexagon-blurry.png", "sunny-ray.png"], "sunny_battle"],
	"sandstorm": [["sandstorm-grain.png"], "sandstorm_battle"],
	"hail": [["ice.png"], "hail_battle"],
}
## The terrains, each a picture of Studio's `graphics/battlebacks/terrain`.
const TERRAINS: Array[String] = [
	"electric_terrain", "grassy_terrain", "misty_terrain", "psychic_terrain"
]
## Each table's rows: what plays the file of `SHEETS`, `WEATHERS` or
## `TERRAINS` it names.
const ROWS := {
	"statuses":
	{
		"poison": "status/poison.png",
		"toxic": "status/poison.png",
		"sleep": "status/sleep-front.png",
		"sleep_back": "status/sleep-back.png",
		"freeze": "status/freeze.png",
		"burn": "status/burn.png",
		"paralysis": "status/paralysis.png",
		"confusion": "status/confusion.png",
		"attract": "status/attract.png",
	},
	"stats": {"rise": "stat_up.png", "fall": "stat_down.png"},
	"effects": {"shiny": "shiny.png"},
	"weathers":
	{
		"rain": "rain",
		"hardrain": "hardrain",
		"sunny": "sunny",
		"hardsun": "sunny",
		"sandstorm": "sandstorm",
		"hail": "hail",
	},
}
## The reference's screen, which a weather's tone covers.
const SCREEN := Vector2(320, 240)
## The weathers' random places, the same at each import.
const SEED := 47
## The sun's pictures' opacity, 128 of 255.
const HALF := Color(1, 1, 1, 128 / 255.0)

## What was met and left, for the report.
var problems: Array[String] = []
var animations_folder := "res://graphics/animations"
var sounds_folder := "res://audio/effects"

## Studio's project root (the folder holding `Data`).
var _root := ""
var _data_folder := ""


## `data_folder`: Studio's `Data` folder.
func _init(data_folder: String) -> void:
	_root = data_folder.get_base_dir()
	_data_folder = data_folder


## Each table's rows, of what Studio has: table -> its id -> its file of
## the game's `graphics/animations`.
func rows() -> Dictionary:
	var made := {}
	for table: String in ROWS:
		var found := {}
		for id: String in ROWS[table]:
			var named: String = ROWS[table][id]
			if table == "weathers" and _has_weather(named):
				found[id] = "weather/%s.tscn" % named
			elif table != "weathers" and FileAccess.file_exists(_sheet(named)):
				found[id] = named.get_basename() + ".tres"
		made[table] = found
	var terrains := {}
	for terrain in TERRAINS:
		if FileAccess.file_exists(_terrain(terrain)):
			terrains[terrain] = "terrain/%s.png" % terrain
	made["terrains"] = terrains
	return made


## Copies the sheets, pictures and sounds Studio has; the paths written.
## What it lacks is reported.
func write_media() -> Array[String]:
	var written: Array[String] = []
	var copies := {}
	var sounds := {}
	for sheet: String in SHEETS:
		if not FileAccess.file_exists(_sheet(sheet)):
			_report("no sheet graphics/animations/%s" % sheet)
			continue
		copies[_sheet(sheet)] = animations_folder.path_join(sheet)
		var sound := _sound("se/moves", SHEETS[sheet][4])
		if not sound.is_empty():
			sounds[sound] = sounds_folder.path_join(_StudioSounds.game_file(sound))
	for weather: String in WEATHERS:
		for picture: String in WEATHERS[weather][0]:
			var source := _sheet("weather/" + picture)
			if not FileAccess.file_exists(source):
				_report("no picture graphics/animations/weather/%s" % picture)
				continue
			copies[source] = animations_folder.path_join("weather/" + picture)
		var sound := _sound("se", WEATHERS[weather][1])
		if not sound.is_empty():
			sounds[sound] = sounds_folder.path_join(_StudioSounds.game_file(sound))
	for terrain in TERRAINS:
		if FileAccess.file_exists(_terrain(terrain)):
			copies[_terrain(terrain)] = animations_folder.path_join("terrain/%s.png" % terrain)
		else:
			_report("no picture graphics/battlebacks/terrain/%s.png" % terrain)
	for sound: String in sounds:
		if _StudioSounds.write(sound, sounds[sound]) == OK:
			written.append(sounds[sound])
	for source: String in copies:
		if _copy(source, copies[source]):
			written.append(copies[source])
	return written


## Writes the sheets' forms and the weathers' scenes; how many. Their
## pictures must be imported.
func write_animations() -> int:
	var count := 0
	for sheet: String in SHEETS:
		if FileAccess.file_exists(_sheet(sheet)):
			var path := animations_folder.path_join(sheet.get_basename() + ".tres")
			var made := form(sheet)
			_name_external([made.get_script(), made.sheet], path)
			if _save(made, path):
				count += 1
	for weather: String in WEATHERS:
		if _has_weather(weather):
			var path := animations_folder.path_join("weather/%s.tscn" % weather)
			var used: Array = [load("res://addons/wildgrass/battle/battle_animation_scene.gd")]
			for picture: String in WEATHERS[weather][0]:
				used.append(_picture(picture))
			_name_external(used, path)
			if _save(scene(weather), path):
				count += 1
	return count


## The form of `sheet` (a key of `SHEETS`): each cell in turn but the
## last, over its seconds, its bottom on the Pokémon's foot, its sound as
## it starts.
func form(sheet: String) -> WgBattleAnimation:
	var numbers: Array = SHEETS[sheet]
	var grid: Vector2i = numbers[0]
	var made := WgBattleAnimation.new()
	made.sheet = _texture(animations_folder.path_join(sheet), _sheet(sheet))
	if made.sheet != null:
		made.cell_size = Vector2i(made.sheet.get_size()) / grid
	made.columns = grid.x
	made.anchor = WgBattleAnimation.Anchor.FOOT
	made.reverse = WgBattleAnimation.Reverse.NEVER
	# The reference shows cell floor(p × (cells − 1)) at p of its length:
	# the last one only as it ends.
	var cells := grid.x * grid.y - 1
	made.fps = cells / float(numbers[1])
	for pattern in cells:
		var cell := WgBattleAnimation.cell_of(pattern, numbers[2], WgBattleAnimation.Focus.USER)
		cell[WgBattleAnimation.ZOOM_X] = numbers[3]
		cell[WgBattleAnimation.ZOOM_Y] = numbers[3]
		made.frames.append(cell)
	var sound := _sound("se/moves", numbers[4])
	if not sound.is_empty():
		made.timings.append(
			{"frame": 0, "sound": _StudioSounds.game_file(sound), "volume": 1.0, "pitch": 1.0}
		)
	return made


## The scene of `weather` (a key of `WEATHERS`), as the reference's.
func scene(weather: String) -> PackedScene:
	var root := WgBattleAnimationScene.new()
	root.name = weather.to_pascal_case()
	var animator := AnimationPlayer.new()
	animator.name = "AnimationPlayer"
	var animation := Animation.new()
	var library := AnimationLibrary.new()
	library.add_animation(&"player", animation)
	animator.add_animation_library(&"", library)
	_own(root, animator)
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var pictures: Array = WEATHERS[weather][0]
	var picture := _picture(pictures[0])
	match weather:
		"rain", "hardrain":
			_rain(root, animation, random, picture, 200 if weather == "hardrain" else 120)
		"sunny":
			_sunny(root, animation, random, picture, _picture(pictures[1]))
		"sandstorm":
			_sandstorm(root, animation, random, picture)
		"hail":
			_hail(root, animation, random, picture)
	var sound := _sound("se", WEATHERS[weather][1])
	if not sound.is_empty():
		var track := animation.add_track(Animation.TYPE_METHOD)
		animation.track_set_path(track, ^".")
		animation.track_insert_key(
			track,
			0.0,
			{"method": &"sound", "args": [StringName(_StudioSounds.game_file(sound)), 0.8, 1.0]}
		)
	var packed := _StudioSave.pack(root)
	root.free()
	return packed


## Its drops, from above the screen, falling (+100, +1440) as they fade
## over 1.5 seconds.
static func _rain(
	root: Node, animation: Animation, random: RandomNumberGenerator, drop: Texture2D, count: int
) -> void:
	animation.length = 1.5
	for at in count:
		var start := Vector2(random.randi_range(-100, 320), -random.randi_range(30, 1200))
		var sprite := _sprite(root, "Drop%d" % at, drop, false, start)
		_keys(animation, sprite, "position", [0.0, start, 1.5, start + Vector2(100, 1440)])
		_keys(animation, sprite, "modulate", [0.0, Color.WHITE, 1.5, Color(1, 1, 1, 0)])


## Its rays opening, its hexagons crossing one after another, the screen
## yellowing then back, over 2.2 seconds.
static func _sunny(
	root: Node,
	animation: Animation,
	random: RandomNumberGenerator,
	hexagon: Texture2D,
	ray: Texture2D
) -> void:
	animation.length = 2.2
	var rays := []
	for at in 10:
		rays.append([at, random.randi_range(-30, 20), random.randi_range(995, 1005)])
	# Drawn by their depth, the hexagons' 1000, made first.
	rays.sort_custom(
		func(one: Array, other: Array) -> bool:
			return one[2] < other[2] or one[2] == other[2] and one[0] < other[0]
	)
	for made: Array in rays.filter(func(each: Array) -> bool: return each[2] < 1000):
		_ray(root, animation, ray, made)
	for number in 7:
		_hexagon(root, animation, hexagon, number)
	for made: Array in rays.filter(func(each: Array) -> bool: return each[2] >= 1000):
		_ray(root, animation, ray, made)
	_tone(root, animation, Color8(255, 255, 71), 96)


## A ray `made` (`[number, angle, depth]`) opening from the top left
## after 0.1 seconds over 0.8, fading after 0.5 over 0.3.
static func _ray(root: Node, animation: Animation, ray: Texture2D, made: Array) -> void:
	var sprite := _sprite(root, "Ray%d" % made[0], ray, false, Vector2(-64, 30))
	sprite.rotation_degrees = -made[1]
	sprite.scale = Vector2.ZERO
	_keys(animation, sprite, "scale", [0.1, Vector2.ZERO, 0.9, Vector2.ONE * 3.0])
	_keys(animation, sprite, "modulate", [0.0, HALF, 0.6, HALF, 0.9, Color(1, 1, 1, 0)])


## Hexagon `number` crossing and growing after 0.1 seconds and 0.2 each
## before it, over 0.9: shown at once, fading after 0.6 over 0.3.
static func _hexagon(root: Node, animation: Animation, hexagon: Texture2D, number: int) -> void:
	var wait := 0.1 + 0.2 * number
	var sprite := _sprite(root, "Hexagon%d" % number, hexagon, true, Vector2(-64, 30))
	sprite.scale = Vector2.ONE * 0.3
	_keys(animation, sprite, "position", [wait, Vector2(-64, 30), wait + 0.9, Vector2(146, 180)])
	_keys(animation, sprite, "scale", [wait, Vector2.ONE * 0.3, wait + 0.9, Vector2.ONE * 1.5])
	var gone := Color(1, 1, 1, 0)
	_keys(
		animation,
		sprite,
		"modulate",
		[0.0, gone, wait - 0.001, gone, wait, HALF, wait + 0.6, HALF, wait + 0.9, gone]
	)


## Its grains blowing across, the screen sandy then back, over 2.2 seconds.
static func _sandstorm(
	root: Node, animation: Animation, random: RandomNumberGenerator, grain: Texture2D
) -> void:
	animation.length = 2.2
	# Its colour over the white grain, as the reference means it.
	var tinted := Color.WHITE.lerp(Color8(151, 117, 58), 210 / 255.0)
	var gone := Color(tinted, 0)
	for at in 24:
		var y := random.randi_range(0, 240)
		var start := Vector2(-random.randi_range(50, 1500), y)
		var sprite := _sprite(root, "Grain%d" % at, grain, true, start)
		_keys(animation, sprite, "position", [0.2, start, 1.4, start + Vector2(1500, 0)])
		_keys(animation, sprite, "modulate", [0.0, tinted, 1.399, tinted, 1.4, gone])
	_tone(root, animation, Color8(189, 148, 82), 164)


## Its stones falling (+150, +1440) and turning a quarter over 1.5
## seconds, fading after 1.
static func _hail(
	root: Node, animation: Animation, random: RandomNumberGenerator, ice: Texture2D
) -> void:
	animation.length = 1.5
	for at in 32:
		var start := Vector2(random.randi_range(-100, 320), -random.randi_range(30, 1200))
		var sprite := _sprite(root, "Stone%d" % at, ice, true, start)
		sprite.scale = Vector2.ONE * 0.25
		_keys(animation, sprite, "position", [0.0, start, 1.5, start + Vector2(150, 1440)])
		_keys(animation, sprite, "rotation", [0.0, 0.0, 1.5, deg_to_rad(-90.0)])
		var gone := Color(1, 1, 1, 0)
		_keys(animation, sprite, "modulate", [0.0, Color.WHITE, 1.0, Color.WHITE, 1.5, gone])


## The screen turned towards `color`, up to `strength` of 255 over 0.6
## seconds, held 1, back over 0.6; over the weather's pictures too, as the
## reference's tone.
static func _tone(root: Node, animation: Animation, color: Color, strength: int) -> void:
	var tone := ColorRect.new()
	tone.name = "Tone"
	tone.size = SCREEN
	tone.color = Color(color, 0)
	tone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_own(root, tone)
	var full := Color(color, strength / 255.0)
	var none := Color(color, 0)
	_keys(animation, tone, "color", [0.0, none, 0.6, full, 1.6, full, 2.2, none])


static func _sprite(
	root: Node, sprite_name: String, picture: Texture2D, centred: bool, place: Vector2
) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = sprite_name
	sprite.texture = picture
	sprite.centered = centred
	sprite.position = place
	sprite.modulate = Color(1, 1, 1, 0)
	_own(root, sprite)
	return sprite


static func _own(root: Node, node: Node) -> void:
	root.add_child(node)
	node.owner = root


## A track of `node`'s `property`, its keys `[time, value, time, value…]`.
static func _keys(animation: Animation, node: Node, property: String, keys: Array) -> void:
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, NodePath("%s:%s" % [node.name, property]))
	for at in range(0, keys.size(), 2):
		animation.track_insert_key(track, keys[at], keys[at + 1])


## True if Studio has `weather`'s pictures.
func _has_weather(weather: String) -> bool:
	for picture: String in WEATHERS[weather][0]:
		if not FileAccess.file_exists(_sheet("weather/" + picture)):
			return false
	return true


func _picture(picture: String) -> Texture2D:
	var file := "weather/" + picture
	return _texture(animations_folder.path_join(file), _sheet(file))


func _sheet(file: String) -> String:
	return _root.path_join("graphics/animations").path_join(file)


func _terrain(terrain: String) -> String:
	return _root.path_join("graphics/battlebacks/terrain/%s.png" % terrain)


## Studio's sound `sound_name` of `folder`, if the game plays it; "" if not
## named or missing (reported).
func _sound(folder: String, sound_name: String) -> String:
	if sound_name.is_empty():
		return ""
	var source := _StudioSounds.sound_file(_data_folder, folder, sound_name)
	if source.is_empty() or not _StudioSounds.is_played(source):
		_report("no sound audio/%s/%s" % [folder, sound_name])
		return ""
	return source


## Copies `source` to `target` (a game's path) unless it is there already,
## as new; true if copied.
static func _copy(source: String, target: String) -> bool:
	var path := ProjectSettings.globalize_path(target)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if (
		FileAccess.file_exists(path)
		and FileAccess.get_modified_time(path) >= FileAccess.get_modified_time(source)
	):
		return false
	return DirAccess.copy_absolute(source, path) == OK


## Saves `resource` at `path`; true if saved.
static func _save(resource: Resource, path: String) -> bool:
	if resource == null:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	return _StudioSave.save(resource, path) == OK


## The ids of the files `used` in the file saved at `path`, named after
## them rather than Godot's random letters, which could spell anything.
static func _name_external(used: Array, path: String) -> void:
	var local := ProjectSettings.localize_path(path)
	var count := 0
	for each: Variant in used:
		var file := each as Resource
		if file == null or file.resource_path.is_empty():
			continue
		count += 1
		var plain := file.resource_path.get_file().get_basename().to_snake_case()
		file.set_id_for_path(local, "%d_%s" % [count, plain.replace("-", "_")])


## The picture at `path` (the game's): imported, else read from it, else
## from Studio's `source`; null if none.
static func _texture(path: String, source: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	for file: String in [path, source]:
		if FileAccess.file_exists(file):
			var image := Image.load_from_file(file)
			if image != null:
				return ImageTexture.create_from_image(image)
	return null


## Reports `problem`, once.
func _report(problem: String) -> void:
	if not problem in problems:
		problems.append(problem)
