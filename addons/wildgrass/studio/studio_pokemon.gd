## A Pokémon as Studio's scripts see it (`PFM::Pokemon`, feature 23): the
## engine's `WgPokemon` under Studio's names. The Studio layer's; nothing of
## the engine depends on it.
extends RefCounted

const _HiddenPower := preload("res://addons/wildgrass/battle/procedures/hidden_power.gd")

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
var level: int:
	get:
		return pokemon.level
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


func _init(seen: WgPokemon, texts: WgTextsService) -> void:
	pokemon = seen
	_texts = weakref(texts)


## True while it is an egg (`egg?`).
func egg() -> bool:
	return pokemon.is_egg()


## True if it cannot fight: no HP, or an egg (`dead?`).
func dead() -> bool:
	return not pokemon.is_alive()


## Its status ended.
func cure() -> void:
	pokemon.status = &""
	pokemon.status_count = 0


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
