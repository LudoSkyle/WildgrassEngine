## The battle screen's opening and its Pokémon sent out (feature 33, steps 4
## and 9), as the reference's: the screen from black; a wild battle's foes
## and the player's picture sliding in from either side; the player's
## picture leaving as its first Pokémon is thrown, its words said
## meanwhile; each Pokémon out of its ball. Each takes the screen; it holds
## nothing.
extends RefCounted

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _ScreenBall := preload("res://addons/wildgrass/battle/battle_screen_ball.gd")

## The screen from black: a wild battle's in 15 frames, a trainer's in 8.
const FADE_WILD := 15.0 / 60.0
const FADE_TRAINER := 8.0 / 60.0
## A wild battle's foes from the left and the player's picture from the
## right, both this far.
const SLIDE := 0.8
const SLIDE_X := 360.0
## The player's picture leaving to the left, a frame of its throw each
## `FRAME` after the first; its Pokémon thrown `THROWN_AFTER` in; still
## `AFTER` once all is done.
const LEAVE := 1.0
const FRAME := 0.1
const THROWN_AFTER := 0.3
const AFTER := 0.2
## A Pokémon out of its ball: the player's thrown from the hand, a foe's
## ball waiting at its place; the ball opening, the Pokémon growing out of
## it, then still.
const THROW := 0.5
const FOE_WAIT := 0.2
const OPEN := 0.1
const GROW := 0.1
const STILL := 0.3
## Where the player's picture's feet stand: alone, beside another Pokémon
## (a double).
const PLAYER_AT := Vector2(78, 188)
const PLAYER_AT_DOUBLE := Vector2(58, 188)
## Time sums drift: a frame counted this close to its time.
const EPSILON := 0.0001


## The screen as it opens: black over all; the player's picture
## (`WgBattleSetup.player_picture`) at its place, its first frame, a wild
## battle's to the right, off the screen.
static func setup(screen: WgBattleScreen) -> void:
	var black := screen.get_node_or_null(screen.fade) as ColorRect
	if black != null:
		screen.move_child(black, -1)
	var sprite := screen.get_node_or_null(screen.player_sprite) as Sprite2D
	if sprite == null:
		return
	var picture := screen.battle.setup.player_picture
	sprite.texture = picture
	sprite.visible = picture != null
	sprite.vframes = frames(picture)
	var size := (
		Vector2(picture.get_width(), picture.get_height() / float(sprite.vframes))
		if picture != null
		else Vector2.ZERO
	)
	sprite.offset = Vector2(-size.x / 2.0, -size.y)
	sprite.position = (
		(PLAYER_AT_DOUBLE if screen.battle.setup.double else PLAYER_AT)
		+ Vector2(SLIDE_X if screen.battle.setup.trainers.is_empty() else 0.0, 0.0)
	)


## How many frames `picture` holds, one under the other, each as wide as
## high; 1 at least.
static func frames(picture: Texture2D) -> int:
	if picture == null or picture.get_width() <= 0:
		return 1
	return maxi(picture.get_height() / picture.get_width(), 1)


## The frame of the player's picture `seconds` into its leaving: the first,
## then the next each `FRAME`, from `2 × FRAME`; its last kept.
static func frame_at(seconds: float, count: int) -> int:
	return clampi(int((seconds - FRAME) / FRAME + EPSILON), 0, count - 1)


## The screen from black.
static func fade(screen: WgBattleScreen) -> void:
	var black := screen.get_node_or_null(screen.fade) as ColorRect
	var seconds := FADE_WILD if screen.battle.setup.trainers.is_empty() else FADE_TRAINER
	if black == null:
		await screen._wait(seconds)
		return
	await screen._animate(seconds, func(t: float) -> void: black.color.a = 1.0 - t)
	black.visible = false


## True if the `send_out` event is a wild foe's coming as the battle
## starts: it slides in.
static func slides_in(screen: WgBattleScreen, event: WgBattleEvent) -> bool:
	var bar := screen._bar(screen._slot_out(event))
	return (
		event.battler.side == 1
		and (bar == null or not bar.visible)
		and screen.battle.turn == 0
		and screen.battle.setup.trainers.is_empty()
	)


## True if the `send_out` event at `at` comes as the battle starts, with
## its words after it: the player's own, before its picture left, or a
## trainer's first, not sliding in. They play together.
static func sent_with_words(screen: WgBattleScreen, events: Array[WgBattleEvent], at: int) -> bool:
	var event := events[at]
	if event.kind != &"send_out" or screen._player_left or slides_in(screen, event):
		return false
	var next := at + 1
	while next < events.size() and events[next].kind == &"send_out":
		next += 1
	return next < events.size() and events[next].kind == &"message"


## The `send_out` events from `at` on, and the words after them, played
## together: the player's picture leaving with its own; each Pokémon out
## of its ball, the player's `THROWN_AFTER` in, a trainer's once `before`
## is done (its artworks leaving); still `AFTER` once all of the player's
## is done. The index after the words.
static func send_with_words(
	screen: WgBattleScreen, events: Array[WgBattleEvent], at: int, before := Callable()
) -> int:
	var sent: Array[WgBattleEvent] = []
	while at < events.size() and events[at].kind == &"send_out":
		sent.append(events[at])
		at += 1
	var words: Array = screen._words_at(events, at)
	var own := sent[0].battler.side == 0
	var jobs: Array[Callable] = [screen.say.bind(str(words[0]))]
	if own:
		screen._player_left = true
		jobs.append(_leave.bind(screen))
	var balls: Array[Callable] = []
	for event in sent:
		balls.append(_sent_after.bind(screen, event, THROWN_AFTER if own else 0.0))
	if before.is_valid():
		jobs.append(_after.bind(screen, before, balls))
	else:
		jobs.append_array(balls)
	await together(screen, jobs)
	if own:
		await screen._wait(AFTER)
	return int(words[1])


## Runs each of `jobs` at once; returns once all are done, or the screen
## freed.
static func together(screen: WgBattleScreen, jobs: Array[Callable]) -> void:
	var left := [jobs.size()]
	for job in jobs:
		_count_down(job, left)
	while left[0] > 0 and not screen._freed:
		await screen._await(screen.ticked, 0.0)


static func _count_down(job: Callable, left: Array) -> void:
	await job.call()
	left[0] -= 1


static func _after(screen: WgBattleScreen, before: Callable, jobs: Array[Callable]) -> void:
	await before.call()
	await together(screen, jobs)


static func _sent_after(screen: WgBattleScreen, event: WgBattleEvent, seconds: float) -> void:
	await screen._wait(seconds)
	await send_out(screen, event)


## The player's picture leaving to the left in `LEAVE`, a frame of its
## throw at each `FRAME`; gone after.
static func _leave(screen: WgBattleScreen) -> void:
	var sprite := screen.get_node_or_null(screen.player_sprite) as Sprite2D
	if sprite == null or sprite.texture == null:
		await screen._wait(LEAVE)
		return
	var from := sprite.position
	var gone := -float(sprite.texture.get_width())
	var count := sprite.vframes
	await screen._animate(
		LEAVE,
		func(t: float) -> void:
			sprite.position.x = lerpf(from.x, gone, t)
			sprite.frame = frame_at(t * LEAVE, count)
	)
	sprite.visible = false


## A Pokémon sent out: a wild foe as the battle starts slides in, black
## (the player's picture from the other side), then shows; else out of its
## ball, the player's thrown from the hand, a foe's at its place; its cry,
## its bar.
static func send_out(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var battler := event.battler
	var slot := screen._slot_out(event)
	var sprite := screen._picture(slot)
	if sprite == null:
		return
	var sliding := slides_in(screen, event)
	screen._shown[slot] = battler
	screen._set_picture(slot, screen._textures.get(battler))
	var anchor := screen._anchor(slot)
	sprite.position = anchor
	sprite.modulate = Color.WHITE
	if sliding:
		await _slide(screen, sprite, anchor)
	else:
		await _out_of_ball(screen, event, sprite, anchor)
	screen._cry(battler)
	if screen._bar(slot) != null:
		screen._bar(slot).show_battler(battler)
		screen._bar(slot).visible = true
	if not sliding:
		await screen._wait(STILL)


static func _slide(screen: WgBattleScreen, sprite: Sprite2D, anchor: Vector2) -> void:
	var own := screen.get_node_or_null(screen.player_sprite) as Sprite2D
	var own_at := own.position - Vector2(SLIDE_X, 0.0) if own != null else Vector2.ZERO
	sprite.visible = true
	sprite.modulate = Color.BLACK
	await screen._animate(
		SLIDE,
		func(t: float) -> void:
			sprite.position = anchor + Vector2(-SLIDE_X * (1.0 - t), 0.0)
			if own != null:
				own.position = own_at + Vector2(SLIDE_X * (1.0 - t), 0.0)
	)
	sprite.modulate = Color.WHITE


static func _out_of_ball(
	screen: WgBattleScreen, event: WgBattleEvent, sprite: Sprite2D, anchor: Vector2
) -> void:
	var thrown := screen._node(screen.ball) as WgBattleBall
	thrown.hold(_BattleBag.item_of(screen.battle, event.battler.pokemon.ball))
	var lying := anchor - Vector2(0.0, _ScreenBall.GROUND)
	thrown.centre_on(lying)
	thrown.visible = true
	if event.battler.side == 0:
		screen._sound(&"send_out")
		var hand := Vector2(-_ScreenBall.GROUND, anchor.y - _ScreenBall.HAND)
		await screen._animate(
			THROW, _ScreenBall._flight.bind(thrown, hand, lying, _ScreenBall.ARC, true)
		)
	else:
		await screen._wait(FOE_WAIT)
	screen._sound(&"ball_open")
	await screen._animate(OPEN, thrown.opening)
	thrown.visible = false
	sprite.visible = true
	await screen._animate(GROW, func(t: float) -> void: sprite.scale = Vector2(t, t))
