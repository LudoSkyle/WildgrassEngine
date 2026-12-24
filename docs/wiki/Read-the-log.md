This page covers the engine's log: where its messages show, their levels and channels, quieting or opening a channel with the `log` config, and logging your own messages.

> **Example:** a sign shows `{coins}` as written. The Output panel says `[WARN] [texts] no value for {coins}`: the game forgot to give the value. Later, the maker silences the `maps` channel's notes while working on battles.

## Principle

`Wildgrass.log` (a `WgLogService`) writes every message of the engine. A message has:

- a **level**: `DEBUG`, `INFO`, `WARN` or `ERROR`;
- a **channel**: the part of the engine it comes from (`texts`, `maps`, `save`…).

A message shows if its level is at least its channel's level, else the `log` config's `level` (`info`). It goes:

- to Godot's **Output** panel, coloured: `[10:12:00] [WARN] [texts] no value for {coins}`;
- for a `WARN`, to the **Debugger → Errors** tab as a warning too; an `ERROR` as an error.

The engine never stops on a problem it can get past: a file it cannot read, a key with no text, an action missing from the Input Map. It logs it (once, for most that would repeat) and goes on. So when something does not show, read the log first.

## Where things go

| What | Where | Format |
|---|---|---|
| The levels shown | `res://config/log.json` or `.tres` | `WgLogConfig` |
| Your own messages | your scripts | `Wildgrass.log.info()`… |
| The messages | *Output* panel; *Debugger → Errors* | text |

## Steps

1. **Read it.** Play the game (*F5*) with the *Output* panel open (bottom of the editor). The time, the level, the channel, then what happened and, most of the time, what to do.
2. **Quiet a channel, or open one.** `res://config/log.json`:

   ```json
   { "level": "info", "channels": { "maps": "warn", "my_game": "debug" } }
   ```

   | Field | Default | Meaning |
   |---|---|---|
   | `level` | `"info"` | the level shown for every channel: `"debug"`, `"info"`, `"warn"`, `"error"` |
   | `channels` | `{}` | channel → its own level, by name |

   An unknown level name is dropped, logged on the `config` channel. The config applies once the engine is ready: messages of the start (reading the configs) use `info`.
3. **Log your own messages** on a channel of yours:

   ```gdscript
   Wildgrass.log.debug(&"my_game", "lighthouse step %d" % Wildgrass.story.value(&"lighthouse_step"))
   Wildgrass.log.info(&"my_game", "the rival is beaten")
   Wildgrass.log.warn(&"my_game", "no music for this map")
   Wildgrass.log.error(&"my_game", "the lighthouse lost its keeper")
   ```

   The engine itself logs no `DEBUG` message: that level is yours, shown with `"my_game": "debug"`.
4. **Catch messages in the game**, to show them on screen in a test build:

   ```gdscript
   func _ready() -> void:
   	Wildgrass.log.logged.connect(_on_logged)


   func _on_logged(level: WgLogService.Level, channel: StringName, message: String) -> void:
   	if level == WgLogService.Level.ERROR:
   		($ErrorLabel as Label).text = "%s: %s" % [channel, message]
   ```

   `logged` sends only the messages that pass the levels. `Wildgrass.log.echo = false` stops the writing to the Output panel; `logged` still runs.

## The channels

`abilities`, `audio`, `bag`, `battle`, `berries`, `boxes`, `config`, `data`, `daycare`, `daytime`, `debug`, `dialogue`, `encounters`, `engine`, `events`, `followers`, `items`, `maps`, `menu`, `moves`, `natures`, `options`, `particles`, `party`, `paths`, `pokedex`, `quests`, `ribbons`, `safari`, `save`, `screen`, `screens`, `species`, `story`, `studio`, `texts`, `tiles`, `title`, `types`, `walking`, `weather`, `zones`.

Some messages worth knowing:

| Channel | Says | Means |
|---|---|---|
| `texts` | `no text for wg.menu.bag: give it in the game's translations` | an engine word your translations lack (see [Translate your game](Translate-your-game)) |
| `texts` | `no value for {coins}` | a placeholder with no value |
| `paths` | `<file>, requested by <what>` | a picture or sound missing from its folder (see [Configure the engine](Configure-the-engine)) |
| `config` | `<file>: not a JSON object, using defaults` | a config file the engine cannot use |
| `config` | `unknown config 'x'` | code asked for a config no one registered |
| `walking`, `dialogue`, `bag`, `pokedex` | `no input action 'run' (movement config, actions.run)` | an action missing from the Input Map (see [Change the controls](Change-the-controls)) |

## The log in code

| Call | Does |
|---|---|
| `debug(channel, message)`, `info()`, `warn()`, `error()` | write a message at that level |
| `write(level, channel, message)` | the same, the level given |
| `is_enabled(level, channel)` | whether such a message shows: skip building a costly one |
| `level`, `channel_levels` | the level of every channel; each channel's own |
| `configure(config)` | applies a `log` config |
| `echo` | true: writes to the Output panel |
| signal `logged(level, channel, message)` | a message passed the levels |

## Check it

Put `{"level": "error"}` in `res://config/log.json` and play: the warnings are gone from the Output panel. Take it out again: a game should play with no `WARN` at all.

## See also

- [Add a debug option](Add-a-debug-option): the debug tools, in the game.
- [Configure the engine](Configure-the-engine): every config and its file.
- [Hook into the engine](Hook-into-the-engine): running your code at the engine's moments.
