## One victory in the Hall of Fame (feature 49): how it was won, the team
## as it was, the play time and the day, and the trainer who won it.
## `WgHallOfFameService.register()` makes it; the save keeps it.
class_name WgHallOfFameEntry
extends RefCounted

## How it was won: `league` (the League beaten), `title_defense` (the
## title kept), or a game's own word.
var mode: StringName = &"league"
## A copy of each Pokémon of the party then, eggs too, in the party's order.
var team: Array[WgPokemon] = []
## The play time then, in seconds.
var seconds := 0
## The computer's time then, in seconds (Unix).
var date := 0
## The trainer's name then.
var trainer_name := ""
## The trainer's id as a card shows it (five digits).
var trainer_id := 0
## True if the girl was played.
var girl := false


## As a Dictionary JSON holds: each Pokémon as its `to_data()`.
func to_data() -> Dictionary:
	return {
		"mode": str(mode),
		"team": team.map(func(pokemon: WgPokemon) -> Dictionary: return pokemon.to_data()),
		"seconds": seconds,
		"date": date,
		"trainer_name": trainer_name,
		"trainer_id": trainer_id,
		"girl": girl,
	}


## An entry from `to_data()`'s; its Pokémon not bound. A field missing
## keeps its default; a member that is not a Dictionary is left out.
static func from_data(data: Dictionary) -> WgHallOfFameEntry:
	var entry := WgHallOfFameEntry.new()
	entry.mode = StringName(str(data.get("mode", "league")))
	var members: Variant = data.get("team", [])
	for member: Variant in members if members is Array else []:
		if member is Dictionary:
			entry.team.append(WgPokemon.from_data(member))
	entry.seconds = int(data.get("seconds", 0))
	entry.date = int(data.get("date", 0))
	entry.trainer_name = str(data.get("trainer_name", ""))
	entry.trainer_id = int(data.get("trainer_id", 0))
	entry.girl = bool(data.get("girl", false))
	return entry
