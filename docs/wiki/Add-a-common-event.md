This page covers common events: lists of commands kept apart from any map, called by number from events, scripts and code, or run by themselves while a switch is on.

> **Example:** every nurse of the game calls common event 2, "heal the party": one list for every Pokémon Center, changed in one place.

## Principle

A common event is a `WgCommonEvent` resource named by its number: `res://common_events/2.tres` is common event 2. It holds a list of commands, as an event's page does (see [Event commands](Event-commands)).

- **Called**: `WgEventCallCommon` runs its list inside the list calling it, then the caller goes on. Calls nest up to 100 deep.
- **Started**: `Wildgrass.events.start_common(n)` runs it as soon as no list holds the player and no screen is open, before any event starting.
- **By itself**: with `trigger` `AUTORUN` (holding the player) or `PARALLEL` (beside the rest), it runs again each time it ends, **as long as its `switch` flag is on**. With an empty `switch`, it never runs by itself.
- A common event **called** runs for its caller's event: character 0, `local:A` and local switches are the caller's. One **started** or running by itself has no event: character 0 is none, and other numbers name events of the map shown.
- A common event missing is logged once and skipped.

## Where things go

| What | Where | Format |
|---|---|---|
| Common event `n` | `res://common_events/<n>.tres` | `WgCommonEvent` |

The folder is the project setting *wildgrass/paths/common_events*.

## Steps

1. **Create it.** In the FileSystem dock, right-click `res://common_events/`, *New Resource…*, choose `WgCommonEvent`, save it as `2.tres`.
2. **Write its list** in `commands`, as for a page: a `WgEventSay` "Let me heal your Pokémon.", a `WgEventScript` with `party.heal()`, a `WgEventSound` (`kind` `JINGLE`, `sound` `heal`), a `WgEventWait` of 2 seconds, a `WgEventSay` "Your Pokémon are fit again!".
3. **Call it from each nurse.** In the nurse event's page, add a `WgEventCallCommon` with `common_event` 2.
4. **Or start it from code**, a battle lost or an item used:

   ```gdscript
   Wildgrass.events.start_common(2)
   ```

## Running by itself

| Field | Default | |
|---|---|---|
| `trigger` | `NONE` | `NONE`: only when called or started; `AUTORUN`: by itself, holding the player; `PARALLEL`: by itself, beside the rest |
| `switch` | empty | the flag that lets it run by itself: `switch_5`, or any flag name |
| `commands` | empty | its list |

An `AUTORUN` common event runs again as soon as it ends: turn its switch off in its own list, or the player never moves again.

```gdscript
Wildgrass.story.set_flag(&"switch_5")    # common events whose switch is switch_5 start
```

## From scripts and items

- In a script: `start_common(2)` (see [Write an event script](Write-an-event-script)).
- A `WgEventIf` of `kind` `PLAYER_SEEN` starts common event `then_common` once the player is seen.
- An item of kind `event` starts the common event named in its `data` (see [Make an item usable](Make-an-item-usable)).
- The battle config's `defeat_common_event` starts once the player, beaten, is back at the return point (see [Tune battles](Tune-battles)).

## Check it

A missing common event logs "not handled yet: common event 2 (no res://common_events/2.tres)" once on the `events` channel (see [Read the log](Read-the-log)).

## See also

- [Event commands](Event-commands): what a list holds.
- [Add an event](Add-an-event): lists on a map.
- [Studio: import a project](Studio-Import-a-project): a Studio project's common events are written into `res://common_events/`.
