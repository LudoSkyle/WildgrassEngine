## A Pokémon evolving (feature 29), as the reference shows it: its front
## picture over a background; "What? {pokemon} is evolving!" written and
## left; it turns white (`WHITEN` seconds), the old and the new alternate,
## both white (`ALTERNATE`), the new one's white goes (`SHOW`); the
## `evolve` music and its cry, then the `evolved` music, the new one's cry
## and "Congratulations! Your {pokemon} evolved into {species}!". Cancel,
## unless forced, before the white goes: "Huh? {pokemon} stopped
## evolving!"; the pointer's right button too (feature 44). The music
## before comes back as it closes. The engine's
## scene, black without a background, hides what is under it (the battle
## after one); a game points `wildgrass/screens/evolution` to its own.
##
## `Wildgrass.screens.open(&"evolution", {pokemon, into, into_form,
## forced})`: the Pokémon, the species (`WgSpecies`) and form it evolves
## into, true if it may not be cancelled; `background`, a texture; the
## services (`dialogue`, `texts`, `audio`; the engine's). `run()` plays it
## and says whether it evolved; it stays open until closed, the evolution's
## moves taught over it.
class_name WgEvolutionScreen
extends WgScreen

## Ended: true once evolved, false once cancelled.
signal ended(evolved: bool)

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")

## The steps, in seconds: the reference's 60, 150 and 60 frames.
const WHITEN := 1.0
const ALTERNATE := 2.5
const SHOW := 1.0
## One alternation, in seconds.
const ALTERNATION := 1.0
## How bright the screen grows, the white at its most.
const LIGHT := 0.2

@export var evolving_text := "wg.evolution.evolving"
@export var stopped_text := "wg.evolution.stopped"
@export var evolved_text := "wg.evolution.evolved"

@export_group("Nodes")
## Under the background, opaque: shown when no `background` is given.
@export var backdrop: NodePath = ^"Backdrop"
@export var background: NodePath = ^"Background"
## The Pokémon before and after, each a `TextureRect` whose material has a
## `white` parameter (`evolution_white.gdshader`).
@export var old_picture: NodePath = ^"Old"
@export var new_picture: NodePath = ^"New"
## Over all, white, brighter as it glows.
@export var light: NodePath = ^"Light"

var texts: _Texts
var dialogue: _Dialogue
## The audio service (`Wildgrass.audio`): any object answering it.
var audio: WgAudioService
var pokemon: WgPokemon
var into: WgSpecies
var into_form := 0
var forced := false
## Seconds into the animation; -1 before it runs.
var clock := -1.0

var _ran := false


func _on_open(args: Dictionary) -> void:
	texts = services.texts
	dialogue = services.dialogue
	audio = services.audio
	pokemon = args.get("pokemon")
	into = args.get("into")
	into_form = int(args.get("into_form", 0))
	forced = bool(args.get("forced", false))
	if pokemon == null or into == null:
		close()
		return
	var shown := get_node_or_null(background) as TextureRect
	if shown != null and args.get("background") is Texture2D:
		shown.texture = args["background"]
	var under := get_node_or_null(backdrop) as CanvasItem
	if under != null:
		under.visible = not args.get("background") is Texture2D
	var female := pokemon.gender == WgPokemon.Gender.FEMALE
	var after := (
		into.find_form(into_form) if into.find_form(into_form) != null else into.find_form(0)
	)
	_set_picture(old_picture, pokemon.picture(&"front"))
	_set_picture(
		new_picture, after.picture(&"front", pokemon.is_shiny(), female) if after != null else null
	)
	draw_at(0.0)


## Plays the evolution; true once it evolved, false if cancelled (said).
## Once only.
func run() -> bool:
	if _ran or is_closed() or pokemon == null:
		return false
	_ran = true
	var values := {"pokemon": _label(pokemon.display_name()), "species": _label(into.name)}
	if audio != null:
		audio.memorize()
		audio.play(&"evolve")
		audio.cry(pokemon.species, pokemon.form)
	if dialogue != null:
		await dialogue.say(evolving_text, {"values": values, "hold": true})
	clock = 0.0
	var evolved: bool = await ended
	if not evolved:
		draw_at(0.0, false)
		if dialogue != null:
			await dialogue.say(stopped_text, {"values": values})
		return false
	if audio != null:
		audio.play(&"evolved")
		audio.cry(into.id, into_form)
	if dialogue != null:
		await dialogue.say(evolved_text, {"values": values})
	return true


## Draws the animation `seconds` in (`glowing` false: as it opened).
func draw_at(seconds: float, glowing := true) -> void:
	var old_shown := get_node_or_null(old_picture) as CanvasItem
	var new_shown := get_node_or_null(new_picture) as CanvasItem
	var glow := get_node_or_null(light) as CanvasItem
	var old_white := 0.0
	var old_alpha := 1.0
	var new_white := 1.0
	var bright := 0.0
	if not glowing:
		pass
	elif seconds < WHITEN:
		old_white = seconds / WHITEN
		bright = old_white * LIGHT
	elif seconds < WHITEN + ALTERNATE:
		old_white = 1.0
		old_alpha = (cos((seconds - WHITEN) * TAU / ALTERNATION) + 1.0) / 2.0
		bright = LIGHT
	else:
		old_alpha = 0.0
		new_white = maxf(1.0 - (seconds - WHITEN - ALTERNATE) / SHOW, 0.0)
		bright = new_white * LIGHT
	if old_shown != null:
		old_shown.modulate.a = old_alpha
		_white(old_shown, old_white)
	if new_shown != null:
		new_shown.modulate.a = 1.0 - old_alpha
		_white(new_shown, new_white)
	if glow != null:
		glow.modulate.a = bright


func _process(delta: float) -> void:
	if clock < 0.0:
		return
	clock += delta
	draw_at(clock)
	if clock >= WHITEN + ALTERNATE + SHOW:
		clock = -1.0
		ended.emit(true)


func _on_input(event: InputEvent) -> bool:
	var cancelled := (
		dialogue.is_action(event, "cancel")
		if dialogue != null
		else event.is_action_pressed(&"ui_cancel")
	)
	if cancelled and not forced and clock >= 0.0 and clock < WHITEN + ALTERNATE:
		clock = -1.0
		ended.emit(false)
	return true


## The right button is cancel; the wheel the arrows, which do nothing.
func _takes_pointer_keys() -> bool:
	return true


## The music before comes back.
func _on_close() -> void:
	if _ran and audio != null:
		audio.restore()


func _set_picture(path: NodePath, texture: Texture2D) -> void:
	var shown := get_node_or_null(path) as TextureRect
	if shown != null:
		shown.texture = texture


static func _white(item: CanvasItem, value: float) -> void:
	var shaded := item.material as ShaderMaterial
	if shaded != null:
		shaded.set_shader_parameter(&"white", value)


func _label(text: String) -> String:
	return texts.label(text) if texts != null else text
