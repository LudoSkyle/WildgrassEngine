## A video for the tests, read from no file: `length` seconds of a picture
## `size` big; `playable` false, one that never starts, as a file Godot
## cannot decode.
extends VideoStream


## What plays it: its time goes by as the player asks.
class Playback:
	extends VideoStreamPlayback

	var length := 0.5
	var playable := true
	var time := 0.0
	var playing := false
	var texture: ImageTexture

	func _play() -> void:
		playing = playable
		time = 0.0

	func _stop() -> void:
		playing = false

	func _is_playing() -> bool:
		return playing

	func _set_paused(_paused: bool) -> void:
		pass

	func _is_paused() -> bool:
		return false

	func _get_length() -> float:
		return length

	func _get_playback_position() -> float:
		return time

	func _seek(seconds: float) -> void:
		time = seconds

	func _get_texture() -> Texture2D:
		return texture

	func _update(delta: float) -> void:
		if not playing:
			return
		time += delta
		if time >= length:
			playing = false

	func _get_channels() -> int:
		return 0

	func _get_mix_rate() -> int:
		return 0


@export var length := 0.5
@export var size := Vector2i(4, 2)
@export var playable := true


func _instantiate_playback() -> VideoStreamPlayback:
	var playback := Playback.new()
	playback.length = length
	playback.playable = playable
	playback.texture = ImageTexture.create_from_image(
		Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	)
	return playback
