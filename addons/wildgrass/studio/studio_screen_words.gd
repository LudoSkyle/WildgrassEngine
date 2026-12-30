## Studio's words for events' scripts that open the engine's screens: the
## PC's (feature 37), a Pokédex page's, the world map's (feature 38), a move's teaching
## and a trade (feature 29), the quest book (feature 7), a photo of the map's
## (feature 21), the mining game's, the picture puzzle's, the casino's, the credits and the
## game written at once (feature 11).
## The script context extends it, through the moves' words, its own file being full. The
## Studio layer's; nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_player_words.gd"

const _StudioStorage := preload("res://addons/wildgrass/studio/studio_storage.gd")
const _StudioEnv := preload("res://addons/wildgrass/studio/studio_env.gd")
const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")
const _StudioMining := preload("res://addons/wildgrass/studio/studio_mining.gd")
const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

## The mining game's music in Studio's project, the reference's own.
const MINING_MUSIC := "audio/bgm/mining_game"
## The coin case, Studio's variable 41.
const COIN_CASE := &"variable_41"

## Where `take_screenshot` writes: the game's folder (`game_folder()`);
## set, that folder (a test's).
static var screenshot_folder := ""

## The PC's boxes as Studio's scripts see them (`$storage`).
var storage: _StudioStorage:
	get:
		return _StudioStorage.new(
			party.boxes if party != null else null, _events().texts, _events().followers
		)

## The player's place on the world map and a script's markers, as Studio's
## scripts set them (`$env`); null without zones.
var env: _StudioEnv:
	get:
		var zones: WgZonesService = _events().zones
		return _StudioEnv.new(zones, _events()) if zones != null else null

## The mining game's record and modes as Studio's scripts see them
## (`PFM.game_state.mining_game`); null without the mining game.
var mining: _StudioMining:
	get:
		var found: WgMiningService = _events().mining
		return _StudioMining.new(found) if found != null else null


## Turns the PC on (`start_pc`, `Wildgrass.pc.open()`): its boxes, or what
## the player picks when it asks; its sounds its own (`pc_on`, `pc_off`,
## Studio's `pcStart` and `pcShutdown`); waits until the player leaves it.
## Without screens, reported.
func start_pc() -> void:
	var pc: WgPcService = _events().pc
	if pc == null or pc.menu.screens == null:
		_unsupported("the PC's boxes (no screens)")
		return
	await pc.open()


func demarrer_pc() -> void:
	await start_pc()


## Opens the box screen alone, whatever else the PC has, as
## `GamePlay.open_pokemon_storage_system` does: only its closing sound
## (`pc_off`); waits until it closes.
func open_pokemon_storage_system() -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the PC's boxes (no screens)")
		return
	var screen := screens.open(&"boxes", {"start_sound": false})
	if screen != null and not screen.is_closed():
		await screen.closed


## Opens the world map in mode `view` (`world_map`, `carte_du_monde`) and
## waits until it closes, then two frames, as the reference. Mode `fly`, or
## a text of three letters, is Fly's (feature 42): a zone chosen, the
## player flies there (`WgFieldMoves.fly_to()`, common event 15). `id`, a
## world map's number in Studio, opens that one; -1 the player's. Without
## screens, reported.
func world_map(mode: Variant = &"view", id := -1) -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the world map (no screens)")
		return
	var flying: bool = str(mode).to_utf8_buffer().size() == 3 if mode is String else mode == &"fly"
	var args := {"mode": &"fly" if flying else &"view"}
	if id >= 0 and env != null:
		args["world_map"] = env.id_of(id)
	var screen := screens.open(&"world_map", args) as WgWorldMapScreen
	if screen != null and not screen.is_closed():
		await screen.closed
	var zone := screen.flown_to if screen != null else null
	if zone != null and party != null and party.field_moves != null:
		await party.field_moves.fly_to(zone)
	wait_after(2.0 / 60.0)


## Teaches `move` to the party's Pokémon `index_or_pokemon` (counted from
## the end below 0), or to a Pokémon given (`skill_learn`), as a level or a
## TM does: `WgPartyService.teach()`, its questions and the move teaching
## screen; then two frames, as the reference. True if learnt; a move it
## knows already, false, nothing said. No such Pokémon: logged, false.
func skill_learn(index_or_pokemon: Variant, move: StringName) -> bool:
	var seen := _StudioPokemon.engine_of(index_or_pokemon)
	if seen == null and index_or_pokemon is int and party != null:
		var index: int = index_or_pokemon
		seen = party.at(index + party.size() if index < 0 else index)
	if seen == null:
		_events().log.error(&"events", "skill_learn: no Pokémon %s" % str(index_or_pokemon))
		return false
	var learnt := await party.teach(seen, move)
	wait_after(2.0 / 60.0)
	return learnt


## Trades the party's Pokémon at `index` (counted from the end below 0) for
## `pokemon`, a Pokémon made by a script (`npc_trade_sequence`), as the
## reference: `WgPartyService.trade()`, the line said a key
## (`wg.party.traded`), then the evolution a trade makes, not to be
## cancelled. No Pokémon at `index`: nothing, logged.
func npc_trade_sequence(index: int, pokemon: Variant) -> void:
	var received := _StudioPokemon.engine_of(pokemon)
	var place := index + party.size() if index < 0 and party != null else index
	if party == null or party.at(place) == null or received == null:
		_events().log.error(&"events", "npc_trade_sequence: no Pokémon %d, or none to give" % index)
		return
	await party.trade(place, received)


## Writes a photo of the map as it shows (`take_screenshot`), as the
## reference means to: `WgScreenService.picture_of_map()`, `scale` times as
## large (a whole number, kept within 1 to 3; another, 1), as a PNG named
## `filename` in the game's folder; `%d` in it, the first number from 0 no
## file has. A folder it cannot write to: `user://` instead, logged where.
## Nothing to read (headless): logged, nothing written.
func take_screenshot(filename := "map_screenshot%d.png", scale: Variant = 1) -> void:
	var events := _events()
	var times: int = clampi(scale, 1, 3) if scale is int else 1
	var image: Image = null
	if events.screen != null:
		image = await events.screen.picture_of_map(times)
	if image == null:
		events.log.warn(&"events", "take_screenshot: no picture of the map to take")
		return
	var folder := (
		screenshot_folder
		if not screenshot_folder.is_empty()
		else game_folder(OS.get_executable_path(), OS.has_feature("editor"))
	)
	var path := _free_name(folder, filename)
	if image.save_png(path) != OK:
		path = _free_name(OS.get_user_data_dir(), filename)
		events.log.warn(
			&"events", "take_screenshot: %s not writable, written in %s" % [folder, path]
		)
		image.save_png(path)


## The game's folder: from the editor, the project's; exported, the
## executable's, on macOS the folder holding the app, not inside it.
static func game_folder(executable: String, from_editor: bool) -> String:
	if from_editor:
		return ProjectSettings.globalize_path("res://").trim_suffix("/")
	var folder := executable.get_base_dir()
	var bundle := folder.find(".app/Contents/MacOS")
	return folder.left(bundle).get_base_dir() if bundle >= 0 else folder


## `filename` in `folder`; `%d` in it, the first number from 0 no file has.
static func _free_name(folder: String, filename: String) -> String:
	if not filename.contains("%d"):
		return folder.path_join(filename)
	var number := 0
	while FileAccess.file_exists(folder.path_join(filename.replace("%d", str(number)))):
		number += 1
	return folder.path_join(filename.replace("%d", str(number)))


## `skill_learn`, by its French name.
func enseigner_capacite(index_or_pokemon: Variant, move: StringName) -> bool:
	return await skill_learn(index_or_pokemon, move)


## Opens the quest book (`quest_book`, `livre_quetes`, `quest_ui`) and
## waits until it closes, then two frames, as the reference. Without
## screens, reported.
func quest_book() -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the quest book (no screens)")
		return
	var screen := screens.open(&"quests", {})
	if screen != null and not screen.is_closed():
		await screen.closed
	wait_after(2.0 / 60.0)


func livre_quetes() -> void:
	await quest_book()


func quest_ui() -> void:
	await quest_book()


## `world_map`, by its French name.
func carte_du_monde(mode: Variant = &"view", id := -1) -> void:
	await world_map(mode, id)


## Offers a game of mining (`mining_game`), as the reference: without the
## Explorer Kit, the wall's words (a rock's, for an event whose name holds
## `miningrock`) and nothing more; with it, the question, and yes, a game
## (`WgMiningService.play()`) of `wanted` (none, a number of items, or
## their ids) to `music` (Studio's file in its music; the reference's: the
## sound `mining`), then two frames, and the event erased for good unless
## `options`' `delete_after` is false. `options` may come in `music`'s place.
func mining_game(wanted: Variant = null, music: Variant = MINING_MUSIC, options := {}) -> void:
	var settings: Dictionary = music if music is Dictionary else options
	var played := str(music).get_file() if music is String and music != MINING_MUSIC else ""
	var events := _events()
	if events.mining == null or events.dialogue == null:
		_unsupported("the mining game (no mining or dialogue)")
		return
	var rock := this != null and this.title.to_lower().contains("miningrock")
	if not has_item(&"explorer_kit"):
		await say("wg.mining.rock" if rock else "wg.mining.wall")
		wait_after(2.0 / 60.0)
		return
	var asked := "wg.mining.ask_rock" if rock else "wg.mining.ask_wall"
	if not await events.dialogue.confirm(asked, events.message_options()):
		return
	await events.mining.play(wanted, StringName(played))
	wait_after(2.0 / 60.0)
	if settings.get("delete_after", true):
		erase_forever()


## The ruins' picture puzzle `id`, as the reference's `puzzle_alpha`:
## switch `switch` off, the `picture_puzzle` screen opened with the look's
## interface picture `puzzle_ruines <id>`, and, the puzzle won, the switch
## on once it closes; then 2 frames' wait. Without screens, reported.
func puzzle_alpha(id := 1, switch := 97) -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the picture puzzle (no screens)")
		return
	set_flag(StringName("switch_%d" % switch), false)
	var look := _Look.config_of(screens.services.config if screens.services != null else null)
	var picture := _Look.picture(look, look.interface_folder, "puzzle_ruines %d" % id)
	var screen := screens.open(&"picture_puzzle", {"picture": picture})
	if screen == null:
		return
	if not screen.is_closed():
		await screen.closed
	if (screen as WgPicturePuzzleScreen).won:
		set_flag(StringName("switch_%d" % switch), true)
	wait_after(2.0 / 60.0)


## The casino's game `kind`, as the reference's `casino`: nothing while
## the coin case (variable 41) is empty; `slotmachine` opens the
## `slot_machine` screen on it, its reels turning `speed` pixels a frame,
## `voltorb_flip` the `voltorb_flip` screen; the script waits until it
## closes, then 2 frames. Another kind does nothing.
func casino(kind: Variant = &"voltorb_flip", speed := 2) -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the casino (no screens)")
		return
	if int(value(COIN_CASE)) <= 0:
		return
	var screen: WgScreen = null
	match str(kind):
		"slotmachine":
			screen = screens.open(&"slot_machine", {"coins": COIN_CASE, "speed": speed})
		"voltorb_flip":
			screen = screens.open(&"voltorb_flip", {"coins": COIN_CASE})
		_:
			return
	if screen != null and not screen.is_closed():
		await screen.closed
	wait_after(2.0 / 60.0)


## Rolls the credits, as the reference's
## `$scene.call_scene(<module>::CreditScene)`: opens the `credits` screen
## and waits until it closes; then, the reference's credits ending on its
## title, the list ends and the game goes back to its title once this script
## has ended (a `force_save` after it writes the game first). Without
## screens, reported.
func credits() -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the credits (no screens)")
		return
	var screen := screens.open(&"credits", {})
	if screen != null and not screen.is_closed():
		await screen.closed
	var run := _run()
	var title: WgTitleService = events.title
	if title == null:
		_unsupported("the title after the credits (no title)")
		return
	do_after(
		func() -> void:
			if run != null:
				run.finish()
			title.back()
	)


## Shows a species' Pokédex page alone (`show_pokemon`) and waits until
## it closes, then two frames, as the reference. `pokemon_id`: a Pokémon,
## its species, form and gender shown; else a species' symbol or national
## number, its form `form`. An unknown species is logged; without screens,
## reported.
func show_pokemon(pokemon_id: Variant, form := 0) -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the Pokédex's page (no screens)")
		return
	var args := {"species": &"", "form": form}
	var given := _StudioPokemon.engine_of(pokemon_id)
	if given != null:
		args = {
			"species": given.species,
			"form": given.form,
			"female": given.gender == WgPokemon.Gender.FEMALE
		}
	elif events.species != null:
		var found: WgSpecies = (
			events.species.of_number(pokemon_id)
			if pokemon_id is int
			else events.species.find(StringName(str(pokemon_id)))
		)
		args["species"] = found.id if found != null else &""
	if StringName(args["species"]).is_empty():
		events.log.error(&"events", "show_pokemon: no species '%s'" % pokemon_id)
		return
	var screen := screens.open(&"pokedex_entry", args)
	if screen != null and not screen.is_closed():
		await screen.closed
	wait_after(2.0 / 60.0)


## Writes the game at once, as the reference's `force_save`: no sound and
## no screen, in the slot played, else the first empty one, even with
## saving turned off; not while a battle is open (logged). Without saved
## games, reported.
func force_save() -> void:
	var save: WgSaveService = _events().save
	if save == null:
		_unsupported("writing the game (no saved games)")
		return
	save.write_quietly()


## `force_save`, by its French name.
func forcer_sauvegarde() -> void:
	force_save()
