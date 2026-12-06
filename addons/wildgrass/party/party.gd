## The player's party (feature 23): up to the `party` config's size of
## Pokémon, in order. A Pokémon added is bound to the game's data and
## recorded by the Pokédex; the party is kept by the save, each Pokémon as
## data.
class_name WgPartyService
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")
const _Pokedex := preload("res://addons/wildgrass/pokedex/pokedex.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _EvolutionConditions := preload("res://addons/wildgrass/party/evolution_conditions.gd")

## A Pokémon came, left, or moved.
signal changed

@warning_ignore("shadowed_global_identifier")
var log: _Log

var _config: _ConfigRegistry
var _maker: _PokemonMaker
var _pokedex: _Pokedex
var _pokemon: Array[WgPokemon] = []
var _team: Array[WgPokemon] = []

## Whether a Pokémon evolves (feature 29): its conditions read the
## daytime, the weather, the maps and the story given to it.
var evolutions: _EvolutionConditions
## Opens the screens to choose (`choose`): the engine's screen registry.
var screens: Object
## Gets the index chosen (`choose`): the story.
var story: Object
## Said when an item is used with no Pokémon in the party.
var no_pokemon_text := "wg.bag.no_pokemon"
## Said as a Pokémon grows a level (feature 29): `{pokemon}`, `{level}`.
var grew_text := "wg.party.grew"
## Learning a move (feature 29): `{pokemon}`, `{move}`, `{old}`.
var learned_text := "wg.teach.learned"
var wants_text := "wg.teach.wants"
var which_text := "wg.teach.which"
var forget_text := "wg.teach.forget"
var forgot_text := "wg.teach.forgot"
var give_up_text := "wg.teach.give_up"
var did_not_text := "wg.teach.did_not"
## The services the party screen is given when `choose` opens it, the
## party itself aside (kept, it would keep itself alive).
var screen_services := {}


func _init(logger: _Log, config_registry: _ConfigRegistry, maker: _PokemonMaker, pokedex: _Pokedex, hooks: _Hooks = null) -> void:
	log = logger
	_config = config_registry
	_maker = maker
	_pokedex = pokedex
	evolutions = _EvolutionConditions.new(logger, hooks)


func config() -> WgPartyConfig:
	return _config.get_config(&"party") as WgPartyConfig


## Opens the party screen to choose (feature 25) and returns the index of
## the Pokémon chosen, -1 if none; the config's `chosen_value` gets it too.
## `options`: `mode`, `choose` (one Pokémon, the default) or `team` (a
## team of `count`, 1 to 6, `excluded` species ids, given by
## `chosen_team()`; -1 returned); `leave`, false: cancel does not close.
func choose(options := {}) -> int:
	_team.clear()
	var given := screen_services.duplicate()
	given["party"] = self
	given.merge(options, true)
	if not given.has("mode"):
		given["mode"] = &"choose"
	var chosen := -1
	var opened: WgScreen = screens.call(&"open", &"party", given) if screens != null else null
	if opened != null:
		if not opened.is_closed():
			await opened.closed
		var screen := opened as WgPartyScreen
		if screen != null:
			_team.assign(screen.team)
			chosen = screen.chosen
	if story != null:
		story.call(&"set_value", StringName(config().chosen_value), chosen)
	return chosen


## Uses item `id` on a Pokémon chosen on the party screen's `use` mode;
## returns how many were used up, 0 if none (cancelled, no Pokémon).
func use_item(id: StringName) -> int:
	var dialogue: Object = screen_services.get("dialogue")
	if is_empty():
		if dialogue != null:
			await dialogue.call(&"say", no_pokemon_text)
		return 0
	var given := screen_services.duplicate()
	given.merge({"party": self, "mode": &"use", "item": id}, true)
	var opened: WgScreen = screens.call(&"open", &"party", given) if screens != null else null
	if opened == null:
		return 0
	if not opened.is_closed():
		await opened.closed
	return int(opened.get(&"used"))


## Grows `pokemon` by `levels`, one at a time (feature 29): each level
## gained, the `level_up` sound, `grew_text` said, the `level_up` screen
## showing its stats until confirmed, that level's moves taught; then,
## gained or not, whether it evolves by level (`evolve()`, the player may
## cancel), as the reference's: one at the level limit may still evolve.
## Stops at the limit; returns the levels gained.
func grow(pokemon: WgPokemon, levels := 1) -> int:
	var gained := 0
	for _level in levels:
		var stats := pokemon.level_up()
		if not stats.is_empty():
			gained += 1
			await _grown(pokemon, stats)
		var evolution := evolution_of(pokemon)
		if not evolution.is_empty():
			await evolve(pokemon, evolution)
		if stats.is_empty():
			break
	return gained


## What a level gained shows: the sound, the message, the stats, the moves.
func _grown(pokemon: WgPokemon, stats: Dictionary) -> void:
	var dialogue: Object = screen_services.get("dialogue")
	var audio: Object = screen_services.get("audio")
	var texts: Object = screen_services.get("texts")
	changed.emit()
	if audio != null:
		audio.call(&"play", &"level_up")
		if dialogue != null and audio.call(&"is_jingle_playing"):
			# The message, once shown, waits for the jingle.
			var finished := Signal(audio, &"jingle_finished")
			dialogue.connect(&"page_shown", func() -> void: dialogue.call(&"hold_until", finished), CONNECT_ONE_SHOT)
	if dialogue != null:
		var named: String = texts.call(&"label", pokemon.display_name()) if texts != null else pokemon.display_name()
		await dialogue.call(&"say", grew_text, {"values": {"pokemon": named, "level": str(pokemon.level)}})
	var given := screen_services.duplicate()
	given.merge({"pokemon": pokemon, "before": stats["before"], "after": stats["after"]}, true)
	var opened: WgScreen = screens.call(&"open", &"level_up", given) if screens != null else null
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
func evolution_of(pokemon: WgPokemon, reason: StringName = &"level", given: StringName = &"") -> Dictionary:
	return evolutions.evolution_of(pokemon, reason, given, config(), self)


## Makes `pokemon` evolve as `evolution` says (feature 29: what
## `evolution_of()` gives), a coroutine: the `evolution` screen plays it
## (none known: at once); `forced`, it may not be cancelled (a stone). Then
## its species and form, its ability by its index, the HP it had lost; the
## held item that made it evolve given up; seen and caught in the Pokédex
## (no catch counted); the moves of its level and its evolution moves
## taught, over the screen; what it leaves behind (`left_behind`). True if
## it evolved; nothing changed until then.
func evolve(pokemon: WgPokemon, evolution: Dictionary, forced := false) -> bool:
	var into := StringName(str(evolution.get("species", "")))
	var species: WgSpecies = _maker.find_species(into) if not into.is_empty() else null
	if pokemon == null or species == null:
		return false
	var screen: WgScreen = null
	if screens != null and not str(screens.call(&"scene_path", &"evolution")).is_empty():
		var given := screen_services.duplicate()
		given.merge({"pokemon": pokemon, "into": species, "into_form": int(evolution.get("form", 0)), "forced": forced}, true)
		screen = screens.call(&"open", &"evolution", given)
	if screen != null and not screen.is_closed() and not await screen.call(&"run"):
		_close(screen)
		return false
	if not pokemon.evolve_into(into, int(evolution.get("form", 0))):
		_close(screen)
		return false
	for condition: Dictionary in evolution.get("conditions", []):
		if StringName(str(condition.get("type", ""))) == &"held_item" and pokemon.held_item == StringName(str(condition.get("value", ""))):
			pokemon.held_item = &""
	_pokedex.catch(pokemon.species, pokemon.form)
	changed.emit()
	var form := pokemon.form_data()
	var taught: Array[StringName] = form.moves_at(pokemon.level) + form.evolution_moves() if form != null else ([] as Array[StringName])
	for move in taught:
		await teach(pokemon, move)
	_close(screen)
	_leave_behind(pokemon)
	return true


## What `pokemon`, just evolved, leaves behind (`left_behind`): a copy of
## it in the item used up, when the party has a place and the bag the item.
func _leave_behind(pokemon: WgPokemon) -> void:
	var left: Variant = config().left_behind.get(String(pokemon.species))
	var bag: Object = screen_services.get("bag")
	if not left is Dictionary or is_full() or bag == null:
		return
	var item := StringName(str(left.get("item", "")))
	if item.is_empty() or not bool(bag.call(&"has", item)):
		return
	var copy := WgPokemon.from_data(pokemon.to_data())
	copy.nickname = ""
	copy.held_item = &""
	copy.status = &""
	copy.status_count = 0
	copy.ribbons.clear()
	copy.ball = item
	_maker.bind(copy)
	if not copy.evolve_into(StringName(str(left.get("species", ""))), 0):
		return
	copy.heal()
	bag.call(&"remove", item, 1)
	add(copy)


## Teaches `move` to `pokemon` (feature 29), as the reference asks it:
## learnt at once with fewer than four moves; else whether to replace one,
## the `move_teaching` screen to choose it, whether to forget it, or to
## give up. True if learnt; false, nothing said, if it knows it already.
func teach(pokemon: WgPokemon, move: StringName) -> bool:
	if pokemon.knows(move) or _maker.move_of(move) == null:
		return false
	var dialogue: Object = screen_services.get("dialogue")
	var values := {"pokemon": _label(pokemon.display_name()), "move": _label(_maker.move_of(move).name)}
	if pokemon.moves.size() < WgPokemon.MOVES:
		pokemon.learn(move)
		changed.emit()
		await _say(dialogue, learned_text, values)
		return true
	var screen: WgScreen = null
	var wants := await _confirm(dialogue, wants_text, values)
	while true:
		if not wants:
			if await _confirm(dialogue, give_up_text, values):
				_close(screen)
				await _say(dialogue, did_not_text, values)
				return false
		if screen == null or screen.is_closed():
			var given := screen_services.duplicate()
			given.merge({"pokemon": pokemon, "move": move, "maker": _maker}, true)
			screen = screens.call(&"open", &"move_teaching", given) if screens != null else null
			if screen == null:
				return false
			await _say(dialogue, which_text, values)
		var picked: int = await screen.call(&"choose")
		if picked < 0 or picked >= pokemon.moves.size():
			wants = false
			continue
		var old: StringName = pokemon.moves[picked].move
		if String(old) in config().kept_moves:
			screen.call(&"refuse")
			wants = true
			continue
		screen.call(&"mark", picked)
		var forgetting := values.duplicate()
		forgetting["old"] = _label(_maker.move_of(old).name) if _maker.move_of(old) != null else String(old)
		forgetting["move"] = forgetting["old"]
		if not await _confirm(dialogue, forget_text, forgetting):
			screen.call(&"mark", -1)
			wants = true
			continue
		pokemon.forget(old)
		pokemon.moves.insert(picked, WgMoveSlot.of(move, _maker.move_of(move).pp))
		if move not in pokemon.learnt_moves:
			pokemon.learnt_moves.append(move)
		changed.emit()
		values["old"] = forgetting["old"]
		_close(screen)
		await _say(dialogue, forgot_text, values)
		return true
	return false


func _label(text: String) -> String:
	var texts: Object = screen_services.get("texts")
	return texts.call(&"label", text) if texts != null else text


static func _say(dialogue: Object, text: String, values: Dictionary) -> void:
	if dialogue != null:
		await dialogue.call(&"say", text, {"values": values})


static func _confirm(dialogue: Object, text: String, values: Dictionary) -> bool:
	return await dialogue.call(&"confirm", text, {"values": values}) if dialogue != null else false


static func _close(screen: WgScreen) -> void:
	if screen != null and not screen.is_closed():
		screen.close()


## The team the last `choose` of a team made, in the order picked; empty
## if cancelled.
func chosen_team() -> Array[WgPokemon]:
	return _team.duplicate()


## Reads the story term `party:any`: true while the party has a Pokémon.
## Given to the `story_term` hook.
func read_term(read: Variant, term: String, _node: Node) -> Variant:
	if term == "party:any":
		return not _pokemon.is_empty()
	return read


## Adds `pokemon` at the end, bound, the Pokédex told (seen and caught,
## unless an egg). False if the party is full (logged: the PC is a feature
## of its own) or already has it.
func add(pokemon: WgPokemon) -> bool:
	if pokemon == null or _pokemon.has(pokemon):
		return false
	if is_full():
		log.warn(&"party", "%s not added: the party is full (no PC yet)" % pokemon.species)
		return false
	_maker.bind(pokemon)
	if not pokemon.is_egg():
		_pokedex.catch(pokemon.species, pokemon.form)
	_pokemon.append(pokemon)
	changed.emit()
	return true


## Takes out the Pokémon at `index`, the others closing up; null if none.
func remove(index: int) -> WgPokemon:
	if index < 0 or index >= _pokemon.size():
		return null
	var removed: WgPokemon = _pokemon.pop_at(index)
	changed.emit()
	return removed


## Swaps the Pokémon at `a` and `b`; false if either has none.
func swap(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= _pokemon.size() or b >= _pokemon.size():
		return false
	var first := _pokemon[a]
	_pokemon[a] = _pokemon[b]
	_pokemon[b] = first
	changed.emit()
	return true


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


## The `party` part of a saved game: each Pokémon as data.
func state() -> Dictionary:
	return {"pokemon": _pokemon.map(func(pokemon: WgPokemon) -> Dictionary: return pokemon.to_data())}


## Puts back the party `state()` saw, each Pokémon bound; the Pokédex is
## not told again.
func restore(saved: Dictionary) -> void:
	_pokemon.clear()
	var listed: Variant = saved.get("pokemon", [])
	for data: Variant in (listed if listed is Array else []):
		if not data is Dictionary:
			continue
		var pokemon := WgPokemon.from_data(data)
		if not _maker.bind(pokemon):
			log.warn(&"party", "the saved Pokémon's species '%s' is not in the game" % pokemon.species)
		_pokemon.append(pokemon)
	changed.emit()


## A new game: nobody.
func reset() -> void:
	_pokemon.clear()
	changed.emit()
