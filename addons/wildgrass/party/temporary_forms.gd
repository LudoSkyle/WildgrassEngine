## The forms a Pokémon wears for a while (feature 8), as the reference's:
## Shaymin's Sky Forme, Land again frozen, fainted or out of its moments of
## the day; Hoopa Unbound, Confined again once its days (`form_days`) are
## gone, each day gone by (`Wildgrass.daytime`) taking one off the party's,
## as the Pokérus's. Both take their first form back laid in a box, Hoopa in
## the day care too. The engine holds one (`Wildgrass.temporary_forms`),
## its last day counted kept in the save.
class_name WgTemporaryForms
extends RefCounted

## The species whose other forms last only in their moments of the day,
## alive and not frozen: `{species: moments}`. Shaymin's are the Gracidea's.
const BY_DAY: Dictionary[StringName, Array] = {&"shaymin": [&"dawn", &"day"]}
## The species whose other forms last their `form_days`.
const COUNTED: Array[StringName] = [&"hoopa"]
## The species taking their first form back laid in a box.
const BACK_IN_BOXES: Array[StringName] = [&"shaymin", &"hoopa"]
## The species taking their first form back left in the day care.
const BACK_IN_DAYCARE: Array[StringName] = [&"hoopa"]
## The days at most taken off at once, as the reference's on a game loaded.
const MOST_DAYS := 4

## The party whose Pokémon lose their forms.
var party: WgPartyService
## The time whose moments and days go by; null: none do.
var daytime: WgDaytimeService

## The last day counted; -1: none yet, the next one only noted.
var _last_day := -1
## The source of the hour that day was counted by (`WgDaytimeService.source`):
## another's days are not the same, the next one only noted.
var _source := ""


func _init(party_service: WgPartyService, daytime_service: WgDaytimeService) -> void:
	party = party_service
	daytime = daytime_service


## `pokemon` takes its first form back, its share of HP kept and its days
## gone; false if it wears it already.
static func back(pokemon: WgPokemon) -> bool:
	if pokemon == null or pokemon.form == 0:
		return false
	var share := float(pokemon.hp) / maxi(pokemon.max_hp(), 1)
	if not pokemon.set_form(0):
		return false
	pokemon.form_days = 0
	pokemon.hp = maxi(roundi(share * pokemon.max_hp()), 1) if pokemon.hp > 0 else 0
	return true


## A Pokémon of `BY_DAY` in another form takes its first back frozen or
## fainted, or, with `time` given and its day and night on, out of its
## moments of the day. True if it did.
static func settle(pokemon: WgPokemon, time: WgDaytimeService = null) -> bool:
	if pokemon == null or pokemon.form == 0 or not BY_DAY.has(pokemon.species):
		return false
	var gone := pokemon.status == &"freeze" or pokemon.hp <= 0
	if not gone and time != null and time.is_on():
		gone = not (BY_DAY[pokemon.species] as Array).has(time.moment())
	return back(pokemon) if gone else false


## Takes `days` off each of `pokemon` of `COUNTED` in another form; one
## whose days are gone takes its first form back, one with none left
## already at the first day.
static func pass_days(pokemon: Array[WgPokemon], days: int) -> void:
	if days <= 0:
		return
	for each: WgPokemon in pokemon:
		if each.form == 0 or not COUNTED.has(each.species):
			continue
		each.form_days -= days
		if each.form_days <= 0:
			back(each)


## `pokemon` laid in a box: of `BACK_IN_BOXES`, its first form back.
static func in_box(pokemon: WgPokemon) -> void:
	if pokemon != null and BACK_IN_BOXES.has(pokemon.species):
		back(pokemon)


## `pokemon` left in the day care: of `BACK_IN_DAYCARE`, its first form
## back.
static func in_daycare(pokemon: WgPokemon) -> void:
	if pokemon != null and BACK_IN_DAYCARE.has(pokemon.species):
		back(pokemon)


## Each time the clock's minute changes (`clock_minute_changed`): once the
## day (`WgDaytimeService.days()`) is a later one, the party's counted
## forms lose the days gone by, `MOST_DAYS` at most, none while the game's
## time stands still (`paused`), as the Pokérus's; then each of the party
## is settled (`settle()`).
func tell_minute(_minute := 0) -> void:
	if daytime == null or party == null:
		return
	var today := daytime.days()
	if daytime.source != _source:
		_source = daytime.source
		_last_day = -1
	if _last_day >= 0 and today > _last_day and not daytime.paused:
		pass_days(party.all(), mini(today - _last_day, MOST_DAYS))
	_last_day = maxi(today, _last_day)
	for each: WgPokemon in party.all():
		settle(each, daytime)


## The `temporary_forms` part of a saved game: the last day counted, and
## its source.
func state() -> Dictionary:
	return {"last_day": _last_day, "source": _source}


func restore(saved: Dictionary) -> void:
	_last_day = int(saved.get("last_day", -1))
	_source = str(saved.get("source", ""))


## A new game: no day counted yet.
func reset() -> void:
	_last_day = -1
	_source = ""
