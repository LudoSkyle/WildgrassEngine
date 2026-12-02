# Feature 28 — Berry trees

Status: implemented.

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
| Watering is never offered: the common event does not, and the Sprayduck does nothing. Studio's words for it exist (38: 7 to 9). | A watering can (kind `watering_can`: Studio's Sprayduck, Wailmer Pail, Squirt Bottle, Sprinklotad) used from the bag, facing a tree that grows, waters it with those words (Ludovic's choice). |
| Each watering counts, even many in a row: the yield passes the berry's maximum. | One watering counts per stage, four at most: the yield stays between the minimum and the maximum. |
| Every tree of every map counted down each game minute. | Nothing runs per minute: a tree keeps the minute it was set at and the minute it was watered, its stage is worked out when it is read. The trees of the maps shown are looked at once a second of the game clock, to change their look as a stage is reached: standing next to one, the player sees it grow. |
| `Z_B155` while the file is `z_b155.png`. | Found whatever its case (as sounds, feature 15). |
| A place never planted shows nothing and is stepped on to plant (an event with no sheet). | A berry tree's place is solid and faced, planted or not, as in the main games: the importer makes an event that calls a common event tending a tree (its scripts name `Berries`) an invisible blocker. |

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
  into the bag (whole numbers, as the reference's). The soil stays, saved:
  nothing shown, solid and faced as the tree was (the reference keeps the
  tree's sheet, hidden), so that talking to it offers to plant again. A
  bag that cannot hold them all takes none: `take()` says -1 and the tree
  stays (the reference adds them anyway).
- **Saved** (a part, `berries`): each tree's berry, stage set, minute set,
  minute watered and stages watered, by map and place. A new game has none.
- Signal `changed(map_id, place)`.

### A berry's data

`WgItem.data.berry`: `growth_hours`, `drain_hours`, `min_yield`,
`max_yield`, and `tag`, its short name ("Oran", a text). An item with it is
a berry that can be planted. An item of kind `watering_can` is a watering
can: `Wildgrass.items` uses it through `Wildgrass.berries.use_watering_can`,
never used up. Its words: `wg.berries.damp`, `wg.berries.dry` (asked, Yes
or No), `wg.berries.watered`; facing nothing that grows, `wg.bag.no_effect`.

## The look

On the maps shown (the current one and its neighbours), each tree's event
shows, over its page's own look (`WgEvent.set_look()`, kept whatever page
shows; `clear_look()` gives the page's back):
nothing for empty soil; the `berries` config's `planted_sheet` at stage 0;
then the berry's sheet (`sheets`, `{number}` its item's number, `{id}` its
id), its row by stage as the reference's (1 down, 2 left, 3 right, 4 up),
its frames stepping. The `berries` config:

| Key | Default |
|---|---|
| `planted_sheet` | `""` (nothing shown) |
| `sheets` | `""` |

A Studio project: `graphics/characters/z_bp.png` and
`z_b{number}.png`, where it keeps its characters; into a Godot project, the
map importer (`write_berries()`) copies them with the characters, found
whatever their case, and writes the `berries` config.

## In a game: the tree's event

The engine gives the steps, a game writes the event (its words are its
own): for a Godot game, an event's script calls the service; Studio's
common event runs as it is through Studio's words for scripts (feature
22):

| Studio's | Studio's words (the sample's scripts written by hand) |
|---|---|
| `<module>::Berries.init_berry(map, event, berry, stage)` | `init_berry(map, event, berry, stage := 4)`: a symbol or Studio's number |
| `here?(@event_id)` | `berry_here(event_id)` (0: this event) |
| `get_stage`, `get_berry_id` | `berry_stage`, `berry_number` (0 for soil, as the reference's) |
| `get_berry_internal_id` and `GameData::Text.get(40, …)` | `berry_tag`: the berry's short name |
| `GameData::Item[id].name` | `item_name(id)` |
| `take` | `take_berries`: how many, 0 if none fit |
| `plant(@event_id, id)` | `plant_berry(event_id, id)` |
| `update_event` | nothing: the look follows by itself |
| `GamePlay::Bag.new(:berry)` … `return_data` | `await choose_berry()`: the bag in its `plant` mode on the berries pocket, Studio's number of the berry chosen, -1 if none |

The bag's `plant` mode (feature 8): confirm on a berry closes with it as
`result`, on another item the buzzer; its key says Plant
(`wg.bag.key_plant`, Studio's 9000:156).

Studio's harvest words count the berries with its plural branches
(`Berr[VAR NUMBRNCH(0003,0301)]yies`): the message importer writes them
`Berr{plural_3?ies|y}`, a script's `text.set_plural(…)` sets them, and a
branch on a value never set takes its second form (feature 5): one berry.
`[VAR ITEMPLUR0]` and `[VAR iCOLOR2(0001)]`, never set by the reference,
show nothing, as there. A message made of Studio's lines one a row (the
soil's `\t[38,0]` then `\t[38,1]`) is one key, `dialogs.100038.0+1`, their
words joined in each language: it was written in the project's first
language only.

The harvest's jingle is the common event's own (its Play ME).

## Tests

`tests/berries/berries_test.gd`: stages over time, from a stage set, the
clock going back, no growth, not a berry; watering, drying, once a stage,
the yield and its most; taking, a full bag; the save; the look on the map,
every stage, the soil, a page shown again, once a second, a map shown
after, a sheet missing; the watering can, asked, damp, facing nothing;
the bag's `plant` mode; the game's minutes. The Studio layer's: the items'
berry data and watering cans, the plural branches, coded variables, the
words of scripts, choosing a berry, the sheets copied, the key word. The
sample's play judge: its two trees and their common event.
