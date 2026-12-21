## The battle screen (feature 33), the engine's look: the Pokémon where the
## reference puts them, their bars and the box as the main games' single
## screen. It plays the logic's events one after the other with the
## reference's timings, and asks the player: FIGHT, BAG, POKÉMON, RUN, the
## pointer choosing and clicking too (`battle_screen_pointer.gd`). The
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
## Emitted as the screen is freed (the game quitting mid-battle): every
## wait of its helpers ends, so that none keeps the battle.
signal _freeing

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _ScreenBall := preload("res://addons/wildgrass/battle/battle_screen_ball.gd")
const _ScreenParty := preload("res://addons/wildgrass/battle/battle_screen_party.gd")
const _ScreenWelcome := preload("res://addons/wildgrass/battle/battle_screen_welcome.gd")
const _ScreenBanner := preload("res://addons/wildgrass/battle/battle_screen_banner.gd")
const _ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")
const _ScreenChoice := preload("res://addons/wildgrass/battle/battle_screen_choice.gd")
const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _ScreenDescription := preload("res://addons/wildgrass/battle/battle_screen_description.gd")
const _ScreenLastItem := preload("res://addons/wildgrass/battle/battle_screen_last_item.gd")
const _ScreenIntro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")
const _ScreenPictures := preload("res://addons/wildgrass/battle/battle_screen_pictures.gd")
const _ScreenMega := preload("res://addons/wildgrass/battle/battle_screen_mega.gd")
const _ScreenScript := preload("res://addons/wildgrass/battle/battle_screen_script.gd")
const _ScreenGrowth := preload("res://addons/wildgrass/battle/battle_screen_growth.gd")
const _ScreenMessage := preload("res://addons/wildgrass/battle/battle_screen_message.gd")
const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")
const _ScreenPointer := preload("res://addons/wildgrass/battle/battle_screen_pointer.gd")
const _ScreenSwap := preload("res://addons/wildgrass/battle/battle_screen_swap.gd")
const _ScreenAnimation := preload("res://addons/wildgrass/battle/battle_screen_animation.gd")
const _ScreenHits := preload("res://addons/wildgrass/battle/battle_screen_hits.gd")
const _ScreenRotationChoice := preload(
	"res://addons/wildgrass/battle/battle_screen_rotation_choice.gd"
)
const _ScreenRotation := preload("res://addons/wildgrass/battle/battle_screen_rotation.gd")

## The reference's timings, in seconds (60 frames a second).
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
const TINT_SHADER := preload("res://addons/wildgrass/battle/tint_blend.gdshader")
## Time sums drift: a wait ends this close to its end.
const EPSILON := 0.0001
## The experience gauge fills its whole width in this many seconds at most,
## 1 point a frame at least (the reference's).
const EXPERIENCE_FILL := 2.0
## A gain said starts a run of experience: its key starts so.
const GAINED_KEY := "wg.battle.gained"
## Where each side's Pokémon stands: the middle of its picture's bottom
## (a double's: `double_anchors`; a triple's: `triple_anchors`).
const ANCHORS: Array[Vector2] = [Vector2(78, 184), Vector2(242, 138)]

@export_group("Nodes")
## A `TextureRect` showing the background given; hidden when none.
@export var background: NodePath = ^"Background"
## Each place's `Sprite2D`, by slot (the side, and 2 more for each place
## after the first, step 8): the player's, the foe's, the player's second,
## the foe's second, the player's third, the foe's third (a triple's).
@export var pictures: Array[NodePath] = [^"Own", ^"Foe", ^"Own2", ^"Foe2", ^"Own3", ^"Foe3"]
## Each place's `WgBattleBar`, by slot.
@export
var bars: Array[NodePath] = [^"OwnBar", ^"FoeBar", ^"OwnBar2", ^"FoeBar2", ^"OwnBar3", ^"FoeBar3"]
## Each place's `WgBattleBanner` of an ability (step 6), by slot, hidden
## until shown; and of a held item, at the same place, the one shown last
## over the other.
@export var banners: Array[NodePath] = [
	^"OwnBanner", ^"FoeBanner", ^"OwnBanner2", ^"FoeBanner2", ^"OwnBanner3", ^"FoeBanner3"
]
@export var item_banners: Array[NodePath] = [
	^"OwnItemBanner",
	^"FoeItemBanner",
	^"OwnItemBanner2",
	^"FoeItemBanner2",
	^"OwnItemBanner3",
	^"FoeItemBanner3",
]
## The ball thrown and opened: a `WgBattleBall`.
@export var ball: NodePath = ^"Ball"
## The player's picture from behind (step 9), a `Sprite2D`.
@export var player_sprite: NodePath = ^"Player"
## The ally's picture beside it (step 9), a `Sprite2D`; a second ally's
## beside that one (a triple's).
@export var ally_sprite: NodePath = ^"Ally"
@export var second_ally_sprite: NodePath = ^"Ally2"
## A `ColorRect` over all: the screen comes from black (step 9).
@export var fade: NodePath = ^"Fade"
## Each trainer's big artwork (steps 7c and 9): the first's, the second's
## (two trainers, step 8), the third's (three, a triple's).
@export var trainer_pictures: Array[NodePath] = [^"Trainer", ^"Trainer2", ^"Trainer3"]
## The VS of a trainer's battle (step 9), a `WgBattleVs` under the trainers'
## artworks.
@export var vs: NodePath = ^"Vs"
## The box of the messages and the choices; a double hides it between
## messages (step 8).
@export var box: NodePath = ^"Box"
## The `Label` of the box's messages.
@export var message: NodePath = ^"Box/Message"
## The window of a message's speaker (`[speaker=Name]`), over the box, and
## its `Label`; optional.
@export var speaker: NodePath = ^"Speaker"
@export var speaker_name: NodePath = ^"Speaker/Name"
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
## The `Label` asking the chosen Pokémon to Mega Evolve (step 11): shown
## when it may, lit once asked (the `battle` config's `mega_action`).
@export var mega_button: NodePath = ^"Box/Moves/Mega"
## A rotation battle's names above the moves (feature 46): its row, then
## the left one's, the front's and the right one's labels.
@export var rotation_row: NodePath = ^"Box/Moves/Ring"
@export var rotation_labels: Array[NodePath] = [
	^"Box/Moves/Ring/Left", ^"Box/Moves/Ring/Front", ^"Box/Moves/Ring/Right"
]
## A double's targets (step 8), their four `Label`s (the foes on top, the
## player's side below), then a triple's third places' two; their cursor.
@export var targets_panel: NodePath = ^"Box/Targets"
@export var target_labels: Array[NodePath] = [
	^"Box/Targets/Foe1",
	^"Box/Targets/Foe2",
	^"Box/Targets/Own1",
	^"Box/Targets/Own2",
	^"Box/Targets/Foe3",
	^"Box/Targets/Own3",
]
@export var target_cursor: NodePath = ^"Box/Targets/Cursor"
## The chosen move's description (step 9), over the screen: its `Name`,
## `Type`, `Category`, `Power`, `Accuracy`, `Pp` and `Text` labels. None:
## the buzzer.
@export var description: NodePath = ^"Description"
## The last item the player used (step 9), over the screen, written by
## `_show_last_item()`. None: the buzzer.
@export var last_item: NodePath = ^"LastItem"

@export_group("Texts")
@export var menu_texts: Array[String] = [
	"wg.battle.menu.fight", "wg.battle.menu.bag", "wg.battle.menu.pokemon", "wg.battle.menu.run"
]
## `{pokemon}`.
@export var what_will_text := "wg.battle.what_will"
## The Mega button's word (step 11).
@export var mega_text := "wg.battle.mega.button"
## `{pp}`, `{max}`: shown over the move's type.
@export var pp_text := "wg.battle.pp"
## The move's description (step 9): its type's, category's, power's and
## accuracy's words, the word for none (its PP: `pp_text`); each
## category's.
@export var description_texts: Array[String] = [
	"wg.summary.type",
	"wg.summary.category",
	"wg.summary.power",
	"wg.summary.accuracy",
	"wg.summary.none",
]
@export var category_texts: Array[String] = [
	"wg.summary.physical", "wg.summary.special", "wg.summary.status"
]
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
## Where each place's Pokémon stands in a double (step 8), by slot, the
## reference's, and where its bar goes, the reference's too: the foes' side
## by side at the top, the player's side by side at the bottom, under the
## box (hidden between messages; the `battle` config's `bars_action` shows
## them while choosing).
@export var double_anchors: Array[Vector2] = [
	Vector2(58, 179), Vector2(202, 133), Vector2(118, 189), Vector2(262, 143)
]
@export var double_bars: Array[Vector2] = [
	Vector2(2, 195), Vector2(48, 9), Vector2(138, 192), Vector2(184, 12)
]
## Where each place's banner goes in a double, by slot, the reference's.
@export var double_banners: Array[Vector2] = [
	Vector2(2, 59), Vector2(177, 115), Vector2(2, 94), Vector2(177, 150)
]
## Where each place's Pokémon stands in a triple, by slot, the
## reference's; where its bar goes, the reference's too, the foes' at the
## top, the player's side's at the bottom, each a step lower than the one
## before; where its banners go, the reference's.
@export var triple_anchors: Array[Vector2] = [
	Vector2(45, 160),
	Vector2(130, 110),
	Vector2(110, 180),
	Vector2(195, 130),
	Vector2(175, 200),
	Vector2(260, 150),
]
@export var triple_bars: Array[Vector2] = [
	Vector2(2, 193),
	Vector2(2, 5),
	Vector2(108, 196),
	Vector2(108, 8),
	Vector2(214, 199),
	Vector2(214, 11),
]
@export var triple_banners: Array[Vector2] = [
	Vector2(2, 59),
	Vector2(177, 80),
	Vector2(2, 94),
	Vector2(177, 115),
	Vector2(2, 129),
	Vector2(177, 150),
]
## A target the move cannot reach, dimmed.
@export var unreachable := Color(1.0, 1.0, 1.0, 0.35)
## A rotation battle's two at the back (feature 46): their pictures and bars.
@export var rotation_back_tint := Color(0.6, 0.6, 0.6)
## The sky and the ground drawn when no background is given, and the
## ground's two platforms.
@export var sky := Color(0.62, 0.82, 0.95)
@export var ground := Color(0.55, 0.78, 0.45)
@export var platform := Color(0.42, 0.65, 0.33)
## True: a tint is blended over the picture, its alpha how far at its
## strongest, as the reference's (Studio's look); false: the picture is
## multiplied by it.
@export var tint_blend := false
## The share of its strength each status's tint goes back to, 0 if not
## named; 1: a steady tint (the reference's freeze).
@export var tint_lows: Dictionary[StringName, float] = {}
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
## `menu`, `moves` or `targets` (the player's choice), `description` (a
## move's, over the moves), `last_item` (over the menu).
var phase: StringName = &"playing"
## True while its message, written, waits for Confirm alone: a line to come,
## or held (step 11).
var waits_confirm := false
## True: plays `fast_factor` times faster, as the fast key held.
var fast := false
## Seconds since it opened, sped up: the tints' clock.
var clock := 0.0
## The player asked the chosen Pokémon to Mega Evolve with its move (step 11).
var mega_asked := false

## Each battler's picture, read as it opened.
var _textures: Dictionary[WgBattler, Texture2D] = {}
## The look a `form` event gave a battler (`look_values()` of `battler.gd`:
## Transform's), its cry's; none: its own.
var _looks: Dictionary[WgBattler, Dictionary] = {}
## The battler each slot's picture shows.
var _shown: Array[WgBattler] = [null, null, null, null, null, null]
## The player's Pokémon choosing, the targets it may choose.
var _choosing: WgBattler
var _targets: Array[WgBattler] = []
## The menu's cursor, the moves', the targets'.
var _menu_at := 0
var _move_at := 0
## The move each of the player's Pokémon chose last, its cursor's place
## when its moves show again, as the reference's.
var _moves_chosen: Dictionary[WgBattler, int] = {}
## In a rotation battle, the ring's place whose moves show: 0 the front.
var _ring_at := 0
var _target_at := 0
var _confirmed := false
## The pauses of the message written, `[letter, seconds]`, the next first.
var _stops: Array[Array] = []
## What is left of the pause holding the message.
var _held := 0.0
var _ran := false
## Whether the player's picture left, its first Pokémon sent (step 9).
var _player_left := false
## Whether the screen is being freed: its helpers stop at once.
var _freed := false
## Stands for a node the scene does not have.
var _spare: Control
## The move animations, the `battle_animations` config's.
var _animations: _ScreenAnimation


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
			_textures[battler] = _ScreenPictures.picture(self, battler)
	_ScreenBars.setup(self)
	_node(ball).visible = false
	_ScreenTrainer.setup(self)
	_ScreenBanner.setup(self)
	_ScreenIntro.setup(self)
	_node(menu).visible = false
	_node(moves_panel).visible = false
	_node(targets_panel).visible = false
	_node(prompt).visible = false
	_set_text(message, "")
	for at in 4:
		_set_text(menu_labels[at], _label(menu_texts[at]) if at < menu_texts.size() else "")
	_ScreenPointer.wire(self)
	var table := services.config.get_config(&"battle_animations") as WgBattleAnimationsConfig
	_animations = _ScreenAnimation.new(self, table, services.paths)
	queue_redraw()


## Plays the battle to its end; its result (`won`, `lost`, `fled`,
## `caught`, `blown_away`, `foe_fled`). Once.
func run() -> StringName:
	if _ran or is_closed() or battle == null:
		return &""
	_ran = true
	# Started as the screen runs, its words played once out of black: what
	# watches the battle finds its Pokémon out from the start.
	var started := battle.start()
	await _ScreenIntro.fade(self)
	await _play(started)
	while not battle.is_over() and not _freed:
		var kind: StringName = battle.needs()["kind"]
		if kind == &"replace":
			await _ScreenParty.replace(self)
		elif kind == &"offer":
			await _ScreenTrainer.offer(self)
		else:
			# Nothing to choose: the ally fights on alone (`ally_can_win`).
			if not battle.has_chosen():
				await _ScreenChoice.choose(self)
			if not battle.is_over() and battle.has_chosen():
				await _play(battle.play_turn())
	if _freed:
		return &""
	await _end()
	return battle.result


# --- The clock -------------------------------------------------------------


func _process(delta: float) -> void:
	advance(delta)


## Moves the screen `delta` seconds on, sped up while the fast key is held.
func advance(delta: float) -> void:
	var seconds := delta * speed()
	clock += seconds
	_ScreenPictures.tint_pictures(self)
	_ScreenBanner.update(self)
	_ScreenDescription.update(self, seconds)
	_ScreenLastItem.update(self, seconds)
	_ScreenTrainer.update(self)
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
	while left > EPSILON and not _freed:
		left -= await _await(ticked, 0.0)


## Calls `step` with 0 to 1 over `seconds`.
func _animate(seconds: float, step: Callable) -> void:
	var passed := 0.0
	step.call(0.0)
	while passed < seconds - EPSILON and not _freed:
		passed += await _await(ticked, 0.0)
		step.call(minf(passed / seconds, 1.0))


# --- The events --------------------------------------------------------------


func _play(events: Array[WgBattleEvent]) -> void:
	_animations.prepare(events)
	var at := 0
	# A faint of a battle won: the victory music once the turn is all played.
	var won := false
	while at < events.size() and not _freed:
		var event := events[at]
		at += 1
		if won and _ScreenTrainer.ends_the_turn(event):
			won = false
			_ScreenTrainer.victory_music(self)
		if event.kind == &"message" and event.key.begins_with(GAINED_KEY):
			var past: int = await _experiences(events, at - 1)
			if past >= at:
				at = past
				continue
		match event.kind:
			&"sound":
				_sound(event.what)
			&"message":
				var words := _words_at(events, at - 1)
				at = int(words[1])
				# Called back as its words are said (step 9).
				if _ScreenIntro.called_back_with_words(event, events, at):
					var jobs: Array[Callable] = [
						say.bind(str(words[0])), _recall.bind(events[at].battler)
					]
					at += 1
					await _ScreenIntro.together(self, jobs)
				else:
					await say(str(words[0]), event.what == &"held")
			&"send_out":
				var next: WgBattleEvent = events[at] if at < events.size() else null
				if _ScreenIntro.sent_with_words(events, at - 1):
					at = await _ScreenIntro.send_with_words(self, events, at - 1)
				elif (
					_ScreenIntro.slides_in(self, event)
					and next != null
					and next.kind == &"send_out"
					and _ScreenIntro.slides_in(self, next)
				):
					# A wild double's two slide in together.
					_send_out(event)
				else:
					await _send_out(event)
			&"hp":
				_ScreenBars.show(self, event.battler)
				await _hp(event)
			&"faint":
				won = won or battle.result == &"won"
				await _faint(event.battler, _ScreenHits.last_faint(events, at, event.battler.side))
			&"stat":
				_sound(&"stat_rise" if event.to > event.from else &"stat_fall")
			&"status":
				_refresh_bar(event.battler)
			&"recall":
				await _recall(event.battler)
			&"experience":
				_ScreenBars.show(self, event.battler)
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
				await _change_form(event)
			&"reach":
				_ScreenPictures.reach(self, event)
			&"swap":
				await _ScreenSwap.play(self, event)
			&"rotate":
				await _ScreenRotation.play(self, event)
			&"trainer":
				# Its first sent as it leaves (step 9).
				if event.what == &"out" and _ScreenIntro.sent_with_words(events, at):
					var leaving := _ScreenTrainer.move.bind(self, event.what)
					at = await _ScreenIntro.send_with_words(self, events, at, leaving)
				else:
					await _ScreenTrainer.move(self, event.what)
			&"moved":
				_ScreenBars.moved(self)
			&"animation":
				await _animations.play(event)
			&"ambience", &"music", &"wait":
				await _ScreenScript.play(self, event)
	if won and not _freed:
		_ScreenTrainer.victory_music(self)


## Places the speaker's `window` over the box, against its left edge.
func _place_speaker(window: Control) -> void:
	var shown_box := _node(box) as Control
	window.reset_size()
	if shown_box != null:
		window.position = shown_box.position - Vector2(0.0, window.size.y)


## A run of experience from `start` (its gains said, its experience, levels
## and moves learnt) played as one: the index after it. The engine's look
## plays each event: `start`. A Variant: a look awaits in it while this one
## does not, and a call typed `int` here would leave the state it returns
## in a slot the play's next `int` reuses.
func _experiences(_events: Array[WgBattleEvent], start: int) -> Variant:
	return start


## The words of the message at `at` and of the lines said with it (step 8),
## one under the other; and the index after them.
func _words_at(events: Array[WgBattleEvent], at: int) -> Array:
	var text := _label(events[at].key, _labels(events[at].values))
	at += 1
	while at < events.size() and events[at].kind == &"message" and events[at].what == &"joined":
		text += "\n" + _label(events[at].key, _labels(events[at].values))
		at += 1
	return [text, at]


## Writes `text` in the box at the player's message speed, holding at its
## `[pause=seconds]`, as a message box does (the engine's and the game's
## other tags are taken out); it goes on at Confirm, or by itself after the
## `battle` config's `message_seconds`; `held` (a battle's script's, step
## 11), only at Confirm, the prompt shown. Confirm while it is written
## writes it all. Its speaker (`[speaker=Name]`) is named over the box
## while it shows.
func say(text: String, held := false) -> void:
	await _ScreenMessage.say(self, text, held)


## True if the box goes between messages, the player's bars under it seen:
## a double's (step 8), a triple's, a rotation battle's.
func _box_goes() -> bool:
	return battle != null and _ScreenPlaces.drawn(self) > 1


## `battler` changed its form (Schooling): its picture, shown at once if
## it is on the field.
func _change_form(event: WgBattleEvent) -> void:
	await _ScreenPictures.change_form(self, event)


## The slot of the place a `send_out` event's battler comes to.
func _slot_out(event: WgBattleEvent) -> int:
	return _ScreenPlaces.slot(self, event.battler.side, int(event.values.get("position", 0)))


## A Pokémon sent out (`_ScreenIntro.send_out()`).
func _send_out(event: WgBattleEvent) -> void:
	await _ScreenIntro.send_out(self, event)


## A move's hit: its sounds, its target blinking, its bar going down
## (`battle_screen_hits.gd`).
func _hp(event: WgBattleEvent) -> void:
	await _ScreenHits.hp(self, event)


## A Pokémon fainting, the `last` of its side this turn
## (`battle_screen_hits.gd`).
func _faint(battler: WgBattler, last := true) -> void:
	await _ScreenHits.faint(self, battler, last)


## The player's bar fills with experience (`battle_screen_growth.gd`).
func _experience(event: WgBattleEvent) -> void:
	await _ScreenGrowth.experience(self, event)


## A level gained (`battle_screen_growth.gd`).
func _level(event: WgBattleEvent) -> void:
	await _ScreenGrowth.level(self, event)


## A move of the level gained (`battle_screen_growth.gd`).
func _learn(event: WgBattleEvent) -> void:
	await _ScreenGrowth.learn(self, event)


func _recall(battler: WgBattler) -> void:
	var slot := _shown.find(battler)
	slot = slot if slot >= 0 else battler.side
	await _ScreenIntro.recall(self, slot, battler)
	if _shown[slot] == battler:
		_shown[slot] = null


func _refresh_bar(battler: WgBattler) -> void:
	var slot := _shown.find(battler)
	if slot >= 0 and _bar(slot) != null:
		_bar(slot).refresh()


# --- The player's choice -----------------------------------------------------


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
	if battle.result in [&"fled", &"foe_fled"]:
		return
	if battle.result == &"caught":
		await _ScreenWelcome.welcome(self)
	await _animate(END_FADE, func(t: float) -> void: modulate.a = 1.0 - t)


# --- Input -----------------------------------------------------------------


## The pointer over place `at` of `what` (`menu`, `moves`, `targets`): the
## cursor there, in the phase that shows it.
func point_at(what: StringName, at: int) -> void:
	_ScreenPointer.point_at(self, what, at)


## A click on place `at` of `what`: confirmed there, as the confirm key.
func click_on(what: StringName, at: int) -> void:
	_ScreenPointer.click_on(self, what, at)


func _takes_pointer_keys() -> bool:
	return true


func _on_input(event: InputEvent) -> bool:
	if dialogue == null:
		return true
	match phase:
		&"message":
			if dialogue.is_action(event, "confirm"):
				_confirmed = true
		&"menu", &"moves", &"targets", &"description", &"last_item":
			_ScreenChoice.input(self, event)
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


func _draw_ellipse(centre: Vector2, radius: Vector2) -> void:
	var points := PackedVector2Array()
	for at in 32:
		var angle := TAU * at / 32.0
		points.append(centre + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, platform)


## The picture of `slot` (a side, 2 more for its second place); null if
## the scene has none.
func _picture(slot: int) -> Sprite2D:
	return get_node_or_null(pictures[slot]) as Sprite2D if slot < pictures.size() else null


func _bar(slot: int) -> WgBattleBar:
	return get_node_or_null(bars[slot]) as WgBattleBar if slot < bars.size() else null


## Where the Pokémon of `slot` stands: its side's place, a double's or a
## triple's own.
func _anchor(slot: int) -> Vector2:
	return _ScreenPlaces.anchor(self, slot)


## The slot `battler` is shown in, else its side's first.
func _slot_of(battler: WgBattler) -> int:
	var slot := _shown.find(battler)
	return slot if slot >= 0 else battler.side


## Shows `texture` in a slot, its bottom's middle on the slot's anchor.
func _set_picture(slot: int, texture: Texture2D) -> void:
	var sprite := _picture(slot)
	if sprite == null:
		return
	sprite.texture = texture
	sprite.centered = false
	var size := texture.get_size() if texture != null else Vector2.ZERO
	var lift := 0
	if slot % 2 == 1 and _shown[slot] != null:
		var form := _shown[slot].form_data()
		lift = form.front_offset_y if form != null else 0
	sprite.offset = Vector2(-size.x / 2.0, -size.y - lift)


## The chosen move's cursor, PP and type.
func _show_move(own: WgBattler) -> void:
	_ScreenChoice.show_move(self, own)


## A rotation battle's three above the moves (feature 46), the one whose
## moves show lit; a look draws them its own way.
func _show_ring(own: WgBattler) -> void:
	_ScreenRotationChoice.show_names(self, own)


## The Mega button for `own` (step 11): shown if it may Mega Evolve, lit
## once asked.
func _show_mega(own: WgBattler) -> void:
	_ScreenMega.show(self, own)


## `move`'s name, type, category, power, accuracy, PP and description on
## the `description` panel.
func _show_description(move: WgMove) -> void:
	_ScreenDescription.write(self, move)


## `item`'s icon, name, count in the bag and description on the
## `last_item` panel's `Icon`, `Name`, `Count` and `Text`.
func _show_last_item(item: WgItem) -> void:
	var at := String(last_item) + "/"
	var icon := get_node_or_null(at + "Icon") as TextureRect
	if icon != null:
		icon.texture = item.icon
	_set_text(at + "Name", _label(item.name))
	_set_text(at + "Count", str(battle.procedures.bag.count(item.id)))
	_set_text(at + "Text", _label(item.description))


## The menu shows for the Pokémon choosing.
func _show_menu() -> void:
	pass


## The menu or the moves (`panel`) leave as the choice made on them is
## done, before what it does; the engine's look at once, the panel staying
## until the screen hides it.
func _way_out(_panel: NodePath) -> void:
	pass


## The targets of `move` the player may choose (`_targets`), on the box's
## labels.
func _show_targets(_move: WgMove) -> void:
	_ScreenChoice.show_targets(self)


## True if `way` (`left`, `right`) from the move at `at` leaves the moves,
## to the next one of a rotation battle's row: past the 2×2 grid's left
## column, past its right column or its last move. A look whose moves go
## otherwise says when.
func _leaves_the_moves(way: StringName, at: int) -> bool:
	if way == &"left":
		return at % 2 == 0
	return at % 2 == 1 or at + 1 >= _choosing.moves.size()


## The place the cursor of `what` (`menu`, `moves`, `targets`) goes to
## from `at` on `event`, in the box's 2×2 grid (a triple's targets: 3×2);
## -1: none.
func _next_place(what: StringName, at: int, event: InputEvent) -> int:
	if what == &"targets":
		return _ScreenPlaces.grid_step(self, at, event)
	return _ScreenChoice.grid_step(self, at, event)


func _show_cursor(cursor: NodePath, labels: Array[NodePath], at: int) -> void:
	var shown := get_node_or_null(cursor) as Control
	var label := get_node_or_null(labels[at]) as Control
	if shown != null and label != null:
		shown.position = label.position - Vector2(shown.size.x, 0.0)


## `battler`'s cry: its own, or the look its last `form` event gave it (a
## copy's, Transform), as its picture shows.
func _cry(battler: WgBattler) -> void:
	if audio != null:
		var look: Dictionary = _looks.get(battler, {})
		var shown := look.get("look", battler.pokemon) as WgPokemon
		audio.cry(shown.species, int(look.get("form", battler.form)), 1.0, true)


func _sound(role: StringName) -> void:
	if audio != null and not _freed:
		audio.play(role)


func _find_move(id: StringName) -> WgMove:
	return moves.find(id) if moves != null and moves.has(id) else null


## Each value a label: a name may be a key of the engine's words; a name's
## gender beside it (TXT-021).
func _labels(values: Dictionary) -> Dictionary:
	return texts.named(values) if texts != null else values


func _label(text: String, values := {}) -> String:
	return texts.label(text, values) if texts != null else text


## The node at `path`; a spare one if the scene has none.
## Shows or hides the box.
func _show_box(shown: bool) -> void:
	_node(box).visible = shown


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


## What `what` sends (null if nothing), waited for by the static helpers;
## `gone` if the screen is freed first, or already: the player's pick
## cancelled. A wait left as the screen goes would keep its battle until
## the game ends.
func _await(what: Signal, gone: Variant = -1) -> Variant:
	if _freed:
		return gone
	var wait := _Wait.new(what, _freeing, gone)
	return await wait.done


## Whether the screen is being freed (the game quitting mid-battle): its
## battle plays no further.
func is_freed() -> bool:
	return _freed


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_freed = true
		_freeing.emit()


func _on_close() -> void:
	if _animations != null:
		_animations.close()
	if _spare != null:
		_spare.free()
		_spare = null


## A wait for a signal that also ends, with `gone`, as the screen is freed;
## freed once it ends, its connections with it.
class _Wait:
	extends RefCounted
	signal done(value: Variant)
	var _gone: Variant

	func _init(what: Signal, freeing: Signal, gone: Variant) -> void:
		_gone = gone
		what.connect(_end)
		freeing.connect(_end_freed)

	func _end(value: Variant = null) -> void:
		done.emit(value)

	func _end_freed() -> void:
		done.emit(_gone)
