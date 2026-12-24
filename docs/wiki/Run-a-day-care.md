This page covers the day care: Pokémon left to grow as the player walks, the eggs two of them lay, and `Wildgrass.daycare` in code.

> **Example:** the player leaves a female Eevee and a male Eevee of another trainer at the day care of Route 5. Each step gives both an experience point; every 256 steps, there is a 70 in 100 chance of an egg. The player comes back, takes the Eevee egg, then pays 100 by level gained, plus 100, to take each back.

## Principle

`Wildgrass.daycare` (a `WgDaycareService`) holds day cares by number, two Pokémon in each. A day care never used is empty, with no chance of an egg.

- **Each step or slide of the player** (not a jump) gives every Pokémon left one experience point. A level reached teaches its moves without a word (over four, the first is forgotten); none past the level limit.
- **A step walked counts**: not a jump nor a slide, nor one while a script runs or a screen is open. Every 256 counted steps, two that can breed try to lay, at their chance; while the count stays on a 256th, each step or slide tries again.
- **The chance**, in 100: one species, 70 of two original trainers, 50 of one; two species, 50 and 20. With the Oval Charm in the bag: 88, 80, 80, 40. Ditto counts as another species.
- **Who breeds**: a male and a female sharing an egg group, or Ditto with any Pokémon that breeds. Two of one gender, one of no gender without Ditto, two Dittos, the group that never breeds (Undiscovered), Manaphy and Phione but with Ditto: no egg.
- **The egg** is made as it is laid, from the parents then: the mother's baby (Ditto's partner is the mother) at level 1, holding nothing, its steps to hatch its species'. It waits to be taken, even after a parent left.
- **What it gets**:
  - Nidoran♀ and Nidoran♂, Volbeat and Illumise: either baby, drawn. A mother whose baby needs an incense lays it only if a parent holds it.
  - The mother's ball; of one species, either parent's. A Master Ball, Cherish Ball or Strange Ball gives a Poké Ball.
  - An Everstone passes its holder's nature (both holding one: either's).
  - The mother's ability slot, 8 in 10; her hidden ability, 6 in 10.
  - The level moves of its species both parents know, then its egg moves either knows; Volt Tackle for Pichu when a parent holds a Light Ball.
  - Three values from the parents, five with a Destiny Knot; a power item passes its stat (both holding one: either's).
- The ball, the Everstone, the hidden ability with Ditto and the Destiny Knot change with the generation your game follows: see [Choose a generation's rules](Choose-a-generation).
- **Taking one back** costs 100 by level gained there, plus 100. The other moves up.
- The day cares and the steps are saved with the game (part `daycare`).

## Eggs hatching

Each egg of the party hatches by itself as the player walks, whether laid at a day care or given another way.

- **Each step counted** (as above: walked, no script running, no screen open) brings each egg of the party a step closer (`steps_left`). With a lead whose ability is in the party config's `faster_hatching` (Magma Armor, Flame Body, Steam Engine), two steps; only the first of the party counts.
- **At none left**, it hatches on that step: the player's, caught there and then, its ball and name kept; seen and caught in the Pokédex, defeated and caught once more; its friendship the party config's `hatched_friendship` (120); the quests told `hatch_egg`.
- **Its screen plays at the end of the step**: after the Repel's words if it wore off, before a wild battle; two eggs hatched together play in turn. A step that goes through a door or sets off an event plays it at the end of the next step.
- **The `hatching` screen** (`WgHatchingScreen`): "Oh?" (`wg.hatching.oh`) over the egg, which rocks three times (sound `egg_move`), glows and warms the screen; a white flash and the Pokémon, whitened, then its colours; "{pokemon} hatched from the Egg!" (`wg.hatching.hatched`) and whether to give it a nickname (`wg.hatching.nickname`), on the `naming` screen. The music `evolve`, then `evolved`; the music before comes back. Replace it as any screen (see [Replace a screen](Replace-a-screen)); Studio's look is `WgStudioHatchingScreen` (see [Studio: Draw screens as Studio](Studio-Draw-screens-as-Studio)).

`Wildgrass.party.egg_step(counted)` counts a step (the walkers call it); `has_hatched()` tells an egg hatched waits for its screen; `await play_hatched()` plays them.

## Where things go

| What | Where | Format |
|---|---|---|
| The species, egg groups, babies, incenses, items | `WgDaycareService`'s properties | ids, set in code or a service of your own |
| The day care's people and their words | your map's events | an event script, or Studio's `$daycare` (see [Studio: Write scripts by hand](Studio-Write-scripts-by-hand)) |

## Steps

1. **Leave a Pokémon** from an event's script, taking it from the party:

   ```gdscript
   var leaving := Wildgrass.party.at(0)
   if Wildgrass.daycare.store(1, leaving):   # day care 1
   	Wildgrass.party.remove(0)
   ```

2. **Tell the price, take it back** when the player pays:

   ```gdscript
   var price := Wildgrass.daycare.price(1, 0)
   if Wildgrass.bag.money >= price:
   	Wildgrass.bag.add_money(-price)
   	Wildgrass.party.receive(Wildgrass.daycare.withdraw(1, 0))
   ```

3. **Give the egg** once one is laid:

   ```gdscript
   if Wildgrass.daycare.has_egg(1):
   	Wildgrass.party.receive(Wildgrass.daycare.take_egg(1))
   ```

4. **Change who breeds** on the service, at start: `drawn_babies`, `incense_babies`, `ditto_babies`, the chances of the ability, the items' ids.

## The day care in code

| Call | Does |
|---|---|
| `store(id, pokemon)` | leaves it in day care `id`, Hoopa Unbound Confined again; false if full or none |
| `withdraw(id, index)` | takes it back, the other moving up; null if none |
| `price(id, index)` | 100 by level gained there, plus 100; 0 if none |
| `pokemon_at(id, index)` | the Pokémon there, left in; null if none |
| `name_text("2,0")` | the text `{daycare:2,0}` shows: its species, gender and level in your words `wg.daycare.pokemon.male`, `.female`, `.none` (`{pokemon} Lv. {level}`); the day care may be a story value, `{daycare:variable_46,0}`; "" if none |
| `is_full(id)`, `is_empty(id)` | two left; none |
| `has_egg(id)`, `take_egg(id)` | an egg waits; takes it, null if none |
| `egg_rate(id)` | the chance in 100 of an egg at each try |
| `step(counted)` | one step or slide of the player: the walkers call it; `counted`, a step walked |
| `steps` | the steps counted |

| Property | Meaning | Default |
|---|---|---|
| `ditto`, `ditto_group`, `no_eggs_group` | the species that breeds with all; its egg group; the group that never breeds | `ditto`, `13`, `15` |
| `ditto_babies` | `{species: baby}`: what one of no gender lays with Ditto, when not its own baby | Manaphy and Phione: Phione |
| `ability_chance`, `hidden_ability_chance` | the chance in 100 the mother's ability slot is passed; her hidden one's | `80`, `60` |
| `drawn_babies` | `{mother: [babies]}`, one drawn | Nidoran, Volbeat and Illumise |
| `incense_babies` | `{mother: [incense, baby]}` | the nine of the main games |
| `unpassed_balls`, `egg_ball` | balls never passed; the ball instead | Master, Cherish, Strange; Poké Ball |
| `oval_charm`, `everstone`, `destiny_knot`, `power_items`, `light_ball` | the items that count | their ids |
| `volt_tackle_baby`, `volt_tackle` | the baby that learns it, the move | `pichu`, `volt_tackle` |

Signal `changed`: a Pokémon or an egg came or left.

## See also

- [Give the player a Pokémon](Give-the-player-a-Pokemon): `receive()`, and what an egg is.
- [Make Pokémon grow](Make-Pokemon-grow): the experience and the level limit.
- [Save the game](Save-the-game): the `daycare` part.
