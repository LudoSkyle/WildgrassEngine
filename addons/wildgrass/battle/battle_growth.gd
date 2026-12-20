## What a battle leaves its Pokémon to grow on (feature 29), as the
## reference's: the counts of the evolutions that count in battle, and the
## Pokérus (`WgPokerus`). A Pokémon whose form evolves by one of the counting
## conditions (`evolution_conditions.gd`) adds to its `evolution_count`
## what that condition counts. `critical_hits`: its critical hits, back to 0
## as a battle ends under the number (all in one battle); `move_hits`: the
## blows of its `move`; `knocked_out`: the foes of `species` holding `item`
## it knocks out; `recoil`: the HP it loses to recoil and stands, back to 0
## as it faints. Only the player's own count: a foe caught keeps none, as
## the reference's. The battle calls each as it happens; the battle service
## calls `finish()` once it is over.
extends RefCounted

## The counting conditions' types.
const TYPES: Array[StringName] = [&"critical_hits", &"move_hits", &"knocked_out", &"recoil"]


## The first counting condition of `pokemon`'s form's evolutions (form 0's
## when its own has none); `{}` if none: it counts nothing.
static func counting(pokemon: WgPokemon) -> Dictionary:
	var form := pokemon.form_data() if pokemon != null else null
	var species := pokemon.species_data() if form != null else null
	if form != null and form.evolutions.is_empty() and species.find_form(0) != null:
		form = species.find_form(0)
	for evolution: Dictionary in form.evolutions if form != null else []:
		for condition: Dictionary in evolution.get("conditions", []):
			if StringName(str(condition.get("type", ""))) in TYPES:
				return condition
	return {}


## A blow of `move` of `user` landed on its target: a critical hit counts
## for `critical_hits`, a blow of the condition's move for `move_hits`.
static func after_blow(user: WgBattler, move: WgMove, critical: bool) -> void:
	var condition := counting(user.pokemon) if _own(user) else {}
	match StringName(str(condition.get("type", ""))):
		&"critical_hits":
			if critical:
				user.pokemon.evolution_count += 1
		&"move_hits":
			if move != null and move.id == StringName(str(condition.get("move", ""))):
				user.pokemon.evolution_count += 1


## `battler` fainted, hurt by `from` (null: by nothing): its `recoil` count
## goes back to 0; `from` counts it for `knocked_out` if it is of the
## condition's species, holding its item.
static func fainted(battler: WgBattler, from: WgBattler) -> void:
	var own := counting(battler.pokemon) if _own(battler) else {}
	if StringName(str(own.get("type", ""))) == &"recoil":
		battler.pokemon.evolution_count = 0
	if from == null or not _own(from):
		return
	var condition := counting(from.pokemon)
	if (
		StringName(str(condition.get("type", ""))) == &"knocked_out"
		and battler.pokemon.species == StringName(str(condition.get("species", "")))
		and battler.held_item == StringName(str(condition.get("item", "")))
	):
		from.pokemon.evolution_count += 1


## `user` lost `lost` HP to recoil: counted for `recoil` if it stands.
static func recoiled(user: WgBattler, lost: int) -> void:
	var condition := counting(user.pokemon) if _own(user) else {}
	if user.is_alive() and StringName(str(condition.get("type", ""))) == &"recoil":
		user.pokemon.evolution_count += lost


## After `battle`, whatever its result: each of the player's own that
## counts may evolve (`leveled`), a `critical_hits` count under its number
## back to 0 first; then, with `party`, the Pokérus is caught by the
## player's own that were on the field and passed on
## (`WgPokerus.after_battle`), drawn by the battle's `random`.
static func finish(battle: WgBattle, party: WgPartyService) -> void:
	var fought: Array[WgPokemon] = []
	for battler: WgBattler in battle.sides[0]:
		if battler.trainer_index == 0 and battler.last_battle_turn > 0:
			fought.append(battler.pokemon)
		var condition := counting(battler.pokemon)
		if not _own(battler) or condition.is_empty():
			continue
		if (
			StringName(str(condition["type"])) == &"critical_hits"
			and battler.pokemon.evolution_count < int(condition.get("value", 0))
		):
			battler.pokemon.evolution_count = 0
		if not battler.pokemon in battle.leveled:
			battle.leveled.append(battler.pokemon)
	if party != null:
		WgPokerus.after_battle(party.all(), fought, battle.random)


## True for the player's own Pokémon, not an ally's nor a foe's.
static func _own(battler: WgBattler) -> bool:
	return battler.side == 0 and battler.trainer_index == 0
