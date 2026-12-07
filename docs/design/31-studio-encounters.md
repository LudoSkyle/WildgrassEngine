# Feature 31 — The sample's wild encounters

Status: agreed (Ludovic, 03/12); implemented, but Sweet Scent and Honey (with the field moves).

The sample has tall grass, caves and water, and no wild Pokémon. Its maps
name their zone (feature 30), and its tiles say which terrain they are
(`encounter`, feature 14). What is missing:
- the groups as the game's tables;
- each map's tables;
- the day's switches its route depends on;
- what changes a step's chance and the Pokémon drawn;
- the Repel;
- the rods and the other tools.

What follows an encounter stays the engine's until battles: "A wild
{name} appeared!", the player held until the box closes.

The reference's behaviour is in `~/.wg_work/rapport-rencontres.md`
(outside the repository): the step counters, the selection, its 29
oddities.

## 1. Tables and maps, written by the import

- **`StudioData.write_encounters()`**, called by `import_data.gd`: each
  group of `Data/Studio/groups/` becomes `res://encounters/<group>.tres`, a
  `WgEncounterTable`, as the Studio layer already reads it (feature 14).
  - `randomEncounterChance` is a weight, as the engine's.
  - `vsType` is the table's `count` (`double` 2, `triple` 3, `horde` 5):
    that many come out, the first and its `others` (feature 14).
- **The map importer** puts a `WgEncounters` node in each map whose zone
  has groups.
  - Its `table_ids` are the zone's `wildGroups`, in order, except those
    whose `mapId` conditions can never hold on this map (a term of maps
    only, none of them this one); a map joined by OR is read at each step
    (`map:<id>`, feature 14).
  - Its `rate` is the map's `stepsAverage` as a chance (feature 14: 100 /
    steps).
  - A group's own `stepsAverage` stays its table's `rate`.
- **The terrain tag:**
  - the tile importer writes a tile's terrain tag as its `encounter_area`;
  - a group's `terrainTag` is already its table's `area`;
  - so `group_17` (terrain 1) is drawn on its own tiles only.
- **The day's switches.** The sample's route draws its groups by the
  reference's switches 11 (day), 12 (night), 13 (morning) and 14 (evening).
  The Studio layer sets those story flags from `Wildgrass.daytime`'s moment
  (`day`, `night`, `dawn`, `dusk`) as it changes, and switch 10 (the day
  and night on). Conditions are checked at each step, not only on arriving
  on a map or as the hour turns.
- **The words:** "A wild {name} appeared!" is Studio's 18:1.

## 2. How often, and who

**The step: the reference's countdown** (Ludovic's choice; the engine's
model from now on, Mirage moving to it too).
- A map's tables of one terrain and area share a countdown, drawn as
  `rand(avg) + rand(avg) + 1`, 1 to `2·avg − 1`, most often near `avg`;
  `avg` is the first such table's `steps`, else the map's.
  - On its terrain, the chance that the next step is the one grows with
    the steps gone: about 0.1 % on the first, 6 % at 30, 18 % at 50,
    certain at 59 (`avg` 30).
- Every step the player takes counts every countdown down by one,
  wherever it walks, as the reference's.
  - On the step a countdown reaches zero, a Pokémon of its terrain comes
    out if the player stands on that terrain.
  - Otherwise that chance is lost, and a new countdown is drawn.
- **No step counted:** a jump, a slide, a contact event on the cell
  reached.
- **All drawn again:** on arriving on a map, and after an encounter.
- **`forced`** stays: 1, every step that can; 0, never.
- **Better than the reference:**
  - its countdown is per group, so two groups of one terrain double the
    frequency; ours is per terrain;
  - its forced moves (an event moving the player) count too; ours count
    only the player's own steps.
- **The engine:**
  - `WgEncounters.steps` (the average) replaces `rate` and `run_rate`, as
    the reference has no running difference;
  - a table's `steps` (0: the map's) replaces its `rate`;
  - feature 14 is rewritten to match;
  - Mirage's maps give `steps` (its 3 % a step is about 33).

**Who comes out** (Ludovic's choice): one draw among every table of the
terrain, by weight (feature 14). The sample's river tall grass gives its
six Pokémon, Seviper and Zangoose among them, where the reference only
ever draws its first group.

**The lead's ability and held item**, as the reference's, the lead being
the first Pokémon of the party not fainted and not an egg (the
reference's first, even fainted or an egg):
- **Frequency:**
  - more often with No Guard, Illuminate, Arena Trap (steps × 0.5);
  - less often with White Smoke, Quick Feet, Stench, Snow Cloak in snow,
    Sand Veil in a sandstorm (× 2), and a Cleanse Tag or Pure Incense
    held (× 1.5);
  - when an ability and an item pull opposite ways, the ability wins, as
    in the reference.
- **Species:** ×1.5 the weight of:
  - Steel types (Magnet Pull);
  - Electric types (Static, Lightning Rod);
  - Fire types (Flash Fire);
  - Water types (Storm Drain);
  - Grass types (Harvest);
  - the other gender (Cute Charm).
- **Level:** Hustle, Pressure, Vital Spirit: half the time, the level is
  its range's highest.
- **Keen Eye, Intimidate:**
  - the reference both halves the weight (level + 5 < the lead's), then
    cancels half the encounters (level ≤ the lead's − 5);
  - we do only the second, the main games' rule.
- **Synchronize:** half the time, the lead's nature.
- **Compound Eyes, Super Luck:** the wild Pokémon may hold one of its
  form's `held_items`, drawn once with each chance raised: × 4 up to 10 %,
  × 1.2 above (a 5 % item: 20 %; a 50 % one: 60 %). Without them, the
  usual chances, drawn as the Pokémon is made.
- These live in the `encounters` config (`frequency_abilities`,
  `frequency_items`, `type_abilities`, `gender_abilities`, `favour`,
  `max_level_abilities`, `nature_abilities`, `scare_abilities`,
  `scare_levels`, `item_abilities`, `item_low_chance`, `item_low_factor`,
  `item_factor`), so a game can change them; the engine's defaults are the
  reference's. `Wildgrass.encounters.lead()`, `frequency_factor()`.
- A drawn Pokémon now says its `gender` (drawn by its form's
  `female_rate`, as the reference draws every candidate before weighing
  it), and its `nature` when Synchronize gave it.

## 3. The Repel

- **Repel, Super Repel, Max Repel**, items of kind `repel` (`data.steps`;
  Studio's `RepelItem`, `repelCount`), set a number of steps
  (`Wildgrass.encounters.use_repel`, `repel_steps`, `repel_item`, saved
  with the game as `encounters`).
  - Used while one is on: "Since a repellent's effects still linger, you
    can't use this now." (22:47), nothing used.
- **While it lasts:** no wild Pokémon below the lead's level comes out.
  - The engine leaves those out of the draw; if none is left, nothing
    comes out.
  - The reference first refuses the whole group when even its highest
    level is below, then gives the others a weight of 0.
- **One step less per step walked**, saved with the game. When it ends:
  - "The repellent's effect wore off!" (39:0);
  - or, with another of the same in the bag, "…wore off! Use another?"
    (39:1), Yes or No; Yes uses one.
- **Better than the reference:**
  - No to "Use another?" does not cancel the next encounter: the
    reference's next encounter is lost, even one fishing;
  - an encounter is never left to hang (the reference may loop forever in
    a double battle under a Repel).

## 4. Tools: rods, Rock Smash, Headbutt, Sweet Scent, Honey

- The sample's common events call them through scripts: `check_fishing_chances(:normal | :super | :mega)`, `any_fish?(rod, start)`, `any_hidden_pokemon?(:rock | :headbutt, start)`, `enter_in_fishing_state`.
  - The script context gains those words (`wild_battle`, the Studio
    layer's `studio_wild_battle.gd`); `gp.enter_in_fishing_state` and
    `leave_fishing_state` do nothing yet (no fishing pose); `gp.front_system_tag`
    is the faced cell's tag number, and the reference's names of system
    tags (`::Game_Player::HeadButt`) are their numbers.
  - `any_fish?` fishes only in the water faced, a pond or the sea, as the
    reference's: a `RegularGround` rod group never bites on land. Rock
    Smash and Headbutt draw from any cell their group's terrain names.
  - The engine gains, on the cell the player faces: `faced(walker)`,
    `can_draw_facing(walker, tool)`, `draw_facing(walker, tool)` (kept as
    `pending`, `take_pending()`), and `fishing_bite(walker, rod)` (the
    `encounters` config's `rod_bites`, `bite_abilities`, `bite_favour`).
  - **`WgEventWildBattle`:** the reference's Battle Processing of its wild
    troops (1, 30) meets the pending Pokémon, as a step's (feature 14's
    `meet`); nothing if none waits.
- **Bites**, as the reference's:
  - 30 % (Old Rod), 45 % (Good Rod), 60 % (Super Rod);
  - × 1.5 with Sticky Hold or Suction Cups;
  - × (1 + 0.1 × the cells around that are not water);
  - always with 3 or more.
- **Its words:** "Nothing seems to be biting..." (39:11), "It seems like
  you might get a bite if you move back a bit..." (39:12).
- **Sweet Scent and Honey** will bring out one of the cell's tables at
  once, "There doesn't seem to be anything here..." (39:7) without one:
  with the field moves and the items that need them.
- **The sample's oddities kept, said here:**
  - its Super Rod groups belong to no zone, so they never bite;
  - its Rock Smash compares to the variable 42 (the Soot Sack's count),
    not 42, so it never brings a Pokémon out.

  Both are its data, not the engine's: the import writes what Studio has.

## Not here

- **Battles:** doubles, triples and hordes on the battle screen (the
  `others` are drawn, but the battle does not show them yet: neither
  fought nor seen until step 8 of feature 33), allies (the reference's
  variables 36 and 38 turn any group into a double or a triple: not
  read), roaming Pokémon (they appear in place of an encounter, and need
  their HP kept), the Pokédex's "seen" at a battle's end, the music and
  the transition.
- **The shiny chain while fishing:** it comes with the Shiny Charm.

## Where the reference is wrong, and what we do

| The reference | We do |
|---|---|
| A second group of one terrain is never drawn, and doubles the frequency (a countdown per group). | Every table that fits drawn from, by weight; one countdown per terrain. |
| A forced move (an event moving the player) counts the countdowns down. | Only the player's own steps count. |
| A first condition marked OR is never read (the fold starts from true). | The first counts whatever its relation; the rest are read as the reference's, left to right. |
| Conditions are read on arriving and as the hour turns (every game minute with 24 tints), every counter drawn again then. | Read at each step. |
| Compound Eyes and Super Luck draw an item twice: at the usual chances, then at the raised ones if nothing came (a 5 % item: 24 %, not the 20 % its comment says); that second draw reads each item against the same number, not one after the other (of two 50 % items, the second never comes). | One draw at the raised chances, walking down the items as the usual draw does. |
| The lead is the party's first, even fainted or an egg. | The first not fainted and not an egg. |
| Keen Eye and Intimidate count twice, with two thresholds. | Once: half of those 5 levels below cancelled. |
| A weight total below 1 cancels every encounter (weights cut to whole numbers). | Weights drawn as they are. |
| No to "Use another?" cancels the next encounter, even fishing. | It only ends the Repel. |
| A double battle under a Repel may never end its draw. | Nothing comes out when too few can. |
| A horde of 5 is started as a triple; an ally turns any group into a double or a triple. | A table's `count` alone says how many come out. |
| A jump and a slide count steps but never bring one out. | The same: a jump lands, a slide moves without walking. |

## In four PRs

1. The countdown (the engine), tables and maps, the day's switches.
2. The lead's ability and item.
3. The Repel.
4. The tools.

## Tests

- **Import:** groups as tables, every field; maps' tables by zone and
  `mapId`; the area by terrain tag.
- **Day's switches:** each moment's switch, conditions read at each step.
- **The lead:** each ability and item, the lead skipping a fainted one and
  an egg.
- **The Repel:** steps, levels, its words, Use another.
- **Fishing:** bites by rod and cells, the tables of the cell faced, the
  scripts' words.
- **The sample:**
  - the `play` judge walks the route's grass by day and by night, and
    fishes in the river;
  - a new judge compares every map's tables with Studio's zones and
    groups.
