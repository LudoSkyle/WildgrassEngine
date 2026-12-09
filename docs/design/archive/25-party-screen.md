# Feature 25 — The party screen

Status: implemented.

> **Since feature 22b** (05/12/2026): the engine translates no Ruby. A
> developer writes each of Studio's scripts by hand in GDScript
> (`studio/scripts/<hash>.gd`); "the translator" below is history, and
> its rules are the guide to writing them. See `22b-scripts-by-hand.md`.

The screen that shows the player's Pokémon (feature 23's party): opened
from the pause menu to look at them, put them in order, give and take their
held items and use their moves on the map; opened by a script to choose one
of them, or a few. As the reference's: its layout, its keys, its choices,
its messages; in the engine's look, replaceable.

Not here: a Pokémon's summary (feature 26, its own screen, which this one
opens), battles' and items' modes (sending a Pokémon out, using an item on
one: with battles and items used on Pokémon), the move reminder, fusions
(Studio's `:absofusion`, `:separate`), the forms an item held changes, the
moves whose map use is the engine's own code (Fly, Teleport, Dig…: the
reference's skill processes). Each logged where a game would meet it.

## The screen

A replaceable screen, `party` (`WgPartyScreen`), the engine's in Godot's
theme, covering the screen (an opaque background). Six places, as the
reference lays them: two columns, the right one lower by a third of a
place, the first Pokémon top left, the second top right, and so on; a place
per Pokémon of the party, none for the others.

Each place shows, for a Pokémon:

- its icon (its form's `icon` picture, shiny or not), playing its
  drawings side by side (a picture as wide as two drawings: two) one after
  the other, each `(10 + 60 × (1 − hp rate)) / 60` seconds, `(20 + 120 ×
  (1 − hp rate)) / 60` with a status; still when asleep or fainted, as the
  reference;
- its name (`display_name()`), its gender's sign, its level, its HP as a
  bar (red under a third, yellow under two thirds, else green, as the
  reference's three states) and `hp / max`, its status, a mark when it holds
  an item;
- an egg: its icon and name only, its name "Egg" (`wg.pokemon.egg`,
  feature 26) unless it was given one;
- its place's look: normal, fainted, egg, and each of those picked (being
  moved, or chosen in a team).

A line at the bottom says what the player is asked (`Choose a Pokémon.`…),
hidden when there is nothing to ask; another lists the keys and what they
do (`wg.party.keys`). The screen follows the party while open: a Pokémon
added, moved or gone shows at once, the cursor kept within the places.

**Keys**, as the reference: up and down go two places (a column), from the
last row back to the first and from the first to the last row the party
fills; left and right go one place, round the party. Confirm asks what to
do with the Pokémon under the cursor; cancel goes back a step, then closes.
Two keys of the party config (`actions`: `move`, `move_item`; none by
default) start moving a Pokémon or its item, as the reference's X and Y.

## For a look

A look (Studio's, feature 27) draws the screen its own way without
redoing what it does, through three hooks, as the bag's:

- `place_scene` and `positions`: its places' scene (a `WgPartyPlace`)
  and their corners;
- `_made(place)`: each place, once made, before it is added;
- `_choose(text, choices, values, cancel)`: every question the screen
  asks (what to do with a Pokémon, which move to use…), the engine's
  through the dialogue; the choice taken returned, `cancel` for the cancel
  key (the last choice when -1; the number of choices when none is
  Cancel).

A place's `show_note(note, kind)` says what kind of note it shows (`able`,
`unable`, `learned`, `rank`, `banned`, `none`), kept in `note_kind`, for a
look to color it.

## From the pause menu

The menu gains its entry `pokemon` (`wg.menu.pokemon`), before the bag and
after the Pokédex, as the reference's order, shown while the party has a
Pokémon (the story term `party:any`). It opens the screen in the `menu`
mode and stays, unless a move was used on the map: then the menu closes.

Confirm on a Pokémon asks, in the message box, `Do what with {pokemon}?`
(`wg.party.selected`):

| Choice | When | Does |
|---|---|---|
| each of its moves with a map use (`WgMove.map_use`, a common event) | not an egg | closes the screen and the menu, sets the party's `chosen_value` (its index), then runs that common event, as the reference |
| Summary (`wg.party.summary`) | a `summary` screen is registered (feature 26) | opens it on this Pokémon |
| Move (`wg.party.move`) | two Pokémon or more | picks it: the next confirm on another Pokémon swaps them; on itself, nothing |
| Give (`wg.party.give`) | not an egg | opens the bag to choose an item it can hold (below), gives it |
| Take (`wg.party.take`) | not an egg, holding an item | puts it back in the bag |
No Cancel among them, as the reference's menu: the cancel key answers,
nothing done. With nothing to offer (an egg alone, no summary screen), the
buzzer.

A choice that can't be taken is not shown, in every game (one Pokémon:
no Move; nothing held: no Take); the reference greys them. An egg is
offered neither its moves, Give nor Take.

- **Moving**: `Move which Pokémon?` (`wg.party.move_which`) while the
  `move` key waits for a Pokémon to pick; `Move to where?`
  (`wg.party.move_where`) once picked. Swapped by `Wildgrass.party.swap()`.
  Cancel lets go of the Pokémon picked.
- **Moving items**: the `move_item` key shows each Pokémon's held item on
  its place, asks `Move which item?` (`wg.party.move_item_which`), then
  `Move to where?` (`wg.party.move_item_where`); the two Pokémon swap their
  held items, either none. A Pokémon holding none can't be picked.
- **Giving**: the bag screen opens in its `hold` mode (below). The item
  chosen leaves the bag; the one it held, if any, goes back to it:
  `{pokemon} is now holding the {item}.` (`wg.party.given`) or `Took the
  {pokemon}'s {item} and gave it the {item2}.` (`wg.party.swapped_item`);
  the same item as held: nothing said, nothing moved. An egg: `An Egg
  cannot hold an item.` (`wg.party.egg_holds_nothing`).
- **Taking**: `Received the {item} from {pokemon}.` (`wg.party.taken`).

## The bag, to give an item

The bag screen gains a `mode` argument: `menu` (the default, as now) or
`hold`, which shows the pockets of the party config's `hold_pockets` (every
pocket by default; a Studio project's: its pockets 1, 2, 6 and 4, items,
Poké Balls, medicine and berries, in that order, as the reference's `hold`), and on confirm, for an item that can be held
(`WgItem.holdable`; Studio's `isHoldable`), closes with it chosen
(`result`); another refused with the buzzer sound. Cancel closes with none.

## From the bag, to give an item

The bag's Give (feature 8) opens the screen in the `give` mode, with
`item` (the reference's `:hold`): the line asks `Give to which Pokémon?`
(`wg.party.give_to`); confirm asks `Do what with {pokemon}?` with Give
(`wg.party.give`), Summary when there is one, Cancel. Give hands the item
over as the pause menu's Give does (the one held back in the bag, said
`given_text` or `swapped_text`), then closes, `chosen` the Pokémon's
index. An egg says `egg_text` and the screen stays, to choose another
(the reference says it and closes, the item not given). Cancel closes
with nothing given.

## From the bag, to use an item

`Wildgrass.party.use_item(id)`, the bag's use of an item that works on a
Pokémon (feature 8), opens the screen in the `use` mode, with `item`:
the line asks `Use on which Pokémon?` (`wg.party.use_on`); each place
says `ABLE!` or `UNABLE!` (`wg.party.able`, `wg.party.unable`), as the
item could help it now (a TM says its own three notes, `LEARNED` for one
that knows its move: feature 29). Confirm offers Use (`wg.party.use`), Summary when
there is one, Cancel. Use on a Pokémon it can't help says `It won't have
any effect.` (`wg.bag.no_effect`) and stays; else the item works (a move
chosen first on the Pokémon's summary, feature 26, when it works on one;
cancelled, back to the party), the screen closes (a TM's stays while
the bag holds one more: feature 29) and `use_item()`
returns how many were used up, 0 if cancelled. An empty party says `There's
no Pokémon.` (`wg.bag.no_pokemon`) and opens nothing.

## For scripts: choosing

`Wildgrass.party.choose(options) -> int` opens the screen and returns the
index of the Pokémon chosen, -1 if cancelled; the party's `chosen_value`
(a story value, `party_chosen` by default) gets it too, as the
reference's variable 43.

- `mode` `choose` (the reference's `:map`): the line asks `Choose a
  Pokémon.` (`wg.party.choose`); confirm asks `Do what with {pokemon}?` with
  Select (`wg.party.select`), Summary when there is one, Cancel. Select
  closes with that Pokémon.
- `mode` `team` (the reference's `:select`), with `count` (1 to 6) and
  `excluded` (species ids): a temporary team of `count` Pokémon, in the
  order picked. Each place says Not entered, its rank (First…), or Banned
  for an excluded species (`wg.party.not_entered`, `wg.party.rank_first` …
  `sixth`, `wg.party.banned`); confirm offers Enter or Withdraw
  (`wg.party.enter`, `wg.party.withdraw`; neither for a banned one),
  Summary, Confirm (`wg.party.validate`), Cancel. One more than `count` is
  refused: `No more than one Pokémon may enter.` (`wg.party.no_more_one` …
  `five`, a line a count, as Studio's). The team is validated by Confirm or
  the `move` key (the reference's X): with `count` Pokémon it closes with
  the team, else says how many are needed (`wg.party.needs_one` … `six`).
  `Wildgrass.party.chosen_team()` gives the team (`[]` cancelled), until the
  next choice. A count past 1 to 6 is logged, the screen closed.
- `leave := false` keeps cancel from closing (the reference's `no_leave`),
  the buzzer instead; the keys then say no cancel
  (`wg.party.keys_forced`, `Confirm: choose`), in every game (the
  reference still shows it).

`next_message_asks` aside, the event list waits for the screen, as for any
screen a command opens.

## Studio's words

| Studio | Words |
|---|---|
| `call_party_menu(var = 43, party = $actors, mode = :map, extend_data = nil)` | `:map` (or none): `choose`, the index into variable `var`, -1 cancelled; `:select`: `team` of variable 6's count, `extend_data` the species excluded, Studio's `$game_temp.temp_team` the team, variable `var` -1; `:menu`: the menu mode; `:item`, `:hold`, `:battle`, `:absofusion`, `:separate`: not handled yet, logged once, variable `var` -1. Then two ticks' wait, as the reference. A party other than `$actors`: logged, the player's shown |
| `$game_temp.temp_team` | `game_temp.temp_team`: the team chosen, each Pokémon as Studio's scripts see it; `.empty?` is `is_empty()` |
| `<module>::Var::<name>`, `<module>::Sw::<name>` (`Party_Menu_Sel`, `Max_Pokemon_Select`…) | the number of Studio's named variable or switch (43, 6…) |
| a leading `::` (`::PFM::Text`) | the same as without |

The translator awaits `call_party_menu`: the script, and its list, wait
for the screen to close. `extend_data` may name species by Studio's
numbers.

The Studio layer sets the party config's `chosen_value` to `variable_43`
and its `hold_pockets` to Studio's; the data importer writes them as
`config/party.json` for a game made from a Studio project, unless the game
has one. Studio's items' `isHoldable` gives `holdable`.

**Words**: the engine's keys above, Studio's lines through `LABELS`
(`wg.menu.pokemon` 100014:0, `wg.party.summary` 100023:4, `wg.party.move`
100023:8, `wg.party.choose` 100023:17, `wg.party.move_which` 100023:19,
`wg.party.move_item_which` 100023:20, `wg.party.move_where` 100023:21,
`wg.party.move_item_where` 100023:22, `wg.party.give` 100023:146,
`wg.party.take` 100023:147, `wg.party.give_to` 100023:23, `wg.party.enter` 100023:140,
`wg.party.withdraw` 100023:141, `wg.party.select` 100023:0, the keys'
lines 9000:14 to 17…). A line with Studio's own placeholders (`[VAR
PKNICK(0000)]`, `[VAR ITEM2(0001)]`, its colors) can't be a label: the maps
importer writes it as a key of the game's messages, its placeholders the
engine's (`{pokemon}`, `{item}`), as it does the item messages (feature 22,
step 7), and the sample's `check_words.py` finds every key given.

## Config

`config/party.json` gains:

```json
{
	"chosen_value": "party_chosen",
	"actions": { "move": "", "move_item": "" },
	"hold_pockets": []
}
```

An action missing from the input map is logged once; `hold_pockets` empty:
every pocket; a pocket the bag has not: logged, left out.

## Saved

Nothing new: the party's order and held items are the party's, kept by the
save. The team chosen is not kept, as the reference's.

## In steps

1. The screen from the menu: the places, the keys, moving Pokémon and
   items, giving (the bag's `hold` mode) and taking, the moves with a map
   use; the menu's entry.
2. Choosing for scripts (`choose`, `team`), Studio's `call_party_menu` and
   `temp_team`; the sample's scripts that call it translated.

## Checked

In a Godot project of the engine's own (no Studio file): the screen from
the menu, its keys, a swap, an item given and taken, a choice for a script,
with the project's words. On the sample, played headless: the menu's entry shown once the tower gives
a team, the screen opened, each place's name, level, HP and gender against
the party, a swap and a held item given and taken with Studio's words in
English and French, a map move's common event run; the scripts calling the
party screen choosing the Pokémon asked.

## Tests

Parties and Pokémon built by the tests, keys simulated: the places and
what each shows (egg, fainted, status, held item, gender), the icon's pace,
the cursor's moves at each party size, every choice and when it shows,
moving and moving items (on itself, cancelled), giving (swapped, the same,
an egg, not holdable) and taking, the map moves closing and running their
common event with the chosen value set, the menu's entry and its
condition, the bag's hold mode, choosing (Select, cancelled, `leave`),
the team (order, too many, too few, excluded, withdrawn), Studio's words
and translation rules, the labels.
