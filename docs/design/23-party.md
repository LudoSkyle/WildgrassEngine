# Pokémon and the party: what is left

The rest is built and stated in [the spec](../spec/pokemon.md); the original design is [archived](archive/23-party.md).

## The keys of Studio's Pokémon hash not read

`pokemon_from_hash` (Studio's `<module>::Pokemon.generate_from_hash`) makes
a Pokémon from Studio's keys. These are not read yet, each logged once
("not handled yet") and left out:

- `captured_in` given as a zone's number;
- `rareness`;
- `memo_text`;
- the egg's keys;
- the Pokérus's keys;
- a move removed (`__remove__` in `moves`): its place kept as it is.

Each is read into the engine's `WgPokemon` field when the engine has it
(the zone caught in, the Pokérus, the egg's steps).
