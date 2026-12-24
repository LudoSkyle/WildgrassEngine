This page covers the animations in battle: a move's, a status's, a stat's, a weather's, a terrain's. Drop a sheet in a folder, name it in the `battle_animations` table, or use one of the two richer forms, a `WgBattleAnimation` resource and a scene.

> **Example:** you drew `ember.png`, a strip of flames in 192×192 cells. Drop it in `res://graphics/animations/`, add `"ember": {"target": "ember.png"}` to `res://config/battle_animations.json`, and every Ember plays it on its target.

## Principle

- A move plays its animation as its user's move goes through: after the accuracy, before the damage. A move that strikes several times plays it again before each blow; a two-turn move can play a `charge` animation on its first turn. So can Bide while it stores energy, and Future Sight and Doom Desire as they are foreseen: their own animation plays with the blow. A move that does nothing but fail plays none.
- The **`battle_animations` config** (`WgBattleAnimationsConfig`) is the table: by move id, the file played on the user, then the one played on each target at once.
- A move the table does not name plays the **default** of its type and category, if you set one ([below](#defaults-the-moves-the-table-does-not-name)); with none, it plays nothing, and the battle does not wait for it. A file that is missing plays nothing either, and is reported once in the log.
- The animations play on the battle screen's clock: the fast key speeds them up. Every bar goes during an animation; the bars of its user and targets come back after it.
- There is no option to turn them off.

## Where things go

| What | Where | Format |
|---|---|---|
| The table | `res://config/battle_animations.json` or `.tres` | `WgBattleAnimationsConfig` |
| A sheet | `res://graphics/animations/<name>.png` | cells of 192×192, left to right then down |
| A full form | `res://graphics/animations/<name>.tres` | `WgBattleAnimation` |
| A scene | `res://graphics/animations/<name>.tscn` | a scene whose root is a `WgBattleAnimationScene` |
| A sound | the `audio` config's effects | see [Play music and sounds](Play-music-and-sounds) |

## Steps

1. **Draw a sheet.** Cut it in 192×192 cells, left to right then down. It plays at 20 cells a second, up to its last cell that is not empty, centred on the Pokémon it plays on, each cell drawn at half its size (96×96 on the 320×240 screen), as the reference draws its animations.
2. **Drop it** in `res://graphics/animations/`.
3. **Name it in the table**, `res://config/battle_animations.json`:

   ```json
   {
   	"moves": {
   		"tackle": {"target": "hit.png", "sound": "tackle"},
   		"swords_dance": {"user": "swords.png"},
   		"fly": {"charge": "fly_up.png", "target": "fly_hit.png"}
   	}
   }
   ```

   An unknown key in a row is reported in the log, channel `config`.

## The table's keys

| Key | What it plays |
|---|---|
| `user` | on the move's user, first |
| `target` | then on each target, all at once |
| `charge` | on the user, on a two-turn move's first turn (Fly, Skull Bash…), Bide's turns storing, Future Sight and Doom Desire as foreseen |
| `sound` | an effect of the `audio` config, as the animation starts |

## Defaults: the moves the table does not name

A new move needs no row: give each type and category an animation once, in the table's `defaults`.

```json
{
	"moves": {
		"splash": {}
	},
	"defaults": {
		"fire_special": {"target": "flame.png", "sound": "burn"},
		"fire_physical": {"target": "fire_punch.png"},
		"physical": {"target": "hit.png"},
		"special": {"target": "beam.png"},
		"status": {"user": "glow.png"}
	}
}
```

- The name is `<type>_<category>`, the move's own in its data; with none, `<category>` alone: `physical`, `special` or `status`. A row has the keys of a move's row.
- The first row found plays whole: nothing in it is filled from another. The same goes for a move's own row, so one that names only a `user` part gets no default target, and an empty row (`{}`) keeps a move silent.
- A status move never plays a hit: only a default ending with `status` reaches it.

## Statuses, stats, weathers, terrains, effects

The same table has five more lists, each naming a file by its id:

```json
{
	"statuses": {"poison": "poison.png", "sleep": "sleep.png", "sleep_back": "sleep_back.png"},
	"stats": {"rise": "stat_up.png", "fall": "stat_down.png"},
	"weathers": {"rain": "rain.tscn", "sandstorm": "sandstorm.png"},
	"terrains": {"grassy_terrain": "grassy.png"},
	"effects": {"flinch": "flinch.tres", "strong_winds": "winds.tres", "shiny": "sparkles.png"}
}
```

| List | Ids | Plays |
|---|---|---|
| `statuses` | `poison`, `toxic`, `burn`, `paralysis`, `sleep`, `freeze`, `confusion`, `attract` | on the Pokémon as it gets it, before its words; each turn too as it suffers it: poison and burn between their words and their damage, paralysis when it stops its holder, sleep and freeze while they last, confusion but on its last turn |
| `stats` | `rise`, `fall` | on the Pokémon once a stat of it changes, whatever its stages, after the stat's sound |
| `weathers` | `rain`, `sunny`, `sandstorm`, `hail`, `snow`, `fog`, `hardsun`, `hardrain`, `strong_winds` | as it starts, and at each turn's end while it lasts (the strong winds' and the snow's turns: `effects`) |
| `terrains` | `electric_terrain`, `grassy_terrain`, `misty_terrain`, `psychic_terrain`; `none` | as it starts; `none` as it ends (not when another takes its place) |
| `effects` | `flinch`, `strong_winds`, `snow`, `shiny` | before "flinched"; at each turn's end while the strong winds blow or it snows, on the first Pokémon fighting; on a shiny Pokémon as it comes in |

- A row plays as drawn, never turned for a foe's, but an effect's: an RPG Maker animation, turned as its form says. For the player's side, `<id>_back` plays instead when named (the reference's sleep has a sheet for each side).
- A weather or a terrain plays on no Pokémon: a sheet stands at the screen's point (160, 136).
- A terrain's picture (`.png`) is a veil instead: drawn from the screen's top left, over the background and under the Pokémon, it fades in over 0.3 seconds while the battle goes on, stays, and fades out at `none`. Another terrain's veil takes its place at once. Give it the colour and the strength you want in its own alpha (the reference's are one flat colour, about half see-through).
- A full form anchored at `FOOT` stands each cell's bottom on the Pokémon's picture's bottom, its offset from there: the status and stat sheets' anchor.
- The sparkles of a `shiny` play with the `shiny` sound ([Play music and sounds](Play-music-and-sounds)): with the cry of a wild Pokémon sliding in, 0.3 seconds after it for one out of its ball. The battle goes on meanwhile, so they never touch the Pokémon's picture: a cell, a timing or a scene's property that would move, flash or hide it is left out. They end early if it leaves the field.
- The bars stay as they are. A status's animation does not play behind a doll (Substitute), and nothing plays for a Pokémon out of reach (Fly, Dig).
- A value that is not a file name is reported and left out. `effects` also reads `berserk_gene`, played on the holder of a Berserk Gene as it is confused, and `sand_spit`, played on the holder of Sand Spit once its sandstorm has started.

## A full form: `WgBattleAnimation`

A sheet alone is read as a `WgBattleAnimation` (`WgBattleAnimation.from_sheet()`). Save one as a `.tres` to do more:

| Field | What |
|---|---|
| `sheet`, `cell_size`, `fps` | the sheet, its cells, its frames a second |
| `columns` | its cells across; 0 (the default): as many as its width holds |
| `hue` | degrees its colours turn |
| `anchor` | where a cell on a Pokémon stands: `TOP`, `MIDDLE` or `BOTTOM` of its picture, or its bottom on the picture's (`FOOT`) |
| `reverse` | for a foe's move: `TURN` (offsets turned; a `SCREEN` cell's point turned through (160, 110)), `TURN_CELLS` (cells turned too), `MIRROR` (mirrored), `NEVER` |
| `frames` | each frame's cells, `WgBattleAnimation.CELL_FIELDS` numbers each: pattern, x, y, zoom across and down, angle, mirror, opacity, blending, focus |
| `timings` | at a `frame`: a `sound` (with `volume` and `pitch`), a `flash` of the `picture` or the `screen` (its `color`, fading in `seconds`), or `hide` the picture that long |

A cell's focus is `USER`, `TARGET`, `SCREEN`, or `BETWEEN` (a place on the line from the user to the target). A cell whose pattern is `WgBattleAnimation.USER_PICTURE` or `WgBattleAnimation.TARGET_PICTURE` moves, zooms or fades that Pokémon's own picture; it is put back at the end. Of the `SCREEN` focus, on a single target and not turned, it puts the picture's foot at a point of the screen, (160, 160) and its offset, as the reference; for a foe's move or on several targets, each picture moves from where it stands as that point moves from its first.

## A scene: `WgBattleAnimationScene`

For an animation apart, make a scene whose root is a `WgBattleAnimationScene` with an `AnimationPlayer`:

- It plays its `foe` animation for a foe's move if it has one, else `player`, else its first, on the screen's clock.
- Its `User`, `Target` and `Between` nodes, if any, are placed on the Pokémon.
- Animate its `user_offset`, `user_scale`, `user_modulate`, `user_visible`, `user_flash` (and the `target_` ones) to move the pictures.
- Call `sound()` and `flash()` from a method track.

## From Studio

Studio's import writes the table and a full form for each animation a move plays, from the reference's RPG Maker animations, beside its sheet: `res://graphics/animations/001_ecras_face.tres`, its user's parts as `<number>_<name>_user.tres`. A damaging move its tables leave out plays animation 1, the generic hit, written as the `physical` and `special` `defaults`; a status move, nothing. A move its tables name with nothing to play has an empty row. It writes the other tables too: the reference's status and stat sheets as forms anchored at `FOOT`, its weathers' animations as scenes (rain's drops, the sun's rays and hexagons, the sandstorm's grains, hail's stones, the screen's tone), its terrains' pictures as their veils, and the RPG Maker animations it plays for a flinch, the strong winds, Berserk Gene, Sand Spit and snow as `effects`. Imported again, it adds the rows the tables lack and keeps the rows you changed; to keep your own through a fresh import, name them in `res://studio/extras/extras.json`, under `configs`, `battle_animations` ([Studio: import a project](Studio-Import-a-project)).

## Tips

- The pictures are the ones the battle screen shows: a full form's offsets are in screen pixels, 320×240.
- A sheet named for both `user` and `target` is centred on each.
- See [Tune battles](Tune-battles) for the rest of the battle screen.
