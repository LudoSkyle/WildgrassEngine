## The battle screen (feature 33), the engine's look: the Pokémon where the
## reference puts them, their bars and the box as the main games' single
## screen. It plays the logic's events one after the other with the
## reference's timings, and asks the player: FIGHT, BAG, POKÉMON, RUN. The
## engine draws it with Godot's controls; a game points
## `wildgrass/screens/battle` to its own.
##
## `Wildgrass.screens.open(&"battle", {battle, background, player})`: the
## `WgBattle` to play, a background texture (none: drawn), the player's
## name; the services (`texts`, `dialogue`, `audio`, `screens`; the
## engine's). `run()` plays it to its end and returns its result; the
## caller closes it. Opening reads only its Pokémon's pictures.
class_name WgBattleScreen
extends WgScreen

## Each tick of the screen's clock, its seconds (sped up if held).
signal ticked(seconds: float)
## A message written in the box.
signal said(text: String)
## A choice made in a menu; -1: cancelled.
signal picked(index: int)

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _MessageTags := preload("res://addons/wildgrass/dialogue/message_tags.gd")
const _ScreenBall := preload("res://addons/wildgrass/battle/battle_screen_ball.gd")
const _ScreenParty := preload("res://addons/wildgrass/battle/battle_screen_party.gd")
const _ScreenWelcome := preload("res://addons/wildgrass/battle/battle_screen_welcome.gd")
const _ScreenBanner := preload("res://addons/wildgrass/battle/battle_screen_banner.gd")
const _ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")

## The reference's timings, in seconds (60 frames a second).
const INTRO_SLIDE := 0.8
const THROW := 0.5
const GROW := 0.1
const SHRINK := 0.1
const BLINKS := 3
const BLINK := 0.2
const FAINT := 0.1
const FAINT_SINK := 32.0
## The HP gauge goes 1 HP a frame, in 12 to 60 frames.
const HP_FRAMES_MIN := 12
const HP_FRAMES_MAX := 60
const FRAME := 1.0 / 60.0
## The screen fades out to the map in 16 frames.
const END_FADE := 16.0 / 60.0
## A status's tint goes and comes back in this many seconds.
const TINT_LOOP := 4.0
## Time sums drift: a wait ends this close to its end.
const EPSILON := 0.0001
## The experience gauge fills its whole width in this many seconds at most,
## 1 point a frame at least (the reference's).
const EXPERIENCE_FILL := 2.0
## Where each side's Pokémon stands: the middle of its picture's bottom.
const ANCHORS: Array[Vector2] = [Vector2(78, 184), Vector2(242, 138)]
## A ball thrown at the foe (step 4), the reference's timings: its flight
## and arc, the foe going into it, its fall and bounces, then each shake and
## the still time after it.
const CATCH_THROW := 0.4
const CATCH_ARC := 64.0
const CATCH_SHRINK := 0.2
const CATCH_DROP := 48.0
const CATCH_BOUNCES: Array[float] = [0.2, 0.6, 1.0]
const CATCH_BOUNCE_HEIGHTS: Array[float] = [24.0, 8.0]
const CATCH_PAUSE := 0.5
const CATCH_SHAKE := 0.5
const CATCH_STILL := 0.5
const CATCH_TILT := 0.35
const CATCH_SPARKLE := 0.5
const DEFLECT := 0.3
const DEFLECT_ARC := 48.0
const SPARKLE_DOTS := 6

@export_group("Nodes")
## A `TextureRect` showing the background given; hidden when none.
@export var background: NodePath = ^"Background"
## Each side's `Sprite2D`: the player's, the foe's.
@export var pictures: Array[NodePath] = [^"Own", ^"Foe"]
## Each side's `WgBattleBar`.
@export var bars: Array[NodePath] = [^"OwnBar", ^"FoeBar"]
## Each side's banner of an ability or an item (step 6): a `Control`
## with a `Text` `Label`, hidden until shown.
@export var banners: Array[NodePath] = [^"OwnBanner", ^"FoeBanner"]
## The ball thrown and opened: any `Control`.
@export var ball: NodePath = ^"Ball"
## The trainer's picture, where its Pokémon will stand (step 7c).
@export var trainer_picture: NodePath = ^"Trainer"
## The `Label` of the box's messages.
@export var message: NodePath = ^"Box/Message"
## The `Label` beside the menu: "What will {pokemon} do?".
@export var prompt: NodePath = ^"Box/Prompt"
## The menu, its four `Label`s and its cursor.
@export var menu: NodePath = ^"Box/Menu"
@export var menu_labels: Array[NodePath] = [
	^"Box/Menu/Fight", ^"Box/Menu/Bag", ^"Box/Menu/Pokemon", ^"Box/Menu/Run"
]
@export var menu_cursor: NodePath = ^"Box/Menu/Cursor"
## The moves, their four `Label`s, their cursor and the chosen one's type
## and PP.
@export var moves_panel: NodePath = ^"Box/Moves"
@export var move_labels: Array[NodePath] = [
	^"Box/Moves/Move1", ^"Box/Moves/Move2", ^"Box/Moves/Move3", ^"Box/Moves/Move4"
]
@export var move_cursor: NodePath = ^"Box/Moves/Cursor"
@export var move_info: NodePath = ^"Box/Moves/Info"

@export_group("Texts")
@export var menu_texts: Array[String] = [
	"wg.battle.menu.fight", "wg.battle.menu.bag", "wg.battle.menu.pokemon", "wg.battle.menu.run"
]
## `{pokemon}`.
@export var what_will_text := "wg.battle.what_will"
## `{pp}`, `{max}`: shown over the move's type.
@export var pp_text := "wg.battle.pp"
## Said once the player lost, unless the battle may be lost: `{player}`;
## `{money}` too, the money lost (step 3).
@export var lost_texts: Array[String] = [
	"wg.battle.lost.no_more", "wg.battle.lost.dropped", "wg.battle.lost.blacked_out"
]
## The same against a trainer (step 7): the money given to the winner.
@export var trainer_lost_texts: Array[String] = [
	"wg.battle.lost.no_more", "wg.battle.trainer.paid", "wg.battle.lost.blacked_out"
]
## "{title} {name} is about to send in {pokemon}. Will you switch your
## Pokémon?", yes or no (step 7c).
@export var switch_offer_text := "wg.battle.trainer.switch_offer"
## A level gained (feature 29's words): `{pokemon}`, `{level}`.
@export var grew_text := "wg.party.grew"
## The welcome of a caught Pokémon (step 4): `{pokemon}`; the box,
## `{box}`.
@export var dex_added_text := "wg.battle.dex_added"
@export var nickname_text := "wg.battle.nickname"
@export var naming_text := "wg.naming.nickname"
@export var box_sent_text := "wg.box.sent"
## The most letters of a nickname.
@export var nickname_letters := 12

@export_group("Look")
## The sky and the ground drawn when no background is given, and the
## ground's two platforms.
@export var sky := Color(0.62, 0.82, 0.95)
@export var ground := Color(0.55, 0.78, 0.45)
@export var platform := Color(0.42, 0.65, 0.33)
## Each status's tint at its strongest.
@export var tints: Dictionary[StringName, Color] = {
	&"poison": Color(0.75, 0.45, 0.9),
	&"toxic": Color(0.75, 0.45, 0.9),
	&"freeze": Color(0.55, 0.8, 1.0),
	&"paralysis": Color(1.0, 0.95, 0.4),
	&"burn": Color(1.0, 0.5, 0.35),
}

var battle: WgBattle
var texts: _Texts
var dialogue: _Dialogue
## The audio service (`Wildgrass.audio`): any object answering it.
var audio: WgAudioService
## The screens (`Wildgrass.screens`): the party screen opens over it.
var screens: WgScreensService
## The party (`Wildgrass.party`): it teaches a move learnt by a level.
var party: WgPartyService
## The abilities (`Wildgrass.abilities`): their names on the banners.
var abilities: WgAbilitiesService
## The moves and types (`Wildgrass.moves`, `Wildgrass.types`): their names.
var moves: WgMovesService
var types: WgTypesService
var player := ""
## Takes the money lost on a defeat and gives it (`Wildgrass.battles.lose_money`).
var lose_money := Callable()
## A defeat sends the player away: the screen stays black for it.
var sent_away := false
## What it waits for: `playing` (nothing), `message` (Confirm, or time),
## `menu` or `moves` (the player's choice).
var phase: StringName = &"playing"
## True: plays `fast_factor` times faster, as the fast key held.
var fast := false
## Seconds since it opened, sped up: the tints' clock.
var clock := 0.0

## Each battler's picture, read as it opened.
var _textures: Dictionary[WgBattler, Texture2D] = {}
## The battler each side's picture shows.
var _shown: Array[WgBattler] = [null, null]
## The menu's cursor and the moves'.
var _menu_at := 0
var _move_at := 0
var _confirmed := false
## The pauses of the message written, `[letter, seconds]`, the next first.
var _stops: Array[Array] = []
## What is left of the pause holding the message.
var _held := 0.0
var _ran := false
## The sparkle of a ball that caught, 0 to 1; 0: none.
var _sparkle := 0.0
## Stands for a node the scene does not have.
var _spare: Control


func _on_open(args: Dictionary) -> void:
	texts = services.texts
	dialogue = services.dialogue
	audio = services.audio
	screens = services.screens
	party = services.party
	moves = services.moves
	types = services.types
	abilities = services.abilities
	battle = args.get("battle")
	player = str(args.get("player", ""))
	lose_money = args.get("lose_money", Callable())
	sent_away = bool(args.get("sent_away", false))
	if battle == null:
		close()
		return
	var shown := get_node_or_null(background) as TextureRect
	if shown != null:
		shown.texture = args.get("background") as Texture2D
		shown.visible = shown.texture != null
	for side in 2:
		for battler: WgBattler in battle.sides[side]:
			_textures[battler] = battler.picture(&"back" if side == 0 else &"front")
		_picture(side).visible = false
		_bar(side).visible = false
		_bar(side).texts = texts
	for path: NodePath in [_bar(1).hp_label, _bar(1).experience_gauge]:
		var hidden := _bar(1).get_node_or_null(path) as CanvasItem
		if hidden != null:
			hidden.visible = false
	_node(ball).visible = false
	_ScreenTrainer.setup(self)
	for path in banners:
		_node(path).visible = false
	_node(menu).visible = false
	_node(moves_panel).visible = false
	_node(prompt).visible = false
	_set_text(message, "")
	for at in 4:
		_set_text(menu_labels[at], _label(menu_texts[at]) if at < menu_texts.size() else "")
	queue_redraw()


## Plays the battle to its end; its result (`won`, `lost`, `fled`,
## `caught`, `blown_away`). Once.
func run() -> StringName:
	if _ran or is_closed() or battle == null:
		return &""
	_ran = true
	await _play(battle.start())
	while not battle.is_over():
		var kind: StringName = battle.needs()["kind"]
		if kind == &"replace":
			await _ScreenParty.replace(self)
		elif kind == &"offer":
			await _ScreenTrainer.offer(self)
		else:
			await _choose()
			if not battle.is_over() and battle.has_chosen():
				await _play(battle.play_turn())
	await _end()
	return battle.result


# --- The clock -------------------------------------------------------------


func _process(delta: float) -> void:
	advance(delta)


## Moves the screen `delta` seconds on, sped up while the fast key is held.
func advance(delta: float) -> void:
	var seconds := delta * speed()
	clock += seconds
	_tint()
	_ScreenBanner.update(self)
	ticked.emit(seconds)


## How fast it plays: the `battle` config's `fast_factor` while its
## `fast_action` is held (or `fast`), else 1.
func speed() -> float:
	if battle == null:
		return 1.0
	var action := battle.config.fast_action
	if (
		fast
		or not action.is_empty() and InputMap.has_action(action) and Input.is_action_pressed(action)
	):
		return battle.config.fast_factor
	return 1.0


func _wait(seconds: float) -> void:
	var left := seconds
	while left > EPSILON:
		left -= await ticked


## Calls `step` with 0 to 1 over `seconds`.
func _animate(seconds: float, step: Callable) -> void:
	var passed := 0.0
	step.call(0.0)
	while passed < seconds - EPSILON:
		passed += await ticked
		step.call(minf(passed / seconds, 1.0))


# --- The events --------------------------------------------------------------


func _play(events: Array[WgBattleEvent]) -> void:
	for event in events:
		match event.kind:
			&"message":
				if event.key == "wg.battle.got_away":
					_sound(&"escape")
				await say(_label(event.key, _labels(event.values)))
			&"send_out":
				await _send_out(event.battler)
			&"hp":
				await _hp(event)
			&"faint":
				await _faint(event.battler)
			&"stat":
				_sound(&"stat_rise" if event.to > event.from else &"stat_fall")
			&"status":
				_refresh_bar(event.battler)
			&"recall":
				await _recall(event.battler)
			&"experience":
				await _experience(event)
			&"level":
				await _level(event)
			&"learn":
				await _learn(event)
			&"throw":
				await _ScreenBall.throw(self, event)
			&"caught":
				_sound(&"caught")
				_ScreenTrainer.victory_music(self)
			&"ability", &"item":
				_ScreenBanner.show(self, event)
			&"form":
				_change_form(event.battler)
			&"trainer":
				await _ScreenTrainer.move(self, event.what)


## Writes `text` in the box at the player's message speed, holding at its
## `[pause=seconds]`, as a message box does (the engine's and the game's
## other tags are taken out); it goes on at Confirm, or by itself after the
## `battle` config's `message_seconds`. Confirm while it is written writes
## it all.
func say(text: String) -> void:
	var split := _MessageTags.split(text, dialogue.tag_names() if dialogue != null else [], [])
	text = split["text"]
	said.emit(text)
	_set_text(message, text)
	var shown := get_node_or_null(message) as Label
	_stops = _pauses(split["tags"])
	_held = 0.0
	_node(prompt).visible = false
	_node(menu).visible = false
	_node(moves_panel).visible = false
	if shown != null:
		shown.visible = true
	var total := shown.get_total_character_count() if shown != null else 0
	var rate: float = dialogue.letters_per_second if dialogue != null else 0.0
	var written := 0.0 if rate > 0.0 else float(total)
	var waited := 0.0
	var lasts := battle.config.message_seconds if battle != null else 2.0
	phase = &"message"
	_confirmed = false
	while true:
		if shown != null:
			shown.visible_characters = -1 if written >= total else int(written)
		if written >= total and (_confirmed or waited >= lasts):
			break
		var seconds: float = await ticked
		if written < total:
			written = float(total) if _confirmed else _write(written, seconds, rate, total)
			_confirmed = false
		else:
			waited += seconds
	phase = &"playing"


## The pauses of `tags`, each `[letter, seconds]` (a label counts every
## character of its text).
static func _pauses(tags: Array) -> Array[Array]:
	var found: Array[Array] = []
	for tag: Dictionary in tags:
		if tag["name"] == "pause":
			found.append([tag["index"], maxf(str(tag["value"]).to_float(), 0.0)])
	return found


## `written` letters, `seconds` later at `rate` a second: the writing holds
## at each pause it reaches, for its time.
func _write(written: float, seconds: float, rate: float, total: int) -> float:
	var left := seconds
	while left > 0.0 and written < total:
		if _held > 0.0:
			var used := minf(left, _held)
			_held -= used
			left -= used
		elif not _stops.is_empty() and written >= _stops[0][0]:
			_held = _stops.pop_front()[1]
		else:
			var stop := minf(float(_stops[0][0]) if not _stops.is_empty() else float(total), total)
			if stop - written > left * rate:
				written += left * rate
				left = 0.0
			else:
				left -= (stop - written) / rate
				written = stop
	return written


## `battler` changed its form (Schooling): its picture, shown at once if
## it is on the field.
func _change_form(battler: WgBattler) -> void:
	var side := battler.side
	_textures[battler] = battler.picture(&"back" if side == 0 else &"front")
	if _shown[side] == battler:
		_set_picture(side, _textures[battler])


func _send_out(battler: WgBattler) -> void:
	var side := battler.side
	var sprite := _picture(side)
	_shown[side] = battler
	_set_picture(side, _textures.get(battler))
	var anchor := ANCHORS[side]
	sprite.position = anchor
	sprite.modulate = Color.WHITE
	sprite.scale = Vector2.ONE
	if side == 1 and not _bar(1).visible and battle.turn == 0 and battle.setup.trainers.is_empty():
		# The intro: the wild foe slides in, black, then shows; a
		# trainer's comes out of its ball.
		sprite.visible = true
		sprite.modulate = Color.BLACK
		await _animate(
			INTRO_SLIDE,
			func(t: float) -> void: sprite.position = anchor + Vector2(-320.0 * (1.0 - t), 0.0)
		)
		sprite.modulate = Color.WHITE
	else:
		var thrown := _node(ball) as Control
		thrown.visible = true
		if side == 0:
			_sound(&"send_out")
			var start := Vector2(-thrown.size.x, anchor.y - 80.0)
			var end := anchor - Vector2(thrown.size.x / 2.0, thrown.size.y)
			await _animate(
				THROW,
				func(t: float) -> void:
					thrown.position = start.lerp(end, t) + Vector2(0.0, -40.0 * sin(PI * t))
			)
		else:
			thrown.position = anchor - Vector2(thrown.size.x / 2.0, thrown.size.y)
		_sound(&"ball_open")
		thrown.visible = false
		sprite.visible = true
		await _animate(GROW, func(t: float) -> void: sprite.scale = Vector2(t, t))
	_cry(battler)
	_bar(side).show_battler(battler)
	_bar(side).visible = true


## A move's hit sounds by its effectiveness; its target blinks; the gauge
## goes down 1 HP a frame, in 12 to 60 frames.
func _hp(event: WgBattleEvent) -> void:
	var side := event.battler.side
	var sprite := _picture(side)
	if not event.what.is_empty():
		_sound(StringName("move_" + event.what))
		for _blink in BLINKS:
			sprite.visible = false
			await _wait(BLINK / 2.0)
			sprite.visible = true
			await _wait(BLINK / 2.0)
	var bar := _bar(side)
	if _shown[side] != event.battler:
		return
	var frames := clampi(absi(event.from - event.to), HP_FRAMES_MIN, HP_FRAMES_MAX)
	await _animate(
		frames * FRAME, func(t: float) -> void: bar.show_hp(roundi(lerpf(event.from, event.to, t)))
	)


## It cries, sinks and fades; its bar goes.
func _faint(battler: WgBattler) -> void:
	var side := battler.side
	var sprite := _picture(side)
	_sound(&"faint")
	_cry(battler)
	if side == 1 and battle.result == &"won":
		_ScreenTrainer.victory_music(self)
	elif side == 0 and battle.result == &"lost":
		_ScreenTrainer.lost_music(self)
	var from := sprite.position
	await _animate(
		FAINT,
		func(t: float) -> void:
			sprite.position = from + Vector2(0.0, FAINT_SINK * t)
			sprite.modulate.a = 1.0 - t
	)
	sprite.visible = false
	_bar(side).visible = false


## The player's bar fills from `from` to `to` experience, as the
## reference's: in twice the gauge's share in seconds, 1 point a frame at
## least; with the `experience_gain` sound. A Pokémon not shown: nothing.
func _experience(event: WgBattleEvent) -> void:
	var bar := _bar(0)
	if _shown[0] != event.battler or bar == null:
		return
	var low := bar.experience_share(event.from)
	# Up to the next level's threshold: the gauge goes full.
	var high := (
		1.0
		if event.to >= WgExperience.total(_curve(event.battler), bar.level + 1)
		else bar.experience_share(event.to)
	)
	var seconds := minf(EXPERIENCE_FILL * absf(high - low), absi(event.to - event.from) * FRAME)
	_sound(&"experience_gain")
	await _animate(
		seconds, func(t: float) -> void: bar.show_experience(roundi(lerpf(event.from, event.to, t)))
	)
	bar.show_experience(event.to)


## A level gained: the bar shows it, the `level_up` sound, the words, then
## the `level_up` screen (feature 29) over the battle until confirmed.
func _level(event: WgBattleEvent) -> void:
	var bar := _bar(0)
	if _shown[0] == event.battler and bar != null:
		bar.level = event.to
		bar.hp = event.battler.hp
		bar.refresh()
	_sound(&"level_up")
	await say(_label(grew_text, {"pokemon": _label(event.battler.name()), "level": str(event.to)}))
	if screens == null or str(screens.scene_path(&"level_up")).is_empty():
		return
	var opened: WgScreen = screens.open(
		&"level_up",
		{
			"pokemon": event.battler.pokemon,
			"before": event.values.get("before", []),
			"after": event.values.get("after", [])
		}
	)
	if opened != null and not opened.is_closed():
		await opened.closed


## A move of the level gained: the party teaches it (feature 29: learnt in
## a free place, else the player chooses one to forget); the battler takes
## its moves after.
func _learn(event: WgBattleEvent) -> void:
	if party == null:
		return
	await party.teach(event.battler.pokemon, event.what)
	event.battler.refresh_moves()


func _curve(battler: WgBattler) -> int:
	var form := battler.pokemon.form_data()
	return form.growth_rate if form != null else WgExperience.Growth.NORMAL


func _recall(battler: WgBattler) -> void:
	var sprite := _picture(battler.side)
	_sound(&"recall")
	await _animate(SHRINK, func(t: float) -> void: sprite.scale = Vector2(1.0 - t, 1.0 - t))
	sprite.visible = false
	_bar(battler.side).visible = false


func _refresh_bar(battler: WgBattler) -> void:
	if _shown[battler.side] == battler:
		_bar(battler.side).refresh()


## The status tint of each Pokémon shown, going and coming back.
func _tint() -> void:
	for side in 2:
		var battler := _shown[side]
		var sprite := _picture(side)
		if (
			battler == null
			or sprite == null
			or not sprite.visible
			or sprite.modulate == Color.BLACK
		):
			continue
		var tint: Color = tints.get(battler.status, Color.WHITE)
		var strength := (
			(1.0 - cos(TAU * clock / TINT_LOOP)) / 2.0 if tints.has(battler.status) else 0.0
		)
		var alpha := sprite.modulate.a
		sprite.modulate = Color.WHITE.lerp(tint, strength)
		sprite.modulate.a = alpha


# --- The player's choice -----------------------------------------------------


## The player chooses until the logic has their action (or the battle ends);
## in a trainer's battle, the party balls show meanwhile.
func _choose() -> void:
	_ScreenTrainer.balls(self, true)
	while not battle.is_over() and not battle.has_chosen():
		var own := battle.active(0)
		match await _menu(own):
			0:
				# A move refused (no PP left) leaves the moves shown.
				while not battle.has_chosen():
					var move := await _move(own)
					if move < 0:
						break
					await _play(battle.choose(WgBattleChoice.use(move)))
			1:
				await _ScreenParty.bag(self)
			2:
				var index := await _ScreenParty.party(self, false)
				if index >= 0:
					await _play(battle.choose(WgBattleChoice.switch_to(index)))
			3:
				await _play(battle.choose(WgBattleChoice.run()))
	_ScreenTrainer.balls(self, false)


## The menu beside "What will {pokemon} do?"; the entry chosen.
func _menu(own: WgBattler) -> int:
	_node(moves_panel).visible = false
	_node(message).visible = false
	_set_text(prompt, _label(what_will_text, {"pokemon": own.name()}))
	_node(prompt).visible = true
	_node(menu).visible = true
	_show_cursor(menu_cursor, menu_labels, _menu_at)
	phase = &"menu"
	var chosen: int = await picked
	phase = &"playing"
	return chosen


## The moves; the one chosen, -1 if cancelled. With no PP left at all, the
## logic struggles: none is asked.
func _move(own: WgBattler) -> int:
	if battle.usable_moves(own).is_empty():
		return 0
	_move_at = mini(_move_at, own.moves.size() - 1)
	for at in 4:
		var slot: WgMoveSlot = own.moves[at] if at < own.moves.size() else null
		var move: WgMove = _find_move(slot.move) if slot != null else null
		_set_text(
			move_labels[at],
			_label(move.name) if move != null else ("-" if slot == null else String(slot.move))
		)
	_node(prompt).visible = false
	_node(menu).visible = false
	_node(message).visible = false
	_node(moves_panel).visible = true
	_show_move(own)
	phase = &"moves"
	var chosen: int = await picked
	phase = &"playing"
	_node(moves_panel).visible = false
	return chosen


func _show_move(own: WgBattler) -> void:
	_show_cursor(move_cursor, move_labels, _move_at)
	var slot: WgMoveSlot = own.moves[_move_at] if _move_at < own.moves.size() else null
	var move: WgMove = _find_move(slot.move) if slot != null else null
	var type := ""
	if move != null and not move.type.is_empty():
		var found: Variant = types.find(move.type) if types != null else null
		type = _label(found.name) if found is WgType else String(move.type)
	_set_text(
		move_info,
		(
			"%s\n%s" % [_label(pp_text, {"pp": slot.pp, "max": slot.max_pp}), type]
			if slot != null
			else ""
		)
	)


## The moves of the player's Pokémon at `index` in the battle, for the party
## screen's move list; none past the battlers.
func _battle_moves(index: int) -> Array[WgMoveSlot]:
	if index < battle.sides[0].size():
		return (battle.sides[0][index] as WgBattler).moves
	return [] as Array[WgMoveSlot]


# --- The end ---------------------------------------------------------------


func _end() -> void:
	if battle.result == &"lost" and not battle.setup.can_lose:
		var money: int = int(lose_money.call()) if lose_money.is_valid() else 0
		for text in trainer_lost_texts if not battle.setup.trainers.is_empty() else lost_texts:
			await say(_label(text, {"player": player, "money": money}))
		if sent_away:
			# To black, and it stays so while the player is sent back.
			await _animate(
				END_FADE, func(t: float) -> void: modulate = Color(1.0 - t, 1.0 - t, 1.0 - t)
			)
			return
	if battle.result == &"fled":
		return
	if battle.result == &"caught":
		await _ScreenWelcome.welcome(self)
	await _animate(END_FADE, func(t: float) -> void: modulate.a = 1.0 - t)


# --- Input -----------------------------------------------------------------


func _on_input(event: InputEvent) -> bool:
	if dialogue == null:
		return true
	match phase:
		&"message":
			if dialogue.is_action(event, "confirm"):
				_confirmed = true
		&"menu":
			if dialogue.is_action(event, "confirm"):
				_sound(&"confirm")
				picked.emit(_menu_at)
			elif _moved(event, 4, true):
				_show_cursor(menu_cursor, menu_labels, _menu_at)
		&"moves":
			var own := battle.active(0)
			if dialogue.is_action(event, "confirm"):
				_sound(&"confirm")
				picked.emit(_move_at)
			elif dialogue.is_action(event, "cancel"):
				_sound(&"cancel")
				picked.emit(-1)
			elif _moved(event, own.moves.size(), false):
				_show_move(own)
	return true


## Moves the menu's cursor (`in_menu`) or the moves' in their 2×2 grid,
## among `count` places; true if it moved.
func _moved(event: InputEvent, count: int, in_menu: bool) -> bool:
	var at := _menu_at if in_menu else _move_at
	var to := at
	if dialogue.is_action(event, "left") or dialogue.is_action(event, "right"):
		to = at ^ 1
	elif dialogue.is_action(event, "up") or dialogue.is_action(event, "down"):
		to = at ^ 2
	else:
		return false
	if to == at or to >= count:
		return false
	if in_menu:
		_menu_at = to
	else:
		_move_at = to
	_sound(&"cursor")
	return true


# --- Helpers ---------------------------------------------------------------


## The engine draws a sky, the ground and two platforms when no background
## is given.
func _draw() -> void:
	var shown := get_node_or_null(background) as TextureRect
	if shown == null or not shown.visible:
		draw_rect(Rect2(0, 0, 320, 120), sky)
		draw_rect(Rect2(0, 120, 320, 120), ground)
		for side in 2:
			var anchor := ANCHORS[side]
			_draw_ellipse(anchor + Vector2(0, -6), Vector2(64, 14))
	if _sparkle > 0.0:
		# A ball that caught: a few dots going out from it.
		var thrown := _node(ball) as Control
		var centre := thrown.position + thrown.size / 2.0
		for dot in SPARKLE_DOTS:
			var direction := Vector2.UP.rotated(TAU * dot / SPARKLE_DOTS)
			draw_circle(
				centre + direction * (8.0 + 16.0 * _sparkle),
				1.5,
				Color(1.0, 1.0, 0.8, 1.0 - _sparkle)
			)


func _draw_ellipse(centre: Vector2, radius: Vector2) -> void:
	var points := PackedVector2Array()
	for at in 32:
		var angle := TAU * at / 32.0
		points.append(centre + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, platform)


func _picture(side: int) -> Sprite2D:
	return get_node_or_null(pictures[side]) as Sprite2D


func _bar(side: int) -> WgBattleBar:
	return get_node_or_null(bars[side]) as WgBattleBar


## Shows `texture` on a side, its bottom's middle on the side's anchor.
func _set_picture(side: int, texture: Texture2D) -> void:
	var sprite := _picture(side)
	if sprite == null:
		return
	sprite.texture = texture
	sprite.centered = false
	var size := texture.get_size() if texture != null else Vector2.ZERO
	var lift := 0
	if side == 1 and _shown[1] != null:
		var form := _shown[1].form_data()
		lift = form.front_offset_y if form != null else 0
	sprite.offset = Vector2(-size.x / 2.0, -size.y - lift)


func _show_cursor(cursor: NodePath, labels: Array[NodePath], at: int) -> void:
	var shown := get_node_or_null(cursor) as Control
	var label := get_node_or_null(labels[at]) as Control
	if shown != null and label != null:
		shown.position = label.position - Vector2(shown.size.x, 0.0)


func _cry(battler: WgBattler) -> void:
	if audio != null:
		audio.cry(battler.pokemon.species, battler.pokemon.form, 1.0, true)


func _sound(role: StringName) -> void:
	if audio != null:
		audio.play(role)


func _find_move(id: StringName) -> WgMove:
	return moves.find(id) if moves != null and moves.has(id) else null


## Each value a label: a name may be a key of the engine's words.
func _labels(values: Dictionary) -> Dictionary:
	var labelled := {}
	for key: Variant in values:
		labelled[key] = _label(values[key]) if values[key] is String else values[key]
	return labelled


func _label(text: String, values := {}) -> String:
	return texts.label(text, values) if texts != null else text


## The node at `path`; a spare one if the scene has none.
func _node(path: NodePath) -> CanvasItem:
	var found := get_node_or_null(path) as CanvasItem
	return found if found != null else _dummy()


func _dummy() -> CanvasItem:
	if _spare == null:
		_spare = Control.new()
	return _spare


func _set_text(path: NodePath, text: String) -> void:
	var node := get_node_or_null(path) as Label
	if node != null:
		node.text = text


func _on_close() -> void:
	if _spare != null:
		_spare.free()
		_spare = null
