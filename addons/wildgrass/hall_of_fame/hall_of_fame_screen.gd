## The Hall of Fame's scene (feature 49), the reference's three phases on
## a black background, for one entry:
## 1. the team, each Pokémon after the other: its back crossing the
##    screen, a window of welcome at the top and one of its name and level
##    at the bottom, its first type's background fading in with an echo
##    drifting behind (none for `no_echo`), its front sliding in to a
##    sound, then its cry, its silhouette in its type's colour behind it
##    and six stars twinkling; then everything leaves;
## 2. the Nuzlocke mode's graveyard: the engine's own screen `graveyard`,
##    opened over this one, which closes by itself (at once with the mode
##    off or nobody buried); this one waits, hidden;
## 3. the champion: a ball turning, the trainer dropping in, the window of
##    the champion's words from the top and the trainer's (name, id, play
##    time) from the bottom, their words fading in one by one, then each
##    Pokémon flying in to its place; then twenty stars twinkle at random
##    places until confirm or cancel stops the music and closes it.
## Keys wait until then. Its places are the reference's on 320 × 240, its
## times the reference's; it is drawn by `draw_at()` and
## `draw_champion_at()` from the time alone.
##
## Opened by `WgHallOfFameService.enter()`, or
## `Wildgrass.screens.open(&"hall_of_fame", {entry, music, keep_music})`:
## no entry, the last one; none, it closes at once. The engine's scene
## draws no picture of its own: the type's colour fills its background,
## plain panels are its windows, and the stars, the ball and the trainer
## are the exports a game sets (the trainer: the look's `card` picture
## when none). A look overrides `_type_picture()`, `_type_tint()`,
## `_silhouette_color()`, `_show_pokemon()` and `_trainer_picture()`.
class_name WgHallOfFameScreen
extends WgScreen

const _Silhouette := preload("res://addons/wildgrass/hall_of_fame/silhouette.gdshader")

## The team's phase, in seconds: the music alone first, then each
## Pokémon's, its spans (start, end) from its own start.
const TEAM_WAIT := 2.0
const EACH := 5.85
const BACK_PASS := Vector2(0.0, 0.5)
const WELCOME_IN := Vector2(0.5, 0.7)
const NAME_IN := Vector2(0.7, 0.9)
const FRONT_IN := Vector2(0.9, 1.1)
const TYPE_FULL := Vector2(0.9, 1.4)
const SOUND_AT := 0.9
const CRY_AT := 1.4
const SILHOUETTE_IN := Vector2(1.4, 2.4)
const ECHO_DRIFT := Vector2(1.4, 2.9)
const ECHO_OUT := Vector2(2.9, 3.4)
const TYPE_OUT := Vector2(4.4, 4.9)
const FRONT_OUT := Vector2(4.9, 5.1)
const SILHOUETTE_OUT := Vector2(4.9, 5.15)
const NAME_OUT := Vector2(5.15, 5.35)
const WELCOME_OUT := Vector2(5.35, 5.55)
## The type's background at half first, as the reference's 127 of 255.
const HALF := 127.0 / 255.0
## A Pokémon's stars: each starts this long after the one before, from its
## cry, and shows each frame this long, 1 to 5 then back to 1, then hides.
const STAR_GAP := 1.0 / 6.0
const STAR_FRAME := 1.0 / 30.0
## The champion's phase, in seconds from its start.
const BALL_IN := Vector2(0.0, 0.1)
const TRAINER_IN := Vector2(0.1, 0.6)
const CHAMPION_IN := Vector2(0.6, 1.1)
const INFO_IN := Vector2(1.2, 1.7)
## The four words (the champion's, the name, the id, the play time) fade
## in one after the other.
const WORDS_AT := 2.2
const WORD_FADE := 0.1
const WORD_GAP := 0.4
## Then each Pokémon flies to its place, the first two slower, each then
## resting.
const TEAM_AT := 3.8
const FLIGHTS: Array[float] = [0.4, 0.4, 0.35, 0.35, 0.3, 0.3]
const FLIGHT_REST := 0.5
## The ball turns a degree a frame.
const BALL_TURN := 60.0
## The twenty stars at the end: each starts this long after the one
## before, shows each frame this long, and comes back elsewhere.
const END_STARS := 20
const END_STAR_GAP := 1.0 / 6.0
const END_STAR_FRAME := 1.0 / 12.0

## A plain white picture the engine's scene tints with a type's colour.
static var _plain: ImageTexture

@export_group("Places")
## The feet of the Pokémon of the team's phase.
@export var foot_y := 220.0
## The x (from, to) of the back crossing, of the front, of the silhouette;
## the front and the silhouette leave to the front's from.
@export var back_x := Vector2(368, -48)
@export var front_x := Vector2(-48, 78)
@export var silhouette_x := Vector2(-96, 88)
## The windows' top left out of the screen: the welcome slides its width
## right, the name its width left.
@export var welcome_place := Vector2(-184, 20)
@export var name_place := Vector2(320, 200)
## How far the echo drifts left, then while it fades.
@export var echo_drift := Vector2(15, 5)
## The stars' corner, and each star's place in it.
@export var stars_place := Vector2(25, 125)
@export var star_places: Array[Vector2] = [
	Vector2(67, 20),
	Vector2(16, 32),
	Vector2(90, 90),
	Vector2(40, 54),
	Vector2(65, 48),
	Vector2(30, 90)
]
## The ball's centre.
@export var ball_center := Vector2.ZERO
## The trainer's top left before it drops, and its y after.
@export var trainer_place := Vector2(112, -96)
@export var trainer_y := 102.0
## The champion's window's top left before, and its y after.
@export var champion_place := Vector2(10, -28)
@export var champion_y := 10.0
## The trainer's window's top left before, and its y after.
@export var info_place := Vector2(10, 240)
@export var info_y := 202.0
## Each Pokémon's feet at the end: its x, and its row's y (two a row).
@export var team_xs: Array[float] = [99, 221, 69, 251, 38, 282]
@export var team_ys: Array[float] = [180, 150, 120]
## The x each Pokémon flies from, left and right, as the reference's.
@export var team_sides := Vector2(-48, 368)
## The size the end stars twinkle over.
@export var star_field := Vector2(320, 240)
## The types whose background has no echo, as the reference's Flying.
@export var no_echo: Array[StringName] = [&"flying"]

@export_group("Pictures")
## The stars' sheet: six frames side by side, the first blank.
@export var star_sheet: Texture2D
@export var ball_picture: Texture2D
## The trainer's; none: the look's `card` picture.
@export var trainer_picture: Texture2D

@export_group("Nodes")
@export var type_echo: NodePath = ^"TypeEcho"
@export var type_front: NodePath = ^"TypeFront"
@export var silhouette: NodePath = ^"Silhouette"
@export var back: NodePath = ^"Back"
@export var front: NodePath = ^"Front"
@export var welcome_box: NodePath = ^"WelcomeBox"
@export var welcome_label: NodePath = ^"WelcomeBox/Text"
@export var name_box: NodePath = ^"NameBox"
@export var name_label: NodePath = ^"NameBox/Name"
@export var level_label: NodePath = ^"NameBox/Level"
## Where the stars go, made as it opens.
@export var stars: NodePath = ^"Stars"
@export var ball: NodePath = ^"Ball"
## Where the team of the champion's phase goes, made as it opens.
@export var team: NodePath = ^"Team"
@export var trainer: NodePath = ^"Trainer"
@export var champion_box: NodePath = ^"ChampionBox"
@export var champion_label: NodePath = ^"ChampionBox/Text"
@export var info_box: NodePath = ^"InfoBox"
@export var info_name_label: NodePath = ^"InfoBox/Name"
@export var info_id_label: NodePath = ^"InfoBox/Id"
@export var info_time_label: NodePath = ^"InfoBox/Time"
@export var end_stars: NodePath = ^"EndStars"

@export_group("Texts")
@export var welcome_text := "wg.hall_of_fame.welcome"
@export var champion_text := "wg.hall_of_fame.champion"
## The champion's words when the girl was played.
@export var champion_girl_text := "wg.hall_of_fame.champion_girl"
## Before the level, as the reference's "Lv." of the summary.
@export var level_text := "wg.summary.level"
## The id, as the trainer card's: `{id}` its five digits.
@export var id_text := "wg.card.id"

## The entry shown.
var entry: WgHallOfFameEntry
## `team`, `graveyard`, `champion`.
var phase: StringName = &""
## Seconds into the phase; -1 before it opens.
var clock := -1.0
## Seeds the end stars' places; drawn as it opens, a test gives its own.
var star_seed := 0

## The Pokémon of the team's phase shown now; -1 none.
var _shown := -1
var _stars: Array[Sprite2D] = []
var _end_stars: Array[Sprite2D] = []
var _team: Array[Sprite2D] = []
var _star_random := RandomNumberGenerator.new()


func _on_open(args: Dictionary) -> void:
	# The graveyard opened over it goes at once: a look's graveyard
	# crossfades only when alone.
	crossfade_back = 0.0
	var service: WgHallOfFameService = services.hall_of_fame if services != null else null
	entry = args.get("entry") as WgHallOfFameEntry
	if entry == null and service != null:
		entry = service.last()
	if entry == null:
		close()
		return
	star_seed = randi()
	_play_music(args)
	_build()
	phase = &"team"
	clock = 0.0
	draw_at(0.0)


func _process(delta: float) -> void:
	advance(delta)


## Moves it on by `delta` seconds: drawn, its sounds played, the graveyard
## opened at the end of the team's phase. Nothing while the graveyard is
## open.
func advance(delta: float) -> void:
	if clock < 0.0 or is_closed() or phase == &"graveyard":
		return
	var before := clock
	clock += delta
	if phase == &"champion":
		draw_champion_at(clock)
		return
	_sound_between(before, clock)
	if clock < team_length():
		draw_at(clock)
		return
	draw_at(team_length())
	_open_graveyard()


## How long the team's phase lasts, in seconds.
func team_length() -> float:
	return TEAM_WAIT + entry.team.size() * EACH


## How long the champion's phase lasts until keys are taken, in seconds.
func champion_length() -> float:
	var length := TEAM_AT
	for index in mini(entry.team.size(), FLIGHTS.size()):
		length += FLIGHTS[index] + FLIGHT_REST
	return length


## True once all is shown: confirm or cancel closes it.
func is_done() -> bool:
	return phase == &"champion" and clock >= champion_length()


## Which Pokémon the team's phase shows `seconds` in.
func shown_at(seconds: float) -> int:
	var index := floori((seconds - TEAM_WAIT) / EACH)
	return clampi(index, 0, entry.team.size() - 1)


## Draws the team's phase `seconds` in.
func draw_at(seconds: float) -> void:
	if entry.team.is_empty():
		return
	var index := shown_at(seconds)
	if index != _shown:
		_shown = index
		_show_pokemon(index)
	var at := seconds - TEAM_WAIT - index * EACH
	var pokemon := entry.team[index]
	_node(back).position = Vector2(lerpf(back_x.x, back_x.y, _part(at, BACK_PASS)), foot_y)
	var leaving := _part(at, FRONT_OUT)
	var front_now := lerpf(front_x.x, front_x.y, _part(at, FRONT_IN))
	_node(front).position = Vector2(lerpf(front_now, front_x.x, leaving), foot_y)
	var shadow := lerpf(silhouette_x.x, silhouette_x.y, _part(at, SILHOUETTE_IN))
	shadow = lerpf(shadow, front_x.x, _part(at, SILHOUETTE_OUT))
	_node(silhouette).position = Vector2(shadow, foot_y)
	var welcome := _control(welcome_box)
	var welcome_width := welcome.size.x
	welcome.position = Vector2(
		int(welcome_place.x + welcome_width * (_part(at, WELCOME_IN) - _part(at, WELCOME_OUT))),
		welcome_place.y
	)
	var named := _control(name_box)
	named.position = Vector2(
		int(name_place.x - named.size.x * (_part(at, NAME_IN) - _part(at, NAME_OUT))), name_place.y
	)
	var full := HALF * _part(at, NAME_IN) + (1.0 - HALF) * _part(at, TYPE_FULL)
	_control(type_front).modulate.a = full * (1.0 - _part(at, TYPE_OUT))
	var echo := _control(type_echo)
	var echoes := not first_type(pokemon) in no_echo
	echo.modulate.a = HALF * _part(at, NAME_IN) * (1.0 - _part(at, ECHO_OUT)) if echoes else 0.0
	echo.position.x = -echo_drift.x * _part(at, ECHO_DRIFT) - echo_drift.y * _part(at, ECHO_OUT)
	for star in _stars.size():
		_twinkle(_stars[star], at - CRY_AT - star * STAR_GAP, STAR_FRAME, false)


## Draws the champion's phase `seconds` in.
func draw_champion_at(seconds: float) -> void:
	var turning := _node(ball)
	turning.modulate.a = _part(seconds, BALL_IN)
	turning.rotation = deg_to_rad(fmod(maxf(seconds - BALL_IN.y, 0.0) * BALL_TURN, 360.0))
	_node(trainer).position = Vector2(
		trainer_place.x, lerpf(trainer_place.y, trainer_y, _part(seconds, TRAINER_IN))
	)
	_control(champion_box).position = Vector2(
		champion_place.x, int(lerpf(champion_place.y, champion_y, _part(seconds, CHAMPION_IN)))
	)
	_control(info_box).position = Vector2(
		info_place.x, int(lerpf(info_place.y, info_y, _part(seconds, INFO_IN)))
	)
	var words: Array[NodePath] = [champion_label, info_name_label, info_id_label, info_time_label]
	for index in words.size():
		var shown := WORDS_AT + index * WORD_GAP
		_control(words[index]).modulate.a = _part(seconds, Vector2(shown, shown + WORD_FADE))
	var start := TEAM_AT
	for index in _team.size():
		var flight := FLIGHTS[index]
		var going := _part(seconds, Vector2(start, start + flight))
		_team[index].position = from_place(index).lerp(team_place(index), going)
		start += flight + FLIGHT_REST
	var after := seconds - champion_length()
	for star in _end_stars.size():
		var star_at := after - star * END_STAR_GAP
		if _twinkle(_end_stars[star], star_at, END_STAR_FRAME, true):
			_end_stars[star].position = end_star_place(star, floori(star_at / END_STAR_FRAME) / 10)


## Where Pokémon `index` of the team flies from: as the reference's, its
## places made in the reverse order, a side each in turn.
func from_place(index: int) -> Vector2:
	var made := entry.team.size() - 1 - index
	return Vector2(team_sides.x if made % 2 == 0 else team_sides.y, team_ys[made / 2])


## Where Pokémon `index` of the team ends, its feet.
func team_place(index: int) -> Vector2:
	return Vector2(team_xs[index], team_ys[index / 2])


## Where end star `star` twinkles its `turn`-th time: a place drawn from
## the seed, the same each time asked.
func end_star_place(star: int, turn: int) -> Vector2:
	_star_random.seed = hash([star_seed, star, turn])
	return Vector2(
		_star_random.randi_range(0, int(star_field.x) - 1),
		_star_random.randi_range(0, int(star_field.y) - 1)
	)


## The first type of `pokemon`; "" if none.
func first_type(pokemon: WgPokemon) -> StringName:
	var form := pokemon.form_data()
	return form.types[0] if form != null and not form.types.is_empty() else &""


## The name the team's window gives `pokemon`.
func name_of(pokemon: WgPokemon) -> String:
	return _label(pokemon.display_name())


## The level the team's window gives `pokemon`.
func level_of(pokemon: WgPokemon) -> String:
	return "%s %d" % [_label(level_text), pokemon.level]


## The key of the champion's words: `champion_girl_text` if the girl was
## played, else `champion_text`.
func champion_words() -> String:
	return champion_girl_text if entry.girl else champion_text


## The id the trainer's window says.
func id_words() -> String:
	var texts: WgTextsService = services.texts if services != null else null
	var digits := "%05d" % entry.trainer_id
	return texts.label(id_text, {"id": digits}) if texts != null else digits


## The play time the trainer's window says, `HH:MM`.
func time_words() -> String:
	return "%02d:%02d" % [entry.seconds / 3600, (entry.seconds / 60) % 60]


func _takes_pointer_keys() -> bool:
	return true


func _on_input(event: InputEvent) -> bool:
	if not is_done() or services == null or services.dialogue == null:
		return true
	if (
		services.dialogue.is_action(event, "confirm")
		or services.dialogue.is_action(event, "cancel")
	):
		if services.audio != null:
			services.audio.stop_music()
		close()
	return true


## Pokémon `index` comes on in the team's phase: its pictures, its type's
## background and colour, its words. A look draws its windows here too.
func _show_pokemon(index: int) -> void:
	var pokemon := entry.team[index]
	var type_id := first_type(pokemon)
	var form := pokemon.form_data()
	var lift := form.front_offset_y if form != null else 0
	_set_picture(_node(front), pokemon.picture(&"front"), lift)
	_set_picture(_node(silhouette), pokemon.picture(&"front"), lift)
	_set_picture(_node(back), pokemon.picture(&"back"), 0)
	var fill := _node(silhouette).material as ShaderMaterial
	if fill != null:
		fill.set_shader_parameter(&"fill", _silhouette_color(type_id))
	for layer: NodePath in [type_front, type_echo]:
		var shown := get_node(layer) as TextureRect
		shown.texture = _type_picture(type_id)
		shown.self_modulate = _type_tint(type_id)
	_write(name_label, name_of(pokemon))
	_write(level_label, level_of(pokemon))


## The background of type `type_id`: the engine's, a plain picture tinted
## by `_type_tint()`.
func _type_picture(_type_id: StringName) -> Texture2D:
	if _plain == null:
		var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_plain = ImageTexture.create_from_image(image)
	return _plain


## The tint of type `type_id`'s background: the engine's, its colour.
func _type_tint(type_id: StringName) -> Color:
	return _type_color(type_id)


## The colour of a Pokémon's silhouette, of first type `type_id`.
func _silhouette_color(type_id: StringName) -> Color:
	return _type_color(type_id)


## The trainer's picture: `trainer_picture`, else the look's `card` one.
func _trainer_picture() -> Texture2D:
	if trainer_picture != null:
		return trainer_picture
	var looks: WgPlayerLookService = services.player_look if services != null else null
	return looks.card_picture() if looks != null else null


func _type_color(type_id: StringName) -> Color:
	var types: WgTypesService = services.types if services != null else null
	return types.find(type_id).color if types != null and types.has(type_id) else Color.WHITE


func _play_music(args: Dictionary) -> void:
	if services == null or services.audio == null or bool(args.get("keep_music", false)):
		return
	var music := StringName(str(args.get("music", "")))
	if music.is_empty():
		services.audio.play(&"hall_of_fame")
	else:
		services.audio.play_music(music)


## The effect and the cry of each Pokémon whose time falls after `before`,
## up to `now`; an egg has no cry.
func _sound_between(before: float, now: float) -> void:
	if services == null or services.audio == null:
		return
	for index in entry.team.size():
		var start := TEAM_WAIT + index * EACH
		if before < start + SOUND_AT and start + SOUND_AT <= now:
			services.audio.play(&"hall_of_fame_sound")
		var pokemon := entry.team[index]
		if before < start + CRY_AT and start + CRY_AT <= now and not pokemon.is_egg():
			services.audio.cry(pokemon.species, pokemon.form)


## The graveyard over this one, hidden meanwhile; then the champion.
func _open_graveyard() -> void:
	phase = &"graveyard"
	var screens: WgScreensService = services.screens if services != null else null
	hide()
	var graveyard := screens.open(&"graveyard") if screens != null else null
	if graveyard != null and not graveyard.is_closed():
		graveyard.closed.connect(_begin_champion, CONNECT_ONE_SHOT)
		return
	_begin_champion()


func _begin_champion() -> void:
	show()
	phase = &"champion"
	clock = 0.0
	draw_champion_at(0.0)


## Everything the three phases show, out of the screen.
func _build() -> void:
	_stars = _sprites(stars, star_places.size())
	for index in _stars.size():
		_stars[index].position = star_places[index]
	(get_node(stars) as Node2D).position = stars_place
	_end_stars = _sprites(end_stars, END_STARS)
	var turning := _node(ball)
	turning.texture = ball_picture
	turning.position = ball_center
	turning.modulate.a = 0.0
	var dropping := _node(trainer)
	dropping.centered = false
	dropping.texture = _trainer_picture()
	_team = _sprites(team, entry.team.size())
	for index in _team.size():
		var pokemon := entry.team[index]
		var form := pokemon.form_data()
		_set_picture(_team[index], pokemon.picture(&"front"), form.front_offset_y if form else 0)
	var fill := ShaderMaterial.new()
	fill.shader = _Silhouette
	_node(silhouette).material = fill
	_write(welcome_label, _label(welcome_text))
	_write(champion_label, _label(champion_words()))
	_write(info_name_label, entry.trainer_name)
	_write(info_id_label, id_words())
	_write(info_time_label, time_words())
	for words: NodePath in [champion_label, info_name_label, info_id_label, info_time_label]:
		_control(words).modulate.a = 0.0
	_control(type_front).modulate.a = 0.0
	_control(type_echo).modulate.a = 0.0
	draw_champion_at(0.0)


## `count` sprites of the stars' sheet in `holder`, hidden.
func _sprites(holder: NodePath, count: int) -> Array[Sprite2D]:
	var made: Array[Sprite2D] = []
	var parent := get_node(holder)
	for child: Node in parent.get_children():
		child.queue_free()
	for index in count:
		var sprite := Sprite2D.new()
		if holder != team:
			sprite.texture = star_sheet
			sprite.hframes = 6
			sprite.centered = false
			sprite.visible = false
		parent.add_child(sprite)
		made.append(sprite)
	return made


## Shows a star `at` seconds into its twinkle, a frame each `frame`
## seconds, 1 to 5 then back to 1, then hidden; again and again if
## `again`. True while it shows.
static func _twinkle(star: Sprite2D, at: float, frame: float, again: bool) -> bool:
	var step := floori(at / frame) + 1 if at >= 0.0 else 0
	if again and step > 0:
		step = (step - 1) % 10 + 1
	star.visible = step >= 1 and step <= 9
	if star.visible:
		star.frame = step if step <= 5 else 10 - step
	return star.visible


## `texture` on `sprite`, its bottom's middle on its place, `lift` higher.
static func _set_picture(sprite: Sprite2D, texture: Texture2D, lift: int) -> void:
	sprite.texture = texture
	sprite.centered = false
	var size := texture.get_size() if texture != null else Vector2.ZERO
	sprite.offset = Vector2(-size.x / 2.0, -size.y - lift)


## `part` of the span `span` (start, end), from 0 to 1.
static func _part(at: float, span: Vector2) -> float:
	var whole := span.y - span.x
	if whole <= 0.0:
		return 1.0 if at >= span.x else 0.0
	return clampf((at - span.x) / whole, 0.0, 1.0)


func _label(text: String) -> String:
	var texts: WgTextsService = services.texts if services != null else null
	return texts.label(text) if texts != null else text


func _node(path: NodePath) -> Sprite2D:
	return get_node(path) as Sprite2D


func _control(path: NodePath) -> Control:
	return get_node(path) as Control


func _write(path: NodePath, text: String) -> void:
	var written := get_node_or_null(path) as Label
	if written != null:
		written.text = text
