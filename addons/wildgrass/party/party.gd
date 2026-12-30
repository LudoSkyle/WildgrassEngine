# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## The player's party (feature 23): up to the `party` config's size of
## Pokémon, in order. A Pokémon added is bound to the game's data and
## recorded by the Pokédex; the party is kept by the save, each Pokémon as
## data.
class_name WgPartyService
extends RefCounted

## A Pokémon came, left, or moved.
signal changed

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")
const _Pokedex := preload("res://addons/wildgrass/pokedex/pokedex.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _EvolutionConditions := preload("res://addons/wildgrass/party/evolution_conditions.gd")
const _Entries := preload("res://addons/wildgrass/menu/entries.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log

## Whether a Pokémon evolves (feature 29): its conditions read the
## daytime, the weather, the maps and the story given to it.
var evolutions: _EvolutionConditions
## Opens the screens to choose (`choose`): the engine's screen registry.
var screens: WgScreensService
## Gets the index chosen (`choose`): the story.
var story: WgStoryService
## Asks for a file, read in a thread (`Wildgrass.data.fetch()`): the
## icons of a saved party and of a Pokémon added, read before they show.
## None: read as they show.
var fetch := Callable()
## Said when an item is used with no Pokémon in the party.
var no_pokemon_text := "wg.bag.no_pokemon"
## Said as a Pokémon grows a level (feature 29): `{pokemon}`, `{level}`.
var grew_text := "wg.party.grew"
## Said as experience given grows it a level: `{pokemon}`, `{level}`.
var grew_by_experience_text := "wg.party.grew_by_experience"
## Learning a move (feature 29): `{pokemon}`, `{move}`, `{old}`.
var learned_text := "wg.teach.learned"
var wants_text := "wg.teach.wants"
var which_text := "wg.teach.which"
var forget_text := "wg.teach.forget"
var forgot_text := "wg.teach.forgot"
var give_up_text := "wg.teach.give_up"
var did_not_text := "wg.teach.did_not"
## Said as a Pokémon is traded with someone's: `{given}`, `{received}`.
var traded_text := "wg.party.traded"
## What it says and plays as a Pokémon grows, evolves or learns, and the
## bag an item is used from: given by the engine.
var dialogue: WgDialogueService
var audio: WgAudioService
var texts: WgTextsService
var bag: WgBagService
## Where a Pokémon goes when the party is full (step 4 of feature 33).
var boxes: WgBoxesService
## Told of each egg taken in (`obtain_egg`, feature 7); none: not told.
var quests: WgQuestsService
## The moves the party screen uses by the engine's own work (feature 42),
## held weakly: they hold the party (the services hold them).
var field_moves: WgFieldMoves:
	get:
		return _field_moves_ref.get_ref() as WgFieldMoves if _field_moves_ref != null else null
	set(value):
		_field_moves_ref = weakref(value) if value != null else null
var _field_moves_ref: WeakRef

var _config: _ConfigRegistry
var _maker: _PokemonMaker
var _pokedex: _Pokedex
var _pokemon: Array[WgPokemon] = []
var _team: Array[WgPokemon] = []
## The eggs hatched whose screen has not played yet, in order.
var _hatched: Array[WgPokemon] = []
## The choices a game adds to the party screen's, made once asked.
var _choices: _Entries


func _init(
	logger: _Log,
	config_registry: _ConfigRegistry,
	maker: _PokemonMaker,
	pokedex: _Pokedex,
	hooks: _Hooks = null
) -> void:
	log = logger
	_config = config_registry
	_maker = maker
	_pokedex = pokedex
	evolutions = _EvolutionConditions.new(logger, hooks)


func config() -> WgPartyConfig:
	return _config.get_config(&"party") as WgPartyConfig


## Adds a choice to those the party screen opened from the pause menu offers
## on a Pokémon: `text` (a text key), `callable(pokemon: WgPokemon)` awaited
## once taken, shown while the story `condition` holds and `test(pokemon)`,
## if given, is true; before the engine's choice `before` (`summary`, `move`,
## `give`, `take`), else after them. An id taken again replaces that choice.
func add_choice(
	id: StringName,
	text: String,
	callable: Callable,
	condition := "",
	before: StringName = &"",
	test := Callable()
) -> void:
	_choice_entries().add(id, text, callable, condition, before, test)


func remove_choice(id: StringName) -> bool:
	return _choice_entries().remove(id)


## The choices added that show on `pokemon` now, in order: each {"id",
## "text", "callable", "before"}.
func choices(pokemon: WgPokemon) -> Array[Dictionary]:
	return _choice_entries().shown(pokemon)


func _choice_entries() -> _Entries:
	if _choices == null:
		_choices = _Entries.new(story)
	return _choices


## Opens the party screen to choose (feature 25) and returns the index of
## the Pokémon chosen, -1 if none; the config's `chosen_value` gets it too.
## `options`: `mode`, `choose` (one Pokémon, the default; `move`, the move it
## will be taught, notes who can learn it, `anyone` true: any can) or `team` (a
## team of `count`, 1 to 6, `excluded` species ids, given by
## `chosen_team()`; -1 returned), `fuse` (a Pokémon of species `base`
## fused with one of the `partners` species, `fuse()`; -1 returned) or
## `separate` (a Pokémon of species `base` separated, `separate()`; -1
## returned); `leave`, false: cancel does not close; `pokemon`, 1 to 6
## Pokémon shown in place of the party's (a box's, a trainer's), the index
## among them returned: with `choose`, `team`, and the screen's `use` and
## `give` of an `item`; refused, logged, with any other mode.
func choose(options := {}) -> int:
	_team.clear()
	var given := options.duplicate()
	if not given.has("mode"):
		given["mode"] = &"choose"
	var chosen := -1
	var opened: WgScreen = screens.open(&"party", given) if screens != null else null
	if opened != null:
		if not opened.is_closed():
			await opened.closed
		var screen := opened as WgPartyScreen
		if screen != null:
			_team.assign(screen.team)
			chosen = screen.chosen
	if story != null:
		story.set_value(StringName(config().chosen_value), chosen)
	return chosen


## Uses item `id` on a Pokémon chosen on the party screen's `use` mode;
## returns how many were used up, 0 if none (cancelled, no Pokémon).
func use_item(id: StringName) -> int:
	if is_empty():
		if dialogue != null:
			await dialogue.say(no_pokemon_text)
		return 0
	var given := {"mode": &"use", "item": id}
	var opened := screens.open(&"party", given) as WgPartyScreen if screens != null else null
	if opened == null:
		return 0
	if not opened.is_closed():
		await opened.closed
	return opened.used


## Grows `pokemon` by `levels`, one at a time (feature 29): each level
## gained, the `level_up` sound, `grew_text` said, the `level_up` screen
## showing its stats until confirmed, that level's moves taught; then,
## gained or not, whether it evolves by level (`evolve()`, the player may
## cancel, unless `forced`), as the reference's: one at the level limit may
## still evolve. Stops at the limit; returns the levels gained.
func grow(pokemon: WgPokemon, levels := 1, forced := false) -> int:
	var gained := 0
	for _level in levels:
		var stats := pokemon.level_up()
		if not stats.is_empty():
			gained += 1
			await _grown(pokemon, stats)
		var evolution := evolution_of(pokemon)
		if not evolution.is_empty():
			await evolve(pokemon, evolution, forced)
		if stats.is_empty():
			break
	return gained


## Gives `pokemon` `amount` experience, a level at a time, as an
## experience item does: each level gained, the `level_up` sound,
## `grew_by_experience_text` said, no stats shown, that level's moves
## taught, then whether it evolves by level (`evolve()`, the player may
## cancel, unless `forced`); evolved, it goes on growing. What goes past the
## level limit is lost. Returns the levels gained.
func give_experience(pokemon: WgPokemon, amount: int, forced := false) -> int:
	var gained := 0
	var left := amount
	while left > 0 and pokemon.experience_to_next() > 0:
		var step := mini(left, pokemon.experience_to_next())
		left -= step
		var grown := pokemon.gain_experience(step)
		if grown.is_empty():
			continue
		gained += 1
		await _grown(pokemon, grown[0], grew_by_experience_text)
		var evolution := evolution_of(pokemon)
		if not evolution.is_empty():
			await evolve(pokemon, evolution, forced)
	return gained


## What a level gained shows: the sound, the message, the stats (unless
## `said` is another than `grew_text`), the moves.
func _grown(pokemon: WgPokemon, stats: Dictionary, said := grew_text) -> void:
	changed.emit()
	if audio != null:
		audio.play(&"level_up")
		if dialogue != null and audio.is_jingle_playing():
			# The message, once shown, waits for the jingle.
			var finished := Signal(audio, &"jingle_finished")
			dialogue.connect(
				&"page_shown", func() -> void: dialogue.hold_until(finished), CONNECT_ONE_SHOT
			)
	if dialogue != null:
		var named: String = (
			texts.label(pokemon.display_name()) if texts != null else pokemon.display_name()
		)
		await dialogue.say(said, {"values": {"pokemon": named, "level": str(pokemon.level)}})
	if said == grew_text:
		var given := {"pokemon": pokemon, "before": stats["before"], "after": stats["after"]}
		var opened: WgScreen = screens.open(&"level_up", given) if screens != null else null
		if opened != null and not opened.is_closed():
			await opened.closed
	var form := pokemon.form_data()
	for move in form.moves_at(pokemon.level) if form != null else ([] as Array[StringName]):
		await teach(pokemon, move)


## What `pokemon` evolves into (feature 29) for `reason`: `level` (growing
## a level), `stone` (`given`, the stone used), `trade`, `trade_with`
## (`given`, the species traded with). The first evolution of its form
## whose conditions all hold: `{species, form, conditions}`; `{}` if none,
## or holding the config's `everstone`, whatever the reason.
func evolution_of(
	pokemon: WgPokemon, reason: StringName = &"level", given: StringName = &""
) -> Dictionary:
	return evolutions.evolution_of(pokemon, reason, given, config(), self)


## Makes `pokemon` evolve as `evolution` says (feature 29: what
## `evolution_of()` gives), a coroutine: the `evolution` screen plays it
## (none known: at once); `forced`, it may not be cancelled (a stone). Then
## its species and form, its ability by its index, the HP it had lost; the
## held item that made it evolve given up, the bag's items it needed
## (`items`) used up; seen and caught in the Pokédex
## (no catch counted); the moves of its level and its evolution moves
## taught, over the screen; what it leaves behind (`left_behind`). True if
## it evolved; nothing changed until then.
func evolve(pokemon: WgPokemon, evolution: Dictionary, forced := false) -> bool:
	var into := StringName(str(evolution.get("species", "")))
	var species: WgSpecies = _maker.find_species(into) if not into.is_empty() else null
	if pokemon == null or species == null:
		return false
	var screen: WgEvolutionScreen = null
	if screens != null and not str(screens.scene_path(&"evolution")).is_empty():
		var given := {
			"pokemon": pokemon,
			"into": species,
			"into_form": int(evolution.get("form", 0)),
			"forced": forced
		}
		screen = screens.open(&"evolution", given) as WgEvolutionScreen
	if screen != null and not screen.is_closed() and not await screen.run():
		_close(screen)
		return false
	if not pokemon.evolve_into(into, int(evolution.get("form", 0))):
		_close(screen)
		return false
	for condition: Dictionary in evolution.get("conditions", []):
		var type := StringName(str(condition.get("type", "")))
		if (
			type == &"held_item"
			and pokemon.held_item == StringName(str(condition.get("value", "")))
		):
			pokemon.held_item = &""
		if type == &"items" and bag != null:
			bag.remove(StringName(str(condition.get("item", ""))), int(condition.get("value", 0)))
	_pokedex.catch(pokemon.species, pokemon.form)
	_pokedex.count_caught(pokemon.species)
	changed.emit()
	var form := pokemon.form_data()
	var taught: Array[StringName] = (
		form.moves_at(pokemon.level) + form.evolution_moves()
		if form != null
		else ([] as Array[StringName])
	)
	for move in taught:
		await teach(pokemon, move)
	_close(screen)
	_leave_behind(pokemon)
	return true


## A step of the player ended (`traveller_stepped`): one `counted`, as the
## reference counts it, brings each egg of the party a step closer, two
## when the first Pokémon has a `faster_hatching` ability. One at 0 hatches
## there: caught by the player (`hatch()` of the Pokémon maker), seen and
## caught in the Pokédex, defeated and caught once more as the reference
## counts it, its friendship the config's, the quests told (`hatch_egg`);
## its screen waits for `play_hatched()`.
func egg_step(counted: bool) -> void:
	if not counted:
		return
	var first := at(0)
	var faster := first != null and String(first.ability) in config().faster_hatching
	var eggs := _pokemon.filter(func(pokemon: WgPokemon) -> bool: return pokemon.is_egg())
	for pokemon: WgPokemon in eggs:
		pokemon.steps_left -= 2 if faster else 1
		if pokemon.steps_left > 0:
			continue
		_maker.hatch(pokemon)
		_pokedex.catch(pokemon.species, pokemon.form)
		_pokedex.defeat(pokemon.species)
		_pokedex.count_caught(pokemon.species)
		pokemon.friendship = config().hatched_friendship
		if quests != null:
			quests.record(&"hatch_egg", pokemon)
		_hatched.append(pokemon)
	if not eggs.is_empty():
		changed.emit()


## True while an egg hatched waits for its screen (`play_hatched()`).
func has_hatched() -> bool:
	return not _hatched.is_empty()


## Plays the screen of each egg hatched, in order, a coroutine: the
## `hatching` screen, its nickname asked there; none known, nothing shows.
func play_hatched() -> void:
	while not _hatched.is_empty():
		var pokemon: WgPokemon = _hatched.pop_front()
		if screens == null or str(screens.scene_path(&"hatching")).is_empty():
			continue
		var screen := screens.open(&"hatching", {"pokemon": pokemon}) as WgHatchingScreen
		if screen != null and not screen.is_closed():
			await screen.run()
		_close(screen)


## What `pokemon`, just evolved, leaves behind (`left_behind`): a copy of
## it in the item used up, when the party has a place and the bag the item;
## the quests count it seen and caught.
func _leave_behind(pokemon: WgPokemon) -> void:
	var found: Variant = config().left_behind.get(String(pokemon.species))
	if not found is Dictionary or is_full() or bag == null:
		return
	var left: Dictionary = found
	var item := StringName(str(left.get("item", "")))
	if item.is_empty() or not bool(bag.has(item)):
		return
	var copy := WgPokemon.from_data(pokemon.to_data())
	copy.nickname = ""
	copy.held_item = &""
	copy.status = &""
	copy.status_count = 0
	copy.ribbons.clear()
	copy.title_ribbon = &""
	copy.ball = item
	_maker.bind(copy)
	if not copy.evolve_into(StringName(str(left.get("species", ""))), 0):
		return
	copy.heal()
	bag.remove(item, 1)
	add(copy)
	# A Pokémon obtained, as the reference counts it: seen and caught.
	if quests != null:
		quests.record(&"see_pokemon", copy.species)
		quests.record(&"catch_pokemon", copy)


## Teaches `move` to `pokemon` (feature 29), as the reference asks it:
## learnt at once with fewer than four moves; else whether to replace one,
## the `move_teaching` screen to choose it, whether to forget it, or to
## give up. True if learnt; false, nothing said, if it knows it already.
func teach(pokemon: WgPokemon, move: StringName) -> bool:
	if pokemon.knows(move) or _maker.move_of(move) == null:
		return false
	var values := {
		"pokemon": _label(pokemon.display_name()), "move": _label(_maker.move_of(move).name)
	}
	if pokemon.moves.size() < WgPokemon.MOVES:
		pokemon.learn(move)
		changed.emit()
		await _say(dialogue, learned_text, values)
		return true
	var screen: WgMoveTeachingScreen = null
	var wants := await _confirm(dialogue, wants_text, values)
	while true:
		if not wants:
			if await _confirm(dialogue, give_up_text, values):
				_close(screen)
				await _say(dialogue, did_not_text, values)
				return false
		if screen == null or screen.is_closed():
			var given := {"pokemon": pokemon, "move": move}
			screen = (
				screens.open(&"move_teaching", given) as WgMoveTeachingScreen
				if screens != null
				else null
			)
			if screen == null:
				return false
			await _say(dialogue, which_text, values)
		var picked := await screen.choose()
		if picked < 0 or picked >= pokemon.moves.size():
			wants = false
			continue
		var old: StringName = pokemon.moves[picked].move
		if String(old) in config().kept_moves:
			screen.refuse()
			wants = true
			continue
		screen.mark(picked)
		var forgetting := values.duplicate()
		forgetting["old"] = (
			_label(_maker.move_of(old).name) if _maker.move_of(old) != null else String(old)
		)
		forgetting["move"] = forgetting["old"]
		if not await _confirm(dialogue, forget_text, forgetting):
			screen.mark(-1)
			wants = true
			continue
		pokemon.replace_move(picked, move)
		changed.emit()
		values["old"] = forgetting["old"]
		_close(screen)
		await _say(dialogue, forgot_text, values)
		return true
	return false


## Opens the `move_reminder` screen for `pokemon` (feature 29), as the
## reference's move reminder: the moves `WgPokemon.remindable_moves(mode)`
## offers, one chosen taught by `teach()`. True once one is learnt, the
## screen closed; false if it closes first. No screen: logged, false.
func remind(pokemon: WgPokemon, mode := 0) -> bool:
	var screen: WgMoveReminderScreen = (
		screens.open(&"move_reminder", {"pokemon": pokemon, "mode": mode}) as WgMoveReminderScreen
		if screens != null and pokemon != null
		else null
	)
	if screen == null:
		log.warn(&"party", "no move reminder to open")
		return false
	if not screen.is_closed():
		await screen.closed
	return screen.learnt


func _label(text: String) -> String:
	return texts.label(text) if texts != null else text


static func _say(dialogue: WgDialogueService, text: String, values: Dictionary) -> void:
	if dialogue != null:
		await dialogue.say(text, {"values": values})


static func _confirm(dialogue: WgDialogueService, text: String, values: Dictionary) -> bool:
	return await dialogue.confirm(text, {"values": values}) if dialogue != null else false


static func _close(screen: WgScreen) -> void:
	if screen != null and not screen.is_closed():
		screen.close()


## The team the last `choose` of a team made, in the order picked; empty
## if cancelled.
func chosen_team() -> Array[WgPokemon]:
	return _team.duplicate()


## `{party:1}` in a text: the name of the party's first Pokémon (its
## nickname, else its species', translated); empty without one there.
func name_text(argument: String) -> String:
	var position := argument.to_int() - 1
	if not argument.is_valid_int() or position < 0 or position >= _pokemon.size():
		return ""
	return _label(_pokemon[position].display_name())


## Reads the story term `party:any`: true while the party has a Pokémon.
## Given to the `story_term` hook.
func read_term(read: Variant, term: String, _node: Node) -> Variant:
	if term == "party:any":
		return not _pokemon.is_empty()
	return read


## Adds `pokemon` at the end, bound, the Pokédex told (seen and caught,
## one more of its species counted, unless an egg). False if the party is
## full (logged: the PC is a feature of its own) or already has it.
func add(pokemon: WgPokemon) -> bool:
	if pokemon == null or _pokemon.has(pokemon):
		return false
	if is_full():
		log.warn(&"party", "%s not added: the party is full (no PC yet)" % pokemon.species)
		return false
	_maker.bind(pokemon)
	pokemon.fetch_picture(&"icon", fetch)
	if not pokemon.is_egg():
		_pokedex.catch(pokemon.species, pokemon.form)
		_pokedex.count_caught(pokemon.species)
	_pokemon.append(pokemon)
	_count_egg(pokemon)
	changed.emit()
	return true


## Trades the party's Pokémon at `index` for `received`, as the reference's
## trade with someone (a coroutine): `received` takes its place, bound, the
## Pokédex told (seen and caught, no catch counted), `traded_text` said; then
## `received` evolves if a trade makes it (`trade`, else `trade_with` the
## species given), the evolution not to be cancelled. The Pokémon given, now
## out of the party; null, nothing done, with none at `index` or `received`
## in the party already.
func trade(index: int, received: WgPokemon) -> WgPokemon:
	var given := at(index)
	if given == null or received == null or _pokemon.has(received):
		return null
	_pokemon[index] = received
	_maker.bind(received)
	received.fetch_picture(&"icon", fetch)
	_pokedex.catch(received.species, received.form)
	changed.emit()
	await _say(
		dialogue,
		traded_text,
		{"given": _label(given.display_name()), "received": _label(received.display_name())}
	)
	var evolution := evolution_of(received, &"trade")
	if evolution.is_empty():
		evolution = evolution_of(received, &"trade_with", given.species)
	if not evolution.is_empty():
		await evolve(received, evolution, true)
	return given


## A Pokémon received has somewhere to go: the party has room, or a box.
func can_receive() -> bool:
	return not is_full() or (boxes != null and boxes.can_store())


## How many Pokémon `receive()` would take in now: the party's places left
## and the boxes'.
func room() -> int:
	return maxi(config().size - size(), 0) + (boxes.room() if boxes != null else 0)


## Takes `pokemon` in, as the reference's: the party if it has room, else a
## box; the `party` config's `stored_flag` set if it was boxed, cleared if
## not. `{where: party, box: -1}`, `{where: box, box}`, or `{where: none}`
## if it had nowhere to go.
func receive(pokemon: WgPokemon) -> Dictionary:
	var flag := StringName(config().stored_flag)
	if pokemon == null:
		return {"where": &"none", "box": -1}
	if not is_full():
		add(pokemon)
		if story != null and not flag.is_empty():
			story.clear_flag(flag)
		return {"where": &"party", "box": -1}
	var box := store(pokemon)
	if box < 0:
		log.warn(&"party", "%s not received: the party and the boxes are full" % pokemon.species)
		return {"where": &"none", "box": -1}
	return {"where": &"box", "box": box}


## Sends `pokemon` to a box, never the party: counted in the Pokédex, the
## `party` config's `stored_flag` set. The box, or -1 if the boxes are full.
func store(pokemon: WgPokemon) -> int:
	var box := boxes.store(pokemon) if boxes != null and pokemon != null else -1
	if box < 0:
		return -1
	if not pokemon.is_egg():
		_pokedex.catch(pokemon.species, pokemon.form)
		_pokedex.count_caught(pokemon.species)
	_count_egg(pokemon)
	var flag := StringName(config().stored_flag)
	if story != null and not flag.is_empty():
		story.set_flag(flag)
	return box


## A quest's earning (feature 7): a Pokémon of `data`, a species, or a
## dictionary of its `species` (or `id`), `level` and the maker's options;
## `level` 5 by default. Received as `receive()` takes one in; logged if it
## cannot be made.
func give_pokemon(data: Variant, level := 5) -> void:
	var made := _made(data, level)
	if made != null:
		receive(made)


## A quest's earning: an egg of `data`, as `give_pokemon()` reads it, at
## level 1, received (`make_egg()` of the Pokémon maker).
func give_egg(data: Variant) -> void:
	var made := _made(data, 1)
	if made == null:
		return
	_maker.make_egg(made)
	receive(made)


## True if a quest's Pokémon or egg has somewhere to go.
func can_give(_data: Variant = null, _level := 5) -> bool:
	return can_receive()


func _made(data: Variant, level: int) -> WgPokemon:
	var options: Dictionary = data if data is Dictionary else {}
	var species := StringName(
		str(options.get("species", options.get("id", ""))) if data is Dictionary else str(data)
	)
	level = int(options.get("level", level))
	var made := _maker.make(species, level, options) if not species.is_empty() else null
	if made == null:
		log.error(&"party", "no species '%s' to give" % species)
	return made


func _count_egg(pokemon: WgPokemon) -> void:
	if quests != null and pokemon.is_egg():
		quests.record(&"obtain_egg", pokemon)


## Takes out the Pokémon at `index`, the others closing up; null if none.
func remove(index: int) -> WgPokemon:
	if index < 0 or index >= _pokemon.size():
		return null
	var removed: WgPokemon = _pokemon.pop_at(index)
	changed.emit()
	return removed


## Puts `pokemon`, come back from a box (the PC, feature 37), at `index`:
## in place of the one there, which leaves the party (the caller keeps it),
## or after the last at `size()` while the party has room. Bound; not
## obtained again: the Pokédex and the quests were told as it came. False,
## nothing changed, for another index, none, or one in the party already.
func put(index: int, pokemon: WgPokemon) -> bool:
	if pokemon == null or _pokemon.has(pokemon) or index < 0 or index > _pokemon.size():
		return false
	if index == _pokemon.size():
		if is_full():
			return false
		_pokemon.append(pokemon)
	else:
		_pokemon[index] = pokemon
	_maker.bind(pokemon)
	changed.emit()
	return true


## Swaps the Pokémon at `a` and `b`; false if either has none.
func swap(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= _pokemon.size() or b >= _pokemon.size():
		return false
	var first := _pokemon[a]
	_pokemon[a] = _pokemon[b]
	_pokemon[b] = first
	changed.emit()
	return true


## Fuses `partner` into `pokemon`, as the reference's absofusion: `pokemon`
## takes the form `fusion_forms` of `WgPokemonService` gives with
## `partner`'s species, keeps `partner` as its `fusion`, and `partner`
## leaves the party. False, nothing done, if `pokemon` is fused already,
## or its form would not change: no form for that species, its species not
## having it, or that form taken already. Its moves change as `fusion_moves`
## says: Kyurem's Scary Face and Glaciate.
# Better than the reference: the main games' Kyurem changes those moves,
# where the reference's changes none.
func fuse(pokemon: WgPokemon, partner: WgPokemon) -> bool:
	if pokemon == null or partner == null or pokemon.is_fused():
		return false
	var forms: Dictionary = _maker.fusion_forms.get(pokemon.species, {})
	if not forms.has(partner.species) or int(forms[partner.species]) == pokemon.form:
		return false
	if not pokemon.set_form(int(forms[partner.species])):
		return false
	_change_moves(pokemon, _fusion_moves(pokemon, partner))
	pokemon.fusion = partner
	_pokemon.erase(partner)
	changed.emit()
	return true


## Separates the Pokémon fused into `pokemon`, as the reference's: `pokemon`
## back to form 0, the other back at the party's end, bound; not obtained
## again. False, nothing done, if `pokemon` is not fused or the party is
## full. The moves its fusion changed change back.
# Better than the reference: as the main games' Kyurem.
func separate(pokemon: WgPokemon) -> bool:
	if pokemon == null or not pokemon.is_fused() or is_full():
		return false
	var partner := pokemon.fusion
	pokemon.fusion = null
	pokemon.set_form(0)
	var back := {}
	var changed_moves := _fusion_moves(pokemon, partner)
	for move: StringName in changed_moves:
		back[changed_moves[move]] = move
	_change_moves(pokemon, back)
	# As the main games since Generation VIII: a move learnt again while
	# fused is known once, at its first place.
	var known: Array[StringName] = []
	pokemon.moves = pokemon.moves.filter(
		func(slot: WgMoveSlot) -> bool:
			if slot.move in changed_moves and slot.move in known:
				return false
			known.append(slot.move)
			return true
	)
	_maker.bind(partner)
	partner.fetch_picture(&"icon", fetch)
	_pokemon.append(partner)
	changed.emit()
	return true


## The moves `pokemon` changes, fused with `partner`: `{move: move it
## becomes}`.
func _fusion_moves(pokemon: WgPokemon, partner: WgPokemon) -> Dictionary:
	return (_maker.fusion_moves.get(pokemon.species, {}) as Dictionary).get(partner.species, {})


## Each of `pokemon`'s moves named in `changes` becomes the move named, at
## its place, its PP full, as the main games' fusions; it is not learnt.
func _change_moves(pokemon: WgPokemon, changes: Dictionary) -> void:
	for index in pokemon.moves.size():
		var move := pokemon.moves[index].move
		var found: WgMove = _maker.move_of(changes[move]) if changes.has(move) else null
		if found != null:
			pokemon.moves[index] = WgMoveSlot.of(found.id, found.pp)


## The Pokémon at `index`; null if none.
func at(index: int) -> WgPokemon:
	return _pokemon[index] if index >= 0 and index < _pokemon.size() else null


## Every Pokémon, in order: a copy.
func all() -> Array[WgPokemon]:
	return _pokemon.duplicate()


func size() -> int:
	return _pokemon.size()


func is_empty() -> bool:
	return _pokemon.is_empty()


func is_full() -> bool:
	return _pokemon.size() >= config().size


## How many are alive among the first `among` (all with -1), as the
## reference counts them.
func alive_count(among := -1) -> int:
	var count := 0
	for index in mini(among if among >= 0 else _pokemon.size(), _pokemon.size()):
		if _pokemon[index].is_alive():
			count += 1
	return count


## The first `count` with HP left, not eggs, in the party's order (all of
## them with -1).
func alive(count := -1) -> Array[WgPokemon]:
	var found: Array[WgPokemon] = []
	for member: WgPokemon in _pokemon:
		if count >= 0 and found.size() >= count:
			break
		if member.is_alive():
			found.append(member)
	return found


## Each one's HP, status and PP restored; told, a fainted one able again.
func heal() -> void:
	for pokemon in _pokemon:
		pokemon.heal()
	changed.emit()


func has(species: StringName) -> bool:
	return index_of(species) >= 0


## The index of the first of species `species`; -1 if none.
func index_of(species: StringName) -> int:
	for index in _pokemon.size():
		if _pokemon[index].species == species:
			return index
	return -1


## The first alive, not an egg; null if none.
func first_alive() -> WgPokemon:
	for pokemon in _pokemon:
		if pokemon.is_alive():
			return pokemon
	return null


## The `save_summary` hook: a game's card shows its party's icons, each
## Pokémon as `{species, form, shiny, female, egg, status, hp_rate}`.
func save_summary(summary: Dictionary, _slot: int) -> Dictionary:
	summary["party"] = _pokemon.map(
		func(pokemon: WgPokemon) -> Dictionary:
			return {
				"species": str(pokemon.species),
				"form": pokemon.form,
				"shiny": pokemon.is_shiny(),
				"female": pokemon.gender == WgPokemon.Gender.FEMALE,
				"egg": pokemon.is_egg(),
				"status": str(pokemon.status),
				"hp_rate": clampf(float(pokemon.hp) / maxi(pokemon.max_hp(), 1), 0.0, 1.0),
			}
	)
	return summary


## The `party` part of a saved game: each Pokémon as data.
func state() -> Dictionary:
	return {
		"pokemon": _pokemon.map(func(pokemon: WgPokemon) -> Dictionary: return pokemon.to_data())
	}


## Puts back the party `state()` saw, each Pokémon bound; the Pokédex is
## not told again.
func restore(saved: Dictionary) -> void:
	_pokemon.clear()
	_hatched.clear()
	var listed: Variant = saved.get("pokemon", [])
	for data: Variant in listed if listed is Array else []:
		if not data is Dictionary:
			continue
		var pokemon := WgPokemon.from_data(data)
		if not _maker.bind(pokemon):
			log.warn(
				&"party", "the saved Pokémon's species '%s' is not in the game" % pokemon.species
			)
		_pokemon.append(pokemon)
		pokemon.fetch_picture(&"icon", fetch)
	changed.emit()


## A new game: nobody.
func reset() -> void:
	_pokemon.clear()
	_hatched.clear()
	changed.emit()
