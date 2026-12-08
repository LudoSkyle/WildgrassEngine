This page covers what the player reads or examines by facing it (`WgSign`, `WgInteractable`, the tile data `message` and `counter`) and cells that react when the player steps on them (`WgTrigger`, `WgRoadblock`).

> **Example:** a sign at the edge of town reads "Route 2 — Bell Town ahead"; every bookshelf says "Full of books on Pokémon." without a node each; a guard pushes the player back from the cave until the bell is found.

## Principle

The player presses the action key (the movement config's `interact`, `ui_accept`) while standing still. The engine looks at the cell faced, on the player's level, and stops at the first thing that answers:

1. a **`WgInteractable`** covering that cell (a `WgSign`, a `WgTalk`, an item ball, yours);
2. an **event** started by the action key (see [Add an event](Add-an-event));
3. the tile data **`message`** of that cell: its text is said.

If the cell faced has the tile data **`counter`** set to true, the cell beyond it is looked at too: a nurse behind her desk. Then the filter hook `interact(handled, cell, walker)` runs, for anything else (water to surf on).

While the interaction runs, the player reads no input. A warp, a reload or back to the title ends it.

A **`WgTrigger`** reacts when a step of the player **ends** on it: not on a turn, a warp, or a scripted walk.

## Where things go

| What | Where | Format |
|---|---|---|
| A sign, a thing to examine | a map, under `Entities`, on its cell | `WgSign` or a `WgInteractable` node |
| A text every tile of a kind says | the TileSet | custom data layer `message`, type String |
| A desk talked across | the TileSet | custom data layer `counter`, type bool |
| A cell that reacts | a map, on its cell | a `WgTrigger` node, or a `WgRoadblock` |
| A sign's frame | your Theme | type variation `MessageFrame_sign` |

## Steps

1. **Add a sign.** In the map scene, select `Entities`, *Add Child Node…*, `WgSign`. Move it onto the sign's cell. Set `text` to `Route 2[page]Bell Town ahead`. What is drawn blocks through the TileSet; the sign node blocks nothing.
2. **Make every bookshelf speak.** Select the TileSet, *Custom Data Layers*, *Add Element*: name `message`, type *String*. In the TileSet editor, *Paint*, choose `message`, type `Full of books on Pokémon.` and paint the bookshelf tiles.
3. **Talk across a desk.** Add a custom data layer `counter`, type *bool*, and paint it on the desk tiles.
4. **Guard a passage.** Put the guard character beside the cave's entrance. Add a `WgRoadblock` on the free cell beside him; set `guard` to the guard's node and `text` to `The cave is too dark. Come back with the bell.` Add a `WgShowIf` child to the roadblock with `condition` `!bell_found` (see [Set story flags](Set-story-flags)).
5. **Play the map**, face the sign, press the action key.

## `WgSign`

| Field | Default | |
|---|---|---|
| `text` | empty | what it says; `[page]` starts a page |
| `states` | empty | `condition => text`: the last whose condition holds is said instead |
| `ask` | empty | a question before: `Question?`, or `condition => Question?` for one state; No says nothing |

It is said in the `sign` frame (`MessageFrame_sign`), and a direction key other than the one faced ends it, the player walking away. `current_text(Wildgrass.story)` returns what it says now.

## `WgInteractable`

The base of signs, talks and item balls; extend it for anything else (a clock that tells the time, a television).

| Field | Default | |
|---|---|---|
| `size` | `(1, 1)` | cells covered, from its own to the right and down |
| `level` | 0 | its level; inside a walker, the walker's |
| `sides` | all | the directions the player may face it from (`Up` alone: read from below) |
| `blocks` | false | blocks its cells to walkers (a boulder); one inside a walker never blocks |

Signal `interacted(walker)`, before `_interact(walker)` runs.

```gdscript
class_name WallClock
extends WgInteractable


func _interact(_walker: WgWalker) -> void:
	await Wildgrass.dialogue.say("It is %s." % Time.get_time_string_from_system().left(5), {"style": "sign"})
```

## `WgTrigger`

| Field | Default | |
|---|---|---|
| `size` | `(1, 1)` | cells covered |
| `level` | 0 | its level |
| `enabled` | true | off: steps on it do nothing |

When a step of the player ends on it, `triggered(walker)` is emitted, then `_triggered(walker)` runs; the player is held until it returns. A slide ends on it; a ledge's jump triggers only where it lands.

```gdscript
class_name WelcomeMat
extends WgTrigger


func _triggered(_walker: WgWalker) -> void:
	enabled = false
	await Wildgrass.dialogue.say("Welcome to the lab!")
```

## `WgRoadblock`

A `WgTrigger` on the free cell beside a guard.

| Field | | |
|---|---|---|
| `guard` | | the guard: a character on a neighbouring cell |
| `text` | empty | what the guard says; empty: its `WgTalk`'s, with its speaker |

Stepped on: the player backs away one cell while the guard steps in behind it; the guard faces the player and speaks, then goes back to its post. The player always gets control back, the guard missing or the way back blocked.

## Interactions in code

| Call | Does |
|---|---|
| `Wildgrass.walkers.interact(walker)` | `walker` interacts with what it faces, as the action key does |
| `Wildgrass.walkers.faced_cells(walker)` | the cell faced, then the one past it if that one is a counter |
| `Wildgrass.walkers.interactable_at(tree, cell, level, direction)` | the interactable covering a cell, faced that way |
| `Wildgrass.walkers.trigger_at(walker)` | runs the trigger under `walker`, as a step does |
| `Wildgrass.walkers.is_busy(walker)` | true while an interaction or a trigger holds it |

## See also

- [Add an NPC](Add-an-NPC): `WgTalk`, what characters say.
- [Show a message](Show-a-message): message options and tags.
- [Set up tiles](Set-up-tiles): every tile custom data the engine reads.
- [Give or take an item](Give-or-take-an-item): `WgItemBall`, an item on the ground.
- [Hook into the engine](Hook-into-the-engine): the `interact` hook.
