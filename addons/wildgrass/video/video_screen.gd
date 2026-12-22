## A video played over everything (feature 51), from an event's list
## (`WgEventVideo`) or code:
## `Wildgrass.screens.open(&"video", {"video": "intro.ogv", "skip_after": 2.0})`.
## Godot plays Ogg Theora (`.ogv`) with nothing added; any `VideoStream` an
## addon gives plays the same. Drawn on black, as large as the screen
## allows with its proportions kept, centred. The music is paused while it
## plays and goes on where it was (the ambience goes on); the map stands
## still under it. After `skip_after` seconds the confirm key, the cancel
## key or a left click stops it; it closes by itself at its end. A video
## missing or that cannot play is logged and the screen closes at once.
##
## Arguments: `video`, a `VideoStream` or a path (`res://` or `user://` as
## it is, else in the folder of kind `folder`, `videos` by default: the
## `wildgrass/paths/videos` folder); `skip_after`,
## seconds, below 0 never (the default); `pixelated`, drawn without
## smoothing.
class_name WgVideoScreen
extends WgScreen

## A `skip_after` below this: never skipped.
const NEVER := -1.0

@export_group("Nodes")
## The `AspectRatioContainer` keeping the video's proportions.
@export var frame: NodePath = ^"Frame"
## The `VideoStreamPlayer`, in the frame.
@export var player: NodePath = ^"Frame/Player"

## Seconds before a key may stop it; below 0, never.
var skip_after := NEVER
## Seconds shown so far, counted frame by frame.
var played := 0.0

var _player: VideoStreamPlayer
var _started := false
## The music paused by this screen, to go on as it closes.
var _paused := false


func _on_open(args: Dictionary) -> void:
	skip_after = float(args.get("skip_after", NEVER))
	_player = get_node(player) as VideoStreamPlayer
	var stream := _stream(args.get("video"), StringName(str(args.get("folder", "videos"))))
	if stream == null:
		close.call_deferred()
		return
	if bool(args.get("pixelated", false)):
		_player.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_player.stream = stream
	_player.finished.connect(_on_finished)
	_pause_music(true)
	_player.play()
	_started = true


func _on_finished() -> void:
	_started = false
	close()


func _on_close() -> void:
	if _player != null:
		_player.stop()
	_pause_music(false)


func _process(delta: float) -> void:
	if not _started or is_closed():
		return
	played += delta
	var texture := _player.get_video_texture()
	if texture != null and texture.get_height() > 0:
		(get_node(frame) as AspectRatioContainer).ratio = (
			float(texture.get_width()) / texture.get_height()
		)
	if not _player.is_playing():
		_started = false
		_report("the video stopped before its end: it could not be played")
		close()


## Every key is the video's; after `skip_after`, confirm, cancel or a left
## click stops it.
func _on_input(event: InputEvent) -> bool:
	if can_skip() and _skips(event):
		close()
	return true


## True once a key may stop it.
func can_skip() -> bool:
	return skip_after >= 0.0 and played >= skip_after


func _skips(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click != null:
		return click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	var dialogue := services.dialogue if services != null else null
	return (
		dialogue != null
		and (dialogue.is_action(event, "confirm") or dialogue.is_action(event, "cancel"))
	)


## The stream of `video`: itself, or loaded from its path, in the folder
## of kind `folder` unless whole; null, logged, if none.
func _stream(video: Variant, folder: StringName) -> VideoStream:
	if video is VideoStream:
		return video
	var path := str(video) if video != null else ""
	if not path.is_empty() and not path.begins_with("res://") and not path.begins_with("user://"):
		path = services.paths.resolve(folder, path) if services != null else path
	var found: Resource = null
	if not path.is_empty() and ResourceLoader.exists(path):
		found = load(path)
	if found is VideoStream:
		return found
	_report("no video at '%s'" % path if found == null else "'%s' is not a video" % path)
	return null


func _pause_music(paused: bool) -> void:
	var audio := services.audio if services != null else null
	if audio == null or audio.music == null or paused == _paused:
		return
	_paused = paused
	if paused:
		audio.music.cut_leaving()
	audio.music.set_paused(paused)


## Logs `problem`.
func _report(problem: String) -> void:
	if services != null and services.log != null:
		services.log.error(&"video", problem)
