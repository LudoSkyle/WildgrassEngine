## The debug tools' Pokémon editor, on the `engine` page: a Pokémon of the
## party or of a box, its species, form, level, IVs, EVs, nature, ability,
## moves, held item and shininess changed one by one, in the game's state.
extends RefCounted

const _Debug := preload("res://addons/wildgrass/debug/debug.gd")
const _PickLines := preload("res://addons/wildgrass/debug/pick_lines.gd")

const MAX_IV := 31
## Each stat's word, the summary's.
const STAT_WORDS: Dictionary[StringName, String] = {
	&"hp": "wg.summary.hp",
	&"attack": "wg.summary.attack",
	&"defense": "wg.summary.defense",
	&"special_attack": "wg.summary.special_attack",
	&"special_defense": "wg.summary.special_defense",
	&"speed": "wg.summary.speed",
}

var _services_ref: WeakRef
var _s: WgServices:
	get:
		return _services_ref.get_ref() as WgServices


## Adds the editor's page to `debug`, using `services`.
func _init(debug: _Debug, services: WgServices) -> void:
	_services_ref = weakref(services)
	debug.add_page(
		&"edit_pokemon",
		"wg.debug.edit",
		{"page": _Debug.ENGINE, "lines": pokemon_lines, "shown": _has_pokemon}
	)


## A line per Pokémon of the party, then one per box holding some.
func pokemon_lines() -> Array[Dictionary]:
	var found := _lines_of(_s.party.all())
	for box in _s.boxes.count():
		var held := _s.boxes.filled(box)
		if held > 0:
			var values := {"box": _s.boxes.name(box), "count": held}
			found.append(
				{"label": _label("wg.debug.edit.box", values), "lines": box_lines.bind(box)}
			)
	return found


## A line per Pokémon `box` holds.
func box_lines(box: int) -> Array[Dictionary]:
	var held: Array[WgPokemon] = []
	for slot in _s.boxes.size():
		var found := _s.boxes.at(box, slot)
		if found != null:
			held.append(found)
	return _lines_of(held)


## What may be changed in `pokemon`, a line each with what it is now. A
## fused one keeps its species and form, an egg holds nothing.
func field_lines(pokemon: WgPokemon) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var species := pokemon.species_data()
	if species == null:
		return found
	if not pokemon.is_fused():
		found.append(
			_field("wg.debug.edit.species", _label(species.name), species_lines.bind(pokemon))
		)
		if species.forms.size() > 1:
			found.append(
				_field(
					"wg.debug.edit.form", _form_name(pokemon.form_data()), form_lines.bind(pokemon)
				)
			)
	var level := _label("wg.debug.edit.level", {"value": pokemon.level})
	found.append({"label": level, "action": _ask_level.bind(pokemon)})
	found.append({"label": "wg.debug.edit.ivs", "lines": iv_lines.bind(pokemon)})
	found.append({"label": "wg.debug.edit.evs", "lines": ev_lines.bind(pokemon)})
	var nature := pokemon.nature_data()
	found.append(
		_field(
			"wg.debug.edit.nature",
			_label(nature.name) if nature != null else "",
			nature_lines.bind(pokemon)
		)
	)
	found.append(
		_field("wg.debug.edit.ability", _ability_name(pokemon.ability), ability_lines.bind(pokemon))
	)
	for index in mini(pokemon.moves.size() + 1, WgPokemon.MOVES):
		var shown := _label("wg.debug.edit.none")
		if index < pokemon.moves.size():
			var move := _s.moves.find(pokemon.moves[index].move)
			shown = _label(move.name) if move != null else String(pokemon.moves[index].move)
		var values := {"number": index + 1, "value": shown}
		found.append(
			{
				"label": _label("wg.debug.edit.move", values),
				"lines": move_lines.bind(pokemon, index)
			}
		)
	if not pokemon.is_egg():
		var item := _s.items.item(pokemon.held_item) if not pokemon.held_item.is_empty() else null
		found.append(
			_field(
				"wg.debug.edit.item",
				_label(item.name if item != null else "wg.debug.edit.none"),
				item_lines.bind(pokemon)
			)
		)
	var shiny := "wg.debug.edit.shiny_on" if pokemon.is_shiny() else "wg.debug.edit.shiny_off"
	found.append({"label": shiny, "action": toggle_shiny.bind(pokemon)})
	return found


func species_lines(pokemon: WgPokemon) -> Array[Dictionary]:
	return _PickLines.species(
		_s, func(id: StringName) -> StringName: return set_species(pokemon, id)
	)


func form_lines(pokemon: WgPokemon) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for form in pokemon.species_data().forms:
		found.append({"label": _form_name(form), "action": set_form.bind(pokemon, form.form)})
	return found


func iv_lines(pokemon: WgPokemon) -> Array[Dictionary]:
	return _stat_lines(pokemon, pokemon.ivs, _ask_iv)


func ev_lines(pokemon: WgPokemon) -> Array[Dictionary]:
	return _stat_lines(pokemon, pokemon.evs, _ask_ev)


func nature_lines(pokemon: WgPokemon) -> Array[Dictionary]:
	return _PickLines.natures(
		_s, func(id: StringName) -> StringName: return set_nature(pokemon, id)
	)


## Its form's abilities first, each at its place, then every other.
func ability_lines(pokemon: WgPokemon) -> Array[Dictionary]:
	var own: Array[StringName] = pokemon.form_data().abilities
	var found: Array[Dictionary] = []
	var listed: Array[StringName] = []
	for index in own.size():
		var id := own[index]
		if id.is_empty() or id in listed:
			continue
		listed.append(id)
		found.append({"label": _ability_name(id), "action": set_ability.bind(pokemon, id, index)})
	found.append_array(
		_PickLines.abilities(
			_s, func(id: StringName) -> StringName: return set_ability(pokemon, id), listed
		)
	)
	return found


## None, unless it is its only move, then every move it does not know.
func move_lines(pokemon: WgPokemon, index: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if index < pokemon.moves.size() and pokemon.moves.size() > 1:
		found.append({"label": "wg.debug.edit.none", "action": set_move.bind(pokemon, index, &"")})
	var known: Array[StringName] = []
	for slot in pokemon.moves:
		known.append(slot.move)
	found.append_array(
		_PickLines.moves(
			_s, func(id: StringName) -> StringName: return set_move(pokemon, index, id), known
		)
	)
	return found


## None, then every item a Pokémon can hold.
func item_lines(pokemon: WgPokemon) -> Array[Dictionary]:
	var found: Array[Dictionary] = [
		{"label": "wg.debug.edit.none", "action": set_item.bind(pokemon, &"")}
	]
	found.append_array(
		_PickLines.items(
			_s,
			func(id: StringName) -> StringName: return set_item(pokemon, id),
			func(item: WgItem) -> bool: return item.holdable
		)
	)
	return found


## Makes `pokemon` a `species` in its first form, at its level: its ability
## the one at the same place, else the first; its gender one the species
## has; its moves and its nickname kept; caught in the Pokédex, unless an
## egg.
func set_species(pokemon: WgPokemon, species: StringName) -> StringName:
	return _change(
		pokemon,
		func() -> void:
			if not pokemon.evolve_into(species):
				return
			var form := pokemon.form_data()
			if pokemon.ability not in form.abilities and not form.abilities.is_empty():
				pokemon.ability_index = 0
				pokemon.ability = form.abilities[0]
			_fit_gender(pokemon, form.female_rate)
			if not pokemon.is_egg():
				_s.pokedex.catch(species, pokemon.form)
	)


func set_form(pokemon: WgPokemon, form: int) -> StringName:
	return _change(pokemon, func() -> void: pokemon.set_form(form))


func set_level(pokemon: WgPokemon, level: int) -> StringName:
	return _change(pokemon, func() -> void: pokemon.set_level(level))


func set_nature(pokemon: WgPokemon, nature: StringName) -> StringName:
	return _change(pokemon, func() -> void: pokemon.nature = _s.natures.find(nature).number)


## `index`: its place among its form's abilities; -1: none of them.
func set_ability(pokemon: WgPokemon, ability: StringName, index := -1) -> StringName:
	return _change(
		pokemon,
		func() -> void:
			pokemon.ability_index = index
			pokemon.ability = ability
	)


## Puts `move` in place of its move at `index`, or after its last; empty:
## that one is forgotten.
func set_move(pokemon: WgPokemon, index: int, move: StringName) -> StringName:
	return _change(
		pokemon,
		func() -> void:
			if move.is_empty():
				pokemon.forget(pokemon.moves[index].move)
			elif index < pokemon.moves.size():
				pokemon.replace_move(index, move)
			else:
				pokemon.learn(move)
	)


## Holds `item` (empty: nothing), the bag untouched.
func set_item(pokemon: WgPokemon, item: StringName) -> StringName:
	return _change(pokemon, func() -> void: pokemon.held_item = item)


## Shiny or not in place: its page stays.
func toggle_shiny(pokemon: WgPokemon) -> bool:
	_change(pokemon, func() -> void: pokemon.set_shiny(not pokemon.is_shiny()))
	return true


## Asks its level over the tools, up to the level limit; its page stays.
func _ask_level(pokemon: WgPokemon) -> bool:
	var asked: Variant = await _ask(
		_label("wg.debug.edit.level_ask"), pokemon.level, 1, _s.pokemon.level_limit
	)
	if asked != null:
		set_level(pokemon, int(asked))
	return true


func _ask_iv(pokemon: WgPokemon, stat: StringName) -> bool:
	return await _ask_stat(pokemon, pokemon.ivs, stat, MAX_IV)


## Up to what the `pokemon` config leaves it: `max_ev` in a stat,
## `max_ev_total` in all.
func _ask_ev(pokemon: WgPokemon, stat: StringName) -> bool:
	var limits := _s.pokemon.config()
	var others := 0
	for other in WgPokemon.STATS:
		if other != stat:
			others += int(pokemon.evs.get(other, 0))
	return await _ask_stat(
		pokemon, pokemon.evs, stat, clampi(limits.max_ev_total - others, 0, limits.max_ev)
	)


func _ask_stat(
	pokemon: WgPokemon, values: Dictionary[StringName, int], stat: StringName, most: int
) -> bool:
	var now := int(values.get(stat, 0))
	var asked: Variant = await _ask(_label(STAT_WORDS[stat]), now, 0, most)
	if asked != null:
		_change(pokemon, func() -> void: values[stat] = int(asked))
	return true


func _ask(text: String, now: int, least: int, most: int) -> Variant:
	return await _s.dialogue.ask_number(text, {"min": least, "max": most, "default": now})


## Runs `change` on `pokemon`: the HP it had lost still lost (never fainting
## of it), its experience its level's when its growth changed; the party
## and the boxes told. Its page goes up one.
func _change(pokemon: WgPokemon, change: Callable) -> StringName:
	var alive := pokemon.hp > 0
	var lost := pokemon.max_hp() - pokemon.hp
	var growth := pokemon.form_data().growth_rate
	change.call()
	var form := pokemon.form_data()
	if form.growth_rate != growth:
		pokemon.experience = WgExperience.total(form.growth_rate, pokemon.level)
	pokemon.hp = clampi(pokemon.max_hp() - lost, 1, pokemon.max_hp()) if alive else 0
	_s.party.changed.emit()
	_s.boxes.changed.emit()
	return _Debug.BACK


## Its gender one of a species' of `female_rate`: none at -1, one alone at
## 0 and 100, else its own, male when it had none.
static func _fit_gender(pokemon: WgPokemon, female_rate: float) -> void:
	if female_rate < 0.0:
		pokemon.gender = WgPokemon.Gender.NONE
	elif female_rate == 0.0:
		pokemon.gender = WgPokemon.Gender.MALE
	elif female_rate == 100.0:
		pokemon.gender = WgPokemon.Gender.FEMALE
	elif pokemon.gender == WgPokemon.Gender.NONE:
		pokemon.gender = WgPokemon.Gender.MALE


func _lines_of(held: Array[WgPokemon]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for pokemon in held:
		# Read again as the page shows: its name follows its species.
		found.append({"label": _name.bind(pokemon), "lines": field_lines.bind(pokemon)})
	return found


func _name(pokemon: WgPokemon) -> String:
	var values := {"pokemon": _label(pokemon.display_name()), "level": pokemon.level}
	return _label("wg.debug.edit.pokemon", values)


func _stat_lines(
	pokemon: WgPokemon, values: Dictionary[StringName, int], ask: Callable
) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for stat in STAT_WORDS:
		var shown := {"name": _label(STAT_WORDS[stat]), "value": values.get(stat, 0)}
		found.append({"label": _label("wg.debug.value", shown), "action": ask.bind(pokemon, stat)})
	return found


func _field(text: String, value: String, lines: Callable) -> Dictionary:
	return {"label": _label(text, {"value": value}), "lines": lines}


## A form's number, then its name if it has one.
func _form_name(form: WgSpeciesForm) -> String:
	if form.name.is_empty():
		return str(form.form)
	return _label("wg.debug.value", {"name": form.form, "value": _label(form.name)})


func _ability_name(id: StringName) -> String:
	var ability := _s.abilities.find(id) if not id.is_empty() else null
	return _label(ability.name) if ability != null else String(id)


func _has_pokemon() -> bool:
	if not _s.party.is_empty():
		return true
	for box in _s.boxes.count():
		if _s.boxes.filled(box) > 0:
			return true
	return false


func _label(text: String, values := {}) -> String:
	return _s.texts.label(text, values)
