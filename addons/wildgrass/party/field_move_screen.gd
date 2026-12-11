## A Pokémon using a move on the map (feature 36), as the reference shows
## it: a band fades in over the map; the Pokémon's front picture slides in
## from the right, its cry as it stops, a moment, it slides out to the left;
## the band fades out and the screen closes by itself. Keys wait meanwhile.
## The engine's scene draws a plain band; a game points
## `wildgrass/screens/field_move` to its own (a subclass may draw more in
## `draw_at()`).
##
## `Wildgrass.screens.open(&"field_move", {pokemon})`: with no Pokémon, it
## closes at once.
class_name WgFieldMoveScreen
extends WgScreen

## The steps, in seconds: the band fading in, the picture sliding in, held
## (its cry as it stops), sliding out, the band fading out.
@export var fade_in := 0.1
@export var slide_in := 1.0
@export var hold := 0.5
@export var slide_out := 1.0
@export var fade_out := 0.1

@export_group("Nodes")
## The band, faded in and out.
@export var band: NodePath = ^"Band"
## The Pokémon's front picture, a `Control` (`TextureRect`) sliding across.
@export var picture: NodePath = ^"Picture"

## The audio service (`Wildgrass.audio`): the cry.
var audio: WgAudioService
var pokemon: WgPokemon
## Seconds in; -1 once ended or before it opens.
var clock := -1.0

var _cried := false


func _init() -> void:
	# Played over the map, as the reference's.
	stills_map = false


func _on_open(args: Dictionary) -> void:
	audio = services.audio if services != null else null
	pokemon = args.get("pokemon") as WgPokemon
	if pokemon == null:
		close()
		return
	var shown := get_node_or_null(picture) as TextureRect
	if shown != null:
		shown.texture = pokemon.picture(&"front")
	clock = 0.0
	_cried = false
	draw_at(0.0)


func _process(delta: float) -> void:
	advance(delta)


## How long it shows, in seconds.
func length() -> float:
	return fade_in + slide_in + hold + slide_out + fade_out


## Moves it on by `delta` seconds: drawn, the cry as the picture stops, closed
## at the end.
func advance(delta: float) -> void:
	if clock < 0.0 or is_closed():
		return
	clock += delta
	if not _cried and clock >= fade_in + slide_in:
		_cried = true
		if audio != null:
			audio.cry(pokemon.species, pokemon.form)
	draw_at(clock)
	if clock >= length():
		clock = -1.0
		close()


## Draws it `seconds` in: the band's opacity and the picture's place.
func draw_at(seconds: float) -> void:
	var shown_band := get_node_or_null(band) as CanvasItem
	if shown_band != null:
		shown_band.modulate.a = band_alpha(seconds)
	var shown := get_node_or_null(picture) as Control
	if shown != null:
		var where := crossed(seconds)
		shown.position.x = lerpf(size.x, -shown.size.x, where)
		shown.visible = where > 0.0 and where < 1.0


## The band's opacity `seconds` in: 0 to 1 as it fades in, 1 to 0 as it
## fades out.
func band_alpha(seconds: float) -> float:
	var going := length() - fade_out
	if seconds >= going:
		return 1.0 - _ratio(seconds - going, fade_out)
	return _ratio(seconds, fade_in)


## How far the picture went across `seconds` in: 0 off the right edge, 0.5
## in the middle, 1 off the left edge; eased in and out.
func crossed(seconds: float) -> float:
	var at := seconds - fade_in
	if at < slide_in:
		return 0.5 * smoothstep(0.0, 1.0, _ratio(at, slide_in))
	at -= slide_in + hold
	if at < 0.0:
		return 0.5
	return 0.5 + 0.5 * smoothstep(0.0, 1.0, _ratio(at, slide_out))


func _on_input(_event: InputEvent) -> bool:
	return true


## `part` of `whole`, from 0 to 1; a step of no length is done.
static func _ratio(part: float, whole: float) -> float:
	return clampf(part / whole, 0.0, 1.0) if whole > 0.0 else (1.0 if part >= 0.0 else 0.0)
