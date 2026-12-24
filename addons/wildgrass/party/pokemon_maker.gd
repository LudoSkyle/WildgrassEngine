## Makes Pokémon as the reference does, and binds each to the game's data:
## its species, its nature, the moves. Every draw goes through `random`.
class_name WgPokemonService
extends RefCounted

## A Pokémon was made (`make()`), drawn and bound.
signal pokemon_made(pokemon: WgPokemon)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const _Natures := preload("res://addons/wildgrass/pokemon/natures.gd")
const _Moves := preload("res://addons/wildgrass/pokemon/moves.gd")
const _Bag := preload("res://addons/wildgrass/bag/bag.gd")
const _Trainer := preload("res://addons/wildgrass/party/trainer.gd")
const _Zones := preload("res://addons/wildgrass/maps/zones.gd")

## A code is drawn below this.
const CODE_RANGE := 0xFFFFFFFF
## The item that gives more tries at a shiny code.
const SHINY_CHARM := &"shiny_charm"
## How many tries the shiny charm adds.
const SHINY_CHARM_TRIES := 2
## The draw from 0 to 99 below which the ability is the first, the second;
## else the third.
const ABILITY_CHANCES: Array[int] = [49, 98, 100]
## The items giving Giratina its Origin form.
const ORIGIN_ITEMS: Array[StringName] = [&"griseous_orb", &"griseous_core"]
## The items giving each form, at the form's place, as the reference's
## (empty: no item gives it), read by `item_form()`.
const ITEM_FORMS: Dictionary[StringName, Array] = {
	&"genesect": [&"", &"burn_drive", &"chill_drive", &"douse_drive", &"shock_drive"],
	&"arceus":
	[
		&"",
		&"flame_plate",
		&"splash_plate",
		&"zap_plate",
		&"meadow_plate",
		&"icicle_plate",
		&"fist_plate",
		&"toxic_plate",
		&"earth_plate",
		&"sky_plate",
		&"mind_plate",
		&"insect_plate",
		&"stone_plate",
		&"spooky_plate",
		&"draco_plate",
		&"iron_plate",
		&"dread_plate",
		&"pixie_plate",
	],
	&"silvally":
	[
		&"",
		&"fighting_memory",
		&"flying_memory",
		&"poison_memory",
		&"ground_memory",
		&"rock_memory",
		&"bug_memory",
		&"ghost_memory",
		&"steel_memory",
		&"",
		&"fire_memory",
		&"water_memory",
		&"grass_memory",
		&"electric_memory",
		&"psychic_memory",
		&"ice_memory",
		&"dragon_memory",
		&"dark_memory",
		&"fairy_memory",
	],
	&"dialga": [&"", &"adamant_crystal"],
	&"palkia": [&"", &"lustrous_globe"],
	&"zacian": [&"", &"rusted_sword"],
	&"zamazenta": [&"", &"rusted_shield"],
	&"ogerpon": [&"", &"wellspring_mask", &"hearthflame_mask", &"cornerstone_mask"],
}
## Burmy's cloaks: Plant, Sandy, Trash.
const BURMY_PLANT := 0
const BURMY_SANDY := 1
const BURMY_TRASH := 2
## Species whose form, when none is given, is drawn from the Pokémon:
## `{species: Callable(pokemon) -> form}`. Unown's follows its code,
## Meowstic's its gender, Burmy's the place it is made at (`where`),
## Deerling's and Sawsbuck's the season (`date`).
var form_rules: Dictionary[StringName, Callable] = {
	&"unown": func(pokemon: WgPokemon) -> int: return pokemon.code % 28,
	&"meowstic":
	func(pokemon: WgPokemon) -> int: return 1 if pokemon.gender == WgPokemon.Gender.FEMALE else 0,
	# Through the Pokémon's maker: a rule holding this one would keep it.
	&"burmy": func(pokemon: WgPokemon) -> int: return burmy_form(pokemon.maker._where()),
	&"deerling": func(pokemon: WgPokemon) -> int: return season_form(pokemon.maker._date()),
	&"sawsbuck": func(pokemon: WgPokemon) -> int: return season_form(pokemon.maker._date()),
}
## Species whose form of `form_rules` is worked out again as a game is
## loaded, as the reference's: Deerling's and Sawsbuck's season.
var loaded_forms: Array[StringName] = [&"deerling", &"sawsbuck"]
## Species whose form follows their moves, worked out again whenever one is
## learnt, forgotten or replaced, as it is made too (`follow_moves()` of
## `WgPokemon`): `{species: Callable(pokemon) -> form}`. Keldeo is form 1
## while it knows Secret Sword.
var move_form_rules: Dictionary[StringName, Callable] = {
	&"keldeo": func(pokemon: WgPokemon) -> int: return 1 if pokemon.knows(&"secret_sword") else 0,
}
## Species whose form follows their held item, worked out again whenever
## it is given or taken, as it is made too (`follow_item()` of
## `WgPokemon`), as the reference's: `{species: Callable(pokemon) -> form}`.
## Giratina is form 1 (Origin) holding one of `ORIGIN_ITEMS`, Dialga
## holding Adamant Crystal, Palkia holding Lustrous Globe; Genesect, Arceus,
## Silvally, Zacian, Zamazenta and Ogerpon take the form of their drive,
## plate, memory, rusted sword or shield, or mask, its place in
## `ITEM_FORMS`; anything else, form 0.
var item_form_rules: Dictionary[StringName, Callable] = {
	&"giratina":
	func(pokemon: WgPokemon) -> int: return 1 if pokemon.held_item in ORIGIN_ITEMS else 0,
	&"dialga": func(pokemon: WgPokemon) -> int: return item_form(&"dialga", pokemon),
	&"palkia": func(pokemon: WgPokemon) -> int: return item_form(&"palkia", pokemon),
	&"genesect": func(pokemon: WgPokemon) -> int: return item_form(&"genesect", pokemon),
	&"arceus": func(pokemon: WgPokemon) -> int: return item_form(&"arceus", pokemon),
	&"silvally": func(pokemon: WgPokemon) -> int: return item_form(&"silvally", pokemon),
	&"zacian": func(pokemon: WgPokemon) -> int: return item_form(&"zacian", pokemon),
	&"zamazenta": func(pokemon: WgPokemon) -> int: return item_form(&"zamazenta", pokemon),
	&"ogerpon": func(pokemon: WgPokemon) -> int: return item_form(&"ogerpon", pokemon),
}

## The forms a fusion gives, as the reference's (`fuse()` of
## `WgPartyService`): `{species: {species fused into it: form}}`; separated,
## form 0.
var fusion_forms: Dictionary[StringName, Dictionary] = {
	&"kyurem": {&"zekrom": 1, &"reshiram": 2},
	&"necrozma": {&"solgaleo": 1, &"lunala": 2},
	&"calyrex": {&"glastrier": 1, &"spectrier": 2},
}
## The moves a fusion changes, as the main games' Kyurem's:
## `{species: {species fused into it: {move it knows: move it becomes}}}`;
## separated, each back.
var fusion_moves: Dictionary[StringName, Dictionary] = {
	&"kyurem":
	{
		&"zekrom": {&"scary_face": &"fusion_bolt", &"glaciate": &"freeze_shock"},
		&"reshiram": {&"scary_face": &"fusion_flare", &"glaciate": &"ice_burn"},
	},
}

@warning_ignore("shadowed_global_identifier") var log: _Log
## Every draw; a test or a judge seeds it.
var random := RandomNumberGenerator.new()
## Gives the time a Pokémon is caught at, in seconds since 1970.
var now := func() -> int: return int(Time.get_unix_time_from_system())
## Where a Pokémon is made, for Burmy's cloak: `{place, outside}`, the
## battle place under the player (`place_at()` of `WgEncountersService`)
## and whether the map is outside; empty when unknown. The game sets it.
var where := Callable()
## Today's `{month, day}`, for Deerling's season: the player's calendar's;
## a game on its own calendar (Studio's game clock) sets it.
var date := func() -> Dictionary: return Time.get_date_dict_from_system()
## The highest level a Pokémon may reach now: the `pokemon` config's
## `max_level` at a new game; a game may change it. Kept by the save.
var level_limit := 100

var _config: _ConfigRegistry
var _species: _SpeciesData
var _natures: _Natures
var _eggs: Dictionary[StringName, Texture2D] = {}
var _moves: _Moves
var _bag: _Bag
var _trainer: _Trainer
var _zones: _Zones
var _warned: Dictionary[String, bool] = {}


## Burmy's cloak where it is made, as the reference's: Trash on bare
## ground inside, Plant in grass, Sandy anywhere else (a cave, sand, water,
## bare ground outside). `at`: `{place, outside}` (`where`); empty, Sandy.
static func burmy_form(at: Dictionary) -> int:
	var place := StringName(str(at.get("place", "")))
	if place == &"grass":
		return BURMY_PLANT
	if place.is_empty() and at.has("outside") and not bool(at["outside"]):
		return BURMY_TRASH
	return BURMY_SANDY


## Deerling's and Sawsbuck's season on `today` (`{month, day}`), as the
## reference's: Spring (0) from March 21, Summer (1) from June 21, Autumn
## (2) from September 21, Winter (3) from December 21. A month past 12 (a
## game calendar's 13th), Spring.
static func season_form(today: Dictionary) -> int:
	var month := int(today.get("month", 1))
	var late := int(today.get("day", 1)) >= 21
	match month:
		1, 2:
			return 3
		3:
			return 0 if late else 3
		6:
			return 1 if late else 0
		7, 8:
			return 1
		9:
			return 2 if late else 1
		10, 11:
			return 2
		12:
			return 3 if late else 2
	return 0


## Each of `pokemon`, of a game just loaded, takes the form its rule gives
## it now, if its species is one of `loaded_forms`.
func settle_loaded(pokemon: Array[WgPokemon]) -> void:
	for each: WgPokemon in pokemon:
		if each != null and each.species in loaded_forms and form_rules.has(each.species):
			each.set_form(int(form_rules[each.species].call(each)))


func _where() -> Dictionary:
	var found: Variant = where.call() if where.is_valid() else {}
	return found if found is Dictionary else {}


func _date() -> Dictionary:
	var found: Variant = date.call() if date.is_valid() else {}
	return found if found is Dictionary else {}


## The form `pokemon`'s held item gives its species (`species` of
## `ITEM_FORMS`): the item's place there; 0 for any other item or none.
static func item_form(species: StringName, pokemon: WgPokemon) -> int:
	var items: Array = ITEM_FORMS.get(species, [])
	return maxi(items.find(pokemon.held_item), 0)


func _init(
	logger: _Log,
	config_registry: _ConfigRegistry,
	species: _SpeciesData,
	natures: _Natures,
	moves: _Moves,
	bag: _Bag,
	trainer: _Trainer,
	zones: _Zones
) -> void:
	log = logger
	_config = config_registry
	_species = species
	_natures = natures
	_moves = moves
	_bag = bag
	_trainer = trainer
	_zones = zones


func config() -> WgPokemonConfig:
	return _config.get_config(&"pokemon") as WgPokemonConfig


## The rules that change with the generation.
func rules() -> WgRulesConfig:
	return _config.get_config(&"rules") as WgRulesConfig


## A Pokémon of `species` at `level`, made as the reference makes it, bound.
## `options` gives what is not to be drawn: `shiny` (bool), `shiny_rate`
## (shiny once in so many tries, -1 never; the `rules` config's by
## default, 4096; a wild entry's or its config's), `shiny_tries` (tries added to
## the Shiny Charm's: a fishing chain's), `shiny_chance` (from 0 to 1: one
## more draw after the code's, shiny if below it, as a Studio group's
## rate; `shiny` false still wins), `form`, `nickname`, `ball`,
## `caught_at`, `caught_level`, `caught_in`, `trainer_name`, `trainer_id`,
## `gender` (`WgPokemon.Gender`), `friendship`, `evs` and `ivs` (`{stat:
## value}`), `conditions`, `nature` (a number or a nature's id), `moves`
## (move ids, replacing from the first; null leaves one; an empty id takes
## it away, those after it moving up; one already known moves there, never
## twice), `held_item` (empty: none), `ability`,
## `pokerus`, `egg_how`, `egg_in`, `egg_at`, `catch_rate` (its own, 0 to
## 255). Null, logged, if the species is unknown.
func make(species_id: StringName, level: int, options := {}) -> WgPokemon:
	var species := _species.find(species_id)
	if species == null or species.forms.is_empty():
		return null
	var pokemon := WgPokemon.new()
	pokemon.species = species_id
	pokemon.maker = self
	# 1. Its code, its shininess.
	_draw_code(
		pokemon,
		int(options.get("shiny_rate", rules().shiny_rate)),
		int(options.get("shiny_tries", 0))
	)
	# Drawn only when given: the other draws stay as they were.
	if options.has("shiny_chance") and float(options["shiny_chance"]) > random.randf():
		pokemon.set_shiny(true)
	if options.has("shiny"):
		pokemon.set_shiny(bool(options["shiny"]))
	# 2. Its level.
	pokemon.level = maxi(level, 1)
	# 3. Its form, its experience.
	var form := int(options.get("form", -1))
	if form == -1 and not form_rules.has(species_id):
		form = 0
	pokemon.form = form if form != -1 and species.find_form(form) != null else 0
	pokemon.experience = WgExperience.total(form_of(pokemon).growth_rate, pokemon.level)
	# 4. Its catch, its gender.
	_catch(pokemon, options)
	var data := form_of(pokemon)
	pokemon.gender = _gender(data, options)
	if form == -1:
		var ruled := int(form_rules[species_id].call(pokemon))
		pokemon.form = ruled if species.find_form(ruled) != null else 0
		data = form_of(pokemon)
		pokemon.experience = WgExperience.total(data.growth_rate, pokemon.level)
	# 5. Its friendship, efforts, values, conditions, nature, HP.
	pokemon.friendship = int(options.get("friendship", data.base_friendship))
	for stat in WgPokemon.STATS:
		pokemon.evs[stat] = int((options.get("evs", {}) as Dictionary).get(stat, 0))
	for stat in WgPokemon.STATS:
		var given: Variant = (options.get("ivs", {}) as Dictionary).get(stat)
		pokemon.ivs[stat] = clampi(int(given) if given != null else draw(0, 31), 0, 31)
	for condition in WgPokemon.CONDITIONS:
		pokemon.conditions[condition] = int(
			(options.get("conditions", {}) as Dictionary).get(condition, 0)
		)
	pokemon.nature = _nature_number(pokemon, options)
	pokemon.hp = pokemon.max_hp()
	# 6. Its moves.
	_learn_by_level(pokemon, data)
	var given_moves: Array = options.get("moves", [])
	var taken: Array[WgMoveSlot] = []
	for index in mini(given_moves.size(), WgPokemon.MOVES):
		if given_moves[index] == null:
			continue
		var move := StringName(str(given_moves[index]))
		if move.is_empty():
			if index < pokemon.moves.size():
				taken.append(pokemon.moves[index])
		else:
			_replace_move(pokemon, index, move)
	for slot in taken:
		pokemon.moves.erase(slot)
	# 7. Its held item.
	pokemon.held_item = (
		StringName(str(options["held_item"])) if options.has("held_item") else _held_item(data)
	)
	# 8. Its ability.
	if options.has("ability"):
		pokemon.ability = StringName(str(options["ability"]))
	else:
		var draw := draw(0, 99)
		var index := ABILITY_CHANCES.find_custom(func(chance: int) -> bool: return chance > draw)
		pokemon.ability_index = index
		pokemon.ability = data.abilities[index] if index < data.abilities.size() else &""
	pokemon.pokerus = int(options.get("pokerus", 0))
	pokemon.egg_how = StringName(str(options.get("egg_how", "")))
	pokemon.egg_in = StringName(str(options.get("egg_in", "")))
	pokemon.egg_at = int(options.get("egg_at", 0))
	if options.has("catch_rate"):
		pokemon.own_catch_rate = clampi(int(options["catch_rate"]), 0, 255)
	# 9. Its form, if its moves give it.
	pokemon.follow_moves()
	pokemon.follow_item()
	pokemon_made.emit(pokemon)
	return pokemon


## A number drawn from `from` to `to`, both included: every draw of a
## Pokémon goes through here. A span past 31 bits is drawn on 32.
func draw(from: int, to: int) -> int:
	if to - from < 0x7FFFFFFF:
		return random.randi_range(from, to)
	var drawn := random.randi()
	while drawn > to - from:
		drawn = random.randi()
	return from + drawn


## The form a group's row gives (a trainer's Pokémon, a wild encounter's),
## as the reference's groups: `form` itself, but -1 for a species with no
## form rule (`form_rules`) is drawn among its forms below 30. -1 is kept
## for one with a rule, or an unknown species: `make()` then decides.
func group_form(species_id: StringName, form: int) -> int:
	var species := _species.find(species_id)
	if form != -1 or form_rules.has(species_id) or species == null:
		return form
	var forms: Array[int] = []
	for found: WgSpeciesForm in species.forms:
		if found.form < 30:
			forms.append(found.form)
	return forms[draw(0, forms.size() - 1)] if not forms.is_empty() else form


## Binds `pokemon` to the game's data; true if its species is known.
func bind(pokemon: WgPokemon) -> bool:
	pokemon.maker = self
	return _species.has(pokemon.species)


## The game's egg picture of `kind` (`icon`, `front`), the `pokemon`
## config's `egg_pictures` (a resource, or a picture file); null if none
## (feature 30). Read once.
func egg_picture(kind: StringName) -> Texture2D:
	if not _eggs.has(kind):
		var path := str(config().egg_pictures.get(String(kind), ""))
		var found: Texture2D = null
		if not path.is_empty() and ResourceLoader.exists(path):
			found = load(path) as Texture2D
		elif not path.is_empty() and FileAccess.file_exists(path):
			found = ImageTexture.create_from_image(Image.load_from_file(path))
		_eggs[kind] = found
	return _eggs[kind]


## Species `id`; null if unknown.
func find_species(id: StringName) -> WgSpecies:
	return _species.find(id)


func species_of(pokemon: WgPokemon) -> WgSpecies:
	return _species.find(pokemon.species)


func form_of(pokemon: WgPokemon) -> WgSpeciesForm:
	return _species.form(pokemon.species, pokemon.form)


func nature_of(pokemon: WgPokemon) -> WgNature:
	return _natures.of_number(pokemon.nature)


func move_of(move: StringName) -> WgMove:
	return _moves.find(move)


func state() -> Dictionary:
	return {"level_limit": level_limit}


func restore(saved: Dictionary) -> void:
	level_limit = int(saved.get("level_limit", config().max_level))


func reset() -> void:
	level_limit = config().max_level


## Draws `pokemon`'s code, again with the shiny charm, until a try is
## shiny: once in `rate` (a wild entry's own, or its config's; the
## reference's 4096 by default), -1 never. The code says it: its low 16
## bits, rewritten only when the rate is not the reference's.
func _draw_code(pokemon: WgPokemon, rate: int, more_tries: int) -> void:
	var shiny := false
	for _try in _shiny_tries() + maxi(more_tries, 0):
		pokemon.code = draw(0, CODE_RANGE - 1)
		shiny = rate > 0 and (pokemon.code & 0xFFFF) * rate < 0x10000
		if shiny:
			break
	if pokemon.is_shiny() != shiny:
		pokemon.set_shiny(shiny)


func _shiny_tries() -> int:
	return 1 + (SHINY_CHARM_TRIES if _bag != null and _bag.count(SHINY_CHARM) > 0 else 0)


func _catch(pokemon: WgPokemon, options: Dictionary) -> void:
	pokemon.ball = StringName(str(options.get("ball", "poke_ball")))
	pokemon.caught_at = int(options["caught_at"]) if options.has("caught_at") else int(now.call())
	pokemon.caught_level = int(options.get("caught_level", pokemon.level))
	var zone := _zones.current() if _zones != null else null
	pokemon.caught_in = (
		StringName(str(options["caught_in"]))
		if options.has("caught_in")
		else (zone.id if zone != null else &"")
	)
	pokemon.trainer_id = int(options.get("trainer_id", _trainer.id))
	pokemon.trainer_name = str(options.get("trainer_name", _trainer.name))
	pokemon.caught_by_player = (
		pokemon.trainer_id == _trainer.id and pokemon.trainer_name == _trainer.name
	)
	pokemon.nickname = str(options.get("nickname", ""))


## Makes `pokemon` an egg, as the reference's: hatching after its form's
## steps, holding nothing, got `how` (`&"received"`, `&"found"`) in the
## zone the player is in, now; an `egg_in` or `egg_at` it has is kept.
## Why: better than the reference, which takes the zone the player is in
## over a script's `egg_in`.
func make_egg(pokemon: WgPokemon, how: StringName = &"received") -> void:
	var form := pokemon.form_data()
	pokemon.steps_left = maxi(form.hatch_steps if form != null else 1, 1)
	pokemon.held_item = &""
	pokemon.egg_how = how
	var zone := _zones.current() if _zones != null else null
	if pokemon.egg_in.is_empty() and zone != null:
		pokemon.egg_in = zone.id
	if pokemon.egg_at == 0:
		pokemon.egg_at = int(now.call())


## Ends the egg `pokemon`, as the reference's: no step left, caught now at
## its level in the zone the player is in, by the player; its ball and
## name kept.
func hatch(pokemon: WgPokemon) -> void:
	pokemon.steps_left = 0
	_catch(pokemon, {"ball": pokemon.ball, "nickname": pokemon.nickname})


## Given, else drawn by the species' rate; its rate wins at -1, 0 and 100.
func _gender(data: WgSpeciesForm, options: Dictionary) -> WgPokemon.Gender:
	var gender := (
		int(options["gender"])
		if options.has("gender")
		else (WgPokemon.Gender.FEMALE if draw(0, 99) < data.female_rate else WgPokemon.Gender.MALE)
	)
	if data.female_rate == -1:
		return WgPokemon.Gender.NONE
	if data.female_rate == 0:
		return WgPokemon.Gender.MALE
	if data.female_rate == 100:
		return WgPokemon.Gender.FEMALE
	return clampi(gender, 0, 2) as WgPokemon.Gender


## The number given, or a nature's id given, else the code's high 16 bits;
## modulo the natures' count.
func _nature_number(pokemon: WgPokemon, options: Dictionary) -> int:
	var count := maxi(_natures.count(), 1)
	var given: Variant = options.get("nature")
	if given is String or given is StringName:
		var found := _natures.find(StringName(given))
		given = found.number if found != null else null
	return (int(given) if given != null else pokemon.code >> 16) % count


## The moves learnt by level, from 0 to its level, the highest first, each
## once, until `MOVES`; then in level order. Moves of one level keep the
## species' order; a move the game does not have is left out, logged once.
func _learn_by_level(pokemon: WgPokemon, data: WgSpeciesForm) -> void:
	var by_level: Array[Dictionary] = []
	for index in data.moves.size():
		var entry: Dictionary = data.moves[index]
		if (
			entry.get("how") == &"level"
			and int(entry.get("level", 0)) >= 0
			and int(entry.get("level", 0)) <= pokemon.level
		):
			by_level.append(
				{"move": StringName(str(entry["move"])), "level": int(entry["level"]), "at": index}
			)
	by_level.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return a["level"] > b["level"] if a["level"] != b["level"] else a["at"] > b["at"]
	)
	var chosen: Array[WgMoveSlot] = []
	for entry in by_level:
		var move: StringName = entry["move"]
		if (
			chosen.size() >= WgPokemon.MOVES
			or chosen.any(func(slot: WgMoveSlot) -> bool: return slot.move == move)
		):
			continue
		var found := _moves.find(move)
		if found == null:
			continue
		chosen.append(WgMoveSlot.of(move, found.pp))
		if move not in pokemon.learnt_moves:
			pokemon.learnt_moves.append(move)
	chosen.reverse()
	pokemon.moves = chosen


## Puts `move` at `index`, or after the last. A move it knows elsewhere is
## never there twice: it moves to `index`, the one there taking its place;
## past the last, it stays where it is. The reference keeps both.
func _replace_move(pokemon: WgPokemon, index: int, move: StringName) -> void:
	var found := _moves.find(move)
	if found == null:
		return
	var slot := WgMoveSlot.of(move, found.pp)
	var known := pokemon.moves.find_custom(
		func(known_slot: WgMoveSlot) -> bool: return known_slot.move == move
	)
	if index >= pokemon.moves.size():
		if known == -1:
			pokemon.moves.append(slot)
	else:
		if known != -1:
			pokemon.moves[known] = pokemon.moves[index]
		pokemon.moves[index] = slot
	if move not in pokemon.learnt_moves:
		pokemon.learnt_moves.append(move)


## A draw from 0 to 99 walking down the species' chances.
func _held_item(data: WgSpeciesForm) -> StringName:
	var draw := float(draw(0, 99))
	for held: Dictionary in data.held_items:
		var chance := float(held.get("chance", 0))
		if draw < chance:
			return StringName(str(held.get("item", "")))
		draw -= chance
	return &""
