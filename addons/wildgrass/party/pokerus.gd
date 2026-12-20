## The Pokérus (feature 29), as the reference's: a Pokémon's `pokerus`, its
## strain (1 to 15) in the high 4 bits and the days left in the low 4,
## infected while days are left, cured once none are. Caught after a
## battle, passed on to the party's neighbours, and each day gone by
## (`Wildgrass.daytime`) taking a day off the party's infected. The engine
## holds one (`Wildgrass.pokerus`), its last day counted kept in the save.
class_name WgPokerus
extends RefCounted

## Its chance to be caught by a Pokémon that fought, in `OUT_OF`.
const CHANCE := 3
const OUT_OF := 65536
## The days at most taken off at once, as the reference's on a game loaded:
## the most a strain lasts.
const MOST_DAYS := 4

## The party whose infected lose the days.
var party: WgPartyService
## The time whose days go by; null: none do.
var daytime: WgDaytimeService

## The last day counted; -1: none yet, the next one only noted.
var _last_day := -1
## The source of the hour that day was counted by (`WgDaytimeService.source`):
## another's days are not the same, the next one only noted.
var _source := ""


func _init(party_service: WgPartyService, daytime_service: WgDaytimeService) -> void:
	party = party_service
	daytime = daytime_service


## True while `pokemon` has days left.
static func is_infected(pokemon: WgPokemon) -> bool:
	return pokemon.pokerus & 0x0F > 0


## True once it had it and has no day left.
static func is_cured(pokemon: WgPokemon) -> bool:
	return pokemon.pokerus & 0x0F == 0 and pokemon.pokerus >> 4 > 0


## Infects `pokemon` with `strain` (1 to 15), for `strain` % 4 + 1 days;
## false if it is infected or cured already.
static func infect(pokemon: WgPokemon, strain: int) -> bool:
	if is_infected(pokemon) or is_cured(pokemon):
		return false
	var kept := clampi(strain, 1, 15)
	pokemon.pokerus = kept << 4 | (kept % 4 + 1)
	return true


## After a battle, as the reference's, whatever its result: each of
## `pokemon` (the party, in order) infected as it ended infects its two
## neighbours, the party seen as a ring; then each of `fought` (the
## player's Pokémon that were on the field) draws: below `CHANCE` in
## `OUT_OF`, it is infected. Each strain drawn, 1 to 15, by `random`.
static func after_battle(
	pokemon: Array[WgPokemon], fought: Array[WgPokemon], random: RandomNumberGenerator
) -> void:
	var infected := pokemon.filter(is_infected)
	var count := pokemon.size()
	for each: WgPokemon in infected:
		var at := pokemon.find(each)
		for neighbour: WgPokemon in [pokemon[posmod(at - 1, count)], pokemon[(at + 1) % count]]:
			if not is_infected(neighbour) and not is_cured(neighbour):
				infect(neighbour, random.randi_range(1, 15))
	for each: WgPokemon in fought:
		if is_infected(each) or is_cured(each):
			continue
		if random.randi_range(0, OUT_OF - 1) < CHANCE:
			infect(each, random.randi_range(1, 15))


## Takes `days` off each infected of `pokemon`, at most its days left.
static func pass_days(pokemon: Array[WgPokemon], days: int) -> void:
	for each: WgPokemon in pokemon:
		if is_infected(each):
			each.pokerus -= mini(maxi(days, 0), each.pokerus & 0x0F)


## Each time the clock's minute changes (`clock_minute_changed`): once the
## day (`WgDaytimeService.days()`) is a later one, the party's infected
## lose the days gone by, `MOST_DAYS` at most; none while the game's time
## stands still (`paused`), those days lost. The hour's source changed, its
## days are counted afresh: the day only noted.
func tell_minute(_minute := 0) -> void:
	if daytime == null:
		return
	var today := daytime.days()
	if daytime.source != _source:
		_source = daytime.source
		_last_day = -1
	if _last_day >= 0 and today > _last_day and not daytime.paused and party != null:
		pass_days(party.all(), mini(today - _last_day, MOST_DAYS))
	_last_day = maxi(today, _last_day)


## The `pokerus` part of a saved game: the last day counted, and its
## source.
func state() -> Dictionary:
	return {"last_day": _last_day, "source": _source}


func restore(saved: Dictionary) -> void:
	_last_day = int(saved.get("last_day", -1))
	_source = str(saved.get("source", ""))


## A new game: no day counted yet.
func reset() -> void:
	_last_day = -1
	_source = ""
