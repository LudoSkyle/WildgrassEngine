## The engine's ways an item works on a Pokémon (feature 8), by kind, their
## fields in the item's `data`: `heal` (`hp`, `hp_rate`, `statuses`, among
## the Pokémon's and `fainted`), `pp` (`pp`, on a move), `all_pp` (`pp`, on
## every move), `pp_up` (`max`, on a move), `ev` (`stat`, `count`), `nature`
## (`nature`), `level_increase` (`levels`), `experience` (`experience`). Each
## may change the Pokémon's `friendship` (signed). `add_to()` gives them to
## the items; `heal()`… make a kind's use for another kind, with a reader of
## its fields.
class_name WgItemEffectsService
extends RefCounted

const _ItemRules := preload("res://addons/wildgrass/party/item_rules.gd")

## A stat's word, as the summary says it.
const STAT_WORDS: Dictionary[StringName, String] = {
	&"hp": "wg.summary.hp",
	&"attack": "wg.summary.attack",
	&"defense": "wg.summary.defense",
	&"special_attack": "wg.summary.special_attack",
	&"special_defense": "wg.summary.special_defense",
	&"speed": "wg.summary.speed",
}
## What a status cured says; toxic as poison, as the reference.
const CURED: Dictionary[StringName, String] = {
	&"poison": "wg.use.cured_poison",
	&"toxic": "wg.use.cured_poison",
	&"paralysis": "wg.use.cured_paralysis",
	&"burn": "wg.use.cured_burn",
	&"freeze": "wg.use.cured_freeze",
	&"sleep": "wg.use.woke_up",
}
## What the uses say.
var hp_text := "wg.use.hp"
var pp_text := "wg.use.pp"
var pp_up_text := "wg.use.pp_up"
var how_many_text := "wg.use.how_many"
var ev_up_text := "wg.use.ev_up"
var ev_down_text := "wg.use.ev_down"
var nature_text := "wg.use.nature"
## The questions of the uses on a move.
var which_pp_text := "wg.party.which_move_pp"
var which_pp_up_text := "wg.party.which_move_pp_up"
## The party screen's notes of a TM or a stone (feature 29): able, unable,
## learned.
var apt_notes: Array[String] = ["wg.party.apt", "wg.party.not_apt", "wg.party.learned"]
## The party, which teaches a TM's move (feature 29).
var party: WgPartyService

var _dialogue: WgDialogueService
var _moves: WgMovesService
var _natures: WgNaturesService
var _config: WgConfigService
var _bag: WgBagService


func _init(
	dialogue: WgDialogueService,
	moves: WgMovesService,
	natures: WgNaturesService,
	config: WgConfigService,
	bag: WgBagService
) -> void:
	_dialogue = dialogue
	_moves = moves
	_natures = natures
	_config = config
	_bag = bag


## Gives the engine's kinds to `items`.
func add_to(items: WgItemsService) -> void:
	items.add_pokemon_use(&"heal", heal())
	items.add_pokemon_use(&"pp", pp())
	items.add_pokemon_use(&"all_pp", all_pp())
	items.add_pokemon_use(&"pp_up", pp_up())
	items.add_pokemon_use(&"ev", ev())
	items.add_pokemon_use(&"nature", nature())
	items.add_pokemon_use(&"tech", tech())
	items.add_pokemon_use(&"stone", stone())
	items.add_pokemon_use(&"level_increase", level_increase())
	items.add_pokemon_use(&"experience", experience())


## A TM (feature 29): teaches its move (`data.move`) to a Pokémon whose
## form learns it by TM, not an egg; one that knows it already is
## "learned", as the reference's, its list of TMs or not. The party screen
## stays open: another may learn it.
func tech() -> Dictionary:
	return {"can": _tech_can, "use": _tech_use, "notes": apt_notes, "stays": true}


func _tech_can(item: WgItem, pokemon: WgPokemon) -> Variant:
	var move := StringName(str(item.data.get("move", "")))
	if pokemon.is_egg():
		return false
	if pokemon.knows(move):
		return null
	var form := pokemon.form_data()
	return form != null and form.learns_by_tm(move)


func _tech_use(item: WgItem, pokemon: WgPokemon) -> int:
	if party == null:
		return 0
	return 1 if await party.teach(pokemon, StringName(str(item.data.get("move", "")))) else 0


## An evolution stone (feature 29): makes a Pokémon evolve when one of its
## evolutions needs this stone (`Wildgrass.party.evolution_of()`, reason
## `stone`), forced; used up once it evolved. The party screen says able
## or unable, and stays open while the bag holds one more.
func stone() -> Dictionary:
	return {"can": _stone_can, "use": _stone_use, "notes": apt_notes, "stays": true}


func _stone_can(item: WgItem, pokemon: WgPokemon) -> bool:
	return party != null and not party.evolution_of(pokemon, &"stone", item.id).is_empty()


func _stone_use(item: WgItem, pokemon: WgPokemon) -> int:
	if party == null:
		return 0
	return (
		1
		if await party.evolve(pokemon, party.evolution_of(pokemon, &"stone", item.id), true)
		else 0
	)


## A Rare Candy (feature 29): `levels` (1) a candy, `friendship` changed a
## candy. On a Pokémon not an egg, below the level limit or able to evolve
## by level (as the reference's: one at the limit may still evolve). How
## many: asked from 1 to the fewest of those held and those the levels
## left take (1 at the limit), cancel using none; then it grows
## (`Wildgrass.party.grow()`), each level shown, evolving on the way. The
## party screen stays open while the bag holds one more.
func level_increase(read := Callable()) -> Dictionary:
	return {"can": _level_can.bind(read), "use": _level_use.bind(read), "stays": true}


func _level_can(_item: WgItem, pokemon: WgPokemon, _read: Callable) -> bool:
	if pokemon.is_egg() or pokemon.maker == null or party == null:
		return false
	return (
		pokemon.level < int(pokemon.maker.level_limit) or not party.evolution_of(pokemon).is_empty()
	)


func _level_use(item: WgItem, pokemon: WgPokemon, read: Callable) -> int:
	if not _level_can(item, pokemon, read):
		return 0
	var fields := _fields(item, read)
	var per := maxi(int(fields.get("levels", 1)), 1)
	var left := maxi(int(pokemon.maker.level_limit) - pokemon.level, 0)
	var most := maxi(
		mini(ceili(float(left) / per), int(_bag.count(item.id)) if _bag != null else 1), 1
	)
	var taken := 1
	if most > 1:
		var asked: Variant = await _dialogue.ask_number(
			how_many_text,
			{"min": 1, "max": most, "default": 1, "values": {"item": item.name_for(2)}}
		)
		if asked == null:
			return 0
		taken = int(asked)
	for _time in taken:
		_ItemRules.change_friendship(pokemon, fields)
	await party.grow(pokemon, taken * per)
	return taken


## An experience item: `experience` given per item. On a Pokémon not an egg,
## below the level limit. How many: asked from 1 to the fewest of those
## held and those the experience left to the limit takes, cancel using
## none; then it is given (`Wildgrass.party.give_experience()`), each level
## said, evolving on the way. The party screen stays open while the bag
## holds one more.
func experience(read := Callable()) -> Dictionary:
	return {"can": _experience_can, "use": _experience_use.bind(read), "stays": true}


func _experience_can(_item: WgItem, pokemon: WgPokemon) -> bool:
	return not pokemon.is_egg() and party != null and pokemon.experience_to_limit() > 0


func _experience_use(item: WgItem, pokemon: WgPokemon, read: Callable) -> int:
	if not _experience_can(item, pokemon):
		return 0
	var per := maxi(int(_fields(item, read).get("experience", 0)), 1)
	var most := maxi(
		mini(
			ceili(float(pokemon.experience_to_limit()) / per),
			int(_bag.count(item.id)) if _bag != null else 1
		),
		1
	)
	var taken := 1
	if most > 1:
		var asked: Variant = await _dialogue.ask_number(
			how_many_text,
			{"min": 1, "max": most, "default": 1, "values": {"item": item.name_for(2)}}
		)
		if asked == null:
			return 0
		taken = int(asked)
	await party.give_experience(pokemon, taken * per)
	return taken


## Each kind's use; `read`, called with the item, gives its fields as the
## kind names them (its `data` without it). Methods, not lambdas: a lambda
## would keep this alive.
func heal(read := Callable()) -> Dictionary:
	return {"can": _heal_can.bind(read), "use": _heal_use.bind(read)}


func pp(read := Callable()) -> Dictionary:
	return {
		"can": _pp_can.bind(read),
		"move_text": which_pp_text,
		"move_can": _pp_move_can.bind(read),
		"move_use": _pp_move_use.bind(read)
	}


func all_pp(read := Callable()) -> Dictionary:
	return {"can": _pp_can.bind(read), "use": _all_pp_use.bind(read)}


func pp_up(read := Callable()) -> Dictionary:
	return {
		"can": _pp_up_can.bind(read),
		"move_text": which_pp_up_text,
		"move_can": _pp_up_move_can.bind(read),
		"move_use": _pp_up_move_use.bind(read)
	}


func ev(read := Callable()) -> Dictionary:
	return {"can": _ev_can.bind(read), "use": _ev_use.bind(read)}


func nature(read := Callable()) -> Dictionary:
	return {"can": _nature_can.bind(read), "use": _nature_use.bind(read)}


static func _fields(item: WgItem, read: Callable) -> Dictionary:
	return read.call(item) if read.is_valid() else item.data


## Not an egg; then the item's rule (`item_rules.gd`).
func _heal_can(item: WgItem, pokemon: WgPokemon, read: Callable) -> bool:
	return (
		not pokemon.is_egg()
		and _ItemRules.helps(
			_fields(item, read), pokemon.is_alive(), pokemon.hp, pokemon.max_hp(), pokemon.status
		)
	)


func _heal_use(item: WgItem, pokemon: WgPokemon, read: Callable) -> int:
	var fields := _fields(item, read)
	var before := pokemon.hp
	var amount := _ItemRules.hp_healed(fields, pokemon.max_hp())
	if amount > 0:
		pokemon.set_hp(pokemon.hp + amount)
	_ItemRules.change_friendship(pokemon, fields)
	if pokemon.hp > before:
		await _say(hp_text, {"pokemon": pokemon.display_name(), "count": pokemon.hp - before})
	var status := pokemon.status
	if not status.is_empty() and status in _ItemRules.statuses(fields):
		pokemon.status = &""
		pokemon.status_count = 0
		await _say(CURED.get(status, hp_text), {"pokemon": pokemon.display_name()})
	return 1


func _pp_can(_item: WgItem, pokemon: WgPokemon, _read: Callable) -> bool:
	return (
		not pokemon.is_egg()
		and pokemon.moves.any(
			func(slot: WgMoveSlot) -> bool: return slot != null and slot.pp < slot.max_pp
		)
	)


func _pp_move_can(_item: WgItem, _pokemon: WgPokemon, slot: WgMoveSlot, _read: Callable) -> bool:
	return slot.pp < slot.max_pp


func _pp_move_use(item: WgItem, pokemon: WgPokemon, slot: WgMoveSlot, read: Callable) -> int:
	var fields := _fields(item, read)
	slot.pp = _ItemRules.pp_restored(fields, slot)
	_ItemRules.change_friendship(pokemon, fields)
	await _say(pp_text, {"pokemon": pokemon.display_name(), "move": _move_name(slot)})
	return 1


func _all_pp_use(item: WgItem, pokemon: WgPokemon, read: Callable) -> int:
	var fields := _fields(item, read)
	for slot: WgMoveSlot in pokemon.moves:
		if slot != null:
			slot.pp = _ItemRules.pp_restored(fields, slot)
	_ItemRules.change_friendship(pokemon, fields)
	await _say(pp_text, {"pokemon": pokemon.display_name()})
	return 1


## The most PP a move may have: 8/5 of its base, as the reference.
func _top_pp(slot: WgMoveSlot) -> int:
	var move: WgMove = _moves.find(slot.move) if _moves != null else null
	return move.pp * 8 / 5 if move != null else slot.max_pp


func _pp_up_can(item: WgItem, pokemon: WgPokemon, read: Callable) -> bool:
	var can_rise := func(slot: WgMoveSlot) -> bool:
		return slot != null and _pp_up_move_can(item, pokemon, slot, read)
	return not pokemon.is_egg() and pokemon.moves.any(can_rise)


func _pp_up_move_can(_item: WgItem, _pokemon: WgPokemon, slot: WgMoveSlot, _read: Callable) -> bool:
	return _top_pp(slot) > slot.max_pp


## A fifth of its base more, or to the most (`max`); its PP full.
func _pp_up_move_use(item: WgItem, pokemon: WgPokemon, slot: WgMoveSlot, read: Callable) -> int:
	var fields := _fields(item, read)
	var move: WgMove = _moves.find(slot.move)
	var top := _top_pp(slot)
	slot.max_pp = top if bool(fields.get("max", false)) else mini(slot.max_pp + move.pp / 5, top)
	slot.pp = slot.max_pp
	_ItemRules.change_friendship(pokemon, fields)
	await _say(pp_up_text, {"pokemon": pokemon.display_name(), "move": _move_name(slot)})
	return 1


func _ev_limits() -> Array[int]:
	var config: WgPokemonConfig = _config.get_config(&"pokemon") if _config != null else null
	var limits: Array[int] = [252, 510]
	if config != null:
		limits.assign([config.max_ev, config.max_ev_total])
	return limits


static func _total_ev(pokemon: WgPokemon) -> int:
	var total := 0
	for stat: StringName in pokemon.evs:
		total += pokemon.evs[stat]
	return total


## Raising: the stat below its most and the total below its most;
## lowering: the stat above 0.
func _ev_can(item: WgItem, pokemon: WgPokemon, read: Callable) -> bool:
	var fields := _fields(item, read)
	var stat := StringName(str(fields.get("stat", "")))
	var count := int(fields.get("count", 0))
	if pokemon.is_egg() or not STAT_WORDS.has(stat) or count == 0:
		return false
	var limits := _ev_limits()
	if count > 0:
		return pokemon.evs.get(stat, 0) < limits[0] and _total_ev(pokemon) < limits[1]
	return pokemon.evs.get(stat, 0) > 0


## Asks how many, up to those that still change something (and those
## held), as the reference; none taken: nothing used.
func _ev_use(item: WgItem, pokemon: WgPokemon, read: Callable) -> int:
	var fields := _fields(item, read)
	var stat := StringName(str(fields.get("stat", "")))
	var count := int(fields.get("count", 0))
	var limits := _ev_limits()
	var now: int = pokemon.evs.get(stat, 0)
	var room := mini(limits[0] - now, limits[1] - _total_ev(pokemon)) if count > 0 else now
	var most := mini(
		ceili(float(room) / absi(count)), maxi(int(_bag.count(item.id)) if _bag != null else 1, 1)
	)
	var taken := 1
	if most > 1:
		var asked: Variant = await _dialogue.ask_number(
			how_many_text,
			{"min": 1, "max": most, "default": most, "values": {"item": item.name_for(2)}}
		)
		if asked == null:
			return 0
		taken = int(asked)
	pokemon.evs[stat] = clampi(now + count * taken, 0, now + room if count > 0 else now)
	for _time in taken:
		_ItemRules.change_friendship(pokemon, fields)
	await _say(
		ev_up_text if count > 0 else ev_down_text,
		{"pokemon": pokemon.display_name(), "stat": STAT_WORDS[stat]}
	)
	return taken


func _nature_of(fields: Dictionary) -> WgNature:
	var id := StringName(str(fields.get("nature", "")))
	return _natures.find(id) if _natures != null and not id.is_empty() else null


func _nature_can(item: WgItem, pokemon: WgPokemon, read: Callable) -> bool:
	var found := _nature_of(_fields(item, read))
	return not pokemon.is_egg() and found != null and found.number != pokemon.nature


func _nature_use(item: WgItem, pokemon: WgPokemon, read: Callable) -> int:
	var fields := _fields(item, read)
	pokemon.nature = _nature_of(fields).number
	_ItemRules.change_friendship(pokemon, fields)
	await _say(nature_text, {"pokemon": pokemon.display_name(), "item": item.name})
	return 1


func _move_name(slot: WgMoveSlot) -> String:
	var move: WgMove = _moves.find(slot.move) if _moves != null else null
	return move.name if move != null else String(slot.move)


func _say(text: String, values: Dictionary) -> void:
	if _dialogue != null:
		await _dialogue.say(text, {"values": values})
