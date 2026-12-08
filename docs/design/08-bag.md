# Feature 8 — Items and bag

Status: implemented.

What the player carries: items and their data, the bag and its pockets,
money, items given in dialogue and found on maps, the bag screen. Using an
item on a Pokémon waits for Pokémon (feature 12); saving is feature 9's.

## Items

```gdscript
var potion := Wildgrass.items.item(&"potion")   # a WgItem
potion.name                                     # a label: Wildgrass.texts.label()
Wildgrass.items.ids()                           # every item id known, none read
```

`WgItem` (`Resource`): `id`, `kind` (items that work alike share one),
`name`, `description`, `plural`, `pocket`, `position` (its
place when a pocket is sorted), `price`, `icon` (`Texture2D`), or
`icon_path` (its file, loaded the first time it shows; an item naming it
saves the name, never the picture), `consumed` (used up when used; one that
is not is kept once, never tossed, shown without a count: key items, TMs),
`stacks` (one not consumed kept as many times as given, shown with its
count: Studio's items, whose only limit is the bag's), `holdable` (a
Pokémon may hold it, feature 25), `usable` (outside
battle), `data` (what a kind adds). `name_for(count)`: its plural when more
than one, if it has one.

- A game registers its own (`Wildgrass.items.register(item)`), else
  `res://items/<id>.tres` (paths, `items`), else a source
  (`Wildgrass.items.add_source(callable, lister)`, given the id, returning a
  `WgItem` or null; `lister`, if given, returns the ids it has), the first time that item is asked for (no reading of every file,
  no icon loaded before it shows). **A Studio project's
  `Data/Studio/items/<id>.json` come from the Studio layer's source** (feature
  10 bis): `dbSymbol` is the id; the kind is its `klass` without `Item`, in
  snake case (`RepelItem` → `repel`, `Item` → none), but an item that works
  on a Pokémon takes the engine's kind (`ConstantHealItem` → `heal`, see
  below); name, description and plural are
  placeholders of Studio texts `100012`, `100013`, `9001`; `socket` gives the
  pocket; `isLimited` is consumed, `isMapUsable` usable, `isHoldable` holdable; the icon is
  `graphics/icons/<icon>.png`; the fields of its kind go to `data`, Studio's
  number of the item as `data.number`; every Studio item stacks. A game's
  item wins. The data importer writes them as the game's own
  (`res://items/<id>.tres`, their texts keys, their icons copied): a game
  imported from Studio reads no Studio file (feature 22, step 7). A game
  imported before the engine's kinds of items that work on a Pokémon
  imports its items again to have them.
- An unknown item is logged; an icon missing is reported once.

## Pockets

`config/bag.json`; by default, the engine's pockets:

```json
{
	"pockets": [
		{ "id": "items", "name": "wg.pocket.items" },
		{ "id": "medicine", "name": "wg.pocket.medicine" },
		{ "id": "balls", "name": "wg.pocket.balls" },
		{ "id": "tms", "name": "wg.pocket.tms" },
		{ "id": "berries", "name": "wg.pocket.berries" },
		{ "id": "key_items", "name": "wg.pocket.key_items", "reveal": true },
		{ "id": "favourites", "name": "wg.pocket.favourites", "registered": true }
	],
	"max_count": 99,
	"max_money": 999999,
	"remember_place": true,
	"register": true,
	"info": "wide",
	"actions": { "sort": "ui_focus_prev", "info": "ui_focus_next" }
}
```

- A pocket's `name` is a label, translated. A Studio project gets Studio's
  pockets, in Studio's order with Studio's names, from the Studio layer.
- An item names its pocket by id. An item of a pocket the config does not
  have is in the bag, in no pocket shown (Studio's letters).
- A pocket `registered` lists the items registered (see below), whatever
  their pocket, rather than a pocket's: the Favourites. The bag screen shows
  it in the `menu` mode only, and only with `register`; an item can be in
  it and in its own pocket.
- `consumed` (and `stacks`) decide counts, `consumed` tossing; `reveal` is the pocket's: giving one
  of its items shows it on the `item_reveal` screen.
- `max_count` 0: no limit.
- `remember_place`: the bag screen opens where it was left (see below);
  false, on the first pocket, at the top.
- `register`: the bag screen offers to register items, the Favourites
  pocket and the sort favourites first; false, none of them (the bag still
  keeps what a script registers).

  | Setting | Default | Studio | Mirage |
  |---|---|---|---|
  | `remember_place` | true | true | false: Mirage's bag always opens on its first pocket, at the top |
  | `actions.sort` | `ui_focus_prev` | the same: Studio's Y | `""`: Mirage's bag does not sort |
  | `register` | true | true | false: Mirage registers nothing |
  | `info` | `wide` | `compact`, as the reference's bag opens | `wide`: Mirage always shows the description |
  | `actions.info` | `ui_focus_next` | the same: Studio's X | `""`: Mirage's bag has no such key |
  | `movement` config's `actions.shortcuts` | `ui_focus_prev` | the same: Studio's Y | `""`: no shortcuts on Mirage's maps |
  | `pokemon` config's `max_ev`, `max_ev_total` | 252, 510 | Studio's `stats.json` (252, 510) | the same |
- `info`: how the bag screen shows the item under the cursor at first,
  `wide` (its description too) or `compact` (the description hidden); the
  screen's `info` key turns one into the other, kept by the bag
  (`Wildgrass.bag.info()`, `set_info()`) and saved with the game, for every
  mode, as the reference keeps it.
- `actions`: the input map action of each of the bag screen's own keys
  (`sort`, `info`); empty, the key does nothing; one Godot lacks is logged once
  when pressed. An unknown key is logged and dropped; a key not given keeps
  the engine's.

## The bag and money

```gdscript
Wildgrass.bag.add(&"potion", 3)       # false if refused: unknown, full
Wildgrass.bag.receive(&"potion", 3)   # the player receives it: add, then `given`
Wildgrass.bag.remove(&"potion")       # false if not enough
Wildgrass.bag.count(&"potion")
Wildgrass.bag.items(&"items")         # ids of a pocket, in the order received
Wildgrass.bag.sort(&"items")          # by number: the items' positions
Wildgrass.bag.sort(&"items", &"name") # by their names as shown
Wildgrass.bag.money
Wildgrass.bag.add_money(500)
Wildgrass.bag.spend(200)              # false if not enough
Wildgrass.bag.can_use(&"potion")      # held, usable, with a use
await Wildgrass.bag.use(&"potion")    # false if not used
Wildgrass.bag.place(&"menu")          # {"pocket": &"balls", "line": 2}, or {}
Wildgrass.bag.register(&"bicycle", &"up")  # on a key: up, left, down, right
Wildgrass.bag.register(&"repel")      # a favourite, on no key
Wildgrass.bag.unregister(&"repel")
Wildgrass.bag.registered()            # keys' items (up, left, down, right), then favourites
Wildgrass.bag.on_key(&"up")           # &"bicycle", or &""
Wildgrass.bag.key_of(&"bicycle")      # &"up"; &"" for a favourite or not registered
Wildgrass.bag.is_registered(&"repel")
Wildgrass.bag.sort(&"items", &"favourites")  # the registered ones first
Wildgrass.bag.find(["p", "o", "t"])   # held, named with "pot": [&"potion", &"super_potion"]
```

- `add()` refuses what would go past `max_count`, or past 1 for an item not
  consumed, rather than adding part of it. Money stops at `max_money` and 0.
- `receive()` is how the player gets an item, whatever gives it: `[give]`, a
  ball on a map, a script's `give_item` or Studio's `add_item`, a quest's
  earning. Added, it emits
  `given`; refused (unknown, full), it adds nothing, logs nothing and returns
  false, and the caller says so its own way (`[give]` logs it, a ball says
  `full_text`, a script its text). `add()` is the bag's own change, silent.
- Signals `changed(id, count)`, `money_changed(money)`, `sorted(pocket)`.
- `sort(pocket, by)` changes the bag's order, saved, until items come in
  (at the end, as received). `number` (the default): by the items'
  `position`, the data's order. `name`: by their names as shown (through
  `Wildgrass.texts`; without it, the labels as written), accents and case
  aside, the numbers in them counted ("TM2" before "TM10"), then by
  position. Ties keep the order they had. Another way is logged, and sorts
  nothing. The reference compares names letter code by letter code
  ("Élixir" after "Zinc", "TM10" before "TM2") and its ties fall anyhow.
  `favourites`: the items registered first, in the order of `registered()`,
  then the others in the order they had: the bag's order, so it holds in
  a list that filters a pocket (a battle's), where the reference's is lost.
  In a `registered` pocket, `name` and `number` sort the favourites, the
  keys' items staying first, on their keys; `favourites` does nothing.
- `find(letters, pockets)`: the items held in `pockets` (every pocket
  but the `registered` ones when none are given), pocket by pocket in the
  bag's order, whose names as shown hold `letters` in a row, accents and
  case aside, as the sort by name reads them; an empty letter stands for
  any one. Letters are matched as they are: the reference reads them as a
  pattern, where "." matches anything and "(" finds nothing.
- **Registered items**: four keys, `up`, `left`, `down`, `right`, each
  holding an item, then favourites, on no key, in the order registered.
  An item is in one place at most: registered again, it leaves the other
  (the reference lets an item hold two keys, or a key and a favourite).
  Registered on a key taken, the item that held it becomes a favourite
  rather than being lost. A known item only, else false; an unknown key is
  logged. An item used up stays registered, and comes back with the next
  one: a `registered` pocket lists the items held, never an empty key (the
  reference lists "None" lines, that open the item menu). Signal
  `registered_changed()`. Saved with the game; a game saved before has
  none, and a save naming an unknown key or an item twice keeps each item
  once, its first place.- Adding records `obtain_item` for quests. Quests' `money` and `item`
  earnings are given here; quests gain a check per kind of earning, and
  `claim()` gives nothing, and stays to claim, while one would not fit.
- Condition terms: `has:potion`, `has:potion*3`, `money:500` (at least).
- `place(mode)`, `set_place(mode, pocket, line)`: where the bag screen was
  left in a mode (`menu`, `hold`, a game's), the pocket shown and the
  cursor's line in it, a line below 0 kept as 0; `{}` for a mode never
  left. Saved with the game; a game saved before places were kept loads
  with none, as does an entry that names no pocket.
- `state()`, `restore()`, `reset()`.

## In dialogue

| Tag | When writing reaches it |
|---|---|
| `[give=potion]`, `[give=potion*3]` | puts it in the bag; an item of a `reveal` pocket is shown on the `item_reveal` screen, and writing waits for it; refused, logged |
| `[take=potion]`, `[take=potion*3]` | takes it from the bag; not enough takes nothing, logged |

`[give]` refused (the bag full) is logged, and the message goes on.

**A message holding `[give]` is the game's voice, not the character's**
("You got a Potion!"): it shows no speaker, from its first letter, wherever
the tag stands in it; the next message shows the speaker again. Tags gain
this as an option: `Wildgrass.dialogue.add_tag(&"give", callable, true)`
declares a tag that narrates; a game may declare others.

**An item of a `reveal` pocket** is shown on `item_reveal`, a replaceable
screen (the engine's: its icon in a panel) while the message is written; once
written, the message stays `reveal_seconds` (1), then goes on by itself, the
key not hurrying it, and the screen closes. A dialogue closed meanwhile
closes it too. For this, messages gain the option `locked`: once written, the
key does nothing (with `auto`).

Signal `Wildgrass.bag.given(id, count)`, from `receive()`: `[give]`, item
balls, scripts and quest earnings: a game plays its jingle (an item, a key item, a berry, a TM). What
the box says ("You got a Potion!") is the game's text.

## Found on a map

`WgItemBall` (`WgInteractable`): `item`, `count`, `text` (`"wg.item.found"`
by default), `full_text` (`"No room for {item}."`), `invisible`.

- A visible one blocks its cell until taken; an invisible one blocks nothing
  and shows nothing. For this, interactables gain `blocks` (feature 4).
- Interacted with: the item goes in the bag, its local flag `taken` is set,
  the text is said, then the ball is freed; the player is not held after.
  The bag full: `full_text`, and the ball stays.
- Taken, it is freed when its map is built, before the tree, neighbours
  included: it carries a `WgShowIf` on `!local:taken`, an internal child
  named by Godot, that the map never saves; a child of the ball may bear any
  name.
- `{item}` is the item's name (its plural when `count` is more than 1),
  `{count}` the count. They are this message's own values: `say()` gains the
  option `values`, a dictionary of placeholders for one message, whose values
  may hold placeholders themselves (a Studio item's name).

## The bag screen

A replaceable screen, `bag` (`WgBagScreen`), the engine's in Godot's theme:
pockets, the list of the pocket with counts, the icon and description of the
item under the cursor; on an item: Use (if usable and a use is registered),
Give (an item a Pokémon can hold, in the `menu` mode, with a Pokémon not
an egg in the party), Register (an item usable outside battle, with
`register`) or Unregister
(an item registered), Toss (a consumed item only; how many, then Yes / No),
Cancel.

- Every pocket of the config shows, an empty one included; left and right
  turn them, wrapping; up and down move the cursor, wrapping round too, as
  the reference's. Each pocket keeps its cursor while the screen is open. A
  config without pockets is logged, and the screen closes.
- The list is the pocket's in the order received, then a Cancel line
  (`cancel_line`, the reference's and Mirage's last line): confirm on it
  closes the bag (in the `hold` mode, with no item), as cancel does; on it,
  no item is selected and the details are empty. An item not consumed
  shows no count, and a long count widens its column. The screen follows
  the bag while open.
- **Only the rows in view are drawn.** The reference fills nine buttons
  with the lines around the cursor. The list (a `Tree`) holds `shown_rows`
  rows (4, as many as fit the engine's scene in Godot's theme), filled with
  the lines in view, the Cancel line the last, as the cursor moves, the view
  moving as little as it can, each pocket shown from its top when its
  cursor fits; a scroll bar over the list's right edge (`scroll_bar`) shows
  where the view stands. `shown()` gives the items in view. The bag keeps
  each pocket's items in its order and each item's name as searched (in the
  language shown) until they change; a letter typed finds once. A full bag
  (935 items, the sample's): a pocket turned in 1 ms instead of 1-7, a
  letter typed in 2 ms instead of 15-19, the screen opened in 3 ms instead
  of 8.
- The choices are asked in the message box ("{item} is selected."); the icon
  and description, which it covers, are hidden meanwhile. Toss asks how many
  only when there are more than one; the number cancelled, nothing more is
  asked. Keys wait while an item is in use; cancel closes the bag.
- **The sort key** (`actions.sort`), in any mode, asks how in the message
  box (`sort_text`: By Name, By Number, Search, Cancel), sorts the pocket
  shown and says so (`sorted_by_name_text`, `sorted_by_number_text`); the
  cursor keeps its line, as the reference's. The sorts are offered for a
  pocket of two items or more, Search when the pockets shown hold
  anything; with neither, the `buzzer` sound, nothing asked (the reference
  asks, and says it sorted). A sort by a script shows at once. With `register`,
  a third way, Favourites first (`favourites_first_choice`), says nothing,
  as the reference's; not offered in the Favourites pocket (the
  reference offers it there, and does nothing).
- **Search** (`search_choice`) lists the items found as letters are
  typed (`find()`, in the pockets shown but the Favourites), under
  `searching_text` in place of the pocket's name, the letters in the
  `search` node; up and down move in it. A letter that would leave nothing
  found stands for any letter, as the reference's (a typo forgiven); 25
  letters at most; a key held types once, Backspace goes on; a modifier
alone (Shift…) types nothing and does nothing else, even when a game gives
it a key's role (Studio's left Shift cancels). Enter on an
  item leaves the search for that item, in its pocket, the cursor on it;
  cancel, Enter with nothing found or on the Cancel line, which ends what
  is found too, leaves it where the bag was. Left,
  right and the sort key do nothing meanwhile; a bag closed meanwhile
  keeps the place it had. The reference searches every item held, even
  those its mode does not show, is left by Enter only, and stays on its
  list under "Searching...".
- **Give** (`give_choice`) opens the party screen in its `give` mode
  (feature 25) above the bag, to choose who holds the item; the bag shows
  the item taken, and the one held back. The reference shows Give, greyed,
  for an item no Pokémon can hold.
- **The `plant` mode** (berry trees, feature 28): confirm on a berry (an
  item with `data.berry`) closes the bag with it as `result`; on another
  item, the `buzzer` sound; cancel or the Cancel line, none. As the
  reference's bag opened to plant.
- **Register** asks where (`register_text`): ↑, ←, ↓, →, Favourite
  (`up_choice`… `favourite_choice`); the cancel key registers nothing (the
  reference's registers the item as a favourite). Unregister asks
  nothing. The list follows the registrations: an item unregistered in the
  Favourites pocket leaves it at once.
- **It opens where it was left in its mode**: the pocket, and the line in
  it, kept by the bag (`place()`) as it closes. A pocket asked by `open()`
  wins, with the line kept only if it is that pocket. A mode never opened,
  or a pocket kept that is not shown (a `hold` list without it), starts on
  the first pocket, at the top; a line past the end falls on the Cancel line. The
  reference keeps the same per mode, but a mode never opened takes another
  mode's place, or the second pocket on a new game: each mode here starts
  on its own first pocket. `remember_place` false: the first pocket, at the
  top, nothing kept.
- Its texts (`selected_text`, the choices, `toss_count_text`,
  `toss_confirm_text`, `sort_text`, `by_name_choice`, `by_number_choice`,
  `sorted_by_name_text`, `sorted_by_number_text`, `register_choice`,
  `unregister_choice`, `register_text`, the keys' and favourite's choices,
  `favourites_first_choice`, `search_choice`, `searching_text`,
  `give_choice`) and the
  `search` node are the scene's. Arguments of `open()`: `pocket`, the
  pocket shown first; `bag`, `dialogue`, `texts` (the engine's).

- `Wildgrass.dialogue.ask_number(text, {min, max, default})` (feature 4's
  promise): up and down by one, left and right by ten, wrapping; returns the
  number, or `null` when cancelled, closed or cut by a warp.
- `Wildgrass.items.add_use(&"repel", callable)`: what using an item does,
  found by its id, else its kind; it may be a coroutine, awaited; it returns
  false if the item was not used up. Use shows only for an item usable
  outside battle with a use; a consumed item used is removed.
- The pause menu opens it (feature 10), or `Wildgrass.screens.open(&"bag")`.
- **Kind `event`** (feature 32): `data.common_event`, started once the
  screens are closed if `data.condition` holds (a story condition), with
  `{player} used the {item}.` (`wg.bag.used`); else `{player}! This isn't
  the time for that!` (`wg.bag.not_now`), not used. A use that leaves a
  common event wanted (`Wildgrass.events.commons.is_common_wanted()`) closes the
  bag, and the menu that opened it: back to the map.

## Using an item on a Pokémon

```gdscript
Wildgrass.items.add_pokemon_use(&"heal", {
	"can": func(item: WgItem, pokemon: WgPokemon) -> bool: …,  # it would do something
	"use": func(item: WgItem, pokemon: WgPokemon) -> int: …,   # awaited; how many used up
})
Wildgrass.items.add_pokemon_use(&"pp", {"can": …, "move_text": "wg.party.which_move_pp",
	"move_can": func(item, pokemon, slot: WgMoveSlot) -> bool: …,
	"move_use": func(item, pokemon, slot) -> int: …})
```

- An item with a use on a Pokémon (by its id, else its kind, as
  `add_use()`) is used through the party: `Wildgrass.bag.use()` (the bag's
  Use, a shortcut's key) opens the party screen in its `use` mode (feature
  25), and the item leaves the bag once used, as many as the use says (an
  EV item may use several). Cancelled, or with no Pokémon (`There's no
  Pokémon.`, `wg.bag.no_pokemon`), nothing is used. `can_use()` holds for it
  as for an item with a use.
- A use on a move (`move_text`, `move_can`, `move_use`) asks which move on
  the Pokémon's summary, as the reference (feature 26): `move_text` its
  question, a move `move_can` refuses said, cancel back to the party.
- **The engine's kinds**, their fields in the item's `data`; each may
  change `friendship` (signed, kept between 0 and 255) when used:

  | Kind | Fields | Can | Does, and says |
  |---|---|---|---|
  | `heal` | `hp`, `hp_rate` (0 to 1), `statuses` (among the Pokémon's, and `fainted`) | not an egg; a fainted one only if `fainted` is listed, and only then; HP below its most, or a status listed | HP back (at least 1 with `hp_rate`, as the reference), `{pokemon} recovered {count} HP.` (`wg.use.hp`); the status cured, its line (`wg.use.cured_poison`, `…_paralysis`, `…_burn`, `…_freeze`, `wg.use.woke_up`; toxic as poison) |
  | `pp` | `pp` | not an egg, a move short of PP; on a move | that move's PP, `PP was restored.` (`wg.use.pp`) |
  | `all_pp` | `pp` | the same | every move's PP, the same line |
  | `pp_up` | `max` | not an egg, a move whose PP can rise (up to 8/5 of its base); on a move | a fifth of its base more (`max`: 8/5), its PP full, `{move}'s PP increased.` (`wg.use.pp_up`) |
  | `ev` | `stat`, `count` (signed) | not an egg; raising: the stat below `max_ev` and the total below `max_ev_total`; lowering: the stat above 0 | asks how many (`How many {item} would you like to use?`, `wg.use.how_many`, up to those that still change something), `{pokemon}'s base {stat} rose!` / `fell!` (`wg.use.ev_up`, `wg.use.ev_down`) |
  | `nature` | `nature` | not an egg, another nature | the nature changed, `{pokemon}'s stats may have changed due to the effects of the {item}!` (`wg.use.nature`) |

  The `pokemon` config's `max_ev` (252) and `max_ev_total` (510); the
  Studio layer reads Studio's `stats.json`.
- **Studio's items** that work on a Pokémon are read as the engine's kinds,
  the engine's fields added to Studio's (a game imported from Studio has
  them as its own, feature 22): `constant_heal`, `rate_heal`,
  `status_heal`, `status_constant_heal`, `status_rate_heal` as `heal`
  (Studio's statuses as the engine's, `DEATH` as `fainted`, confusion and
  flinch left to battle), `pp_heal` as `pp`, `all_pp_heal` as `all_pp`,
  `pp_increase` as `pp_up`, `ev_boost` as `ev`, the mints, by id, as
  `nature`; `loyaltyMalus` taken from friendship. TMs (`tech`), evolution
  stones (`stone`) and the Rare Candy (`level_increase`): feature 29. The
  engine's kind not made yet, `exp_give` (Studio's name), says `It won't
  have any effect.` (`wg.bag.no_effect`), nothing used.
- Better than the reference: the moves a use can't help are not shown,
  where the reference lets one be chosen and then refuses it. Different: a mint
  changes the nature itself; the reference keeps the first one aside.

## The shortcuts screen

On a map, the `movement` config's `shortcuts` action (`ui_focus_prev`,
Studio's Y) opens `shortcuts` (`WgShortcutsScreen`), a replaceable screen:
the four keys, from the top, up, left, down, right, each with its item's
icon, name and count, or `empty_text` (`wg.bag.no_item`).

- It opens as the pause menu does (`Wildgrass.menu.open_shortcuts()`): not
  while the menu is shut (`menu.enabled` false), a screen is open or a warp
  runs, nor with the bag locked (`bag_locked`), nor without `register`. An
  empty action: no key opens it, and nothing is logged.
- A direction uses its key's item, as the bag's Use: an empty key, an item
  not held, or one with no use outside battle gives the `buzzer` sound; an
  item used closes the screen, one refused (its use returned false) leaves
  it open. Keys wait while an item is in use; a direction held does not
  go again.
- Cancel or the shortcuts action closes it; the key that closes it does not
  open it again in the same frame.
- Its nodes (`rows`, a child per key named `Up`, `Left`, `Down`, `Right`,
  each with `Key`, `Icon`, `Name`, `Count`) and texts (`up_text`…
  `right_text`, the bag screen's arrows, and `empty_text`) are the scene's.
  Arguments of `open()`: `close_action`, the action that closes it too;
  `bag`, `dialogue`, `texts`, `audio` (the engine's).

## Later

- Using an item on a Pokémon: with Studio's bag (feature 27).
- Shops (buying, selling at half price): with the towns that have them.
- Experience items: with battles (feature 29 makes TMs, evolution stones
  and the Rare Candy).
- A move chosen on the summary screen, the reference's: with Studio's look.
- A mark on the items registered in the list, the shortcuts' look: with
  Studio's bag (feature 27).
- How a screen shows its details (Studio's compact or wide information),
  kept for every mode: with Studio's bag (feature 27).
- A cursor back at the top when a pocket turns (Mirage's bag): with
  Mirage's bag screen.
- A TM's name with its move's: with moves, as data.
- Studio's Pokémon settings: with the party; its
  `maxBagItemCount` is the bag's `max_count` (the Studio layer).

## Tests

Items, configs, maps and screens are built by the tests; time is
advanced by hand and input simulated with Godot's input actions.
Covered: items registered, else resources of the items folder, else a
source's, unknown items logged once and one without an id refused; the
engine's pockets by default, pockets and limits from the config, no limit at 0;
adding and removing all or nothing, an item not consumed kept once, the order
received, a stable sort, money between 0 and its maximum, what is received
announced and a refusal left to the caller (a full ball and a script's
`add_item` logging nothing, `[give]` logging it), `obtain_item` and quest earnings that would not fit, bag
terms, using an item (a use found by id or kind, a coroutine, not used up, not
usable), the bag through JSON; `[give]` narrating, refused, revealed while
written and closing with its dialogue, `[take]`, the tags keeping no service
alive; what blocks (the cells covered, on its level, never from inside a
walker), balls blocking or not, taken with their plural name, a full bag, gone
on every load with a single gate, children of any name; the bag screen's
pockets, counts and a long one, cursor and details, following the bag,
four rows filled as the view moves as little as it can, the same rows, the
scroll bar, a pocket turned shown from its top, the view kept as the bag
changes, the rows fitting beside the bar; a pocket's items following what is
added, tossed, sorted, restored and reset; the names found again in another
language, the choices offered, tossing with and without a
number, cancelled, keys waiting for a use, letting go of the bag, the engine's
services, no pocket; places left kept per mode through JSON, old saves and
broken entries, opening where left, modes apart, a mode never opened, a
pocket asked, a pocket kept not shown, a line past the end, places not
remembered, a screen closed before showing a pocket; the Cancel line (closing, in the `hold` mode, an
empty pocket, wrapping round both ways, kept as the place left, in a
search); the info key (turning, kept for the next opening and in the save,
a compact config, an empty key), the bag's `info` through JSON, reset, a
wrong one refused; sorting by number and
by name as shown (accents, case, numbers, ties, without texts), saved, told,
another way refused, the config's keys; the sort key asking, sorting and
saying so, cancelled, nothing to sort, a script's sort shown, a key left
empty or that Godot lacks; registering on a key and as a favourite, one
place per item, a key taken, unknown items and keys, unregistering, an item
used up and back, through JSON with old saves and broken entries, favourites
first and sorting the Favourites; the screen's Register and Unregister, where
asked, cancelled, the Favourites pocket (held items only, following the
registrations, in the `menu` mode only, not without `register`), Favourites
first offered or not; the shortcuts screen's rows, using a key's item,
refused, an empty key or an item not held, a direction held, closing by cancel or the action
without reopening, when it does not open, an empty action; finding by
letters as shown with a wildcard, in the pockets given or all but the
Favourites; the search offered or not, typed letters (a space, a key held,
Backspace, 25 at most, a letter forgiven), moving in what is found, Enter
going to the item in its pocket or leaving with nothing found, cancel
leaving as it was, keys that do nothing meanwhile, the bag changing or
closing meanwhile, the `hold` mode; Give offered or not (an item that
can't be held, no Pokémon but eggs, the `hold` mode), given and said,
swapped, cancelled, an egg chosen; the engine's kinds on a Pokémon (HP,
statuses, a revive and a fainted one, an egg, friendship kept within its
bounds, PP on a move or all, PP Up and Max, EVs asked how many and their
limits, a mint), the bag's use through the party (who it helps, one it
can't, used up, cancelled, no Pokémon, a move asked without those it can't help, as
many used as asked), Studio's kinds read from their fields, a kind not made
yet, Studio's effort limits. Studio items: feature 10 bis.
