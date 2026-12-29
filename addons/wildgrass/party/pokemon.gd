# gdlint: disable=max-public-methods
# A Pokémon's face: games read and change it through these methods.
## A Pokémon: what it is, what it knows, where it comes from. Made by
## `Wildgrass.pokemon.make()`, or written in the inspector; its words that
## need the game's data (its species, nature, moves) work once it is bound
## (`Wildgrass.pokemon.bind()`), which the engine does when it makes,
## gives or restores one.
class_name WgPokemon
extends Resource

enum Gender { NONE, MALE, FEMALE }

## The stats, in the order the reference keeps them.
const STATS: Array[StringName] = [
	&"hp", &"attack", &"defense", &"speed", &"special_attack", &"special_defense"
]
## The statuses a Pokémon keeps out of battle.
const STATUSES: Array[StringName] = [
	&"poison", &"paralysis", &"burn", &"sleep", &"freeze", &"toxic"
]
## Its contest conditions.
const CONDITIONS: Array[StringName] = [
	&"cool", &"beautiful", &"cute", &"clever", &"tough", &"sheen"
]
## The most moves it knows.
const MOVES := 4
## The stats a level gained shows, in the reference's order.
const GROWN_STATS: Array[StringName] = [
	&"hp", &"attack", &"defense", &"special_attack", &"special_defense", &"speed"
]
## Below this, the code's low 16 bits make it shiny: 1 in 4096.
const SHINY_RATE := 16
## The most friendship a Pokémon has.
const MOST_FRIENDSHIP := 255

@export var species: StringName = &""
@export var form := 0
## Empty: the species' name.
@export var nickname := ""
@export var level := 1
@export var experience := 0
## 32 bits: its low 16 make it shiny, its high 16 its nature.
@export var code := 0
## Its nature's number.
@export var nature := 0
## `{stat: 0 to 31}`, the stats of `STATS`.
@export var ivs: Dictionary[StringName, int] = {}
## `{stat: points}`, the stats of `STATS`.
@export var evs: Dictionary[StringName, int] = {}
@export var hp := 0
## Empty, among `STATUSES`, or one the game registered
## (`Wildgrass.battles.register_effect()`).
@export var status: StringName = &""
## How long its status lasts (sleep), or has (toxic).
@export var status_count := 0
## 0 to `MOST_FRIENDSHIP`: a value outside is kept within, whoever sets it.
@export var friendship := 0:
	set(value):
		friendship = clampi(value, 0, MOST_FRIENDSHIP)
@export var ability: StringName = &""
## Which of its species' abilities: 0, 1, or 2 (hidden); -1: given.
@export var ability_index := -1
@export var gender := Gender.NONE
## Empty: none. Given or taken, the form follows it (`follow_item()`).
@export var held_item: StringName = &"":
	set(value):
		held_item = value
		follow_item()
## Up to `MOVES`.
@export var moves: Array[WgMoveSlot] = []
## Every move it has known.
@export var learnt_moves: Array[StringName] = []
## The ball it was caught with.
@export var ball: StringName = &"poke_ball"
## When it was caught, in seconds since 1970.
@export var caught_at := 0
@export var caught_level := 1
## The zone it was caught in; empty: none.
@export var caught_in: StringName = &""
@export var trainer_name := ""
@export var trainer_id := 0
@export var caught_by_player := false
## Above 0, it is an egg hatching after so many steps.
@export var steps_left := 0
## How it was got as an egg (`make_egg()` of the Pokémon maker):
## `&"received"` or `&"found"`; empty: not from an egg. Its summary's memo
## says it.
@export var egg_how: StringName = &""
## The zone its egg was got in; empty: none.
@export var egg_in: StringName = &""
## When its egg was got, in seconds since 1970; 0: never.
@export var egg_at := 0
## Its own catch rate, 0 to 255, over its form's (Studio's `rareness`);
## -1: its form's (`catch_rate()`).
@export var own_catch_rate := -1
## Its strain in the high 4 bits, the days left in the low 4: infected
## while days are left, cured once none are (`pokerus.gd`).
@export var pokerus := 0
## The days left in a form worn for a while (Hoopa Unbound), each day gone
## by taking one off; none left, its first form back (`temporary_forms.gd`).
@export var form_days := 0
## What its species' counting evolution counted, as the reference's single
## count: critical hits, a move's hits, foes knocked out, HP lost to
## recoil (`battle_growth.gd`).
@export var evolution_count := 0
## `{condition: points}`, the conditions of `CONDITIONS`.
@export var conditions: Dictionary[StringName, int] = {}
## The ribbons it wears, in the order given (feature 26).
@export var ribbons: Array[StringName] = []
## The ribbon whose title it carries, among `ribbons`; empty: none.
@export var title_ribbon: StringName = &""
## The Pokémon fused into it (Kyurem's Zekrom or Reshiram, Necrozma's
## Solgaleo or Lunala, Calyrex's Glastrier or Spectrier), out of the party
## until separated (`fuse()` and `separate()` of `WgPartyService`); null:
## none.
@export var fusion: WgPokemon = null
## The game's own values, by a key of its choice: saved with it, each back
## in its type. Any value but an object.
@export var extra: Dictionary = {}

## The service it is bound to; null until bound.
var maker: WgPokemonService = null


## True while another Pokémon is fused into it (`fusion`).
func is_fused() -> bool:
	return fusion != null


func is_shiny() -> bool:
	return (code & 0xFFFF) < SHINY_RATE


## Sets the code's low 16 bits so that it is shiny, or not.
func set_shiny(shiny: bool) -> void:
	code = (code & 0xFFFF0000) | (0 if shiny else 0xFFFF)


func is_egg() -> bool:
	return steps_left > 0


func is_alive() -> bool:
	return hp > 0 and not is_egg()


## Its catch rate: its own (`own_catch_rate`), else its form's; 0 if
## neither is known.
func catch_rate() -> int:
	if own_catch_rate >= 0:
		return own_catch_rate
	var form := form_data()
	return form.catch_rate if form != null else 0


## Gives it ribbon `id`, once; false if it wears it already.
func add_ribbon(id: StringName) -> bool:
	if id.is_empty() or id in ribbons:
		return false
	ribbons.append(id)
	return true


## Takes ribbon `id` off, and its title with it.
func remove_ribbon(id: StringName) -> void:
	ribbons.erase(id)
	if title_ribbon == id:
		title_ribbon = &""


func has_ribbon(id: StringName) -> bool:
	return id in ribbons


## Its species; null if not bound or unknown.
func species_data() -> WgSpecies:
	return maker.species_of(self) if _bound() else null


## Its form's data; null if not bound or unknown.
func form_data() -> WgSpeciesForm:
	return maker.form_of(self) if _bound() else null


## Its nature; null if not bound or unknown.
func nature_data() -> WgNature:
	return maker.nature_of(self) if _bound() else null


## A stat of `STATS` but `hp`, as the reference computes it; 0 if not bound.
func stat(stat_name: StringName) -> int:
	if stat_name == &"hp":
		return max_hp()
	var data := form_data()
	var nature_found := nature_data()
	if data == null:
		return 0
	var factor := nature_found.factor(stat_name) if nature_found != null else 100
	@warning_ignore("integer_division")
	return (
		(
			(
				(
					2 * data.base_stats.get(stat_name, 0)
					+ evs.get(stat_name, 0) / 4
					+ ivs.get(stat_name, 0)
				)
				* level
				/ 100
			)
			+ 5
		)
		* factor
		/ 100
	)


## Its most HP; 0 if not bound.
func max_hp() -> int:
	var data := form_data()
	if data == null:
		return 0
	if species == &"shedinja":
		return 1
	@warning_ignore("integer_division")
	return (
		(
			(ivs.get(&"hp", 0) + 2 * data.base_stats.get(&"hp", 0) + evs.get(&"hp", 0) / 4)
			* level
			/ 100
		)
		+ 10
		+ level
	)


## Sets its HP within 0 and `max_hp()`; at 0 its status ends.
func set_hp(value: int) -> void:
	if value <= 0:
		hp = 0
		status = &""
		return
	hp = mini(value, max_hp())


## Its HP, status and PP restored.
func heal() -> void:
	status = &""
	status_count = 0
	set_hp(max_hp())
	for slot in moves:
		slot.pp = slot.max_pp


## Its nickname, else its species' name: a label, shown through
## `Wildgrass.texts.label()`.
func display_name() -> String:
	if not nickname.is_empty():
		return nickname
	# An egg does not tell its species (feature 26).
	if is_egg():
		return "wg.pokemon.egg"
	var found := species_data()
	return found.name if found != null else String(species)


func knows(move: StringName) -> bool:
	return moves.any(func(slot: WgMoveSlot) -> bool: return slot.move == move)


## Whether it can learn `move` in the ways `hows` (as `WgSpeciesForm.learns()`:
## with none given, in any but from an egg), as the reference answers: null
## if it knows it, false as an egg or for a move its form learns not so,
## else true.
func can_learn(move: StringName, hows: Array[StringName] = []) -> Variant:
	if is_egg():
		return false
	if knows(move):
		return null
	var found := form_data()
	return found != null and found.learns(move, hows)


## The moves a move reminder offers it, as the reference's: those its form
## learns by level at its level or below (`mode` 2: at any level), then
## those it has learnt (`learnt_moves`), then (`mode` 1 or 2) those its
## form learns from an egg or by evolving; each once, not those it knows.
func remindable_moves(mode := 0) -> Array[StringName]:
	var form := form_data()
	var offered: Array[StringName] = []
	offered.append_array(
		form.learnable([&"level"], INF if mode == 2 else level) if form != null else []
	)
	offered.append_array(learnt_moves)
	if mode in [1, 2] and form != null:
		offered.append_array(form.learnable([&"egg", &"evolution"]))
	var found: Array[StringName] = []
	for move in offered:
		if move not in found and not knows(move):
			found.append(move)
	return found


## Learns `move` as when it grows: past `MOVES`, the first one is forgotten.
## False if it knows it, or the move is unknown. Its form follows its moves
## (`follow_moves()`).
func learn(move: StringName) -> bool:
	if knows(move) or not _bound():
		return false
	var found: WgMove = maker.move_of(move)
	if found == null:
		return false
	moves.append(WgMoveSlot.of(move, found.pp))
	if moves.size() > MOVES:
		moves.remove_at(0)
	if move not in learnt_moves:
		learnt_moves.append(move)
	follow_moves()
	return true


## Forgets `move`, the moves after it moving up; its form follows its moves.
func forget(move: StringName) -> void:
	moves = moves.filter(func(slot: WgMoveSlot) -> bool: return slot.move != move)
	follow_moves()


## Puts `move` in place of the move at `index`, with its full PP, among the
## moves it has known; its form follows its moves. False if there is no
## move at `index`, or `move` is unknown.
func replace_move(index: int, move: StringName) -> bool:
	if index < 0 or index >= moves.size() or not _bound():
		return false
	var found: WgMove = maker.move_of(move)
	if found == null:
		return false
	moves[index] = WgMoveSlot.of(move, found.pp)
	if move not in learnt_moves:
		learnt_moves.append(move)
	follow_moves()
	return true


## Takes form `value` if its species has it, its ability following the
## form's (the same of its abilities); false, unchanged, otherwise. A
## species whose form follows its moves takes the form they give, as the
## reference's.
func set_form(value: int) -> bool:
	var found := species_data()
	if found == null or found.find_form(value) == null:
		return false
	form = value
	_follow_form()
	follow_moves()
	return true


## Takes the form its moves give if its species' form follows them
## (`move_form_rules` of `WgPokemonService`: Keldeo, by Secret Sword), as
## the reference works it out whenever one is learnt, forgotten or
## replaced; form 0 if its species has not that form. Its ability follows.
func follow_moves() -> void:
	if maker == null or not maker.move_form_rules.has(species):
		return
	var found := species_data()
	if found == null:
		return
	var ruled := int(maker.move_form_rules[species].call(self))
	form = ruled if found.find_form(ruled) != null else 0
	_follow_form()


## Takes the form its held item gives if its species' form follows it
## (`item_form_rules` of `WgPokemonService`: Giratina, Genesect, Arceus,
## Silvally), as the reference works it out whenever an item is given or
## taken; form 0 if its species has not that form. Its ability follows (by
## its place), its stats follow the form, its HP stays as it is, as the
## main games'. Unbound (a save being read), nothing.
func follow_item() -> void:
	if maker == null or not maker.item_form_rules.has(species):
		return
	var found := species_data()
	if found == null:
		return
	var ruled := int(maker.item_form_rules[species].call(self))
	form = ruled if found.find_form(ruled) != null else 0
	_follow_form()


## Its level, within 1 and the level limit; its experience that level's.
func set_level(value: int) -> void:
	if value == level or not _bound():
		return
	level = clampi(value, 1, maker.level_limit)
	var data := form_data()
	experience = WgExperience.total(
		data.growth_rate if data != null else WgExperience.Growth.NORMAL, level
	)


## Gains `amount` experience (feature 33): it counts up through each
## level's threshold, what goes past a level kept, and stops at the level
## limit's. Each level gained, in order: `{level, before, after, hp}`,
## its `GROWN_STATS` before and after, its HP then; the HP it had lost
## still lost (fainted, it stays so).
func gain_experience(amount: int) -> Array[Dictionary]:
	var grown: Array[Dictionary] = []
	if not _bound() or amount <= 0:
		return grown
	var curve := _curve()
	experience = mini(experience + amount, WgExperience.total(curve, maker.level_limit))
	while level < maker.level_limit and experience >= WgExperience.total(curve, level + 1):
		var before := grown_stats()
		var lost := max_hp() - hp
		level += 1
		_keep_lost(lost)
		grown.append({"level": level, "before": before, "after": grown_stats(), "hp": hp})
	return grown


## The experience it lacks for the next level; 0 at the level limit or not
## bound.
func experience_to_next() -> int:
	if not _bound() or level >= maker.level_limit:
		return 0
	return maxi(WgExperience.total(_curve(), level + 1) - experience, 0)


## The experience it lacks to reach the level limit; 0 there or not bound.
func experience_to_limit() -> int:
	if not _bound():
		return 0
	return maxi(WgExperience.total(_curve(), maker.level_limit) - experience, 0)


## How far its experience is from its level's to the next's, 0 to 1 (1 at
## the level limit).
func experience_share() -> float:
	if not _bound() or level >= maker.level_limit:
		return 1.0
	var curve := _curve()
	var low := WgExperience.total(curve, level)
	var high := WgExperience.total(curve, level + 1)
	return clampf(float(experience - low) / maxi(high - low, 1), 0.0, 1.0)


func _curve() -> int:
	var data := form_data()
	return data.growth_rate if data != null else WgExperience.Growth.NORMAL


## One level more (feature 29), not past the level limit: its experience
## that level's, the HP it had lost still lost (fainted, it stays so).
## `{before, after}`: its `GROWN_STATS` before and after, max HP first;
## empty at the limit or not bound.
func level_up() -> Dictionary:
	if not _bound() or level >= maker.level_limit:
		return {}
	var before := grown_stats()
	var lost := max_hp() - hp
	set_level(level + 1)
	_keep_lost(lost)
	return {"before": before, "after": grown_stats()}


## Becomes species `into`, its form `into_form` (form 0 if it has none), as
## it evolves (feature 29): its ability by its index, then the form its held
## item or its moves give, as the reference works the form out again after
## an evolution (Type: Null holding a memory evolves into that memory's
## Silvally), the HP it had lost still lost (fainted, it stays so). False,
## unchanged, if `into` is not known or it is not bound.
func evolve_into(into: StringName, into_form := 0) -> bool:
	if not _bound():
		return false
	var lost := max_hp() - hp
	var was := species
	species = into
	var found := species_data()
	if found == null:
		species = was
		return false
	form = into_form if found.find_form(into_form) != null else 0
	var data := form_data()
	if ability_index >= 0 and data != null and ability_index < data.abilities.size():
		ability = data.abilities[ability_index]
	follow_item()
	follow_moves()
	_keep_lost(lost)
	return true


## Its HP, `lost` below the most; 0 still if it had fainted.
func _keep_lost(lost: int) -> void:
	hp = maxi(max_hp() - lost, 0) if hp > 0 else 0


## Its `GROWN_STATS`, max HP first.
func grown_stats() -> Array[int]:
	var found: Array[int] = []
	for stat_name in GROWN_STATS:
		found.append(stat(stat_name))
	return found


## Its picture of `kind` (`icon`, `front`…), as its form, shininess and
## gender want (feature 30). An egg shows an egg: its form's `egg_<kind>`,
## else the `pokemon` config's `egg_pictures`, else none, never its
## species, which would tell what hatches; one picture, shiny or not.
func picture(kind: StringName) -> Texture2D:
	var form := form_data()
	if not is_egg():
		return form.picture(kind, is_shiny(), gender == Gender.FEMALE) if form != null else null
	var found: Texture2D = form.picture(StringName("egg_%s" % kind)) if form != null else null
	if found == null and _bound():
		found = maker.egg_picture(kind)
	return found


## Asks `fetcher` (`Wildgrass.data.fetch()`) for its picture of `kind`, read in
## a thread, so that it is there when it shows; an egg's, its form's
## own egg picture only.
func fetch_picture(kind: StringName, fetcher: Callable) -> void:
	var form := form_data()
	if form == null:
		return
	if is_egg():
		form.fetch_picture(StringName("egg_%s" % kind), false, false, fetcher)
	else:
		form.fetch_picture(kind, is_shiny(), gender == Gender.FEMALE, fetcher)


## True while its picture of `kind` is read in a thread
## (`fetch_picture()`).
func is_fetching_picture(kind: StringName) -> bool:
	var form := form_data()
	if form == null:
		return false
	if is_egg():
		return form.is_fetching(StringName("egg_%s" % kind))
	return form.is_fetching(kind, is_shiny(), gender == Gender.FEMALE)


## Its cry; null if none or not bound.
func cry() -> AudioStream:
	var data := form_data()
	return data.cry() if data != null else null


## Everything it is, as a Dictionary JSON holds: each field by name, its
## moves as `[move, pp, max_pp]`, the Pokémon fused into it as its own.
func to_data() -> Dictionary:
	var data := {}
	for property in _fields():
		var field: String = property["name"]
		if field == "moves":
			data[field] = moves.map(
				func(slot: WgMoveSlot) -> Array: return [String(slot.move), slot.pp, slot.max_pp]
			)
		elif field == "fusion":
			data[field] = fusion.to_data() if fusion != null else null
		elif field == "extra":
			# Left out when empty: most saves hold none.
			if not extra.is_empty():
				data[field] = JSON.from_native(extra)
		else:
			data[field] = _plain(get(field))
	return data


## A Pokémon from `to_data()`'s, through JSON: its numbers whole again, its
## names StringNames. Not bound; a field missing keeps its default.
static func from_data(data: Dictionary) -> WgPokemon:
	var pokemon := WgPokemon.new()
	for property in pokemon._fields():
		var field: String = property["name"]
		if not data.has(field):
			continue
		var value: Variant = data[field]
		if field == "extra":
			var native: Variant = JSON.to_native(value)
			pokemon.extra = native if native is Dictionary else {}
			continue
		match int(property["type"]):
			TYPE_INT:
				pokemon.set(field, int(value) if value is float or value is int else 0)
			TYPE_BOOL:
				pokemon.set(field, bool(value))
			TYPE_STRING:
				pokemon.set(field, str(value))
			TYPE_STRING_NAME:
				pokemon.set(field, StringName(str(value)))
			TYPE_OBJECT:
				if value is Dictionary:
					pokemon.set(field, WgPokemon.from_data(value))
			TYPE_DICTIONARY:
				var kept: Dictionary = pokemon.get(field)
				kept.clear()
				for key: Variant in value as Dictionary if value is Dictionary else {}:
					kept[StringName(str(key))] = int(value[key])
			TYPE_ARRAY:
				if field == "moves":
					for slot: Variant in value as Array if value is Array else []:
						var given: Array = slot if slot is Array else []
						if given.size() == 3:
							var made := WgMoveSlot.of(StringName(str(given[0])), int(given[2]))
							made.pp = int(given[1])
							pokemon.moves.append(made)
				else:
					var listed: Array = pokemon.get(field)
					for item: Variant in value as Array if value is Array else []:
						listed.append(StringName(str(item)))
	return pokemon


## Its fields kept: the exported ones.
func _fields() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for property in get_property_list():
		if (
			property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE
			and property["usage"] & PROPERTY_USAGE_STORAGE
		):
			found.append(property)
	return found


## `value` with its names as Strings, for JSON.
static func _plain(value: Variant) -> Variant:
	if value is StringName:
		return String(value)
	if value is Dictionary:
		var plain := {}
		for key: Variant in value:
			plain[str(key)] = _plain(value[key])
		return plain
	if value is Array:
		var listed := []
		for item: Variant in value:
			listed.append(_plain(item))
		return listed
	return value


## Its ability, by its place, the form's.
func _follow_form() -> void:
	var data := form_data()
	if ability_index >= 0 and data != null and ability_index < data.abilities.size():
		ability = data.abilities[ability_index]


func _bound() -> bool:
	if maker != null:
		return true
	push_error("Pokémon '%s' is not bound: bind it with Wildgrass.pokemon.bind()" % species)
	return false
