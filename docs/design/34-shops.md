# Feature 34 — Shops

Status: approved by Ludovic, 2026-12-10; money as the language writes it,
a number's cost, the shops for items and for Pokémon and selling are
built (TXT-019, MSG-080, SLK-030, SHP); the Studio layer is left.

Buying items and Pokémon in shops and selling items from the bag. As the
reference's: its rules, its words, its look in a Studio project; better
where it is wrong (the spec's Why lines, `shops.md`). It takes what is left of the bag's design
("Shops"), the introduction's ("The shops") and Studio's look (the bag's
price, the number's cost).

Not here: Poké Miles and Battle Points (the reference has their words and
no shop that takes them), the mouse. Pokémon Mirage has no shops yet: no
value of it to keep.

## What the reference does

### The Pokémon shop

- `pokemon_shop_open(list, prices, params, show_background: true)`: a list
  of species with their prices and their Pokémon (a level, or a hash: level,
  form, shiny…); or the symbol of a limited Pokémon shop, its prices then a
  hash species → price over its own.
- A limited Pokémon shop: `add_new_pokemon_shop` (or
  `PFM.game_state.shop.create_new_pokemon_shop`), `add_pokemon_to_shop`
  (`refill_pokemon_shop`), `remove_pokemon_from_shop`.
- Leaving: `TMP1` 0 if nothing bought, 1 one species (or the same twice), 2
  if the first two differ.

### Selling

- The Sample's cashier asks Buy, Sell, Quit (11:0, 11:1, 11:2) and opens
  the shop or the bag; it checks first whether the player has money
  (RPG Maker's condition on gold) or anything to sell (a script).

### How it loads and builds

- Each opening makes a new scene: the generic background (unless
  `show_background: false`), the money window, the banner
  (`shop/banner_<language>`, else `_en`), three buttons each with its icon,
  the arrow, the description window, the scroll bar; disposed at closing.
  Their pictures come from the image cache, read once per run.
- The list and its prices are worked out at opening and again after each
  purchase, from the items' data in memory; the icons of the three
  buttons are set again at each move.

## What we do

### The service and the screen

Built (SHP): `Wildgrass.shops.open()`, `lines()`, `most()`, `stock()`,
`unstock()`, `stock_of()`, `has()`, the save part `shops`, the `shop`
screen for items (`bought`, `sold_out`), `WgEventShop` and Studio's 302,
the `buy` sound; selling, the bag's `sell` mode (`sell_price()`,
`most_sold()`, `sell()`, `sell_rate`, `sell_pockets`); Pokémon shops
(`open_pokemon()`, `pokemon_lines()`, `stock_pokemon()`,
`unstock_pokemon()`, `pokemon_stock_of()`, `has_pokemon()`, refused with no
room: `wg.shop.no_room`). `open()` and `open_pokemon()` return the screen,
or null; a script awaits its `closed`.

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
  9000:155; 9003:0; `no_room` on 55:16, "There's no room for another
  Pokémon…": 9003:1 says the shop is unavailable, not that there is no
  room).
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
| `shops` config `sell_rate` | 0.5 (built) | 0.5 | none yet |
| `bag` config `sell_pockets` | `[]`: all but those that reveal and the registered (built) | Items, Balls, Medicine, TMs, Berries (by the rule) | none yet |
| `audio` named sound `buy` | silent (built) | Studio's `buy` | none yet |
| screen `shop` | `shop_screen.tscn` (built) | `WgStudioShopScreen` | none yet |

## Ludovic's choices (2026-12-10)

1. **Money grouped as the language writes it**: "$12,000", "12 000 $",
   the separator from Studio's codes; with none given, digits only.
   Built: TXT-019.
2. **The number asked from 1** to the most, starting at 1, cancel leaving.
3. **11:94's count filled**: "So 3 Poké Balls...".

## Pull requests

1. Money as the language writes it (`texts`): built.
2. A number's cost (`dialogue`, the box; Studio's `numin_bg` part): built.
3. The shops service, the `shop` screen for items, Shop Processing, the
   save part, the `buy` sound; spec page `shops.md` (prefix `SHP`): built.
4. Selling: the bag's `sell` mode: built.
5. The Pokémon shop: built.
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
room, the number's cost, the Studio words'
`TMP1`. Each feature checked by mutation. In the Sample: the cashiers, the
three sellers and the farmer played by `play.gd`.
