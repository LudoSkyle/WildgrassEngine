# gdlint: disable=max-public-methods
# Studio's `PFM::Pokemon` API: each public method is a word Studio's scripts call.
## A Pokémon as Studio's scripts see it (`PFM::Pokemon`, feature 23): the
## engine's `WgPokemon` under Studio's names. The Studio layer's; nothing of
## the engine depends on it.
extends RefCounted

const _HiddenPower := preload("res://addons/wildgrass/battle/procedures/hidden_power.gd")
## Studio's names of the stats in its `ev_*` and `iv_*` words.
const STATS: Dictionary[String, StringName] = {
	"hp": &"hp",
	"atk": &"attack",
	"dfe": &"defense",
	"spd": &"speed",
	"ats": &"special_attack",
	"dfs": &"special_defense",
}
## Studio's reasons to evolve (`evolve_check`) as the engine's.
const REASONS: Dictionary[StringName, StringName] = {
	&"level_up": &"level", &"stone": &"stone", &"trade": &"trade", &"tradeWith": &"trade_with"
}
## The ability that halves a sleep's length, as the reference's.
const EARLY_BIRD := &"early_bird"

## The engine's Pokémon.
var pokemon: WgPokemon
## Its species' national number.
var id: int:
	get:
		var found := pokemon.species_data()
		return found.number if found != null else 0
var db_symbol: StringName:
	get:
		return pokemon.species
## Set as Studio sets it: only to a form its species has.
var form: int:
	get:
		return pokemon.form
	set(value):
		pokemon.set_form(value)
## Set as Studio sets it (`level=`): within 1 and the level limit, its
## experience that level's, its HP as it was.
var level: int:
	get:
		return pokemon.level
	set(value):
		pokemon.set_level(value)
## Its experience (`exp`); set, as the reference's, its level stays.
@warning_ignore("shadowed_global_identifier") var exp: int:
	get:
		return pokemon.experience
	set(value):
		pokemon.experience = maxi(value, 0)
## The experience its next level starts at (`exp_lvl`); at the level limit,
## its own.
var exp_lvl: int:
	get:
		return pokemon.experience + pokemon.experience_to_next()
## The item it holds, an id, empty if none (`item_holding`,
## `item_db_symbol`); set, its form following.
var item_holding: StringName:
	get:
		return pokemon.held_item
	set(value):
		pokemon.held_item = value
var item_db_symbol: StringName:
	get:
		return pokemon.held_item
## 0 genderless, 1 male, 2 female (`gender`); set as the reference's, its
## species' rate winning: one of no gender is genderless, one always male
## or female stays so; "i", "m" or "f" too.
var gender: Variant:
	get:
		return int(pokemon.gender)
	set(value):
		pokemon.gender = _gender_for(value)
## Its nature's number (`nature_id`); set as `nature=`.
var nature_id: int:
	get:
		return pokemon.nature
	set(value):
		pokemon.nature = value
## Its nature's id (`nature_db_symbol`); empty if unknown.
var nature_db_symbol: StringName:
	get:
		var found := pokemon.nature_data()
		return found.id if found != null else &""
## Its ability's id (`ability`, `ability_db_symbol`); set, given.
var ability: StringName:
	get:
		return pokemon.ability
	set(value):
		pokemon.ability = value
var ability_db_symbol: StringName:
	get:
		return pokemon.ability
## Its status, as the engine names it (`poison`, `paralysis`, `burn`,
## `sleep`, `freeze`, `toxic`), empty if none; and its count.
var status: StringName:
	get:
		return pokemon.status
	set(value):
		pokemon.status = value
var status_count: int:
	get:
		return pokemon.status_count
	set(value):
		pokemon.status_count = value
## Its effort values and individual values by Studio's names: `ev_hp`,
## `ev_atk`, `ev_dfe`, `ev_spd`, `ev_ats`, `ev_dfs`, `iv_hp`… as variables.
var ev_hp: int:
	get:
		return _stat_value(pokemon.evs, "hp")
	set(value):
		pokemon.evs[&"hp"] = value
var ev_atk: int:
	get:
		return _stat_value(pokemon.evs, "atk")
	set(value):
		pokemon.evs[&"attack"] = value
var ev_dfe: int:
	get:
		return _stat_value(pokemon.evs, "dfe")
	set(value):
		pokemon.evs[&"defense"] = value
var ev_spd: int:
	get:
		return _stat_value(pokemon.evs, "spd")
	set(value):
		pokemon.evs[&"speed"] = value
var ev_ats: int:
	get:
		return _stat_value(pokemon.evs, "ats")
	set(value):
		pokemon.evs[&"special_attack"] = value
var ev_dfs: int:
	get:
		return _stat_value(pokemon.evs, "dfs")
	set(value):
		pokemon.evs[&"special_defense"] = value
var iv_hp: int:
	get:
		return _stat_value(pokemon.ivs, "hp")
	set(value):
		pokemon.ivs[&"hp"] = value
var iv_atk: int:
	get:
		return _stat_value(pokemon.ivs, "atk")
	set(value):
		pokemon.ivs[&"attack"] = value
var iv_dfe: int:
	get:
		return _stat_value(pokemon.ivs, "dfe")
	set(value):
		pokemon.ivs[&"defense"] = value
var iv_spd: int:
	get:
		return _stat_value(pokemon.ivs, "spd")
	set(value):
		pokemon.ivs[&"speed"] = value
var iv_ats: int:
	get:
		return _stat_value(pokemon.ivs, "ats")
	set(value):
		pokemon.ivs[&"special_attack"] = value
var iv_dfs: int:
	get:
		return _stat_value(pokemon.ivs, "dfs")
	set(value):
		pokemon.ivs[&"special_defense"] = value
## Its effort values added up (`total_ev`).
var total_ev: int:
	get:
		var total := 0
		for stat: StringName in WgPokemon.STATS:
			total += int(pokemon.evs.get(stat, 0))
		return total
## Its friendship, 0 to 255.
var loyalty: int:
	get:
		return pokemon.friendship
	set(value):
		pokemon.friendship = value
var shiny: bool:
	get:
		return pokemon.is_shiny()
	set(value):
		pokemon.set_shiny(value)
var hp: int:
	get:
		return pokemon.hp
	set(value):
		pokemon.set_hp(value)
var max_hp: int:
	get:
		return pokemon.max_hp()
## Its species' name, in the language shown.
var name: String:
	get:
		var found := pokemon.species_data()
		return _label(found.name) if found != null else String(pokemon.species)
## Its nickname, else its species' name; set to its species' name, it has
## none.
var given_name: String:
	get:
		return pokemon.nickname if not pokemon.nickname.is_empty() else name
	set(value):
		pokemon.nickname = "" if value == name else value

## The name of its sheet among the game's characters (`character_name`),
## for `set_appearance`: as the reference's, its form's shiny female sheet,
## shiny one, female one, then its own, the first given; none, "000".
var character_name: String:
	get:
		var form_data := pokemon.form_data()
		var female := pokemon.gender == WgPokemon.Gender.FEMALE
		var shiny_now := pokemon.is_shiny()
		var keys: Array[StringName] = []
		if shiny_now and female:
			keys.append(&"character_shiny_female")
		if shiny_now:
			keys.append(&"character_shiny")
		if female:
			keys.append(&"character_female")
		keys.append(&"character")
		for key in keys if form_data != null else []:
			var held: Variant = form_data.pictures.get(key)
			# A sheet loaded reads as its path too.
			var path := str(held)
			if held != null and not path.is_empty():
				return path.get_file().get_basename()
		return "000"

## Its moves as Studio's scripts see them (`skills_set`): each one's
## `db_symbol`, `pp` and `ppmax`.
var skills_set: Array:
	get:
		var seen := []
		for slot: WgMoveSlot in pokemon.moves:
			seen.append(Skill.new(slot) if slot != null else null)
		return seen

var _texts: WeakRef
var _party: WeakRef


func _init(seen: WgPokemon, texts: WgTextsService, party: WgPartyService = null) -> void:
	pokemon = seen
	_texts = weakref(texts)
	_party = weakref(party)


## True while it is an egg (`egg?`).
func egg() -> bool:
	return pokemon.is_egg()


## True if it cannot fight: no HP, or an egg (`dead?`).
func dead() -> bool:
	return not pokemon.is_alive()


## True if it can fight (`alive?`).
func alive() -> bool:
	return pokemon.is_alive()


## Its status ended.
func cure() -> void:
	pokemon.status = &""
	pokemon.status_count = 0


## Its HP, status and PP restored (`fully_heal`).
func fully_heal() -> void:
	pokemon.heal()


func genderless() -> bool:
	return pokemon.gender == WgPokemon.Gender.NONE


func male() -> bool:
	return pokemon.gender == WgPokemon.Gender.MALE


func female() -> bool:
	return pokemon.gender == WgPokemon.Gender.FEMALE


## One level more, not past the level limit (`level_up`): its experience
## that level's, the HP it had lost still lost; false at the limit.
# Better than the reference: its own fills the experience and leaves the
# level for the next battle.
func level_up() -> bool:
	return not pokemon.level_up().is_empty()


## Learns `move` while it knows fewer than four (`learn_skill`): true; null
## with four, nothing learnt; false if it knows it, or the move is unknown.
func learn_skill(move: StringName) -> Variant:
	if pokemon.knows(move):
		return false
	if pokemon.moves.size() >= WgPokemon.MOVES:
		return null
	return pokemon.learn(move)


## True if it knows `move`, not an egg (`skill_learnt?`, `has_skill?`); with
## `only_in_move_set` false, a move it has known counts too.
func skill_learnt(move: StringName, only_in_move_set := true) -> bool:
	if pokemon.is_egg():
		return false
	return pokemon.knows(move) or not only_in_move_set and move in pokemon.learnt_moves


func has_skill(move: StringName, only_in_move_set := true) -> bool:
	return skill_learnt(move, only_in_move_set)


## Gives it ribbon `id`, once (`add_ribbon`).
func add_ribbon(id: StringName) -> void:
	pokemon.add_ribbon(id)


func remove_ribbon(id: StringName) -> void:
	pokemon.remove_ribbon(id)


## True if it wears ribbon `id` (`ribbon?`).
func ribbon(id: StringName) -> bool:
	return pokemon.has_ribbon(id)


## What it evolves into for Studio's `reason` (`evolve_check`):
## `level_up`, `trade`, `stone` (`extend_data` the item used), `tradeWith`
## (`extend_data` the Pokémon traded with, Studio's view or the engine's):
## `[species id, form]`, false if none, as the party's `evolution_of`
## answers (holding an Everstone, none). Without the party (a Pokémon of the
## PC's or the day care's words), false.
func evolve_check(reason: StringName = &"level_up", extend_data: Variant = null) -> Variant:
	var party: WgPartyService = _party.get_ref()
	if party == null or not REASONS.has(reason):
		return false
	var given := StringName(str(extend_data)) if extend_data != null else &""
	var traded := engine_of(extend_data)
	if traded != null:
		given = traded.species
	var found := party.evolution_of(pokemon, REASONS[reason], given)
	return [found["species"], int(found.get("form", 0))] if not found.is_empty() else false


## True if it has a status (`status?`).
func has_status() -> bool:
	return not pokemon.status.is_empty()


func poisoned() -> bool:
	return pokemon.status == &"poison"


func paralyzed() -> bool:
	return pokemon.status == &"paralysis"


func burn() -> bool:
	return pokemon.status == &"burn"


func burnt() -> bool:
	return burn()


func asleep() -> bool:
	return pokemon.status == &"sleep"


func frozen() -> bool:
	return pokemon.status == &"freeze"


func toxic() -> bool:
	return pokemon.status == &"toxic"


## Poisons it (`status_poison`): with no status or `forcing`, alive; true
## if it took.
func status_poison(forcing := false) -> bool:
	return _take_status(&"poison", forcing)


func status_paralyze(forcing := false) -> bool:
	return _take_status(&"paralysis", forcing)


func status_burn(forcing := false) -> bool:
	return _take_status(&"burn", forcing)


func status_frozen(forcing := false) -> bool:
	return _take_status(&"freeze", forcing)


## Badly poisons it, its count from 0 (`status_toxic`); forced unless
## `forcing` is false, as the reference's.
func status_toxic(forcing := true) -> bool:
	if not _take_status(&"toxic", forcing):
		return false
	pokemon.status_count = 0
	return true


## Puts it to sleep for `turns`, else 2 to 5 drawn (`status_sleep`), halved
## with Early Bird.
func status_sleep(forcing := false, turns: Variant = null) -> bool:
	if not _take_status(&"sleep", forcing):
		return false
	var count := int(turns) if turns != null else _draw(2, 5)
	pokemon.status_count = floori(count / 2.0) if pokemon.ability == EARLY_BIRD else count
	return true


## Whether it could be poisoned: no status, not of Poison or Steel type
## (`can_be_poisoned?`).
func can_be_poisoned() -> bool:
	return not has_status() and not _is_type(&"poison") and not _is_type(&"steel")


func can_be_paralyzed() -> bool:
	return not has_status() and not _is_type(&"electric")


func can_be_burn() -> bool:
	return not has_status() and not _is_type(&"fire")


func can_be_asleep() -> bool:
	return not has_status()


## Whether it could be frozen: no status, and an Ice type not by a move of
## Studio's type 6 (`can_be_frozen?`).
func can_be_frozen(skill_type := 0) -> bool:
	return not has_status() and not (skill_type == 6 and _is_type(&"ice"))


## Forgets `move`, the moves after it moving up (`forget_skill`); with
## `delete_from_learnt`, it is no longer among the moves it has known.
func forget_skill(move: StringName, delete_from_learnt := false) -> void:
	pokemon.forget(move)
	if delete_from_learnt:
		pokemon.learnt_moves.erase(move)


## Whether it can learn `move` (`can_learn?`), as the reference answers:
## null if it knows it, false as an egg or for a move its form learns in no
## way but from an egg, else true. A condition reads null as false:
## `if actors.at(i).can_learn(&"surf"):` is not taken for a move it knows.
func can_learn(move: StringName) -> Variant:
	return pokemon.can_learn(move)


## Its Hidden Power's type, read from its IVs as the battle reads them.
func hidden_power() -> StringName:
	return _HiddenPower.type_of(pokemon.ivs)


## `pokemon` itself, or the one Studio's view shows; null for anything else.
static func engine_of(given: Variant) -> WgPokemon:
	if given is WgPokemon:
		return given
	if given is RefCounted and (given as RefCounted).get(&"pokemon") is WgPokemon:
		return (given as RefCounted).get(&"pokemon")
	return null


## Takes `status` with none or `forcing`, alive; true if it took.
func _take_status(taken: StringName, forcing: bool) -> bool:
	if has_status() and not forcing or not pokemon.is_alive():
		return false
	pokemon.status = taken
	return true


func _is_type(named: StringName) -> bool:
	var form_data := pokemon.form_data()
	return form_data != null and named in form_data.types


## A draw from `from` to `to`, by the Pokémon maker's.
func _draw(from: int, to: int) -> int:
	return pokemon.maker.draw(from, to) if pokemon.maker != null else from


## `value` as the reference sets a gender: its species' rate wins.
func _gender_for(value: Variant) -> WgPokemon.Gender:
	var form_data := pokemon.form_data()
	var rate := form_data.female_rate if form_data != null else 50.0
	if rate == -1:
		return WgPokemon.Gender.NONE
	if rate == 0:
		return WgPokemon.Gender.MALE
	if rate == 100:
		return WgPokemon.Gender.FEMALE
	var given := ["i", "m", "f"].find(str(value).to_lower()) if value is String else int(value)
	return clampi(given, 0, 2) as WgPokemon.Gender


static func _stat_value(values: Dictionary[StringName, int], studio: String) -> int:
	return int(values.get(STATS[studio], 0))


func _label(text: String) -> String:
	var texts: WgTextsService = _texts.get_ref()
	return str(texts.label(text)) if texts != null else text


## A move as Studio's scripts see it (`PFM::Skill`): the move, its PP,
## within 0 and its most (`ppmax`).
class Skill:
	extends RefCounted

	var db_symbol: StringName:
		get:
			return _slot.move
	var pp: int:
		get:
			return _slot.pp
		set(value):
			_slot.pp = clampi(value, 0, _slot.max_pp)
	var ppmax: int:
		get:
			return _slot.max_pp

	var _slot: WgMoveSlot

	func _init(slot: WgMoveSlot) -> void:
		_slot = slot
