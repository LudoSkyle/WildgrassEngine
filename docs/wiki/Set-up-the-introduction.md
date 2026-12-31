This page covers the player as a trainer: its name, its gender and its id, set at a new game, typed on the naming screen, and shown in texts as `{player}`.

> **Example:** a new game starts in the professor's lab. He asks "Are you a boy or a girl?", then "What is your name?": the player types *Mia* on the naming screen, and the professor says "Welcome, Mia!".

## Principle

`Wildgrass.trainer` (a `WgTrainerService`) is the player as a trainer. It keeps a boy and a girl, each with a name, and which of them is played.

- **A new game** makes a boy, named by your translations' keys `wg.trainer.boy` and `wg.trainer.girl` (the girl's name ready if the player picks her), and draws an id.
- `girl` says who is played; `name` is the name **of the one played**: set `girl` first, then `name`.
- `{player}` in any text says the name. The save card shows it too.
- It is saved with the game (the part `trainer`).
- The player's sheets follow `girl` when you give a look for each (see [Change the player look](Change-the-player-look)).

The **naming screen** (`naming`, a `WgNamingScreen`) asks a name: the map stays behind; a window shows a character, a phrase, and the name so far, one slot per letter, the next one blinking. The player types on a keyboard: a letter adds itself, *Backspace* erases, *Ctrl+V* (*Cmd+V* on a Mac) pastes, *Enter* confirms. There is no cancel: *Enter* with nothing typed keeps the name it started with. On a joypad, a button the game gives its confirm action (`ui_accept` by default) accepts the name shown.

## Where things go

| What | Where | Format |
|---|---|---|
| The default names | your translations | keys `wg.trainer.boy`, `wg.trainer.girl` |
| The naming screen's words | your translations | `wg.naming.phrase` ("How would you name {name}?"), `wg.naming.hint`, `wg.naming.player` ("What is your name?", the event command's) |
| The introduction | a script of yours, or an event on the start map | GDScript, or event commands |
| The character shown | a character sheet | a 4 × 4 sheet: the screen shows its first cell |

## Steps

1. **Start the introduction when a new game begins.** Connect to `Wildgrass.title.game_started`: it comes once the start map shows, `new` true for a new game.

   ```gdscript
   func _ready() -> void:
   	Wildgrass.title.game_started.connect(_on_game_started)


   func _on_game_started(_slot: int, new: bool) -> void:
   	if new:
   		await _introduction()
   ```

   (Do not do it in the `new_game` hook: it runs before the map shows and does not wait.)
2. **Ask boy or girl, then the name:**

   ```gdscript
   func _introduction() -> void:
   	var trainer := Wildgrass.trainer
   	var answer := await Wildgrass.dialogue.ask("intro.boy_or_girl", ["intro.boy", "intro.girl"])
   	trainer.girl = answer == 1
   	var naming := Wildgrass.screens.open(&"naming", {"name": trainer.name, "max": 10}) as WgNamingScreen
   	if naming != null and not naming.is_closed():
   		await naming.closed
   	if naming != null:
   		trainer.name = naming.result
   	await Wildgrass.dialogue.say("intro.welcome")
   ```

   With `intro.welcome` translated as "Welcome, {player}!".
3. **Or do it in an event.** The event command `WgEventNameInput` (`letters`, 8 by default) opens the naming screen with the player's own sheet and the phrase `wg.naming.player`, and gives the name to the one played (see [Event commands](Event-commands)).
4. **Restyle the naming screen** if needed: inherit `res://addons/wildgrass/naming/naming_screen.tscn` and point *wildgrass/screens/naming* to it (see [Replace a screen](Replace-a-screen)). Its nodes: `Window/Character`, `Window/Phrase`, `Window/Slots` (a `Label` per letter, `slot_width` apart: 16, less for a name of more than 16 letters; override `_make_slot()` to draw your own), `Hint/Text`.

## The naming screen's arguments

| Argument | Default | Meaning |
|---|---|---|
| `name` | `""` | the name it starts with |
| `max` | `12` | the most letters |
| `character` | none | a character sheet (`Texture2D`): its first cell shows |
| `pokemon` | none | a `WgPokemon` named instead, when no `character` is given: its icon shows and moves |
| `icon` | none | a picture shown still, when neither is given |
| `phrase` | `wg.naming.phrase` | the question; the engine's says `{name}`, the name it starts with |

Once `closed`, its `result` is the name confirmed. A Pokémon's nickname opens the same screen (see [Start a wild battle](Start-a-wild-battle)).

## The trainer in code

| Member | Meaning |
|---|---|
| `girl` | true when the girl is played |
| `name` | the name of the one played (read and set) |
| `boy_name`, `girl_name` | each one's name |
| `id` | the id of the one played: the girl's is drawn from the boy's |
| `boy_id` | the id drawn at a new game |
| `shown_id()` | the id as a trainer card shows it: its last five digits |
| `reset()` | a new trainer: a boy, the default names, a new id, no badge, started now (a new game calls it) |
| `started`, `started_date()` | the computer's time when the game was made (Unix seconds; 0: a game saved before it was kept); its day, `{day, month, year}`, in the computer's time zone (`time_zone`, minutes east of UTC; a test gives its own, as `now`), empty for 0 (see [Show the trainer card](Show-the-trainer-card)) |
| `state()`, `restore(state)`, `save_summary(summary, slot)` | what the save keeps and its card shows (`name`, `girl`, `badges`) |
| `give_badge(id)`, `take_badge(id)`, `has_badge(id)`, `badge_count()` | the badges (see [Give badges](Give-badges)) |

```gdscript
var card := "%s  ID %05d" % [Wildgrass.trainer.name, Wildgrass.trainer.shown_id()]
```

## Check it

Start a new game from the title: the question, the naming screen, then the welcome. Save from the pause menu: the save card shows the name typed (see [Save the game](Save-the-game)).

## See also

- [Set up the title screen](Set-up-the-title-screen): the new game that comes before.
- [Translate your game](Translate-your-game): `{player}` and the other values in texts.
- [Show a message](Show-a-message): `ask`, `say`, and the message box.
- [Change the player look](Change-the-player-look): a boy's and a girl's sheets.
