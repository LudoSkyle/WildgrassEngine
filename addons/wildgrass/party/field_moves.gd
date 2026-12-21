## The moves used from the party screen by the engine's own work rather than
## a common event (feature 42), as the reference's moves of its own process:
## a move with a use here is offered whatever its `map_use`, and this use
## wins over its common event. The party config's `field_moves` names each
## move's built-in use; a game adds its own (`add()`), which wins.
##
## A use is `{callable, on_map, test}`. `test`, `func(pokemon) -> bool`,
## runs on the party screen: false says "It won't have any effect." and the
## screen stays. On the screen (`on_map` false), `callable` is
## `func(screen: WgPartyScreen, pokemon: WgPokemon)`, awaited there; on the
## map, `func(pokemon: WgPokemon)`, awaited once the screen and the menu are
## shut, the player held as by a common event.
class_name WgFieldMoves
extends RefCounted

## The built-in uses' names, as the party config's `field_moves` gives them.
const SHARE_HP := &"share_hp"
const SWEET_SCENT := &"sweet_scent"
const DEFOG := &"defog"
const FLY := &"fly"
const BUILT_IN: Array[StringName] = [SHARE_HP, SWEET_SCENT, DEFOG, FLY]

## Said by Sweet Scent where no wild Pokémon comes out, and where the
## weather spoils it; by a used move (Defog).
var nothing_here_text := "wg.field_moves.nothing_here"
var scent_faded_text := "wg.field_moves.scent_faded"
var used_text := "wg.battle.used"
## Said by Honey used from the bag (an item of kind `honey`): used, and
## not the time.
var honey_used_text := "wg.bag.used"
var not_now_text := "wg.bag.not_now"
## Asked choosing the Pokémon Milk Drink or Soft-Boiled heals.
var share_which_text := "wg.party.choose"
## Said when a use is refused: the party screen's.
var no_effect_text := "wg.bag.no_effect"

var party: WgPartyService
var dialogue: WgDialogueService
var encounters: WgEncountersService
var weather: WgWeatherService
var maps: WgMapsService
var screens: WgScreensService
var moves: WgMovesService
var story: WgStoryService
var events: WgEventsService
var config: WgConfigService
var ride: WgRideService

var _added: Dictionary[StringName, Dictionary] = {}


## Gives `move` a use of the game's own, winning over the party config's.
func add(move: StringName, callable: Callable, on_map := true, test := Callable()) -> void:
	_added[move] = {"callable": callable, "on_map": on_map, "test": test}


## Takes the game's use of `move` away; false if it had none.
func remove(move: StringName) -> bool:
	return _added.erase(move)


## The use of `move`: the game's, else the party config's built-in; {} if
## none (its common event, if any, is used).
func use_of(move: StringName) -> Dictionary:
	if _added.has(move):
		return _added[move]
	var built_in := StringName(str(party.config().field_moves.get(String(move), "")))
	match built_in:
		SHARE_HP:
			return {"callable": share_hp, "on_map": false, "test": can_share_hp}
		SWEET_SCENT:
			return {"callable": sweet_scent, "on_map": true, "test": Callable()}
		DEFOG:
			return {"callable": defog, "on_map": true, "test": can_defog}
		FLY:
			return {"callable": fly, "on_map": true, "test": can_fly}
	return {}


## True if `pokemon`, using `use`, may: no test, or its test passes.
func can_use(use: Dictionary, pokemon: WgPokemon) -> bool:
	var test: Callable = use.get("test", Callable())
	return not test.is_valid() or bool(test.call(pokemon))


## Milk Drink's and Soft-Boiled's test: the user can give a fifth of its HP
## and keep some. The reference lets one at its last HP faint itself.
func can_share_hp(pokemon: WgPokemon) -> bool:
	return pokemon.is_alive() and pokemon.hp > shared_hp(pokemon)


## A fifth of `pokemon`'s HP, what it gives.
func shared_hp(pokemon: WgPokemon) -> int:
	return pokemon.max_hp() * 20 / 100


## Milk Drink and Soft-Boiled, as the reference's: another Pokémon chosen,
## alive and hurt, gets a fifth of the user's HP, the user losing it; any
## other said "It won't have any effect.".
func share_hp(screen: WgPartyScreen, pokemon: WgPokemon) -> void:
	var at := await screen.pick_other(share_which_text)
	if at < 0:
		return
	var other := party.at(at)
	if other == pokemon or not other.is_alive() or other.hp >= other.max_hp():
		await dialogue.say(no_effect_text)
		return
	var given := shared_hp(pokemon)
	pokemon.set_hp(pokemon.hp - given)
	other.set_hp(other.hp + given)
	screen.refresh_places()


## Sweet Scent, as the reference's: with no weather, a wild Pokémon of the
## ground the player stands on comes out (a roaming one there first); none
## there, "There doesn't seem to be anything here..."; under a weather,
## "The sweet scent faded for some reason...".
func sweet_scent(_pokemon: WgPokemon) -> void:
	if weather != null and weather.shown() != &"none":
		await dialogue.say(scent_faded_text)
		return
	var player := maps.traveller as WgWalker if maps != null else null
	var drawn := encounters.draw_here(player) if encounters != null and player != null else {}
	if drawn.is_empty() or not await encounters.meet(drawn):
		await dialogue.say(nothing_here_text)


## Honey used from the bag (an item of kind `honey`), as the reference's:
## under a weather, or where the player stands on no wild Pokémon's ground
## (ordinary ground, outside or in), "{player}! This isn't the time for
## that!" and nothing used. Else "{player} used the {item}." and it is used
## up: with no table for that ground, "There doesn't seem to be anything
## here..."; with one, the bag and the menu shut and a wild Pokémon of the
## ground comes out, as by Sweet Scent (`draw_here()`), a roaming one there
## first.
func use_honey(id: StringName) -> bool:
	var player := maps.traveller as WgWalker if maps != null else null
	var at: Array = encounters.terrain_at(player.cell) if player != null else []
	if (
		at.is_empty()
		or at[0] == WgEncounterTable.GROUND
		or weather != null and weather.shown() != &"none"
	):
		await dialogue.say(not_now_text)
		return false
	var found: WgItem = encounters.items.item(id) if encounters.items != null else null
	await dialogue.say(honey_used_text, {"values": {"item": found.name if found != null else id}})
	if encounters.tables_for(at[0], &"", at[1]).is_empty():
		await dialogue.say(nothing_here_text)
	else:
		events.commons.start_call(_lure.bind(player))
	return true


func _lure(player: WgWalker) -> void:
	var drawn := encounters.draw_here(player)
	if drawn.is_empty() or not await encounters.meet(drawn):
		await dialogue.say(nothing_here_text)


## Defog's test: the weather shown is one Defog blows away.
func can_defog(_pokemon: WgPokemon) -> bool:
	return weather != null and String(weather.shown()) in party.config().defog_weathers


## Defog, as the main games': the field move bar, "{pokemon} used Defog!",
## and the fog gone until the player leaves the map.
func defog(pokemon: WgPokemon) -> void:
	var bar := screens.open(&"field_move", {"pokemon": pokemon}) if screens != null else null
	if bar != null and not bar.is_closed():
		await bar.closed
	var move := moves.find(&"defog") if moves != null else null
	var values := {
		"pokemon": pokemon.display_name(), "move": move.name if move != null else "defog"
	}
	await dialogue.say(used_text, {"values": values})
	weather.clear_on_map()


## Fly's test, as the reference's: the `map` config's `fly_flag` where it
## names one (the maps set it as a map shows; a script may change it), else
## the map shown lets one fly out of it (outside, warps out allowed).
func can_fly(_pokemon: WgPokemon) -> bool:
	var rules: WgMapConfig = config.get_config(&"map") as WgMapConfig if config != null else null
	if rules != null and not rules.fly_flag.is_empty() and story != null:
		return story.has(StringName(rules.fly_flag))
	var map: WgMap = maps.current if maps != null else null
	return map != null and map.outside and map.warp_out


## Fly, as the reference's: the world map in mode `fly`, opened on the map;
## a zone chosen, there (`fly_to()`); cancelled, back on the map.
func fly(pokemon: WgPokemon) -> void:
	var shown := screens.open(&"world_map", {"mode": &"fly"}) as WgWorldMapScreen
	if shown == null:
		return
	if not shown.is_closed():
		await shown.closed
	var zone := shown.flown_to
	if zone != null:
		await fly_to(zone, pokemon)


## Flies to `zone`'s fly point, the ride made ready first (`take_off()`:
## no surf, no hold, on the ground): the `map` config's `fly_event`, its
## `fly_values` holding the map's number, x and y, as the reference's; else
## the field move bar (with `pokemon`) and a warp facing down.
func fly_to(zone: WgZone, pokemon: WgPokemon = null) -> void:
	if ride != null:
		ride.take_off()
	var map_id := StringName(str(zone.fly_point.get("map", "")))
	var cell: Vector2i = zone.fly_point.get("cell", Vector2i.ZERO)
	var rules := config.get_config(&"map") as WgMapConfig
	if rules.fly_event > 0 and events != null:
		var number: Variant = rules.numbers.find_key(map_id)
		var values: Array = [number if number != null else 0, cell.x, cell.y]
		for index in mini(rules.fly_values.size(), values.size()):
			story.set_value(StringName(rules.fly_values[index]), values[index])
		events.start_common(rules.fly_event)
		return
	if pokemon != null and screens != null:
		var bar := screens.open(&"field_move", {"pokemon": pokemon})
		if bar != null and not bar.is_closed():
			await bar.closed
	await maps.transfer(map_id, cell, Vector2i.DOWN)
