# Feature 24 — The introduction

Status: done: step 1 (the start, the player's look, money, the battles'
music), step 2 (the naming screen).

A new game of a Studio project starts where Studio's does, and plays its
introduction: the sample's professor shows the team, asks the player to
choose a boy or a girl, then a name, gives some money and sends the player
on the boat to the Hub (`map002`, its event 1). Today the sample starts at
the Hub's boat, as if the introduction had been played: the player keeps
the sample's own sheet, its name and money are the engine's defaults.

## The start

| Studio | The engine |
|---|---|
| `System.rxdata`'s `start_map_id`, `start_x`, `start_y` | the title config's `start_map`, `start_cell` (feature 11), written by the maps' importer into `config/title.json` (its other fields kept, a start point dropped), as it writes the maps' numbers; the player faces down, as RPG Maker's |

The sample's own start (the Hub's boat) goes: its new game starts on
`map002`.

## The player's look

**The engine's**, for any game:

| Word | Does |
|---|---|
| `Wildgrass.player_look` | the player's sheets: `set_look()` a `WgPlayerLook` (a resource), a sheet for each state it knows (`walk`, `run`; none for running: its walk's), for a boy and a girl; the player shows the one of its state (running only while it runs: stopped, it stands as it walks, where the reference left it in its running stance) and of `Wildgrass.trainer.girl`, again whenever either changes, once every walker has moved; none: its own sheet; kept by the save (`look`), a new game shows its own |
| `WgEventPlayerGraphic` | RPG Maker's *Change Actor Graphic* on the player (actor 1): the player shows that sheet (none: nothing) until a look is set, or, with a look, until its state changes, as the reference's |

**Studio's**:

| Studio | Words |
|---|---|
| command 322 on actor 1 | `WgEventPlayerGraphic`, the sheet from `graphics/characters/` (copied with the maps' sheets, one missing reported: the sample's `hero_01_ethan` and `hero_01_lyra` are); another actor reported |
| `$game_player.set_appearance_set(base)` | a `WgPlayerLook` of `<base>_m_walk`, `<base>_m_run`, `<base>_f_walk`, `<base>_f_run` (the reference's names; the other states' sheets, cycling, surfing, fishing…, wait for their features) |
| `$trainer.define_gender(girl)`, `set_gender` | `Wildgrass.trainer.girl`, through Studio's gender switch (switch 1), which the Studio layer makes a held flag of the trainer's gender (feature 7): setting the switch any other way changes the gender too |
| `$trainer.name = …` | the name of the one played (`game_trainer` in Studio's words) |

## Money and the battles' music

| RPG Maker | The engine |
|---|---|
| 125 *Change Gold* (a value or a variable, added or taken) | `WgEventChangeMoney`, on the bag's money |
| 132 *Change Battle BGM* | `WgEventBattleMusic`: the music battles will play, its file copied as music, kept by the save (`audio`: `Wildgrass.audio.battle_music`), nothing plays it yet |

## Naming the player

RPG Maker's *Name Input Processing* (303: actor 1, at most n letters):
`WgEventNameInput`, the engine's naming screen, `WgNamingScreen`
(`naming`), as the reference's: the map behind, blurred; a window with
the player's sheet (its first cell), a phrase (`wg.naming.player`: "What
is your name?", Studio's 43:0, as the reference asks the player; a game
opening it itself: `wg.naming.phrase`, "How would you name {name}?"), the name so far in as many slots as it may have
letters, the next one blinking; a hint below (`wg.naming.hint`). Typed on
a keyboard, as the reference's: a letter adds itself, Backspace erases,
Ctrl+V pastes, Enter confirms the name typed, or the one it started with
if none is left; no cancel, nothing for a joypad (the reference has
none). It starts with the trainer's name; the name confirmed is the
trainer's. The list waits until it closes. A game opens it with
`Wildgrass.screens.open(&"naming", {"name": …, "max": 12})`, its `result`
once `closed`. Another actor's: reported.

A Pokémon's nickname opens it with `pokemon` in place of the character:
its icon's first drawing, its foot where the character's is, the next
drawing as on the party screen (feature 25: slower with less HP or a
status, still asleep or fainted), as the reference's. An `icon` given
alone shows its first drawing, still. A game's scene may make its own
slots (`_make_slot()`): Studio's draws them as Studio does (feature 27,
step 9).

## Left for later, reported

The introduction also sets the sample's shops (`add_limited_shop`, the
farmer's Pokémon shop) and its berries (`init_berry`): they wait for the
shops and the berries; the importer reports them as today. Its day's tones
(`tint_time_set`) are Studio's sets (feature 16).

## In steps

1. The start, the player's look (its sheets, the graphic command, the
   gender and the name), money and the battles' music.
2. The naming screen.

## Checked

On the sample: a new game plays its introduction from `map002`, a boy and
a girl in turn: the pictures shown and gone, the choices taken, the name
typed, then the player arrives on the Hub where Studio's introduction
leaves it (its transfer, then the arrival's walk), with Studio's sheets for
its gender, its name typed (erased and typed again as a boy, kept as a
girl), its money, no picture left; every door still; the other judges
start past the introduction.
