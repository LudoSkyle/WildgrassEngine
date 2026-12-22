## The Hall of Fame (feature 52), as the reference keeps it: each victory
## registered, the League beaten or the title kept, with a copy of the
## team, the play time, the day and the trainer; saved, never forgotten.
## `enter()` registers one and shows it on the screen `hall_of_fame`.
class_name WgHallOfFameService
extends RefCounted

## An entry was registered.
signal registered(entry: WgHallOfFameEntry)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")

var log: _Log
var party: WgPartyService
var clock: WgClockService
var trainer: WgTrainerService
## Binds the Pokémon of a saved entry to the game's data.
var maker: WgPokemonService
var screens: WgScreensService
## The victories, the first first.
var entries: Array[WgHallOfFameEntry] = []
## The computer's time now, in seconds; a test gives its own.
var now := func() -> int: return int(Time.get_unix_time_from_system())


func _init(
	logger: _Log,
	party_service: WgPartyService,
	clock_service: WgClockService,
	trainer_service: WgTrainerService
) -> void:
	log = logger
	party = party_service
	clock = clock_service
	trainer = trainer_service


## Registers a victory won as `mode` (`league`, `title_defense`…): a copy
## of each Pokémon of the party now, eggs too, the play time, the day and
## the trainer. Returns it, last of `entries`.
func register(mode := &"league") -> WgHallOfFameEntry:
	var entry := WgHallOfFameEntry.new()
	entry.mode = mode
	for pokemon: WgPokemon in party.all() if party != null else []:
		var copy := WgPokemon.from_data(pokemon.to_data())
		if maker != null:
			maker.bind(copy)
		entry.team.append(copy)
	entry.seconds = int(clock.seconds) if clock != null else 0
	entry.date = int(now.call())
	if trainer != null:
		entry.trainer_name = trainer.name
		entry.trainer_id = trainer.shown_id()
		entry.girl = trainer.girl
	entries.append(entry)
	registered.emit(entry)
	return entry


## Registers a victory won as `mode`, then shows it on the screen
## `hall_of_fame` and waits until it closes. `music`: its music, "" the
## audio role `hall_of_fame`; `keep_music`: the music playing goes on.
## Without screens, registered all the same, logged.
func enter(mode := &"league", music := &"", keep_music := false) -> void:
	var entry := register(mode)
	if screens == null:
		log.error(&"hall_of_fame", "no screens to show the Hall of Fame on")
		return
	var screen := screens.open(
		&"hall_of_fame", {"entry": entry, "music": music, "keep_music": keep_music}
	)
	if screen != null and not screen.is_closed():
		await screen.closed


## The last victory, or null.
func last() -> WgHallOfFameEntry:
	return entries.back() if not entries.is_empty() else null


## How many victories were won as `mode`; "": all of them.
func count(mode := &"") -> int:
	if mode.is_empty():
		return entries.size()
	return entries.filter(func(entry: WgHallOfFameEntry) -> bool: return entry.mode == mode).size()


## The `hall_of_fame` part of a saved game: each entry.
func state() -> Dictionary:
	return {
		"entries": entries.map(func(entry: WgHallOfFameEntry) -> Dictionary: return entry.to_data())
	}


## A saved game; a Pokémon whose species is not in the game is kept,
## logged.
func restore(saved: Dictionary) -> void:
	reset()
	var kept: Variant = saved.get("entries", [])
	for data: Variant in kept if kept is Array else []:
		if not data is Dictionary:
			continue
		var entry := WgHallOfFameEntry.from_data(data)
		for pokemon: WgPokemon in entry.team:
			if maker != null and not maker.bind(pokemon):
				log.warn(
					&"hall_of_fame",
					(
						"a Pokémon's species '%s' in the Hall of Fame is not in the game"
						% pokemon.species
					)
				)
		entries.append(entry)


## A new game: no victory.
func reset() -> void:
	entries.clear()
