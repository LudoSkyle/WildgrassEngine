# gdlint: disable=max-public-methods
# What a battle reads of a Pokémon: it stays one class.
## A Pokémon in a battle (feature 33): its party's Pokémon, and what the
## battle adds (stages, effects). Built at the start, it writes back at the
## end what a battle keeps: HP, status, PP, held item.
class_name WgBattler
extends RefCounted

## The stats stages change, and accuracy and evasion.
const STAGED: Array[StringName] = [
	&"attack", &"defense", &"speed", &"special_attack", &"special_defense", &"accuracy", &"evasion"
]
const MOST_STAGE := 6
## Every battle message's key starts so; one about a Pokémon of the foe's
## side ends in `.wild` or `.foe` (`key()`).
const KEYS := "wg.battle."

## The uses remembered by any battler so far (`history`'s `order`).
static var _remembered := 0

## The party's Pokémon it stands for.
var pokemon: WgPokemon
## 0: the player's side; 1: the foe's.
var side := 0
## Its index in its side's party.
var party_index := 0
## Its place on the field; -1: not on it.
var position := -1
## Its trainer (step 8): on the foe's side, an index into the setup's
## `trainers`; 0 on the player's side.
var trainer_index := 0
## Its side is a wild Pokémon's (its words say "The wild…").
var wild := false

var level := 1
var hp := 0
var max_hp := 0
var status: StringName = &""
## Sleep's count, kept with the Pokémon as the reference's.
var status_count := 0
## What it holds: read it for what is held (Thief, Trick, Mega Evolution,
## the experience's and the money's items); `active_item()` for what works.
var held_item: StringName = &""
## What its Pokémon holds after the battle: its own, unless a move took it
## for good (the player's Thief on a wild one, Pluck) or gave it one (the
## player's Thief).
var kept_item: StringName = &""
## Its ability in battle: none while suppressed (Gastro Acid), as the
## reference's `battle_ability_db_symbol`, so that every read, its effect's
## (`ability_of()`) and the direct ones (Levitate's, Magic Guard's), goes
## without it. Its Pokémon's is `own_ability`.
var ability: StringName = &"":
	get:
		return &"" if effect(&"ability_suppressed") != null else ability
## The ability it has back as it leaves the field: its Pokémon's, its Mega
## form's once Mega Evolved (step 11).
var own_ability: StringName = &""
## It Mega Evolved (step 11): it stays so until the battle ends.
var mega := false
## The effects of its ability and its held item, made by the battle
## (`battle_field.gd`); null until asked, or with none.
var ability_effect: WgAbilityEffect
var item_effect: WgItemEffect
var types: Array[StringName] = []
## A type a move added after its own (Trick-or-Treat), among `types`; &"":
## none.
var added_type: StringName = &""
## Copies of its moves: their PP go back at the end.
var moves: Array[WgMoveSlot] = []
## Each stat of `STAGED`: -6 to 6.
var stages: Dictionary[StringName, int] = {}
## Its status's effect, and its other effects (confusion, flinch…).
var status_effect: WgBattleEffect
var effects: Array[WgBattleEffect] = []
## The turn it last was on the field.
var last_battle_turn := -1
## The turn it came out on (0: at the start).
var came_out := -1
## Its action this turn: 0 first; -1 none planned or done.
var attack_order := -1
## The move it plans to use this turn (a Pledge waits for its ally's);
## null: none, or it came out since.
var planned_move: WgMove
## It has acted this turn.
var acted := false
## It changed places this turn (a triple's Shift): a move it aimed at the
## place it now stands on has no target.
var shifted := false
## The foe's HP share when it came out: its recall's words.
var foe_share_seen := 1.0
## The foes it met on the field (the reference's `encountered?`): only they
## give it experience when `hard_experience` (step 3).
var met: Array[WgBattler] = []
## A foe that fainted has given its experience (step 3).
var experience_given := false
## The moves it used, in order (the reference's history): `{move, turn,
## success, order}`, `success` true if it reached a target, `order` the
## count of uses remembered before it, by any battler, plus one (the last
## move of a battle: Copycat's).
var history: Array[Dictionary] = []

## True if the last blow it took was a critical hit (Anger Point).
var critical_taken := false
## Its form in the battle, its Pokémon's at first; changed by an ability
## (Schooling), never written back.
var form := 0
var _basis: Dictionary[StringName, int] = {}


static func of(made_from: WgPokemon, on_side: int, index: int) -> WgBattler:
	var battler := WgBattler.new()
	battler.pokemon = made_from
	battler.side = on_side
	battler.party_index = index
	battler.level = made_from.level
	battler.max_hp = made_from.max_hp()
	battler.hp = made_from.hp
	battler.status = made_from.status if made_from.hp > 0 else &""
	battler.status_count = made_from.status_count
	battler.held_item = made_from.held_item
	battler.kept_item = made_from.held_item
	battler.ability = made_from.ability
	battler.own_ability = made_from.ability
	battler.form = made_from.form
	var form := made_from.form_data()
	if form != null:
		battler.types.assign(form.types)
	for slot in made_from.moves:
		if slot != null and not slot.move.is_empty():
			battler.moves.append(slot.duplicate() as WgMoveSlot)
	for stat: StringName in [
		&"attack", &"defense", &"speed", &"special_attack", &"special_defense"
	]:
		battler._basis[stat] = made_from.stat(stat)
	battler.reset_stages()
	return battler


## Takes back from its Pokémon what a level changes (step 3): its level,
## stats, max and current HP; its stages and effects stay.
func refresh() -> void:
	level = pokemon.level
	max_hp = pokemon.max_hp()
	hp = pokemon.hp
	_take_stats()


## Takes its Pokémon's moves after one was learnt (step 3): a new one with
## its PP, a forgotten one gone, the others as they are in the battle.
func refresh_moves() -> void:
	var kept: Array[WgMoveSlot] = []
	for slot in pokemon.moves:
		if slot == null or slot.move.is_empty():
			continue
		var found: WgMoveSlot = null
		for mine in moves:
			if mine.move == slot.move:
				found = mine
				break
		kept.append(found if found != null else slot.duplicate() as WgMoveSlot)
	moves = kept


## A stat without stages nor effects, as the reference's `*_basis`.
func basis(stat: StringName) -> int:
	return _basis.get(stat, 0)


func is_alive() -> bool:
	return hp > 0


func on_field() -> bool:
	return position >= 0


## Its weight in kg, its form's; twice that with Heavy Metal (step 6e),
## unless `ability_felt` is false (a mold breaker's move).
func weight(ability_felt := true) -> float:
	var data := form_data()
	var found := data.weight if data != null else 0.0
	return found * 2.0 if ability_felt and ability == &"heavy_metal" else found


## Its form's data, `form`'s; null if its Pokémon is not bound.
func form_data() -> WgSpeciesForm:
	var kept := _wear_form()
	var data := pokemon.form_data()
	pokemon.form = kept
	return data


## Its picture (`front`, `back`) in its form.
func picture(kind: StringName) -> Texture2D:
	var kept := _wear_form()
	var found := pokemon.picture(kind)
	pokemon.form = kept
	return found


## Takes `new_form`: its types and stats (not its HP) become that form's;
## its Pokémon keeps its own.
func change_form(new_form: int) -> void:
	form = new_form
	var data := form_data()
	if data != null:
		types.assign(data.types)
	_take_stats()


func has_type(type: StringName) -> bool:
	return type in types


## The label of its name, for messages.
func name() -> String:
	return pokemon.display_name()


## A message's key for it: the player's, a wild one's (`.wild`) or a
## trainer's (`.foe`).
func key(base: String) -> String:
	if side == 0:
		return base
	return base + (".wild" if wild else ".foe")


## Adds `type` after its own, in place of the one added before (none:
## takes it away).
func add_type(type: StringName) -> void:
	if not added_type.is_empty():
		types.erase(added_type)
	added_type = type
	if not type.is_empty():
		types.append(type)


func reset_stages() -> void:
	for stat in STAGED:
		stages[stat] = 0


## The item whose effect works in `battle`, as the reference's
## `battle_item_db_symbol`: none while one of its effects or of the field's
## prevents it (Embargo, Magic Room) or under Klutz (its ability as read:
## back once suppressed), its held item else. No `battle` (a read out of
## one): no field read.
func active_item(battle: WgBattle) -> StringName:
	if battle != null:
		for found in battle.field_effects:
			if not found.is_dead() and found.on_held_item_use_prevention():
				return &""
	for found in effects:
		if not found.is_dead() and found.on_held_item_use_prevention():
			return &""
	return &"" if ability == &"klutz" else held_item


## Its effect of that name, else null.
func effect(effect_name: StringName) -> WgBattleEffect:
	for found in effects:
		if found.name == effect_name and not found.is_dead():
			return found
	return null


func add_effect(added: WgBattleEffect) -> void:
	added.holder = self
	effects.append(added)


## Its effects in the reference's order: its own, then its status's.
func all_effects() -> Array[WgBattleEffect]:
	var all: Array[WgBattleEffect] = []
	for found in effects:
		if not found.is_dead():
			all.append(found)
	if status_effect != null and not status_effect.is_dead():
		all.append(status_effect)
	return all


## Keeps in its `history` that it used `move` on `turn`.
func remember(move: WgMove, on_turn: int, success: bool) -> void:
	_remembered += 1
	history.append({"move": move, "turn": on_turn, "success": success, "order": _remembered})


## Its last use in its `history` (`success`: its last successful one);
## {} if none.
func last_used(success := false) -> Dictionary:
	for index in range(history.size() - 1, -1, -1):
		if not success or history[index]["success"]:
			return history[index]
	return {}


## Writes back what a battle keeps on its Pokémon.
func write_back() -> void:
	pokemon.hp = clampi(hp, 0, pokemon.max_hp())
	pokemon.status = status if hp > 0 else &""
	pokemon.status_count = status_count if hp > 0 else 0
	pokemon.held_item = kept_item
	for slot in moves:
		for kept in pokemon.moves:
			if kept != null and kept.move == slot.move:
				kept.pp = slot.pp
				break


## Its stats but HP, its Pokémon's in `form`.
func _take_stats() -> void:
	var kept := _wear_form()
	for stat: StringName in [
		&"attack", &"defense", &"speed", &"special_attack", &"special_defense"
	]:
		_basis[stat] = pokemon.stat(stat)
	pokemon.form = kept


## Its Pokémon put in `form` for a moment; the form to give it back.
func _wear_form() -> int:
	var kept := pokemon.form
	pokemon.form = form
	return kept


func _to_string() -> String:
	return "%s(%d:%d)" % [pokemon.species, side, party_index]
