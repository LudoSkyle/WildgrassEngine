## Mimicry, as the reference's: on a terrain, as its holder comes in or as
## the terrain changes, it takes that terrain's type alone (`TYPES`),
## grounded or not: its banner, "{pokemon}'s type changed to {type}!"; none
## left, its own types back (its own Pokémon's, even transformed), its
## banner, "{pokemon} returned to its original type!". A type added (Trick-
## or-Treat) stays, as the main games.
extends WgAbilityEffect

## Each terrain's type.
const TYPES: Dictionary[StringName, StringName] = {
	&"electric_terrain": &"electric",
	&"grassy_terrain": &"grass",
	&"misty_terrain": &"fairy",
	&"psychic_terrain": &"psychic",
}

## True while its types are a terrain's.
var _changed := false


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if with == holder:
		_changed = false
		if battle.terrain != null:
			_follow(battle, battle.terrain.name)
	elif who == holder:
		_changed = false


func on_terrain_change(battle: WgBattle, terrain: StringName, _last: StringName) -> void:
	_follow(battle, terrain)


## Rotated in (feature 46): the terrain may have changed meanwhile.
func rotated_in(battle: WgBattle) -> void:
	_follow(battle, battle.terrain.name if battle.terrain != null else &"")


## Takes `terrain`'s type, or its own back without one.
func _follow(battle: WgBattle, terrain: StringName) -> void:
	var type: StringName = TYPES.get(terrain, &"")
	var wanted: Array[StringName] = []
	if not type.is_empty():
		wanted.append(type)
	elif _changed:
		var own := holder.pokemon.species_data().find_form(holder.form)
		if own == null:
			return
		wanted.assign(own.types)
	else:
		return
	_changed = not type.is_empty()
	var added := holder.added_type
	var before := holder.types.filter(func(one: StringName) -> bool: return one != added)
	if before == wanted:
		return
	holder.set_types(wanted)
	if not added in wanted:
		holder.add_type(added)
	show_banner(battle)
	if type.is_empty():
		battle.say("wg.battle.mimicry.ended", {"pokemon": holder.name()}, holder)
		return
	var found := battle.types.find(type) if battle.types != null else null
	battle.say(
		"wg.battle.mimicry",
		{"pokemon": holder.name(), "type": found.name if found != null else String(type)},
		holder
	)
