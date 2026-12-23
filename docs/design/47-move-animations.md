# Feature 47 — Animations in battle

A move used in battle plays its animation between "{pokemon} used
{move}!" and its damage. Feature 33 set these animations aside. This
design says what the reference does and how the engine plays them, as
Studio does: a game maker drops an animation sheet into the animations
folder, names it in a table, and it plays. The same tool then plays the other battle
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
  screen animation: the reference's (160, 36) less its offset put it 48
  pixels over the player's picture, a fault not kept). Its name can change that:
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
| Status given | `animations/status/<status>.png`, a sheet of 9 × 8 to 18 × 17 cells played in 1 to 2 s (confusion's 2 s, at zoom 0.5), the sound `moves/<status>`, then the looping tint |
| Stat changed | `stat_up` or `stat_down`: 12 × 10 cells of 200 × 200 at zoom 0.75, in 1.5 s, with its sound |
| A shiny coming in | `shiny`: 12 × 10 cells of 150 × 150 in 1.5 s, centred at (−5, −20) from its foot, with its sound; the battle goes on (BTL-241) |
| Weather starting | rain: 120 drops (200 for hard rain), each 1.5 s, the sound `rain_battle` (the background darkened only in 3D); sun, sandstorm and hail have their own |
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
  - **76 are not in the target's table and play animation 1**, a hit on
    the target, as Pound does; 20 of them have a user's animation. They
    are newer moves: 28 physical, 29 special and 19 status (Hone Claws,
    King's Shield, Geomancy, the Z-moves…). The appendix lists them.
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

Fan-game makers share animation sheets (PNG, with their sounds), and
data files of RPG Maker's model that existing engines read. As Studio,
the engine takes a sheet as it is: dropped in the folder, named in the
table.

## What the engine does (pull request 1)

Pull request 1 built the core; the spec states it (BTL-220 to BTL-226,
and BTL-092 for the bars) and the wiki page "Animate moves in battle"
shows how to use it:

- `WgBattleAnimation`, a sheet read as one (`from_sheet()`, 192 × 192
  cells, 20 a second, up to its last cell drawn) or a full form: cells
  with their four focuses, three anchors, four reverse modes, hue,
  blending, the −1 and −2 picture cells, and timings;
- `WgBattleAnimationScene`, the exception, played on the screen's clock;
- the `battle_animations` config with its `moves` rows (`user`,
  `target`, `charge`, `sound`);
- the `animation` event, written by the procedures after the accuracy,
  again before each later blow, never for a status move with nothing to
  apply, `charge` on a two-turn move's first turn;
- the screen's helper `battle_screen_animation.gd` and its player
  `battle_animation_player.gd`: the files loaded on a thread as the
  turn's events arrive, kept for the battle, the bars gone meanwhile.

## What the Studio import does (pull request 2)

`studio/studio_animations.gd`, run by `import_data.gd`, writes the
`moves` rows from the two tables and a full form for each animation a
move plays, `graphics/animations/<number>_<name>.tres` (`_user` for a
user's part), its sheet and sounds copied (STU-209, STU-210, and the
wiki pages "Studio: import a project" and "Animate moves in battle"). A
screen animation moving the picture (3 animations, the generic hit
among them) puts it at a point of the screen: the import keeps the reference's
offsets, and the engine reads them (pull request 3).
The engine gained `WgBattleAnimation.columns` (the reference's sheets
have 5 cells across whatever their width), the screen's turning point
(160, 110), and a part played on several targets draws its screen cells
and plays its sounds and screen flashes once. The Sample's judge
`animations` compares every row and file with the reference's data.

## What the engine does for the other tables (pull request 3)

The spec states it (BTL-232 to BTL-235, BTL-225 and BTL-226 changed) and
the wiki page "Animate moves in battle" shows it:

- the `battle_animations` config's `statuses`, `stats`, `weathers`,
  `terrains` and `effects`, a file by id, `<id>_back` for the player's
  side; `battle_animate.gd` writes the `animation` event with its
  `table`, where the reference plays it (statuses given and each turn,
  each stat changed once, weathers at start and each turn's end, terrains
  at start, flinch, the strong winds on the first fighting);
- a row plays as drawn on its Pokémon, a weather's or terrain's sheet at
  the screen's point, the bars left alone;
- a sheet's cells at zoom 0.5, as the imported ones;
- a screen cell moving a picture on a single target, not turned, puts
  its foot at (160, 160) and its offset, the reference's point (the
  generic hit's move of 14 pixels and its shake of 8); turned, or on
  several targets, each picture moves from where it stands as that point
  moves from its first, leaving out the reference's 88-pixel jump up and
  its targets piled on one point (two reports to the reference).

Left for later: Sand Spit (the key is read, the engine lacks the
mechanics; Berserk Gene plays its own since HLD-129); a stage set rather than changed
(Psych Up, Topsy-Turvy, the swaps) plays nothing, as the engine writes no
change for it.

## What pull request 4 does

The spec states it (BTL-236, STU-211 to STU-213; BTL-234, BTL-235 and
STU-210 changed):

- the engine: `FOOT`, a form's cells standing on the picture's bottom;
  an effect's row turned for a foe as its form says (the reference
  reverses its RPG Maker animations on a foe); a terrain's picture as its
  veil, under the Pokémon, fading in and out over 0.3 seconds without the
  battle waiting, `none` played as the terrain ends;
- Studio: the status and stat sheets as forms on the foot, each cell in
  turn but the last over the reference's seconds (cell
  floor(p × (cells − 1))), blank cells kept, as the battle waits that
  long; toxic plays poison's, the harsh sun the sun's; the five fixed
  RPG Maker animations as `effects`, a cell whose pattern lies past its
  sheet left out (402 junk cells in 168 of the Sample's files, all at a
  multiple of 256; the reference draws nothing there); rain, heavy rain,
  sun, sandstorm and hail as scenes of one sprite per drop, ray, hexagon,
  grain or stone, keyed as the reference moves them, their random places
  from a fixed seed so a reimport writes the same files (not a particles
  node: the reference's paths are kept), the tone a rect over them; the
  terrains' pictures copied as their veils.

Not as the reference, or not checked:

- The status's sound: the reference sends `moves/<status>` without
  `Audio/SE/`, as its scripted move animations do (Poison Powder's
  `moves/poison-powder`); whether it sounds there is not checked. The
  import plays it.
- The status tint: a linear triangle in the reference (2 s up, 2 s
  down); the engine's is a cosine (BTL-107), left as it is.
- Not checked in the reference running: whether rain and hail draw over
  the Pokémon (no z, no sort: the scenes draw them over), the angle's
  sign of the sun's rays (taken as the RPG Maker cells'), the stat
  sheet's origin.
- Hail's sound `hail_battle` is not in the Sample: reported, the scene
  silent.

## What is left

### The table

One config, `battle_animations` (`config/battle_animations.tres` or
`.json`, like every config), links each thing to its files.

- `moves`: done (pull requests 1 and 2).
- `statuses`, `stats`, `weathers`, `terrains` and `effects`: done
  (pull requests 3 and 4).

A move with no row plays the default of its type and category, else of
its category, that the config's `defaults` name; with none, nothing
(BTL-240). The Studio import fills the table and a game maker edits it by
hand, in the inspector or the JSON.

How a move plays:

- First its user's animation, then its target's, as the reference.
- The target's plays on each target together (Q5). With several
  targets, the user's part plays once.

### Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `battle_animations` config | empty: no animation | filled by the import | none yet |
| A sheet's cells | 192 × 192, 20 a second | the same | — |
| `WgBattleAnimation.fps` | 20 | 20 | — |
| `WgBattleAnimation.cell_size` | 192 × 192 | 192 × 192 | — |
| `WgBattleAnimation.reverse` | `turn` | from the name's flags | — |

## Tests

- Engine and Studio: on small hand-written files, as pull requests 1
  and 2 did; mutation as always.
- Sample: the judge `animations` (pull request 2) extended to the
  statuses, stats, weathers and terrains; `play.gd`'s counts and
  `smooth` again once they play.

## Pull requests

1. **Done.** **Engine:** sheets and `WgBattleAnimation` with their player, the
   `WgBattleAnimationScene` exception, the `battle_animations` config
   (`moves`), the `animation` event, the screen's helper, and the
   threaded load and cache. Spec (BTL-092 and new requirements) and a
   wiki page, "Battle animations". It touches `battle_screen.gd` only to
   call the helper; if a piece of it must move out to make room, it moves
   in this pull request.
2. **Done.** **Studio:** the reference's move animations and the table,
   with the sheets copied. The Sample branch, its `animations` judge and
   `play.gd`'s counts.
3. **Done.** **Engine:** statuses and stat changes (the `status` and `stat` events
   play the table's `statuses` and `stats`), the effects' `animation`
   events, weathers and terrains.
4. **Done.** **Studio:** the status and stat sheets as full forms, the five
   fixed animations, and the weathers' and terrains' animations rebuilt
   as scenes.
5. **Studio:** the 19 scripted animations, rebuilt identical as scenes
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
owner can look for animations for them. **Completed 22/12:** a default by
type and category (BTL-240): the import writes the generic hit as the
`physical` and `special` defaults instead of 57 rows (STU-209; Stored
Power and Fusion Bolt, which have a user's part, keep theirs), and a game
names better ones by type through its extras (STU-395).

**Q4 — The 19 scripted animations. Chosen by the owner, 20/12:** rebuilt
identical, in the last pull request.

**Q5 — Several targets. Chosen by the owner, 20/12:** the animation
plays on each target.

**Q6 — An option. Chosen by the owner, 20/12:** none. The animations
always play. The status and stat sheets come all the same (pull requests
3 and 4).

**Q7 — Other engines' packs. Chosen by the owner, 20/12:** no import of
other engines' packs. The gesture is Studio's: drop a sheet into the
animations folder, name it in the table, and it plays. The engine cuts a
sheet by the reference's rule (192 × 192 cells); the full form stays what
the Studio import writes; a scene stays possible for an animation apart.

**Q8 — An editor. Chosen by the owner, 20/12:** none now.

## Not here

- The doll's animated swap before its Pokémon's move: the engine swaps
  the picture at once.
- Contests' move animations (the reference uses the same files): with
  contests.
- A 3D camera.

## Appendix: the 76 moves the target's table leaves out

The 57 damaging ones get the default of their type and category (the
generic hit as imported), the 19 status ones none (Q3);
20 of them (Stored Power, Fusion Bolt and 18 of the status moves) have a
user's animation all the same.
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
