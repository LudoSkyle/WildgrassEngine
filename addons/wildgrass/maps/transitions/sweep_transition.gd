## Sweeps the dark over the screen from the side the player faces, its edge
## a band of nine steps, ten pixels each, a tenth lighter each; then sweeps
## it away the same way, the screen shown from that side first.
extends WgTransition

## How wide each step of the edge is, in game pixels.
const STEP := 10.0

## How long the dark takes to come, and to go, in seconds.
@export var length := 1.0
## How long the screen stays black once covered, in seconds.
@export var held := 0.25

## The way the player faces: the dark comes from that side.
var facing := Vector2i.DOWN
## Where the edge is, counted along `facing`, in game pixels.
var edge := 0.0
## True while the dark is on the faced side of the edge (covering).
var _coming := true


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _on_open(args: Dictionary) -> void:
	super(args)
	var way: Variant = args.get("facing", Vector2i.DOWN)
	facing = way if way is Vector2i and (way as Vector2i).length_squared() == 1 else Vector2i.DOWN


## The dark starts a screen's width past the faced side and travels twice
## that width: the screen is wholly dark when it has crossed.
func cover() -> void:
	_coming = true
	await _sweep(_faced_side() + size.x)
	if held > 0.0:
		await get_tree().create_timer(held).timeout


## The dark leaves from the faced side and travels twice the screen's width.
func uncover() -> void:
	_coming = false
	await _sweep(_faced_side())


## How dark `point` of the screen is, 0 to 1: black past the edge, then nine
## steps a tenth lighter each, clear beyond.
func darkness_at(point: Vector2) -> float:
	var along := point.dot(Vector2(facing))
	var into := edge - along if _coming else along - edge
	if into <= 0.0:
		return 1.0
	return maxf(0.0, 10.0 - ceilf(into / STEP)) / 10.0


func _draw() -> void:
	var screen := Rect2(Vector2.ZERO, size)
	for step in 10:
		var band := _band(step).intersection(screen)
		if band.has_area():
			draw_rect(band, Color(0.0, 0.0, 0.0, 1.0 - step / 10.0))


## The rectangle of step `step` of the dark: 0 the black, 1 to 9 the edge.
func _band(step: int) -> Rect2:
	var reach := size.length() * 4.0
	var side := 1.0 if _coming else -1.0
	# Along the facing: from `near` to `far`, the black reaching out of sight.
	var near := edge - side * STEP * step
	var far := near + side * (STEP if step > 0 else reach)
	var way := Vector2(facing)
	var axis := way.x if way.x != 0.0 else way.y
	var start := minf(near * axis, far * axis)
	var length_along := absf(far - near)
	if way.x != 0.0:
		return Rect2(start, -reach, length_along, reach * 2.0)
	return Rect2(-reach, start, reach * 2.0, length_along)


## Where the screen's side the player faces is, counted along `facing`.
func _faced_side() -> float:
	return maxf(0.0, size.dot(Vector2(facing)))


func _sweep(from: float) -> void:
	var to := from - size.x * 2.0
	if length <= 0.0:
		_set_edge(to)
		return
	_set_edge(from)
	var tween := create_tween()
	tween.tween_method(_set_edge, from, to, length)
	await tween.finished


func _set_edge(value: float) -> void:
	edge = value
	queue_redraw()
