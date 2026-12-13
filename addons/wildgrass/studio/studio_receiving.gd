## A Pokémon received as Studio's scripts give it (feature 33, step 11): its
## nickname asked on the naming screen (`add_rename_pokemon`), and the
## reference's `receive_pokemon_sequence`: its jingle, its words, the
## nickname asked until confirmed, the box it was sent to. Each takes the
## script's context. The Studio layer's.
extends RefCounted

## Studio's file of these words, and their lines: received, the nickname
## asked, confirmed, sent to a box.
const FILE := 8999
const RECEIVED := 15
const NICKNAME_ASKED := 16
const NICKNAME_CONFIRMED := 17
const STORED := 18
## Studio's jingle of a Pokémon received (its sound design's
## `receivedCreature`).
const JINGLE := &"received_creature"


## Asks `pokemon`'s nickname on the naming screen, `letters` at most, its
## name to start with; true if the screen was shown. A name confirmed other
## than its own is its nickname.
static func rename(context: WgScriptContext, pokemon: WgPokemon, letters := 12) -> bool:
	var events: WgEventsService = context._events()
	var screens: WgScreensService = events.walkers.screens if events.walkers != null else null
	if screens == null or str(screens.scene_path(&"naming")).is_empty():
		events.report_unsupported("the naming screen (a Pokémon's nickname)")
		return false
	var called := events.texts.label(pokemon.display_name())
	var screen := (
		screens.open(
			&"naming",
			{
				"max": letters,
				"name": called,
				"phrase": events.texts.label("wg.naming.nickname", {"pokemon": called}),
				"pokemon": pokemon
			}
		)
		as WgNamingScreen
	)
	if screen == null:
		return false
	if not screen.is_closed():
		await screen.closed
	if not screen.result.is_empty() and screen.result != called:
		pokemon.nickname = screen.result
	return true


## The reference's `receive_pokemon_sequence` once `pokemon` is added: its
## jingle, "{player} received {pokemon}!"; "Would you like to give your
## Pokémon a nickname?", yes the naming screen then "So, you've decided its
## nickname will be {nickname}?" unless unchanged, no taking the name back
## and asking again; sent to a box, "{nickname} was sent to {box}.".
static func sequence(context: WgScriptContext, pokemon: WgPokemon) -> void:
	var events: WgEventsService = context._events()
	var dialogue := events.dialogue
	if dialogue == null:
		events.report_unsupported("messages (no dialogue)")
		return
	if events.audio != null:
		events.audio.play(JINGLE)
	var texts := events.texts
	var options := events.message_options()
	var values := func() -> Dictionary:
		var name := str(texts.label(pokemon.display_name()))
		return {"pkname_0": name, "pknick_0": name}
	options["values"] = values.call()
	await dialogue.say(_line(texts, RECEIVED), options)
	var original := pokemon.nickname
	while await dialogue.ask(_line(texts, NICKNAME_ASKED), ["wg.yes", "wg.no"], options) == 0:
		if not await rename(context, pokemon):
			break
		if pokemon.nickname == original:
			break
		options["values"] = values.call()
		var confirmed: int = await dialogue.ask(
			_line(texts, NICKNAME_CONFIRMED), ["wg.yes", "wg.no"], options
		)
		if confirmed == 0:
			break
		pokemon.nickname = original
		options["values"] = values.call()
	var party: WgPartyService = events.party
	if party != null and not pokemon in party.all():
		options["values"]["boxname"] = _box_name(events, pokemon)
		await dialogue.say(_line(texts, STORED), options)


## Line `at` of Studio's file: its imported key, else Studio's own line.
static func _line(texts: WgTextsService, at: int) -> String:
	var key := "dialogs.%d.%d" % [FILE, at]
	return key if texts.translate(key) != key else "{text:%d:%d}" % [FILE, at]


## The name of the box holding `pokemon`, the boxes looked through in
## order; "" if none does.
static func _box_name(events: WgEventsService, pokemon: WgPokemon) -> String:
	var boxes: WgBoxesService = events.party.boxes if events.party != null else null
	if boxes == null:
		return ""
	for box in boxes.count():
		for slot in boxes.size():
			if boxes.at(box, slot) == pokemon:
				return boxes.name(box)
	return ""
