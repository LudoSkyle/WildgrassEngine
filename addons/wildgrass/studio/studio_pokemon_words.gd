## Studio's words for events' scripts that give Pokémon: one made from a
## species or from a hash of Studio's, added to the party or stored, an egg,
## a nickname, a cry. The script context extends it, its own file being
## full. The Studio layer's; nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_party_words.gd"

const _StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")
const _StudioReceiving := preload("res://addons/wildgrass/studio/studio_receiving.gd")
## Studio's order of the stats in a Pokémon's hash (`stats`, `bonus`).
const HASH_STATS: Array[StringName] = [
	&"hp", &"attack", &"defense", &"speed", &"special_attack", &"special_defense"
]
## The memo texts a Pokémon's hash may name (`memo_text`, `[file, line]`):
## how its egg was got, as Studio's `add_egg` names them; the met memo's,
## none.
const HASH_MEMOS: Dictionary[String, StringName] = {
	"28:31": &"received", "28:29": &"found", "28:25": &""
}
## The Pokérus keys of a Pokémon's hash, read together (`_pokerus()`).
const HASH_POKERUS: Array[String] = [
	"force_pokerus", "pokerus_cured", "force_pokerus_cured", "strain", "no_pokerus"
]
## Studio's order of the contest conditions in a Pokémon's hash.
const HASH_CONDITIONS: Array[StringName] = [
	&"cool", &"beautiful", &"cute", &"clever", &"tough", &"sheen"
]
## A Pokémon's hash's keys read as they are: Studio's key, the option's.
const HASH_OPTIONS: Dictionary[String, String] = {
	"given_name": "nickname",
	"captured_at": "caught_at",
	"captured_level": "caught_level",
	"trainer_name": "trainer_name",
	"trainer_id": "trainer_id",
	"gender": "gender",
	"nature": "nature",
	"item": "held_item",
	"ability": "ability",
	"loyalty": "friendship",
}


## Plays species `id`'s cry (`options`: `volume`, `tempo`, `form`, as Studio's
## keyword arguments).
func cry_pokemon(id: Variant, options := {}) -> void:
	var audio: WgAudioService = _events().audio
	if audio == null:
		return
	audio.cry(
		StringName(str(id)),
		int(_option(options, "form", 0)),
		float(_option(options, "volume", 100)) / 100.0
	)


## A Pokémon made from Studio's hash (`PFM::Pokemon.generate_from_hash`):
## `id` (a symbol or a national number), `level`, `shiny`, `no_shiny`,
## `form`, and the keys the design lists; null if its species is unknown.
func pokemon_from_hash(hash: Dictionary) -> _StudioPokemon:
	var made := _make(
		_option(hash, "id", null), int(_option(hash, "level", 0)), _hash_options(hash)
	)
	return _StudioPokemon.new(made, _events().texts, _events().party) if made != null else null


## Adds a Pokémon to the party: one given, else species `pokemon_or_id` at
## `level`, `shiny` true always, 0 never, n one chance in n (the maker's
## `shiny_rate`, one draw), false by the draws; a full party sends it to a
## box, the stored switch says so (`Wildgrass.party.receive`, feature 33).
## Null, logged, if it cannot be made or the party and the boxes are full.
func add_pokemon(pokemon_or_id: Variant, level := 5, shiny: Variant = false) -> _StudioPokemon:
	var given := _StudioPokemon.engine_of(pokemon_or_id)
	if given == null:
		given = _made_to_add(pokemon_or_id, level, shiny)
	if given == null or party == null or party.receive(given)["where"] == &"none":
		return null
	return _StudioPokemon.new(given, _events().texts, _events().party)


func ajouter_pokemon(pokemon_or_id: Variant, level := 5, shiny: Variant = false) -> _StudioPokemon:
	return add_pokemon(pokemon_or_id, level, shiny)


func ajouter_stocker_pokemon(
	pokemon_or_id: Variant, level := 5, shiny: Variant = false
) -> _StudioPokemon:
	return add_pokemon(pokemon_or_id, level, shiny)


## Adds the Pokémon Studio's hash describes (see `pokemon_from_hash`).
func add_specific_pokemon(hash: Dictionary) -> _StudioPokemon:
	var made := pokemon_from_hash(hash)
	return add_pokemon(made) if made != null else null


func ajouter_pokemon_param(hash: Dictionary) -> _StudioPokemon:
	return add_specific_pokemon(hash)


## Adds a Pokémon as `add_pokemon`, then asks its nickname on the naming
## screen, `letters` at most, its icon shown (feature 33).
func add_rename_pokemon(
	pokemon_or_id: Variant, level := 5, shiny: Variant = false, letters := 12
) -> _StudioPokemon:
	var added := add_pokemon(pokemon_or_id, level, shiny)
	if added != null:
		await _StudioReceiving.rename(self, _StudioPokemon.engine_of(added), letters)
	return added


func ajouter_renommer_pokemon(
	pokemon_or_id: Variant, level := 5, shiny: Variant = false, letters := 12
) -> _StudioPokemon:
	return await add_rename_pokemon(pokemon_or_id, level, shiny, letters)


## Stores a Pokémon in a box, never in the party (`store_pokemon`): as
## `add_pokemon` makes it; the stored switch set. Null, logged, if it
## cannot be made or the boxes are full.
func store_pokemon(pokemon_or_id: Variant, level := 5, shiny: Variant = false) -> _StudioPokemon:
	var given := _StudioPokemon.engine_of(pokemon_or_id)
	if given == null:
		given = _made_to_add(pokemon_or_id, level, shiny)
	if given == null or party == null or party.store(given) < 0:
		if given != null:
			_events().log.error(&"events", "store_pokemon: the boxes are full")
		return null
	return _StudioPokemon.new(given, _events().texts, _events().party)


func stocker_pokemon(pokemon_or_id: Variant, level := 5, shiny: Variant = false) -> _StudioPokemon:
	return store_pokemon(pokemon_or_id, level, shiny)


## Adds an egg as `add_pokemon` adds a Pokémon (`add_egg`): of species `id`,
## of Studio's hash `id` (see `pokemon_from_hash`), or a Pokémon given;
## got `how_obtained` (`:received`, `:found`), as the maker's `make_egg()`
## makes it. Null if it has nowhere to go.
func add_egg(id: Variant, how_obtained: Variant = &"received") -> _StudioPokemon:
	var made := _StudioPokemon.engine_of(id)
	if made == null:
		var hash: Dictionary = id if id is Dictionary else {"id": id, "level": 1}
		made = _StudioPokemon.engine_of(pokemon_from_hash(hash))
	if made == null or _events().pokemon == null:
		return null
	_events().pokemon.make_egg(made, StringName(str(how_obtained)))
	return add_pokemon(made)


func ajouter_oeuf(id: Variant, how_obtained: Variant = &"received") -> _StudioPokemon:
	return add_egg(id, how_obtained)


## Asks the nickname of the party's Pokémon `index_or_pokemon`, or of a
## Pokémon given, on the naming screen, `letters` at most
## (`rename_pokemon`).
func rename_pokemon(index_or_pokemon: Variant, letters := 12) -> void:
	var named := _StudioPokemon.engine_of(index_or_pokemon)
	if named == null and index_or_pokemon is int and party != null:
		named = party.at(index_or_pokemon)
	if named == null:
		_events().log.error(&"events", "rename_pokemon: no Pokémon %s" % str(index_or_pokemon))
		return
	await _StudioReceiving.rename(self, named, letters)


func renommer_pokemon(index_or_pokemon: Variant, letters := 12) -> void:
	await rename_pokemon(index_or_pokemon, letters)


## The type of the Hidden Power of the party's Pokémon `index_or_pokemon`,
## or of a Pokémon given (`pokemon_hidden_power`); empty if none.
func pokemon_hidden_power(index_or_pokemon: Variant) -> StringName:
	var seen := _StudioPokemon.engine_of(index_or_pokemon)
	if seen == null and index_or_pokemon is int and party != null:
		seen = party.at(index_or_pokemon)
	return (
		_StudioPokemon.new(seen, _events().texts, _events().party).hidden_power()
		if seen != null
		else &""
	)


## The reference's `receive_pokemon_sequence` (step 11): adds a Pokémon as
## `add_pokemon`, then says so, asks its nickname until confirmed and says
## the box it was sent to (`studio_receiving.gd`). A Pokémon given is given
## as it is: one of a party described by hand, untouched by its battle.
func receive_pokemon_sequence(
	pokemon_or_id: Variant, level := 5, shiny: Variant = false
) -> _StudioPokemon:
	var added := add_pokemon(pokemon_or_id, level, shiny)
	if added != null:
		await _StudioReceiving.sequence(self, _StudioPokemon.engine_of(added))
	return added


## A Pokémon of species `id` at `level` to add or store, `shiny` read as
## `add_pokemon` reads it; null, logged, if it cannot be made.
func _made_to_add(id: Variant, level: int, shiny: Variant) -> WgPokemon:
	var maker: WgPokemonService = _events().pokemon
	if level < 1 or maker == null or level > int(maker.level_limit):
		_events().log.error(&"events", "add_pokemon: level %d is out of bounds" % level)
		return null
	var options := {}
	if shiny is bool and shiny:
		options["shiny"] = true
	elif shiny is int and shiny == 0:
		options["shiny"] = false
	elif shiny is int and shiny > 0:
		options["shiny_rate"] = shiny
	return _make(id, level, options)


## The engine's options from Studio's hash.
func _hash_options(hash: Dictionary) -> Dictionary:
	var options := {}
	for key: Variant in hash:
		var name := str(key)
		var value: Variant = hash[key]
		if value == null or name in ["id", "level"]:
			continue
		if HASH_OPTIONS.has(name):
			options[HASH_OPTIONS[name]] = value
			continue
		match name:
			"form":
				options["form"] = int(value)
			"shiny":
				if value:
					options["shiny"] = true
			"no_shiny":
				pass
			"captured_in":
				options["caught_in"] = _StudioZones.zone_numbered(_events().zones, int(value))
			"egg_in":
				options["egg_in"] = _StudioZones.zone_numbered(_events().zones, int(value))
			"egg_at":
				options["egg_at"] = int(value)
			"rareness":
				options["catch_rate"] = int(value)
			"memo_text":
				var pair: Array = value if value is Array else []
				var line := "%s:%s" % [pair[0], pair[1]] if pair.size() == 2 else ""
				if HASH_MEMOS.has(line):
					options["egg_how"] = HASH_MEMOS[line]
				else:
					_unsupported("the memo text %s of a Pokémon's hash" % str(value))
			"captured_with", "ball":
				if name == "captured_with" or not _has_option(hash, "captured_with"):
					options["ball"] = value
			"stats", "bonus", "conditions":
				var order := HASH_CONDITIONS if name == "conditions" else HASH_STATS
				var by_name := {}
				for index in mini((value as Array).size() if value is Array else 0, order.size()):
					if value[index] != null:
						by_name[order[index]] = int(value[index])
				var option_names := {"stats": "ivs", "bonus": "evs", "conditions": "conditions"}
				var option: String = option_names[name]
				options[option] = by_name
			"moves":
				var moves := []
				for move: Variant in value as Array if value is Array else []:
					if move is StringName and move == &"__remove__":
						moves.append(&"")
					elif move is StringName and move != &"__undef__":
						moves.append(move)
					else:
						moves.append(null)
				options["moves"] = moves
			_:
				if name not in HASH_POKERUS:
					_unsupported("the key '%s' of a Pokémon's hash" % name)
	if _has_option(hash, "no_shiny") and _option(hash, "no_shiny", false):
		options["shiny"] = false
	var pokerus := _pokerus(hash)
	if pokerus >= 0:
		options["pokerus"] = pokerus
	return options


## The Pokérus Studio's hash gives, as the reference's: `force_pokerus`
## infects it, `pokerus_cured` (or the `force_pokerus_cured` Studio
## documents) cures it, of `strain` (1 to 15) or one drawn; `no_pokerus`
## wins over both. -1: none given.
func _pokerus(hash: Dictionary) -> int:
	if _option(hash, "no_pokerus", false):
		return 0
	var cured := (
		bool(_option(hash, "pokerus_cured", false))
		or bool(_option(hash, "force_pokerus_cured", false))
	)
	if not cured and not _option(hash, "force_pokerus", false):
		return -1
	var maker: WgPokemonService = _events().pokemon
	var strain := (
		clampi(int(_option(hash, "strain", 1)), 1, 15)
		if _option(hash, "strain", null) != null
		else (maker.draw(1, 15) if maker != null else 1)
	)
	return strain << 4 | (0 if cured else strain % 4 + 1)


## A Pokémon of species `id` (a symbol or a national number); null, logged,
## if there is no such species.
func _make(id: Variant, level: int, options: Dictionary) -> WgPokemon:
	var maker: WgPokemonService = _events().pokemon
	var species: WgSpeciesService = _events().species
	if maker == null or species == null:
		_unsupported("Pokémon (no party)")
		return null
	var found: WgSpecies = species.of_number(id) if id is int else species.find(StringName(str(id)))
	if found == null:
		_events().log.error(&"events", "no species '%s' to make" % id)
		return null
	return maker.make(found.id, level, options)


## A keyword argument of Studio's, given as a String or a StringName key.
static func _option(options: Dictionary, key: String, default: Variant) -> Variant:
	return options.get(key, options.get(StringName(key), default))


static func _has_option(options: Dictionary, key: String) -> bool:
	return options.has(key) or options.has(StringName(key))
