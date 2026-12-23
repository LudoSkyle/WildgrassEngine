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
## The PP of each move it copies as it transforms (Transform, Imposter),
## its most too, as the reference's.
const TRANSFORMED_PP := 5
## The effects its ability reads none under, kept till it is out: suppressed
## (Gastro Acid), and by a Neutralizing Gas.
const SUPPRESSING: Array[StringName] = [&"ability_suppressed", &"neutralized"]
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
## In a rotation battle (feature 46), where it stands out of the field,
## seen from its trainer: `left` or `right` of the front; empty: at the
## front, or in its ball.
var ring: StringName = &""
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
## The item it lost last, used up or not (eaten, thrown, given, knocked
## off), till it holds one again (design 41, batch 13), as the reference's
## consumed item: what Recycle brings back. Empty: none.
var used_up_item: StringName = &""
## True once it ate a berry this battle, its own or another's (Pluck, one
## thrown at it), or threw one (Fling): Belch works.
var ate_berry := false
## True while its stats rise as a foe's did (Mirror Herb, Opportunist): no
## foe is told of what it takes (`on_foe_stat_rise`), or two would copy each
## other for ever.
var copying_rises := false
## Its ability in battle: none while suppressed (Gastro Acid, Neutralizing
## Gas), as the reference's `battle_ability_db_symbol`, so that every read,
## its effect's (`ability_of()`) and the direct ones (Levitate's, Magic
## Guard's), goes without it. Its Pokémon's is `own_ability`.
var ability: StringName = &"":
	get:
		for name_of in SUPPRESSING:
			if effect(name_of) != null:
				return &""
		return _ability
	set(value):
		_ability = value
## The ability it has back as it leaves the field: its Pokémon's, its Mega
## form's once Mega Evolved (step 11).
var own_ability: StringName = &""
## It Mega Evolved (step 11): it stays so until the battle ends.
var mega := false
## The abilities it used that work once a battle (Intrepid Sword); kept as it
## leaves the field.
var abilities_used: Array[StringName] = []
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
## Out of reach as the screen was last told (`WgBattle.show_reach()`).
var hidden := false
## The turn it last was on the field.
var last_battle_turn := -1
## The turn it came out on (0: at the start, at a rotation battle's back
## too).
var came_out := -1
## In a rotation battle (feature 46), the turn of its first move since it
## last rotated to the front; -1 if it never did.
var rotated_in := -1
## Its action this turn: 0 first; -1 none planned or done.
var attack_order := -1
## The move it plans to use this turn (a Pledge waits for its ally's);
## null: none, or it came out since.
var planned_move: WgMove
## It has acted this turn.
var acted := false
## The last turn a stat of its rose, and the last one fell, by a stage
## changed (`change_stage()` of `battle_statuses.gd`: Burning Jealousy, Lash
## Out); -1: none since it came out.
var raised_on := -1
var lowered_on := -1
## A bag item was used in its place this turn (Core Enforcer).
var used_item := false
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
## success, order, called, side, position}`, `success` true if it reached
## a target, `order` the count of uses remembered before it, by any
## battler, plus one (the last move of a battle: Copycat's), `called` true
## for a move another called (Mirror Move's copy), not one chosen, `side`
## and `position` the place it was aimed at (-1: none known; Instruct).
var history: Array[Dictionary] = []
## The damage it took, as the reference's damage history, kept the whole
## battle (`hurt()` of `WgBattle`): each `{turn, lost, from, move, ko}`,
## `from` the user of the move that dealt it, held weakly (null: none; read
## it with `dealer()`), `move` that move (null: none), `ko` true if it
## fainted. A blow its doll took is not in it.
var damage_taken: Array[Dictionary] = []

## True if the last blow it took was a critical hit (Anger Point).
var critical_taken := false
## Its form in the battle, its Pokémon's at first; changed by an ability
## (Schooling), never written back.
var form := 0
## The Pokémon it transformed into (Transform, Imposter); null: none.
## Held weakly: two may copy each other.
var transform: WgBattler:
	get:
		return _transform.get_ref() as WgBattler if _transform != null else null
	set(value):
		_transform = weakref(value) if value != null else null
## Illusion (design 41, batch 41, `battle_illusion.gd`): the Pokémon it
## shows itself as, its name, gender, picture, cry and ball, its types and
## stats its own; null: none.
var illusion: WgPokemon
var _basis: Dictionary[StringName, int] = {}
## The stats set in the battle (`set_basis()`), over `_basis`.
var _basis_set: Dictionary[StringName, int] = {}
## The weight set in the battle (`set_weight()`); below 0: none.
var _weight_set := -1.0
var _transform: WeakRef
## Its ability, even while suppressed (`ability`).
var _ability: StringName = &""
## While transformed: the Pokémon it looks like, in its form.
var _look: WgPokemon
var _look_form := 0
## While transformed: what it had before, back as it leaves the field.
var _own_moves: Array[WgMoveSlot] = []
var _own_types: Array[StringName] = []
var _own_ability: StringName = &""
## Mimic's copy (design 41, batch 18): the slot it took the place of
## (`slot`) at `index`, back as it leaves the field (`unmimic()`).
var _mimicked := {}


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
## Transformed, its own, kept for later, as the reference's.
func refresh_moves() -> void:
	var kept: Array[WgMoveSlot] = []
	for slot in pokemon.moves:
		if slot == null or slot.move.is_empty():
			continue
		var found: WgMoveSlot = null
		for mine in own_moves():
			if mine.move == slot.move:
				found = mine
				break
		kept.append(found if found != null else slot.duplicate() as WgMoveSlot)
	if is_transformed():
		_own_moves = kept
	else:
		moves = kept


## Its own moves: `moves`, or those it had before it transformed.
func own_moves() -> Array[WgMoveSlot]:
	return _own_moves if is_transformed() else moves


## Becomes a copy of `target` (Transform, Imposter), as the reference's:
## its looks (form, weight, shininess, gender, cry), its ability, its types
## (not one added after them: its own stays), its stats but HP and their
## stages but accuracy's and evasion's, its moves with `TRANSFORMED_PP`
## each. A typeless target gives Normal. Its name, level, HP, status and
## item stay.
func transform_into(target: WgBattler) -> void:
	_own_moves = moves
	_own_types.assign(types)
	if not added_type.is_empty():
		_own_types.erase(added_type)
	_own_ability = _ability
	transform = target
	# A disguised target's look, its illusion's (Illusion), as the
	# reference's; its types, stats and moves its own.
	_look = target.shown_like()
	_look_form = target.shown_form()
	_ability = target._ability
	var copied: Array[StringName] = []
	copied.assign(target.types)
	if not target.added_type.is_empty():
		copied.erase(target.added_type)
	if copied.is_empty():
		copied.append(&"normal")
	if not added_type.is_empty():
		copied.append(added_type)
	types = copied
	_basis_set.clear()
	for stat: StringName in [
		&"attack", &"defense", &"speed", &"special_attack", &"special_defense"
	]:
		_basis[stat] = target.basis(stat)
	for stat: StringName in [
		&"attack", &"defense", &"speed", &"special_attack", &"special_defense"
	]:
		stages[stat] = target.stages[stat]
	var copies: Array[WgMoveSlot] = []
	for slot in target.moves:
		copies.append(WgMoveSlot.of(slot.move, TRANSFORMED_PP))
	moves = copies


## Its own self back (leaving the field, fainting): its looks, ability,
## types, stats and moves; a type added after its own is gone already.
func untransform() -> void:
	if not is_transformed():
		return
	transform = null
	_look = null
	moves = _own_moves
	_ability = _own_ability
	types.assign(_own_types)
	_take_stats()


## Its move in slot `index` becomes `copied` (Mimic) till it leaves the
## field, the slot it had kept, as the reference's.
func mimic(index: int, copied: WgMoveSlot) -> void:
	_mimicked = {"index": index, "slot": moves[index]}
	moves[index] = copied


## The slot Mimic took the place of back, as it leaves the field.
func unmimic() -> void:
	if _mimicked.is_empty():
		return
	moves[int(_mimicked["index"])] = _mimicked["slot"]
	_mimicked = {}


## True while it is a copy (Transform, Imposter).
func is_transformed() -> bool:
	return _look != null


## The Pokémon it looks like: its own, or the one it transformed into's.
func looks_like() -> WgPokemon:
	return _look if _look != null else pokemon


## The form it looks like: its own `form`, or the transformed into's.
func look_form() -> int:
	return _look_form if _look != null else form


## The Pokémon it shows: the one it transformed into, else its illusion's
## (`illusion`), else its own.
func shown_like() -> WgPokemon:
	if _look != null:
		return _look
	return illusion if illusion != null else pokemon


## The form it shows, `shown_like()`'s.
func shown_form() -> int:
	if _look != null:
		return _look_form
	return illusion.form if illusion != null else form


## What `picture()` reads, kept as it is now: `look`, the Pokémon it shows
## (`shown_like()`), `form`, its form, `name`, its name, and `ball`, the
## ball it shows (an illusion's) (a `form` event's, `battle_transform.gd`).
func look_values() -> Dictionary:
	return {
		"look": shown_like(),
		"form": shown_form(),
		"name": name(),
		"ball": (illusion if illusion != null else pokemon).ball,
	}


## Its gender in the battle: the one it shows's (Attract, its bar), an
## illusion's too, as the reference's.
func gender() -> WgPokemon.Gender:
	return shown_like().gender


## A stat without stages nor effects, as the reference's `*_basis`: the
## one set in the battle (`set_basis()`), else its Pokémon's.
func basis(stat: StringName) -> int:
	return _basis_set.get(stat, _basis.get(stat, 0))


## Sets its `stat` to `value` till it leaves the field (`clear_basis()`),
## a level gained or a form changed under it (Power Split, Speed Swap,
## Power Trick: design 41, batch 23), as the reference's `*_basis=`.
func set_basis(stat: StringName, value: int) -> void:
	_basis_set[stat] = value


## Its stats and weight set in the battle gone (`set_basis()`,
## `set_weight()`): it left the field.
func clear_basis() -> void:
	_basis_set.clear()
	_weight_set = -1.0


## Sets its weight, in kg, before its ability, till it leaves the field
## (`clear_basis()`: Autotomize, design 41, batch 24), as the reference's
## `weight=`.
func set_weight(value: float) -> void:
	_weight_set = value


func is_alive() -> bool:
	return hp > 0


func on_field() -> bool:
	return position >= 0


## True if it is in its ball: neither on the field nor at a rotation
## battle's back (feature 46), so a switch may bring it out.
func in_ball() -> bool:
	return position < 0 and ring.is_empty()


## True if `turn` is its first turn out (Fake Out, First Impression, Mat
## Block): the turn after it came out, or its first turn since it rotated
## to the front (feature 46).
func first_turn_out(turn: int) -> bool:
	return turn == came_out + 1 or turn == rotated_in


## Its weight in kg, its form's or the one set in the battle
## (`set_weight()`); twice that with Heavy Metal (step 6e),
## half with Light Metal (design 41, batch 37), unless `ability_felt` is
## false (a mold breaker's move).
func weight(ability_felt := true) -> float:
	var data := form_data()
	var found := data.weight if data != null else 0.0
	if _weight_set >= 0.0:
		found = _weight_set
	if not ability_felt:
		return found
	match ability:
		&"heavy_metal":
			return found * 2.0
		&"light_metal":
			return found / 2.0
	return found


## Its form's data, `form`'s, or the transformed into's (`looks_like()`);
## null if its Pokémon is not bound.
func form_data() -> WgSpeciesForm:
	var shown := looks_like()
	var kept := shown.form
	shown.form = look_form()
	var data := shown.form_data()
	shown.form = kept
	return data


## Its picture (`front`, `back`) in its form, or the one it shows's
## (`shown_like()`).
func picture(kind: StringName) -> Texture2D:
	var shown := shown_like()
	var kept := shown.form
	shown.form = shown_form()
	var found := shown.picture(kind)
	shown.form = kept
	return found


## Takes `new_form`: its types and stats (not its HP) become that form's;
## its Pokémon keeps its own. Transformed, its copy takes it (a copied
## Schooling), its stats and its own form as they are.
func change_form(new_form: int) -> void:
	if is_transformed():
		_look_form = new_form
	else:
		form = new_form
	var data := form_data()
	if data != null:
		types.assign(data.types)
	_take_stats()


func has_type(type: StringName) -> bool:
	return type in types


## The label of its name, for messages: its illusion's while it has one.
func name() -> String:
	return (illusion if illusion != null else pokemon).display_name()


## A message's key for it: the player's, a wild one's (`.wild`) or a
## trainer's (`.foe`).
func key(base: String) -> String:
	if side == 0:
		return base
	return base + (".wild" if wild else ".foe")


## Takes `new_types` as its own for the battle (Burn Up, Protean), the
## type added after them gone; a copy's (Transform) own types to come back
## stay as they were. Leaving the field, its form's come back.
func set_types(new_types: Array[StringName]) -> void:
	added_type = &""
	types.assign(new_types)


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


## Keeps in its `history` that it used `move` on `turn` (`called`: a move
## another called), aimed at `side` and `position`.
func remember(
	move: WgMove, on_turn: int, success: bool, called := false, side := -1, position := -1
) -> void:
	_remembered += 1
	(
		history
		. append(
			{
				"move": move,
				"turn": on_turn,
				"success": success,
				"order": _remembered,
				"called": called,
				"side": side,
				"position": position,
			}
		)
	)


## Keeps in its `damage_taken` that it lost `lost` HP on `turn`, from the
## move `move` of `from` (null: none).
func take_damage(on_turn: int, lost: int, from: WgBattler = null, move: WgMove = null) -> void:
	(
		damage_taken
		. append(
			{
				"turn": on_turn,
				"lost": lost,
				"from": weakref(from) if from != null else null,
				"move": move,
				"ko": hp == 0,
			}
		)
	)


## The damage it took on `turn` (`damage_taken`).
func damage_on(on_turn: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for taken in damage_taken:
		if taken["turn"] == on_turn:
			found.append(taken)
	return found


## The user of the move that dealt `taken`, one of `damage_taken`; null:
## none, or freed.
static func dealer(taken: Dictionary) -> WgBattler:
	var from: WeakRef = taken["from"]
	return from.get_ref() as WgBattler if from != null else null


## Its last use in its `history` (`success`: its last successful one);
## {} if none.
func last_used(success := false) -> Dictionary:
	for index in range(history.size() - 1, -1, -1):
		if not success or history[index]["success"]:
			return history[index]
	return {}


## True if its last use failed: none of its uses on that turn succeeded,
## as the reference's (Stomping Tantrum); false if it used none.
func last_failed() -> bool:
	var last := last_used()
	return not last.is_empty() and last_used(true).get("turn", -1) != last["turn"]


## True if it chose and used the move `id` this battle, whether it failed
## or not (its `history`, kept on a switch, as the reference's): a move
## another called is not counted.
func has_used(id: StringName) -> bool:
	return history.any(
		func(used: Dictionary) -> bool:
			return not used["called"] and (used["move"] as WgMove).id == id
	)


## Writes back what a battle keeps on its Pokémon: its own moves' PP, not
## a transformed copy's, Mimic's own slot's in place of its copy.
func write_back() -> void:
	pokemon.hp = clampi(hp, 0, pokemon.max_hp())
	pokemon.status = status if hp > 0 else &""
	pokemon.status_count = status_count if hp > 0 else 0
	pokemon.held_item = kept_item
	var own := own_moves().duplicate()
	if not _mimicked.is_empty():
		own.append(_mimicked["slot"])
	for slot: WgMoveSlot in own:
		for kept in pokemon.moves:
			if kept != null and kept.move == slot.move:
				kept.pp = slot.pp
				break


## Its stats but HP, its Pokémon's in `form`; transformed, the copied ones
## stay.
func _take_stats() -> void:
	if is_transformed():
		return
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
