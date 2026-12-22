This page covers events: a `WgEvent` on a map, its pages (condition, look, trigger, moves, commands), its local switches, and how the engine starts and runs their lists.

> **Example:** a girl blocks the door of the gym. Talked to, she says "Come back with the Boulder Badge!". Once the badge is won, the game turns switch 5 on: her second page shows no sheet, she has gone into the gym, and the door is free.

## Principle

An event is a character with **pages**. It shows the **last page whose condition holds**, chosen again on the next frame each time the story changes. No page holds: the event is not there (it neither blocks nor starts).

- A page says how the event looks (`sheet`, `direction`, `pattern`), **what starts it** (`trigger`), how it moves by itself, and the **list of commands** it runs.
- **One list at a time holds the player**: the player reads no input until it ends. `PARALLEL` lists run beside it.
- **The map stands still while a battle is played**, from its transition to the evolutions after: no list, route or event starting by itself moves on, nor the screen's tone, flash, shake and pictures. All go on once it is over. It stands still too under a screen of its own (the menu, the bag, the party, the Pokédex, a save, a shop…), not under the message box, its choices and its number, nor what shows over the map (`WgScreen.stills_map`, see [Replace a screen](Replace-a-screen)).
- The list runs in `Wildgrass.events`, not in the event: it goes on after a transfer to another map, its event forgotten.
- Each event has four **local switches**, `A` to `D`: flags of its own, saved, read with `local:A` in a condition.
- An event is a `WgWalker`: it walks, is blocked and blocks like any character. It blocks when it shows a sheet and is not `through`.

The engine's simpler nodes (`WgTalk`, `WgSign`, `WgDoor`, `WgItemBall`) do common things without pages; use an event when the story changes what a thing does.

## Where things go

| What | Where | Format |
|---|---|---|
| An event | a map scene, under its `Entities` node | `WgEvent` node with a `WgCharacterSprite` child named `Sprite` |
| Its pages | the event's `pages` | `WgEventPage` resources |
| A page's look | `sheet` | a character sheet: 4 columns, rows down, left, right, up (each cell a step) |
| A page's commands | `commands` | `WgEventCommand` resources (see [Event commands](Event-commands)) |
| Common events | `res://common_events/<number>.tres` | `WgCommonEvent` (see [Add a common event](Add-a-common-event)) |

## Steps

1. **Add the event.** Open the map scene. In the Scene dock, select `Entities`, *Add Child Node…*, choose `WgEvent`, name it `GymGirl`. Move it onto its cell. Add it a child `WgCharacterSprite` named `Sprite`.
2. **Number it.** Set `event_id` to a number unique on this map, `3`. Commands and other events name it by this number.
3. **Write its first page.** In `pages`, *Add Element*, *New WgEventPage*. Set:
   - `sheet`: `res://graphics/characters/girl.png`; `direction`: `(0, 1)`, facing down;
   - `trigger`: `ACTION`;
   - `commands`: one `WgEventSay`, `text` "Come back with the Boulder Badge!".
4. **Write its second page**, which wins once switch 5 is on: pages later in the list win. Add a second `WgEventPage`:
   - `condition`: `switch_5`;
   - no `sheet` and no `commands`: nothing shows, nothing blocks, nothing starts.
5. **Play the map**, face the girl, press the action key.

## A page

| Field | Default | |
|---|---|---|
| `condition` | empty (always) | a story condition: `switch_12`, `variable_3 >= 2`, `local:A`, `!bell_told` (see [Set story flags](Set-story-flags)) |
| `sheet` | none | its character sheet; none: nothing shows, and it blocks nothing |
| `direction` | down | the way it faces when the page shows; a new page turns it only when its direction differs |
| `pattern` | 0 | the column of the sheet it shows at rest |
| `opacity` | 1.0 | 0 to 1 |
| `blend` | `NORMAL` | how the sheet is laid on the map: `NORMAL`, `ADD` (a glow), `SUBTRACT` (a dark shape) |
| `trigger` | `ACTION` | what starts it, below |
| `through` | false | walks through and is walked through |
| `always_on_top` | false | drawn over the map's tiles and walkers |
| `fixed_direction` | false | keeps its direction, even when talked to |
| `walk_animation` | true | moves its legs when it walks |
| `step_animation` | false | steps in place, even at rest |
| `move_type` | `FIXED` | `FIXED` stands; `RANDOM` wanders; `APPROACH` walks toward the player; `ROUTE` follows `move_route` |
| `move_route` | none | a `WgMoveRoute` (see [Make an NPC move](Make-an-NPC-move)) |
| `move_speed` | 3 | 1 to 6: `60 × 2^speed / 128` cells a second (3: 3.75, 4: 7.5) |
| `move_frequency` | 3 | 1 to 6: how long it stands between moves; 6: none |
| `commands` | empty | the list it runs |

## Triggers

| `trigger` | Starts when |
|---|---|
| `ACTION` | the player faces it (across a counter too) and presses the action key; or stands on it, when it can be stepped on |
| `TOUCH` | the player's step ends on it, if it can be stepped on (no sheet, or `through`); else when the player walks into it |
| `EVENT_TOUCH` | as `TOUCH`, and when the event walks into the player |
| `AUTORUN` | by itself, holding the player, again each time its list ends, as long as the page shows |
| `PARALLEL` | by itself, beside the rest, again each time its list ends, as long as the page shows |

- Only an event on the player's level starts.
- The action key also starts the event faced with a `TOUCH` or `EVENT_TOUCH` page, unless it can be stepped on.
- An event the player started faces the player while its list runs, then turns back (unless `fixed_direction`).
- Arriving on a map by a transfer starts no `TOUCH` page under the player; an `EVENT_TOUCH` one starts.
- An `AUTORUN` page that never changes runs for ever: end it by turning a switch or a local switch that its condition reads.

## The other fields

| `WgEvent` field | |
|---|---|
| `event_id` | its number on the map; 0: its local flags are named by its path instead |
| `pages` | its pages, in order; the last that holds wins |
| `invisible_blocker` | blocks and is bumped into even with nothing to show |
| `faced` | starts only by the action key facing it, never by a step onto it; showing nothing, it blocks nothing (a hidden item, walked over) |
| `title` | the name its maker gave it (a Studio event's name): what `event_titled()` finds it by |
| `follows` | the number of the event of its map it follows, a step behind it ([Add a follower](Add-a-follower)); 0: none |

The rest is `WgWalker`'s (see [Make the player walk](Make-the-player-walk)).

## Local switches

`A` to `D`, flags named `<map id>/event_<number>:<letter>` (`map019/event_7:A`), saved with the game.

- A page reads its own with `local:A`.
- `WgEventSetLocalSwitch` sets one of this event, or of event `event` on map `map`.
- In code: `Wildgrass.story.set_flag(WgStoryService.local_on(&"map019", WgEvent.local_place_of(7), &"A"))`.

## The events in code

`Wildgrass.events` is a `WgEventsService`.

| Call | Does |
|---|---|
| `start(event)` | starts its page's list once no list holds the player |
| `start_common(number)` | runs a common event as soon as no list holds the player and no screen is open |
| `refresh(event)` | chooses its page again now |
| `erase(event)` | removes it until its map is built again |
| `erase_forever(event)` | removes it for good: its map built again leaves it out (its local flag `deleted`, saved) |
| `walk_path(walker, target, options)` | see [Make an NPC move](Make-an-NPC-move) |
| `shown()`, `events_of(map)` | every event of the maps shown; of one map, by number |
| `character(number, event)` | a character as commands name them |
| `message_place`, `message_frame` | where list messages show (`top`, `middle`, `bottom`), and with their frame; kept by the save |
| `message_style`, `message_font` | the frame and the font of list messages until changed (`MessageFrame_<style>`, `MessageText_<font>`); empty: the player's frame, the text's own font. The frame is kept by the save, the font is not |
| `stop_all()` | stops every list and imposed route (a game loaded) |

```gdscript
var girl := Wildgrass.events.character(3, null) as WgEvent
Wildgrass.events.erase_forever(girl)
```

`WgEvent` also gives `page` (the page shown, or null), `is_locked()` (its list runs, started by the player), `set_look(sheet, direction, blocks)` and `clear_look()` (a look over its pages, as a berry tree's).

## Check it

A command the engine cannot run logs "not handled yet: …" once on the `events` channel; a script that does not compile is logged with its map, event, page and command (see [Read the log](Read-the-log)).

## See also

- [Event commands](Event-commands): every command of a list.
- [Write an event script](Write-an-event-script): GDScript inside a list.
- [Add a common event](Add-a-common-event): lists shared by events.
- [Make an NPC move](Make-an-NPC-move): routes and paths.
- [Studio: import a project](Studio-Import-a-project): a Studio project's events are imported as `WgEvent`s.
