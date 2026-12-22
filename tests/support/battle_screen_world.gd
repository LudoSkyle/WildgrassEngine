## A world for the battle screen's tests: the battle screen and its
## transition registered, every species pictured, the battles service
## linked to the world's services, the audio recorded, the player called
## Red; and a battle played on it from its transition to its end, pressing
## what the test gave, with what the screens said and showed.
extends "res://tests/support/battle_world.gd"

## The audio, what the battle asks of it recorded.
var fake_audio: FakeAudio
## What the battle screen said, in order.
var heard: Array[String] = []
## What `play` presses, in order, whenever a screen waits for the player.
var inputs: Array[String] = []
## What the dialogue box said over the battle, in order.
var boxed: Array[String] = []
## How many `level_up` screens showed.
var level_ups := 0
## The battle's line when a `level_up` screen showed, and how much of it.
var under_level_up := []
var picture: Texture2D
## Typed on the naming screen, then confirmed.
var nickname := ""
## How many Pokédex entries showed.
var entries := 0
## `run` stops there, the battle unended, once a screen of this script
## comes up with nothing left to press.
var stop_on: Script
## Called with the battle screen as it opens, before it says anything.
var opened := Callable()
## The suite the world is built for: `play` asserts and waits through it.
var _suite: GdUnitTestSuite


func _init(suite: GdUnitTestSuite) -> void:
	super(suite)
	_suite = suite
	screens.register(&"battle", "res://addons/wildgrass/battle/battle_screen.tscn")
	screens.register(&"battle_transition", "res://addons/wildgrass/battle/battle_transition.tscn")
	fake_audio = FakeAudio.new(paths, logger, config, species, root)
	picture = ImageTexture.create_from_image(Image.create(64, 48, false, Image.FORMAT_RGBA8))
	for each: WgSpecies in species.all():
		each.forms[0].pictures[&"front"] = picture
		each.forms[0].pictures[&"back"] = picture
	battles.party = party
	battles.audio = fake_audio
	battles.screens = screens
	battles.maker = pokemon
	battles.player = trainer
	battles.maps = maps
	battles.weather = weather
	battles.story = story
	battles.bag = bag
	battles.pokedex = pokedex
	battles.events = events
	battles.encounters = encounters
	battles.hooks = hooks
	# The screens play on the recorder too.
	services.audio = fake_audio
	party.audio = fake_audio
	trainer.name = "Red"


## Adds `members` to the party.
func add_party(members: Array) -> void:
	for member: WgPokemon in members:
		party.add(member)


## A wild battle of the party against `foe`, with no critical hit.
func wild(foe: WgPokemon) -> WgBattle:
	var made := battle(party.all(), [foe])
	made.config.critical_rates.assign([0])
	return made


## Presses `action` on the screens.
## `action` pressed; or the mouse: "point:<what>:<at>" moves over the menu's,
## the moves' or the targets' place, "click:<what>:<at>" clicks it,
## "key:<name>" presses a key, "tick" lets the battle go on 0.1 s, and
## "wheel_up", "wheel_down", "right_button" go as the engine sends them.
func press(action: String) -> void:
	if action == "tick":
		battle_screen().advance(0.1)
		return
	if action.begins_with("key:"):
		var key := InputEventKey.new()
		key.physical_keycode = OS.find_keycode_from_string(action.substr(4))
		key.pressed = true
		screens.handle_input(key)
		return
	if action.contains(":"):
		_mouse_on(action.split(":"))
		return
	var buttons := {
		"wheel_up": MOUSE_BUTTON_WHEEL_UP,
		"wheel_down": MOUSE_BUTTON_WHEEL_DOWN,
		"right_button": MOUSE_BUTTON_RIGHT
	}
	if buttons.has(action):
		var button := InputEventMouseButton.new()
		button.button_index = buttons[action]
		button.pressed = true
		screens.handle_pointer_key(button, dialogue.config().actions)
		return
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	screens.handle_input(event)


func _mouse_on(parts: PackedStringArray) -> void:
	var screen := battle_screen()
	var labels: Array[NodePath] = (
		screen.menu_labels
		if parts[1] == "menu"
		else (
			screen.move_labels
			if parts[1] == "moves"
			else WgBattleScreen._ScreenPlaces.grid_labels(screen)
		)
	)
	var event: InputEvent
	if parts[0] == "point":
		event = InputEventMouseMotion.new()
		(event as InputEventMouseMotion).relative = Vector2(1, 0)
	else:
		event = InputEventMouseButton.new()
		(event as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
		(event as InputEventMouseButton).pressed = true
	(screen.get_node(labels[int(parts[2])]) as Control).gui_input.emit(event)


## The battle screen open, if any.
func battle_screen() -> WgBattleScreen:
	var open := screens.stack().filter(func(each: WgScreen) -> bool: return each is WgBattleScreen)
	return open[0] if not open.is_empty() else null


## Plays `fought` from its transition to its end, 0.1 s a step, pressing
## `inputs` one by one whenever a screen waits for the player; its result.
func play(fought: WgBattle) -> StringName:
	return await run(func() -> StringName: return await battles.play(fought))


## Runs `starting`, which starts a battle and returns its result, as
## `play` plays one.
func run(starting: Callable) -> StringName:
	var ended := [false, &""]
	var playing := func() -> void:
		ended[1] = await starting.call()
		ended[0] = true
	playing.call()
	var connected := false
	for _step in 20000:
		if ended[0]:
			break
		var top := screens.top()
		if stop_on != null and is_instance_of(top, stop_on) and inputs.is_empty():
			return &""
		if top is WgBattleScreen and not connected:
			(top as WgBattleScreen).said.connect(func(text: String) -> void: heard.append(text))
			if opened.is_valid():
				opened.call(top)
			connected = true
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves", &"targets", &"stats"]
		):
			(
				_suite
				. assert_bool(inputs.is_empty())
				. override_failure_message("the battle waits, nothing left to press")
				. is_false()
			)
			if inputs.is_empty():
				break
			press(inputs.pop_front())
		elif top is WgBattleScreen and _prompted(top as WgBattleScreen):
			# A message waiting for the key: a line to come, or held.
			press("ui_accept")
			(top as WgBattleScreen).advance(0.1)
		elif top is WgBattleScreen:
			(top as WgBattleScreen).advance(0.1)
		elif top is WgBattleTransition:
			(top as WgBattleTransition).advance(0.1)
		elif dialogue.box != null and dialogue.box.visible and top == dialogue.box:
			# The box shows its choices a frame later.
			for _frame in 3:
				await _suite.await_idle_frame()
			var box := dialogue.box
			if box == null or screens.top() != box:
				continue
			box.set_process(false)
			box.advance(10.0)
			boxed.append(box.shown_text())
			# A line alone goes on at confirm.
			press(inputs.pop_front() if not inputs.is_empty() else "ui_accept")
		elif (top is WgPartyScreen or top is WgBagScreen) and not inputs.is_empty():
			press(inputs.pop_front())
		elif top is WgNamingScreen:
			# It starts with the Pokémon's name: erased first.
			for _letter in (top as WgNamingScreen).chars.size():
				(top as WgNamingScreen).remove_char()
			for letter in nickname:
				(top as WgNamingScreen).add_char(letter)
			(top as WgNamingScreen).confirm()
		elif top is WgPokedexEntryScreen:
			entries += 1
			press("ui_cancel")
		elif top is WgLevelUpScreen:
			level_ups += 1
			var line := battle_screen().get_node(battle_screen().message) as Label
			under_level_up.append([line.text, line.visible_characters])
			press("ui_accept")
		else:
			break
	_suite.assert_bool(ended[0]).override_failure_message("the battle did not end").is_true()
	return ended[1]


## True if `screen`'s message waits for the key alone.
static func _prompted(screen: WgBattleScreen) -> bool:
	return screen.phase == &"message" and screen.waits_confirm


## The audio service, what the battle asks of it recorded instead of played.
class FakeAudio:
	extends WgAudioService
	var played: Array = []
	## The form of each cry, in order.
	var cry_forms: Array[int] = []

	func memorize() -> void:
		played.append("memorize")

	func restore() -> void:
		played.append("restore")

	func play(role: StringName) -> void:
		played.append("play %s" % role)

	func play_music(sound_name: StringName, volume := 1.0, _pitch := 1.0) -> void:
		played.append("music %s %s" % [sound_name, volume])

	func play_over(role: StringName, sound_name := &"", volume := 1.0, pitch := 1.0) -> void:
		var how := "" if volume == 1.0 and pitch == 1.0 else " %s %s" % [volume, pitch]
		played.append("over %s %s%s" % [role, sound_name, how])

	func stop_effects() -> void:
		played.append("stop effects")

	func effect(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
		var how := "" if volume == 1.0 and pitch == 1.0 else " %s %s" % [volume, pitch]
		played.append("effect %s%s" % [sound_name, how])

	func cry(species: StringName, form := 0, _volume := 1.0, _force := false) -> bool:
		played.append("cry %s" % species)
		cry_forms.append(form)
		return true
