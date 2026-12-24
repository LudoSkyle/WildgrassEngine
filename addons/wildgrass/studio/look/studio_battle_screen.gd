## Studio's battle screen (feature 33, step 9): the engine's battle screen
## drawn as the reference draws it, on 320 × 240, every number read from
## the reference's code. The message box is Studio's `message_box` window
## across the bottom, over the player's bar, gone between messages; the
## bars are Studio's, where the reference puts them; the player chooses on
## the four buttons of `battle/actions_` in the game's language, then a
## move on its type's button (`battle/types`) beside its PP, then a target
## on Studio's target bars, the arrow swaying beside the chosen one,
## nothing said meanwhile ("What will {pokemon} do?" is not). Its pictures
## come from the look's `interface_folder` (`WgStudioLookConfig`). An
## ability's or an item's banner is the reference's, by its Pokémon's place;
## the party balls too, and the ball thrown, its item's sheet. The
## experience gained is the reference's screen, a run at a time
## (`studio_battle_experience.gd`); the background the reference's
## (`studio_battle_background.gd`); a trainer's VS the reference's
## (`WgStudioBattleVs`). The buttons, the moves, the bars and the window
## come and go as the reference's. Point `wildgrass/screens/battle` to its
## scene.
class_name WgStudioBattleScreen
extends WgBattleScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Bar := preload("res://addons/wildgrass/studio/look/studio_battle_bar.gd")
const _Choices := preload("res://addons/wildgrass/studio/look/studio_battle_choices.gd")
const _Description := preload("res://addons/wildgrass/studio/look/studio_battle_description.gd")
const _LastItem := preload("res://addons/wildgrass/studio/look/studio_battle_last_item.gd")
const _Banner := preload("res://addons/wildgrass/studio/look/studio_battle_banner.gd")
const _PartyBalls := preload("res://addons/wildgrass/studio/look/studio_battle_party_balls.gd")
const _Ball := preload("res://addons/wildgrass/studio/look/studio_battle_ball.gd")
const _Experience := preload("res://addons/wildgrass/studio/look/studio_battle_experience.gd")
const _Motion := preload("res://addons/wildgrass/studio/look/studio_battle_motion.gd")
const _Fade := preload("res://addons/wildgrass/studio/look/studio_battle_fade.gd")
const _Background := preload("res://addons/wildgrass/studio/look/studio_battle_background.gd")
const _Platforms := preload("res://addons/wildgrass/studio/look/studio_battle_platforms.gd")
const _Intro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")
const _Mega := preload("res://addons/wildgrass/studio/look/studio_battle_mega.gd")

## The message window, the `message_box` skin cut by the reference's
## builder for it, across the bottom; its text 16 in and 10 down, two
## lines of 16, in colour 10.
const WINDOW := Rect2(0, 188, 320, 52)
const WINDOW_BUILDER: Array[int] = [16, 10, 288, 30, 16, 10, 16, 10]
const TEXT_AT := Vector2(16, 198)
const TEXT_WIDTH := 288
const TEXT_COLOR := 10
## A message's speaker's window, the reference's name window: Studio's
## `message` skin, at the window's left, above it by the window builder's
## top and bottom and a line (10 + 10 + 16), the name in font 0.
const SPEAKER_AT := Vector2(0, 152)
## Where a single battle's bars stand: the player's under the box, the
## foe's at the top right (a double's: `double_bars`, the reference's too).
const BARS: Array[Vector2] = [Vector2(2, 198), Vector2(184, 9)]
## Where a single battle's banners stand: the player's at the left, the
## foe's at the right (a double's: `double_banners`, the reference's too).
const BANNERS: Array[Vector2] = [Vector2(2, 59), Vector2(177, 145)]
## The four buttons, FIGHT, BAG, POKÉMON, RUN, the cells of
## `battle/actions_`, a Safari battle's of `battle/actions_safari_`; all but
## the chosen one at 179 of 255.
const BUTTONS: Array[Vector2] = [
	Vector2(172, 172), Vector2(246, 182), Vector2(162, 201), Vector2(236, 211)
]
const DIMMED := 179.0 / 255.0
## Each status's tint, its alpha how far it is blended at its strongest:
## the reference's.
const STATUS_TINTS: Dictionary[StringName, Color] = {
	&"poison": Color(0.4, 0.0, 0.49, 0.6),
	&"toxic": Color(0.4, 0.0, 0.49, 0.6),
	&"freeze": Color(0.23, 0.56, 1.0, 0.6),
	&"paralysis": Color(0.39, 0.47, 0.0, 0.6),
	&"burn": Color(0.45, 0.0, 0.0, 0.8),
}
## The arrow, 10 to the left of the chosen button and 6 down: to a new one
## in 0.1 s (a target in 0.2 s), its button lit then; then 5 pixels to the
## left in 0.5 s and back, again and again.
const ARROW_SHIFT := Vector2(-10, 6)
const ARROW_MOVE := 0.1
const ARROW_SWAY := 5.0
const ARROW_SWAY_SECONDS := 0.5
## The pictures the battle screen draws, read as the game starts.
const PICTURES: Array[String] = [
	"battle/actions_",
	"battle/actions_safari_",
	"battle/arrow",
	"battle/battlebar_actor",
	"battle/battlebar_ally",
	"battle/battlebar_enemy",
	"battle/battlebar_",
	"battle/battlebar_exp",
	"battle/bars_hp",
	"battle/bars_exp",
	"battle/ball",
	"battlebar_gender",
	"statuts",
	"shiny",
	"battle/types",
	"battle/pp_box",
	"battle/background",
	"battle/target_bar_enemy",
	"battle/target_bar_ally",
	"battle/target_bar_player",
	"battle/battlebar_actor_3v3",
	"battle/battlebar_ally_3v3",
	"battle/battlebar_enemy_3v3",
	"battle/battlebar_3v3_",
	"battle/battlebar_exp_3v3",
	"battle/bars_hp_3v3",
	"battle/bars_exp_3v3",
	"battle/target_bar_enemy_3v3",
	"battle/target_bar_ally_3v3",
	"battle/target_bar_player_3v3",
	"battle/button_x",
	"battle/button_y",
	"battle/description_box",
	"battle/last_item_box",
	"battle/ability_bar_actor",
	"battle/ability_bar_ally",
	"battle/ability_bar_enemy",
	"battle/ball_win_actor",
	"battle/ball_win_enemy",
	"battle/ball_normal",
	"battle/ball_sick",
	"battle/ball_dead",
	"battle/ball_null",
	"pokedex/key_short",
	"battle/button_mega",
	"battle/button_mega_activated",
	"skill_categories",
	"battle/expbar",
	"battle/bars_exp_distrib",
	"battle/exp_level_up",
	"battle/exp_stats_bar",
]

@export_group("Studio texts")
## A target's line under its name, by the move's efficiency on it: twice
## or more, none, less than once, else.
@export var efficiency_texts: Array[String] = [
	"wg.battle.target.super_effective",
	"wg.battle.target.no_effect",
	"wg.battle.target.not_very_effective",
	"wg.battle.target.effective",
]
## The Y button's word on the menu (the player's bars), the X button's on
## the moves (the move's description).
@export
var button_texts: Array[String] = ["wg.battle.button.information", "wg.battle.button.description"]
## The X button's word on the menu with no last item; the last item's
## "Use".
@export var no_item_text := "wg.bag.no_item"
@export var use_text := "wg.bag.use"
## A triple's X button on the menu: "Shift".
@export var shift_text := "wg.battle.shift.button"

var look: WgStudioLookConfig

var _frame: _Frame
var _buttons: Array[TextureRect] = []
## Each arrow, by its cursor's path: an `_Arrow`.
var _arrows: Dictionary[NodePath, _Arrow] = {}
## The buttons' and the moves' ways in and out.
var _motion: _Motion
## The message window's fade in and out.
var _fade: _Fade
## The player's Pokémon in the battle's order as the events played begin.
var _order: Array = []
var _run_screen: _Experience
## The background, a GIF playing on the screen's clock; null if a picture.
var _backdrop: _Background.Played
## The platforms under the Pokémon; null for none.
var _platforms: _Platforms
## Whether the player's first Pokémon came out, the opening over; whether
## the battle's end plays.
var _opened := false
var _ending := false


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures, its window and the colours' palette; the battle's
## first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.message_theme(look_config)
	for font_id: String in ["0", "20"]:
		_Look.font(look_config, font_id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture_name: String in PICTURES:
		_Frame.find_picture(look_config, picture_name, language)
	_Look.skin(look_config, "message_box")
	_Look.image(look_config, look_config.skins_folder, "_colors")
	WgStudioBattleVs.pictures_of(look_config)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	# The reference's tints: blended over the picture, the freeze steady.
	tint_blend = true
	tints = STATUS_TINTS.duplicate()
	tint_lows = {&"freeze": 1.0}
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	battle = args.get("battle") as WgBattle
	_build()
	var shown := args.duplicate()
	var found := _Background.find(
		self, args.get("battle") as WgBattle, args.get("background") as Texture2D
	)
	shown["background"] = found["picture"]
	_backdrop = shown["background"] as _Background.Played
	super._on_open(shown)
	# Nothing said yet: no window.
	super._show_box(false)
	if battle != null:
		_platforms = _Platforms.of(self, found) as _Platforms
		_slide_scenery(0.0 if _Intro.on_vs(battle) else _Intro.SLIDE_X)
		_order = battle.sides[0].filter(
			func(battler: WgBattler) -> bool: return battler.trainer_index == 0
		)


## The screen's clock moves the arrows, the panels and the bars too; one
## starting in this tick starts from its beginning.
func advance(delta: float) -> void:
	var seconds := delta * speed()
	_motion.advance(seconds)
	_fade.advance(seconds)
	for cursor: NodePath in _arrows:
		# A panel going out stops its arrow, as the reference's.
		if not _motion.leaving(_panel_of(cursor)):
			_arrows[cursor].time += seconds
	if _run_screen != null:
		_run_screen.advance(seconds)
	if _backdrop != null:
		_backdrop.advance(seconds)
	for slot in bars.size():
		var shown_bar := _bar(slot) as _Bar
		if shown_bar != null:
			shown_bar.slide(seconds)
	super.advance(delta)
	_Frame.follow_shadow_of(get_node_or_null(message))
	_Frame.follow_shadow_of(get_node_or_null(speaker_name))
	_motion.place()
	_fade.place()
	for arrow: _Arrow in _arrows.values():
		arrow.place()


## Studio's box goes between every two messages, the player's bar under it
## seen; as the reference's, it stays through the opening, until the
## player's first Pokémon are out (in a Safari battle, the wild one), and
## through the words of a battle lost.
func _box_goes() -> bool:
	_opened = _opened or _shown[1 if battle != null and battle.setup.safari else 0] != null
	return battle != null and _opened and not (_ending and battle.result == &"lost")


## The battle's end: a battle lost keeps its box between its words.
func _end() -> void:
	_ending = true
	await super._end()


## The platforms slide in with the opening's pictures.
func _slide_scenery(shift: float) -> void:
	if _platforms != null:
		_platforms.slide(shift)


## The arrow goes to the chosen button, the menu's, a move's or a target's:
## at once as its panel shows, else in its time; the button is lit as it
## arrives.
func _show_cursor(cursor: NodePath, _labels: Array[NodePath], at: int) -> void:
	var arrow: _Arrow = _arrows[cursor]
	var panel := _panel_of(cursor)
	var lit := func() -> void: _light(cursor, at)
	arrow.go(_Choices.arrow_place(self, cursor, at), not _motion.shown_before(panel), lit)


## The moves go up and down their list, round at either end.
func _next_place(what: StringName, at: int, event: InputEvent) -> int:
	if what != &"moves":
		return super._next_place(what, at, event)
	var count := _choosing.moves.size()
	var to := at
	if dialogue.is_action(event, "up"):
		to = posmod(at - 1, count)
	elif dialogue.is_action(event, "down"):
		to = posmod(at + 1, count)
	return to if to != at else -1


## The moves are a column: left and right always leave them, to the next
## one of a rotation battle's row.
func _leaves_the_moves(_way: StringName, _at: int) -> bool:
	return true


func _show_move(own: WgBattler) -> void:
	_Choices.show_moves(self, own)


func _show_targets(move: WgMove) -> void:
	_Choices.show_targets(self, move)


func _show_ring(own: WgBattler) -> void:
	_Choices.show_ring(self, own)


func _show_description(move: WgMove) -> void:
	_Description.show(self, move)


func _show_mega(own: WgBattler) -> void:
	_Mega.show(self, own)


## A Mega Evolution plays the reference's animation (step 11).
func _change_form(event: WgBattleEvent) -> void:
	if event.what == &"mega":
		await _Mega.play(self, event)
	else:
		await super._change_form(event)


func _show_last_item(item: WgItem) -> void:
	_LastItem.show(self, item)


func _show_menu() -> void:
	_LastItem.show_button(self)


## The box shown, or hidden: its message window fading out if it shows.
func _show_box(shown: bool) -> void:
	if shown:
		_fade.box_shown()
		super._show_box(true)
	elif not _fade.box_goes():
		super._show_box(false)


## The buttons or the moves go out to the right edge, then hide.
func _way_out(panel: NodePath) -> void:
	await _motion.way_out(panel)


## Builds Studio's box, buttons and bars in place of the engine's, under
## the same names.
func _build() -> void:
	var shown_box := get_node(box) as Control
	shown_box.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	for engine_node: NodePath in [message, prompt, menu]:
		_drop(engine_node)
	var written := _frame.label(
		shown_box,
		TEXT_AT - shown_box.position,
		TEXT_WIDTH,
		HORIZONTAL_ALIGNMENT_LEFT,
		TEXT_COLOR,
		"0",
		true,
		16
	)
	written.name = String(message).get_file()
	_add_window(written)
	var shown_menu := Control.new()
	shown_menu.name = String(menu).get_file()
	shown_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown_box.add_child(shown_menu)
	_buttons.clear()
	var in_safari := battle != null and battle.setup.safari
	var sheet := _frame.picture("battle/actions_safari_" if in_safari else "battle/actions_")
	for index in BUTTONS.size():
		var button := _frame.sprite(shown_menu, "", BUTTONS[index] - shown_box.position)
		button.texture = _Frame.cell(sheet, index, 4, 1)
		button.name = String(menu_labels[index]).get_file()
		_buttons.append(button)
	_add_arrow(shown_menu, menu_cursor, ARROW_MOVE)
	_drop(moves_panel)
	_drop(targets_panel)
	_Choices.build_moves(self, shown_box)
	_Choices.build_targets(self, shown_box)
	_Choices.build_ring(self, shown_box)
	_add_arrow(get_node(moves_panel), move_cursor, ARROW_MOVE)
	_add_arrow(get_node(targets_panel), target_cursor, _Choices.TARGET_MOVE)
	_motion = _Motion.new(self, [menu, moves_panel], [targets_panel])
	_fade = _Fade.new(self)
	for slot in bars.size():
		var at := get_node(bars[slot]).get_index()
		_drop(bars[slot])
		var made := _Bar.new()
		made.name = String(bars[slot]).get_file()
		made.position = BARS[slot % 2]
		made.setup(_frame, services.pokedex)
		add_child(made)
		move_child(made, at)
	for paths: Array[NodePath] in [banners, item_banners]:
		for slot in paths.size():
			var at := get_node(paths[slot]).get_index()
			_drop(paths[slot])
			var made := _Banner.new()
			made.name = String(paths[slot]).get_file()
			made.position = BANNERS[slot % 2]
			made.setup(_frame, slot % 2 == 1)
			add_child(made)
			move_child(made, at)
	var at_ball := get_node(ball).get_index()
	_drop(ball)
	var thrown := _Ball.new()
	thrown.name = String(ball).get_file()
	add_child(thrown)
	move_child(thrown, at_ball)
	var at_vs := get_node(vs).get_index()
	_drop(vs)
	var shown_vs := WgStudioBattleVs.new()
	shown_vs.name = String(vs).get_file()
	shown_vs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown_vs.setup(look)
	add_child(shown_vs)
	move_child(shown_vs, at_vs)
	var balls := _PartyBalls.new()
	balls.name = "PartyBalls"
	balls.setup(_frame)
	add_child(balls)
	move_child(balls, get_node(box).get_index())
	_build_speaker()
	_Description.build(self)
	_LastItem.build(self)
	_Mega.build(self)
	_run_screen = _Experience.new()
	_run_screen.setup(_frame)
	add_child(_run_screen)
	move_child(_run_screen, get_node(box).get_index())


## The speaker's window dressed as the reference's name window.
func _build_speaker() -> void:
	var window := get_node_or_null(speaker) as Control
	if window == null:
		return
	window.remove_theme_stylebox_override(&"panel")
	window.theme = _Look.message_theme(look)
	window.theme_type_variation = &"StudioName"
	var written := get_node_or_null(speaker_name) as Label
	if written != null:
		written.label_settings = null
		written.custom_minimum_size.y = _Look.line_height(look, "0")
		written.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_Look.add_shadow(written, look)


## Where the reference puts a battle message's name window.
func _place_speaker(window: Control) -> void:
	window.reset_size()
	window.position = SPEAKER_AT


## Studio's experience screen, over the battle under the box.
func experience_screen() -> _Experience:
	return _run_screen


## Waits for Confirm, as the reference's stats' panel does.
func wait_confirm() -> void:
	phase = &"stats"
	_confirmed = false
	while not _confirmed and not _freed:
		await _await(ticked, 0.0)


func _on_input(event: InputEvent) -> bool:
	if phase == &"stats" and dialogue != null and dialogue.is_action(event, "confirm"):
		_confirmed = true
		phase = &"playing"
		return true
	return super._on_input(event)


## The events played, the battle's order kept through their Pokémon sent
## out.
func _play(events: Array[WgBattleEvent]) -> void:
	await super._play(events)
	_order = _Experience.order_after(_order, events, events.size())


## A run of experience shown in the reference's screen.
func _experiences(events: Array[WgBattleEvent], start: int) -> int:
	var order := _Experience.order_after(_order, events, start)
	return await _Experience.play(self, order, events, start)


## The message window behind `written`, over the bottom of the screen.
func _add_window(written: Label) -> void:
	var window := Panel.new()
	window.name = "Window"
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.show_behind_parent = true
	var skin := _Look.skin(look, "message_box")
	if skin != null:
		window.add_theme_stylebox_override(&"panel", _Look.skin_box(skin, WINDOW_BUILDER))
	else:
		window.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	written.add_child(window)
	written.move_child(window, 0)
	window.position = (
		WINDOW.position - (written.get_parent() as Control).position - written.position
	)
	window.size = WINDOW.size


## Takes the engine's node at `path` away, if the scene has it.
func _drop(path: NodePath) -> void:
	var found := get_node_or_null(path)
	if found != null:
		found.get_parent().remove_child(found)
		found.free()


## The arrow of `cursor` on `parent`, its way to a new place `way` long.
func _add_arrow(parent: Node, cursor: NodePath, way: float) -> void:
	var made := _frame.sprite(parent, "battle/arrow", Vector2.ZERO)
	made.name = String(cursor).get_file()
	_arrows[cursor] = _Arrow.new(made, way)


## The panel of `cursor`'s arrow.
func _panel_of(cursor: NodePath) -> NodePath:
	if cursor == menu_cursor:
		return menu
	return moves_panel if cursor == move_cursor else targets_panel


## The chosen button of `cursor`'s panel lit, the others dimmed.
func _light(cursor: NodePath, at: int) -> void:
	if cursor == menu_cursor:
		for index in _buttons.size():
			_buttons[index].modulate.a = 1.0 if index == at else DIMMED
	elif cursor == move_cursor:
		_Choices.light_moves(self, at)


## An arrow: on its way to its button, then swaying; its button lit as it
## arrives.
class _Arrow:
	extends RefCounted
	var node: Control
	## Seconds its way to a new place takes.
	var way := 0.0
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	## Seconds since it left.
	var time := 0.0
	## Lights its button as it arrives; called once.
	var lit := Callable()

	func _init(arrow: Control, seconds: float) -> void:
		node = arrow
		way = seconds

	## Goes to `place`: at once if `silent`, `lit` called now; else in its
	## way's time, `lit` called as it arrives.
	func go(place: Vector2, silent: bool, then: Callable) -> void:
		from = place if silent else node.position
		to = place
		time = 0.0
		lit = then
		if silent:
			_arrive()
		node.position = from

	func place() -> void:
		var at := to
		if time < way:
			at = from.lerp(to, time / way)
		else:
			_arrive()
			var swayed := fposmod(time - way, ARROW_SWAY_SECONDS * 2.0)
			var share := swayed / ARROW_SWAY_SECONDS
			at.x -= ARROW_SWAY * (share if share <= 1.0 else 2.0 - share)
		node.position = at.round()

	func _arrive() -> void:
		if lit.is_valid():
			var calling := lit
			lit = Callable()
			calling.call()
