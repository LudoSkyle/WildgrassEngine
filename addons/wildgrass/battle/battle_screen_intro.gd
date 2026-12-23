## The battle screen's opening and its Pokémon sent out and called back
## (feature 33, steps 4 and 9), as the reference's: the screen from black;
## a wild battle's foes, or a trainer's opening as the first games', and
## the player's picture sliding in from either side; the player's picture,
## and its allies', leaving as their first Pokémon are thrown, their words
## said meanwhile; each Pokémon out of its ball, and back into it as its
## words are said. Each takes the screen; it holds nothing.
extends RefCounted

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _ScreenBall := preload("res://addons/wildgrass/battle/battle_screen_ball.gd")
const _ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")
const _ScreenRotation := preload("res://addons/wildgrass/battle/battle_screen_rotation.gd")

## The screen from black: in 15 frames, a trainer's on the VS in 8.
const FADE_WILD := 15.0 / 60.0
const FADE_TRAINER := 8.0 / 60.0
## A wild battle's foes, or the first games' trainers, from the left and
## the player's picture from the right, all this far.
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
## A foe's Pokémon without a ball (`WgBattleSetup.foe_without_ball`)
## glides in from the right edge in `GLIDE`, as a follower would.
const GLIDE := 0.1
## A Pokémon called back: still `BACK_WAIT`, its ball opening at its place
## in `OPEN`, then it shrinks into it in `GROW`.
const BACK_WAIT := 0.2
## The words sending a Pokémon out.
const SENT_WORDS: Array[String] = [
	"wg.battle.go",
	"wg.battle.trainer.sent_out",
	"wg.battle.player.sent_out",
	"wg.battle.dragged_out",
]
## The words calling a Pokémon back.
const BACK_WORDS: Array[String] = ["wg.battle.come_back", "wg.battle.trainer.withdrew"]
## Where the player's picture's feet stand: alone, beside other Pokémon
## (a double, a triple).
const PLAYER_AT := Vector2(78, 188)
const PLAYER_AT_DOUBLE := Vector2(58, 188)
## The ally's picture's feet: a step right of the player's in a double; a
## second ally's a step further.
const ALLY_AT := Vector2(118, 188)
const ALLY_STEP := Vector2(60, 0)
## The screen's width, which a Pokémon gliding in starts past.
const SCREEN_WIDTH := 320.0
## Time sums drift: a frame counted this close to its time.
const EPSILON := 0.0001


## The screen as it opens: black over all; the player's picture
## (`WgBattleSetup.player_picture`) at its place, and its allies' (each
## trainer's `picture`, cut in frames as the player's) beside it, their
## first frame, to the right off the screen unless the battle opens on the
## VS.
static func setup(screen: WgBattleScreen) -> void:
	var black := screen.get_node_or_null(screen.fade) as ColorRect
	if black != null:
		screen.move_child(black, -1)
	var shown := screen.battle.setup
	var shift := Vector2(0.0 if on_vs(screen.battle) else SLIDE_X, 0.0)
	_stand(
		screen.get_node_or_null(screen.player_sprite) as Sprite2D,
		shown.player_picture,
		(PLAYER_AT_DOUBLE if _ScreenPlaces.drawn(screen) > 1 else PLAYER_AT) + shift
	)
	var paths: Array[NodePath] = [screen.ally_sprite, screen.second_ally_sprite]
	for index in paths.size():
		var ally: WgTrainer = shown.allies[index] if index < shown.allies.size() else null
		_stand(
			screen.get_node_or_null(paths[index]) as Sprite2D,
			ally.picture if ally != null else null,
			ALLY_AT + ALLY_STEP * index + shift
		)


## `sprite` showing `picture`, its first frame, its feet at `at`; hidden
## for none.
static func _stand(sprite: Sprite2D, picture: Texture2D, at: Vector2) -> void:
	if sprite == null:
		return
	sprite.texture = picture
	sprite.visible = picture != null
	sprite.vframes = frames(picture)
	var size := (
		Vector2(picture.get_width(), picture.get_height() / float(sprite.vframes))
		if picture != null
		else Vector2.ZERO
	)
	sprite.offset = Vector2(-size.x / 2.0, -size.y)
	sprite.position = at


## True if `battle` opens on the sixth generation's VS (BTL-100): a
## trainer's, its transition id 0; else as the first games' (BTL-103).
static func on_vs(battle: WgBattle) -> bool:
	return not battle.setup.trainers.is_empty() and battle.setup.transition == 0


## The pictures of the player's side shown: the player's, its allies'.
static func _pictures(screen: WgBattleScreen) -> Array[Sprite2D]:
	var shown: Array[Sprite2D] = []
	for path: NodePath in [screen.player_sprite, screen.ally_sprite, screen.second_ally_sprite]:
		var sprite := screen.get_node_or_null(path) as Sprite2D
		if sprite != null and sprite.texture != null:
			shown.append(sprite)
	return shown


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
	var seconds := FADE_TRAINER if on_vs(screen.battle) else FADE_WILD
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
		and (bar == null or not bar.shown)
		and screen.battle.turn == 0
		and screen.battle.setup.trainers.is_empty()
	)


## True if the `send_out` event at `at`, and those right after it, come
## with the words sending them right after them, as the battle starts or
## later (a wild foe's "appeared" is not: it slides in). They play
## together.
static func sent_with_words(events: Array[WgBattleEvent], at: int) -> bool:
	if events[at].kind != &"send_out":
		return false
	var next := at + 1
	while next < events.size() and events[next].kind == &"send_out":
		next += 1
	if next >= events.size():
		return false
	var key := events[next].key
	return SENT_WORDS.any(func(sent: String) -> bool: return key.begins_with(sent))


## The `send_out` events from `at` on, and the words after them, played
## together: the player's picture leaving with its first; each Pokémon out
## of its ball, the player's first `THROWN_AFTER` in, a trainer's once
## `before` is done (its artworks leaving), later ones at once; still
## `AFTER` once all of the player's first is done. The index after the
## words.
static func send_with_words(
	screen: WgBattleScreen, events: Array[WgBattleEvent], at: int, before := Callable()
) -> int:
	var sent: Array[WgBattleEvent] = []
	while at < events.size() and events[at].kind == &"send_out":
		sent.append(events[at])
		at += 1
	var words: Array = screen._words_at(events, at)
	var leaving := sent[0].battler.side == 0 and not screen._player_left
	var jobs: Array[Callable] = [screen.say.bind(str(words[0]))]
	if leaving:
		screen._player_left = true
		jobs.append(_leave.bind(screen))
	var balls: Array[Callable] = []
	for event in sent:
		balls.append(_sent_after.bind(screen, event, THROWN_AFTER if leaving else 0.0))
	if before.is_valid():
		jobs.append(_after.bind(screen, before, balls))
	else:
		jobs.append_array(balls)
	await together(screen, jobs)
	if leaving:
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


## The player's picture and its allies' leaving to the left in `LEAVE`,
## each its width off the screen, a frame of their throw at each `FRAME`;
## gone after.
static func _leave(screen: WgBattleScreen) -> void:
	var leaving := _pictures(screen)
	var from: Array[float] = []
	for sprite in leaving:
		from.append(sprite.position.x)
	await screen._animate(
		LEAVE,
		func(t: float) -> void:
			for index in leaving.size():
				var sprite := leaving[index]
				sprite.position.x = lerpf(from[index], -float(sprite.texture.get_width()), t)
				sprite.frame = frame_at(t * LEAVE, sprite.vframes)
	)
	for sprite in leaving:
		sprite.visible = false


## A Pokémon sent out: a wild foe as the battle starts slides in, black
## (the player's picture from the other side), then shows; a foe's without
## a ball glides in; else out of its ball, the player's thrown from the
## hand, a foe's at its place; its cry, its bar, a shiny's sparkles (once
## still, out of a ball), not waited for. A rotation battle's front
## as it starts: the two at its back stand beside it (feature 46).
static func send_out(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var battler := event.battler
	var slot := screen._slot_out(event)
	var sprite := screen._picture(slot)
	if sprite == null:
		return
	var sliding := slides_in(screen, event)
	var by_ball := false
	screen._shown[slot] = battler
	screen._set_picture(slot, screen._textures.get(battler))
	var anchor := screen._anchor(slot)
	sprite.position = anchor
	sprite.modulate = Color.WHITE
	# Its bar at once after the battle's start; once out in any case. At the
	# HP it came with, not as it is once the turn is over.
	var hp := int(event.values.get("hp", battler.hp))
	var later := screen.battle.turn > 0
	if later:
		_show_bar(screen, slot, battler, hp)
	if sliding:
		await _slide(screen, sprite, anchor)
	elif battler.side == 1 and screen.battle.setup.foe_without_ball:
		screen.battle.setup.foe_without_ball = false
		await _glide(screen, sprite, anchor)
	else:
		by_ball = true
		await _out_of_ball(screen, event, sprite, anchor)
	screen._cry(battler)
	_show_bar(screen, slot, battler, hp)
	_ScreenRotation.stand_back(screen, battler.side)
	if not by_ball:
		screen._animations.sparkle(battler)
	if not sliding:
		await screen._wait(STILL)
	if by_ball:
		screen._animations.sparkle(battler)


static func _show_bar(screen: WgBattleScreen, slot: int, battler: WgBattler, hp: int) -> void:
	if screen._bar(slot) != null:
		screen._bar(slot).show_battler(battler, hp, screen._looks.get(battler, {}))
		screen._bar(slot).shown = true


static func _slide(screen: WgBattleScreen, sprite: Sprite2D, anchor: Vector2) -> void:
	sprite.visible = true
	sprite.modulate = Color.BLACK
	var sprites: Array[Sprite2D] = [sprite]
	var places: Array[Vector2] = [anchor]
	await slide_sides(screen, sprites, places)
	sprite.modulate = Color.WHITE


## The foes' `sprites` from the left to `places` and the player's pictures
## from the right to theirs, `SLIDE_X` each, in `SLIDE`.
static func slide_sides(
	screen: WgBattleScreen, sprites: Array[Sprite2D], places: Array[Vector2]
) -> void:
	var own := _pictures(screen)
	var own_at: Array[Vector2] = []
	for picture in own:
		own_at.append(picture.position - Vector2(SLIDE_X, 0.0))
	await screen._animate(
		SLIDE,
		func(t: float) -> void:
			var shift := Vector2(SLIDE_X * (1.0 - t), 0.0)
			for index in sprites.size():
				sprites[index].position = places[index] - shift
			for index in own.size():
				own[index].position = own_at[index] + shift
			screen._slide_scenery(shift.x)
	)


static func _glide(screen: WgBattleScreen, sprite: Sprite2D, anchor: Vector2) -> void:
	var texture := sprite.texture
	var start := Vector2(SCREEN_WIDTH + (texture.get_width() if texture != null else 0), anchor.y)
	sprite.visible = true
	sprite.scale = Vector2.ONE
	await screen._animate(GLIDE, func(t: float) -> void: sprite.position = start.lerp(anchor, t))


static func _out_of_ball(
	screen: WgBattleScreen, event: WgBattleEvent, sprite: Sprite2D, anchor: Vector2
) -> void:
	var thrown := screen._node(screen.ball) as WgBattleBall
	thrown.hold(_BattleBag.item_of(screen.battle, _ball(screen, event.battler)))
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


## True if the words starting with `first` call back the Pokémon of the
## `recall` event at `after`, right after them: it goes back as they are
## said.
static func called_back_with_words(
	first: WgBattleEvent, events: Array[WgBattleEvent], after: int
) -> bool:
	if after >= events.size() or events[after].kind != &"recall":
		return false
	return BACK_WORDS.any(func(key: String) -> bool: return first.key.begins_with(key))


## The Pokémon at `slot` called back, as the reference's: its bar gone;
## still `BACK_WAIT`, then its ball, at its place, opens in `OPEN` and goes;
## the Pokémon shrinks into it in `GROW`, then is gone.
static func recall(screen: WgBattleScreen, slot: int, battler: WgBattler) -> void:
	var sprite := screen._picture(slot)
	screen._bar(slot).shown = false
	await screen._wait(BACK_WAIT)
	screen._sound(&"recall")
	var ball := screen._node(screen.ball) as WgBattleBall
	ball.hold(_BattleBag.item_of(screen.battle, _ball(screen, battler)))
	ball.centre_on(screen._anchor(slot) - Vector2(0.0, _ScreenBall.GROUND))
	ball.visible = true
	await screen._animate(OPEN, ball.opening)
	ball.visible = false
	await screen._animate(GROW, func(t: float) -> void: sprite.scale = Vector2.ONE * (1.0 - t))
	sprite.visible = false


## The ball `battler` shows: its last `form` event's (an illusion's), else
## its own.
static func _ball(screen: WgBattleScreen, battler: WgBattler) -> StringName:
	var look: Dictionary = screen._looks.get(battler, {})
	return StringName(look.get("ball", battler.pokemon.ball))
