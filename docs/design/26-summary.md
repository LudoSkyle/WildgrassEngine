# Feature 26 — A Pokémon's summary

Status: steps 1 to 3 implemented.

The screen that shows one of the player's Pokémon in full, opened from the
party screen (feature 25, its Summary choice): where it comes from, its
stats and nature, its moves, which the player may put in another order.
As the reference's: its pages, keys, values and words; in the engine's
look, replaceable.

Not here: the move reminder, the PC and trade screens that open it too; the memos of a hatched egg and an
egg's own dates (with eggs hatching).

An egg's name is `wg.pokemon.egg` (Studio's 100000:0, "Egg") unless it
was given one, here and on the party screen, as the reference's: an egg
does not tell its species.

## The screen

A replaceable screen, `summary` (`WgSummaryScreen`), in Godot's theme,
covering the screen. Arguments: `pokemon` (a `WgPokemon`), `list` (the
Pokémon one may move through, in order; `[pokemon]` by default; with
one, up and down do nothing) and `index` (its place there); the services,
which the party screen hands on (`maker`: the engine's `pokemon`); `battle`
(true from the party screen's `battle` and `battle_item` modes: the contest
and ribbons pages are not shown, as the reference's). Registered, the
party screen offers Summary.

**On every page**, a top block: the Pokémon's front picture (shiny or not,
female or not), its name (`display_name()`), its gender's sign (none for
an egg, nor for a species whose name already says it: `gender_in_name` of
the `summary` config, Nidoran's by default), its held item's name, the
ball it was caught in, a shiny mark, a Pokérus mark (infected or cured)
and its status. An egg shows its picture, name and ball only.

**Pages**, in order, round: Memo, Stats, Moves, then Contest and Ribbons
as the `summary` config says (`contest_page`, `ribbons_page`: Studio's
settings `showContestSummaryPage`, `showRibbonsSummaryPage`; never in a
battle); left and right turn them, held or not. An egg stays on Memo. The keys' line names what each key
does, as the reference's bar: up/down `next`, left and right the page
they lead to, confirm `select` (on Moves and Contest with moves, on
Ribbons with ribbons), cancel `quit`; while moves are picked, `switch`
and `cancel`; while a ribbon is picked, `title` (a ribbon that gives one)
and `cancel`.

### Memo

| Line | Label | Value |
|---|---|---|
| Name | `wg.summary.name` | the species' name |
| Dex No. | `wg.summary.dex_number` | its number in the Pokédex shown (`Wildgrass.pokedex.dex`), three digits; 000 if it is not in it |
| Level | `wg.summary.level` | its level |
| Type | `wg.summary.type` | its form's types' names |
| OT | `wg.summary.trainer` | `trainer_name` |
| ID No. | `wg.summary.trainer_id` | `trainer_id % 100000`, five digits |
| Exp. Points | `wg.summary.experience` | its experience |
| To Next Lv. | `wg.summary.to_next` | what the next level needs, 0 at the level limit (`Wildgrass.pokemon.level_limit`); a bar of the level's progress |
| Item | `wg.summary.item` | its held item's name, else `wg.summary.no_item` |

Then its memo (`wg.summary.met`): the date it was caught, in the
machine's time (`{day}`, `{month}` two digits, `{year}` four), the zone
(`{zone}`: its name; none: empty) and the level (`{level}`), as Studio's
line 100028:25 says them. An egg shows
its name and how close it is to hatching instead: `steps_left` above
10240, 2560, 1280, else (`wg.summary.egg_long`, `egg_far`, `egg_close`,
`egg_soon`).

### Stats

- Its nature: `wg.summary.nature`, `{nature}` its name.
- HP: `hp/max` and a bar; Attack, Defense, Sp. Atk, Sp. Def, Speed: each
  `stat()`. The stat its nature raises is marked ▲ and shown in the
  raised color, the one it lowers ▼ in the lowered color; a neutral
  nature marks none.
- Each stat's EVs and IVs (`wg.summary.evs`, `wg.summary.ivs`).
- Its ability (`wg.summary.ability`) and the ability's description.

### Moves

The four moves, two by two: each its type, name and `pp/max` (`wg.summary.pp`).
Under them, the move under the cursor: its type, category
(`wg.summary.physical`, `special`, `status`), power and accuracy (`---`,
`wg.summary.none`, for 0) and description.

Confirm picks moves (the line says so): up and down go two moves, left
and right one, round as the reference's (left from the first to the last,
right past the last to the first, up from the first row to the second or
staying when there is none, down past the end back to the first row of
the same column). Confirm holds the move under the cursor, then on
another swaps them; cancel lets go of the move held, else stops picking.
While picking, the Pokémon and the page don't change.

### Choosing a move for an item

The party screen opens the summary to choose the move an item works on (a
PP item, in its `use` and `battle_item` modes), as the reference's: with
`choose_move`, the question (`wg.party.which_move_pp`, Studio's 100023:34,
or the item's own `move_text`); `move_can`, `func(index) -> bool`, the
moves the item helps; `refused`, what one it can't help says (`It won't
have any effect.`, `wg.bag.no_effect`); and in a battle `moves`, the
battler's moves, shown in place of the Pokémon's (a copy of it shows them).

Moves only, the Pokémon alone: left, right, up and down move the cursor as
when picking; the keys' line the question and cancel. Confirm closes with
the move under the cursor (`chosen_move`), or says that the item can't
help it and the summary stays; cancel closes with none (-1), back to the
party. Nothing is used here: the party screen uses the item on the move,
or hands it to the battle.

Better than the reference: the cursor opens on the first move the item
helps (the reference's on the first move); the moves the item can't help
can't be hidden on the page, so they are refused as the reference's. A
game without a summary screen can't choose a move (nothing is used).

### Contest

As Moves, each move's contest condition (`wg.summary.cool`, `beautiful`,
`cute`, `clever`, `tough`; none for a move without one) in place of its
type. Not picking: the Pokémon's five conditions and its sheen
(`conditions` of `WgPokemon`, 0 for one it lacks; `wg.summary.sheen`).
Confirm picks moves, as on Moves, the same cursor (the reference keeps one
a page): while picking, the move under the cursor's condition, appeal and
jamming (`wg.summary.condition`, `appeal`, `jam`: its `contest_condition`,
`appeal`, `jam`) and what it does in contests (`contest_description`).

### Ribbons

The ribbons it wears (`ribbons` of `WgPokemon`, in the order given),
twelve a view, four a row (three rows); none: `wg.summary.no_ribbons`.
Confirm picks the first, the view back at the top; none: the buzzer,
the key's sound left out. While one is picked:

- Left and right one ribbon, up and down a row (four), kept within the
  ribbons: past the first or the last, the cursor stops there. A key that
  moves nothing is silent (the reference sounds the cursor all the same).
- The rows shown follow the cursor a row at a time: a row on when it
  reaches the last row shown, a row back when it leaves the first, as the
  reference.
- The ribbon's name, description and title line: `wg.summary.title`
  (`Title:`), then the Pokémon's name and the ribbon's `title` ("Pichu the
  Champion"), or `wg.summary.no_title` for a ribbon that gives none.
- Confirm makes that ribbon the Pokémon's title (`title_ribbon`, saved
  with it), or takes it back if it is already; a ribbon that gives no
  title sounds the buzzer, the key's sound left out. Cancel stops picking.

The ribbon worn as the title is marked. An unknown ribbon shows its id.

**Ribbons** are data, read once as the game starts (foundation: Data):
`Wildgrass.ribbons` (`WgRibbonsService`), registered `WgRibbon`s, then
`res://ribbons/<id>.tres`, then sources. A `WgRibbon` has its `id`,
`number`, `name`, `description` and `title` (labels; an empty title gives
none) and its `picture`, read from `picture_path` the first time it shows
(the path saved, not the picture). `WgPokemon.add_ribbon(id)` gives one
once, `remove_ribbon(id)` takes it off with its title, `has_ribbon(id)`.
A Shedinja left by an evolution wears none.

**Built once, filled after.** The reference makes its pages once and
fills them with the Pokémon shown, a page turned only showing another.
The page's labels and bars are made as they are first needed and kept;
each page, Pokémon or move cursor fills them again in order, and hides
those it does not use. Its number in the Pokédex is looked up
(`Wildgrass.pokedex.number_of()`), no list copied. On the sample, a page
turned in 0.4 ms instead of 1.6-2.4, a Pokémon switched in 0.5 ms
instead of 3.1-3.5, the move cursor in 0.15 ms instead of 0.85.

## Keys

- Up and down: the party's previous and next Pokémon, round, eggs and
  fainted ones too; an egg shows Memo. Its cry plays (never an egg's), as
  on opening.
- Cancel: closes (picking: see Moves).
- The engine's sounds: `confirm`, `cancel`, `cursor` as any screen;
  turning a page is silent, as the reference's.

Better than the reference: cancel sounds once (it played twice on the
moves page); the move under the cursor shows its details when not
picking too; a ribbon cursor that cannot move is silent; the select key
is not named on Ribbons without ribbons, nor the title key for a ribbon
that gives no title; the nature's name, color and arrows come from one nature;
the EV and IV labels and every word are the game's, none written in.

## Studio's words

Through `LABELS`: `wg.summary.name` 100027:2, `dex_number` 100027:0,
`level` 100027:29, `type` 100027:3, `trainer` 100027:8, `trainer_id`
100027:9, `experience` 100027:10, `to_next` 100027:12, `item` 100023:7,
`no_item` 100012:0, `hp` 100027:15, `attack` 100027:18, `defense`
100027:20, `special_attack` 100027:22, `special_defense` 100027:24,
`speed` 100027:26, `ability` 100033:142, `pp` 100027:32, `category`
100027:36, `power` 100027:37, `accuracy` 100027:39, `none` 100011:12, the
egg's 100028:84 to 87. The key buttons of Studio's look (feature 27, step
5): `wg.summary.button_next` 9000:112, `button_moves` 113, `button_stats`
114, `button_quit` 115, `button_memo` 116, `button_select` 117,
`button_switch` 118, `button_confirm` 119, `button_cancel` 13,
`button_contest` 169, `button_ribbons` 170, `button_title` 171. The plain
line's `key_*` and `page_*` words name their keys and pages, so Studio
has none of them.

Contest and ribbons: `wg.summary.cool` to `tough` 100032:129 to 133,
`sheen` 100027:66, `condition` 100027:65, `appeal` 100027:61, `jam`
100027:62, `no_ribbons` 100074:52, `title` 100074:53, `no_title`
100074:54. A Studio project's ribbons are the reference's list of 107, in
its order: names 100075, descriptions 100076, titles 100077 (an empty
title line: no title), pictures `graphics/interface/ribbons/<id>_ribbon.png`;
the import writes them with their texts keyed (`ribbon.<id>.name`,
`description`, `title`) and their pictures copied. The last three
(`master_rank`, `hisui`, `once_in_a_lifetime`) have no line of Studio's
texts: no name.

- `wg.summary.met`, 100028:25: its codes as the engine's placeholders
  (`NUM2(0000)` year, `NUM2(0001)` month, `NUM2(0002)` day, `NUM3(0003)`
  level, `0105(0004)` zone).
- `wg.summary.nature`, 100028:0: the word between its color codes is
  `{nature}`, whatever its letters (the reference's matched only
  unaccented ones).
- In the memo, a line break before a word and its colon that follow a
  number or a full stop (French's `Provenance :`), as Studio shows it.
- `wg.pokemon.egg`: 100000:0.

The `summary` config of a Studio project: `gender_in_name` Nidoran's;
`contest_page` and `ribbons_page` its settings' `showContestSummaryPage`
and `showRibbonsSummaryPage`; `max_condition` its conditions'
`max_condition_value` (255 without it).

## For a look

A look draws the screen its own way and keeps what it shows: a scene
inheriting `WgSummaryScreen` replaces `_show_pokemon()` (the top block,
then the page), `_show_page()` (the page shown, then the keys) and
`_show_keys()`, and reads the values from the screen (`memo()`,
`dex_number()`, `to_next_level()`, `level_progress()`, `pokemon`,
`pages`, `page_shown`, `neighbour_page()`, `can_select()`, `picking`,
`move_cursor`, `move_held`, `choosing_move`, `move_question`,
`can_help()`, `picking_ribbon`, `ribbon_cursor`,
`ribbon_offset`, `picked_ribbon()`, `ribbon_of()`, `title_line()`). Studio's is
`WgStudioSummaryScreen` (feature 27, step 5).

## Config

`config/summary.json`: `gender_in_name` (species ids; `nidoran_f`,
`nidoran_m`), `raised_color`, `lowered_color`, `contest_page` and
`ribbons_page` (false), `max_condition` (255: where a look's conditions
reach their most).

## In steps

1. The screen, Memo, Stats and Moves, moving through the party, the moves
   put in another order; Studio's words.
2. The contest and ribbons pages, as Studio's settings show them.
3. Choosing a move for an item, on the summary.

## Checked

In a Godot project of the engine's own and on the sample, played headless:
from the party screen, each page's values against the Pokémon, in English
and French with Studio's words; moving through the party, an egg; two
moves swapped. Step 2 on the sample: the contest page's conditions and a
move's appeal, ribbons given by the test picked, scrolled and worn as the
title, in English and French. Step 3 on the sample: an Ether from the bag,
a full move refused, another's PP restored.

## Tests

Pokémon built by the tests: each value of each page (egg, shiny, Pokérus,
status, held item, nature raised and lowered, the level limit), the memo
and its placeholders, pages round and an egg kept on Memo, moving through
the party and the cry, picking and swapping moves with each wrap, cancel
in each state, the party screen opening it, Studio's labels and their
codes; the labels made once and reused through every page, Pokémon and
move cursor, none keeping another page's colour or alignment, no bar on
the moves. Step 2: the pages by the config and in a battle, the party
screen's battle modes, the conditions and sheen, a move's condition,
appeal, jamming and text, one of no condition, the ribbons twelve a view,
the cursor kept within them by one and by a row, the rows shown following
it, a silent cursor, the title given and taken back, the buzzer for none
and for no ribbons, the keys in each state, an unknown ribbon; ribbons
worn once and taken off with their title, kept by the save, none on a
Shedinja; the ribbons' catalog and pictures read when shown; Studio's
ribbons and summary config, live and imported. Step 3: Moves alone and
the Pokémon alone, the cursor's moves, the cursor on the first move
helped (or the first), a move chosen and none swapped, cancel, a move
refused and said with the summary staying, no move at all, the moves
given shown on a bound copy and the Pokémon's untouched, any move taken
unless said; the party's `use` and `battle_item` modes through it, none
without a summary screen; Studio's bottom line and its cancel key.
