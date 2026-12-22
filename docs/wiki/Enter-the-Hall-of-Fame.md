This page covers the Hall of Fame: registering a victory, the scene that shows it, the record kept in the save, and drawing the scene your own way.

> **Example:** the Champion is beaten. The script of the room behind calls `await Wildgrass.hall_of_fame.enter()`: the Hall of Fame's music starts, each Pokémon of the party comes on one after the other over its type's colour, the buried of a Nuzlocke run pass by, then the player and the team, "Congratulations on becoming Pokémon League Champion!", the name, the id and the play time. A key closes it, and the script rolls the credits.

## Principle

The Hall of Fame is a service, `Wildgrass.hall_of_fame` (`WgHallOfFameService`), and a screen, `hall_of_fame` (`WgHallOfFameScreen`).

- `register(mode := &"league")` keeps a victory (`WgHallOfFameEntry`): `mode` (`&"league"`, `&"title_defense"` for a champion who keeps the title, or your own word), `team` (a copy of each Pokémon of the party, eggs too), `seconds` (the play time), `date` (the computer's time, Unix seconds), `trainer_name`, `trainer_id` (five digits), `girl`. Its signal `registered` tells each one.
- `enter(mode := &"league", music := &"", keep_music := false)`, awaited: registers, then shows the victory and waits until the scene closes.
- `entries` (the first first), `last()`, `count(mode := &"")` read the record; the save keeps it (the part `hall_of_fame`), a new game has none.
- The scene, in three phases, as the reference's: each Pokémon one after the other (about 6 seconds each, after 2 of music alone); the Nuzlocke mode's graveyard, the engine's own screen `graveyard` opened in between (see [Tune battles](Tune-battles#the-nuzlocke-mode)), which closes at once with the mode off or nobody buried; the champion and the team. Keys wait until all is shown; then confirm or cancel stops the music and closes it. The map stands still meanwhile.
- The scene shows the entry given, else the last; with none, it closes at once. It reads no file as it opens: its pictures are the Pokémon's and the scene's.

## Where things go

| What | Where | Format |
|---|---|---|
| The music | `res://config/audio.json`, `sounds` | the role `hall_of_fame` (music), silent by default |
| The sound of each Pokémon | the same | the role `hall_of_fame_sound` (effect) |
| The scene's words | your translations | the keys below |
| The stars, the ball, the trainer's picture | your scene, inheriting the engine's | `star_sheet`, `ball_picture`, `trainer_picture` |
| Your own scene | *Project Settings*: *wildgrass/screens/hall_of_fame* | the scene's path |

## Steps

1. **Give the scene's words** in your translations:

   | Key | Example |
   |---|---|
   | `wg.hall_of_fame.welcome` | Hall of Fame |
   | `wg.hall_of_fame.champion` | Congratulations on becoming Pokémon League Champion! |
   | `wg.hall_of_fame.champion_girl` | The same, when the girl was played (Studio's line 32:112, a woman champion in the languages that mark it) |

   The level says `wg.summary.level` before it ("Lv. 50"), the id `wg.card.id` as the trainer card's ("ID No. 56789"); the play time is `HH:MM`.
2. **Give its music and sound**, in `res://config/audio.json`:

   ```json
   { "sounds": {
       "hall_of_fame": { "kind": "music", "name": "hall_of_fame" },
       "hall_of_fame_sound": { "kind": "effect", "name": "fanfare_star" } } }
   ```

3. **Enter it** where the League is won, in the script after the Champion's battle:

   ```gdscript
   await Wildgrass.hall_of_fame.enter()
   ```

   A title kept: `await Wildgrass.hall_of_fame.enter(&"title_defense")`. Another music: `enter(&"league", &"victory_theme")`; the music playing kept: `enter(&"league", &"", true)`.
4. **Read the record** where you need it, a statue showing how many times the player won:

   ```gdscript
   var wins := Wildgrass.hall_of_fame.count()
   var first := Wildgrass.hall_of_fame.entries[0] if wins > 0 else null
   ```

To register a victory without the scene, call `register()`; to show the last one again, `Wildgrass.screens.open(&"hall_of_fame")`, or any with `{"entry": entry}`.

## The scene

`WgHallOfFameScreen`, in the Inspector:

| Group | Fields |
|---|---|
| *Places* | the reference's on 320 × 240: `foot_y`, `back_x`, `front_x`, `silhouette_x`, `welcome_place`, `name_place`, `echo_drift`, `stars_place`, `star_places`, `ball_center`, `trainer_place`, `trainer_y`, `champion_place`, `champion_y`, `info_place`, `info_y`, `team_xs`, `team_ys`, `team_sides`, `star_field`; `no_echo` (the types whose background has no echo: Flying) |
| *Pictures* | `star_sheet` (six frames side by side, the first blank), `ball_picture`, `trainer_picture` (none: the look's `card` picture, see [Change the player's look](Change-the-player-look)) |
| *Nodes* | each node it moves: `type_echo`, `type_front`, `silhouette`, `back`, `front`, `welcome_box`, `name_box`, `stars`, `ball`, `team`, `trainer`, `champion_box`, `info_box`, `end_stars`, and their labels |
| *Texts* | `welcome_text`, `champion_text`, `champion_girl_text`, `level_text`, `id_text` |

The engine's scene draws no picture of its own: each type's colour (`WgType.color`) fills its background and tints its silhouette, plain panels are its windows, and the stars and the ball show once you set their pictures. To draw it your own way, inherit its scene and override `_type_picture(type_id)`, `_type_tint(type_id)`, `_silhouette_color(type_id)`, `_show_pokemon(index)` (each Pokémon's windows) or `_trainer_picture()`; `draw_at(seconds)` and `draw_champion_at(seconds)` place everything from the time alone.

## In a Studio project

A script writes `await hall_of_fame()` or `await open_hall_of_fame("audio/bgm/Hall-of-Fame", &"league")`, as Studio's (see [Studio: write scripts by hand](Studio-Write-scripts-by-hand)); the script waits until it closes, then two frames. Studio's sounds give the roles the reference's files, `audio/bgm/Hall-of-Fame` and `audio/se/hall_of_fame_sound`, and its words the lines 32:109 and 32:111. Studio's look (`WgStudioHallOfFameScreen`, *wildgrass/screens/hall_of_fame* set to `res://addons/wildgrass/studio/look/studio_hall_of_fame_screen.tscn`) draws the reference's `hall_of_fame/` pictures of the look's interface folder (see [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).

## Check it

Give the player two Pokémon, then run `await Wildgrass.hall_of_fame.enter()` from a script: each comes on, then the champion's phase; a key closes it once the team stands in its rows. Save, load: `Wildgrass.hall_of_fame.count()` is 1.

## See also

- [Tune battles](Tune-battles#the-nuzlocke-mode): the Nuzlocke mode and its graveyard.
- [Play music and sounds](Play-music-and-sounds): the roles.
- [Replace a screen](Replace-a-screen): your own scene.
- [Show the trainer card](Show-the-trainer-card): the id and the play time.
