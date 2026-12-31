This page covers the Poké Radar: the item, the patches of grass it makes rustle, the chain and its shining patches, its look and sounds, and `Wildgrass.encounters.radar` in code.

> **Example:** in Route 2's tall grass, the player uses the Poké Radar: four patches rustle. They beat the Pidgey of one, the grass rustles again, and 40 Pidgey later a patch sparkles: its Pidgey is shiny.

## Principle

Used in the grass, the Poké Radar makes up to four patches rustle around the player, one a ring, 1 to 4 cells away; walking into one brings its Pokémon out. The same species beaten or caught from patch to patch makes a **chain**: the longer it is, the likelier a patch **shines**, its Pokémon shiny for sure. Its battery then takes 50 steps to fill.

- **Who is there**: the cell's step tables, joined by the tables whose `tool` is `poke_radar`, entry by weight. Put there the Pokémon met only with the Radar. No Repel, nor a lead that scares, keeps one away.
- **The chain goes on** when the battle is won or the Pokémon caught: patches rustle again by themselves, the battery untouched. A shiny one does not end it, nor a trainer's battle, an evolution or an egg.
- **The chain ends** with any other result, another species, a wild battle out of the patches, no patch rustling, every patch left behind, a bike, surfing, another map, a game loaded.
- **An event that comes onto a patch** leaves it rustling; the player walks in once it is gone.
- **A hook** `wild_encounter` that changes the species of a shining patch still gives a shiny one, unless it sets `shiny` to `false`.

A game that gives no such item has nothing of it: the same draws, the same save.

## Where things go

| What | Where | Format |
|---|---|---|
| The item | `res://items/poke_radar.tres` | `WgItem`, kind `poke_radar` |
| Its numbers | `res://config/encounters.json` or `.tres` | `WgEncountersConfig` |
| The Pokémon met only with it | an encounter table of the map | `tool` `poke_radar` ([Add wild Pokémon](Add-wild-Pokemon)) |
| Its words | your translations | keys `wg.radar.charging` (`{steps}`), `wg.radar.chain` (`{count}`), `wg.field_moves.nothing_here`, `wg.bag.not_now` |
| Its sounds | `res://config/audio.json` | roles `radar_grass`, `radar_shiny` |
| Its look, if you change it | `res://particles/radar_grass.tres`, `radar_shiny.tres` | `WgParticle` |

## Steps

1. **Make the item**: a `WgItem` of `kind` `poke_radar`, `usable` on, `consumed` off, in the key items' pocket ([Make an item usable](Make-an-item-usable)). A Studio project's `poke_radar` works as it is.
2. **Have wild Pokémon in the grass**, on tiles whose `encounter` is `grass` or `tall_grass` ([Add wild Pokémon](Add-wild-Pokemon)). Make the field wide: a ring whose cell is not free grass has no patch, and a chain with no patch ends.
3. **Name its sounds**, silent until then ([Play music and sounds](Play-music-and-sounds)):

   ```json
   {"sounds": {
   	"radar_grass": {"kind": "effect", "name": "rustle"},
   	"radar_shiny": {"kind": "effect", "name": "sparkle"}
   }}
   ```

4. **Use it in the grass**: the bag shuts, and the patches move until one is walked into or they are left behind.

## Its look

A patch is the map's own tile, jolting, with blades of grass thrown up; one that shines sparkles too. It works with any tileset, and draws just above the tile: whoever stands in front stays in front. For your own, make `radar_grass.tres` and `radar_shiny.tres`, two `WgParticle` ([Show an emotion](Show-an-emotion)): each enters, stays while the patch moves, then leaves. The action `"tile": {}` with `"place": &"ground"` shows the cell's own tile.

The chain's counter, if `show_radar_chain` is on, is the scene of the screen `radar_counter`, whose root is a `WgRadarCounter` ([Replace a screen](Replace-a-screen)).

## The `encounters` config

Platinum's numbers by default:

| Field | Default | Is |
|---|---|---|
| `radar_steps` | `50` | the steps that fill the battery; `0`: always full |
| `radar_terrains` | `["grass", "tall_grass"]` | the terrains that rustle |
| `radar_rates` | `[28, 48, 68, 88]` | in a chain, each ring's chance in 100 to keep it; as many patches as numbers |
| `radar_catch_bonus` | `10` | added to them after a catch |
| `radar_shiny_from`, `radar_shiny_step`, `radar_chain_max` | `8200`, `200`, `40` | a patch keeping the chain shines about once in `from − step × chain`, the chain counted up to `max`: 1 in 4096 at 20, 1 in 200 at 40 |
| `radar_reach` | `{"x": 10, "y": 7}` | every patch farther than this many columns or rows: the chain ends |
| `show_radar_chain` | `false` | `true`: the chain shows at the top left of the map |

A [generation](Choose-a-generation) changes `radar_rates` and `radar_shiny_from`.

From the eighth generation, the chance to shine is right at a chain of 40 only: before, the real one is not published, and the sixth's stands for it. The Radar's own music, and what the sixth and eighth generations added besides their rates, are not done.

## The Radar in code

| Member | Does |
|---|---|
| `use()` | makes the grass rustle around the player; says `used`, `charging` (the battery is not full), `nothing` (nothing rustles here) or `not_now` (on a bike, surfing, walked by a script, the map changing) |
| `check()` | the same answer, nothing done |
| `patches`, `patch_at(cell, level)` | the patches rustling: `cell`, `level`, `ring` (1 to 4), `shiny`, `pokemon` |
| `chain`, `species`, `form` | how many in a row, and of whom |
| `charge()`, `steps_left` | the steps walked since the last use; those left to walk (saved: the `radar` part) |
| `shiny_chance(count)` | the chance, 0 to 1, that a patch keeping a chain of `count` shines |
| `stop()` | every patch still, the chain ended |
| `patches_changed`, `chain_changed(count)` | signals: the patches changed; the chain grew or ended |

To use it from a script:

```gdscript
if Wildgrass.encounters.radar.use() == WgPokeRadar.NOTHING:
	print("The grass is still.")
```

## See also

- [Add wild Pokémon](Add-wild-Pokemon): terrains, tables and the hook.
- [Choose a generation](Choose-a-generation): the Radar's rates by generation.
- [Save the game](Save-the-game): the `radar` part, its battery.
