This page covers the pause menu: its entries and their conditions, adding your own, the keys that open an entry straight from the map, and shutting the menu during a scene.

> **Example:** once the player has its town map (the flag `has_map`), the pause menu shows a *Map* entry before *Save*; the key *M* opens the map straight from the map.

## Principle

On the map, the `menu` action (Escape, the pad's X and START, by default) opens the `menu` screen: a column of **entries**. `Wildgrass.menu` (a `WgMenuService`) keeps them, in order.

- An entry is an **id**, a **text** (a key of your translations, or plain text), a **callable**, and a **story condition**: the entry shows only while its condition holds, checked each time the menu shows.
- Choosing an entry awaits its callable. It returns **true to close the menu**, false to come back to it.
- The menu opens only when the player is free: standing still, held by no interaction or event list, no screen open, no map changing, and `Wildgrass.menu.enabled` on.
- The game stands still while the menu is open, as with any screen.

The engine's entries, in order:

| Id | Text key | Shows while | Does |
|---|---|---|---|
| `pokedex` | `wg.menu.pokedex` | the `pokedex` config's `condition` | opens `pokedex` (see [Set up the Pokédex](Set-up-the-Pokedex)) |
| `pokemon` | `wg.menu.pokemon` | `party:any` | opens `party`; closes the menu after a move used on the map (see [Show the party and summary](Show-the-party-and-summary)) |
| `bag` | `wg.menu.bag` | `!bag_locked` | opens `bag`; closes the menu after an item that starts an event (see [Set up the bag](Set-up-the-bag)) |
| `trainer_card` | `wg.menu.trainer_card` | the `trainer` config's `card_condition` | opens `trainer_card` (see [Show the trainer card](Show-the-trainer-card)) |
| `options` | `wg.menu.options` | always | opens `options` (see [Add an option](Add-an-option)) |
| `save` | `wg.menu.save` | `!save_disabled` | opens `save`; closes the menu once saved (see [Save the game](Save-the-game)) |
| `debug` | `wg.menu.debug` | debug builds (the `debug` config) | opens the debug tools (see [Add a debug option](Add-a-debug-option)) |
| `exit` | `wg.menu.exit` | always | closes the menu |

## Where things go

| What | Where | Format |
|---|---|---|
| Your entries | a script of yours (your first scene, an autoload) | `Wildgrass.menu.add_entry()` |
| The menu's settings | `res://config/menu.json` or `.tres` | `WgMenuConfig` |
| An entry's own key | *Project Settings → Input Map* | an input action, named in the config's `keys` |
| Your entries' words | your translations | your keys (`menu.town_map`) |

## Steps

1. **Add the entry** once, before the menu first opens:

   ```gdscript
   func _ready() -> void:
   	Wildgrass.menu.add_entry(&"town_map", "menu.town_map", _open_town_map, "has_map", &"save")


   func _open_town_map() -> bool:
   	await Wildgrass.menu.show_screen(&"world_map", {"mode": &"view"})
   	return false
   ```

   The arguments: the id, the text, the callable, the condition (`""`: always), and the entry it goes before (`&"exit"` by default; at the end if that entry is not there). An id added again replaces that entry in its place. `show_screen(id, args)` hides the menu, opens the screen, and waits until it closes; the menu then shows again.
2. **The screen it opens**: here the engine's town map, `world_map` in `view` (see [Name places](Name-places)). A screen of yours is written as any (see [Replace a screen](Replace-a-screen)) and registered under its own name.
3. **Give it a key**, if you want one. Add the input action `open_town_map` (*M*) in *Project Settings → Input Map*, then `res://config/menu.json`:

   ```json
   { "keys": { "town_map": "open_town_map", "bag": "open_bag" } }
   ```

   On the map, that key runs the entry as if chosen in the menu, the menu not shown. Not while the menu is shut or a screen is open, nor while the entry's condition fails.
4. **Take an entry away**: `Wildgrass.menu.remove_entry(&"options")`.
5. **Shut the menu during a scene:**

   ```gdscript
   Wildgrass.menu.enabled = false
   await Wildgrass.dialogue.say("cutscene.line")
   Wildgrass.menu.enabled = true
   ```

   It is not saved: a new game, a game loaded and back to the title open the menu again. To keep the menu shut for a while and saved with the game, set the story flag `menu_disabled`; to keep only *Save* or the *Bag* away, `save_disabled` or `bag_locked` (see [Set story flags](Set-story-flags)). `Wildgrass.menu.is_shut()` tells whether either lock holds.

## The menu config

`WgMenuConfig`:

| Field | Default | Meaning |
|---|---|---|
| `keep_cursor` | `true` | the cursor stays on the last entry chosen; false: back on the first at each opening |
| `keys` | `{}` | entry id → input action that opens it from the map |

## The menu screen

`menu` (`WgMenuScreen`): a column against the top right corner. Up and down move round, confirm runs the entry, cancel closes. The pointer moving over an entry chooses it; a click runs it; the right button closes the menu and the wheel moves round. A look of yours wires each control it draws an entry with through `_listen(control, index)`. Its node: `list` (`Panel/Margin/Entries`), where a button per entry is added.

A screen of yours that extends it may move as it opens and closes by overriding these, each awaited, keys waiting meanwhile:

| Method | When | The engine's |
|---|---|---|
| `_appear()` | once opened | nothing |
| `_leave()` | before closing on cancel or *Exit* | nothing |
| `_hide_for_entry()` | before an entry's screen opens | hides the menu |
| `_show_after_entry()` | once that screen closes | shows it again |

## The menu in code

| Call | Does |
|---|---|
| `add_entry(id, text, callable, condition = "", before = &"exit")` | adds or replaces an entry |
| `remove_entry(id)` | takes it away; false if there was none |
| `entries()`, `shown()` | every entry's id; the entries shown now |
| `open(forced)` | opens the menu as its key does; null if it cannot now. `forced`: even while it is shut (an event's `WgEventOpenMenu`), never over a screen open |
| `open_entry(id)` | runs an entry as its key does; false if it cannot now |
| `show_screen(id, args = {})` | from an entry: opens a screen over the hidden menu and waits for it |
| `open_bag()`, `open_options()`, `open_save()`, `exit()` | the engine's entries' callables |
| `open_shortcuts(args)` | the registered items' screen, as the `shortcuts` action does (see [Set up the bag](Set-up-the-bag)) |
| `enabled`, `keep_cursor`, `cursor`, `keys` | shut or not; the cursor's rule; the entry under it; the entries' keys |
| `screen` | the menu's screen while it is open |

## Check it

Play and press *Escape* on the map: *Map* is not there. Set the flag (`Wildgrass.story.set_flag(&"has_map")`, or a debug tool of yours, see [Add a debug option](Add-a-debug-option)) and open the menu again: *Map* shows before *Save*.

## See also

- [Change the controls](Change-the-controls): the `menu` and `shortcuts` actions.
- [Replace a screen](Replace-a-screen): your own menu's look.
- [Set up the title screen](Set-up-the-title-screen): a *Back to title* entry.
