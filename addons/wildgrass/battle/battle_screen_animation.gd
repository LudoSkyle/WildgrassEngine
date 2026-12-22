## The battle screen's animations (feature 47): an `animation` event played
## with the files the `battle_animations` config names for its move (else
## for its type and category), or in
## another of its tables (`values`' `table`: a status, a stat, a weather…),
## found in the `graphics` folder's `animations/`: a sheet alone (`.png`),
## a `WgBattleAnimation` (`.tres`), or a `WgBattleAnimationScene`
## (`.tscn`). Loaded as the turn's events come, kept for the battle.
extends RefCounted

const _Player := preload("res://addons/wildgrass/battle/battle_animation_player.gd")
const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _ScreenVeil := preload("res://addons/wildgrass/battle/battle_screen_veil.gd")
## Where the animations are, in the `graphics` folder.
const FOLDER := "animations/"

## What plays them on the screen.
var player: _Player
## The terrain's veil.
var veil: _ScreenVeil

var _screen: WeakRef
var _table: WgBattleAnimationsConfig
var _paths: WgPathsService
## Each file read, by the side it plays on and its name in the table
## (`_key()`): a `WgBattleAnimation`, a `PackedScene`, or null when it
## can't be.
var _loaded: Dictionary[String, Resource] = {}
## The paths asked of the loader, not yet taken.
var _asked: Dictionary[String, bool] = {}


func _init(screen: WgBattleScreen, table: WgBattleAnimationsConfig, paths: WgPathsService) -> void:
	_screen = weakref(screen)
	_table = table
	_paths = paths
	player = _Player.new(screen)
	veil = _ScreenVeil.new(screen)


## Asks the loader for the files `events`' animations play, read meanwhile.
func prepare(events: Array[WgBattleEvent]) -> void:
	for each in events:
		var event := each
		if event.kind == &"send_out" and event.battler.shown_like().is_shiny():
			event = _sparkles(event.battler)
		if event.kind != &"animation":
			continue
		for part in _parts(event):
			var file := _file(event, part)
			var path := _path(file)
			if file.is_empty() or _loaded.has(_key(file, part)) or _asked.has(path):
				continue
			if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK:
				_asked[path] = true


## Plays `event`: the bars gone, the row's sound, the user's part on its
## user then the target's on each target together (a charging turn: its
## `charge` on its user), the bars of those it played on back. Nothing,
## and no wait, when the table has nothing of it.
func play(event: WgBattleEvent) -> void:
	var screen := _screen.get_ref() as WgBattleScreen
	if screen == null or _table == null:
		return
	if _table_of(event) != &"":
		await _play_row(screen, event)
		return
	if event.battler == null:
		return
	var targets: Array[WgBattler] = []
	targets.assign(event.values.get("targets", []))
	var plays: Array[Array] = []
	for part in _parts(event):
		var played := _resource(_file(event, part), part)
		if played != null:
			plays.append([played, part != "target"])
	if plays.is_empty():
		return
	_ScreenBars.moved(screen)
	var sound := _file(event, "sound")
	if not sound.is_empty() and screen.audio != null:
		screen.audio.effect(StringName(sound))
	for each in plays:
		if screen.is_freed():
			return
		if each[0] is PackedScene:
			await player.play_scene(each[0], event.battler, targets, each[1])
		else:
			await player.play(each[0], event.battler, targets, each[1])
	if screen.is_freed():
		return
	_ScreenBars.show(screen, event.battler)
	for target in targets:
		_ScreenBars.show(screen, target)


## `battler`, just come in, sparkles if the Pokémon it shows is shiny:
## the `shiny` sound and the `effects`' `shiny` on it, over its picture.
## The battle does not wait for them.
func sparkle(battler: WgBattler) -> void:
	var screen := _screen.get_ref() as WgBattleScreen
	if screen == null or screen.is_freed():
		return
	var look: Dictionary = screen._looks.get(battler, {})
	var shown := look.get("look", battler.pokemon) as WgPokemon
	if not shown.is_shiny():
		return
	screen._sound(&"shiny")
	var event := _sparkles(battler)
	var played := _resource(_file(event, "on"), "on")
	if played == null:
		return
	# Its own player: another's may come meanwhile, the battle's own too.
	var beside := _Player.new(screen)
	beside.beside = true
	await _play_on(beside, played, battler, false)
	if is_instance_valid(beside.layer):
		beside.layer.queue_free()


static func _sparkles(battler: WgBattler) -> WgBattleEvent:
	var event := WgBattleEvent.of(&"animation", battler)
	event.what = &"shiny"
	event.values = {"table": &"effects"}
	return event


## Plays the row of another table on its Pokémon as drawn, never turned
## for a foe's (a side has its own in a `_back` file) but an effect's; on
## none (a weather, a terrain) a sheet is drawn at the screen's point. A
## terrain's picture (`.png`) is its veil instead, the battle not waiting
## for it; `none`, the terrain gone, fades it out. The bars left as they
## are; nothing when it names nothing.
func _play_row(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	if _table_of(event) == &"terrains" and _veiled(event):
		return
	var on := event.battler
	if on == null:
		for shown: WgBattler in screen._shown:
			if shown != null:
				on = shown
				break
	var part: String = _parts(event)[0]
	var played := _resource(_file(event, part), part)
	if on == null or played == null:
		return
	await _play_on(player, played, on, _table_of(event) != &"effects")


## `played`, a file read, on `on` alone by `by`.
static func _play_on(by: _Player, played: Resource, on: WgBattler, as_drawn: bool) -> void:
	var targets: Array[WgBattler] = [on]
	if played is PackedScene:
		await by.play_scene(played as PackedScene, on, targets, true, as_drawn)
	else:
		await by.play(played as WgBattleAnimation, on, targets, true, as_drawn)


## True if `event`, a terrain's, is its veil's: shown, or faded out.
func _veiled(event: WgBattleEvent) -> bool:
	if event.what == &"none":
		veil.fade(null)
		return true
	var file := _file(event, "screen")
	if file.get_extension().to_lower() != "png":
		return false
	var path := _path(file)
	var texture := _read(file, path) as Texture2D
	if texture == null:
		if _paths != null:
			_paths.report_missing(path, "battle_animations")
		return true
	veil.fade(texture)
	return true


## The files read, and the loads asked, let go: the screen closing.
func close() -> void:
	for path in _asked:
		if (
			ResourceLoader.load_threaded_get_status(path)
			!= ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		):
			ResourceLoader.load_threaded_get(path)
	_asked.clear()
	_loaded.clear()


## The parts `event` plays: its `charge`, else the user's then the
## target's.
static func _parts(event: WgBattleEvent) -> Array[String]:
	if _table_of(event) != &"":
		return ["on" if event.battler != null else "screen"]
	if str(event.values.get("part", "")) == "charge":
		return ["charge"]
	return ["user", "target"]


func _file(event: WgBattleEvent, part: String) -> String:
	if _table == null:
		return ""
	var table := _table_of(event)
	if table != &"":
		var back := event.battler != null and event.battler.side == 0
		return _table.file_for(table, event.what, back)
	var screen := _screen.get_ref() as WgBattleScreen
	var move := screen._find_move(event.what) if screen != null else null
	return _table.file_of(event.what, part, move)


## The table of `event` other than `moves`, else none.
static func _table_of(event: WgBattleEvent) -> StringName:
	return StringName(str(event.values.get("table", "")))


func _path(file: String) -> String:
	return _paths.resolve(&"graphics", FOLDER + file) if _paths != null else ""


## What `file` plays as `part` (the user's and the charge on the user,
## the target's on each target); read once, null when missing.
func _resource(file: String, part: String) -> Resource:
	if file.is_empty():
		return null
	var key := _key(file, part)
	if _loaded.has(key):
		return _loaded[key]
	var path := _path(file)
	var read := _read(file, path)
	var made: Resource = null
	if read is Texture2D:
		var focus := WgBattleAnimation.Focus.USER
		if part == "target":
			focus = WgBattleAnimation.Focus.TARGET
		elif part == "screen":
			focus = WgBattleAnimation.Focus.SCREEN
		made = WgBattleAnimation.from_sheet(read as Texture2D, focus)
	elif read is WgBattleAnimation or read is PackedScene:
		made = read
	if made == null and _paths != null:
		_paths.report_missing(path, "battle_animations")
	_loaded[key] = made
	return made


## `file`, at `path`, read: its load asked meanwhile, in the project, or
## a picture outside it; null when missing.
func _read(file: String, path: String) -> Resource:
	if _asked.has(path):
		_asked.erase(path)
		return ResourceLoader.load_threaded_get(path)
	if ResourceLoader.exists(path):
		return load(path)
	if _paths != null and file.get_extension().to_lower() == "png":
		return _paths.texture(path)
	return null


## A file's key: a sheet is centred on the user, on its targets or on the
## screen by its part.
static func _key(file: String, part: String) -> String:
	return ("user" if part in ["user", "charge", "on"] else part) + ":" + file
