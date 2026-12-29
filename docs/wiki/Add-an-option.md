This page covers the player's options: the engine's own, adding one of yours, the order the options screen shows them in, and the message speeds.

> **Example:** a game adds a *Battle scene* option, on or off; the player turns it off once in the options screen, and it stays off in every saved game and after quitting.

## Principle

`Wildgrass.options` (a `WgOptionsService`) keeps the options. An option is an **id** and a dictionary: its `values`, its `default`, and `apply`, a callable given the value.

- **Kept on the player's machine**, in `user://options.json`, apart from any saved game: one set for every game.
- A value is **applied at once** when it changes, and when the option is added (the value kept, else the default), whenever that is: an autoload before or after `Wildgrass`, or a scene.
- The options screen shows the ids of the `options` config's `order` that an option has, **with two values or more**.
- Every name, description and value text is a key of your translations, or plain text.

The engine's options:

| Id | Values | Default | Applies to |
|---|---|---|---|
| `message_speed` | 1 to the number of `message_speeds` | the config's `message_speed` (2) | how fast messages write (texts `wg.options.slow`, `normal`, `fast` when there are three speeds) |
| `message_frame` | the `dialogue` config's `frames` | the first | the message box's frame (see [Show a message](Show-a-message)) |
| `music_volume`, `effects_volume`, `cries_volume` | 0 to 100, a slider | 100 | the volume of the `Music`, `Effects`, `Cries` audio buses (the `audio` config's `buses`) |
| `volume` | 0 to 100, a slider | 100 | the `Master` bus; shown only if `order` names it |
| `language` | the languages that can be chosen | the language shown | `Wildgrass.texts.language` (see [Translate your game](Translate-your-game)) |
| `auto_run` | on, off | off | the player runs without holding the run key; shown only if `order` names it |
| `battle_style` | switch, set | switch | whether the player is asked to switch when a trainer's Pokémon faints (`Wildgrass.battles.offers_switch`, see [Add a trainer](Add-a-trainer)) |
| `menu_style` | the scenes of the config's `menu_styles` | the first | the pause menu opened (`Wildgrass.screens.set_scene(&"menu", …)`), shown by each style's `name`; added only when `menu_styles` lists two or more (texts `wg.options.menu_style`, `menu_style_help`) |
| `autosave` | on, off | off | the game saves itself at each change of map, once the player saved it; added only when the `save` config's `autosave` is on (see [Save the game](Save-the-game)) |
| `controls` | none: an entry | | confirm opens the controls screen, where the player changes the keys and buttons (see [Change the controls](Change-the-controls#the-controls-screen)) |

## Where things go

| What | Where | Format |
|---|---|---|
| Your options | a script of yours (your first scene, an autoload) | `Wildgrass.options.add_option()` |
| Their order, the message speeds | `res://config/options.json` or `.tres` | `WgOptionsConfig` |
| Their words | your translations | your keys; the engine's are `wg.options.*` |
| The player's values | `user://options.json` | JSON, written by the engine |

## Steps

1. **Add the option**, before the options screen first opens:

   ```gdscript
   var battle_scene := true


   func _ready() -> void:
   	Wildgrass.options.add_option(
   		&"battle_scene",
   		{
   			"name": "options.battle_scene",
   			"description": "options.battle_scene_help",
   			"values": [true, false],
   			"texts": ["wg.options.on", "wg.options.off"],
   			"default": true,
   			"apply": _apply_battle_scene,
   		}
   	)


   func _apply_battle_scene(value: Variant) -> void:
   	battle_scene = bool(value)
   ```

2. **Show it.** Set the whole `order` in `res://config/options.json` (an array replaces the default one):

   ```json
   {
   	"order": [
   		"message_speed", "message_frame", "music_volume", "effects_volume",
   		"cries_volume", "battle_scene", "language"
   	]
   }
   ```

   An id with no option is skipped: a list may name options added later.
3. **Read it** anywhere: `Wildgrass.options.value(&"battle_scene")`, or listen to the signal `changed(id, value)`.

## The option's fields

| Field | Meaning |
|---|---|
| `values` | the values it may take, in order: an array, or a callable returning one |
| `default` | the value at first; must be among `values` |
| `apply` | a callable given the value, each time it is set |
| `name`, `description` | the row's name; the line under the list for the option under the cursor |
| `texts` | one text per value; else `format`; else the value itself |
| `format` | the value written through it: `"%d%%"` |
| `slider` | true: left and right stop at the ends instead of going round |
| `opens` | a screen's name (`&"controls"`), in place of `values`: an entry shown with no value; confirm opens that screen over the options |

An option without values, or whose default is not among them, is refused, logged on the `options` channel. A kept value no longer among the values goes back to the default, logged.

## The options config

`WgOptionsConfig`:

| Field | Default | Meaning |
|---|---|---|
| `order` | `message_speed`, `message_frame`, `battle_style`, `menu_style`, `music_volume`, `effects_volume`, `cries_volume`, `language`, `autosave`, `controls` | the options shown, in order |
| `menu_styles` | `[]` | the pause menus a player picks from, each `{"name": its words, "scene": the menu's scene}`, the first at first; Studio's look has two: `studio_menu_screen.tscn` and `studio_column_menu_screen.tscn` |
| `message_speeds` | `[0.5, 1.0, 2.0]` | each speed, times the `dialogue` config's letters per second, the slowest first |
| `message_speed` | `2` | the speed a player starts with, 1 for the first |

## The options screen

`options` (`WgOptionsScreen`), opened by the pause menu and the title, or `Wildgrass.screens.open(&"options")`. A row per option, its name and its value; the description of the one under the cursor below. Up and down move; left and right change the value, applied at once; the values are written once, as it closes; cancel closes it. Confirm on an entry (`opens`) opens its screen. Confirm on `message_frame` says a sample message in that frame (`frame_sample_text`, `wg.options.frame_sample`). Its nodes: `list` (a `Tree`, `Box/List`) and `description` (`Box/Description`); `value_width` (110) is the values' column. A look of yours draws the rows through `_show_rows()`, `_show_value(row)` and `_show_cursor()`.

## The options in code

| Call | Does |
|---|---|
| `add_option(id, option)` | adds it, its kept value applied; false, logged, if refused |
| `value(id)` | its value |
| `set_value(id, value, keep = true)` | sets, applies and writes it; `keep` false: written by the next `write()`; false, logged, if refused |
| `has_option(id)`, `option(id)`, `values_of(id)` | whether it exists; its dictionary; its values now |
| `shown()` | the ids the screen shows, in order |
| `text_of(id)` | its value's text |
| `was_kept(id)` | true if the player's machine holds a value for it |
| `read()`, `write()` | read the file again; write every value now |
| `opens(id)` | the screen an entry opens, empty for an option |
| `stored(key)`, `store(key, value)` | what the file keeps beside the options (the controls' keys under `controls`); written by the next `write()` |
| signal `changed(id, value)` | a value was set |

## Check it

Open the options from the pause menu: the row shows, its value turns with left and right. Quit and play again: the value is kept, in `user://options.json`.

## See also

- [Set up the title screen](Set-up-the-title-screen): the language asked at first launch, kept as the `language` option.
- [Play music and sounds](Play-music-and-sounds): the audio buses.
- [Make the player walk](Make-the-player-walk): running, and `auto_run`.
