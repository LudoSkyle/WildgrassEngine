## Studio's picture puzzle: the engine's picture puzzle drawn as the
## reference draws its ruins puzzle, on 320 × 240. The background picture
## tiled over the screen, the frame's picture under the pieces' places;
## each piece its square of the picture on its cell, the one held over the
## cursor's; the cursor's picture over all, another while a piece is held,
## see-through while it blinks off. Its pictures come from the look's
## `interface_folder` (`WgStudioLookConfig`): `puzzle_ruines fond`,
## `fond2`, `curseur` and `curseur_b`.
class_name WgStudioPicturePuzzleScreen
extends WgPicturePuzzleScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

## The screen's size, the background's tiling.
const SCREEN_SIZE := Vector2(320, 240)
## Where the frame's picture stands.
const FRAME_PICTURE_AT := Vector2(112, 72)
## The pictures' names in the look's `interface_folder`.
const BACKGROUND := "puzzle_ruines fond"
const FRAME_PICTURE := "puzzle_ruines fond2"
const CURSOR := "puzzle_ruines curseur"
const HOLDING_CURSOR := "puzzle_ruines curseur_b"

var look: WgStudioLookConfig

var _built := false
var _pieces: Array[TextureRect] = []
var _cursor: TextureRect


## Reads Studio's pictures as the game starts (foundation: Screens): an
## opening then reads only the puzzle's own.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	for picture_name: String in [BACKGROUND, FRAME_PICTURE, CURSOR, HOLDING_CURSOR]:
		_Look.picture(look_config, look_config.interface_folder, picture_name)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	super._on_open(args)


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


## The look's picture `picture_name` of its interface folder.
func picture_of(picture_name: String) -> Texture2D:
	return _Look.picture(look, look.interface_folder, picture_name)


func _show_pieces() -> void:
	_build()
	_place()


func _show_cursor() -> void:
	_build()
	_place()


## No Godot theme: the pictures are nodes.
func _draw() -> void:
	pass


func _build() -> void:
	if _built:
		return
	_built = true
	var background := TextureRect.new()
	background.name = "background"
	background.texture = picture_of(BACKGROUND)
	background.stretch_mode = TextureRect.STRETCH_TILE
	background.size = SCREEN_SIZE
	add_child(background)
	var frame := TextureRect.new()
	frame.name = "frame"
	frame.texture = picture_of(FRAME_PICTURE)
	frame.position = FRAME_PICTURE_AT
	add_child(frame)
	var pieces := Control.new()
	pieces.name = "pieces"
	add_child(pieces)
	for piece in SIDE * SIDE:
		var shown := TextureRect.new()
		shown.name = str(piece)
		var square := AtlasTexture.new()
		square.atlas = picture
		square.region = Rect2(
			Vector2(place_of(piece) - Vector2i.ONE) * cell_size, Vector2.ONE * cell_size
		)
		shown.texture = square
		pieces.add_child(shown)
		_pieces.append(shown)
	_cursor = TextureRect.new()
	_cursor.name = "cursor"
	add_child(_cursor)
	for each: Control in [background, frame, pieces, _cursor]:
		each.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Each piece on its cell, the one held last over the cursor's; the cursor
## as it is.
func _place() -> void:
	for cell: Vector2i in cells:
		_pieces[cells[cell]].position = frame_at + Vector2(cell) * cell_size
	if held >= 0:
		var shown := _pieces[held]
		shown.position = frame_at + Vector2(cursor) * cell_size
		shown.get_parent().move_child(shown, -1)
	_cursor.texture = picture_of(HOLDING_CURSOR if held >= 0 else CURSOR)
	_cursor.position = frame_at + Vector2(cursor) * cell_size
	_cursor.modulate.a = 1.0 if cursor_shown else 0.0
