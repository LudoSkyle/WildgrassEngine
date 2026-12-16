## An egg hatching, as the reference shows it: "Oh?" written and left over
## the egg's front picture; the egg rocks (`ROCK` seconds, the `egg_move`
## sound at each swing), glows orange (`GLOW`), the screen growing warmer;
## a white flash and the Pokémon shows, white, its white going (`FADE`);
## then the `evolved` music, "{pokemon} hatched from the Egg!" and whether
## to give it a nickname, on the `naming` screen. The `evolve` music plays
## from the start; the music before comes back as it closes. The engine's
## scene over the map; a game points `wildgrass/screens/hatching` to its
## own.
##
## `Wildgrass.screens.open(&"hatching", {pokemon})`: the Pokémon hatched;
## `background`, a texture; the services (`dialogue`, `texts`, `audio`,
## `screens`; the engine's). `run()` plays it; it stays open until closed.
class_name WgHatchingScreen
extends WgScreen

## The animation ended.
signal ended

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")

## The steps, in seconds: the reference's frames at 60 a second. The egg
## rocks from 0 to `ROCK`, glows from `GLOW_START` to `GLOW_END`, the
## screen warms from `WARM_START` to `WARM_END`; at `GLOW_END` the flash
## (`FLASH` long) and the Pokémon, whose white goes from `FADE_START` to
## `END`.
const ROCK := 3.0
const GLOW_START := 181.0 / 60.0
const GLOW_END := 361.0 / 60.0
const WARM_START := 211.0 / 60.0
const WARM_END := 331.0 / 60.0
const SWITCH := 362.0 / 60.0
const FLASH := 20.0 / 60.0
const FADE_START := 392.0 / 60.0
const END := 432.0 / 60.0
## The egg's swing: its most, in degrees; one swing, from still to still,
## in seconds; the power that keeps it still between swings.
const ROCK_ANGLE := 10.0
const SWING := 1.0
const SWING_POWER := 17
## The `egg_move` sound, each swing at its height.
const SOUNDS: Array[float] = [0.5, 1.5, 2.5]
## The Pokémon's white as it shows.
const POKEMON_WHITE := 230.0 / 255.0

@export var oh_text := "wg.hatching.oh"
@export var hatched_text := "wg.hatching.hatched"
@export var nickname_text := "wg.hatching.nickname"
@export var naming_text := "wg.naming.nickname"
@export var nickname_letters := 12

@export_group("Nodes")
@export var background: NodePath = ^"Background"
## The egg and the Pokémon, each a `TextureRect` whose material has a
## `white` parameter (`evolution_white.gdshader`); the egg's `glow` its
## orange.
@export var egg_picture: NodePath = ^"Egg"
@export var pokemon_picture: NodePath = ^"Pokemon"
## Over all, warmer as the egg glows (`modulate.a`, 0 to 1).
@export var warmth: NodePath = ^"Warmth"
## Over all, white, the flash.
@export var flash: NodePath = ^"Flash"

var texts: _Texts
var dialogue: _Dialogue
## The audio service (`Wildgrass.audio`): any object answering it.
var audio: WgAudioService
var pokemon: WgPokemon
## Seconds into the animation; -1 before it runs and once it ended.
var clock := -1.0

var _ran := false
var _sounded := 0


func _on_open(args: Dictionary) -> void:
	texts = services.texts
	dialogue = services.dialogue
	audio = services.audio
	pokemon = args.get("pokemon")
	if pokemon == null:
		close()
		return
	var shown := get_node_or_null(background) as TextureRect
	if shown != null and args.get("background") is Texture2D:
		shown.texture = args["background"]
	_set_picture(egg_picture, egg_of(pokemon))
	_set_picture(pokemon_picture, pokemon.picture(&"front"))
	draw_at(0.0)


## The picture of `hatched` as the egg it was: its form's egg, else the
## game's.
static func egg_of(hatched: WgPokemon) -> Texture2D:
	var form := hatched.form_data()
	var found: Texture2D = form.picture(&"egg_front") if form != null else null
	if found == null and hatched.maker != null:
		found = hatched.maker.egg_picture(&"front")
	return found


## Plays the hatching, its nickname asked. Once only.
func run() -> void:
	if _ran or is_closed() or pokemon == null:
		return
	_ran = true
	var values := {"pokemon": _label(pokemon.display_name())}
	if audio != null:
		audio.memorize()
		audio.play(&"evolve")
	if dialogue != null:
		await dialogue.say(oh_text, {"values": values, "hold": true})
	clock = 0.0
	await ended
	if audio != null:
		audio.play(&"evolved")
	if dialogue != null:
		await dialogue.say(hatched_text, {"values": values})
		if await dialogue.confirm(nickname_text, {"values": values}):
			await _name(values["pokemon"])


## Draws the animation `seconds` in.
func draw_at(seconds: float) -> void:
	var egg := get_node_or_null(egg_picture) as Control
	var hatched := get_node_or_null(pokemon_picture) as CanvasItem
	var warm := get_node_or_null(warmth) as CanvasItem
	var white := get_node_or_null(flash) as CanvasItem
	var showing := seconds >= SWITCH
	if egg != null:
		egg.visible = not showing
		# It rocks on its base, as the reference's.
		var drawn := egg as TextureRect
		var tall := drawn.texture.get_height() if drawn != null and drawn.texture != null else 0
		egg.pivot_offset = egg.size / 2.0 + Vector2(0.0, tall / 2.0)
		var swing := sin(seconds * PI / SWING) if seconds <= ROCK else 0.0
		egg.rotation_degrees = ROCK_ANGLE * pow(swing, SWING_POWER)
		_shade(egg, &"glow", clampf((seconds - GLOW_START) / (GLOW_END - GLOW_START), 0.0, 1.0))
	if hatched != null:
		hatched.visible = showing
		var fading := clampf((seconds - FADE_START) / (END - FADE_START), 0.0, 1.0)
		_shade(hatched, &"white", POKEMON_WHITE * (1.0 - fading))
	if warm != null:
		var warming := clampf((seconds - WARM_START) / (WARM_END - WARM_START), 0.0, 1.0)
		warm.modulate.a = warming if not showing else 0.0
	if white != null:
		var flashing := 1.0 - (seconds - SWITCH) / FLASH
		white.modulate.a = clampf(flashing, 0.0, 1.0) if showing else 0.0


func _process(delta: float) -> void:
	if clock < 0.0:
		return
	clock += delta
	while _sounded < SOUNDS.size() and clock >= SOUNDS[_sounded]:
		_sounded += 1
		if audio != null:
			audio.play(&"egg_move")
	draw_at(minf(clock, END))
	if clock >= END:
		clock = -1.0
		ended.emit()


## Nothing is taken while it plays.
func _on_input(_event: InputEvent) -> bool:
	return true


## The music before comes back.
func _on_close() -> void:
	if _ran and audio != null:
		audio.restore()


func _name(called: String) -> void:
	var screens: WgScreensService = services.screens
	if screens == null or str(screens.scene_path(&"naming")).is_empty():
		return
	var phrase := texts.label(naming_text, {"pokemon": called}) if texts != null else naming_text
	var opened := screens.open(
		&"naming",
		{
			"max": nickname_letters,
			"name": called,
			"phrase": phrase,
			"icon": pokemon.picture(&"icon")
		}
	)
	var naming := opened as WgNamingScreen
	if naming == null:
		return
	if not naming.is_closed():
		await naming.closed
	if not naming.result.is_empty() and naming.result != called:
		pokemon.nickname = naming.result


func _set_picture(path: NodePath, texture: Texture2D) -> void:
	var shown := get_node_or_null(path) as TextureRect
	if shown != null:
		shown.texture = texture


static func _shade(item: CanvasItem, parameter: StringName, value: float) -> void:
	var shaded := item.material as ShaderMaterial
	if shaded != null:
		shaded.set_shader_parameter(parameter, value)


func _label(text: String) -> String:
	return texts.label(text) if texts != null else text
