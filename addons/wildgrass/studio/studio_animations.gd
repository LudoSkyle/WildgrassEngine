## Studio's move animations as the engine's (feature 47): each RPG Maker
## animation of `Data/Animations.rxdata` a move plays written as a
## `WgBattleAnimation`, `graphics/animations/<number>_<name>.tres` (its
## user's part `<number>_<name>_user.tres`), its sheet copied beside it and
## its sounds to the effects; the two tables linking each move to its
## animations (the target's, `*_MTAT.dat`, and the user's, `*_MTAU.dat`)
## written as the `battle_animations` config's `moves`, the reference's
## generic hit as its `defaults`, and the animations the reference plays
## for its effects as its `effects`.
extends RefCounted

const _Reader := preload("res://addons/wildgrass/studio/marshal_reader.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _StudioSave := preload("res://addons/wildgrass/studio/studio_save.gd")

## The animation a damaging move plays on its target when the target's
## table does not name it: the reference's table's default, written as the
## config's `defaults`.
const DEFAULT_TARGET := 1
## The cells the reference draws from a sheet, and its cell standing for
## the Pokémon's picture.
const SHEET_CELLS := 15
const PICTURE_CELL := 15
## The fields of a reference cell.
const PATTERN := 0
const X := 1
const Y := 2
const ZOOM := 3
const ANGLE := 4
const MIRROR := 5
const OPACITY := 6
const BLEND := 7
## The reference's sheets: 5 cells across, whatever their width, of 192.
const SHEET_COLUMNS := 5
const SHEET_CELL := 192
## The reference's frames a second (60 a second, a frame every 3).
const FRAME_RATE := 60.0
## Its position on the screen (the others: the picture's top, middle, bottom).
const SCREEN_POSITION := 3
## A timing's condition the battle never meets: the move missing.
const ON_MISS := 2
## The animations the reference plays for its effects, by number.
const EFFECTS := {
	"berserk_gene": 475, "flinch": 476, "sand_spit": 494, "snow": 495, "strong_winds": 566
}
## Its flashes' scopes.
const FLASH_SCOPES := {1: "picture", 2: "screen", 3: "hide"}
## Letters written plain in a file's name.
const PLAIN := {
	"à": "a",
	"â": "a",
	"ä": "a",
	"é": "e",
	"è": "e",
	"ê": "e",
	"ë": "e",
	"î": "i",
	"ï": "i",
	"ô": "o",
	"ö": "o",
	"ù": "u",
	"û": "u",
	"ü": "u",
	"ç": "c"
}

## What was met and left, for the report.
var problems: Array[String] = []
var animations_folder := "res://graphics/animations"
var sounds_folder := "res://audio/effects"
var config_path := "res://config/battle_animations.json"

## Studio's project root (the folder holding `Data`).
var _root := ""
var _data_folder := ""
## The animations, by number (null where none).
var _animations: Array = []
## The tables: move number -> animation number, or null for none.
var _targets := {}
var _users := {}
var _has_targets := false
## Studio's moves: number -> [id, whether a status move].
var _moves := {}
## The rows and the files they play (file -> [number, whether on its
## user]), made once.
var _rows := {}
var _defaults := {}
var _effects := {}
var _uses := {}
var _made := false


## `data_folder`: Studio's `Data` folder.
func _init(data_folder: String) -> void:
	_root = data_folder.get_base_dir()
	_data_folder = data_folder
	var path := data_folder.path_join("Animations.rxdata")
	var read: Variant = _Reader.new().read_file(path)
	if read is Array:
		_animations = read
	elif FileAccess.file_exists(path):
		problems.append("Animations.rxdata could not be read")
	var target_file := _table_file("_MTAT.dat")
	_has_targets = not target_file.is_empty()
	_targets = _table(target_file)
	_users = _table(_table_file("_MTAU.dat"))
	var moves := data_folder.path_join("Studio/moves")
	for file in (
		DirAccess.get_files_at(moves)
		if DirAccess.dir_exists_absolute(moves)
		else PackedStringArray()
	):
		if not file.ends_with(".json"):
			continue
		var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string(moves.path_join(file))
		)
		if parsed is Dictionary and (parsed as Dictionary).get("id") is float:
			var move: Dictionary = parsed
			_moves[int(move["id"])] = [file.get_basename(), move.get("category") == "status"]


## Each move's row of the table, by its id: `target` and `user`, the files
## of its animations, each named by its table. A move the target's table
## leaves out has no row, so that it plays its default (`defaults()`), but a
## damaging one with a user's part names `DEFAULT_TARGET`, as a row is read
## whole. One the target's table names, with nothing to play, has an empty
## row: it plays nothing.
func rows() -> Dictionary:
	if _made:
		return _rows
	_made = true
	var numbers := _moves.keys()
	numbers.sort()
	for number: int in numbers:
		var id: String = _moves[number][0]
		var row := {}
		var target: Variant = _targets.get(number)
		var unnamed := _has_targets and not _targets.has(number)
		if unnamed and not _moves[number][1] and _users.get(number) != null:
			target = DEFAULT_TARGET
		for part: Array in [["user", _users.get(number), true], ["target", target, false]]:
			if part[1] == null:
				continue
			var file := _file_of(int(part[1]), part[2])
			if file.is_empty():
				_report("move %s: no animation %d" % [id, part[1]])
			else:
				row[part[0]] = file
				_uses[file] = [int(part[1]), part[2]]
		if not row.is_empty() or _targets.has(number):
			_rows[id] = row
	var hit := _file_of(DEFAULT_TARGET, false)
	if _has_targets and not hit.is_empty():
		_defaults = {"physical": {"target": hit}, "special": {"target": hit}}
		_uses[hit] = [DEFAULT_TARGET, false]
	for effect: String in EFFECTS:
		var file := _file_of(EFFECTS[effect], false)
		if not file.is_empty():
			_effects[effect] = file
			_uses[file] = [EFFECTS[effect], false]
	return _rows


## The `defaults` table: the generic hit for a damaging move no table
## names, none for a status move; empty without the target's table.
func defaults() -> Dictionary:
	rows()
	return _defaults


## The `effects` table: the file of each effect's animation Studio has.
func effects() -> Dictionary:
	rows()
	return _effects


## The animations the rows play: file -> [number, whether on its user].
func uses() -> Dictionary:
	rows()
	return _uses


## The animations events show (Show Animation, 207; feature 48), by their
## `numbers`, each on its target: file -> [number, false], as `uses()`.
## A number Studio has no animation for is left out: the event's command
## reports it.
func shown(numbers: Array[int]) -> Dictionary:
	var made := {}
	for number in numbers:
		var file := file_of(number)
		if not file.is_empty():
			made[file] = [number, false]
	return made


## The file animation `number` is written to, played on its target
## (`<number>_<name>.tres`); "" if Studio has none.
func file_of(number: int) -> String:
	return _file_of(number, false)


## Copies the sheets and sounds the animations played use; the paths
## written.
func write_media() -> Array[String]:
	return write_media_of(uses())


## Copies the sheets and sounds the animations `played` use (file ->
## [number, whether on its user], as `uses()`); the paths written.
func write_media_of(played: Dictionary) -> Array[String]:
	var written: Array[String] = []
	var sheets := {}
	var sounds := {}
	for file: String in played:
		var animation: Dictionary = _animations[played[file][0]]
		var sheet := _sheet_file(animation)
		if not sheet.is_empty():
			sheets[sheet] = animations_folder.path_join(sheet.get_file())
		for timing: Variant in animation.get("timings", []):
			var source := _sound_of(timing if timing is Dictionary else {})
			if not source.is_empty():
				sounds[source] = sounds_folder.path_join(_StudioSounds.game_file(source))
	for source: String in sounds:
		if _StudioSounds.write(source, sounds[source]) == OK:
			written.append(sounds[source])
	for source: String in sheets:
		var target := ProjectSettings.globalize_path(sheets[source])
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		if (
			FileAccess.file_exists(target)
			and FileAccess.get_modified_time(target) >= FileAccess.get_modified_time(source)
		):
			continue
		if DirAccess.copy_absolute(source, target) == OK:
			written.append(sheets[source])
	return written


## Writes each animation the rows play; how many. Their sheets must be
## imported.
func write_animations() -> int:
	return write_animations_of(uses())


## Writes each animation of `played` (as `uses()`); how many. Their sheets
## must be imported.
func write_animations_of(played: Dictionary) -> int:
	var count := 0
	for file: String in played:
		var made := animation(played[file][0], played[file][1])
		var path := animations_folder.path_join(file)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		if _StudioSave.save(made, path) == OK:
			count += 1
	return count


## Adds the rows to the `battle_animations` config, `moves`, `defaults` and
## `effects`, and `tables`' (table -> its rows): a row already there is
## kept as it is. The game's own rows, `extras` (table -> its rows), are
## laid over them all. Its path, or "" if nothing changed.
func write_config(tables := {}, extras := {}) -> String:
	var data := {}
	if FileAccess.file_exists(config_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(config_path))
		if not parsed is Dictionary:
			problems.append("%s: not a JSON object, left as it is" % config_path)
			return ""
		data = parsed
	var made := {"moves": rows(), "defaults": defaults(), "effects": effects().duplicate()}
	for table: String in tables:
		(made.get_or_add(table, {}) as Dictionary).merge(tables[table])
	for table: String in extras:
		made.get_or_add(table, {})
	var added := false
	for table: String in made:
		var kept: Variant = data.get(table, {})
		if not kept is Dictionary:
			problems.append("%s: its %s not an object, left as they are" % [config_path, table])
			continue
		for id: String in made[table]:
			if not (kept as Dictionary).has(id):
				kept[id] = made[table][id]
				added = true
		var own: Variant = extras.get(table, {})
		for id: String in own if own is Dictionary else {}:
			if (kept as Dictionary).get(id) != own[id]:
				kept[id] = own[id]
				added = true
		if not (kept as Dictionary).is_empty():
			data[table] = kept
	if not added:
		return ""
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(config_path.get_base_dir())
	)
	var file := FileAccess.open(config_path, FileAccess.WRITE)
	if file == null:
		problems.append("%s: cannot be written" % config_path)
		return ""
	file.store_string(JSON.stringify(data, "\t") + "\n")
	return config_path


## The animation `number` as the engine's, played on its user (`on_user`)
## or on its target.
func animation(number: int, on_user: bool) -> WgBattleAnimation:
	var data: Dictionary = _animations[number]
	var made := WgBattleAnimation.new()
	var sheet := _sheet_file(data)
	if not sheet.is_empty():
		made.sheet = _texture(animations_folder.path_join(sheet.get_file()))
	made.columns = SHEET_COLUMNS
	# The patterns past the sheet draw nothing in the reference.
	var patterns := -1
	if made.sheet != null:
		patterns = SHEET_COLUMNS * ceili(made.sheet.get_height() / float(SHEET_CELL))
	made.hue = posmod(int(data.get("animation_hue", 0)), 360)
	var position := int(data.get("position", 1))
	made.anchor = (
		clampi(position, WgBattleAnimation.Anchor.TOP, WgBattleAnimation.Anchor.BOTTOM)
		as WgBattleAnimation.Anchor
	)
	if position == SCREEN_POSITION:
		made.anchor = WgBattleAnimation.Anchor.MIDDLE
	made.reverse = reverse_of(str(data.get("name", "")))
	var focus := WgBattleAnimation.Focus.USER if on_user else WgBattleAnimation.Focus.TARGET
	if position == SCREEN_POSITION:
		focus = WgBattleAnimation.Focus.SCREEN
	var picture := WgBattleAnimation.USER_PICTURE if on_user else WgBattleAnimation.TARGET_PICTURE
	var frames: Array = data.get("frames", [])
	var moved := PackedFloat32Array()
	for at in int(data.get("frame_max", frames.size())):
		var cells := PackedFloat32Array()
		var frame: Variant = frames[at] if at < frames.size() else null
		var values := _cells(
			(frame as Dictionary).get("cell_data") if frame is Dictionary else null
		)
		for cell in SHEET_CELLS:
			var numbers := _cell(values, cell, focus)
			if patterns < 0 or numbers.is_empty() or numbers[WgBattleAnimation.PATTERN] < patterns:
				cells.append_array(numbers)
		# At the screen's position, the picture goes to a point of the
		# screen, as the reference's (the engine's `PICTURE_POINT`).
		var picture_cell := _picture_cell(values, picture, focus)
		if not picture_cell.is_empty():
			# After the others, which stand on the picture where it rests.
			cells.append_array(picture_cell)
			moved = picture_cell
		elif not moved.is_empty():
			# The reference leaves the picture where it was moved; the
			# other cells stand on it there.
			var kept := moved.duplicate()
			kept.append_array(cells)
			cells = kept
		made.frames.append(cells)
	for timing: Variant in data.get("timings", []):
		var built := _timing(number, timing if timing is Dictionary else {})
		if not built.is_empty():
			made.timings.append(built)
	return made


## How a name's flags turn the animation for a foe's Pokémon, as the
## reference reads them: `flags/name`, `N` never, else `M` mirrored, else
## `R` its cells turned too.
static func reverse_of(name: String) -> WgBattleAnimation.Reverse:
	var parts := _parts(name)
	if parts.size() != 2:
		return WgBattleAnimation.Reverse.TURN
	if parts[0].contains("N"):
		return WgBattleAnimation.Reverse.NEVER
	if parts[0].contains("M"):
		return WgBattleAnimation.Reverse.MIRROR
	if parts[0].contains("R"):
		return WgBattleAnimation.Reverse.TURN_CELLS
	return WgBattleAnimation.Reverse.TURN


## The file of animation `number` (`<number>_<name>.tres`, `_user` for
## its user's part); "" if there is none.
func _file_of(number: int, on_user: bool) -> String:
	if number < 0 or number >= _animations.size() or not _animations[number] is Dictionary:
		return ""
	var name := str((_animations[number] as Dictionary).get("name", ""))
	var parts := _parts(name)
	var plain := ""
	for letter in (parts[1] if parts.size() == 2 else name).to_lower():
		var written: String = PLAIN.get(letter, letter)
		var kept := (written >= "a" and written <= "z") or (written >= "0" and written <= "9")
		plain += written if kept else "_"
	var words := Array(plain.split("_", false))
	var file := "%03d" % number
	if not words.is_empty():
		file += "_" + "_".join(words)
	return file + ("_user" if on_user else "") + ".tres"


## A name's parts between its `/`, as Ruby splits it: the empty parts at
## its end left out.
static func _parts(name: String) -> PackedStringArray:
	var parts := name.split("/")
	while not parts.is_empty() and parts[-1].is_empty():
		parts.remove_at(parts.size() - 1)
	return parts


## A cell of a frame's `values` as the engine's; empty if the reference
## draws none there.
static func _cell(values: Dictionary, cell: int, focus: int) -> PackedFloat32Array:
	var pattern := _value(values, cell, PATTERN, -1)
	if pattern < 0:
		return PackedFloat32Array()
	var numbers := WgBattleAnimation.cell_of(pattern, _offset(values, cell), focus)
	var zoom := _value(values, cell, ZOOM, 100) / 200.0
	numbers[WgBattleAnimation.ZOOM_X] = zoom
	numbers[WgBattleAnimation.ZOOM_Y] = zoom
	numbers[WgBattleAnimation.ANGLE] = _value(values, cell, ANGLE, 0)
	numbers[WgBattleAnimation.MIRROR] = 1.0 if _value(values, cell, MIRROR, 0) == 1 else 0.0
	numbers[WgBattleAnimation.OPACITY] = _value(values, cell, OPACITY, 255) / 255.0
	var blend := _value(values, cell, BLEND, 0)
	numbers[WgBattleAnimation.BLEND] = blend if blend in WgBattleAnimation.Blend.values() else 0
	return numbers


## The cell moving the Pokémon's picture (`picture`); empty if none.
static func _picture_cell(values: Dictionary, picture: int, focus: int) -> PackedFloat32Array:
	if _value(values, PICTURE_CELL, PATTERN, -1) == -1:
		return PackedFloat32Array()
	var numbers := WgBattleAnimation.cell_of(picture, _offset(values, PICTURE_CELL), focus)
	var zoom := _value(values, PICTURE_CELL, ZOOM, 100) / 100.0
	numbers[WgBattleAnimation.ZOOM_X] = zoom
	numbers[WgBattleAnimation.ZOOM_Y] = zoom
	return numbers


## A cell's place, halved as the reference's (rounded down).
static func _offset(values: Dictionary, cell: int) -> Vector2:
	return Vector2(
		floori(_value(values, cell, X, 0) / 2.0), floori(_value(values, cell, Y, 0) / 2.0)
	)


## A Ruby Table of cells: `{"across": its cells, "fields": its fields
## per cell, "data": its bytes}`; empty if none.
static func _cells(table: Variant) -> Dictionary:
	if not table is Dictionary or not (table as Dictionary).get("data") is PackedByteArray:
		return {}
	var data: PackedByteArray = table["data"]
	if data.size() < 20:
		return {}
	return {"across": data.decode_s32(4), "fields": data.decode_s32(8), "data": data}


## The value of `field` of `cell`, or `otherwise` past the table.
static func _value(values: Dictionary, cell: int, field: int, otherwise: int) -> int:
	if values.is_empty() or cell >= int(values["across"]) or field >= int(values["fields"]):
		return otherwise
	var at := 20 + 2 * (cell + field * int(values["across"]))
	var data: PackedByteArray = values["data"]
	return data.decode_s16(at) if at + 2 <= data.size() else otherwise


## A timing as the engine's: its frame, its sound, its flash; empty if it
## does nothing in a battle.
func _timing(number: int, timing: Dictionary) -> Dictionary:
	if int(timing.get("condition", 0)) == ON_MISS:
		return {}
	var made := {}
	var sound: Variant = timing.get("se")
	var sound_name := str((sound as Dictionary).get("name", "")) if sound is Dictionary else ""
	if not sound_name.is_empty():
		var source := _sound_of(timing)
		if source.is_empty():
			_report("animation %d: no sound %s" % [number, sound_name])
		else:
			made["sound"] = _StudioSounds.game_file(source)
			made["volume"] = int((sound as Dictionary).get("volume", 100)) / 100.0
			made["pitch"] = int((sound as Dictionary).get("pitch", 100)) / 100.0
	var scope := int(timing.get("flash_scope", 0))
	if FLASH_SCOPES.has(scope):
		made["flash"] = FLASH_SCOPES[scope]
		made["seconds"] = int(timing.get("flash_duration", 0)) * 2 / FRAME_RATE
		if scope != 3:
			made["color"] = _color(timing.get("flash_color"))
	if made.is_empty():
		return {}
	made["frame"] = int(timing.get("frame", 0))
	return made


## A Ruby Color (its red, green, blue and alpha, 0 to 255, as doubles).
static func _color(dumped: Variant) -> Color:
	if not dumped is Dictionary or not (dumped as Dictionary).get("data") is PackedByteArray:
		return Color.WHITE
	var data: PackedByteArray = dumped["data"]
	if data.size() < 32:
		return Color.WHITE
	return Color(
		data.decode_double(0) / 255.0,
		data.decode_double(8) / 255.0,
		data.decode_double(16) / 255.0,
		data.decode_double(24) / 255.0
	)


## The file of a timing's sound, if Studio has it and the game plays it.
func _sound_of(timing: Dictionary) -> String:
	var sound: Variant = timing.get("se")
	var sound_name := str((sound as Dictionary).get("name", "")) if sound is Dictionary else ""
	if sound_name.is_empty() or int(timing.get("condition", 0)) == ON_MISS:
		return ""
	var source := _StudioSounds.sound_file(_data_folder, "se", sound_name)
	return source if not source.is_empty() and _StudioSounds.is_played(source) else ""


## The file of an animation's sheet in Studio's project, found whatever
## its case; "" if none.
func _sheet_file(animation: Dictionary) -> String:
	var sheet_name := str(animation.get("animation_name", "")).to_lower()
	if sheet_name.is_empty():
		return ""
	var folder := _root.path_join("graphics/animations")
	for file in (
		DirAccess.get_files_at(folder)
		if DirAccess.dir_exists_absolute(folder)
		else PackedStringArray()
	):
		if file.to_lower() == sheet_name + ".png" or file.to_lower() == sheet_name:
			return folder.path_join(file)
	return ""


## The file in the Data folder whose name ends with `ending`; "" if none.
func _table_file(ending: String) -> String:
	for file in DirAccess.get_files_at(_data_folder):
		if file.ends_with(ending):
			return _data_folder.path_join(file)
	return ""


## A table of move numbers to animation numbers; empty if none.
func _table(path: String) -> Dictionary:
	if path.is_empty():
		return {}
	var read: Variant = _Reader.new().read_file(path)
	if not read is Dictionary:
		_report("%s could not be read" % path.get_file())
		return {}
	return read


## The picture at `path`: imported, else read from its file; null if none.
static func _texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	return ImageTexture.create_from_image(image) if image != null else null


## Reports `problem`, once.
func _report(problem: String) -> void:
	if not problem in problems:
		problems.append(problem)
