## An event (feature 21): a walker with pages. It shows the last page whose
## condition holds, chosen again whenever the story changes; no page: it is
## not there, it neither blocks nor starts. Put it in a map's `Entities`.
class_name WgEvent
extends WgWalker

## Its number on the map: what commands and conditions name.
@export var event_id := 0
@export var pages: Array[WgEventPage] = []
## Blocks and is bumped into, even with nothing to show.
@export var invisible_blocker := false
## Started facing it, never by a step onto its cell, even with nothing to
## show; showing nothing, it still blocks nothing (a hidden item: walked
## over, found by the action key).
@export var faced := false
## The name its maker gave it, as the editor it came from shows it (a
## Studio event's name): what a script finds it by (`event_titled`).
@export var title := ""
## The number of the event of its map it follows, a step behind each of its
## steps (`walkers.lead`), as the reference's `[follow=ID]` in a name: 0
## (or its own number), none.
@export var follows := 0

## The page shown, or null.
var page: WgEventPage
## Erased by a command: no page until its map is built again.
var erased := false
## Where it starts, from its map's origin; set as its map is shown.
var start := Vector2.INF
## Of a neighbour, starting on a cell the current map has too: no page
## meanwhile.
var shared := false
## Started, waiting for the events service to run it.
var starting := false
## The column of its sheet it shows at rest: its page's, or a route's.
var pattern := 0
## A look over its pages' (a berry tree's, feature 28): `[sheet,
## direction, blocks]`; empty: its page's.
var look_over: Array = []

var _locked := false
var _before_lock := Vector2i.ZERO
## The player who started it mid-step: it faces that player once the step
## ends.
var _locked_by: WeakRef
## The direction of the page shown last: a new page turns the event only
## when its own direction differs.
var _page_direction := Vector2i.ZERO
## The sheet it shows: its page's, or a route's.
var _sheet: Texture2D


## Its place in its map for its local flags: its number, so that a list
## on another map names them; none for an event numbered 0 (its path).
func local_place() -> String:
	return local_place_of(event_id) if event_id > 0 else ""


## The place of event `number`'s local flags.
static func local_place_of(number: int) -> String:
	return "event_%d" % number


func _ready() -> void:
	super()
	step_finished.connect(_face_locker)
	apply_page(page)


## Shows `shown` (or nothing): its look, its way of blocking. Called by the
## events service when the page changes.
func apply_page(shown: WgEventPage) -> void:
	page = shown
	starting = false
	walk_animation = shown == null or shown.walk_animation
	always_stepping = shown != null and shown.step_animation
	fixed_direction = shown != null and shown.fixed_direction
	passes_walls = shown != null and shown.through
	on_top = shown != null and shown.always_on_top
	var sprite_node := get_node_or_null(sprite)
	if sprite_node is CanvasItem:
		(sprite_node as CanvasItem).modulate.a = shown.opacity if shown != null else 1.0
		_WalkerDrawing.blend_with(
			self, shown.blend if shown != null else WgScreenService.Blend.NORMAL
		)
	if shown != null and shown.direction != _page_direction:
		_page_direction = shown.direction
		facing = shown.direction
	if not look_over.is_empty():
		_show_look()
		return
	show_graphic(
		shown.sheet if shown != null else null, facing, shown.pattern if shown != null else 0
	)


## Shows `sheet` facing `direction` over its pages, whatever page shows,
## until `clear_look()`; `blocks`: it blocks and is faced even with no
## sheet (a berry tree's soil).
func set_look(sheet: Texture2D, direction: Vector2i, blocks := false) -> void:
	look_over = [sheet, direction, blocks]
	_show_look()


func _show_look() -> void:
	show_graphic(look_over[0], look_over[1], 0)
	if look_over[2]:
		through = page == null or passes_walls


## Its page's look again.
func clear_look() -> void:
	if look_over.is_empty():
		return
	look_over = []
	_page_direction = Vector2i.ZERO
	apply_page(page)


## Shows `sheet` (none: nothing), facing `direction`, column `pattern` at
## rest; it blocks when it shows one and is not through.
func show_graphic(sheet: Texture2D, direction: Vector2i, column: int) -> void:
	_sheet = sheet
	pattern = column
	facing = direction
	var sprite_node := get_node_or_null(sprite)
	if sprite_node is WgCharacterSprite:
		(sprite_node as WgCharacterSprite).sheet = sheet
	if sprite_node is CanvasItem:
		(sprite_node as CanvasItem).visible = page != null and sheet != null
	through = page == null or passes_walls or (sheet == null and not invisible_blocker)
	if is_inside_tree() and walkers != null:
		_animate()


## True while it runs a list the player started.
func is_locked() -> bool:
	return _locked


## True when the player starts it by stepping onto its cell, false when by
## facing or bumping into it.
func is_stepped_on() -> bool:
	if page == null:
		return false
	if (
		invisible_blocker
		or faced
		or (_sheet != null and not passes_walls)
		or (not look_over.is_empty() and look_over[2] and not passes_walls)
	):
		return false
	return walkers == null or not walkers.tiles.is_solid(cell, level)


## Faces the player while it runs, as it was started by the player; started
## mid-step, once that step has ended.
func lock(player: Node2D) -> void:
	if _locked:
		return
	_before_lock = facing
	_locked = true
	if not player is WgWalker:
		return
	if is_moving:
		_locked_by = weakref(player)
	else:
		_turn_to(player as WgWalker)


func unlock() -> void:
	if not _locked:
		return
	_locked = false
	_locked_by = null
	if _before_lock != Vector2i.ZERO:
		turn(_before_lock)


## A step ended: started mid-step, it faces the player who started it.
func _face_locker(_cell: Vector2i) -> void:
	if _locked_by == null:
		return
	var player := _locked_by.get_ref() as WgWalker
	_locked_by = null
	if player != null:
		_turn_to(player)


func _turn_to(player: WgWalker) -> void:
	var offset := player.cell - cell
	if offset != Vector2i.ZERO:
		turn(
			(
				Vector2i(signi(offset.x), 0)
				if absi(offset.x) >= absi(offset.y)
				else Vector2i(0, signi(offset.y))
			)
		)


## A sheet animation ended on `column`: it shows it at rest from now.
func _rest_on(column: int) -> void:
	pattern = column


func _animate() -> void:
	super()
	if (
		page == null
		or pattern == 0
		or is_sheet_animating()
		or (is_moving and (walk_animation or is_jumping))
		or always_stepping
		or _sprite == null
		or _sprite.sprite_frames == null
	):
		return
	var walk := "walk_" + DIRECTION_NAMES[facing]
	if (
		_sprite.sprite_frames.has_animation(walk)
		and pattern < _sprite.sprite_frames.get_frame_count(walk)
	):
		_sprite.animation = walk
		_sprite.frame = pattern
		_sprite.pause()
