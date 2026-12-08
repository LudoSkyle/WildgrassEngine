## The rules of the healing and PP items (feature 8), read from an item's
## fields: one rule, whether the bag uses it on a Pokémon or a battle on a
## battler (feature 33).
extends RefCounted

## The most friendship a Pokémon has.
const MOST_FRIENDSHIP := 255


## The statuses it cures (`statuses`), `fainted` if it revives.
static func statuses(fields: Dictionary) -> Array[StringName]:
	var found: Array[StringName] = []
	for status: Variant in fields.get("statuses", []):
		found.append(StringName(str(status)))
	return found


## True if it does something to one `alive` or not, at `hp` of `max_hp`,
## with `status`: a fainted one only by an item that revives, and only it;
## then HP below its most, if it heals HP, or a status it cures.
static func helps(
	fields: Dictionary, alive: bool, hp: int, max_hp: int, status: StringName
) -> bool:
	var cured := statuses(fields)
	if alive == (&"fainted" in cured):
		return false
	var heals_hp := int(fields.get("hp", 0)) > 0 or float(fields.get("hp_rate", 0.0)) > 0.0
	return heals_hp and hp < max_hp or (not status.is_empty() and status in cured)


## The HP it heals of `max_hp`: `hp`, plus `hp_rate` of the most, at least 1.
static func hp_healed(fields: Dictionary, max_hp: int) -> int:
	var rate := float(fields.get("hp_rate", 0.0))
	return int(fields.get("hp", 0)) + (maxi(int(max_hp * rate), 1) if rate > 0.0 else 0)


## `slot`'s PP once it restores its `pp`, at most its most.
static func pp_restored(fields: Dictionary, slot: WgMoveSlot) -> int:
	return mini(slot.pp + int(fields.get("pp", 0)), slot.max_pp)


## Changes `pokemon`'s friendship by its `friendship` (signed), within 0
## and the most.
static func change_friendship(pokemon: WgPokemon, fields: Dictionary) -> void:
	pokemon.friendship = clampi(
		pokemon.friendship + int(fields.get("friendship", 0)), 0, MOST_FRIENDSHIP
	)
