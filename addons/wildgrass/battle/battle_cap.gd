## A battle's Pokémon as copies, and its level cap (feature 33, step 11).
## A trainer's ready Pokémon are fought as copies (TRN-077). In a capped
## battle (`start_trainer`'s `max_level`) the party fights as copies too,
## each at most at the cap, so the battle gives the party nothing back
## (TRN-078). The engine's; the battle service calls it.
extends RefCounted


## A copy of `pokemon`, bound to the same maker, its moves its own; at
## most at level `cap` (0: no cap).
static func copy(pokemon: WgPokemon, cap := 0) -> WgPokemon:
	var made := WgPokemon.from_data(pokemon.to_data())
	made.maker = pokemon.maker
	return capped(made, cap)


## `pokemon` itself at most at level `cap` (0: no cap): its stats are the
## cap's, and its HP keeps its share of the most, at least 1 if it is
## alive, as the reference's.
static func capped(pokemon: WgPokemon, cap: int) -> WgPokemon:
	if cap <= 0 or pokemon.level <= cap or pokemon.maker == null:
		return pokemon
	var most := pokemon.max_hp()
	var share := float(pokemon.hp) / most if most > 0 else 0.0
	pokemon.set_level(cap)
	if pokemon.hp > 0:
		pokemon.hp = clampi(int(pokemon.max_hp() * share), 1, pokemon.max_hp())
	return pokemon
