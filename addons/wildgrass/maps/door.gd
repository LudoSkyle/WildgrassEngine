## A door: warps the traveller to a point of a map. Never blocks. Also an
## arrival point for other doors.
class_name WgDoor
extends Area2D

enum Kind {
	## Used by walking onto it. Arrival: one tile away along `direction`.
	CONTACT,
	## Used by walking off it in `direction`. Arrival: on it, facing back.
	EXIT,
}

## The animation of its `Sprite` child that opens it.
const OPEN := &"open"

## Map id; empty means this map.
@export var target_map: StringName = &""
## Name of a door or spawn point in the target map.
@export var target_door: StringName = &""
@export var kind := Kind.CONTACT
## Contact: where you arrive and face. Exit: the way out.
@export var direction := Vector2i.DOWN
## The level one stands on arriving at it: 0 the ground, 1 a bridge's deck.
@export var level := 0
## Name of the transition screen, without its `transition_` prefix.
@export var transition: StringName = &"fade"
## The effects played as it opens (empty: the `door` role) and as it shuts
## (empty: none).
@export var open_sound: StringName = &""
@export var close_sound: StringName = &""

## True once opened, until it starts shutting.
var is_open := false


## True for a contact door drawn opening: a child `AnimatedSprite2D` named
## `Sprite` with an `open` animation, its first frame the door shut.
func opens() -> bool:
	var sprite := _sprite()
	return (
		kind == Kind.CONTACT
		and sprite != null
		and sprite.sprite_frames != null
		and sprite.sprite_frames.has_animation(OPEN)
	)


## The way out of it, where one arrives: its `direction`, down if none.
func way_out() -> Vector2i:
	return direction if direction != Vector2i.ZERO else Vector2i.DOWN


## Plays its opening, or the same backwards to shut; the seconds it lasts.
func move(opening: bool) -> float:
	is_open = opening
	var sprite := _sprite()
	if opening:
		sprite.play(OPEN)
	else:
		sprite.play_backwards(OPEN)
	var frames := sprite.sprite_frames
	var speed := frames.get_animation_speed(OPEN) * absf(sprite.speed_scale)
	var length := 0.0
	for index in frames.get_frame_count(OPEN):
		length += frames.get_frame_duration(OPEN, index)
	return length / speed if speed > 0.0 else 0.0


## Leaves it as it is, open or shut: an animation that loops stops there.
func settle() -> void:
	var sprite := _sprite()
	sprite.stop()
	sprite.animation = OPEN
	sprite.frame = sprite.sprite_frames.get_frame_count(OPEN) - 1 if is_open else 0


func _sprite() -> AnimatedSprite2D:
	return get_node_or_null(^"Sprite") as AnimatedSprite2D
