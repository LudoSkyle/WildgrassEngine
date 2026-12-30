# Shops

This page states what the engine does for shops today, and why where it
differs from the reference. How to use them: the wiki's
[Open a shop](../wiki/Open-a-shop.md).

## What a shop shows

### SHP-001 A shop shows its known goods at their prices, or those given; not one at 0, nor one not consumed already held

Its goods are item ids, or a limited shop's id. A price given (by id)
replaces the item's. An unknown item is left out and logged by the items
service.

- **Given** a Poké Ball, an Antidote with no price, an unknown Nugget, a
  Potion, the Bell and TM06, **when** their lines are read, **then** the
  Poké Ball, the Potion, the Bell and TM06 at their prices, and the Nugget
  logged.
- **Given** the Antidote priced 50 and the Potion 0, **then** the Antidote
  shows and the Potion does not.
- **Given** the Bell (not consumed) and a Potion in the bag, **then** the
  Potion shows and the Bell does not.

Tests: `tests/shops/shops_test.gd::test_a_shop_shows_its_known_goods_at_their_prices_or_those_given`

Why: the reference drops an unknown item in silence; we log it.

### SHP-002 A shop unknown, or with nothing to show, opens nothing

- **Given** no limited shop `collector`, **when** it is opened, **then**
  nothing opens and it is logged.
- **Given** a shop of an Antidote with no price, **when** it is opened,
  **then** nothing opens.

Tests: `tests/shops/shops_test.gd::test_opening_a_shop_unknown_or_with_nothing_to_show_opens_nothing`

Why: the reference stops the game on a limited shop never made; we log it
and open nothing, as for a shop with nothing to show.

### SHP-003 The screen shows the goods and their prices, the money, and the good under the cursor

Below the list: the good's icon, name and description, how many the bag
holds, and in a limited shop how many are left. Up and down go round the
list, the rows in view following the cursor. Without its `background`,
the screen's backdrop is hidden.

- **Given** $12,000 and two Poké Balls held, **when** a shop of five goods
  opens, **then** four rows show, the money "$12,000", and "Poké Ball",
  its description and "In bag: 2" below; up shows the Antidote, the last.
- **Given** money added while it is open, **then** the money shown follows.

Tests: `tests/shops/shop_screen_test.gd::test_the_shop_shows_its_goods_the_money_and_the_good_under_the_cursor`,
`tests/shops/shop_screen_test.gd::test_a_shop_opened_without_its_background_hides_it`

### SHP-038 The pointer puts the cursor on a line, a click buys it; the wheel moves, the right button leaves

Hover acts on a move of the pointer only, on the line the row shows,
never while buying. A click is confirm on that line. The wheel and the
right button are the up, down and cancel keys (feature 45).

- **Given** five goods, **when** the pointer moves onto the third row,
  **then** the Bell, with the cursor sound, once; the wheel down twice,
  the Antidote, the rows a line down; onto the first row, the Potion; a
  click there asks "How many Potions?", with the confirm sound; the
  pointer onto another row meanwhile moves nothing.
- **Given** three goods, **when** the pointer points past the list, or
  clicks before it, **then** nothing; a click on the second row at once
  asks "How many Potions?".
- **Given** a shop, **when** the right button is pressed, **then** it
  closes.

Tests: `tests/shops/shop_screen_test.gd::test_the_pointer_puts_the_cursor_on_a_line_a_click_buys_it`,
`tests/shops/shop_screen_test.gd::test_a_click_buys_the_line_under_it_none_past_the_list`,
`tests/shops/shop_screen_test.gd::test_the_right_button_leaves_the_shop`

Why: the reference reads only the wheel, its hover off as "not
practical": it acted on every frame. The engine's acts on a move only,
as the bag's (BAG-062).

## Buying

### SHP-004 A good the money does not pay for, or the bag cannot take, is refused

- **Given** $100, **when** a Poké Ball at 200 is chosen, **then** "Not
  enough money." and nothing is asked.
- **Given** the bag at its most of Poké Balls, **then** "The bag takes no
  more of it."

Tests: `tests/shops/shop_screen_test.gd::test_a_good_the_money_does_not_pay_for_or_the_bag_cannot_take_is_refused`

### SHP-005 An item consumed asks how many from 1, its cost beside it, then Yes or No

The most is what the money pays for, no more than the bag still takes,
nor than is left in a limited shop. Cancel or No buys nothing. The
question is given `{vowel}`: whether the name begins with a vowel, for a
language's article.

- **Given** $1,000, **when** Poké Balls at 200 are chosen, **then** "How
  many Poké Balls?" with 1 and "$200"; up twice, 3 and "$600"; then "3
  Poké Balls for $600?".
- **Given** $500, **when** down is pressed on 1, **then** 2, the most.
- **Given** French words "Combien {vowel?d'|de }{item} ?", **when** Poké
  Balls then Antidotes are chosen, **then** "Combien de Poké Balls ?" and
  "Combien d'Antidote ?".

Tests: `tests/shops/shop_screen_test.gd::test_buying_asks_how_many_with_their_cost_then_yes_the_money_taken_after_thanks`,
`tests/shops/shop_screen_test.gd::test_how_many_says_whether_the_name_begins_with_a_vowel_for_an_article`,
`tests/shops/shop_screen_test.gd::test_the_most_asked_is_what_the_money_pays_for_down_from_1_goes_to_it`,
`tests/shops/shop_screen_test.gd::test_no_and_cancel_buy_nothing`,
`tests/shops/shops_test.gd::test_the_most_one_may_buy_is_what_the_money_pays_for_the_bag_takes_and_is_left`

Why: the reference's number starts at 0, and 0 does nothing; ours goes
from 1, cancel leaving it, as every number the engine asks. Chosen by
Ludovic, 2026-12-10.

### SHP-006 Bought: "thank you", then the money taken, the `buy` sound, the items in the bag without a jingle

- **Given** three Poké Balls chosen and Yes, **when** "Thank you." is
  read, **then** $600 is taken, `buy` sounds, the bag holds three, and
  "In bag: 3" shows.

Tests: `tests/shops/shop_screen_test.gd::test_buying_asks_how_many_with_their_cost_then_yes_the_money_taken_after_thanks`

### SHP-007 An item not consumed is bought one at a time, its count said; a TM by its number and move

Once held, it leaves the list; the cursor keeps its line.

- **Given** $4,000, **when** the Bell is chosen, **then** "1 Bell for
  $500?"; bought, the list shows TM06 and the Potion, TM06 under the
  cursor; chosen, "TM06 Toxic for $3,000?".

Tests: `tests/shops/shop_screen_test.gd::test_an_item_not_consumed_is_bought_one_at_a_time_then_leaves_the_list`

Why: the reference leaves the count of this line empty ("So  Bell..."); we
fill it. Chosen by Ludovic, 2026-12-10.

### SHP-008 Ten balls bought at once bring a bonus item for every ten

The shops config's `bonus`: the kind that earns it, how many earn one, the
item given (a Premier Ball); empty, none. Given only if the bag takes it.

- **Given** the bonus of a Premier Ball every ten balls, **when** 21 Poké
  Balls are bought, **then** "And 2 Premier Balls as a gift." and two
  Premier Balls; ten Potions, or ten balls with no bonus, none.

Tests: `tests/shops/shop_screen_test.gd::test_ten_balls_bought_at_once_bring_a_premier_ball_for_every_ten`

### SHP-009 The screen keeps what was bought, each once, and whether it closed sold out

- **Given** a limited shop of a Potion and three Poké Balls, **when** the
  Potion, one Poké Ball, then the two left are bought, **then** it closes
  itself, `bought` [Potion, Poké Ball] and `sold_out`.
- **Given** a shop, **when** it is left by cancel, **then** nothing
  bought, not sold out.

Tests: `tests/shops/shop_screen_test.gd::test_a_limited_shop_says_what_is_left_counts_it_down_and_closes_sold_out`,
`tests/shops/shop_screen_test.gd::test_the_shop_shows_its_goods_the_money_and_the_good_under_the_cursor`

## Limited shops

### SHP-010 A limited shop adds the counts stocked: one when none is given, one for an item not consumed

`replace` empties it first. Its lines keep the order stocked.

- **Given** Potions 3, Poké Balls 10, the Bell 4 stocked, **when** the
  Potion and the Bell are stocked again with no count, **then** Potions
  4, Poké Balls 10, the Bell 1.
- **Given** that shop, **when** Poké Balls 2 are stocked with `replace`,
  **then** only Poké Balls 2.

Tests: `tests/shops/shops_test.gd::test_a_limited_shop_adds_counts_one_when_none_and_one_for_an_item_not_consumed`

### SHP-011 Unstocking takes counts away, all of an item given with no count; an item at 0 leaves

- **Given** Potions 3, Poké Balls 10, **when** one Potion and ten Poké
  Balls are taken, **then** Potions 2 and no Poké Balls.

Tests: `tests/shops/shops_test.gd::test_unstocking_takes_counts_away_all_of_an_id_alone_an_item_at_0_leaves`

### SHP-012 A limited shop says what is left, sells no more, and counts down

- **Given** one Potion left, **when** it is chosen, **then** "Left: 1"
  shows and the number asked goes no higher than 1; bought, the Potion
  leaves the shop.

Tests: `tests/shops/shop_screen_test.gd::test_a_limited_shop_says_what_is_left_counts_it_down_and_closes_sold_out`

### SHP-013 The stocks are saved with the game; a save without them has none

- **Given** a shop stocked, **when** saved, reset and restored, **then**
  the same stock; restored from a save with none, or broken, no shop.

Tests: `tests/shops/shops_test.gd::test_the_stocks_are_saved_and_restored_an_old_save_has_none`

## Events

### SHP-014 An event's shop waits until it closes; one with nothing to show lets the list go on

- **Given** an event opening a shop then setting switch 9, **when** it
  runs, **then** the shop shows and switch 9 waits until it closes.

Tests: `tests/shops/shop_screen_test.gd::test_an_event_s_shop_waits_until_it_closes`,
`tests/shops/shop_screen_test.gd::test_an_event_s_shop_with_nothing_to_show_opens_nothing_the_list_going_on`

### SHP-015 Studio's Shop Processing and its goods are a shop of its items

Its 605 lines are its goods; weapons and armors are left out.

- **Given** 302 with item 4, then 605 lines of a weapon and item 17,
  **when** read, **then** one shop of items 4 and 17.

Tests: `tests/studio/events_test.gd::test_shop_processing_is_a_shop_of_its_items_its_goods_lines_taken_with_it`

Why: the reference reads every good's number as an item's, a weapon's or
an armor's too; a Studio project has none of those.

## Selling

### SHP-016 An item sells for the shops config's `sell_rate` of its price, rounded down: half

- **Given** a Poké Ball at 200, a Potion at 300, an Antidote at 51 and a
  Premier Ball with no price, **when** their selling prices are read,
  **then** 100, 150, 25 and 0; the Antidote at 1, 0.
- **Given** a `sell_rate` of 0.29, **then** an item at 100 sells for 29.

Tests: `tests/shops/sell_test.gd::test_an_item_sells_for_half_its_price_rounded_down`

### SHP-017 The bag's `sell` mode shows the `sell_pockets`, by default all but the key items and the Favourites, each item's selling price below

The key items' pocket is the one that `reveal`s; the `pockets` asked
are shown, it too. With no shops service, it is logged and nothing opens.

- **Given** Key Items that reveal, **when** the bag opens to sell,
  **then** Medicine and Berries, "$150" below the Potion; on the Cancel
  line, no price; in another mode, none.
- **Given** `sell_pockets` Key Items, **then** only Key Items, "$250"
  below the Bell.
- **Given** the pockets Key Items and Medicine asked, **then** both.

Tests: `tests/shops/sell_test.gd::test_the_sell_mode_shows_the_pockets_but_the_key_items_and_each_price`,
`tests/shops/sell_test.gd::test_selling_with_no_shops_service_opens_nothing`

### SHP-018 Selling asks how many from 1, the money beside it, then Yes or No; Yes: the items leave the bag, the money comes

The most is what the bag holds, no more than the money still takes.
Cancel or No sells nothing. The question is given `{vowel}`, as buying's.

- **Given** three Potions, **when** one is chosen, **then** "How many
  Potions will you sell?" with 1 and "$150"; up, 2 and "$300"; then "I
  can pay $300. Would that be OK?"; Yes, "Turned over the Potions and
  received $300.", one Potion left and $300.
- **Given** one Potion left, **when** up is pressed on 1, **then** 1; No,
  then cancel, sell nothing.
- **Given** French words "Combien {vowel?d'|de }{item} ?", **when** the
  Antidote is chosen, **then** "Combien d'Antidote ?".

Tests: `tests/shops/sell_test.gd::test_selling_asks_how_many_from_1_with_the_money_then_yes_the_money_comes`,
`tests/shops/sell_test.gd::test_how_many_says_whether_the_name_begins_with_a_vowel`,
`tests/shops/sell_test.gd::test_the_most_sold_is_what_the_bag_holds_no_more_than_the_money_takes`

Why: the reference's number starts at what the bag holds, and 0 does
nothing; ours goes from 1, cancel leaving it, as buying's. Chosen by
Ludovic, 2026-12-10.

### SHP-019 An item at a selling price of 0 is refused; the money at its most, the buzzer

- **Given** an Antidote with no price, **when** it is chosen, **then**
  "Antidote? Oh no, I can't buy that."
- **Given** the money at its most, **when** a Potion is chosen, **then**
  the `buzzer` sounds alone and nothing is asked.

Tests: `tests/shops/sell_test.gd::test_an_item_at_0_cannot_be_sold_the_money_full_buzzes`

Why: the reference adds the money past any most; the bag's money stops at
its `max_money`, so selling would lose it.

## Another currency

A shop, or the bag open to sell, may be opened with a `currency` (points,
tokens): the game's own shops service then answers what the player has,
pays, earns and may have at most, and the words that name the money
(`money()`, `pay()`, `earn()`, `max_money()`, `money_text()`). Without
one, all is the bag's money.

### SHP-039 A shop is paid in the currency it is opened with, the money untouched

- **Given** 10 tokens and $1,000, **when** a Poké Ball at 3 tokens is
  chosen, **then** "10 tokens", "3 tokens" in the list and beside the
  number, 3 the most; bought, 1 token and $1,000; again, the game's "not
  enough".
- **Given** Eevee at 6 tokens, **then** the same with a Pokémon.
- **Given** an event's shop command with the currency, **then** its shop
  is in it.

Tests: `tests/shops/currency_test.gd::test_a_shop_s_currency_is_shown_asked_and_taken_the_money_untouched`,
`tests/shops/currency_test.gd::test_a_pokemon_is_paid_in_the_shop_s_currency_or_refused`,
`tests/shops/currency_test.gd::test_an_event_s_shop_opens_in_its_currency`

### SHP-040 The currency is that of the shop open, whatever shows over it, and goes with it

`Wildgrass.shops.currency` is read from the screens open, never kept.

- **Given** a shop in tokens closed, or freed, **when** another opens
  with no currency, **then** it is paid in money; as `closed` is emitted,
  it is money already.
- **Given** a message over the shop, or a screen the purchase opens,
  **then** the currency is still the shop's, until it closes.
- **Given** a shop in money over one in tokens, **then** money, and tokens
  again once it closes.
- **Given** the money changing under a shop in tokens, **then** the
  tokens still show.

Tests: `tests/shops/currency_test.gd::test_once_the_shop_is_closed_or_freed_the_next_one_is_in_money`,
`tests/shops/currency_test.gd::test_the_currency_holds_under_a_message_and_a_screen_the_purchase_opens`,
`tests/shops/currency_test.gd::test_a_shop_over_another_has_its_own_currency_then_the_first_s_is_back`,
`tests/shops/currency_test.gd::test_the_money_changing_under_a_shop_in_tokens_still_shows_the_tokens`

### SHP-041 The bag sells in the currency it is opened with, up to its most

- **Given** 10 tokens, 17 at most, and Potions selling at 3, **when** one
  is chosen, **then** 2 is the most; sold, 16 tokens and the money as it
  was; chosen again, the buzzer.

Tests: `tests/shops/currency_test.gd::test_the_bag_sells_in_its_currency_up_to_its_most`

### SHP-042 A payment refused at the last moment gives nothing, and says so

- **Given** a limited shop, **when** the payment is refused after "thank
  you", **then** "not enough" is said, nothing is given, and its stock is
  as it was.

Tests: `tests/shops/currency_test.gd::test_a_payment_refused_at_the_last_moment_gives_nothing_and_keeps_the_stock`

### SHP-043 A currency with the engine's own service is paid in money, told once

- **Given** no service of the game's, **when** two shops open in tokens,
  **then** they take money, and the log says so once.

Tests: `tests/shops/currency_test.gd::test_the_engine_s_own_service_takes_money_for_a_currency_told_once`

Why: a game may forget to name its service, and its shop would take the
money without a word. Chosen 2026-12-29.

## Pokémon shops

### SHP-020 A Pokémon shop shows its known species at their prices, or those given; not one at 0

Its goods are entries `{species, price, level, form, …}` (`level` 5 if
none; any option of the maker), or a limited Pokémon shop's id. A price
given is by species. An unknown species is left out and logged.

- **Given** Pikachu at 2,500 at level 50, Meowth's form 1 at 500 at level
  15, an unknown species and Eevee with no price, **when** their lines
  are read, **then** Pikachu and Meowth, the unknown one logged.
- **Given** Pikachu priced 2,000, Meowth 0 and Eevee 9, **then** Pikachu
  at 2,000 and Eevee at 9, at level 5.

Tests: `tests/shops/pokemon_shop_test.gd::test_a_pokemon_shop_shows_its_known_species_at_their_prices_or_those_given`

### SHP-021 A limited Pokémon shop keeps one entry per species and form, sorted by number then form; one stocked again adds its count only

`count` is 1 when none is given; `replace` empties it first. Unstocking
takes a count away, all of an entry given with none; one at 0 leaves.

- **Given** Eevee, two of Meowth's form 1 and two Pikachu stocked, **when**
  three Pikachu at 9 and a Meowth are stocked again, **then** Pikachu (5,
  at 2,500), Meowth, Meowth's form 1 (2), Eevee.
- **Given** that shop, **when** four Pikachu, Meowth's form 1 and an
  Eevee are taken, **then** one Pikachu and Meowth.

Tests: `tests/shops/pokemon_shop_test.gd::test_a_limited_pokemon_shop_adds_counts_one_per_species_and_form_sorted_by_number`

### SHP-022 A price given at opening a limited Pokémon shop leaves its stock's own; its lines are copies

- **Given** Pikachu stocked at 2,500, **when** its lines are read with
  Pikachu at 10, then changed, **then** read again with no price, Pikachu
  at 2,500, one left.

Tests: `tests/shops/pokemon_shop_test.gd::test_a_price_given_leaves_a_limited_shop_s_own_and_its_entries_are_copies`

Why: the reference writes the price given into the shop's saved entry,
which keeps it for every visit after.

### SHP-023 The Pokémon stocks are saved with the game; a save without them has none

- **Given** Meowth's form 1 at level 15, shiny, stocked, **when** saved
  through JSON, reset and restored, **then** the same entry, and the one
  bought from it is that Meowth.
- **Given** a save of item shops only, or broken, **then** no Pokémon shop.

Tests: `tests/shops/pokemon_shop_test.gd::test_the_pokemon_stocks_are_saved_and_a_save_without_them_has_none`

### SHP-024 The screen shows each Pokémon's name and price; below, its icon, name, level and genus, and in a limited shop how many are left

- **Given** Pikachu at level 50 and Eevee, Eevee priced 700, **when** the
  shop opens, **then** "Pikachu" "$2,500" and "Eevee" "$700"; below, Pikachu's icon,
  "Pikachu", "Lv. 50", "Mouse Pokémon"; down, "Lv. 5" and no icon.

Tests: `tests/shops/pokemon_shop_test.gd::test_the_pokemon_shop_shows_each_one_s_icon_name_price_level_and_genus`

### SHP-025 A Pokémon is bought with Yes or No, its count said; "thank you", then the money taken, the Pokémon in the party, caught

Made with its entry's options (a nickname, a form, shiny…). No sound, as
the reference.

- **Given** $3,000 and Pikachu at 2,500 named Sparky, **when** it is
  chosen, **then** "1 Pikachu for $2,500?"; Yes, "Thank you.", then $500
  left and Sparky, Pikachu at level 50, in the party, caught.
- **Given** No, **then** nothing.

Tests: `tests/shops/pokemon_shop_test.gd::test_a_pokemon_bought_says_its_count_and_price_then_joins_the_party_seen_and_caught`

Why: the reference leaves its count empty; we fill it, as SHP-007's.
Chosen by Ludovic, 2026-12-10.

### SHP-026 The party full, it goes to a box; with no room there either, "no room" and nothing taken

The money is checked first, then the room; the room again once "thank
you" is read.

- **Given** a full party, **when** Pikachu is bought, **then** it is in
  the first box, caught.
- **Given** the boxes full too, **then** "There's no room for another
  Pokémon." and the money kept; the money short as well, "Not enough
  money."

Tests: `tests/shops/pokemon_shop_test.gd::test_the_party_full_it_goes_to_a_box_with_no_box_either_nothing_is_taken`,
`tests/shops/pokemon_shop_test.gd::test_no_room_left_while_thanking_takes_nothing`

Why: the reference takes the money and the Pokémon is lost.

### SHP-027 A limited Pokémon shop counts down and closes sold out; `bought` holds each species once

- **Given** two Pikachu and an Eevee, **when** both Pikachu then the Eevee
  are bought, **then** "Left: 2" first, the shop closes itself, `bought`
  [Pikachu, Eevee], `sold_out`, the shop still made and empty.

Tests: `tests/shops/pokemon_shop_test.gd::test_a_limited_pokemon_shop_counts_down_and_closes_sold_out_each_species_bought_once`

### SHP-028 A Pokémon shop unknown, or with nothing to show, opens nothing

- **Given** no limited Pokémon shop `daycare`, **when** it is opened,
  **then** nothing opens and it is logged; Eevee with no price, nothing.

Tests: `tests/shops/pokemon_shop_test.gd::test_a_pokemon_shop_unknown_or_with_nothing_to_show_opens_nothing`

Why: the reference stops the game on a limited Pokémon shop never made.

## In a Studio project

### SHP-044 Studio's shop and message box name the currency of the shop in the game's words

- **Given** the game's service saying "Tickets" and "{money} T", **when**
  a shop opens in tickets in Studio's look, **then** its money window says
  "Tickets :" and "7 T".
- **Given** a number asked with `cost` 300 and its `cost_text` "{money}
  T", **when** it shows 0, **then** "0 T" in the number's money part.

Tests: `tests/studio/shop_look_test.gd::test_the_money_window_says_the_shop_s_currency_its_words_the_game_s`,
`tests/studio/look_test.gd::test_a_number_s_cost_is_numin_bg_s_money_part_its_amount_2_pixels_in`

### SHP-029 The shops' words are Studio's lines, their codes the engine's placeholders

Each `wg.shop.*` key says its line of Studio's texts (the table of
[texts](texts.md#every-key-the-engine-writes)); its `[VAR …]` codes say
`{count}`, `{item}`, `{money}`, `{number}`, `{move}`, the others nothing.

- **Given** Studio's English lines, **when** buying's and selling's words
  are said, **then** "Potions? Certainly. How many would you like?", "You
  want 3 Potions. That will be $900. Is that OK?", "So 1 Bell... Your
  total comes to $500, OK?", "No. 06, Toxic? That will be $3,000. OK?",
  "Turned over the Potion and received $1,500.", and the lines with no
  code as written.

Tests: `tests/studio/shop_texts_test.gd::test_buying_says_studio_s_lines_their_codes_the_engine_s_placeholders`,
`tests/studio/shop_texts_test.gd::test_selling_says_studio_s_lines_a_refused_item_said_singular`

Why: the reference leaves 11:94's count out (choice 3) and the item out of
selling's question and refusal; we fill them.

### SHP-030 French says "de" or "d’" before the item's name; one bought and one refused are said singular

The code `[VAR 1408(0000)]` of the questions how many says `{vowel?d’|de }`.
A plural branch of `wg.shop.one` and `wg.shop.cannot_sell` says its
singular.

- **Given** Studio's French lines, **when** how many Potions, then
  Antidotes, are asked, **then** "Combien de Potions vous faut-il ?",
  "Combien d’Antidotes vous faut-il ?"; selling, "Combien voulez-vous
  vendre d’Antidotes ?".
- **Given** Spanish's "te saldrá[VAR NUMBRNCH(0001,0100)]n", **when** one
  Poké Ball is bought, **then** "te saldrá"; English's refusal of the
  Bell, "I can’t buy that.".

Tests: `tests/studio/shop_texts_test.gd::test_french_says_its_article_by_the_vowel_and_one_bought_is_said_singular`,
`tests/studio/shop_texts_test.gd::test_selling_says_studio_s_lines_a_refused_item_said_singular`

Why: the reference chooses the article when buying only, with an ASCII
apostrophe; Studio's French lines write "’", selling asks the same.

### SHP-031 The count held and the count left follow their line, one space between

- **Given** "In Bag:" and "In stock : ", **when** 3 held and 2 left are
  shown, **then** "In Bag: 3" and "In stock : 2"; Korean, with no line of
  its own for the stock, English's.

Tests: `tests/studio/shop_texts_test.gd::test_the_counts_follow_their_line_spaced_once`

Why: the reference writes the number after the line (9003:0), or beside
it (11:17); one label holds both here. The engine's scene says the count
held with these words; Studio's look draws it bare beside the bag's
picture, as the reference
([Studio screens](studio-screens.md), SSC-085).

### SHP-032 A script opens a shop with `shop.open_shop()`, items by symbol or number, and waits until it closes

`shop.open_shop(goods, prices := {}, options := {})`: Studio's
`open_shop`, its keywords in `options`; `{"show_background": false}` hides
the background.

- **Given** a script opening a Poké Ball, number 17 (the Potion) and an
  Antidote, the Poké Ball at 180 and 17 at 250, without background,
  **when** it runs, **then** the Poké Ball at $180 and the Potion at $250, no background,
  and the script waits until the shop closes; with none said, the
  background shows.

Tests: `tests/studio/script_context_shops_test.gd::test_a_shop_opens_on_symbols_and_numbers_at_the_prices_given_and_waits`

### SHP-033 Leaving a shop writes `TMP1`: the items bought, 3 sold out, -1 nothing shown

`TMP1` (variable 26): 0, 1, or 2 for two items or more bought; 3 if the
shop closed itself sold out; -1 if it showed nothing. The script then
waits two ticks.

- **Given** one item bought, then three, then a shop sold out, then a shop
  of an Antidote with no price, **when** each is left, **then** `TMP1` 1,
  2, 3, -1.

Tests: `tests/studio/script_context_shops_test.gd::test_leaving_writes_tmp1_the_items_bought_or_sold_out_or_nothing_shown`,
`tests/studio/script_context_shops_test.gd::test_a_shop_opens_on_symbols_and_numbers_at_the_prices_given_and_waits`

### SHP-034 Scripts make, refill and empty limited shops

`shop.add_limited_shop(shop, items, quantities, shop_rewrite)`,
`shop.add_items_to_limited_shop(shop, items, quantities)` (1 of an item
with no quantity), `shop.remove_items_from_limited_shop(shop, items,
quantities)` (all of an item with none), `shop.shop_list(shop)`.

- **Given** Potions 2, the Bell 3 and a Poké Ball, **when** the shop is
  made, **then** 2, 1 (not consumed) and 1; 17 then a Potion added, 4; 17 twice, then a Potion,
  and all the Poké Balls taken, Potion 1 and Bell 1; rewritten with a Poké Ball, only it.

Tests: `tests/studio/script_context_shops_test.gd::test_limited_shops_are_made_refilled_and_emptied_by_scripts`

### SHP-035 A script opens a Pokémon shop with `shop.pokemon_shop_open()`; a species with no price or no param is left out

`shop.pokemon_shop_open(goods, prices, params, options := {})`:
species by symbol or national number, each param a level or Studio's
hash; or a limited Pokémon shop's symbol, then species -> price.

- **Given** 25 at 750 level 15, Eevee at 7000 `{level: 20}`, 999 (no
  species), Meowth at 500 with no param and Pikachu with no price, **when**
  the shop opens, **then** Pikachu at $750 level 15 and Eevee at $7,000
  level 20; one bought, `TMP1` 1; an unknown shop, -1.

Tests: `tests/studio/script_context_shops_test.gd::test_a_pokemon_shop_opens_on_species_with_their_prices_and_params`

### SHP-036 Scripts make, refill, rewrite and empty limited Pokémon shops

`shop.add_new_pokemon_shop` and `shop.create_new_pokemon_shop`,
`shop.add_pokemon_to_shop` and `shop.refill_pokemon_shop` (`{"pkm_rewrite":
true}` puts one in place of its species and form's),
`shop.remove_pokemon_from_shop` (the form a hash names; all with no
quantity), `shop.pokemon_shop_list(shop)`.

- **Given** a farm of Meowth (52) twice and a shiny Pikachu level 30,
  Meowth of form 1 added, then rewritten at 800 three times, **when** its
  stock is read, **then** Pikachu, Meowth, Meowth of form 1 (at 800, 3)
  in that order; form 1 all taken and one Meowth, Pikachu 1
  and Meowth 1.

Tests: `tests/studio/script_context_shops_test.gd::test_limited_pokemon_shops_are_made_refilled_and_emptied_by_scripts`

### SHP-037 A script sells with `shop.sell_items()`, once `shop.has_items_to_sell()`

`shop.sell_items()` opens the bag's `sell` mode and waits; Studio's
`GamePlay::Bag.new(:shop).main`. `shop.has_items_to_sell()` is true if the
bag holds an item a shop pays for.

- **Given** an Antidote with no price, **when** the cashier asks,
  **then** nothing to sell; the Bell
  too, something; the bag opens to sell and the script waits for it.

Tests: `tests/studio/script_context_shops_test.gd::test_selling_opens_the_bag_to_sell_and_waits_once_there_is_something_to_sell`

Why: the cashier's check asks whether an item has a price, whatever a
shop pays; this one asks what a shop pays.
