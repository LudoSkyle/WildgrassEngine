# Wild encounters: what is left

The rest is built and stated in [the spec](../spec/encounters.md); the original design is [archived](archive/14-wild-encounters.md).

## Doubles, triples and hordes in battle

A table of a `count` above 1 already draws `others`: the rest of its
double, triple or horde. They wait for a battle to show them, and are not
fought or seen yet. Left: the battle brings them in. Each is then seen in
the Pokédex as it is shown. This is step 8 of the battles' design.

## Roaming Pokémon

They come with their feature, through the `wild_encounter` hook and
`draw()`. A roaming Pokémon appears in place of an encounter, and needs its
HP kept.
