# Feature 47 — Animations in battle

A move used in battle plays its animation between "{pokemon} used
{move}!" and its damage. Feature 33 set these animations aside. This
design says what the reference does, what animation files people share,
and how the engine plays them: as files, the norm everywhere, linked to
the moves by a table. The same tool then plays the other battle
animations the engine does not show yet: statuses, stat changes,
weathers, terrains and a few effects. The owner answered its questions on
20/12; their answers are written in.

## What the reference does

### Two systems, one after the other

**Scripted animations.** Code in the reference, not data of a project.
19 files each build one move's animation from small steps: create a
sprite, move it, scale it, tint it, play a sound, wait, run steps in
parallel, dispose the sprite. Each animation is registered under the
move's symbol and a *reason*; only `first_use` is ever used. Each is a
pair: a part on the user and a part on the target, started together;
with several targets, the target part is copied for each. A second
table, by category and type, would give a generic animation to the other
moves; nothing registers one. The 19 moves:

Acid Armor, Acrobatics, Aerial Ace, Air Slash, Aqua Ring, Aqua Tail,
Assurance, Astonish, Avalanche, Karate Chop, Leech Seed, Poison Powder,
Psychic, Recover, Sleep Powder, Stun Spore, Tail Whip, Thunder Wave, Vine
Whip.

Their sheets are in the project's `graphics/animations/`
(`hand-front-left`, `circle_particle`, `Circle-blurry-M-2`…), their
sounds in `audio/se/moves/`.

**RPG Maker's animation files**, for every other move.

The files:

- `Data/Animations.rxdata` holds RPG Maker's animations: 875 slots, 874
  set. Each has a sheet of `graphics/animations/`, a hue, a position, its
  frames and its timings.
- Two tables in `Data/`, by the move's Studio number, give the animation
  played on the user (243 moves, no default) and the one played on the
  target (652 moves, **default 1** for any other).

How it plays:

- The user's animation plays on the user's picture, **then** the target's
  plays on the **first target only**, one after the other. The battle
  waits for both.
- A frame lasts 3 frames of 60: **20 frames a second**.
- A frame shows up to 16 cells. Each cell has:
  - a pattern of the sheet (5 columns of 192 × 192);
  - x and y, halved because the files were drawn for 640 × 480;
  - a zoom (/ 200), an angle, a mirror flag and an opacity;
  - a blending: normal, add or subtract.
- The 16th cell moves the Pokémon's own picture instead (offset, zoom);
  61 animations use it.
- The position puts it above the picture (y − h/8), on it, below it
  (y + h/8), or on the screen at (160, 136).
- When a foe's Pokémon plays it, the animation is reversed: each offset
  is turned through the picture (through the screen's (160, 110) for a
  screen animation). Its name can change that:
  - `R…/` turns the cells too (angle + 180);
  - `M…/` mirrors them;
  - `N…/` never reverses.
- The hue turns the sheet's colours by a shader. 190 of the animations
  that moves use have a hue: 141 sheet and hue pairs.
- Timings fire at a frame. Each can play a sound (volume, pitch), flash
  the picture (colour, frames × 2), flash the screen, or hide the picture
  that long. A timing's condition (hit, missed) is always "hit" in
  battle.

### When it plays

The move's procedure plays it after the accuracy and what follows it,
**before the damage**:

- Not for a status move none of whose statuses or stages can apply.
- Again for each blow after the first of a move that strikes several
  times: two-hit and multi-hit moves, Beat Up, Dragon Darts.
- Not on a two-turn move's first turn.
- It looks for the move's scripted animation first, then the generic one
  (none exist), then the tables by number.
- During it, every bar and the party balls go away. After it, the bars of
  the user and its targets come back.

### Its option

`show_animation` is Studio's `battle_animation` (Studio's options order
names it). It is on by default; its words are Studio's lines 42:8 to
42:11. Off, it cuts:

- the move animations, both systems;
- the weather's animation as the weather starts;
- five fixed RPG Maker animations: flinch (476), Berserk Gene (475), Sand
  Spit (494), snow starting (495), strong winds (566);
- the doll's animated swap before its Pokémon's move (Substitute), which
  is then done at once.

The status sheets, the stat sheets, the terrains' animations, Mega
Evolution and the ball play anyway. **The engine has no such option**
(Q6).

### The other battle animations

| What | Shown |
|---|---|
| Status given | `animations/status/<status>.png`, a sheet of 9 × 8 to 16 × 15 cells played in 1 to 1.2 s, the sound `moves/<status>`, then the looping tint |
| Stat changed | `stat_up` or `stat_down`: 12 × 10 cells of 200 × 200 at zoom 0.75, in 1.5 s, with its sound |
| Weather starting | rain: 120 drops (200 for hard rain), each 1.5 s, the background darkened, the sound `rain_battle`; sun, sandstorm and hail have their own |
| Terrain | each terrain's background animation |
| Flinch, Berserk Gene, Sand Spit, snow, strong winds | the RPG Maker animation of their number |
| Items | the item's banner, no animation (Primal Orbs show the form change) |

### Time

- RPG Maker's animations take their frames / 20 s. For one move of the
  Sample, user's and target's together: 0.25 s at least, 0.75 s the
  median, 1.35 s for nine moves in ten, 3.25 s at most.
- The scripted ones: each camera move waits 0.4 s and its reset 0.3 s
  (the Sample has no 3D camera). Karate Chop takes 1.8 s, Recover about
  1.6 s, Poison Powder 2.2 s.

### What it reads, what it makes

- A scripted animation unpacks its stored steps again at each use and
  makes its sprites (21 for Karate Chop, 20 for Poison Powder), disposed
  at its end.
- RPG Maker's: `Animations.rxdata` (1.2 MB, all 874 animations) is read
  at the first move animation and kept. Each part played makes 16
  sprites, disposed after. Each sheet is kept in the picture cache.
- Rain makes 120 or 200 sprites as it starts.

### What the Sample gives

- Files:
  - `Data/Animations.rxdata` (1.2 MB) and its two tables;
  - 162 files in `graphics/animations/` (14 MB), of which moves use 88
    sheets.
- Of its 728 moves:
  - 615 have a target animation from the table;
  - 37 have only a user's (most user animations are 440, a lunge);
  - **76 are in no table and play animation 1**, a hit on the target, as
    Pound does. They are newer moves: 28 physical, 29 special and 19
    status (Hone Claws, King's Shield, Geomancy, the Z-moves…). The
    appendix lists them.
- Data quirks:
  - moves use 722 distinct animations, none empty;
  - 100 sounds are named, one is missing (`Battle`);
  - one animation has no sheet, only flashes and sounds;
  - a few cells hold blending values outside 0–2 (played as normal).
- `Data/Animations/*.dat` (8 files: `Particles`, `Shiny`, `charge` and
  the ball's) are the animation editor's files. The reference's game
  never reads them (only its export and build tools), so they are not
  imported.
- The 19 scripted animations are not in the project: no import can read
  them.

### Mirage

Mirage has no battle yet, so nothing to keep.

## What people share

The owner's rule: people share animation files, not code. This is what
fan-game makers actually exchange:

1. **The reference's files.** A Studio project's `Animations.rxdata`, its
   two tables, its sheets and its sounds, usually as a whole project. The
   reference's own scripted animations are code and are not shared.
2. **Existing engines' packs**, the largest libraries: a move animation
   project for every generation up to the ninth (thousands of downloads),
   a Gen 3 pack of about 100 animations, and full sets lifted from known
   fan games. Their forms:
   - one data file of all the animations: RPG Maker's model, each cell
     with its own focus (the user, the target, both, or the screen), and
     patterns −1 and −2 standing for the user's and the target's
     pictures;
   - a move-to-animation table;
   - single-animation files, one per animation, exported and imported by
     their editor: the same data encoded as text;
   - always next to the sheets (PNG grids of 192 × 192 cells) and the
     sounds.
3. **Effect sheets alone.** PNG strips or grids of frames, from
   generators, asset stores or pixel-art tools, with no data.
4. **Godot's own.** A scene, `SpriteFrames` or particles, shared as Godot
   files.

## What the engine does today

- Feature 33's decision 2 left them out: "none at first (the reference's
  option 'battle animations off' plays a complete battle). Most of the
  reference's come from RPG Maker's animation files: playing them is a
  feature of its own." The engine plays the reference's battle as with
  the option off.
- The logic writes `WgBattleEvent`s and the screen plays them on its
  clock: `ticked`, sped up by the fast key, stepped by `advance()` in
  tests. No event says that a move plays its animation; "used" is only a
  message.
- `stat` plays its sound only; `status` updates the bar and starts the
  looping tint. Neither shows a sheet. A hit blinks the target and its
  gauge goes down (BTL-055).
- BTL-092 shows the bars "as the reference's with its move animations
  off".

## What the engine will do

### The norm: an animation file

A battle animation is a `WgBattleAnimation` resource: one `.tres` file
next to its sheet. A game maker never makes a scene for it; the engine
plays it. It follows RPG Maker's model, which the reference and existing
engines share, so their files come in without anything rewritten.

- `sheet`: the texture. `cell_size` (192 × 192 by default) cuts it into
  cells, read left to right then down.
- `fps`: frames a second, 20 by default.
- `hue`: degrees by which the sheet's colours turn.
- `anchor`: where `user` and `target` cells stand on a picture: its top
  (y − h/8), its middle or its bottom (y + h/8).
- `reverse`: how it plays when a foe's Pokémon uses it:
  - `turn`: offsets turned through the focus;
  - `turn_cells`: the cells turned too;
  - `mirror`: the cells mirrored as well;
  - `never`: not reversed.
- `frames`: per frame, its cells as numbers: pattern, x, y, zoom x and y,
  angle, mirror, opacity, blending (normal, add, subtract) and focus.
  - The focus is `user`, `target`, `between` (a place on the screen's
    standard layout, carried so that its user and target stand on the
    real ones: a beam from one to the other) or `screen`.
  - Pattern −1 is the user's own picture and −2 the target's: the cell
    moves, zooms or fades the Pokémon itself.
- `timings`: at a frame, a sound (name, volume, pitch) and a flash, of
  the target's picture (colour, seconds), of the screen, or the picture
  hidden that long.

**The simple form.** With no `frames`, it plays each cell of the sheet
in order, one per frame, centred on its `focus` (the target by default).
A PNG strip becomes an animation in the inspector: the sheet, the cell
size, the frame rate, nothing else.

**Playing it.** The screen owns one player. It makes its sprites at the
first animation of the battle (16 for each part that plays at once) and
reuses them for every animation after. Each tick it sets each sprite's
region, place, zoom, angle, mirror, opacity and material, then fires the
timings:

- three shared materials for the blendings, plus one hue material for
  each sheet and hue pair, kept for the battle;
- sounds through the audio service, so the effects' volume applies;
- picture flashes through the tint the screen already draws;
- screen flashes through one overlay.

### The exception: a scene or code

When a file cannot say it, the table can name a `.tscn` instead. Its root
is a `WgBattleAnimationScene` (a `Node2D`) with an `AnimationPlayer`, or
a script of its own:

- The engine places its children `User`, `Target` and `Between` (the
  last at the root's `between`, from 0 at the user to 1 at the target)
  and steps it on the screen's clock.
- Its `user_*` and `target_*` properties (offset, scale, modulate,
  visible, flash) move the real pictures, put back at its end.
- `sound()` and `flash()` work as in a file.

The 19 scripted animations come this way (Q4). It is not the usual way.

### The table

One config, `battle_animations` (`config/battle_animations.tres` or
`.json`, like every config), links each thing to its files.

- `moves`: by move id, `user`, `target` and optional `charge` (a two-turn
  move's first turn; the reference plays none). Each is a path to a
  `.tres` or a `.tscn`, or empty.
- `statuses`: by status. `stats`: `rise` and `fall`. `weathers`,
  `terrains` and `effects` (`flinch`, `berserk_gene`, `sand_spit`,
  `snow`, `strong_winds`): each by its id.

A move with no row plays nothing. There are no fallbacks by category or
type: the reference registers none (Q3). The Studio import fills the
table and a game maker edits it by hand, in the inspector or the JSON.

How a move plays:

- First its user's animation, then its target's, as the reference.
- The target's plays on each target together (Q5). With several
  targets, the user's part plays once.

### The event

A new event kind, `animation`:

- `battler` is the user, `what` the move's id (or the effect's).
- `values` holds `targets` and `part` (`charge` for a first turn).

The logic writes it at the reference's place: after the accuracy and its
effects, before the damage, again for each blow after the first, never
for a status move that has nothing left to apply. The animations always
play (Q6). The logic's events and draws are the same with or without
the screen.

What it changes:

- `_play`'s look-aheads (`_words_at`, `sent_with_words`, `_last_faint`,
  `_experiences`) must step over it.
- Most of the 124 test files reading `.events` look for a kind and need
  nothing. Those that compare a whole list gain one line.

### On the screen

In a new helper, `battle_screen_animation.gd`: `battle_screen.gd` has
968 of its 1000 lines, and the rotation battles' session works in it.

1. When the table names nothing, nothing plays: no wait.
2. Otherwise every bar and the party balls go away (the reference's). The
   player plays the user's part, then the target's on each target, all on
   the screen's `ticked`: the fast key speeds it up, and tests step it
   with `advance()`.
3. At its end the pictures are as before and the bars of the user and its
   targets come back. BTL-092 changes.

When a turn's events arrive, the screen asks for a threaded load of each
animation they name (`ResourceLoader.load_threaded_request`). Each file
is read while the messages before it are written. The resources stay in
a cache for the battle and are dropped when the screen closes.

### No option

The owner chose to have no option: the animations always play (Q6).
Studio's options order still names `battle_animation`; the options skip
it, as any id that no option has. This pull request deletes design 10's
note (design 10 had nothing else left) and design 27's section on it.

### Bringing animations in

Studio stays a module. The engine reads only its own files; each import
writes them into the game's folders and is gone after. Each case of
"what people share" comes in this way:

1. **A Studio project, the reference's files.** The Studio module
   (`studio/studio_animations.gd`) works at the project's import:
   - It writes each animation moves use as
     `animations/battle/<number>_<name>.tres`.
   - It copies the sheets to the game's `graphics/animations/`; the
     sounds come with the project's sounds.
   - It fills `moves` from the two tables.
     - Of the 76 moves the tables don't name, the 57 damaging ones get
       animation 1 as their target's; the 19 status moves get none (Q3).
     - The name's flags become `reverse`, and the position becomes
       `anchor` (or the `screen` focus).
     - The 16th cell becomes a −1 or −2 cell, and the timings become
       `timings`.
   - The same reader takes a lone `Animations.rxdata` with its
     `graphics/animations/` folder (from the editor's Studio menu): an
     animation shared for the reference comes in without the project.
2. **Existing engines' packs**: their data file of all the animations,
   their move table and their single-animation files. Q7.
3. **An effect sheet alone**: the simple form, in the inspector. A tool's
   timing data (frame durations) is not read: the sheet and one frame
   rate.
4. **Godot's own**: a scene, the exception above.

The editor for the full form, a timeline of cells, is Q8.

### How it reads and keeps its resources

| | The reference | The engine |
|---|---|---|
| Opening the battle | nothing | nothing (the screen opens at once) |
| An animation's data | all 874 read at the first one (1.2 MB), kept | its own file, read in the background during the turn's messages, kept for the battle |
| Each play | 16 sprites made per part (scripted: 20–40), disposed after | the battle's sprites, made at its first animation and reused; nothing made per play or per frame |
| Sheets | kept in the picture cache | textures shared by the files, freed with the last one using them |
| Rain | 120–200 sprites | one particles node |
| Closing the battle | the data kept | cache, sprites and materials dropped: nothing left |

### Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `battle_animations` config | empty: no animation | filled by the import | none yet |
| `WgBattleAnimation.fps` | 20 | 20 | — |
| `WgBattleAnimation.cell_size` | 192 × 192 | 192 × 192 | — |
| `WgBattleAnimation.reverse` | `turn` | from the name's flags | — |

## Tests

- **Logic:**
  - the event's place: after the accuracy, before `hp`;
  - none for a status move with nothing to apply;
  - one for each blow after the first;
  - the `charge` part;
  - the same draws and results as before.
- **The player:**
  - each cell's numbers on its sprite: region, place, zoom, angle,
    mirror, opacity, blending;
  - the four focuses (`between` with a double's places), the three
    anchors, each `reverse` and the hue;
  - cells −1 and −2 moving the pictures, then putting them back;
  - each timing;
  - the simple form;
  - the sprites made once for the battle;
  - the cache empty after closing, no leak.
- **The screen:**
  - no row: no wait;
  - a row: it waits the animation's length, the bars go away, then the
    user's and the targets' come back;
  - user then target, the target's on each target;
  - the fast key;
  - a scene in place of a file.
- **Studio:** on small hand-written files: the cells' numbers (halved,
  zoom / 200), the positions, the flags, the hue, the 16th cell, the
  timings, the table's default, and the 57/19 rule.
- Mutation as always.
- **Sample:**
  - a judge `animations`: the `.gd` writes each move's table row and, for
    each file, its sheet, frames, cells and timings; the `.py` reads
    `Animations.rxdata` and the tables and compares. It must say
    "disagreeing: 0".
  - `play.gd` counts frames, and its battles now play their animations:
    its expected counts are updated in the Sample branch of pull request 2.
  - `smooth` on a battle with Surf (33 frames).

## Pull requests

1. **Engine:** `WgBattleAnimation` and its player, the
   `WgBattleAnimationScene` exception, the `battle_animations` config
   (`moves`), the `animation` event, the screen's helper, and the
   threaded load and cache. Spec (BTL-092 and new requirements) and a
   wiki page, "Battle animations". It touches `battle_screen.gd` only to
   call the helper, so the coordinator orders it with the rotation
   battles.
2. **Studio:** the reference's move animations and the table, with the
   sheets copied and the lone-file import. The Sample branch, its
   `animations` judge and `play.gd`'s counts.
3. **Engine:** statuses and stat changes (the `status` and `stat` events
   play the table's `statuses` and `stats`), the effects' `animation`
   events, weathers and terrains.
4. **Studio:** the status and stat sheets as simple-form files, the five
   fixed animations, and the weathers' and terrains' animations rebuilt
   as scenes (rain as one particles node).
5. **Existing engines' packs** (if Q7 says so).
6. **Studio:** the 19 scripted animations, rebuilt identical as scenes
   from the project's sheets and sounds, last (Q4).

## Questions

**Q1 — The format. Chosen by the owner, 20/12:** the norm is an
animation file, a texture sheet animated cell by cell as the reference's
(pattern, place, zoom, angle, opacity, blending, sound, flash), played by
the engine with no scene to make. A file shared for the reference comes
in without anything rewritten. A Godot scene or code stays possible for
an animation apart (the 19), but it is not the usual way. In the owner's
words: as simple as possible for game makers; people share animation
files, not code; every engine works that way.

**Q2 — The link. Chosen by the owner, 20/12:** a table, as the
reference's: for each move, the user's animation and the target's. The
Studio import fills it; a game maker edits it by hand.

**Q3 — The moves without an animation. Chosen by the owner, 20/12:** the
generic hit (animation 1) only for the 57 damaging moves that no table
names, nothing for the 19 status moves. The appendix lists the 76 so the
owner can look for animations for them.

**Q4 — The 19 scripted animations. Chosen by the owner, 20/12:** rebuilt
identical, in the last pull request.

**Q5 — Several targets. Chosen by the owner, 20/12:** the animation
plays on each target.

**Q6 — An option. Chosen by the owner, 20/12:** none. The animations
always play. The status and stat sheets come all the same (pull requests
3 and 4).

**Q7 — Existing engines' packs.** The largest shared libraries are
existing engines' packs: their one data file of all the animations,
their move table and their single-animation files. They are RPG Maker's
model too, with a focus per cell and the −1 and −2 patterns, which the
engine's format already has.

- (a) An import tool reads them in a module of its own, removable like
  Studio, after pull request 2. The Ruby data reader now in `studio/`
  moves to a shared place, since it reads nothing of Studio's.
- (b) Not now: their makers convert them by hand.

**Recommended: (a)**, so that what people share comes in as the owner
asked.

**Q8 — An editor for the full form.** Godot's inspector shows a file's
frames as numbers.

- (a) No editor of the engine's now: full animations come from imports,
  hand-made ones use the simple form or a scene; a cell editor (a
  timeline in Godot's editor) can be its own feature later.
- (b) A cell editor in this feature.

**Recommended: (a)**, the simplest for game makers today; it can be
asked for later.

## Not here

- The doll's animated swap before its Pokémon's move: the engine swaps
  the picture at once.
- Contests' move animations (the reference uses the same files): with
  contests.
- A 3D camera.

## Appendix: the 76 moves no table names

The 57 damaging ones get the generic hit, the 19 status ones none (Q3).
Names in English and French, as the Sample's texts.

| Number | Id | Category | English | French |
|---|---|---|---|---|
| 500 | `stored_power` | special | Stored Power | Force Ajoutée |
| 559 | `fusion_bolt` | physical | Fusion Bolt | Éclair Croix |
| 622 | `breakneck_blitz` | physical | Breakneck Blitz | Turbo-Charge Bulldozer |
| 623 | `breakneck_blitz2` | special | Breakneck Blitz | Turbo-Charge Bulldozer |
| 624 | `all_out_pummeling` | physical | All-Out Pummeling | Combo Hyper-Furie |
| 625 | `all_out_pummeling2` | special | All-Out Pummeling | Combo Hyper-Furie |
| 626 | `supersonic_skystrike` | physical | Supersonic Skystrike | Piqué Supersonique |
| 627 | `supersonic_skystrike2` | special | Supersonic Skystrike | Piqué Supersonique |
| 628 | `acid_downpour` | physical | Acid Downpour | Déluge Causti-Toxique |
| 629 | `acid_downpour2` | special | Acid Downpour | Déluge Causti-Toxique |
| 630 | `tectonic_rage` | physical | Tectonic Rage | Éruption Géo-Sismique |
| 631 | `tectonic_rage2` | special | Tectonic Rage | Éruption Géo-Sismique |
| 632 | `continental_crush` | physical | Continental Crush | Apocalypse Gigalithique |
| 633 | `continental_crush2` | special | Continental Crush | Apocalypse Gigalithique |
| 634 | `savage_spin_out` | physical | Savage Spin-Out | Cocon Fatal |
| 635 | `savage_spin_out2` | special | Savage Spin-Out | Cocon Fatal |
| 636 | `never_ending_nightmare` | physical | Never-Ending Nightmare | Appel des Ombres Éternelles |
| 637 | `never_ending_nightmare2` | special | Never-Ending Nightmare | Appel des Ombres Éternelles |
| 638 | `corkscrew_crash` | physical | Corkscrew Crash | Vrille Maximum |
| 639 | `corkscrew_crash2` | special | Corkscrew Crash | Vrille Maximum |
| 640 | `inferno_overdrive` | physical | Inferno Overdrive | Pyro-Explosion Cataclysmique |
| 641 | `inferno_overdrive2` | special | Inferno Overdrive | Pyro-Explosion Cataclysmique |
| 642 | `hydro_vortex` | physical | Hydro Vortex | Super Tourbillon Abyssal |
| 643 | `hydro_vortex2` | special | Hydro Vortex | Super Tourbillon Abyssal |
| 644 | `bloom_doom` | physical | Bloom Doom | Pétalexplosion Éblouissante |
| 645 | `bloom_doom2` | special | Bloom Doom | Pétalexplosion Éblouissante |
| 646 | `gigavolt_havoc` | physical | Gigavolt Havoc | Fulguro-Lance Gigavolt |
| 647 | `gigavolt_havoc2` | special | Gigavolt Havoc | Fulguro-Lance Gigavolt |
| 648 | `shattered_psyche` | physical | Shattered Psyche | Psycho-Pulvérisation EX |
| 649 | `shattered_psyche2` | special | Shattered Psyche | Psycho-Pulvérisation EX |
| 650 | `subzero_slammer` | physical | Subzero Slammer | Laser Cryogénique |
| 651 | `subzero_slammer2` | special | Subzero Slammer | Laser Cryogénique |
| 652 | `devastating_drake` | physical | Devastating Drake | Chaos Draconique |
| 653 | `devastating_drake2` | special | Devastating Drake | Chaos Draconique |
| 654 | `black_hole_eclipse` | physical | Black Hole Eclipse | Trou Noir des Ombres |
| 655 | `black_hole_eclipse2` | special | Black Hole Eclipse | Trou Noir des Ombres |
| 656 | `twinkle_tackle` | physical | Twinkle Tackle | Impact Choupinova |
| 657 | `twinkle_tackle2` | special | Twinkle Tackle | Impact Choupinova |
| 658 | `catastropika` | physical | Catastropika | Pikachute Foudroyante |
| 695 | `sinister_arrow_raid` | physical | Sinister Arrow Raid | Fureur des Plumes Spectrales |
| 696 | `malicious_moonsault` | physical | Malicious Moonsault | Dark Body Press |
| 697 | `oceanic_operetta` | special | Oceanic Operetta | Symphonie des Ondines |
| 698 | `guardian_of_alola` | special | Guardian of Alola | Colère du Gardien d’Alola |
| 699 | `soul_stealing_7_star_strike` | physical | Soul-Stealing 7-Star Strike | Fauche-Âme des Sept Étoiles |
| 700 | `stoked_sparksurfer` | special | Stoked Sparksurfer | Électro-Surf Survolté |
| 701 | `pulverizing_pancake` | physical | Pulverizing Pancake | Gare au Ronflex |
| 703 | `genesis_supernova` | special | Genesis Supernova | Supernova Originelle |
| 719 | `s10_000_000_volt_thunderbolt` | special | 10,000,000 Volt Thunderbolt | Giga-Tonnerre |
| 720 | `mind_blown` | special | Mind Blown | Caboche-Kaboum |
| 721 | `plasma_fists` | physical | Plasma Fists | Plasma Punch |
| 722 | `photon_geyser` | special | Photon Geyser | Photo-Geyser |
| 723 | `light_that_burns_the_sky` | special | Light That Burns the Sky | Apocalypsis Luminis |
| 724 | `searing_sunraze_smash` | physical | Searing Sunraze Smash | Hélio-Choc Dévastateur |
| 725 | `menacing_moonraze_maelstrom` | special | Menacing Moonraze Maelstrom | Rayons Séléno-Explosifs |
| 726 | `let_s_snuggle_forever` | physical | Let’s Snuggle Forever | Patati-Patattrape |
| 727 | `splintered_stormshards` | physical | Splintered Stormshards | Hurlement des Roches-Lames |
| 728 | `clangorous_soulblaze` | special | Clangorous Soulblaze | Dracacophonie Flamboyante |
| 468 | `hone_claws` | status | Hone Claws | Aiguisage |
| 561 | `mat_block` | status | Mat Block | Tatamigaeshi |
| 563 | `rototiller` | status | Rototiller | Fertilisation |
| 578 | `crafty_shield` | status | Crafty Shield | Vigilance |
| 579 | `flower_shield` | status | Flower Shield | Garde Florale |
| 588 | `king_s_shield` | status | King’s Shield | Bouclier Royal |
| 596 | `spiky_shield` | status | Spiky Shield | Pico-Défense |
| 601 | `geomancy` | status | Geomancy | Géo-Contrôle |
| 602 | `magnetic_flux` | status | Magnetic Flux | Magné-Contrôle |
| 607 | `hold_hands` | status | Hold Hands | Mains Jointes |
| 608 | `baby_doll_eyes` | status | Baby-Doll Eyes | Regard Touchant |
| 661 | `baneful_bunker` | status | Baneful Bunker | Blockhaus |
| 666 | `floral_healing` | status | Floral Healing | Soin Floral |
| 673 | `laser_focus` | status | Laser Focus | Affilage |
| 674 | `gear_up` | status | Gear Up | Engrenage |
| 685 | `purify` | status | Purify | Purification |
| 689 | `instruct` | status | Instruct | Sommation |
| 702 | `extreme_evoboost` | status | Extreme Evoboost | Neuf pour Un |
| 715 | `tearful_look` | status | Tearful Look | Larme à l’Œil |
