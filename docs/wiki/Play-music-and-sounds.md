This page covers sound: music and ambience, jingles, effects and cries, the named sounds the engine plays itself, the folders and buses, and the sound tags of messages.

> **Example:** Pallet Town plays its theme with birdsong under it; entering the lab crossfades to the lab's theme; receiving the Pokédex pauses the music for a short fanfare; every menu cursor clicks.

## Principle

`Wildgrass.audio` (a `WgAudioService`) plays four kinds of sound. The engine ships none: every sound is the game's file, or silence.

| Kind | Folder | Plays |
|---|---|---|
| music | `res://audio/music/` | loops; a new one crossfades with the old one over `fade_seconds` |
| ambience | `res://audio/ambience/` | loops under the music, crossfaded apart |
| jingle | `res://audio/jingles/` | pauses the music, which goes on where it was once the jingle ends |
| effect | `res://audio/effects/` | over everything, four at once |

A Pokémon's cry is its species' (see [Add a Pokémon](Add-a-Pokemon)); one plays at a time.

- **A sound is its file's name** without the extension, in its kind's folder: `pallet_town` finds `music/pallet_town.ogg`, else `.mp3`, else `.wav`. A path inside the folder (`towns/pallet`) or a full path (`res://…`) works too. A name with an extension whose file is not there finds the file of that name in another format (`pickaxe.ogg` finds `pickaxe.mp3`). A file not imported is read as what its bytes hold, whatever its extension. A missing file is reported once and plays nothing. MIDI files do not play.
- **Music:** asking for the music already playing goes on with it, at the volume and pitch asked; coming back to the one fading out brings it back where it was. Music asked for during a jingle starts once the jingle ends.
- **Named sounds** (roles): the `audio` config gives each role a file. The engine plays its roles itself (a cursor, a door, a save…); all are silent until given a name. Add your own roles and play them by name.
- Each kind plays on an audio bus: `Music` (music, jingles), `Effects` (ambience, effects), `Cries`. The engine adds the buses your layout lacks. The options `music_volume`, `effects_volume` and `cries_volume` set their volumes (see [Add an option](Add-an-option)).

## Where things go

| What | Where | Format |
|---|---|---|
| Music | `res://audio/music/` | OGG, WAV or MP3; an OGG tagged `LOOPSTART` and `LOOPLENGTH` (in samples) plays to its loop's end and back to its start, exactly; else set the loop in Godot's import settings |
| Ambience | `res://audio/ambience/` | OGG, WAV or MP3; loops as the music |
| Jingles | `res://audio/jingles/` | OGG, WAV or MP3 |
| Effects | `res://audio/effects/` | OGG, WAV or MP3 |
| The roles, folders, buses, fade | `res://config/audio.json` or `.tres` | `WgAudioConfig` |
| A map's music and ambience | the map's `music`, `ambience` fields | sound names (see [Add a map](Add-a-map)) |

The root folder is the project setting *wildgrass/paths/audio*.

## Steps

1. **Drop the files** in their kind's folder: `res://audio/music/pallet_town.ogg`, `res://audio/effects/cursor.wav`.
2. **Give the map its music.** Select the map's root (`WgMap`) and set `music` to `pallet_town`, `ambience` to `birds`. Each warp, reload or crossing into a linked map plays them; two maps with the same music keep it going. A game loaded plays the music and ambience it was saved with instead.
3. **Name the engine's sounds.** Write `res://config/audio.json`:

   ```json
   {
       "fade_seconds": 1.0,
       "sounds": {
           "cursor": {"kind": "effect", "name": "cursor"},
           "confirm": {"kind": "effect", "name": "confirm"},
           "door": {"kind": "effect", "name": "door", "volume": 80},
           "item": {"kind": "jingle", "name": "item_get"},
           "key_item": {"kind": "jingle", "name": "key_item_get"},
           "heal": {"kind": "jingle", "name": "pokemon_healed"}
       }
   }
   ```

   `volume` and `pitch` are in percent (100). `heal` is a role of the game's own.
4. **Play sounds in messages.** Tags in a message's text:

   | Tag | Plays |
   |---|---|
   | `[jingle=pokemon_healed]` | a jingle; the message waits for its end |
   | `[sound=door]` | an effect |
   | `[cry=pikachu]`, `[cry=pikachu:1]` | a species' cry (of form 1), over any one playing |

5. **Play sounds in code:**

   ```gdscript
   Wildgrass.audio.play_music(&"rival_theme")
   await Wildgrass.audio.jingle(&"pokemon_healed")
   Wildgrass.audio.effect(&"door")
   Wildgrass.audio.cry(&"pikachu")
   Wildgrass.audio.play(&"heal")    # a role of the config
   ```

   In an event, the commands `WgEventSound`, `WgEventFadeSound`, `WgEventMemorizeSound`, `WgEventRestoreSound`, `WgEventStopEffects` and `WgEventBattleMusic` do the same (see [Event commands](Event-commands)).

## The roles the engine plays

| Role | Kind | When |
|---|---|---|
| `cursor`, `confirm`, `cancel` | effect | a screen takes a direction, confirm, cancel |
| `menu` | effect | the pause menu opens |
| `talk` | effect | the first message opens after the action key: a character, a sign, an event |
| `buzzer` | effect | a screen refuses what was asked |
| `bump` | effect | the player walks into something, again every `bump_seconds` while pushing |
| `jump` | effect | a ledge jump starts |
| `door` | effect | a door is used; one that opens ([Connect maps with doors](Connect-maps-with-doors)), as it opens |
| `buy` | effect | something is bought in a shop (see [Open a shop](Open-a-shop)) |
| `pc_on`, `pc_off` | effect | the PC is turned on; the player leaves it (see [Use the PC](Use-the-PC)) |
| `save` | jingle | the game is written |
| `item`, `key_item`, `tm`, `berry` | jingle | an item is received: `key_item` for a pocket that reveals, else `tm` for an item of kind `tech`, else `berry` for a berry (its `data` has `berry`), else `item`; one with no sound named plays `item` |
| `level_up` | jingle | a Pokémon grows a level |
| `evolve`, `evolved` | music | a Pokémon starts evolving or hatching; it has evolved or hatched |
| `egg_move` | effect | an egg hatching rocks (see [Run a day care](Run-a-day-care#eggs-hatching)) |
| `wild_battle`, `wild_victory` | music | a wild battle, won (see [Tune battles](Tune-battles)) |
| `trainer_battle`, `trainer_victory` | music | a trainer's battle, won, when the trainer has none (see [Add a trainer](Add-a-trainer)) |
| `trainer_eye` | music | a trainer that saw the player walks up, when it has no `eye_music`; over the map's music |
| `surf`, `bike`, `acro_bike` | music | while the player surfs or rides, instead of each map's music; with no sound the engine plays, the map's goes on (see [Surf and ride a bike](Surf-and-ride-a-bike)) |
| `hall_of_fame`, `hall_of_fame_sound` | music, effect | the Hall of Fame's music, and the sound as each Pokémon comes on (see [Enter the Hall of Fame](Enter-the-Hall-of-Fame)) |
| `radar_grass`, `radar_shiny` | effect | the Poké Radar makes the grass rustle; a patch of it shines (see [Set up the Poké Radar](Set-up-the-Poke-Radar)) |
| `exclamation` | effect | a trainer sees the player |
| `caught` | jingle | a Pokémon is caught |
| `battle_start`, `send_out`, `ball_open`, `shiny` (a shiny Pokémon comes in), `recall`, `faint`, `stat_rise`, `stat_fall`, `move_effective`, `move_very_effective`, `move_not_very_effective`, `escape`, `experience_gain`, `ball_bounce`, `ball_shake`, `ball_caught`, `ball_break`, `ball_deflect`, `critical_capture` (its ball is thrown), `mega_evolve` | effect | in a battle, as their names say |

Other features name a role you add yourself: the quest banner's `quest_progression` ([Set up a quest](Set-up-a-quest)), the mining game's `mining`, `mining_ping` and the others ([Set up the mining game](Set-up-the-mining-game)), the picture puzzle's `puzzle_step` and the others ([Set up a picture puzzle](Set-up-a-picture-puzzle)), Voltorb Flip's `voltorb_points` and the others ([Set up Voltorb Flip](Set-up-Voltorb-Flip)), the battle's `ability`, poison hurting on the map's `poison` ([Make Pokémon grow](Make-Pokemon-grow#walking-on-the-map)).

## The `audio` config

| Field | Default | Meaning |
|---|---|---|
| `fade_seconds` | `1.0` | a crossfade |
| `bump_seconds` | `0.3` | how often walking into something sounds again |
| `folders` | `{"music": "music", "ambience": "ambience", "jingles": "jingles", "effects": "effects"}` | each kind's folder inside *wildgrass/paths/audio* |
| `buses` | `{"music": "Music", "effects": "Effects", "cries": "Cries"}` | each kind's audio bus |
| `sounds` | every engine role, silent | role → `{"kind", "name", "volume", "pitch"}`; `kind` is `music`, `ambience`, `jingle` or `effect` |

## The sound in code

| Call on `Wildgrass.audio` | Does |
|---|---|
| `play_music(name, volume, pitch)`, `stop_music()`, `fade_music(seconds)` | music; an empty name fades it out |
| `music_name()` | the music asked for |
| `play_ambience(name, volume, pitch)`, `stop_ambience()`, `fade_ambience(seconds)` | ambience |
| `jingle(name, volume, pitch)`, `is_jingle_playing()` | a jingle; `await` it to wait for its end |
| `effect(name, volume, pitch)`, `stop_effects()` | an effect |
| `cry(species, form, volume, force)` | a cry; false if one plays (unless `force`) or there is none |
| `play(role)` | a named sound, as its kind; awaited for a jingle |
| `prepare(role)` | reads the role's sound now (a screen's `_prepare()`, as the game starts): playing it later reads nothing |
| `memorize()`, `restore()` | keeps the music and ambience playing, plays them again; what is kept is saved with the game, and a new game keeps none |
| `play_over(role, name)` | music `name`, else the `role`'s sound, over the music playing: `memorize()` keeps the one under until another music is asked (a trainer's eye music over the map's) |
| `battle_music` | `{"name", "volume", "pitch"}`: the music battles play; empty: the battle config's; saved |
| `battle_won_music` | the same once a battle is won, instead of `wild_victory` and `trainer_victory`; a trainer's own `won_music` comes first; saved |
| `state()`, `restore_state(saved)` | the save's `audio` part: the music and ambience playing (as `memorize()` keeps them), what `memorize()` kept, `battle_music` and `battle_won_music`; restored after the map's, played over it |
| `map_role` | a role whose music plays instead of each map's, as it changes and on each arrival (the ride sets `surf`, `bike`, `acro_bike`); a role with no sound the engine plays changes nothing; empty: the map's again, or on a map keeping the music, the one before the role |
| `play_map_sounds()` | the map's sounds again, as on arrival: the `map_role`'s music if the engine plays it, else the map's, and its ambience; a map naming none keeps the one playing |
| `path_of(kind, name)` | the file a name finds; `kind` is a folder key (`music`, `jingles`…) |
| `load_stream(path)` | a stream from a file, imported or not |

`volume` and `pitch` are 1.0 for normal. Signal `jingle_finished(name)`. A WAV in Microsoft ADPCM is decoded as it loads; Godot reads other WAVs only in PCM or float.

## See also

- [Add a map](Add-a-map): `music`, `keep_music`, `ambience`, `keep_ambience`.
- [Set up the title screen](Set-up-the-title-screen): the title's music.
- [Tune battles](Tune-battles): the battles' music and sounds.
- [Add an option](Add-an-option): the three volume options.
- [Show a message](Show-a-message): every message tag.
- [Studio: import a project](Studio-Import-a-project): a Studio project's sound design becomes the `audio` config.
