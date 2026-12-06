# Feature 32 — Items that start a common event

Status: agreed (Ludovic, 04/12: alternatives `a|b` in every condition); implemented.

Some items do their work on the map: a rod fishes, a bike is ridden, an
Escape Rope leads out of a cave. Used from the bag, they close it and run
a common event, unless it is not the place for them. The sample has twelve
(Studio's `EventItem`, field `eventId`); the engine does nothing with them
today: their Use runs nothing.

| Item | Common event | Condition (the reference's) |
|---|---|---|
| Old Rod, Good Rod, Super Rod | 22, 23, 24 | the player faces a pond, the sea or rapids |
| Bike, Mach Bike | 11 | not surfing; on the bike (switch 23), or outdoors (switch 20), or in a cave (switch 21) |
| Acro Bike | 33 | not surfing; on the Acro Bike (switch 17), or switch 20, or switch 21 |
| Escape Rope | 13 (14: Dig) | in a cave (switch 21) |
| Town Map, Journal, Dowsing Machine | 6, 7, 19 | none |
| DNA Splicers (two) | 35, 36 | none |

## What the reference does

- Using such an item from the bag, or from the registered items' screen:
  - its condition is looked up by **the common event's number**, true if
    none;
  - it fails: "{player}! This isn't the time for that!" (22:43), the item
    is not used, the bag stays open;
  - it holds: the item is used up if it is limited (the Escape Rope),
    "{player} used the {item}." (22:46) is said in the bag, then every
    screen closes back to the map (bag, menu, shortcuts), and the map runs
    the common event.
- An item not usable on the map has no effect there either (22:43): the
  engine hides that Use (feature 8).
- The common event itself may refuse again: the bikes' event says 22:43
  on switch 76, the Escape Rope's checks switch 21 again.

**How it loads and builds.** The conditions are a table made once, as
the scripts load; the common events are all read as the title starts;
items at the start. A use reads nothing and creates nothing but a message.

## What we do

### The engine

- **The `event` kind.** An item of kind `event`, used, starts common event
  `data.common_event` (an int) if its `data.condition` holds (a story
  condition, feature 7; empty: always). The engine adds this use as it
  starts, as the Repel's and the watering can's.
  - **The condition fails:** "This isn't the time for that!"
    (`wg.bag.not_now`, `{player}`); not used, nothing closes.
  - **No such common event:** logged, not used, nothing said.
  - **It holds:** "{player} used the {item}." (`wg.bag.used`); used up if
    `consumed` (before its event runs); then the common event is wanted.
- **Back to the map.** After a use that leaves a common event wanted
  (`Wildgrass.events.commons.is_common_wanted()`), as the reference's:
  - the bag screen closes (opened from the menu, or by its key);
  - the menu's Bag entry then closes the menu;
  - the registered items' screen already closes after a use.
- **The common event waits for the map.** A wanted common event starts only
  once no screen is open; no other event starts before it. Today it could
  start the next frame, under a screen still closing. The other callers
  (a script's, a conditional branch's, a move used from the party screen)
  are all made from the map or close their screens first: unchanged for
  them.
- **Two story terms**, for conditions like the reference's (feature 7):
  - **`faces:<data>`**: the cell the player faces has that tile data set
    (feature 2's rule: the first tile from the top that sets it);
    **`faces:<data>=<value>`**: set to that value. False without a player.
  - **Alternatives: `a|b|c`** holds if one holds; each may have its own
    `!`. `,` still joins terms that must all hold: `!surfing,
    bike|outside|cave`. Every condition gains it (menu entries, `WgShowIf`,
    talks). The other way would leave feature 7 alone: an item's
    `conditions`, a list, used if any holds.

### The Studio layer

- **`EventItem`**: the import already gives kind `event` and keeps
  `event_id` (a float). `studio_items.effect()` adds the engine's fields,
  as for the other kinds: `common_event` (an int), and `condition`, the
  reference's for that common event:

| Common event | `condition` |
|---|---|
| 11 | `switch_23\|switch_20\|switch_21` |
| 33 | `switch_17\|switch_20\|switch_21` |
| 13, 14 | `switch_21` |
| 22, 23, 24 | `faces:system_tag=pond\|faces:system_tag=sea\|faces:system_tag=rapids_left\|faces:system_tag=rapids_right\|faces:system_tag=rapids_up\|faces:system_tag=rapids_down` |
| any other | (none) |

  "Not surfing" comes with surfing: `!surfing` joins 11 and 33 then.
- **Words:** `wg.bag.not_now` is 100022:43, `wg.bag.used` 100022:46
  (`TRNAME` → `{player}`, `ITEM2(0001)` → `{item}`). The French 43 has
  Studio's gender branch (`[VAR GENDBR(00FF,0806)]fistonma fille`): the
  labels learn it as the messages do, `{flag:switch_1?ma fille|fiston}`.
- The sample's twelve items are imported again (only their `data` gains
  two fields).

## Where the reference is wrong, and what we do

| The reference | We do |
|---|---|
| A condition belongs to a common event number, hidden in code: any item calling event 22 must face water, and a game changes it in a script. | It belongs to the item (`data.condition`), seen and changed in its resource; the Studio layer writes the reference's at import. |
| An item naming a common event that does not exist breaks the game once used. | Logged; the item is not used, the bag stays open. |

## Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| kind `event`, `data.common_event` | — | `EventItem`, `eventId` | none yet (its Old Rod would be one) |
| `data.condition` | empty: always | the reference's, by common event | — |
| `wg.bag.used`, `wg.bag.not_now` | keys, words from the game | 100022:46, 100022:43 | its own words |

**How we load and build.** Items are read at the start (`Wildgrass.data`);
the common events are read the first frame no list runs on a map, and kept;
a use checks a condition (a few string splits) and says a message: nothing
read, nothing kept.

## Not here

- **Surfing**, and the bikes' speed: the sample's bike event sets switch
  23, plays its sound and music and says the player gets on it, but
  `enter_in_cycling_state` is not handled yet: the player walks.
- **The Town Map, the Journal, the Dowsing Machine, the DNA Splicers:**
  their events call screens and scripts the engine does not have
  (`world_map`, `quest_book`, `search_item`, the fusion party menu): the
  bag closes, nothing shows, the missing words are logged once.
- **The Escape Rope** in the sample: nothing sets switch 21 (a cave), so
  it always says 22:43, as in Studio.
- **Bikes** in the sample: switches 20 and 21 are never set, so a bike
  refuses until Map004's event 1 gives it and sets switch 23, as in
  Studio.

## Tests

- **Engine, a Godot item** (a `WgItem` resource of kind `event`, a common
  event resource):
  - used from the bag opened from the menu: "used" said with the player's
    and the item's names, the bag and the menu closed, then the event runs;
    no command of it runs while a screen is open;
  - from the bag opened by its key, from the registered items' screen;
  - a consumed one used up before its event, a key item kept;
  - the condition failing: "not now" said, nothing used, the bag still
    open, no event;
  - no such common event: logged, nothing used, nothing said;
  - a wanted common event waits while any screen is open.
- **Story terms:** `faces:` set, equal to a value, other value, nothing
  faced, no player; `a|b`, `!a|b`, with `,`.
- **Studio:** each `EventItem` of the table gets its common event and
  condition, an unknown one none; the two words, the French gender branch.
- **The sample** (`play` judge): on Map005, the Old Rod used from the bag
  facing the river fishes its rod's group (instead of starting common
  event 22 directly); facing land it says "not now" and nothing is
  fished; the Escape Rope refuses.
- Mutations on each.
