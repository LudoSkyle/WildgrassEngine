This page covers where the player is in the story: flags, values, local flags, the conditions written on them, and `WgShowIf`, which keeps something on a map only while a condition holds.

> **Example:** once the player has told the mayor about the bell (`bell_told`), the guard on Route 2 is gone, the mayor says something new, and the gate opens when the player has rung it 3 times.

## Principle

`Wildgrass.story` keeps two things, saved with the game:

- **Flags**: names that are on or off (`bell_told`).
- **Values**: names holding a number or a text (`rings` = 3). An unset value reads 0.

A flag and a value may share a name. A **condition** is a text written in the Inspector (`bell_told, !bell_hung, rings >= 3`) that the engine checks wherever something depends on the story: a `WgShowIf`, a `WgTalk`'s or `WgSign`'s `states`, an event page, a menu entry.

- **Local flags** belong to one thing on one map (an item picked up, a trainer beaten). Events' local switches `A` to `D` are local flags.
- **Switches and variables** of events are flags `switch_<n>` and values `variable_<n>`.
- Every change emits `changed(name)`: event pages are chosen again on the next frame.

## Where things go

| What | Where | Format |
|---|---|---|
| A condition | a field `condition`, `states` or `ask` in the Inspector | a text, see [Condition syntax](#condition-syntax) |
| Something shown only sometimes | a `WgShowIf` child of it, on a map | `WgShowIf` node, field `condition` |
| Flags and values | the saved game, part `story` | `{"flags": [...], "values": {...}}` |

## Steps

1. **Set a flag** where the story moves on: in code, in a message, or with an event command.

   ```gdscript
   Wildgrass.story.set_flag(&"bell_told")
   Wildgrass.story.set_value(&"rings", 3)
   ```

   In a message: `"Thank you![flag=bell_told]"` sets it when writing reaches the tag.
2. **Keep the guard off the map once it is told.** In the Scene dock, right-click the guard, *Add Child Node…*, choose `WgShowIf`, and set `condition` to `!bell_told`. When the map loads, the guard is freed if the condition does not hold: it holds no cell, blocks nothing, says nothing.
3. **Make the mayor follow the story.** On its `WgTalk`, set `text` to what it says first, then add `states`:
   - `bell_told => You told me about the bell! Thank you.`
   - `bell_told, bell_hung => The bell rings again.`

   The last state whose condition holds is said, else `text` (see [Add an NPC](Add-an-NPC)).
4. **Read the story in code.**

   ```gdscript
   if Wildgrass.story.check("bell_told, rings >= 3"):
       Wildgrass.story.clear_flag(&"gate_closed")
   ```

## Condition syntax

A condition is terms joined by `,`: **all** must hold. A term joined by `|` holds if **one** of its alternatives does. `!` turns any term or alternative over. An empty condition is true.

`!surfing, bike|outside`: not surfing, and on a bike or outside.

| Term | True when | Kept by |
|---|---|---|
| `bell_told` | the flag is on | the story |
| `!bell_told` | the flag is off | the story |
| `rings >= 3` | the value compares so: `=`, `!=`, `<`, `<=`, `>`, `>=`. A number compares as a number, else as text (`=` and `!=` only) | the story |
| `local:taken` | the local flag `taken` of the node the condition is on (an event's `local:A`) | the story |
| `quest:bell`, `quest_active:bell`, `quest_failed:bell` | the quest is finished, started and not finished, failed | [Set up a quest](Set-up-a-quest) |
| `has:potion`, `has:potion*3` | the bag holds one, or three | [Give or take an item](Give-or-take-an-item) |
| `stored:potion`, `stored:potion*3` | the PC holds one, or three | [Store items at the PC](Store-items-at-the-PC) |
| `mystery_gift:spring26` | the mystery gift of that id was received | [Give mystery gifts](Give-mystery-gifts) |
| `money:500` | the money is at least 500 | [Give or take an item](Give-or-take-an-item) |
| `badge:boulder`, `badges:3` | the badge was won; at least 3 were | [Give badges](Give-badges) |
| `party:any` | the party has a Pokémon | [Give the player a Pokémon](Give-the-player-a-Pokemon) |
| `time:night` | the moment of the day is `night` | [Set up day and night](Set-up-day-and-night) |
| `map:route_1` | the map on screen is `route_1` | [Add a map](Add-a-map) |
| `faces:water`, `faces:system_tag=pond` | the cell the player faces has that tile data set, or set to that value | [Set up tiles](Set-up-tiles) |
| `on:cave`, `on:system_tag=sea` | the same, for the cell the player stands on | [Set up tiles](Set-up-tiles) |

A term nobody reads is false, and logged once. A game reads its own terms with the filter hook `story_term(read, term, node)`: return `read` untouched when the term is not yours.

```gdscript
func _ready() -> void:
	Wildgrass.hooks.add(&"story_term", &"my_game", _read_term)


func _read_term(read: Variant, term: String, _node: Node) -> Variant:
	if term.begins_with("level:"):
		return Wildgrass.party.size() > 0 and Wildgrass.party.at(0).level >= term.substr(6).to_int()
	return read
```

## Messages that change the story

| Tag | When writing reaches it |
|---|---|
| `[flag=name]` | sets the flag |
| `[unflag=name]` | clears it |
| `[reload]` | reloads the map once the dialogue closes (a `WgShowIf` is checked again); dropped if a warp closed it |

A translation that loses one of these tags is logged as an error: the story would change in one language only.

In a text, `{flag:name?yes|no}` writes `yes` or `no` by the flag, `{value:name}` the value (0 unset), `{value:rival,Blue}` the value or `Blue` while unset. A value set also shows as `{name}`, unless the game set a text value of that name (see [Translate your game](Translate-your-game)).

## Local flags

A local flag is named after its map, the thing's place in it, and the flag: `Wildgrass.story.local(node, &"taken")` gives `route_2/Entities/Ball:taken`. An event's place is its number: `map019/event_7:A`. Set and read it like any flag.

```gdscript
var taken := Wildgrass.story.local(ball, &"taken")
Wildgrass.story.set_flag(taken)
var other := WgStoryService.local_on(&"map019", "event_7", &"A")   # a node of a map not loaded
```

## The story in code

`Wildgrass.story` is a `WgStoryService`.

| Call | Does |
|---|---|
| `set_flag(name)`, `clear_flag(name)`, `has(name)` | a flag on, off, read |
| `set_value(name, value)`, `value(name)`, `has_value(name)` | a number or a text; `null` removes it; unset reads 0 |
| `check(condition, node = null)` | true if the condition holds; `node` is what `local:` refers to |
| `local(node, flag)`, `local_on(map_id, place, flag)` | the name of a local flag |
| `hold_flag(name, read, write)`, `release_flag(name)` | makes a flag a view of what another service keeps (`read() -> bool`, `write(on: bool)`); it is then neither kept nor saved by the story |
| `flag_text(name)`, `value_text(name)` | what `{flag:…}` and `{value:…}` read |
| `state()`, `restore(state)`, `reset()` | the saved part; a new game empties it |

Signals: `changed(name)` after any change, `restored` after `restore()` or `reset()`.

## Check it

A condition with a term nobody reads, or a state written without `=>`, logs a warning on the `story` channel (see [Read the log](Read-the-log)). `WgShowIf` is decided when the map loads: after changing a flag by hand, use the debug tool `reload` (`wg.debug.reload`) of the pause menu's **Debug** page (see [Add a debug option](Add-a-debug-option)).

## See also

- [Add an NPC](Add-an-NPC): `states` and `ask` on what a character says.
- [Add an event](Add-an-event): page conditions and local switches.
- [Event commands](Event-commands): switches and variables set by events.
- [Save the game](Save-the-game): the story is saved with the game.
