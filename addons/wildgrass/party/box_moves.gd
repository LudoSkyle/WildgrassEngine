## The places of the PC's box screen (`WgBoxesScreen`) and the moves
## between them. A place is `Vector3i(zone, box, slot)`, its zone a
## `WgBoxesScreen.Zone`: a box's place, a battle box's with its battle box,
## a party's with -1. The screen says where the cursor is; this moves the
## Pokémon.
extends RefCounted

const _BOX := WgBoxesScreen.Zone.BOX
const _PARTY := WgBoxesScreen.Zone.PARTY
const _BATTLE := WgBoxesScreen.Zone.BATTLE

var party: WgPartyService
var boxes: WgBoxesService


func _init(party_service: WgPartyService, boxes_service: WgBoxesService) -> void:
	party = party_service
	boxes = boxes_service


## The Pokémon at `place`; null if none.
func at(place: Vector3i) -> WgPokemon:
	match place.x:
		_BOX:
			return boxes.at(place.y, place.z)
		_PARTY:
			return party.at(place.z)
		_BATTLE:
			return boxes.battle_at(place.y, place.z)
	return null


## Takes the Pokémon out of a box's place or a battle box's.
func take(place: Vector3i) -> void:
	if place.x == _BOX:
		boxes.take(place.y, place.z)
	else:
		boxes.battle_take(place.y, place.z)


## Puts `pokemon` in a box's place or a battle box's: healed.
func put(place: Vector3i, pokemon: WgPokemon) -> void:
	if place.x == _BOX:
		boxes.put(place.y, place.z, pokemon)
	else:
		boxes.battle_put(place.y, place.z, pokemon)


## Who is in the party once `lifted`, from `from`, is laid down on `to`,
## where `under` is: between the party and another zone, the one leaving
## the party is out, the one coming in is in.
func party_after(
	from: Vector3i, to: Vector3i, lifted: WgPokemon, under: WgPokemon
) -> Array[WgPokemon]:
	var after := party.all()
	if (from.x == _PARTY) != (to.x == _PARTY):
		var from_party := from.x == _PARTY
		after.erase(lifted if from_party else under)
		var coming := under if from_party else lifted
		if coming != null:
			after.append(coming)
	return after


## False if the party `after` a move would be empty, or would lose its last
## able Pokémon; a party with none able may take any.
func keeps_healthy(after: Array[WgPokemon]) -> bool:
	return not after.is_empty() and (party.alive_count() == 0 or _able(after) > 0)


## Moves `lifted`, from `from`, onto `to`, where `under` is, as
## `party_after()` plans it: swapped with it, or after the party's last; a
## Pokémon laid in a box or a battle box healed (`Wildgrass.boxes.put()`).
func apply(from: Vector3i, to: Vector3i, lifted: WgPokemon, under: WgPokemon) -> void:
	if from.x == _PARTY and to.x == _PARTY:
		if under != null:
			party.swap(from.z, to.z)
		else:
			party.remove(from.z)
			party.put(party.size(), lifted)
	elif from.x == _PARTY:
		if under != null:
			take(to)
			party.put(from.z, under)
		else:
			party.remove(from.z)
		put(to, lifted)
	elif to.x == _PARTY:
		take(from)
		if under != null:
			party.put(to.z, lifted)
			put(from, under)
		else:
			party.put(party.size(), lifted)
	elif from.x == _BOX and to.x == _BOX:
		boxes.swap(from.y, from.z, to.y, to.z)
	elif from.x == _BATTLE and to.x == _BATTLE:
		boxes.battle_swap(from.y, from.z, to.y, to.z)
	else:
		take(from)
		if under != null:
			take(to)
			put(from, under)
		put(to, lifted)


func _able(among: Array[WgPokemon]) -> int:
	return among.filter(func(pokemon: WgPokemon) -> bool: return pokemon.is_alive()).size()
