# Feature 28 — Berry trees

Status: design, waiting for Ludovic's go.

Soft soil where the player plants a berry from the bag; it grows through
four stages on the game's time, may be watered, and gives berries once
grown. As the reference's: its stages, its sheets, its yields and words;
better where the reference is wrong (below).

Not here: mulch and fertilizers (the reference keeps a field for them and
never reads it), berries withering or falling, mutations, Pokéblocks.
Pokémon Mirage has no berry trees: nothing of it changes.

## What the reference does

- A tree is the data of one event of one map: the berry, its stage (0
  planted, 1 sprouting, 2 taller, 3 in bloom, 4 berries), a timer counted
  down every game minute, its time a stage (the berry's growth in hours ×
  15 minutes: four stages make its growth), a water timer (its drain rate
  in hours × 60 minutes) and how many times it was watered. Saved with the
  game, every map's trees together.
- Every game minute, every tree of every map is counted down; the trees of
  the current map show their stage. A game minute is 10 seconds on the map
  (600 frames), or the player's clock's minute in real time; nothing grows
  while the game is shut.
- The look: an empty soil is the event hidden; a planted berry the sheet
  `Z_BP`; then the berry's own sheet `Z_B<its number>`, its row by stage
  (1 down, 2 left, 3 right, 4 up), its frames swaying.
- Taking: `min yield + (max − min) × waterings / 4` berries into the bag;
  the soil is empty again.
- Planting opens the bag on its berries; the berry chosen leaves the bag.
- The sample's common event (`Berry tree`) says the soil, the stage
  (Studio's file 38: soft soil, sprouting, taller, bloom, the harvest),
  takes, or plants. The intro sets two trees (`init_berry`): an Oran Berry
  ready, a Sitrus Berry at stage 3. The Berry lady gives the Sprayduck to
  water them.

### Where the reference is wrong, and what we do

| The reference | We do |
|---|---|
| A tree set by `init_berry` starts with its timer at 0: counted down once, it never reaches a stage again. The sample's Sitrus Berry stays in bloom forever, while the Berry lady says watering will make it grow. | It grows from the stage it was set at, a stage's time each. |
| Watering is never offered: the common event does not, and the Sprayduck does nothing. Studio's words for it exist (38: 7 to 9). | The Sprayduck (an item whose `waters` field is true) used from the bag, facing a tree that grows, waters it with those words (see the question below). |
| Each watering counts, even many in a row: the yield passes the berry's maximum. | One watering counts per stage, four at most: the yield stays between the minimum and the maximum. |
| Every tree of every map counted down each game minute. | Nothing runs per minute: a tree keeps the minute it was planted at and the minutes it was watered, its stage is worked out when it is read. The current map's trees are looked at once a game minute to change their look. |
| `Z_B155` while the file is `z_b155.png`. | Found whatever its case (as sounds, feature 15). |

## The service: `Wildgrass.berries`

```gdscript
Wildgrass.berries.plant(&"map019", "Event12", &"oran_berry")  # at stage 0
Wildgrass.berries.set_tree(&"map019", "Event13", &"sitrus_berry", 3)
Wildgrass.berries.stage(&"map019", "Event12")    # 0..4, -1: empty soil
Wildgrass.berries.berry(&"map019", "Event12")    # &"oran_berry", or &""
Wildgrass.berries.water(&"map019", "Event12")    # true if it was dry
Wildgrass.berries.is_dry(&"map019", "Event12")
Wildgrass.berries.take(&"map019", "Event12")     # how many went to the bag
```

- A tree is a place of a map: the map's id and the name of its node (an
  event's, `Event12` for Studio's event 12).
- **Time**: game minutes from `Wildgrass.daytime.minutes()`, new: the
  game's own minutes (`source: game`, paused with the game, as the
  reference's), or the player's clock's (`source: real`: a tree grows
  while the game is shut, as in the main games; the reference's grows only
  while it runs).
- A stage lasts `growth_hours × 15` minutes, from the berry's item; the
  stage is `min(4, stage set + minutes gone / that)`.
- **Watering**: a tree is dry once `drain_hours × 60` minutes have gone
  since it was watered (dry when planted). `water()` makes it damp and
  counts the stage it is at, once.
- **Taking**, at stage 4: `min + (max − min) × min(4, stages watered) / 4`
  into the bag; not more than the bag holds (`max_count`): then none, and
  `take()` says -1 (Studio's words for it: 38:12). The soil is empty.
- **Saved** (a part, `berries`): each tree's berry, stage set, minute set,
  minute watered and stages watered, by map and place. A new game has none.
- Signal `changed(map_id, place)`.

### A berry's data

`WgItem.data.berry`: `growth_hours`, `drain_hours`, `min_yield`,
`max_yield`. An item with it is a berry that can be planted. An item whose
`data.waters` is true is a watering can.

## The look

On the current map, each tree's node shows, over its page's own look:
nothing for empty soil; the `berries` config's `planted_sheet` at stage 0;
then the berry's sheet (`sheets`, `{number}` its item's number, `{id}` its
id), its row by stage as the reference's (1 down, 2 left, 3 right, 4 up),
its frames stepping. The `berries` config:

| Key | Default |
|---|---|
| `planted_sheet` | `""` (nothing shown) |
| `sheets` | `""` |

A Studio project: `res://graphics/characters/z_bp.png` and
`res://graphics/characters/z_b{number}.png`, the sheets copied by the map
importer.

## In a game: the tree's event

The engine gives the steps, a game writes the event (its words are its
own): for a Godot game, an event's script calls the service; Studio's
common event runs as it is through Studio's words for scripts (feature
22):

| Studio's words | The engine |
|---|---|
| `<module>::Berries.init_berry(map, event, berry, stage)` | `set_tree` (stage 4 by default) |
| `here?`, `get_stage`, `get_berry_id`, `take`, `plant`, `water`, `watered?` | the service, on the event that runs |
| `get_berry_internal_id` and `GameData::Text.get(40, …)` | the berry's short name (Studio's file 40: "Oran"), by its item |
| `update_event` | nothing: the look follows by itself |
| `GamePlay::Bag.new(:berry)` | the bag in a new mode, `plant`: its berries pocket only, the berry chosen given back |

The harvest's jingle is the common event's own (its Play ME).

## Question for Ludovic

The Sprayduck: Studio's sample gives it but nothing uses it. Proposed:
used from the bag facing a tree that grows, it asks Studio's question
(38:8, "The soil is dry... water it?") or says it is damp (38:7), and
waters (38:9). Else, as Studio's: it does nothing.

## Tests

The service on its own (stages over time, from a stage set, watering once
a stage, the yield, a full bag, the save, both clocks), the look on a map
(every stage, empty soil, case of the files), the bag's `plant` mode,
Studio's words, the sample's two trees and its common event (play judge).
