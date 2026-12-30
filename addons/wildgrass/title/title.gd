## The way into a game: splashes, the language at first launch, the title
## screen and its choices, a new game or one continued, and back to the title.
class_name WgTitleService
extends RefCounted

## The title screen shows; a game plays its music.
signal title_shown
## A game was left for the title.
signal back_to_title
## A game is on screen, the black lifted: `new`, a new game.
signal game_started(slot: int, new: bool)
signal _game_chosen
## The introduction map is left: back to the title, or a game begun.
signal _intro_left
## A game asked for has begun, or could not.
signal _begin_ended

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const _Story := preload("res://addons/wildgrass/story/story.gd")
const _Entries := preload("res://addons/wildgrass/menu/entries.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Save := preload("res://addons/wildgrass/save/save.gd")
const _Options := preload("res://addons/wildgrass/options/options.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log
## The title screen while it shows.
var screen: WgScreen
## The sound service (feature 15): the title's music.
var audio: WgAudioService
## The data loader: a game starts once everything is read.
var data: WgDataService
## Called by the `quit` choice; the engine's quits the game.
var quit_game := func() -> void: (Engine.get_main_loop() as SceneTree).quit()

var _paths: _Paths
var _config: _ConfigRegistry
var _screens: _ScreenRegistry
var _maps: _Maps
var _save: _Save
var _options: _Options
var _texts: _Texts
var _choices: _Entries
var _starting := false
## The games begun so far: one begun while the title starts ends that start.
var _games_begun := 0
## The games beginning now, waiting for the data or on their way.
var _beginning := 0
## The title's pictures kept for the game, by path: the title shown again
## (back from the menu) reads them no more, as the reference keeps them.
var _kept_images: Dictionary[String, Texture2D] = {}


func _init(
	paths: _Paths,
	logger: _Log,
	config_registry: _ConfigRegistry,
	screen_registry: _ScreenRegistry,
	story: _Story,
	maps: _Maps,
	_dialogue: _Dialogue,
	save: _Save,
	options: _Options,
	texts: _Texts
) -> void:
	_paths = paths
	log = logger
	_config = config_registry
	_screens = screen_registry
	_maps = maps
	_save = save
	_options = options
	_texts = texts
	_choices = _Entries.new(story)
	add_choice(&"play", "wg.title.play", play, "", &"")
	add_choice(&"options", "wg.title.options", open_options, "", &"")
	_choices.add(&"credits", "wg.title.credits", _open_credits, "", &"", _has_credits)
	if _quits_here():
		add_choice(&"quit", "wg.title.quit", quit, "", &"")


## The credits' choice shows only when the `credits` config has some.
func _has_credits(_subject: Variant) -> bool:
	return (_config.get_config(&"credits") as WgCreditsConfig).has_any()


## Seam for the tests: false on the web and on a phone, where a game is not
## quit; the title has no Quit there.
func _quits_here() -> bool:
	return not OS.has_feature("web") and not OS.has_feature("mobile")


func config() -> WgTitleConfig:
	return _config.get_config(&"title") as WgTitleConfig


## Shows the splashes, asks the language at first launch, plays the
## introduction map, then shows the title. Awaited; a second call while it
## runs does nothing. A game begun meanwhile (`new_game()` from a script)
## ends it there, the title not shown; the game quitting too.
func start() -> void:
	if _starting:
		return
	_starting = true
	var begun := _games_begun
	for path in config().splashes:
		var texture := load_image(path, "title splash")
		if texture != null:
			await _until_closed(_screens.open(&"splash", {"texture": texture}))
		if _start_ended(begun):
			_starting = false
			return
	if must_choose_language():
		await choose_language()
	if not _start_ended(begun):
		await play_intro()
	await _until_begun()
	_starting = false
	if not _start_ended(begun):
		show_title()


## Begins a game by `start`, awaited; true if it began.
func _begin(start: Callable) -> bool:
	_beginning += 1
	var began: bool = await start.call()
	_beginning -= 1
	_begin_ended.emit()
	return began


## Waits for the games beginning, if any: whether one began is known then.
func _until_begun() -> void:
	while _beginning > 0:
		await _begin_ended


## True if a game began since `begun`, or if the game quits: the splash or
## the language choice then closed by leaving the tree.
func _start_ended(begun: int) -> bool:
	return _games_begun != begun or _screens.is_ending


## Starts the title over, as the game began: the title screen closes, its
## music stops, then `start()`. Nothing while the title starts.
func restart() -> void:
	if _starting:
		return
	if is_instance_valid(screen) and not screen.is_closed():
		screen.close()
	if audio != null:
		audio.stop_music()
	await start()


## Plays the config's `intro_map` behind the fade, a new game's parts the
## while, the player on its cell (0, 0) facing down, until one of its events
## goes back to the title (`back()`) or a game begins. False, logged, with
## no traveller or a map that cannot be reached; false with none.
func play_intro() -> bool:
	var map_id := StringName(config().intro_map)
	if map_id.is_empty():
		return false
	if _maps.traveller == null or not _maps.has_map(map_id):
		log.error(&"title", "the introduction map '%s' cannot be played" % map_id)
		return false
	var begun := _games_begun
	if data != null:
		await data.wait()
	await _until_begun()
	if _start_ended(begun):
		return false
	var veil := await _cover()
	_save.reset()
	if not await _maps.go_to_cell(map_id, Vector2i.ZERO, Vector2i.DOWN):
		log.error(&"title", "the introduction map '%s' could not be reached" % map_id)
		_save.reset()
		await _uncover(veil)
		return false
	await _uncover(veil)
	await _intro_left
	return true


## True when the language is to be asked: the config wants it, two languages
## or more are choosable, none was ever kept in the options and no game is
## saved.
func must_choose_language() -> bool:
	return (
		config().choose_language
		and _texts.languages().size() >= 2
		and not _options.was_kept(&"language")
		and not has_game()
	)


## Opens the `language_choice` screen; the one picked is kept as the
## `language` option.
func choose_language() -> void:
	var picked := [""]
	var opened := _screens.open(&"language_choice", {"languages": _texts.languages()})
	if opened == null or opened.is_closed():
		return
	# A game's own screen may say the language chosen by the same signal.
	if opened.has_signal(&"chosen"):
		opened.connect(&"chosen", func(code: String) -> void: picked[0] = code)
	await opened.closed
	if str(picked[0]).is_empty():
		return
	if _options.has_option(&"language"):
		_options.set_value(&"language", picked[0])
	else:
		_texts.language = picked[0]


## Opens the `title` screen; the one already open, if it is.
func show_title() -> WgScreen:
	if is_instance_valid(screen) and not screen.is_closed():
		return screen
	screen = _screens.open(&"title")
	if screen != null and not screen.is_closed():
		if audio != null and not config().music.is_empty():
			audio.play_music(config().music)
		title_shown.emit()
	return screen


## Back to the title from a game: every screen closed, the message box and
## what it had to say with them, the maps dropped, every part of the game
## reset. True: the menu closes.
func back() -> bool:
	if _maps.is_changing:
		return false
	# The maps first: a message closing asks nothing of them then.
	_maps.clear()
	_close_screens()
	_save.reset()
	back_to_title.emit()
	_intro_left.emit()
	show_title()
	return true


## True if a slot holds a game.
func has_game() -> bool:
	return _save.slots().any(func(slot: int) -> bool: return _save.has(slot))


## Adds a choice before `before` (the last one if it is not there): its
## callable is awaited and returns true to close the title. An id taken again
## replaces that choice where it stands. Texts are labels.
func add_choice(
	id: StringName, text: String, callable: Callable, condition := "", before: StringName = &"quit"
) -> void:
	_choices.add(id, text, callable, condition, before)


func remove_choice(id: StringName) -> bool:
	return _choices.remove(id)


## Every choice's id, in order.
func choices() -> Array[StringName]:
	return _choices.ids()


## The choices whose condition holds now, in order.
func shown() -> Array[Dictionary]:
	return _choices.shown()


## A new game in `slot`, on the config's start map: the screen fades to black,
## the title hides beneath it, the traveller arrives, black lifts and the
## title closes. False, logged, the title staying, with no start map, no
## traveller, or a start map that cannot be reached.
func new_game(slot := 1) -> bool:
	return await _begin(_new_game.bind(slot))


func _new_game(slot: int) -> bool:
	if data != null:
		await data.wait()
	var settings := config()
	var map_id := StringName(settings.start_map)
	if not _maps.has_map(map_id):
		log.error(&"title", "no start map '%s' for a new game (title config, start_map)" % map_id)
		return false
	if _maps.traveller == null:
		log.error(&"title", "no traveller for a new game: set Wildgrass.maps.traveller")
		return false
	var veil := await _cover()
	_save.new_game(slot)
	_show_screens(false, veil)
	var reached := false
	if (
		settings.start_point.is_empty()
		and settings.start_cell.x >= 0
		and settings.start_cell.y >= 0
	):
		reached = await _maps.go_to_cell(map_id, settings.start_cell, settings.start_direction)
	else:
		reached = await _maps.warp(map_id, StringName(settings.start_point), &"none")
	if not reached:
		log.error(&"title", "the new game could not reach '%s'" % map_id)
		_save.reset()
		_show_screens(true, veil)
		await _uncover(veil)
		return false
	_began()
	await _leave(veil)
	game_started.emit(slot, true)
	return true


## Continues the game of `slot`, leaving the title as a new game does. False,
## the title staying, if it cannot be loaded.
func continue_game(slot: int) -> bool:
	return await _begin(_continue_game.bind(slot))


func _continue_game(slot: int) -> bool:
	if data != null:
		await data.wait()
	var veil := await _cover()
	if not await _save.load_game(slot):
		await _uncover(veil)
		return false
	_show_screens(false, veil)
	_began()
	await _leave(veil)
	game_started.emit(slot, false)
	return true


## The engine's choices.
func play() -> bool:
	if not has_game():
		return await new_game(1)
	return await choose_game()


## Opens `save_slots` over the title; a game chosen there starts as
## `new_game()` or `continue_game()` do. True if one started.
func choose_game() -> bool:
	# The screen closes beneath the fade, before the game is on screen.
	var state := {"started": false, "starting": false}
	var starting := func(slot: int, start: Callable) -> bool:
		state["starting"] = true
		state["started"] = await start.call(slot)
		state["starting"] = false
		_game_chosen.emit()
		return state["started"]
	var opened := _screens.open(
		&"save_slots",
		{
			"new_game": starting.bind(new_game),
			"continue": starting.bind(continue_game),
			"open_options": open_options
		}
	)
	await _until_closed(opened)
	if state["starting"]:
		await _game_chosen
	return state["started"]


func open_options() -> bool:
	await _until_closed(_screens.open(&"options"))
	return false


## Rolls the credits over the title, left at any time, then the title's music
## again from its start.
func _open_credits() -> bool:
	await _until_closed(_screens.open(&"credits", {"can_leave": true}))
	if audio != null:
		audio.play_music(config().music)
	if screen is WgTitleScreen:
		(screen as WgTitleScreen).music_restarted()
	return false


func quit() -> bool:
	quit_game.call()
	return true


## The image at `path`, imported or a plain file; null, reported once, if it
## is missing. With `keep`, read once and kept for the game (the title's
## background and logo; a splash, shown once, is not kept).
func load_image(path: String, requester: String, keep := false) -> Texture2D:
	if keep:
		if not _kept_images.has(path):
			_kept_images[path] = load_image(path, requester)
		return _kept_images[path]
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		if image != null:
			return ImageTexture.create_from_image(image)
	_paths.report_missing(path, requester)
	return null


func _cover() -> WgTransition:
	var veil := (
		_screens.open(&"transition_fade", {"seconds": config().fade_seconds}) as WgTransition
	)
	if veil != null:
		await veil.cover()
	return veil


func _uncover(veil: WgTransition) -> void:
	if veil == null:
		return
	await veil.uncover()
	veil.close()


## Lifts the black over the game, then closes the screens hidden beneath it:
## closed at the end, the screens waiting on a choice are still there when it
## returns.
func _leave(veil: WgTransition) -> void:
	await _uncover(veil)
	_close_screens()


## A game began: an introduction playing is left, a start running ends.
func _began() -> void:
	_games_begun += 1
	_intro_left.emit()


## Closes every open screen, the top one first.
func _close_screens() -> void:
	var open := _screens.stack()
	open.reverse()
	for opened in open:
		if is_instance_valid(opened):
			opened.close()


## Shows or hides every open screen but `kept`.
func _show_screens(shown: bool, kept: WgScreen) -> void:
	for opened in _screens.stack():
		if opened != kept:
			opened.visible = shown


static func _until_closed(opened: WgScreen) -> void:
	if opened != null and not opened.is_closed():
		await opened.closed
