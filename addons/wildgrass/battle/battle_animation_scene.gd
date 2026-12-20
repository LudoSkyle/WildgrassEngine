## A battle animation made as a scene (feature 47), for what a sheet or a
## `WgBattleAnimation` cannot say: its root, with an `AnimationPlayer`
## (`player`), or a script of its own driving it. The screen steps it on its
## clock: it puts its children `User` and `Target` on the user's and the
## target's places and `Between` at `between` from one to the other, plays
## its animation `foe` for a foe's Pokémon (else `player`), and applies its
## `user_*` and `target_*` to the real pictures while it plays, put back at
## its end. It ends when its animation does (`is_done()`).
class_name WgBattleAnimationScene
extends Node2D

## A sound asked (`sound()`), played through the audio service.
signal sounded(sound_name: StringName, volume: float, pitch: float)
## A flash of the screen asked (`flash()`).
signal flashed(color: Color, seconds: float)

## Its `AnimationPlayer`, stepped by the screen.
@export var player: NodePath = ^"AnimationPlayer"
## Where `Between` stands: 0 the user, 1 the target.
@export var between := 0.0
@export var user_offset := Vector2.ZERO
@export var user_scale := Vector2.ONE
@export var user_modulate := Color.WHITE
@export var user_visible := true
## A colour over the user's picture, its alpha how far.
@export var user_flash := Color(1, 1, 1, 0)
@export var target_offset := Vector2.ZERO
@export var target_scale := Vector2.ONE
@export var target_modulate := Color.WHITE
@export var target_visible := true
@export var target_flash := Color(1, 1, 1, 0)


## Plays `sound_name` (an effect of the game's sounds); for a key of its
## `AnimationPlayer`.
func sound(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
	sounded.emit(sound_name, volume, pitch)


## Flashes the screen `color`, fading in `seconds`.
func flash(color: Color, seconds: float) -> void:
	flashed.emit(color, seconds)


## Starts its animation for a foe's Pokémon (`foe`) or the player's: `foe`
## if it has one, else `player`, else its first. Stepped by `step()` only.
func start(foe: bool) -> void:
	var animator := get_node_or_null(player) as AnimationPlayer
	if animator == null:
		return
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Its calls (`sound()`, `flash()`) at once, on the screen's clock.
	animator.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	var names := animator.get_animation_list()
	var chosen := &"foe" if foe and animator.has_animation(&"foe") else &"player"
	if not animator.has_animation(chosen):
		chosen = StringName(names[0]) if not names.is_empty() else &""
	if not chosen.is_empty():
		animator.play(chosen)
		animator.advance(0.0)


## Moves it `seconds` on.
func step(seconds: float) -> void:
	var animator := get_node_or_null(player) as AnimationPlayer
	if animator != null and animator.is_playing():
		animator.advance(seconds)


## True once its animation ended (none: at once).
func is_done() -> bool:
	var animator := get_node_or_null(player) as AnimationPlayer
	return animator == null or not animator.is_playing()
