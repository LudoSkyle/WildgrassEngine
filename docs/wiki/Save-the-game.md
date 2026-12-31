This page covers saved games: slots and their files, what is saved, saving and loading in code, adding your own data to a save, the save card, upgrading old saves, and the two save screens.

> **Example:** a game offers three save files. The player saves from the pause menu; each file's card shows the place, the play time and the stars collected, and a save from version 1.0 of the game still loads in 1.1.

## Principle

`Wildgrass.save` (a `WgSaveService`) keeps games in **slots**, numbered from 1. A game is the state of its **parts**: each part is a name and three callables, `state()` (a dictionary), `restore(state)` and `reset()`.

- **Writing** asks every part its state and writes one JSON file. It never leaves half a file: a failure keeps the old one, logged.
- **Loading** restores every part, in the order they were added, the map among them; then the hook `game_loaded` runs.
- **A new game** resets every part (the hook `new_game` runs) and writes nothing.
- The game played keeps its slot (`Wildgrass.save.slot`, 0 before any): saving again writes there.
- The game is not written while a battle is open: `write()` answers false (a game's own code asking to save during a battle; the map's lists stand still then).
- Options are not saved with a game: they are the player's, for every game (see [Add an option](Add-an-option)).

The engine's parts, in the order they are restored: `story`, `quests`, `bag`, `berries`, `shops`, `trainer`, `pokemon`, `party`, `boxes`, `pc` (once an item is stored), `mystery_gifts` (once one is received), `daycare`, `safari`, `clock`, `daytime`, `weather`, `pokedex`, `encounters`, `radar` (while the Poké Radar's battery is not full), `zones`, `nuzlocke`, `hall_of_fame`, `mining`, `followers`, `ride`, `map`, `lights`, `screen`, `look`, `protagonists`, `audio`, `lists`, `timer`, `messages`. A part in a file that no one added (a plugin removed) is kept and written back as it was.

## Where things go

| What | Where | Format |
|---|---|---|
| The save settings | `res://config/save.json` or `.tres` | `WgSaveConfig` |
| A saved game | `user://saves/game-<slot>.json` (one slot: `user://saves/game.json`) | JSON |
| Your own parts | a script of yours (an autoload, your first scene) | three methods each |
| The screens' words | your translations | keys `wg.save.*`, `wg.slots.*`, `wg.cancel` |

The saves folder is the project setting *wildgrass/paths/saves* (`user://`). A game launched with `-- --test` writes its saves in `test_saves/` instead.

## Steps

1. **Choose the slots.** `res://config/save.json`:

   ```json
   { "slots": 3 }
   ```

   | Field | Default | Meaning |
   |---|---|---|
   | `slots` | `0` | how many games; 0: as many as the player wants; 1: a single game |
   | `file` | `"saves/game"` | the file, in the saves folder: slot 2 is `saves/game-2.json`; a single game's `saves/game.json` |
   | `save_anywhere` | `false` | the save screen asks which file to write; false: the game's own |
   | `autosave` | `false` | the game saves itself at each change of map, if the player turns the option on (see below) |

2. **Let the player save.** The pause menu's *Save* entry opens the `save` screen: it asks, writes, says "saved". The story flag `save_disabled` hides the entry (a cave where saving is off).
3. **Save or load in code:**

   ```gdscript
   if Wildgrass.save.write():
   	Wildgrass.log.info(&"my_game", "saved in slot %d" % Wildgrass.save.slot)
   var loaded := await Wildgrass.save.load_game(2)
   ```

   `write()` writes in the game's slot, else the first free one; `write(slot)` in that one. Both return false, logged, when they cannot.
4. **Save your own data.** Add a part once, before any game loads (the `_ready()` of an autoload or your first scene). Its state holds only what JSON holds: numbers, texts, booleans, arrays, dictionaries with text keys. JSON gives numbers back as floats: convert them.

   ```gdscript
   var steps := 0
   var visited: Array[String] = []


   func _ready() -> void:
   	Wildgrass.save.add_part(&"my_game_walks", _state, _restore, _reset)


   func _state() -> Dictionary:
   	return {"steps": steps, "visited": visited.duplicate()}


   func _restore(saved: Dictionary) -> void:
   	steps = int(saved.get("steps", 0))
   	visited.assign(saved.get("visited", []))


   func _reset() -> void:
   	steps = 0
   	visited.clear()
   ```

   A fifth callable, `check(state)`, may refuse a load (return false) before anything is restored. A game saved before your part existed resets it.
5. **Add to the save card.** The card shows the save's summary, built by the filter hook `save_summary`:

   ```gdscript
   func _ready() -> void:
   	Wildgrass.hooks.add(&"save_summary", &"my_game_stars", _add_stars)


   func _add_stars(summary: Dictionary, _slot: int) -> Dictionary:
   	summary["stars"] = Wildgrass.story.value(&"stars")
   	return summary
   ```

   The card's text then says `{stars}`. The engine's summary: `seconds` (play time), `map`, `zone`, `place` (the zone's name), `pokedex` (species seen), `name` and `girl` (the trainer), `character` (the walking sheet), `badges` (the trainer's, see [Give badges](Give-badges)), `party` (each Pokémon's `species`, `form`, `shiny`, `female`, `egg`, `status`, `hp_rate`).
6. **Load saves of an older version.** Each file keeps the project's *application/config/version*. The filter hook `save_upgrade` gets the parts and that version before anything is restored, and returns them:

   ```gdscript
   func _ready() -> void:
   	Wildgrass.hooks.add(&"save_upgrade", &"my_game_1_1", _upgrade)


   func _upgrade(parts: Dictionary, game_version: String) -> Dictionary:
   	if game_version.begins_with("1.0") and parts.has("walks"):
   		parts["my_game_walks"] = parts["walks"]
   		parts.erase("walks")
   	return parts
   ```

   A map that no longer exists refuses the load, unless the filter hook `save_lost_map` names another (see [Hook into the engine](Hook-into-the-engine)).

## The file

```json
{
	"format": 1,
	"game_version": "1.1",
	"saved_at": "2026-11-21T10:12:00",
	"summary": { "seconds": 3754.2, "map": "town", "stars": 3 },
	"writes": 12,
	"parts": { "story": {}, "bag": {}, "my_game_walks": { "steps": 42, "visited": ["town"] } }
}
```

A file the engine cannot read (broken, not a game, of a newer engine) is refused and left as it is; its card shows it damaged.

## The save screen

`save` (`WgSaveScreen`) asks in the message box, a summary of the game (place, play time) in a corner:

1. with `save_anywhere`: which file (`file_text`, a choice per slot: `file_choice` for a game, `new_file_choice` for a free one, `cancel_choice`);
2. `save_text` ("Would you like to save the game?"), if `ask_to_save`;
3. `overwrite_text`, if the file holds a game and `ask_to_overwrite`;
4. `saved_text`, held `saved_seconds` (1.0), if `say_saved`; `failed_text` when the write failed, always.

Its fields are its words (`wg.save.question`, `wg.save.overwrite`, `wg.save.saved`, `wg.save.failed`, `wg.save.which_file`, `wg.save.file_choice`, `wg.save.new_file_choice`) and its steps (`ask_to_save`, `ask_to_overwrite`, `say_saved`, all on). Signal `done(saved)`. Override `_choose_file(current)` to choose the file your way, `_confirm(text)` to ask yes or no your way (true for yes), and `_tell(text, written)` to say the game saved or not your way. `WgSaveScreen.describe(summary, texts)` gives a summary's `place` and `time` (`h:mm`) as the card shows them.

## The choice of a game

`save_slots` (`WgSaveSlotsScreen`) shows a card per slot. On a game: *Continue*, *Erase*, *Cancel*; on a free slot: *New game*; on a damaged file: *Erase*. The title's *Play* opens it when a game is saved (see [Set up the title screen](Set-up-the-title-screen)); else `Wildgrass.screens.open(&"save_slots")`.

| Field | Default | Meaning |
|---|---|---|
| `horizontal` | `false` | left and right move along a row; false: up and down |
| `wrap` | `false` | from the last card, the first |
| `new_game_card` | `each_free` | `each_free`: a card per free slot; `first_free`: one *New game* card, for the first free slot |
| `options_card` | `false` | an Options card, last (when opened from the title) |
| `card_text` | `wg.slots.card` | a game's card: `{slot}`, `{place}`, `{time}`, and every field of its summary (`{name}`, `{stars}`) |
| `empty_card_text`, `damaged_card_text`, `options_card_text` | `wg.slots.empty_card`, `wg.slots.damaged_card`, `wg.slots.options` | the other cards |
| `continue_choice`, `new_game_choice`, `erase_choice`, `cancel_choice` | `wg.slots.continue`, `wg.slots.new_game`, `wg.slots.erase`, `wg.cancel` | the choices |
| `erase_text`, `failed_text` | `wg.slots.erase_question`, `wg.slots.load_failed` | "Erase file {slot}?", a game that cannot be loaded |

To draw the cards your way, extend it and override `_make_card(slot, summary)` (a `Control` per card) and `_show_selected(card, selected)`; to ask your way, `_ask_new_game(slot)` (true starts one), `_ask_action(slot)` (`&"continue"`, `&"erase"`, `&"cancel"`, or `&"new_game"`), `_ask_erase(slot)`. Signal `chosen(slot, action)`.

## Autosave

With `"autosave": true` in the `save` config (`Wildgrass.services.autosave`, a `WgAutosave`), the options screen gets an option **Autosave** (On / Off), **Off at first**: the player chooses. With it on, the game saves itself at each change of map, a door or a map's edge, into the game's slot. It says nothing and plays no `save` sound: it is the normal save (the slots show it with its time), written quietly (the signal `written_quietly(slot)`, not `written`). Its file is made on a thread, so a full PC does not hold the game: the parts are read at once, the rest is done beside the game. One write at a time: a save, a load or a new game first waits for it. A file is always written beside the old one, then put in its place: a crash meanwhile leaves the old game whole.

**Autosave only starts after the player's first save.** It never makes a file, and never overwrites another game's: a new game, even in a slot holding an older game, is written only when the player saves it once; from then on each change of map writes it. A game loaded is already in its file: it autosaves at once.

It does not save:

- in a battle, or while saving is off (the story flag `save_disabled`); it logs nothing then;
- on the map a game is loaded on, on a new game's first map, or on a reload of the same map: no change of map;
- while a list runs or a screen is open: it waits until the player is free, then writes once, even after several changes of map. A cutscene going on after a door is not cut: a saved game keeps no running list.

The option is listed last in the options' default `order`. A game with its own `order` adds `"autosave"` to it; otherwise the option is hidden and a warning is logged at start.

## The saves in code

| Call | Does |
|---|---|
| `slot` | the slot of the game played; 0: none yet |
| `writes` | how many times the game played was written (RPG Maker's save count): each file holds its own write; a load reads it back, a new game starts at 0 |
| `write(slot = 0, quiet = false)` | writes the game; false, logged, if it cannot. `quiet`: no `save` sound, `written_quietly(slot)` in place of `written(slot)` |
| `write_quietly(slot = 0)` | the autosave's write: the parts read now, the file made on a thread (at once where `threaded` is false, as on a web export without threads); `written_quietly(slot)` once in place, no `save` sound |
| `is_writing()`, `finish_writing()` | whether a quiet write runs; waits for it (a save, a load, a new game, the title and the engine's end do) |
| `load_game(slot)` | awaited: plays that game; false, logged, restoring nothing, if it cannot |
| `new_game(slot = 0)` | resets every part; the slot (0: the first free one) is the game's |
| `reset()` | resets every part, no game played: back at the title |
| `erase(slot)` | removes that game's file |
| `has(slot)`, `slots()`, `first_empty()` | whether a slot holds a game; the slots to show; the first free slot, 0 if none |
| `summary(slot)`, `summary_now()` | a slot's summary (`{}` if free, `{"damaged": true}` if unreadable); the game played's, now |
| `add_part(name, state, restore, reset, check)`, `has_part(name)`, `part_names()` | the parts; a `state` returning null writes none, and loading then calls `reset` |
| `path_of(slot)`, `config()` | a slot's file; the `save` config |
| signals `written(slot)`, `written_quietly(slot)`, `loaded(slot)`, `new_game_started(slot)`, `erased(slot)` | what happened |

## Check it

In a debug build, the pause menu's **Debug → Engine → Save here** writes the game even where saving is off (see [Add a debug option](Add-a-debug-option)). The files are in Godot's user folder: *Project → Open User Data Folder*.

## See also

- [Hook into the engine](Hook-into-the-engine): `save_summary`, `save_upgrade`, `save_lost_map`, `new_game`, `game_loaded`.
- [Set up the title screen](Set-up-the-title-screen): continuing a game from the title.
- [Add a menu entry](Add-a-menu-entry): the *Save* entry.
- [Set story flags](Set-story-flags): `save_disabled`.
