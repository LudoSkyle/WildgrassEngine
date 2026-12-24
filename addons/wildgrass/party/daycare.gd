## The day care, as the reference's: day cares by number, two Pokémon in
## each. Each step of the player, they gain an experience point, growing and
## learning their level's moves without a word; every 256 steps, two that
## can breed may lay an egg, made then from them. Every draw goes through
## the Pokémon maker's `random`.
class_name WgDaycareService
extends RefCounted

signal changed

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")
const _Bag := preload("res://addons/wildgrass/bag/bag.gd")

## What a Pokémon costs to take back, by level it gained there plus one.
const PRICE_RATE := 100
## A lay is tried each time the steps reach a multiple of this.
const STEPS_PER_TRY := 256
## The chance in 100 of an egg at each try: `[same species][same original
## trainer][Oval Charm]`.
## Why: Better than the reference: the main games go by the species, not by
## a shared egg group (Bulbapedia's and Poképédia's breeding pages; fandom's
## says the same species breeds quicker); the reference gave two species of
## one group the rates of one species.
const RATES := [[[50, 80], [20, 40]], [[70, 88], [50, 80]]]
## The values passed without a Destiny Knot (with one: the `rules` config).
const VALUES_PASSED := 3
## The stats in the order the reference draws their values: the second draw
## skips the first stat, the third the first two.
const VALUE_ORDER: Array[StringName] = [
	&"hp", &"defense", &"attack", &"speed", &"special_attack", &"special_defense"
]

## The words of a Pokémon in a day care: by its gender, its species'
## `{pokemon}` and `{level}` given.
const NAME_KEYS: Array[String] = [
	"wg.daycare.pokemon.none",
	"wg.daycare.pokemon.male",
	"wg.daycare.pokemon.female",
]

@warning_ignore("shadowed_global_identifier") var log: _Log
## The species that breeds with anything breeding.
var ditto: StringName = &"ditto"
## Ditto's egg group, and the one that never breeds.
var ditto_group := 13
var no_eggs_group := 15
## The chance in 100 the mother's ability slot is passed: its hidden
## ability's (the third), the others'.
var hidden_ability_chance := 60
var ability_chance := 80
## What Pokémon of no gender lay with Ditto, when not their own baby:
## `{species: baby}`. Without Ditto, they never breed.
var ditto_babies: Dictionary[StringName, StringName] = {&"phione": &"phione", &"manaphy": &"phione"}
## Mothers whose baby is drawn among several.
## Why: Better than the reference: only Nidoran and Volbeat with Illumise do
## so (Bulbapedia's gender counterparts, Poképédia's breeding page); the
## reference drew Tauros and Miltank too.
var drawn_babies: Dictionary[StringName, Array] = {
	&"nidoranf": [&"nidoranf", &"nidoranm"],
	&"nidoranm": [&"nidoranf", &"nidoranm"],
	&"volbeat": [&"volbeat", &"illumise"],
	&"illumise": [&"volbeat", &"illumise"],
}
## Mothers whose baby needs an incense held by a parent: `{species:
## [incense, baby]}`.
var incense_babies: Dictionary[StringName, Array] = {
	&"marill": [&"sea_incense", &"azurill"],
	&"azumarill": [&"sea_incense", &"azurill"],
	&"wobbuffet": [&"lax_incense", &"wynaut"],
	&"roselia": [&"rose_incense", &"budew"],
	&"roserade": [&"rose_incense", &"budew"],
	&"chimecho": [&"pure_incense", &"chingling"],
	&"sudowoodo": [&"rock_incense", &"bonsly"],
	&"mr_mime": [&"odd_incense", &"mime_jr"],
	&"mr_rime": [&"odd_incense", &"mime_jr"],
	&"chansey": [&"luck_incense", &"happiny"],
	&"blissey": [&"luck_incense", &"happiny"],
	&"snorlax": [&"full_incense", &"munchlax"],
	&"mantine": [&"wave_incense", &"mantyke"],
}
## Balls an egg never comes in: a Poké Ball instead.
## Why: Better than the reference: the Strange Ball is not passed either
## (Bulbapedia's and Poképédia's breeding pages).
var unpassed_balls: Array[StringName] = [&"master_ball", &"cherish_ball", &"strange_ball"]
var egg_ball: StringName = &"poke_ball"
## The item that makes eggs likelier, held in the bag.
var oval_charm: StringName = &"oval_charm"
var everstone: StringName = &"everstone"
var destiny_knot: StringName = &"destiny_knot"
## The power items: `{item: stat}`, its holder's value of that stat passed.
var power_items: Dictionary[StringName, StringName] = {
	&"power_weight": &"hp",
	&"power_belt": &"defense",
	&"power_bracer": &"attack",
	&"power_anklet": &"speed",
	&"power_lens": &"special_attack",
	&"power_band": &"special_defense",
}
## Pichu learns Volt Tackle when a parent holds a Light Ball.
var volt_tackle_baby: StringName = &"pichu"
var volt_tackle: StringName = &"volt_tackle"
var light_ball: StringName = &"light_ball"
## The player's steps, as the reference counts them: walking steps, not
## jumps, slides, nor steps a script makes.
var steps := 0

## The texts, for `name_text()`, and the story, for a day care a value
## names there.
var texts: WgTextsService
var story: WgStoryService

var _maker: _PokemonMaker
var _bag: _Bag
## `{number: {pokemon, levels, rate, baby, egg}}`.
var _daycares: Dictionary[int, Dictionary] = {}


func _init(logger: _Log, maker: _PokemonMaker, bag: _Bag) -> void:
	log = logger
	_maker = maker
	_bag = bag


## Leaves `pokemon` in day care `id`; false if it is full. Its level is kept
## for its price; with the second, the chance of an egg is worked out.
func store(id: int, pokemon: WgPokemon) -> bool:
	if pokemon == null or is_full(id):
		return false
	var daycare := _daycare(id)
	WgTemporaryForms.in_daycare(pokemon)
	(daycare["pokemon"] as Array).append(pokemon)
	(daycare["levels"] as Array).append(pokemon.level)
	if (daycare["pokemon"] as Array).size() == 2:
		_check_layable(daycare)
	changed.emit()
	return true


## Takes back the Pokémon at `index` of day care `id`, the other moving up;
## no egg comes any more, but one laid stays. Null if there is none.
## Why: Better than the reference: an egg is made as it is laid, so it can
## still be taken; taking the egg after a parent left crashed there.
func withdraw(id: int, index: int) -> WgPokemon:
	var found := pokemon_at(id, index)
	if found == null:
		return null
	var daycare: Dictionary = _daycares[id]
	(daycare["pokemon"] as Array).remove_at(index)
	(daycare["levels"] as Array).remove_at(index)
	daycare["rate"] = 0
	changed.emit()
	return found


## What taking back the Pokémon at `index` of day care `id` costs: 100 by
## level it gained there plus one; 0 if there is none.
func price(id: int, index: int) -> int:
	var found := pokemon_at(id, index)
	if found == null:
		return 0
	var levels: Array = _daycares[id]["levels"]
	return PRICE_RATE * (found.level - int(levels[index]) + 1)


## `{daycare:day care,index}` in a text: the Pokémon at `index` of the day
## care (its number, or the story value holding it: `variable_46`) as a
## choice names it, the reference's: its species, not its nickname, and its
## level, in its gender's words (`NAME_KEYS`); "" with none there.
func name_text(argument: String) -> String:
	var parts := argument.split(",")
	var named := parts[0].strip_edges()
	var id: Variant = named.to_int() if named.is_valid_int() else null
	if id == null and story != null and not named.is_empty():
		id = story.value(StringName(named))
	var index := parts[1].strip_edges() if parts.size() > 1 else ""
	var found := (
		pokemon_at(int(id), index.to_int())
		if (id is int or id is float) and index.is_valid_int() and texts != null
		else null
	)
	var species := found.species_data() if found != null else null
	if species == null:
		return ""
	return texts.label(
		NAME_KEYS[found.gender], {"pokemon": texts.label(species.name), "level": found.level}
	)


## The Pokémon at `index` of day care `id`; null if none.
func pokemon_at(id: int, index: int) -> WgPokemon:
	var listed: Array = _daycares[id]["pokemon"] if _daycares.has(id) else []
	return listed[index] if index >= 0 and index < listed.size() else null


func is_full(id: int) -> bool:
	return _daycares.has(id) and (_daycares[id]["pokemon"] as Array).size() > 1


## True if day care `id` holds no Pokémon.
## Why: Better than the reference: a day care never used is empty; the
## reference failed there.
func is_empty(id: int) -> bool:
	return not _daycares.has(id) or (_daycares[id]["pokemon"] as Array).is_empty()


func has_egg(id: int) -> bool:
	return _daycares.has(id) and _daycares[id]["egg"] != null


## The chance in 100 of an egg at each try in day care `id`.
## Why: Better than the reference: 0 for a day care never used; the
## reference failed there.
func egg_rate(id: int) -> int:
	return int(_daycares[id]["rate"]) if _daycares.has(id) else 0


## Takes the egg laid in day care `id`, the baby of the next one drawn
## again; null if none.
func take_egg(id: int) -> WgPokemon:
	if not has_egg(id):
		return null
	var daycare: Dictionary = _daycares[id]
	var egg: WgPokemon = daycare["egg"]
	daycare["egg"] = null
	if (daycare["pokemon"] as Array).size() == 2:
		_check_layable(daycare)
	changed.emit()
	return egg


## A step of the player ended: `counted` if the reference counts it. Each
## Pokémon gains an experience point; when the steps are a multiple of 256,
## each day care that may tries to lay.
func step(counted: bool) -> void:
	if counted:
		steps += 1
	var tries := steps % STEPS_PER_TRY == 0
	for id: int in _daycares:
		var daycare: Dictionary = _daycares[id]
		for pokemon: WgPokemon in daycare["pokemon"]:
			_raise(pokemon)
		if tries:
			_try_to_lay(daycare)


## Every day care, the steps: a part of the saved game.
func state() -> Dictionary:
	var saved := {}
	for id: int in _daycares:
		var daycare: Dictionary = _daycares[id]
		var egg: Variant = daycare["egg"]
		saved[str(id)] = {
			"pokemon":
			(daycare["pokemon"] as Array).map(
				func(held: WgPokemon) -> Dictionary: return held.to_data()
			),
			"levels": (daycare["levels"] as Array).duplicate(),
			"rate": daycare["rate"],
			"baby": str(daycare["baby"]),
			"egg": (egg as WgPokemon).to_data() if egg is WgPokemon else null,
		}
	return {"steps": steps, "daycares": saved}


func restore(saved: Dictionary) -> void:
	_daycares.clear()
	steps = int(saved.get("steps", 0))
	var listed: Variant = saved.get("daycares", {})
	for key: Variant in listed if listed is Dictionary else {}:
		if not listed[key] is Dictionary or not str(key).is_valid_int():
			continue
		var entry: Dictionary = listed[key]
		var daycare := _daycare(int(str(key)))
		var held: Variant = entry.get("pokemon", [])
		var levels: Array = entry.get("levels") if entry.get("levels") is Array else []
		for at: int in (held as Array).size() if held is Array else 0:
			if not held[at] is Dictionary:
				continue
			(daycare["pokemon"] as Array).append(_restored(held[at]))
			(daycare["levels"] as Array).append(int(levels[at]) if at < levels.size() else 1)
		daycare["rate"] = int(entry.get("rate", 0))
		daycare["baby"] = StringName(str(entry.get("baby", "")))
		var egg: Variant = entry.get("egg")
		daycare["egg"] = _restored(egg) if egg is Dictionary else null
	changed.emit()


## A new game: no day care used, no step.
func reset() -> void:
	_daycares.clear()
	steps = 0
	changed.emit()


func _daycare(id: int) -> Dictionary:
	if not _daycares.has(id):
		_daycares[id] = {"pokemon": [], "levels": [], "rate": 0, "baby": &"", "egg": null}
	return _daycares[id]


func _restored(data: Dictionary) -> WgPokemon:
	var made := WgPokemon.from_data(data)
	if not _maker.bind(made):
		log.warn(&"daycare", "the Pokémon's species '%s' is not in the game" % made.species)
	return made


## One experience point, as the reference's: a level gained teaches that
## level's moves, the first one forgotten past four, without a word.
func _raise(pokemon: WgPokemon) -> void:
	for grown: Dictionary in pokemon.gain_experience(1):
		var form := pokemon.form_data()
		for entry: Dictionary in form.moves if form != null else []:
			if entry.get("how") == &"level" and int(entry.get("level", 0)) == grown["level"]:
				pokemon.learn(StringName(str(entry["move"])))


func _try_to_lay(daycare: Dictionary) -> void:
	if daycare["egg"] != null or _maker.draw(0, 99) >= int(daycare["rate"]):
		return
	daycare["egg"] = _egg(daycare)
	changed.emit()


## The chance of an egg and its baby, for the two in `daycare`.
func _check_layable(daycare: Dictionary) -> void:
	var parents := _parents(daycare["pokemon"])
	var father: WgPokemon = parents[0]
	var mother: WgPokemon = parents[1]
	daycare["rate"] = _rate(father, mother)
	daycare["baby"] = &""
	if daycare["rate"] == 0:
		return
	daycare["baby"] = _baby(father, mother)
	if (daycare["baby"] as StringName).is_empty() or _maker.find_species(daycare["baby"]) == null:
		daycare["baby"] = &""
		daycare["rate"] = 0


## `[father, mother]`, as the reference sorts them: a female or Ditto is
## the father only paired with the other.
func _parents(pair: Array) -> Array[WgPokemon]:
	var first: WgPokemon = pair[0]
	var second: WgPokemon = pair[1]
	if first.gender == WgPokemon.Gender.FEMALE or second.species == ditto:
		return [second, first]
	return [first, second]


func _rate(father: WgPokemon, mother: WgPokemon) -> int:
	if father.species == ditto and mother.species == ditto:
		return 0
	# Why: Better than the reference: a Pokémon breeds with one of the other
	# gender, or Ditto (Bulbapedia's, Poképédia's and fandom's breeding
	# pages); the reference let two of no gender, or a male and one of no
	# gender, breed.
	var genders := [father.gender, mother.gender]
	if (
		ditto not in [father.species, mother.species]
		and (WgPokemon.Gender.MALE not in genders or WgPokemon.Gender.FEMALE not in genders)
	):
		return 0
	var father_data := father.form_data()
	var mother_data := mother.form_data()
	if father_data == null or mother_data == null:
		return 0
	if no_eggs_group in father_data.egg_groups or no_eggs_group in mother_data.egg_groups:
		return 0
	var shared := mother_data.egg_groups.any(
		func(group: int) -> bool: return group in father_data.egg_groups
	)
	if (
		not shared
		and ditto_group not in father_data.egg_groups
		and ditto_group not in mother_data.egg_groups
	):
		return 0
	var same_species := int(father.species == mother.species)
	var same_trainer := int(father.trainer_id == mother.trainer_id)
	var charm := int(_bag != null and _bag.has(oval_charm))
	return RATES[same_species][same_trainer][charm]


## The species in the egg of `mother` (or the one with Ditto): its
## baby; Phione with Ditto; one drawn for some; an incense's baby.
func _baby(father: WgPokemon, mother: WgPokemon) -> StringName:
	if ditto_babies.has(mother.species):
		return ditto_babies[mother.species]
	if drawn_babies.has(mother.species):
		var drawn: Array = drawn_babies[mother.species]
		return drawn[_maker.draw(0, drawn.size() - 1)]
	if incense_babies.has(mother.species):
		var incense: Array = incense_babies[mother.species]
		if incense[0] in [father.held_item, mother.held_item]:
			return incense[1]
	var data := mother.form_data()
	return data.baby if data != null else &""


## The egg of `daycare`'s two, made as it is laid: their ball, form,
## nature, ability, moves and values passed down; it holds nothing.
func _egg(daycare: Dictionary) -> WgPokemon:
	var parents := _parents(daycare["pokemon"])
	var father: WgPokemon = parents[0]
	var mother: WgPokemon = parents[1]
	var mother_data := mother.form_data()
	var made := _maker.make(
		daycare["baby"], 1, {"form": mother_data.baby_form if mother_data != null else 0}
	)
	if made == null:
		return null
	made.ball = _ball(father, mother)
	_pass_nature(made, father, mother)
	_pass_ability(made, father, mother)
	_pass_moves(made, father, mother)
	_pass_values(made, father, mother)
	_maker.make_egg(made)
	return made


## The mother's ball, or the one not Ditto's; of one species, either
## parent's, one in two. A Master, Cherish or Strange Ball: a Poké Ball.
## Why: Better than the reference: of one species, the father's ball may be
## passed too (Bulbapedia's and Poképédia's breeding pages); the reference
## always took the mother's. The `rules` config's `egg_ball` may give a
## mother's only, or always a Poké Ball.
func _ball(father: WgPokemon, mother: WgPokemon) -> StringName:
	var rule := _maker.rules().egg_ball
	if (
		rule == WgRulesConfig.EggBall.POKE_BALL
		or (rule == WgRulesConfig.EggBall.MOTHER and mother.gender != WgPokemon.Gender.FEMALE)
	):
		return egg_ball
	var passed := mother.ball
	if (
		rule == WgRulesConfig.EggBall.EITHER
		and father.species == mother.species
		and _maker.draw(0, 1) == 0
	):
		passed = father.ball
	return egg_ball if passed in unpassed_balls else passed


## The nature of the one holding an Everstone, at the `rules` config's
## `everstone_chance`; at 100, nothing is drawn for it.
func _pass_nature(made: WgPokemon, father: WgPokemon, mother: WgPokemon) -> void:
	var chance := _maker.rules().everstone_chance
	if (
		everstone in [father.held_item, mother.held_item]
		and chance < 100
		and _maker.draw(0, 99) >= chance
	):
		return
	if father.held_item == everstone and mother.held_item == everstone:
		made.nature = father.nature if _maker.draw(0, 99) < 50 else mother.nature
	elif father.held_item == everstone:
		made.nature = father.nature
	elif mother.held_item == everstone:
		made.nature = mother.nature


## The mother's ability slot: 60 in 100 for its hidden ability, 80 for the
## others. With Ditto, the hidden one only if the `rules` config says so.
func _pass_ability(made: WgPokemon, father: WgPokemon, mother: WgPokemon) -> void:
	var mother_data := mother.form_data()
	var slot := mother_data.abilities.find(mother.ability) if mother_data != null else -1
	if slot == -1:
		return
	if (
		slot == 2
		and ditto in [father.species, mother.species]
		and not _maker.rules().hidden_ability_with_ditto
	):
		return
	var chance := hidden_ability_chance if slot == 2 else ability_chance
	if _maker.draw(0, 99) >= chance:
		return
	var data := made.form_data()
	made.ability_index = slot
	made.ability = data.abilities[slot] if data != null and slot < data.abilities.size() else &""


## The level moves both parents know, then the egg moves one knows, then
## Volt Tackle; each learnt, the first forgotten past four.
func _pass_moves(made: WgPokemon, father: WgPokemon, mother: WgPokemon) -> void:
	var data := made.form_data()
	if data == null:
		return
	for move in data.learnable([&"level"]):
		if (
			father.form_data() != null
			and mother.form_data() != null
			and move in father.form_data().learnable([&"level"])
			and move in mother.form_data().learnable([&"level"])
			and father.knows(move)
			and mother.knows(move)
		):
			made.learn(move)
	for move in data.learnable([&"egg"]):
		if father.knows(move) or mother.knows(move):
			made.learn(move)
	if made.species == volt_tackle_baby and light_ball in [father.held_item, mother.held_item]:
		made.learn(volt_tackle)


## The values passed: as many stats as the `rules` config says, five, drawn
## apart with a Destiny Knot, else the
## reference's three draws, each from a parent drawn; then a power item's.
func _pass_values(made: WgPokemon, father: WgPokemon, mother: WgPokemon) -> void:
	var parents: Array[WgPokemon] = [father, mother]
	var knotted := _maker.rules().destiny_knot_values
	if knotted > 0 and destiny_knot in [father.held_item, mother.held_item]:
		var stats := VALUE_ORDER.duplicate()
		for count in knotted:
			var stat: StringName = stats.pop_at(_maker.draw(0, stats.size() - 1))
			made.ivs[stat] = int(parents[_maker.draw(0, 1)].ivs.get(stat, 0))
	else:
		for count in VALUES_PASSED:
			var stat: StringName = VALUE_ORDER[_maker.draw(count, VALUE_ORDER.size() - 1)]
			made.ivs[stat] = int(parents[_maker.draw(0, 1)].ivs.get(stat, 0))
	# Why: Better than the reference: with a power item on each parent, one
	# of them passes its stat (Bulbapedia's and Poképédia's breeding pages);
	# the reference passed both.
	var holders := parents.filter(
		func(parent: WgPokemon) -> bool: return power_items.has(parent.held_item)
	)
	if holders.is_empty():
		return
	var holder: WgPokemon = holders[_maker.draw(0, holders.size() - 1)]
	var power_stat: StringName = power_items[holder.held_item]
	made.ivs[power_stat] = int(holder.ivs.get(power_stat, 0))
