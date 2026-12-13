This page covers the controls: the input actions the engine reads, on the map and on its screens, binding them to keys, changing which action does what, and showing a key in a text.

> **Example:** a game runs with *Shift* and walks with *W A S D* as well as the arrows; the bag sorts its pocket with *R*, and a sign says "Hold Shift to run".

## Principle

The engine reads Godot's **input actions**, not keys (except for typing, below), bound to keys in *Project Settings → Input Map*. Each config says **which action** does each thing, by a **key name** of its own (`run`, `confirm`, `sort`):

- the `movement` config: the map (walking, running, talking, the pause menu);
- the `dialogue` config: messages, choices, and every screen's moves (confirm, cancel, the four directions);
- the `bag`, `pokedex`, `party` and `battle` configs: those screens' own keys;
- the `menu` config: a key per pause menu entry.

So there are two ways to change a control. To change a **key**, bind it to the action in the Input Map. To change an **action**, name another one in the config. Most actions are Godot's own `ui_*`, which every project has.

An action the Input Map lacks never fires. For the movement, dialogue, bag and pokedex configs, it is logged once: `no input action 'run' (movement config, actions.run)`; the party and boxes keys, `fast_action`, `bars_action` and `description_action` say nothing. In a config's `actions`, a key name you leave out keeps its default; an empty action is no key; an unknown key name is dropped, logged on the `config` channel.

## Where things go

| What | Where | Format |
|---|---|---|
| The keys of each action | *Project Settings → Input Map* | Godot input actions |
| The map's actions | `res://config/movement.json` or `.tres` | `WgMovementConfig`, `actions` |
| The screens' moves, keys held | `res://config/dialogue.json` or `.tres` | `WgDialogueConfig`, `actions`, `repeating` |
| The screens' own keys | `bag`, `pokedex`, `party`, `boxes`, `battle` configs | `actions`, `switch`, `fast_action`, `bars_action`, `description_action` |
| A key per menu entry | `res://config/menu.json` or `.tres` | `WgMenuConfig`, `keys` |

## Steps

1. **Add the `run` action.** It is the only action of the engine Godot lacks. *Project Settings → Input Map*: type `run` in *Add New Action*, *Add*, then the **+** beside it and press *Shift*. Without it the player only walks (or always runs, with the `auto_run` option).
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
| `run` | `run` | held: the player runs (see [Make the player walk](Make-the-player-walk)) |
| `interact` | `ui_accept` | talks to what the player faces |
| `menu` | `ui_cancel` | opens the pause menu (see [Add a menu entry](Add-a-menu-entry)) |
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
| `boxes` | `actions` | `switch_view` | `""` | the PC's next view: the Pokémon, their items, a battle box (see [Use the PC](Use-the-PC)) |
| | | `switch_mode` | `""` | the PC's next way of choosing: one at a time, quick, grouped |
| | | `move_marked` | `""` | the PC's marked Pokémon laid down from the cursor |
| | | `previous_battle`, `next_battle` | `""` | the PC's battle view: the battle box before, after |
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

## Typing

The naming screen types letters from the keyboard: *Enter* ends, *Backspace* takes a letter back, *Ctrl+V* (*Cmd+V*) pastes; a joypad button on the confirm action accepts the name shown. The bag's search reads the letters typed and *Backspace* the same way. Everything else goes through actions.

## Joypad

The engine adds no button of its own. Godot's `ui_up`, `ui_down`, `ui_left` and `ui_right` already have the pad's directions and the left stick; `ui_accept`, `ui_cancel` and the others have no button. To play with a joypad, add its buttons in the Input Map: **+** beside `ui_accept`, then press the pad's *A*; *B* on `ui_cancel`, *X* and *Y* on `ui_focus_next` and `ui_focus_prev`. Every config names actions, so a button added to an action does what that action does.

## Studio

A Studio project gets Studio's keys and the reference's joypad buttons on Godot's actions, and a `menu` action (*V*, the *Menu* key, the keypad's *3*, *Escape*) for the pause menu: see [Studio: import a project](Studio-Import-a-project). The reference's L, R, L2 and R2 get actions of their own, which the PC's `boxes` config names (see [Use the PC](Use-the-PC)):

| Action | Keys | Joypad |
|---|---|---|
| `button_l` | *F*, *1*, the keypad's *7* | the left shoulder |
| `button_r` | *G*, *3*, the keypad's *9* | the right shoulder |
| `button_l2` | *R* | the left trigger |
| `button_r2` | *T* | the right trigger |

## Check it

Play, and walk, run and open the menu with the new keys. With the Output panel open, an action named in a config but missing from the Input Map shows once, `[WARN] [walking] no input action 'talk' (movement config, actions.interact)` (`dialogue`, `bag`, `pokedex` for theirs).

## See also

- [Make the player walk](Make-the-player-walk): walking and running paces, `auto_run`.
- [Add a menu entry](Add-a-menu-entry): the `keys` of the menu config.
- [Translate your game](Translate-your-game): `{key:action}` in a text.
