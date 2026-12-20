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
const BUILT_IN: Array[StringName] = [SHARE_HP, SWEET_SCENT, DEFOG]

## Said by Sweet Scent where no wild Pokémon comes out, and where the
## weather spoils it; by a used move (Defog).
var nothing_here_text := "wg.field_moves.nothing_here"
var scent_faded_text := "wg.field_moves.scent_faded"
var used_text := "wg.battle.used"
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
