This page covers the controls: the input actions the engine reads, on the map and on its screens, binding them to keys, changing which action does what, the player's own keys in the controls screen, and showing a key in a text.

> **Example:** a game runs with *Shift* and walks with *W A S D* as well as the arrows; the bag sorts its pocket with *R*, and a sign says "Hold Shift to run".

## Principle

The engine reads Godot's **input actions**, not keys (except for typing, below), bound to keys in *Project Settings → Input Map*. Each config says **which action** does each thing, by a **key name** of its own (`run`, `confirm`, `sort`):

- the `movement` config: the map (walking, running, talking, the pause menu);
- the `dialogue` config: messages, choices, and every screen's moves (confirm, cancel, the four directions);
- the `bag`, `pokedex`, `party` and `battle` configs: those screens' own keys;
- the `menu` config: a key per pause menu entry.

So there are two ways to change a control. To change a **key**, bind it to the action in the Input Map. To change an **action**, name another one in the config. Most actions are Godot's own `ui_*`, which every project has; the engine makes the others it reads (`run`, `menu` and the PC's four) as it starts, with a joypad button each (see [Joypad](#joypad)).

An action the Input Map lacks never fires. For the movement, dialogue, bag and pokedex configs, it is logged once: `no input action 'run' (movement config, actions.run)`; the party and boxes keys, `fast_action`, `bars_action` and `description_action` say nothing. In a config's `actions`, a key name you leave out keeps its default; an empty action is no key; an unknown key name is dropped, logged on the `config` channel.

## Where things go

| What | Where | Format |
|---|---|---|
| The keys of each action | *Project Settings → Input Map* | Godot input actions |
| The map's actions | `res://config/movement.json` or `.tres` | `WgMovementConfig`, `actions` |
| The screens' moves, keys held | `res://config/dialogue.json` or `.tres` | `WgDialogueConfig`, `actions`, `repeating` |
| The screens' own keys | `bag`, `pokedex`, `party`, `boxes`, `battle` configs | `actions`, `switch`, `fast_action`, `bars_action`, `description_action` |
| A key per menu entry | `res://config/menu.json` or `.tres` | `WgMenuConfig`, `keys` |
| The joypad the engine gives | `res://config/controls.json` or `.tres` | `WgControlsConfig`, `joypad` |

## Steps

1. **Change the run key.** The engine makes the `run` action with *Shift* (and the pad's B) as it starts, unless the Input Map has one. To run with *Z* instead: *Project Settings → Input Map*, type `run` in *Add New Action*, *Add*, then the **+** beside it and press *Z*. An action of the Input Map is the game's: the engine only adds the pad's button it lacks.
2. **Add keys to an action.** In the Input Map, *Show Built-in Actions*, then **+** beside `ui_up` and press *W*; the same for `ui_left` (*A*), `ui_down` (*S*), `ui_right` (*D*). The arrows stay.
3. **Give a thing an action of its own.** To talk with *E* and keep *Enter* for messages: add the action `talk` (*E*), then `res://config/movement.json`:

   ```json
   { "actions": { "interact": "talk" } }
   ```

   The other keys of `actions` keep their defaults.
4. **Give a screen key one.** Add the action `sort_pocket` (*R*), then `res://config/bag.json`:

   ```json
   { "actions": { "sort": "sort_pocket" } }
   ```

5. **Show the key in a text:** `"Hold {key:run} to run."` says *Shift* (see [Translate your game](Translate-your-game)). The filter hook `key_name(shown, action)` may change the name shown: a game pad's button, an icon tag.

## The map's actions

`WgMovementConfig.actions`, read by the player on the map:

| Key name | Default action | Does |
|---|---|---|
| `up`, `down`, `left`, `right` | `ui_up`, `ui_down`, `ui_left`, `ui_right` | tap to turn, hold to walk |
| `run` | `run` (*Shift*, the pad's B) | held: the player runs (see [Make the player walk](Make-the-player-walk)) |
| `interact` | `ui_accept` | talks to what the player faces |
| `menu` | `menu` (*Escape*, the pad's X and START) | opens the pause menu (see [Add a menu entry](Add-a-menu-entry)) |
| `shortcuts` | `ui_focus_prev` | opens the registered items' screen; the same key closes it (see [Set up the bag](Set-up-the-bag)) |

## The screens' actions

`WgDialogueConfig.actions`, read by messages, choices and every screen of the engine:

| Key name | Default action |
|---|---|
| `confirm` | `ui_accept` |
| `cancel` | `ui_cancel` |
| `up`, `down`, `left`, `right` | `ui_up`, `ui_down`, `ui_left`, `ui_right` |

A key held on a screen goes again after `repeat_delay` seconds (0.35), then every `repeat_interval` (0.11), so a long list runs down. `repeating` names the keys that do (`["up", "down", "left", "right"]`; `[]`: none). A screen of yours reads them with `Wildgrass.dialogue.is_action(event, "confirm")` (see [Replace a screen](Replace-a-screen)).

## The screens' own keys

| Config | Field | Key name | Default action | Does |
|---|---|---|---|---|
| `bag` | `actions` | `sort` | `ui_focus_prev` | sorts the pocket shown |
| | | `info` | `ui_focus_next` | the item's description shown or hidden |
| `pokedex` | `actions` | `list` | `ui_focus_prev` | the list: seen only, or every species |
| | | `forms` | `ui_focus_next` | an entry's next form |
| | | `cry` | `ui_focus_prev` | an entry's cry again |
| | `switch` | | `""` | the next Pokédex |
| `party` | `actions` | `move` | `""` | starts moving a Pokémon |
| | | `move_item` | `""` | starts moving a held item |
| `boxes` | `actions` | `switch_view` | `button_r2` | the PC's next view: the Pokémon, their items, a battle box (see [Use the PC](Use-the-PC)) |
| | | `switch_mode` | `button_l2` | the PC's next way of choosing: one at a time, quick, grouped |
| | | `move_marked` | `""` | the PC's marked Pokémon laid down from the cursor |
| | | `previous_battle`, `next_battle` | `button_l`, `button_r` | the PC's battle view: the battle box before, after |
| | | `details` | `""` | the PC's details panel, shown or hidden |
| `battle` | `fast_action` | | `""` | held: the battle plays `fast_factor` (4.0) times faster |
| | `bars_action` | | `ui_focus_prev` | on the menu: shows the player's bars, and back (the reference's Y) |
| | `description_action` | | `ui_focus_next` | on the moves: shows the chosen move's description, and back; on the menu: the last item used, used again (the reference's X) |
| `menu` | `keys` | an entry id | none | on the map, runs that entry, the menu not shown |

`""` is no key. A pokedex key name and a bag one may share an action: they are on different screens.

```json
{ "actions": { "move": "ui_focus_next", "move_item": "ui_focus_prev" } }
```

(`res://config/party.json`: the party screen's *Move* keys.)

## The controls screen

The options' last entry, *Controls*, opens the `controls` screen (`WgControlsScreen`): the player changes the keys and the buttons. A row per action of the `controls` config, its name, four key cells and one pad cell; *Reset* last.

- **Moving.** Up and down change row, round the list; left and right change cell, stopping at the ends.
- **With the mouse.** The cell under the pointer takes the cursor; a click on it waits for a key there. The right button stops waiting, else closes; the wheel goes through the rows.
- **Changing a cell.** Confirm, then a key (a pad button or a trigger on the pad cell): it goes there, in the Input Map at once. The keys fill the cells from the first. *Escape* on a key cell asks whether to cancel or to take it; on the pad cell it cancels. With no joypad plugged in, the pad cell says so.
- **A key other rows have** asks "This key is already assigned to '…'. Use it anyway?", naming them all: *Yes* takes it from each. A key that would leave a `needed` action with nothing is refused: "… needs at least one key."
- **Kept.** As the screen closes, in `user://options.json` under `controls`: only the actions changed, their cells. One set for every save slot. Read again as the game starts, after the Input Map, the engine's joypad and Studio's keys.
- **Reset** asks, then puts back every action as it was before the player's changes.
- **Not shown, always kept:** a key with a modifier held (*Ctrl+S*), keys past the fourth, the left stick.

`WgControlsConfig` (`res://config/controls.json` or `.tres`):

| Field | Default | Meaning |
|---|---|---|
| `rows` | confirm `ui_accept`, cancel `ui_cancel`, up, down, left, right, run `run`, menu `menu`, X `ui_focus_next`, Y `ui_focus_prev`, L `button_l`, R `button_r`, L2 `button_l2`, R2 `button_r2` | the rows, in order: each `{"action", "name", "description"}`, the names text keys (`wg.controls.confirm`, `wg.controls.confirm_help`…); a row whose action the Input Map lacks is not shown |
| `needed` | `ui_accept`, `ui_cancel`, `ui_up`, `ui_down`, `ui_left`, `ui_right` | the actions that always keep a key or a button |
| `joypad` | true | the engine's joypad buttons (see [Joypad](#joypad)) |

```json
{ "rows": [
	{ "action": "ui_accept", "name": "wg.controls.confirm", "description": "wg.controls.confirm_help" },
	{ "action": "ui_cancel", "name": "wg.controls.cancel", "description": "wg.controls.cancel_help" },
	{ "action": "talk", "name": "game.controls.talk", "description": "game.controls.talk_help" }
] }
```

(`res://config/controls.json`: three rows, a game's own `talk` action among them.)

`Wildgrass.controls` (`WgControlsService`) does the same in code: `rows()`, `keys_of(action)`, `pad_of(action)`, `set_cell(action, cell, event)`, `owners_of(event)`, `take(action, event)`, `reset()`, `keep()` then `Wildgrass.options.write()`. Its signal `changed(action)` follows each change. A look of yours extends the screen and draws through `_show_rows()`, `_show_cell(row, cell)`, `_show_cursor()` and `_show_waiting(on)`; it points `wildgrass/screens/controls` to its scene. With `reset_row` off it has no *Reset* row and calls `ask_reset()` from a key of its own; its `_refusal(event)` returns the words that refuse an input it cannot draw. Studio's look does both ([Draw screens as Studio](Studio-Draw-screens-as-Studio)).

## Typing

The naming screen types letters from the keyboard: *Enter* ends, *Backspace* takes a letter back, *Ctrl+V* (*Cmd+V*) pastes; a joypad button on the confirm action accepts the name shown. The bag's search reads the letters typed and *Backspace* the same way. Everything else goes through actions.

## Joypad

Every game plays with a joypad, as a Studio project does. As it starts, the engine adds each action's buttons, by their place on the pad, to those the Input Map gives:

| Action | Joypad | Does |
|---|---|---|
| `ui_accept` | A (bottom) | confirms, talks |
| `ui_cancel` | B (right) | cancels |
| `run` | B | held on the map: the player runs |
| `menu` | X (left), START | opens the pause menu on the map |
| `ui_focus_next` | X | the screens' X key: the bag's description, the battle's move description |
| `ui_focus_prev` | Y (top) | the registered items on the map; the screens' Y key |
| `ui_up`, `ui_down`, `ui_left`, `ui_right` | the pad's directions, the left stick | move |
| `button_l`, `button_r` | the shoulders | the PC's battle box before, after |
| `button_l2`, `button_r2` | the triggers | the PC's next way of choosing, next view |

- **A game's own buttons stay.** An action gets only the buttons it lacks: a game that put Y on `ui_cancel` keeps Y, and gets B too.
- **An action the Input Map lacks is made**: `run` with *Shift*, `menu` with *Escape*, the four L and R actions with no key.
- **No joypad at all:** `res://config/controls.json`:

  ```json
  { "joypad": false }
  ```

  The Input Map is then the game's alone, as before: nothing added, nothing made.

## Mouse

Every screen takes the mouse, in the engine's look and Studio's: where there is a cursor, hover and click; where a screen waits for a key, a click goes on and the right button cancels.

- **Hover** puts the cursor on the choice or row under the pointer, only when the pointer moves: a list scrolled by a key under a still pointer chooses nothing.
- **A list that keeps its cursor in one place** (the bag, shop, options, controls and Pokédex in Studio's look, the move reminder, the quest book) never moves under the pointer: hover moves the cursor only where the list stays, and the pointer resting at the list's top or bottom edge steps it, one line every 0.3 s.
- **A left click** confirms what is under the pointer.
- **The right button** is cancel, **the wheel** up and down, one step a notch, read before any button or list under the pointer.
- **In the summary**, while moves are picked or one is chosen for an item, hovering a move puts the cursor on it and a click confirms there; the wheel is up and down, the Pokémon before and after, and the right button goes back.
- **In shops**, hovering a line puts the cursor on it and a click buys it. **In the shortcuts**, a click on a key's row uses its item, and the wheel uses nothing.
- **In the options, the move reminder and learning a move**, hovering a row or a move puts the cursor there and a click confirms there: the frame's sample or the controls in the options, the move taught or chosen in the others. A value changes with left and right only. **The trainer card** closes at the right button.
- **On the map**, a click on the player opens the menu, when the menu key would. A click elsewhere does nothing: it does not move the player.
- **In messages and questions**, a click goes on, hovering a choice selects it, the wheel goes round the choices or changes a number, and the right button gives the question's cancel answer. A wheel notch never ends a message the player could walk away from.
- **In the PC**, hovering a place or the box's name puts the cursor there and a click confirms there; the wheel changes box, and the right button is cancel. See [Use the PC](Use-the-PC).
- **In the games**, hovering a cell of the mining wall or a card of Voltorb Flip puts the cursor there, and a click strikes there or does what confirm does; a click on a mining tool takes it. Voltorb Flip and the slot machine quit at the right button and leave the wheel alone. See [Set up the mining game](Set-up-the-mining-game), [Set up Voltorb Flip](Set-up-Voltorb-Flip) and [Set up a slot machine](Set-up-a-slot-machine).
- **In the picture puzzle**, hovering a cell the arrows reach puts the cursor there, and a click takes or lays a piece there; a puzzle won closes at a click anywhere. The right button gives up, the wheel does nothing. See [Set up a picture puzzle](Set-up-a-picture-puzzle).
- **On the world map**, hovering a cell puts the cursor there, the map staying where it is, and a click there is confirm: with Fly, it flies to the zone. The right button closes, the wheel does nothing; the zoom and the next map stay on their keys. See [Name places](Name-places).
- **In the language asked at first launch**, hovering a language puts the cursor on it and a click picks it.
- **In the stats of a level grown and over an item revealed**, a click anywhere goes on; **an evolution** stops at the right button, as at the cancel key.

The control drawn on top takes the pointer. A `ColorRect` or `Panel` you add inside a choice, in a party place of your own for instance, sets **Mouse > Filter** to *Ignore* or *Pass*; one drawn over it from elsewhere, a cursor's frame, to *Ignore*, as a `Label` has by default.

A screen of yours takes it the same way. It wires each control in `_on_open()` and returns true from `_takes_pointer_keys()`:

```gdscript
extends WgScreen

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")


func _on_open(_args: Dictionary) -> void:
	for index in $List.get_child_count():
		_Pointer.listen($List.get_child(index), point_at.bind(index), click_on.bind(index))


func point_at(index: int) -> void:
	pass  # The cursor on `index`.


func click_on(index: int) -> void:
	pass  # As confirm on `index`.


func _takes_pointer_keys() -> bool:
	return true
```

(`res://screens/thanks_screen.gd`: each row of `List` chosen by the pointer, run at a click.)

A list of yours that keeps its cursor in one place steps at its edges the same way. Give `scroll_at_edges()` its rows and, if your keys go round the list, which way the cursor may go; the pointer resting at the top or bottom edge presses your screen's up or down key, and your hover leaves the cursor where it is wherever the list would move:

```gdscript
func _on_open(_args: Dictionary) -> void:
	var rows: Array[Control] = []
	rows.assign($List.get_children())
	_Pointer.scroll_at_edges(self, rows, _can_step)


func _can_step(direction: int) -> bool:
	return cursor + direction >= 0 and cursor + direction < lines.size()
```

A screen whose choices stand in a row turns the wheel sideways: `func _pointer_key(key: String) -> String: return {"up": "left", "down": "right"}.get(key, key)`.

A screen that leaves the wheel alone maps it to nothing: `func _pointer_key(key: String) -> String: return key if key == "cancel" else ""`; the notch then goes to the controls under the pointer.

A control standing for many things, a grid drawn in one, is wired with `_Pointer.listen_at(control, point_at, click_on)`: they are called with the pointer's place in it.

A `Tree`'s rows are wired at once: `_Pointer.listen_rows($Tree, point_at, click_on)` calls them with the place of the row under the pointer among the root's. `_Pointer.listen_cells()` adds the column under the pointer: a row of cells.

A screen that waits for a key, read as a whole, takes a click anywhere as its confirm key with `_Pointer.confirm_anywhere(self)` in `_on_open()`: a part over all it shows, named `Pointer`. `_Pointer.cover(self)` gives that part alone, to wire as you like; `_Pointer.press(self, "cancel")` presses a key as the pointer's, its sound the key's.

## Studio

A Studio project gets Studio's keys on Godot's actions, the joypad's buttons above, and Studio's keys on `menu` (*V*, the *Menu* key, the keypad's *3*, *Escape*): see [Studio: import a project](Studio-Import-a-project). The reference's L, R, L2 and R2 get Studio's keys too (see [Use the PC](Use-the-PC)):

| Action | Keys | Joypad |
|---|---|---|
| `button_l` | *F*, *1*, the keypad's *7* | the left shoulder |
| `button_r` | *G*, *3*, the keypad's *9* | the right shoulder |
| `button_l2` | *R* | the left trigger |
| `button_r2` | *T* | the right trigger |

In Studio's looks, a click on a key button at the bottom of a screen presses its key (see [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).

## Check it

Play, and walk, run and open the menu with the new keys. With the Output panel open, an action named in a config but missing from the Input Map shows once, `[WARN] [walking] no input action 'talk' (movement config, actions.interact)` (`dialogue`, `bag`, `pokedex` for theirs).

## See also

- [Make the player walk](Make-the-player-walk): walking and running paces, `auto_run`.
- [Add a menu entry](Add-a-menu-entry): the `keys` of the menu config.
- [Translate your game](Translate-your-game): `{key:action}` in a text.
