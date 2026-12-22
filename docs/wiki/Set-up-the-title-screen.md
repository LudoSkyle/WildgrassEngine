This page covers what comes before the first map: splash images, the language asked at first launch, an introduction map, the title screen and its choices, a new game, a game continued, and going back to the title.

> **Example:** the game shows its team's logo, asks English or French the first time it is launched, then its title over a sky picture with the music `title`. *Play* starts a new game in the player's bedroom; the *Credits* choice rolls the credits.

## Principle

`Wildgrass.title` (a `WgTitleService`) runs the way into a game. `Wildgrass.title.start()` shows, in order:

1. each image of the `title` config's `splashes`, on the `splash` screen (it fades in, stays, fades out; confirm skips it);
2. the `language_choice` screen, **at first launch only**: when `choose_language` is on, two languages or more can be chosen, the player never kept one, and no game is saved. The language picked is kept as the `language` option;
3. the `intro_map`, if the config names one: a map played behind a fade, until one of its events goes back to the title (see [An introduction map](#an-introduction-map));
4. the `title` screen: the black lifts, the logo arrives, a prompt blinks until a key, then the choices. With `restart_seconds`, once the title has shown that long above every other screen (its music played through), it starts over from step 1.

The engine's choices, in order:

| Id | Text key | Does |
|---|---|---|
| `play` | `wg.title.play` | no game saved: a new game in slot 1; else the `save_slots` screen, to continue a game or start one |
| `options` | `wg.title.options` | opens the `options` screen, then back to the title |
| `credits` | `wg.title.credits` | rolls the credits, left by confirm, cancel or a click, then the title's music again; only when [the `credits` config](#the-credits-config) has something to show |
| `quit` | `wg.title.quit` | quits the game; not on the web or mobile |

A **new game** fades to black over `fade_seconds`, resets every part of the game (the `new_game` hook runs), puts the traveller on `start_map`, lifts the black, then closes the title. A game **continued** leaves the same way, its saved game loaded. Both emit `game_started(slot, new)` once the black has lifted.

## Where things go

| What | Where | Format |
|---|---|---|
| The title's settings | `res://config/title.json` or `.tres` | `WgTitleConfig` |
| Splash images, background, logo | `res://graphics/titles/` (any path) | PNG, shown whole and centred |
| The title's music | `res://audio/music/` | a music name (see [Play music and sounds](Play-music-and-sounds)) |
| Your own title screen | `res://screens/title_screen.tscn` | a scene inheriting `res://addons/wildgrass/title/title_screen.tscn` |
| Its words | your translations | keys `wg.title.play`, `wg.title.options`, `wg.title.credits`, `wg.title.quit`, `wg.title.prompt` |
| The credits | `res://config/credits.json` or `.tres` | `WgCreditsConfig` |

## Steps

1. **Start the title** from your first scene (see [Install the engine](Install-the-engine)): set `Wildgrass.maps.traveller`, then call `Wildgrass.title.start()`. Or set `show_at_start` to `true`: the engine shows it once ready.
2. **Fill the config.** `res://config/title.json`:

   ```json
   {
   	"start_map": "bedroom",
   	"start_point": "Start",
   	"splashes": ["res://graphics/titles/team.png"],
   	"choose_language": true,
   	"background": "res://graphics/titles/sky.png",
   	"logo": "res://graphics/titles/logo.png",
   	"music": "title"
   }
   ```

3. **Offer the languages.** List them in `res://config/language.json` (`choosable` and `names`, see [Translate your game](Translate-your-game)): two or more, and the title asks once.
4. **Add a choice.** In your first scene, before the title shows:

   ```gdscript
   func _ready() -> void:
   	Wildgrass.title.add_choice(&"gallery", "title.gallery", _open_gallery)
   	Wildgrass.title.start()


   func _open_gallery() -> bool:
   	var gallery := Wildgrass.screens.open(&"gallery")
   	if gallery != null and not gallery.is_closed():
   		await gallery.closed
   	return false
   ```

   `gallery` is a screen of yours (see [Replace a screen](Replace-a-screen)). The text is a key of your translations, or plain text. The callable is awaited: it returns true to close the title (it started a game), false to come back to it. A fourth argument is a story condition (the choice shows while it holds); a fifth, the choice it goes before (`&"quit"` by default).
5. **Let the player go back to the title** from the pause menu:

   ```gdscript
   Wildgrass.menu.add_entry(&"back_to_title", "menu.back_to_title", Wildgrass.title.back)
   ```

   `back()` drops the maps, closes every screen, resets the game, and shows the title again, without the splashes. It is refused while a map changes.
6. **Draw your own title.** *Scene → New Inherited Scene…*, pick `res://addons/wildgrass/title/title_screen.tscn`, add your pictures and animations, *Extend Script…*, and override `_arrival(progress)`, called each frame of the arrival with `progress` from 0 to 1:

   ```gdscript
   extends WgTitleScreen


   func _arrival(progress: float) -> void:
   	($Logo as TextureRect).scale = Vector2.ONE * lerpf(0.5, 1.0, progress)
   	($Logo as TextureRect).modulate.a = progress
   ```

   Point *wildgrass/screens/title* to your scene (see [Replace a screen](Replace-a-screen)).

## The title config

`WgTitleConfig`:

| Field | Default | Meaning |
|---|---|---|
| `show_at_start` | `false` | the engine shows the title once ready; false: your scene calls `Wildgrass.title.start()` |
| `start_map` | `""` | the map a new game starts on |
| `start_point` | `""` | a spawn point or door of it; empty: its first spawn point, unless `start_cell` is set |
| `start_cell` | `{"x": -1, "y": -1}` | with no point, the cell a new game starts on (`-1, -1`: none) |
| `start_direction` | `{"x": 0, "y": 1}` | the way the player then faces (down) |
| `splashes` | `[]` | image paths shown one after the other before the title |
| `choose_language` | `false` | ask the language at first launch |
| `show_prompt` | `true` | the title waits for a key, a prompt blinking |
| `show_choices` | `true` | the title offers its choices; false: the key goes straight to *Play* |
| `controls_delay` | `0.0` | seconds before the choices take a key, the first time they show |
| `fade_seconds` | `0.6` | the fade from the title to the map |
| `name` | `""` | the name the engine's title shows when it has no logo; empty: the project's name |
| `background` | `""` | the engine's title's background picture |
| `logo` | `""` | its logo picture |
| `music` | `""` | the music it plays, crossfaded into the first map's |
| `restart_seconds` | `0.0` | after this long above every other screen, the title starts over from its first splash; 0: never |
| `intro_map` | `""` | a map played after the splashes and the language, before the title; empty: none |

A new game with no `start_map`, a start map that does not exist, or no traveller is refused and logged on the `title` channel; the title stays.

## An introduction map

A map can play before the title, as an animated introduction: its events show pictures, move characters, play sounds, as in a game. Name it in the config:

```json
{
	"intro_map": "intro",
	"music": "title",
	"restart_seconds": 100.2
}
```

The black covers, every part of the game is reset (no slot is played), the traveller arrives on the map's cell (0, 0) facing down, and the black lifts. Give the map an event that starts on its own (*Autorun*) and ends with **Return to the title** (`WgEventReturnToTitle`, or `Wildgrass.title.back()` in a script): the map is dropped and the title shows. A second event running in parallel can do the same when a key is pressed, to let the player skip it. It plays at each `start()`, and again when `restart_seconds` starts the title over. A map that does not exist, or no traveller, is logged on the `title` channel (`the introduction map 'intro' cannot be played`) and the title follows. A game begun by a script meanwhile (`new_game()`) ends the start there: the splash or the introduction is left, and the title does not show.

## The credits config

`WgCreditsConfig`, what the `credits` screen shows. Empty, a part is left out; with nothing to show (the default), the screen closes at once, the music left as it is. Each text is a key of your translations, or plain text.

| Field | Default | Meaning |
|---|---|---|
| `text` | `""` | the text that scrolls, a line each, centred: `# `, `## `, `### ` open a title of the first, second or third kind; `Left \|\| Right` makes two columns; an empty line keeps its height |
| `line_height` | `16` | each line's height, in pixels |
| `speed` | `30.0` | the scroll's speed, in pixels a second |
| `splash` | `""` | an image shown first, zooming in from three times its size and out again |
| `music` | `""` | the music started a quarter second in; empty: the music playing stops |
| `chief_title`, `chief_name` | `""` | the project's chief, a title over a name in the middle |
| `leaders` | `[]` | each `{"title": …, "name": …}`, shown two by two, above and below the middle |
| `leader_spacing` | `48` | how far from the middle each leader of a pair stands, in pixels |

```json
{
	"splash": "res://graphics/titles/team.png",
	"music": "ending",
	"chief_title": "Game by",
	"chief_name": "Sam",
	"leaders": [{"title": "Art", "name": "Ann"}, {"title": "Music", "name": "Bob"}],
	"text": "# Thanks\nEveryone who played || and you\n"
}
```

From a script, open it as any screen: `await Wildgrass.screens.open(&"credits").closed`. It never goes to the title by itself.

## The screens

**`title`** (`WgTitleScreen`). Stages: arrival (the `Veil` fades out over `fade_in_seconds`, 0.5; then `_arrival()` plays over `arrival_seconds`, 0.6; confirm cuts it short), prompt (`Prompt` shows `blink_on_seconds`, 0.7, hides `blink_off_seconds`, 0.4; its text the key `prompt_text`, `wg.title.prompt`), choices (up and down move round, confirm runs one, cancel goes back to the prompt). While a choice's screen is open over it, the nodes of `hidden_under_choice` (`Logo`, `Name`, `Prompt`) hide. Its nodes: `Veil`, `Background`, `Logo`, `Name`, `Prompt`, `Choices`, and the list `Choices/Margin/List`, each a field of the *Nodes* group.

**`splash`** (`WgSplashScreen`): `fade_in_seconds` 0.4, `stay_seconds` 1.0, `fade_out_seconds` 0.4, its picture in the `Image` node. Opened with `{"texture": …}`. A missing image is reported once and skipped.

**`language_choice`** (`WgLanguageChoiceScreen`): a column of the languages by their names; up and down move round, confirm picks one, there is no cancel. Opened with `{"languages": […]}`; signal `chosen(code)`.

**`credits`** (`WgCreditsScreen`): a quarter second, the splash (`splash_fade` 0.25 in and out, `splash_stay` 1.5, from `splash_zoom` 3), the chief, then each pair of leaders (`name_before` 0.1, `name_shown` 2, `name_after` 0.15; with no leaders, `no_leaders_wait` 0.1), then the text scrolls up by whole pixels until its last line has left the top, and it closes. Confirm or a click closes it before the text scrolls, not after, as the reference's; opened with `{"can_leave": true}`, as the title does, confirm, cancel or a click closes it at any time. The lines are copies of its hidden labels `Line`, `Title1`, `Title2`, `Title3` (the chief's and leaders' titles take `Title1`, their names `Line`); the columns stand `column_gap` (10) pixels from the middle. Its nodes: `Splash`, `Names`, `Scroll`. With Studio's look, the import points it to Studio's credits ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).

**`save_slots`**: the choice of a game *Play* opens when a game is saved. Its settings (a row of cards, an Options card…): see [Save the game](Save-the-game).

## The title in code

| Call | Does |
|---|---|
| `start()` | splashes, the language at first launch, the introduction map, the title; a second call while it runs does nothing |
| `restart()` | the title closes, its music stops, then `start()`; nothing while it starts |
| `play_intro()` | plays the config's `intro_map` until it goes back to the title; false with none or if it cannot be played |
| `show_title()` | the title screen alone; the one open if it is |
| `back()` | from a game back to the title; true if done |
| `new_game(slot = 1)`, `continue_game(slot)` | start or continue a game, as the title does; false, the title staying, if refused |
| `play()`, `choose_game()`, `open_options()`, `quit()` | the engine's choices, callable from yours |
| `add_choice(id, text, callable, condition = "", before = &"quit")`, `remove_choice(id)` | add or take away a choice; an id taken again is replaced in place |
| `choices()`, `shown()` | every choice's id; the choices shown now |
| `has_game()` | true if a slot holds a game |
| `must_choose_language()`, `choose_language()` | whether the language will be asked; ask it now |
| `load_image(path, requester, keep = false)` | a picture, imported or a plain file; null, reported, if missing |
| `quit_game` | the callable `quit` runs: replace it to say goodbye first |
| signals `title_shown`, `back_to_title`, `game_started(slot, new)` | the title shows; a game was left for it; a game is on screen |

## Check it

Play (*F5*): the title shows, then *Play* starts a game on the start map. With no start map, the `title` channel logs `no start map 'bedroom' for a new game (title config, start_map)` and the title stays; with no player, `no traveller for a new game: set Wildgrass.maps.traveller`.

## See also

- [Install the engine](Install-the-engine): the first scene that starts the title.
- [Set up the introduction](Set-up-the-introduction): what a new game does next.
- [Save the game](Save-the-game): the choice of a game.
- [Studio: import a project](Studio-Import-a-project): a Studio project's splashes, language choice, name, music, introduction map and start map, and its credits, come from its files.
