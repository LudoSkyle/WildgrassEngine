## A game's named evolution checks (feature 29), the party config's
## `evolution_checks`: each called with the Pokémon and the party.
extends RefCounted


## More attack than defense.
func stronger(pokemon: WgPokemon, _party: WgPartyService) -> bool:
	return pokemon.stat(&"attack") > pokemon.stat(&"defense")
