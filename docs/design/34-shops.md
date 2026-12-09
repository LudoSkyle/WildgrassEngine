# Feature 34 — Shops

Status: proposal.

Buying items and Pokémon in shops, selling items from the bag, and money
written as the language writes it. As the reference's: its rules, its
words, its look in a Studio project; better where it is wrong (below).
It takes what is left of the bag's design ("Shops"), the introduction's
("The shops"), Studio's look (the bag's price, the number's cost) and the
texts' ("Numbers and money as the language writes them").

Not here: Poké Miles and Battle Points (the reference has their words and
no shop that takes them), the mouse. Pokémon Mirage has no shops yet: no
value of it to keep.

## What the reference does

### Opening a shop

- An event's script calls `open_shop(list, prices = {}, show_background:
  true)`. `list` is a list of items (symbols or numbers), or the symbol of
  a *limited shop*; `prices` replaces some items' prices. The shop scene
  is called over the map; the script waits.
- RPG Maker's *Shop Processing* (302, its goods on 605 lines) sets a flag;
  the map opens the shop at its next frame, the player straightened. Each
  good's number is read as an item's, whatever its type (an RPG Maker
  weapon or armor too).
- The list shown: each item known (unknown ones dropped silently), at its
  price (the one given, else the item's); an item at a price of 0 or less
  is not shown, nor an item not consumed (`isLimited` off: a TM, a key
  item) the player already holds.
- Nothing to show: the scene does not open; variable `TMP1` (26) is -1.
- A limited shop is saved with the game: item → count left.
  `add_limited_shop(symbol, items, counts, shop_rewrite: false)` makes it,
  or adds the counts to the one there (`shop_rewrite` empties it first);
  a count missing is 1; an item not consumed is always 1.
  `add_items_to_limited_shop` adds; `remove_items_from_limited_shop`
  takes away (a count missing: all), an item at 0 leaves the shop.
  Opening one never made raises an error: the game stops.

### Buying

- Up and down move the cursor, round the list. The line chosen is the
  middle of three shown; a move of one line slides the list over 3 frames.
  Below: the item's name and description, how many the bag holds, and in a
  limited shop how many are left (`In stock: N`, text 9003:0). At the top:
  the money.
- Confirm on a line the player cannot pay for: "You don't have enough
  money." (11:24).
- An item not consumed is bought one at a time: "So [N] X... Your total
  comes to $P, OK?" (11:94; its count is not filled, the reference erases
  it: "So  Poké Ball..."), a TM "No. 06, Toxic? That will be $P. OK?"
  (11:35), with Yes and No (11:27, 11:28).
- An item consumed asks how many: "X? Certainly. How many would you
  like?" (11:23; in French the article before the name, `d'` before a
  vowel, else `de `). The most: what the money pays for, no more than the
  bag still takes (`maxBagItemCount` less held; none left: "You can't take
  any more of this item.", 11:31), no more than left in a limited shop.
  The number starts at 0 and goes up to that most, its cost shown beside
  it (`numin_bg`'s last part, "$N" with `N` the number × the price). 0:
  nothing. Then "You want N Xs. That will be $M. Is that OK?" (11:25 for
  one, 11:26 for more), Yes and No.
- Bought: "Here you go. Thank you." (11:29), the money taken, the `buy`
  sound, the items put in the bag silently (no jingle, no "You put away…",
  11:30 is never said). A ball (`BallItem`) bought 10 or more at once:
  "You also get a Premier Ball as an added bonus." (11:32) and one Premier
  Ball for every 10. A limited shop's count goes down. The list is made
  again (an item not consumed now held leaves it); the cursor stays on its
  line, kept in the list. The list empty, the shop closes itself: `TMP1`
  is 3.
- Cancel leaves: `TMP1` is the number of different items bought, at most
  2 (0 none, 1 one kind, 2 more). The event says its own goodbye from it.

### The Pokémon shop

- `pokemon_shop_open(list, prices, params, show_background: true)`: a list
  of species with their prices and their Pokémon (a level, or a hash: level,
  form, shiny…); or the symbol of a limited Pokémon shop, its prices then a
  hash species → price over its own.
- A limited Pokémon shop: `add_new_pokemon_shop` (or
  `PFM.game_state.shop.create_new_pokemon_shop`), `add_pokemon_to_shop`
  (`refill_pokemon_shop`), `remove_pokemon_from_shop`. Its entries: species,
  form, the Pokémon's fields, price and count; one per species and form
  (adding one there adds to its count); sorted by species number, then
  form. Saved with the game.
- Each line: the Pokémon's icon, name and price; below, its name, its level
  and its species' category, and what is left. Four lines shown.
- Bought: the money checked, "So [N] Miltank... Your total comes to $P,
  OK?" (11:94), "Here you go. Thank you.", the money taken, the Pokémon
  made from its entry and put in the party, or a box when the party is
  full, seen and caught in the Pokédex. A limited shop's count goes down
  by one.
- Leaving: `TMP1` 0 if nothing bought, 1 one species (or the same twice), 2
  if the first two differ.

### Selling

- The bag opened in its `shop` mode (`GamePlay::Bag.new(:shop)`), from an
  event: its pockets Items, Balls, Medicine, TMs, Berries (no key items,
  no Favourites); the item's compact info shows its selling price; its
  action is "Sell" (9000:155).
- An item's selling price is half its price, rounded down. 0: "X? Oh no,
  I can't buy that." (22:174). Else "How many Xs will you sell?" (22:170),
  a number from 0 to what the bag holds, its earning beside it; 0 does
  nothing; then "I can pay $N. Would that be OK?" (22:171), Yes and No;
  Yes: the items leave the bag, the money comes, "Turned over the X and
  received $N." (22:172).
- The Sample's cashier asks Buy, Sell, Quit (11:0, 11:1, 11:2) and opens
  the shop or the bag; it checks first whether the player has money
  (RPG Maker's condition on gold) or anything to sell (a script).

### Money

- Written as digits only: "$12000". The text's code carries a separator
  (`[VAR NUM7(0000,002C)]`, a comma in English; `E07F` in French, the
  font's narrow space), which the reference never reads.

### How it loads and builds

- Each opening makes a new scene: the generic background (unless
  `show_background: false`), the money window, the banner
  (`shop/banner_<language>`, else `_en`), three buttons each with its icon,
  the arrow, the description window, the scroll bar; disposed at closing.
  Their pictures come from the image cache, read once per run.
- The list and its prices are worked out at opening and again after each
  purchase, from the items' data in memory; the icons of the three
  buttons are set again at each move.

### Where the reference is wrong, and what we do

1. **A limited shop never made stops the game.** We log it and open
   nothing: the result says nothing was shown (`TMP1` -1).
2. **A Pokémon bought with the party and the boxes full** costs the money
   and is lost. We say there is no room (the reference's own
   `pokemon_shop_unavailable`, 9003:1, which it never shows) and take
   nothing.
3. **An unknown item in a list** is dropped in silence: we log it.
4. **Shop Processing reads weapons and armors as items.** We keep the
   items only (a Studio project has none of the others).
5. **11:94's count is erased**, a double space left. Kept as the
   reference shows it (the texts stay exact); see the questions.

## What we do

### The service: `Wildgrass.shops`

One subject, its own service (`WgShopsService`), as the berries: the
stocks of limited shops are lists of entries in an order, with a Pokémon's
fields, not the story's flags and values. Money stays the bag's
(`Wildgrass.bag.money`, `spend()`, `add_money()`).

```gdscript
# A shop for every visit: its goods, its prices.
await Wildgrass.shops.open([&"poke_ball", &"potion"], {"prices": {&"poke_ball": 180}})

# A limited shop, saved with the game.
Wildgrass.shops.stock(&"collector", {&"choice_scarf": 1, &"life_orb": 1})
var shown := Wildgrass.shops.open(&"collector", {"background": false})

# Pokémon.
Wildgrass.shops.stock_pokemon(&"farmer", [{"species": &"miltank", "level": 25, "price": 3500}])
Wildgrass.shops.open_pokemon(&"farmer")
```

- `open(goods, options)` opens the `shop` screen and returns it (`null` if
  nothing is to show, logged when the shop is unknown); its `result`, once
  closed: the items bought, each once, in order, and whether it sold out.
  `goods`: item ids, or a limited shop's id. Options: `prices`
  (id → price), `background` (true).
- `open_pokemon(goods, options)`: the same screen with Pokémon; `goods`:
  entries (`{species, price, level, form, …}`, any field of
  `Wildgrass.pokemon.make()`), or a limited Pokémon shop's id; `prices`
  (species → price) over a shop's.
- `stock(shop, counts, replace := false)`, `unstock(shop, counts)` (an id
  with no count: all of it), `stock_of(shop)` (id → count, in order),
  `stock_pokemon(shop, entries, replace := false)`,
  `unstock_pokemon(shop, entries)`, `pokemon_stock_of(shop)`, `has(shop)`.
  The reference's rules: counts added, a missing count 1, an item not
  consumed 1, Pokémon one entry per species and form sorted by number.
- `sell_price(id)`: what the bag pays for one (`sell_rate` × the price,
  rounded down).
- Saved: a part `shops` of the save (the stocks).

### The `shop` screen

`WgShopScreen` (`shop_screen.tscn`, replaceable as every screen): the
goods' lines (an item's icon, name and price; a Pokémon's icon, name and
price), the one under the cursor below (name, description or level and
category, held in the bag, left in stock), the money. A fixed pool of
lines, filled again as the cursor moves: never a node per good. It asks
through the dialogue, as the bag screen does, in the reference's order and
words (above), each a `wg.shop.*` key.

Buying, as the reference, with one change: the number asked goes from 1 to
the most, starting at 1, cancel leaving it, as the engine already asks how
many for an item's use (the reference starts at 0, and 0 does nothing).

### Selling: the bag's `sell` mode

`Wildgrass.screens.open(&"bag", {"mode": &"sell"})`: the pockets of the bag
config's `sell_pockets` (empty: all but those that reveal and the
registered one, which is Studio's five), each line's selling price shown,
the action "Sell", the reference's words and steps. A game's event asks
Buy or Sell itself, as the Sample's.

### A number's cost

`Wildgrass.dialogue.ask_number(text, {"max": n, "cost": price})`: the box
shows the cost of the number beside it, `wg.money.amount` of number × cost,
again as it changes. The engine's box gets a `Cost` label in its number;
Studio's look draws `numin_bg`'s last part (94, 0, 68, 44) with the amount,
2 pixels in, as the reference.

### Money as the language writes it

Every amount of money the engine writes (`{money}`: the box's money, the
shop's prices, costs, earnings) goes through one place,
`Wildgrass.texts.money(amount)`, which groups the digits by the key
`wg.number.group`: the game's separator for the language shown ("," in
English, a narrow no-break space in French); its words empty or missing:
digits only. A Studio project's comes from its own codes (`002C` → ",",
`E07F` → U+202F). Whether to group at all is Ludovic's call (questions).

### Events

- `WgEventShop` (`goods`: item ids, `prices`): opens the shop; the list
  waits until it closes. Like Shop Processing it only opens it: a game
  that wants the result opens the shop from a script. The importer turns
  302 and its 605 lines into one, and no longer reports them.

### Sounds

- `buy`: a purchase (Studio's `buy`). The reference's `shop` sound is never
  played; it stays a named sound for games.

### The Studio layer

- Words for scripts, in a helper of the script context
  (`studio_shop_words.gd`, the context being at 989 lines):
  `open_shop(list, prices := {}, show_background := true)`, which waits
  and writes `TMP1` as the reference (-1, 0, 1, 2, 3);
  `add_limited_shop`, `add_items_to_limited_shop`,
  `remove_items_from_limited_shop`; `pokemon_shop_open`,
  `add_new_pokemon_shop`, `add_pokemon_to_shop`, `remove_pokemon_from_shop`
  and their Pokémon `TMP1`; `shop` as `PFM.game_state.shop`
  (`create_new_pokemon_shop`, `refill_pokemon_shop`, `shop_list(symbol)`,
  `pokemon_shop_list(symbol)`); `sell_items()` for `GamePlay::Bag.new(:shop)
  .main`; `has_items_to_sell()` for the cashier's
  `each_data_item.none? { |item| item.price > 0 && $bag.contain_item?(…) }`.
- Texts: the `wg.shop.*` keys on Studio's lines (11:9, 23–36, 94; 22:170–174;
  9000:155; 9003:0–1); `wg.number.group` from its codes.
- The look: `WgStudioShopScreen`, the reference's pictures and places (the
  money window at 7, 4; the list's buttons at 128, 30 every 38, the chosen
  one 14 to the left; the arrow at 105, 79; the description at 7, 144; the
  scroll bar at 310, 33; the banner by language; the generic background
  unless `show_background: false`), the list sliding over 3 frames; the
  bag's `sell` mode drawn as the reference's `shop` mode (its price at 140,
  1 of the compact info, "Sell" on its key).

### How it loads and builds, against the reference

| | Reference | Engine |
|---|---|---|
| The screen | made at each opening, disposed at closing | the scene read once (`load()` in the screens' thread), an instance per opening, its line pool fixed |
| Pictures | image cache, once per run | the look's cache, once per run |
| The list | worked out at opening and after each purchase | the same, from the items read at start |
| Icons | set on 3 buttons at each move | the items' icons, loaded once each, set on the pool's lines |
| Stocks | game state, saved | `Wildgrass.shops`, saved |

## Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `shops` config `sell_rate` | 0.5 | 0.5 | none yet |
| `shops` config `bonus` | `{"kind": "ball", "every": 10, "item": "premier_ball"}` | the same | none yet |
| `bag` config `sell_pockets` | `[]`: all but those that reveal and the registered | Items, Balls, Medicine, TMs, Berries (by the rule) | none yet |
| `audio` named sound `buy` | silent | Studio's `buy` | none yet |
| key `wg.number.group` | the game's; none: digits only | from Studio's codes | none yet |
| screen `shop` | `shop_screen.tscn` | `WgStudioShopScreen` | none yet |
| `ask_number` option `cost` | none | — | — |

## Questions for Ludovic

1. **Group the digits of money?** The reference writes "$12000"; Studio's
   texts carry a separator it ignores. (a) As the reference: digits only.
   (b) As the language writes it: "$12,000", "12 000 $", the separator
   from Studio's own codes. Recommended: (b), as the texts' design
   announced, the engine with no separator unless the game gives one.
2. **The number asked from 1, cancel leaving** (as the engine's item uses),
   rather than the reference's from 0? Recommended: yes, one way for every
   number asked.
3. **11:94's erased count** ("So  Poké Ball..."): keep it as the reference
   shows it, or fill it with 1 ("So 1 Poké Ball...")? Recommended: keep it.

## Pull requests

1. Money as the language writes it (`texts`), if (b).
2. A number's cost (`dialogue`, the box; Studio's `numin_bg` part).
3. The shops service, the `shop` screen for items, Shop Processing, the
   save part, the `buy` sound; spec page `shops.md` (prefix `SHP`).
4. Selling: the bag's `sell` mode.
5. The Pokémon shop.
6. The Studio layer: words, texts, the look of the shop and of the bag's
   `sell` mode.

Files outside `bag/` and the shops: `dialogue/dialogue.gd`,
`dialogue/message_box.gd` and `studio/look/studio_message_box.gd` (2),
`texts/` (1), `events/commands/` and `studio/studio_event_commands.gd`
(3), `studio/studio_script_context.gd` (one line to its helper, 6).

## Tests

The service and the screens in a sandbox, both paths (a plain project and
a Studio one): the list's rules (price 0, held, unknown, empty), each step
of buying and selling with its words, the most asked, the bonus, a
limited shop's counts and save, the Pokémon shop's party and box and no
room, the number's cost, money grouped by language, the Studio words'
`TMP1`. Each feature checked by mutation. In the Sample: the cashiers, the
three sellers and the farmer played by `play.gd`.
