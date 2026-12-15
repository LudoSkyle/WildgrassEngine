# The sample's wild encounters: what is left

The rest is built and stated in [the spec](../spec/encounters.md); the original design is [archived](archive/31-studio-encounters.md).

## Sweet Scent and Honey

Used out of battle, they bring out one of the tables of the player's cell
at once; with none, "There doesn't seem to be anything here..." (Studio's
39:7). A roaming Pokémon there comes out first, as on a step
(`Wildgrass.encounters.roaming.appearing`). They come with the field moves
and the items that need them.

The fishing pose, which the rods' scripts ask for, is with the player's
other looks ([introduction](24-introduction.md)).

## Roaming Pokémon on the world map

With Studio's world maps ([the world map](archive/38-world-map.md), where a species
lives): a roaming Pokémon shows where it is (its `WgRoamer.map`, at a cell
of a zone holding that map, drawn), its icon alone; the world map seen in
its view mode spots them all (`Wildgrass.encounters.roaming.spot()`), and
so does the Pokédex's map of a species shown where that species roams.
