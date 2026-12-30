# Bag

This page states what the engine does for the bag, its items and berry
trees today, and why where it differs from the reference. How to use them:
the wiki's [Set up the bag](../wiki/Set-up-the-bag.md),
[Add an item](../wiki/Add-an-item.md),
[Give or take an item](../wiki/Give-or-take-an-item.md),
[Make an item usable](../wiki/Make-an-item-usable.md) and
[Plant berries](../wiki/Plant-berries.md).

## Items

### BAG-001 An item is found by its id: its file in the items folder, else a source

An item the game registers wins over a source's; a file that is no item is
logged. `ids()` lists the registered, the folder's and a listing source's
ids.

- **Given** `items/repel.tres` and a source that gives Lure, **when**
  `repel`, `lure` and `nothing` are asked for, **then** Repel comes from its
  file, Lure from the source, and `nothing` is null.
- **Given** an unknown item, **when** it is asked for twice, **then** one
  "unknown item" line is logged.

Tests: `tests/bag/items_test.gd::test_an_item_is_registered_else_a_resource_of_the_items_folder_else_a_source_s`,
`tests/studio/items_test.gd::test_a_game_item_wins_and_an_unknown_one_is_logged_once`,
`tests/bag/items_test.gd::test_an_unknown_item_is_logged_once_and_one_without_an_id_refused`,
`tests/bag/items_test.gd::test_every_item_id_known_registered_the_folder_s_and_a_listing_source_s`

### BAG-002 In a Studio project, Studio's items are the game's, read from its files or imported

See STU-057, STU-056, STU-058 and STU-068.

## Pockets and limits

### BAG-003 The pockets and limits are the `bag` config's, the engine's seven by default

- **Given** no `bag` config, **when** the pockets are read, **then** Items,
  Medicine, Poké Balls, TMs, Berries, Key Items, Favourites.
- **Given** a config with a pocket that has no id and a `max_count` of -1,
  **when** it is read, **then** that pocket is dropped, `max_count` is 99,
  and both are logged.

Tests: `tests/bag/items_test.gd::test_the_engine_s_pockets_by_default`,
`tests/bag/items_test.gd::test_pockets_and_limits_come_from_the_config`

### BAG-004 In a Studio project, the pockets are Studio's, in its order with its names

See STU-020.

## Holding items

### BAG-005 Items are added and taken all or nothing; one not consumed is held once

An item not consumed that `stacks` (Studio's) is held as many times as
given. `max_count` 0 is no limit. `held()` lists every item held, in the
order received or sorted.

- **Given** 98 Potions and a `max_count` of 99, **when** 2 more are added,
  **then** it is refused and 98 stay; taking 100 of 99 is refused too.
- **Given** a Bell, not consumed, held, **when** another is added, **then**
  it is refused.
- **Given** Potions then a Bell, **when** the Potions are all taken,
  **then** `held()` is the Bell alone.

Tests: `tests/bag/bag_test.gd::test_items_are_added_and_removed_all_or_nothing`,
`tests/bag/bag_test.gd::test_no_limit_when_max_count_is_zero`

### BAG-006 A pocket lists its items in the order received; sorted by number, by their positions

Items at one position keep the order received (BAG-067), or go by number
in a `numbered` pocket (BAG-065); the order changes as items come and go. An
item of a pocket the config lacks is held, counted, and shown in no pocket
nor found by a search, as the reference's Letters.

- **Given** a Potion (position 2), a Poké Ball, an Antidote and a Super
  Potion (both 1) received in that order, **when** Medicine is read,
  **then** Potion, Antidote, Super Potion; sorted by number, Antidote,
  Super Potion, Potion.

Tests: `tests/bag/bag_test.gd::test_a_pocket_lists_its_items_in_the_order_received_or_by_position`,
`tests/bag/bag_test.gd::test_an_item_of_a_pocket_the_config_lacks_is_held_and_shown_in_none`,
`tests/bag/bag_test.gd::test_a_pocket_s_items_follow_what_is_added_tossed_and_sorted`

### BAG-065 Sorted by number, a `numbered` pocket's items at one position go by their number, then by id, numbers counted

The engine's and a Studio project's TMs and Berries pockets are `numbered`
(BAG-068). An item's number is `data.number`; those without come after
those with one.

- **Given** TM100, TM10, HM01, TM99 and TM2 at position 0 and TM1 at -1,
  none numbered, **when** the pocket is sorted by number, **then** TM1,
  HM01, TM2, TM10, TM99, TM100.
- **Given** twenty berries at one position received out of order, **when**
  sorted by number, **then** berry 0 to berry 19.
- **Given** Pecha (151), Aguav without a number, Cheri (149) and Chesto
  (150) received in that order, **when** sorted by number, **then** Cheri,
  Chesto, Pecha, Aguav.

Tests: `tests/bag/bag_test.gd::test_tms_at_one_position_sort_by_number_tm99_before_tm100`,
`tests/bag/bag_test.gd::test_ties_go_by_id_numbers_counted_in_a_long_pocket`,
`tests/bag/bag_test.gd::test_a_numbered_pocket_s_ties_go_by_the_items_numbers`

Why: the games keep TMs and berries in their numbers' order (Cheri,
Chesto, Pecha…). Studio leaves those pockets' positions at 0, where the
reference's sort by number does nothing; a Studio item's number is the
games', and a project without numbers has its ids, read as a player reads
them ("tm99" before "tm100"). Decided for this engine: these two pockets
only, where the HMs fall left to the simplest order.

### BAG-066 The items folder's and a Studio project's items are listed by file, the numbers counted

- **Given** `tm100`, `TM200`, `tm10` and `tm99` in the items folder,
  **when** the ids are read, **then** the registered first, then tm10,
  tm99, tm100, TM200, case aside.
- **Given** Studio's `tm100.json` and `tm99.json`, **when** the ids are
  read, **then** tm99 comes before tm100.

Tests: `tests/bag/items_test.gd::test_the_folder_s_items_are_listed_numbers_counted`,
`tests/studio/items_test.gd::test_the_project_s_items_are_listed_numbers_counted`

Why: Fill the bag gives the items in this order (DBG-017); read as plain text,
TM100 came right after TM10.

### BAG-067 Sorted by number, a pocket not `numbered` keeps the order received for items at one position

- **Given** a Repel, a Honey and an Escape Rope at position 0 in Items,
  received in that order, **when** Items is sorted by number, **then**
  Repel, Honey, Escape Rope.
- **Given** Pecha (151) then Cheri (149) registered as favourites, both at
  position 0, **when** the Favourites are sorted by number, **then** Pecha,
  Cheri: that pocket is not `numbered`.

Tests: `tests/bag/bag_test.gd::test_a_pocket_not_numbered_keeps_the_order_received_at_one_position`,
`tests/bag/bag_test.gd::test_favourites_at_one_position_keep_their_order_sorted_by_number`

Why: the games' Items pocket stays in the order the player got its items,
and the reference keeps the order received where positions are alike.
Decided for this engine: by default a pocket is in the order received,
and only the pockets the games sort themselves go by number (BAG-065).

### BAG-068 A Studio project's TMs and Berries pockets are `numbered`

- **Given** a Studio project, **when** its bag config is written, **then**
  its TMs and Berries pockets are `numbered`, the others not.

Tests: `tests/studio/data_import_test.gd::test_the_bag_s_config_as_studio_s_bag_unless_the_game_has_its_own`

### BAG-007 Money stays between 0 and `max_money`

- **Given** 500, **when** 600 are spent, **then** it is refused; 200 spent
  leave 300; 5,000,000 added make 999,999; -2,000,000 added make 0.

Tests: `tests/bag/bag_test.gd::test_money_stays_between_zero_and_its_maximum`

### BAG-008 Conditions read the bag: `has:` an item, `money:` at least

See STY-014.

### BAG-009 The bag is saved whole: items in their order, money, places, registered items, info, the last battle item

A game saved before places or registered items were kept loads with none;
a broken entry keeps each known item once, at its first place. The last
item the player used in a battle (BTL-104) is saved once there is one; an
item the game no longer knows loads as none.

- **Given** 3 Potions, a Bell and 1,200 money, **when** the bag goes
  through JSON and back, **then** the same.
- **Given** a save naming an unknown key and an item twice, **when** it is
  loaded, **then** each known item is registered once, at its first place.

Tests: `tests/bag/bag_test.gd::test_the_bag_goes_through_json_and_back`,
`tests/bag/bag_test.gd::test_the_places_left_go_through_json_each_mode_its_own`,
`tests/bag/bag_test.gd::test_a_game_saved_before_places_were_kept_loads_with_none`,
`tests/bag/bag_test.gd::test_the_registered_go_through_json_each_item_once`,
`tests/bag/bag_test.gd::test_how_the_screen_shows_an_item_is_kept_and_saved_the_config_s_until_turned`,
`tests/bag/bag_test.gd::test_the_last_battle_item_goes_through_json_none_or_unknown_none`

## Receiving

### BAG-010 Every gift to the player goes through one door, `receive`: announced once, refused in silence

A message's `[give]`, a ball on a map, a script's `give_item`, a quest's
earning: each calls `Wildgrass.bag.receive`, which adds and emits `given`.
Refused (unknown, does not fit), nothing is added, nothing announced, the
bag logs nothing: the caller says so its own way.

- **Given** a Bell held once, **when** it is received again, and an unknown
  item too, **then** both answer false, nothing is added, `given` is not
  emitted and the bag logs nothing.
- **Given** a script's `give_item(&"bell")` twice, **when** it runs,
  **then** the first answers true, the second false, and `given` is
  emitted once.

Tests: `tests/bag/bag_test.gd::test_what_the_player_receives_is_announced_and_a_refusal_left_to_the_caller`,
`tests/events/scripts_test.gd::test_the_bag_s_words_give_an_item_as_any_gift_its_jingle_with_it`,
`tests/bag/give_take_test.gd::test_give_puts_items_in_the_bag_where_writing_reaches_it_in_the_game_s_voice`,
`tests/bag/item_ball_test.gd::test_taken_it_goes_in_the_bag_says_its_name_and_is_gone`,
`tests/bag/bag_test.gd::test_items_count_for_quests_and_quest_earnings_come_through_the_bag`

Why: one way to put an item in the bag (`bag.receive`); a script's
`give_item` is no second one.

### BAG-011 A gift plays its jingle, `key_item`, `tm` or `berry` by the item, and the message waits for it

As the reference picks it: `key_item` for a pocket that reveals, else
`tm` for an item of kind `tech`, else `berry` for a berry (its `data`
has a `berry`), else `item`. A role the game names no sound for
plays `item`.

- **Given** "Here.[give=potion]", **when** it is written, **then** `item`
  plays and the message stays open until it ends; a Bell of Key Items
  received plays `key_item`, not `item`.
- **Given** a TM, an Oran Berry in Items, a Bell of Key Items of kind
  `tech` with berry data, **when** each is received, **then** `tm`,
  `berry`, `key_item` play; with no `tm` nor `berry` sound named, the TM
  and the berry play `item`.

Tests: `tests/audio/roles_test.gd::test_an_item_given_plays_its_jingle_and_the_message_waits_for_it`,
`tests/audio/roles_test.gd::test_a_tm_and_a_berry_given_play_their_own_jingle_else_the_item_s`

Why: a game that names only `item` keeps a jingle for every gift, where
the reference plays nothing for a role left empty.

### BAG-012 Items count for quests; a quest's earning that would not fit stays to claim

- **Given** a quest asking 2 Potions, **when** 2 are added, **then** it is
  finished.
- **Given** its earnings of 500 money and 10 Poké Balls, 95 held of 99,
  **when** it is claimed, **then** it is refused, nothing given; with room,
  the money and the balls are given, the balls announced.

Tests: `tests/bag/bag_test.gd::test_items_count_for_quests_and_quest_earnings_come_through_the_bag`

### BAG-079 An item put back in the bag is not counted for quests

`Wildgrass.bag.put()`, for items already the player's (the PC's): it fits
as one added, all or nothing.

- **Given** a quest asking a Potion, **when** 98 are put back, **then** the
  bag holds them and the quest goes on; 2 more of 99 are refused.

Tests: `tests/bag/bag_test.gd::test_an_item_put_back_is_counted_for_no_quest_and_fits_as_one_added`

## In a message

### BAG-013 `[give]` puts items in the bag where writing reaches it, in the game's voice

The message shows no speaker, from its first letter.

- **Given** "Here.[give=potion*3] Enjoy!" said by Alix, **when** it opens,
  **then** no speaker shows and no Potion is in the bag; written, 3
  Potions are.

Tests: `tests/bag/give_take_test.gd::test_give_puts_items_in_the_bag_where_writing_reaches_it_in_the_game_s_voice`

### BAG-014 A `[give]` that does not fit, or a `[take]` of more than held, is logged and the message goes on

- **Given** a Bell held, **when** "Take it.[give=bell]" is written,
  **then** "bell x1 does not fit in the bag" is logged and the message
  ends.
- **Given** 2 Potions, **when** "[take=potion]One.[take=potion*5]" is
  written, **then** 1 is left and the second take is logged.

Tests: `tests/bag/give_take_test.gd::test_a_gift_that_does_not_fit_is_logged_and_the_message_goes_on`,
`tests/bag/give_take_test.gd::test_take_removes_items_or_nothing_when_there_are_fewer`

### BAG-015 An item of a pocket that reveals shows while written, then the message goes on by itself

Once written, the message stays `reveal_seconds` (1), the key not hurrying
it. A dialogue closed meanwhile closes the reveal too.

- **Given** a Bell of Key Items, **when** "[give=bell]You got the Bell!" is
  written, **then** the Bell's icon shows on the `item_reveal` screen;
  written, the key does nothing, and after 1 s the message ends and the
  screen closes.

Tests: `tests/bag/give_take_test.gd::test_an_item_of_a_reveal_pocket_shows_while_written_then_goes_on_by_itself`,
`tests/bag/give_take_test.gd::test_a_reveal_closes_with_its_dialogue`

### BAG-061 The tag `[reveal=id]` shows an item without giving it

The item shows on the `item_reveal` screen as a gift's does (BAG-015),
from the moment the tag is written; the bag keeps what it holds. An item
the game has not is logged, and the message goes on. A reveal may fade in
and out (`fade_seconds`): it closes at once for its message, its picture
fading out after, then goes.

- **Given** a Potion, **when** "[reveal=potion]A potion." is written,
  **then** the Potion shows and the bag still holds none.
- **Given** no item "nothing", **when** "[reveal=nothing]Nothing." is
  written, **then** "cannot reveal 'nothing': no such item" is logged.
- **Given** a reveal fading in 0.2 s, **when** 0.1 s passes, **then** it
  shows half; closed, it is closed at once and freed 0.2 s later.

Tests: `tests/bag/give_take_test.gd::test_the_reveal_tag_shows_an_item_without_giving_it`,
`tests/bag/give_take_test.gd::test_a_fading_reveal_fades_in_and_out_then_goes`

### BAG-064 Over a reveal, a click anywhere is its message's confirm key, the pointer's keys its own

The message box below takes the pointer through the reveal: a left click
anywhere is the confirm key, the wait of BAG-015 kept; the right button
and the wheel are the message's keys, as on its choices. Fading out, the
reveal lets the pointer through.

- **Given** "[give=bell]You got the Bell!" written, **when** the screen is
  clicked, **then** the message is shown whole; clicked again, it still
  waits its second.
- **Given** a question asked over a reveal, **when** the wheel turns down,
  **then** the second choice is selected; a click answers it.

Tests: `tests/bag/give_take_test.gd::test_a_click_anywhere_on_a_reveal_is_its_message_s_confirm_key_its_wait_kept`,
`tests/bag/give_take_test.gd::test_over_a_reveal_the_wheel_and_the_right_button_are_its_message_s_keys`,
`tests/bag/give_take_test.gd::test_a_fading_reveal_fades_in_and_out_then_goes`

## Found on a map

### BAG-016 A visible item ball blocks its cell; an invisible one shows nothing and blocks nothing

An invisible one is found by facing it, as a visible one.

- **Given** a ball on the cell ahead, **when** the player steps, **then**
  it cannot; made invisible, it is hidden and the step is free.
- **Given** an invisible ball of a Potion ahead, **when** the player
  interacts, **then** "Found Potion!" and the Potion is in the bag.

Tests: `tests/bag/item_ball_test.gd::test_a_visible_ball_blocks_its_cell_and_an_invisible_one_does_not`,
`tests/bag/item_ball_test.gd::test_an_invisible_ball_is_found_by_facing_it`

### BAG-017 Taken, a ball's item goes in the bag, its text names it, and the ball is gone for good

`{item}` is its plural past one. A full bag says `full_text`, logs nothing,
and the ball stays.

- **Given** a ball of 3 Potions, **when** the player interacts with it,
  **then** 3 Potions are in the bag, "Found Potions!" is said, its local
  flag `taken` is set, and the ball is gone, on every load of its map.
- **Given** 99 Potions, **when** a ball of one is taken, **then** "No room
  for Potion.", nothing logged, and the ball stays.

Tests: `tests/bag/item_ball_test.gd::test_taken_it_goes_in_the_bag_says_its_name_and_is_gone`,
`tests/bag/item_ball_test.gd::test_one_says_its_singular_name_and_a_full_bag_leaves_it_there`,
`tests/bag/item_ball_test.gd::test_a_ball_taken_is_gone_from_its_map_on_every_load`,
`tests/bag/item_ball_test.gd::test_a_child_of_a_ball_may_bear_any_name`

## Using an item

### BAG-018 Using an item runs its use, found by its id else its kind; a consumed item used leaves the bag

A use may be awaited; one that says false uses nothing up. An item with no
use is not used.

- **Given** 2 usable Potions whose use says true, **when** one is used,
  **then** 1 is left; a use saying false leaves it.
- **Given** a use for the kind `constant_heal` and another for the id
  `potion`, **when** the Potion's use is looked for, **then** the id's.

Tests: `tests/bag/bag_test.gd::test_using_an_item_does_what_its_use_says_and_takes_a_consumed_one`,
`tests/bag/items_test.gd::test_a_use_is_found_by_the_item_s_id_else_its_kind`

### BAG-019 An item for a Pokémon opens the party to choose; one it cannot help says so

It leaves the bag as many times as its use says; cancelled, or with no
Pokémon, nothing is used.

- **Given** Pichu at full HP and Eevee hurt, **when** a Potion is used,
  **then** the party asks "Use on which Pokémon?", Pichu UNABLE, Eevee
  ABLE; Pichu says "It won't have any effect.", Eevee "Eevee recovered 20
  HP.", and one Potion is gone.
- **Given** an empty party, **when** a Potion is used, **then** "There's no
  Pokémon." and nothing is used.

Tests: `tests/party/item_use_test.gd::test_the_bag_s_use_opens_the_party_says_who_it_helps_an_egg_unable_and_uses_it_up`,
`tests/party/item_use_test.gd::test_cancelled_nothing_is_used_and_with_no_pokemon_it_says_so`,
`tests/party/item_use_test.gd::test_an_ev_item_takes_from_the_bag_as_many_as_used`,
`tests/party/item_use_test.gd::test_an_ev_item_stops_at_its_stat_s_max_ev`

### BAG-020 A `heal` item restores HP and cures its statuses; only one that revives works on a fainted Pokémon

A share of HP gives at least 1; friendship lost stops at 0. No item works
on an egg.

- **Given** Pichu 15 HP below its most, **when** a Potion is used, **then**
  "Pichu recovered 15 HP."; badly poisoned, an Antidote: "Pichu was cured
  of poisoning.".
- **Given** Pichu fainted, **when** a Potion is offered, **then** it cannot;
  a Revive gives half its HP back.

Tests: `tests/party/item_use_test.gd::test_heal_restores_hp_and_cures_its_statuses_and_says_so`,
`tests/party/item_use_test.gd::test_a_fainted_one_only_takes_a_revive_and_an_egg_nothing`

### BAG-021 A PP item works on a move chosen on the summary, or on every move

A move it cannot help is said, and cancel goes back to the party. PP Up
adds a fifth of the base, up to 8/5; PP Max all at once.

- **Given** Pichu's Tackle at 5 PP and Growl full, **when** an Ether is
  used, **then** the summary asks which move; Growl says "It won't have any
  effect.", Tackle gets 10 PP and the Ether is gone.
- **Given** Tackle of 35 base PP, **when** PP Up is used four times,
  **then** its most is 56 and a fifth is refused.

Tests: `tests/party/item_use_test.gd::test_a_move_is_chosen_on_the_summary_one_it_cannot_help_said_and_cancel_goes_back`,
`tests/party/item_use_test.gd::test_pp_items_work_on_a_move_or_on_every_move`,
`tests/party/item_use_test.gd::test_pp_up_raises_a_move_s_pp_by_a_fifth_up_to_eight_fifths`

### BAG-022 An EV item asks how many, at most those that still change something

Never past the `pokemon` config's `max_ev_total`, nor past `max_ev` for
its stat, nor below 0; one enough is used without asking.

- **Given** `max_ev_total` 50, Pichu's HP at 25 EVs and 5 Proteins,
  **when** a Protein is used, **then** "How many Proteins would you like to
  use?" from 3; 3 used, "Pichu's base Attack rose!", Attack at 25.

Tests: `tests/party/item_use_test.gd::test_ev_items_ask_how_many_and_stop_at_the_limits`,
`tests/party/item_use_test.gd::test_an_ev_item_takes_from_the_bag_as_many_as_used`

### BAG-023 A mint changes the Pokémon's nature itself

- **Given** Pichu of another nature, **when** an Adamant Mint is used,
  **then** "Pichu's stats may have changed due to the effects of the
  Adamant Mint!" and its nature is Adamant; a second is refused.

Tests: `tests/party/item_use_test.gd::test_a_mint_changes_the_nature`

Why: the reference keeps the first nature aside; the engine changes the
nature itself.

### BAG-024 A TM teaches, a stone evolves, a Rare Candy grows, each through the party

The party notes who can (ABLE, UNABLE, LEARNED) and stays open while one
is left; a TM not consumed stays. Rare Candies ask how many, up to those
held and the levels left; cancelled, none.

- **Given** a TM of Work Up, **when** it is used on Pichu, who learns it by
  TM, **then** "Pichu learned Work Up!", and the party stays open with
  Pichu LEARNED.
- **Given** 3 Rare Candies, **when** 2 are asked for on Pichu level 10,
  **then** "Pichu grew to Lv. 11!", "Pichu grew to Lv. 12!".

Tests: `tests/party/item_use_test.gd::test_a_tm_teaches_its_move_to_one_that_learns_it_by_tm_never_an_egg`,
`tests/party/item_use_test.gd::test_the_party_says_able_unable_learned_and_stays_open_after_a_tm`,
`tests/party/item_use_test.gd::test_a_stone_works_on_one_it_makes_evolve_never_an_egg_nor_one_holding_an_everstone`,
`tests/party/item_use_test.gd::test_the_party_says_who_a_stone_works_on_and_stays_while_one_is_left`,
`tests/party/item_use_test.gd::test_rare_candies_ask_how_many_and_grow_as_many_levels`

### BAG-025 An Exp. Candy gives its experience through the party

See PKM-092 and STU-061.

### BAG-069 Honey brings a wild Pokémon of the ground out once the bag is shut; refused on ordinary ground and under a weather

Used: "{player} used the {item}.", used up; the bag and the menu shut and
a wild Pokémon of the ground the player stands on comes out, as by Sweet
Scent, a roaming one there first. No table for that ground: "There
doesn't seem to be anything here...", used up all the same. On ordinary
ground (no `encounter` tile data), outside or in, or under a weather:
"{player}! This isn't the time for that!", nothing used.

- **Given** two Honeys on the grass, **when** one is used, **then** "Red
  used the Honey.", one left, and once the screens are shut an Eevee
  comes out.
- **Given** a Honey on ordinary ground, then on the grass in fog, **when**
  it is used, **then** "Red! This isn't the time for that!" twice and
  nothing used.

Tests: `tests/party/field_moves_test.gd::test_honey_on_the_grass_is_used_up_and_brings_out_a_pokemon_once_the_bag_is_shut`,
`tests/party/field_moves_test.gd::test_honey_is_refused_on_ordinary_ground_and_under_a_weather`,
`tests/party/field_moves_test.gd::test_honey_where_no_table_fits_says_nothing_is_here_and_is_used_up`

Why: the reference's refusals; two of three wikis say Honey works in tall
grass and caves and Sweet Scent fails under a weather. None says whether
Honey is lost when nothing comes: the reference loses it. Chosen 21/12.

### BAG-070 Sacred Ash revives every fainted Pokémon of the party at once, all its HP back, its status cured

No Pokémon is chosen: "{player} used the {item}.", then "{pokemon}
recovered from fainting!" for each, eggs left out. None fainted: "{player}!
This isn't the time for that!", nothing used. Its PP come back only with
its `pp` field.

- **Given** Pichu and Rockruff fainted, Eevee hurt and an egg, **when**
  Sacred Ash is used, **then** both are revived at full HP, Eevee and the
  egg left, one Sacred Ash gone.
- **Given** no Pokémon fainted, **when** it is used, **then** not the time,
  nothing used.

Tests: `tests/party/ability_items_test.gd::test_sacred_ash_revives_every_fainted_one_fully_and_is_used_up_once`,
`tests/party/ability_items_test.gd::test_sacred_ash_with_none_fainted_is_not_for_now_and_pp_may_be_kept`

Why: the reference also restores their PP, as the second generation did;
two of three wikis say it restores HP only from the third. Chosen 21/12.

### BAG-071 An Ability Capsule swaps the first and second abilities; an Ability Patch, the hidden one and the first

The `level_up` sound, then "{pokemon} acquired {ability}!". A Capsule is
refused to an egg, a form whose two abilities are one, a Pokémon holding
its hidden ability, one whose ability is not its form's, and the species
its `refused` lists (`zygarde`, or `rockruff:own_tempo` with that ability);
a Patch to an egg and a form with no other hidden ability.

- **Given** Pichu with Static, its first, **when** a Capsule is used,
  **then** "Pichu acquired Keen Eye!" and Keen Eye is its second.
- **Given** Pichu with Keen Eye, **when** a Patch is used twice, **then**
  Lightning Rod, its hidden one, then Static, its first.

Tests: `tests/party/ability_items_test.gd::test_the_capsule_swaps_the_first_and_second_abilities_with_the_level_up_sound`,
`tests/party/ability_items_test.gd::test_the_capsule_is_refused_to_an_egg_a_hidden_ability_one_ability_and_the_listed`,
`tests/party/ability_items_test.gd::test_the_patch_swaps_the_hidden_ability_and_the_first`

### BAG-072 A mint whose nature changes the same stats as the Pokémon's is refused; one used plays the `level_up` sound

- **Given** a Hardy Pichu, **when** a Serious Mint is offered, **then** it
  would not help; an Adamant Mint would.

Tests: `tests/party/ability_items_test.gd::test_a_mint_of_the_same_stats_is_refused_and_one_used_plays_the_level_up_sound`

Why: as the reference's; no wiki says whether the games refuse it.

### BAG-073 In a Studio project, Honey, Sacred Ash, the Ability Capsule, the Ability Patch and the form items are the engine's kinds

Read by their id: `honey`, `revive_all` (its PP left), `ability` (`swap`
`first`, refused to Zygarde, Greninja and Rockruff with Own Tempo, as the
reference's) and `ability` (`swap` `hidden`); Gracidea, the Reveal Glass
and the Prison Bottle, `form` (BAG-074) for Shaymin at dawn or by day,
not frozen nor fainted, the forces of nature back and forth, and Hoopa
back and forth for 3 days (BAG-075).

- **Given** Studio's Sacred Ash, a `StatusRateHealItem` reviving, **when**
  it is read, **then** its kind is `revive_all`, `pp` false.

Tests: `tests/studio/items_test.gd::test_studio_s_items_the_reference_works_by_id_are_the_engine_s_kinds`

### BAG-074 A form item gives a listed species its form, its share of HP kept, its cry, then "changed Forme!"

The `form` kind, as the reference's Gracidea, Reveal Glass and Prison
Bottle: a Pokémon of a species in `species` takes form `form`; already in
it, it goes back to form 0 with `back`, else it is refused. Refused to an
egg, another species, a form its species has not; with `moments`, at
another moment of the day (while the day and night are followed and on);
with `not_frozen`, to a frozen one; with `not_fainted`, to a fainted one
(BAG-076). With `days`, the form lasts so many days (BAG-075). Its share
of HP is kept (fainted, it stays so), its cry plays, then "{pokemon}
changed Forme!".

- **Given** Shaymin at half HP by day, **when** Gracidea is used, **then**
  form 1, half its new HP, its cry, "Shaymin changed Forme!"; Sky, refused.
- **Given** Shaymin at night or at dusk, or frozen, **then** Gracidea is
  refused; at dawn, or the day and night not followed, it is not.
- **Given** Tornadus, **when** the Reveal Glass is used twice, **then**
  form 1, then form 0.
- **Given** Hoopa, **when** a bottle giving a form Hoopa has not is
  offered, **then** it is refused.

Tests: `tests/party/form_items_test.gd::test_gracidea_makes_shaymin_sky_its_share_of_hp_kept_its_cry_played`,
`tests/party/form_items_test.gd::test_gracidea_is_refused_by_night_frozen_fainted_to_an_egg_or_another_species`,
`tests/party/form_items_test.gd::test_the_reveal_glass_turns_tornadus_therian_and_back`,
`tests/party/form_items_test.gd::test_the_prison_bottle_unbinds_hoopa_for_3_days_and_binds_it_back`

### BAG-075 The Prison Bottle unbinds Hoopa for 3 days, and binds an Unbound Hoopa back

Its `back` and `days` 3: Confined, it is Unbound with 3 days left
(`form_days`, PKM-144); Unbound, Confined again, no day left.

- **Given** Hoopa, **when** the Prison Bottle is used, **then** form 1, 3
  days left; used again, form 0, none left, its cry each time.

Tests: `tests/party/form_items_test.gd::test_the_prison_bottle_unbinds_hoopa_for_3_days_and_binds_it_back`

Why: the reference unbinds it only, the bottle refused to Hoopa Unbound;
the main games bind it back with the bottle too. Chosen by Ludovic,
2026-12-22.

### BAG-076 Gracidea is refused to a fainted Shaymin

Its `not_fainted`, beside `not_frozen` and its moments of the day.

- **Given** a Land Shaymin at 0 HP by day, **when** Gracidea is offered,
  **then** it is refused.

Tests: `tests/party/form_items_test.gd::test_gracidea_is_refused_by_night_frozen_fainted_to_an_egg_or_another_species`

Why: the reference lets it fly fainted; a fainted Sky Shaymin is Land
again (PKM-143), so the engine refuses it, as it does frozen. Chosen by
Ludovic, 2026-12-22.

## The bag screen

### BAG-026 Every pocket shows, an empty one too; the cursor and the pockets go round

Each item with its count, one not consumed without. Up and down wrap
through a last Cancel line; left and right turn the pockets, wrapping, the
cursor on the first line of the pocket turned to. The screen follows the
bag. A config without pockets is logged, and the screen closes.

- **Given** 3 Potions and an Antidote, **when** the bag opens, **then**
  "Potion ×3", "Antidote ×1"; down twice is the Cancel line, details empty;
  down again, the Potion.
- **Given** the cursor on the Antidote, **when** the pockets are turned
  round, **then** Key Items shows "Bell" with no count, on it; from its
  Cancel line, Berries shows nothing but Cancel, back to Key Items on the
  Bell, and round to Medicine on the Potion.

Tests: `tests/bag/bag_screen_test.gd::test_it_shows_a_pocket_with_counts_and_turns_round_the_pockets_the_cursor_at_the_top`,
`tests/bag/bag_screen_test.gd::test_an_empty_pocket_has_its_cancel_line_alone`,
`tests/bag/bag_screen_test.gd::test_it_follows_the_bag_while_open`,
`tests/bag/bag_screen_test.gd::test_a_bag_with_no_pocket_is_logged_and_shows_nothing`

### BAG-027 The Cancel line closes the bag, choosing nothing

- **Given** the cursor on the Cancel line, **when** confirm is pressed,
  **then** the bag closes; in the `hold` mode, with no item.

Tests: `tests/bag/bag_screen_test.gd::test_the_cancel_line_closes_the_bag_and_in_the_hold_mode_chooses_nothing`

### BAG-028 It opens where it was left in its mode; a mode never opened, on its first pocket

- **Given** the bag closed on the Antidote in the `menu` mode, **when** it
  opens in that mode, **then** on the Antidote.
- **Given** the `menu` mode left on Berries, **when** the `hold` mode opens
  for the first time, **then** on its first pocket, at the top.

Tests: `tests/bag/bag_screen_test.gd::test_it_opens_where_it_was_left_in_its_mode`,
`tests/bag/bag_screen_test.gd::test_each_mode_keeps_its_own_place_and_a_mode_never_opened_starts_on_its_first_pocket`

Why: the reference opens a mode never opened at another mode's place, or
on the second pocket in a new game.

### BAG-029 A pocket asked wins; a place no longer shown or past the end falls back

The line kept counts only in its own pocket; a pocket not shown starts on
the first, at the top; a line past the end falls on the Cancel line.
`remember_place` false: the first pocket, at the top, nothing kept.

- **Given** the `menu` mode left on Key Items, **when** it opens asking
  Medicine, **then** on Medicine's first item.
- **Given** a place on line 7 of a pocket of two, **when** the bag opens,
  **then** on the Cancel line.

Tests: `tests/bag/bag_screen_test.gd::test_a_pocket_asked_wins_and_takes_the_line_only_if_it_is_the_one_left`,
`tests/bag/bag_screen_test.gd::test_a_place_left_no_longer_shown_or_past_the_end_falls_back`,
`tests/bag/bag_screen_test.gd::test_not_remembered_it_opens_on_the_first_pocket_at_the_top_and_keeps_nothing`,
`tests/bag/bag_screen_test.gd::test_closed_before_showing_a_pocket_it_keeps_the_place_left`

### BAG-030 An item offers only what it allows: Use, Give, Register, Toss, Cancel

Use with a use; Give for an item a Pokémon can hold, with a Pokémon not an
egg, in the `menu` mode; Register for an item usable outside battle; Toss
for a consumed one. The details hide while it asks; keys wait while an
item is in use.

- **Given** a usable Potion with a use, **when** it is chosen, **then**
  "Potion is selected." and Use, Register, Toss, Cancel; a Bell: Cancel
  only.
- **Given** a holdable Potion and only an egg in the party, **when** it is
  chosen, **then** no Give.

Tests: `tests/bag/bag_screen_actions_test.gd::test_an_item_offers_use_with_a_use_toss_when_consumed_and_cancel`,
`tests/party/party_screen_test.gd::test_give_is_offered_for_an_item_held_with_a_pokemon_not_an_egg_in_the_menu_mode_only`,
`tests/bag/bag_screen_actions_test.gd::test_keys_wait_for_an_item_in_use_then_cancel_closes_and_lets_go_of_the_bag`

Why: the reference shows Give, greyed, for an item no Pokémon can hold.

### BAG-077 A game's choices show where it puts them, on the items they suit, in the `menu` mode only

`bag.add_choice()`, as the party's (PTY-060): shown while its story
condition holds and its test is true of the item, before the engine's
choice it names (`use`, `give`, `register` or `unregister`, one place,
`toss`), else after them, before Cancel; taken, its callable gets the item.
An id added again replaces that choice. The bag of Studio's look asks them
too.

- **Given** a choice before Toss for the Potion alone and another put
  nowhere, **when** the Potion is confirmed, **then** Use, Register, the
  first, Toss, the second, Cancel; on the Antidote, the first is not shown.
- **Given** the Bell, which the engine offers nothing for, **when** it is
  confirmed, **then** the game's choice and Cancel; with none added, Cancel
  alone.
- **Given** the `hold` mode, **then** confirm chooses the item, asking
  nothing.

Tests: `tests/bag/bag_choices_test.gd::test_a_game_s_choices_show_where_it_puts_them_on_the_items_they_suit`,
`tests/bag/bag_choices_test.gd::test_register_and_unregister_are_one_place`,
`tests/bag/bag_choices_test.gd::test_a_choice_goes_before_give`,
`tests/bag/bag_choices_test.gd::test_an_item_the_engine_offers_nothing_for_gets_the_game_s_choice`,
`tests/bag/bag_choices_test.gd::test_no_other_mode_offers_them`,
`tests/bag/bag_choices_test.gd::test_a_game_s_screen_that_asks_its_own_way_goes_on_working`,
`tests/studio/bag_look_test.gd::test_a_game_s_choice_is_asked_too_and_may_take_the_item_away`

### BAG-078 The bag waits for a game's choice, then goes on where it is

The keys wait while it runs. The list follows the items it gives or takes,
the cursor on the line that takes the place of one gone. One that starts a
common event closes the bag, for the map to run it, as Use does; a bag
closed or freed meanwhile goes no further.

- **Given** Potion, Elixir and Antidote, **when** a choice takes the Elixir
  away, **then** Potion and Antidote, the cursor on the Antidote; the last
  one gone, on Cancel.
- **Given** a choice still running, **when** the bag is closed or freed and
  the choice ends, **then** nothing more, no error.

Tests: `tests/bag/bag_choices_test.gd::test_a_choice_that_takes_the_item_away_leaves_the_cursor_on_the_next`,
`tests/studio/bag_look_test.gd::test_a_game_s_choice_is_asked_too_and_may_take_the_item_away`,
`tests/bag/bag_choices_test.gd::test_the_bag_waits_for_the_choice_then_takes_keys_again`,
`tests/bag/bag_choices_test.gd::test_a_choice_that_starts_a_common_event_leaves_the_bag_for_the_map`,
`tests/bag/bag_choices_test.gd::test_the_bag_closed_or_freed_while_the_choice_runs_goes_no_further`

### BAG-080 The bag screen stores an item at the PC, takes one out, or tosses one stored

Its modes `deposit`, `withdraw` and `toss_stored` (`Wildgrass.pc`, PCS-059).
How many, unless there is one, no more than the other side takes; moved, it
is said. Tossing asks how many, then Yes or No, as from the bag. A side with
no room says so and nothing moves; cancel moves nothing.

- **Given** 5 Potions, **when** 2 are stored, **then** 3 in the bag, 2 at the
  PC, "Stored 2 Potions."
- **Given** 7 stored of 10 at most, **when** more are stored, **then** 3 at
  most.

Tests: `tests/bag/bag_screen_pc_test.gd::test_storing_asks_how_many_moves_them_and_says_so`,
`tests/bag/bag_screen_pc_test.gd::test_taking_out_asks_how_many_moves_them_and_says_so`,
`tests/bag/bag_screen_pc_test.gd::test_one_alone_moves_without_asking_how_many`,
`tests/bag/bag_screen_pc_test.gd::test_cancelled_at_how_many_nothing_moves`,
`tests/bag/bag_screen_pc_test.gd::test_no_more_is_offered_than_the_other_side_takes`,
`tests/bag/bag_screen_pc_test.gd::test_the_pc_full_nothing_moves_and_it_is_said`,
`tests/bag/bag_screen_pc_test.gd::test_the_bag_full_nothing_moves_and_it_is_said`,
`tests/bag/bag_screen_pc_test.gd::test_tossing_what_is_stored_asks_how_many_then_yes_or_no`,
`tests/bag/bag_screen_pc_test.gd::test_a_click_on_a_line_moves_its_item`,
`tests/bag/bag_screen_pc_test.gd::test_closed_or_freed_while_it_asks_nothing_moves_and_no_error`,
`tests/bag/bag_screen_pc_test.gd::test_stored_saved_loaded_then_taken_out_nothing_is_lost`

### BAG-081 The PC's modes list the pockets and items they can act on

`deposit`: every pocket but one that reveals and the Favourites. The two
others: the pockets with an item listed, in the bag's order, neither sorted
nor searched (the buzzer); `toss_stored` leaves out what may not be tossed.
A pocket emptied stays until the screen closes; nothing left to list, it
closes.

- **Given** an Oran Berry stored alone, **when** `withdraw` opens, **then**
  the Berries pocket alone.

Tests: `tests/bag/bag_screen_pc_test.gd::test_storing_asks_how_many_moves_them_and_says_so`,
`tests/bag/bag_screen_pc_test.gd::test_the_pc_shows_only_the_pockets_with_an_item_in_the_bag_s_order`,
`tests/bag/bag_screen_pc_test.gd::test_what_may_not_be_tossed_is_not_listed_to_toss`,
`tests/bag/bag_screen_pc_test.gd::test_what_the_pc_holds_is_neither_sorted_nor_searched`,
`tests/bag/bag_screen_pc_test.gd::test_it_closes_once_nothing_is_left_to_list`,
`tests/bag/bag_screen_pc_test.gd::test_the_pc_changing_shows_at_once_until_the_screen_closes`,
`tests/bag/bag_screen_pc_test.gd::test_without_its_service_it_closes_at_once`

### BAG-082 Each of the PC's modes keeps its own place, the other modes' left as they were

- **Given** the bag left on Berries, **when** the three modes are opened,
  moved in and closed, **then** each opens again where it was left, the bag
  still on Berries.

Tests: `tests/bag/bag_screen_pc_test.gd::test_each_mode_keeps_its_own_place_the_others_left_as_they_were`

### BAG-031 Toss asks how many only when there are more than one, then yes or no

The number cancelled, nothing is taken and nothing more asked.

- **Given** 3 Potions, **when** Toss, up once, then yes, **then** "Toss how
  many Potions?" from 1, "Throw away 2 Potions?", and 1 is left.
- **Given** 1 Potion, **when** Toss, **then** "Throw away 1 Potion?" at
  once; no keeps it.

Tests: `tests/bag/bag_screen_actions_test.gd::test_toss_asks_how_many_unless_there_is_one_then_yes_or_no`,
`tests/bag/bag_screen_actions_test.gd::test_toss_cancelled_at_how_many_takes_nothing_and_asks_nothing_more`

### BAG-032 Give opens the party above the bag to choose who holds the item

An item held before comes back to the bag; an egg cannot hold one, and
another may be chosen; cancelled, nothing is given.

- **Given** 2 Potions, **when** Give, then Pichu, **then** "Give to which
  Pokémon?", "Pichu is now holding the Potion.", back to the bag, 1 left.
- **Given** Eevee holding an Oran Berry, **when** a Potion is given to it,
  **then** "Took the Pokémon's Oran Berry and gave it the Potion." and the
  berry is in the bag.

Tests: `tests/party/party_screen_test.gd::test_the_bag_s_give_opens_the_party_to_choose_who_holds_the_item`,
`tests/party/party_screen_test.gd::test_the_bag_s_give_cancelled_gives_nothing_and_an_egg_lets_another_be_chosen`

### BAG-033 A game may open the bag to choose an item: the `hold` mode, a holdable one; the `plant` mode, a berry

The `pockets` asked are shown (one the config lacks is logged); confirm on
another item plays the buzzer alone; cancel closes with none. The item
chosen stays in the bag.

- **Given** the `hold` mode on Key Items and Medicine, **when** confirm on
  the Bell, then on a holdable Antidote, **then** the bag stays open, then
  closes with `antidote`.
- **Given** the `plant` mode, **when** confirm on a stone, then on an Oran
  Berry, **then** the bag stays open, then closes with `oran_berry`.

Tests: `tests/bag/bag_screen_actions_test.gd::test_the_hold_mode_shows_the_pockets_asked_and_closes_with_an_item_a_pokemon_can_hold`,
`tests/bag/bag_screen_actions_test.gd::test_the_hold_mode_cancelled_closes_with_no_item`,
`tests/berries/berries_test.gd::test_the_bag_s_plant_mode_gives_back_a_berry_only`

Why: Better than the reference: its plant mode takes any item under the
cursor, and planting it then does nothing.

### BAG-034 The info key shows or hides the description; the bag keeps the choice

The config's `info` (`wide`, `compact`) is how it starts; a wrong one is
logged and `wide` kept. An empty key does nothing.

- **Given** the description shown, **when** the info key is pressed,
  **then** it hides, `info()` is `compact`, and the next opening shows it
  hidden.
- **Given** a `compact` config, **when** the bag opens, **then** the
  description is hidden.

Tests: `tests/bag/bag_screen_test.gd::test_the_info_key_shows_or_hides_the_description_kept_by_the_bag`,
`tests/bag/bag_screen_test.gd::test_a_compact_config_opens_without_the_description_and_an_empty_key_does_nothing`,
`tests/bag/bag_test.gd::test_how_the_screen_shows_an_item_is_kept_and_saved_the_config_s_until_turned`,
`tests/bag/bag_test.gd::test_the_config_s_info_is_compact_or_wide`

### BAG-062 The pointer chooses a line and a pocket, a click acts as confirm; the wheel and right button are keys

Every look the same (CTL-029, CTL-030); the engine's list is a `Tree`,
whose rows are read the same way. The pointer moving over a line puts the
cursor there with its sound, a click acts on it as confirm (asks what to
do, or closes on the Cancel line); over a pocket, it is shown. Nothing
past the Cancel line, over the pocket shown, while a question is asked or
letters are typed. The right button closes, the wheel moves the cursor.

- **Given** ten drinks, **when** the pointer moves over the third row
  twice, **then** Drink 2 with one cursor sound; the wheel down five times,
  Drink 7 at the bottom of the view; over the first row, Drink 4.
- **Given** Key Items pointed at, **when** the Bell's row is clicked,
  **then** "Bell is selected."; meanwhile the pointer moves nothing; a
  click on the Cancel line closes the bag.
- **Given** the bag, **when** the right button, **then** it closes.

Tests: `tests/bag/bag_screen_test.gd::test_the_pointer_chooses_a_line_a_click_acts_the_wheel_and_right_button_are_keys`,
`tests/bag/bag_screen_test.gd::test_the_right_button_closes_the_bag`

Why: the reference turned hover off in its bag, where a list scrolled under
a still pointer chose a line; the engine acts on movement only.

### BAG-059 The `sell` mode sells the items to a shop

See SHP-017.

## Sorting and searching

### BAG-035 Sorted by name, the names are read as shown, accents and case aside, numbers counted

Names alike go as by number (BAG-065, BAG-067); the order is saved. Without texts,
the labels as written. Another way is logged and sorts nothing.
`backwards`: the whole order turned round, by name or by number.

- **Given** Zinc, Élixir, TM10, TM2, **when** sorted by name, **then**
  Élixir, TM2, TM10, Zinc; `backwards`, Zinc, TM10, TM2, Élixir.

Tests: `tests/bag/bag_test.gd::test_a_pocket_sorted_by_name_reads_the_names_as_shown_accents_and_case_aside`,
`tests/bag/bag_test.gd::test_without_texts_a_sort_by_name_reads_the_labels_as_written`,
`tests/bag/bag_test.gd::test_an_unknown_way_to_sort_is_logged_and_sorts_nothing`

Why: the reference compares letter codes ("Élixir" after "Zinc", "TM10"
before "TM2"), and its ties fall anyhow.

### BAG-036 The sort key asks how, sorts the pocket shown and says so

By Name, By Number, Favourites first (with `register`), Search, Cancel.
Cancelled, nothing changes. A sort by a script shows at once.

- **Given** Potion, Elixir, Antidote, **when** the sort key then By Name,
  **then** "How do you want to sort your items?", Antidote, Elixir,
  Potion, and "Sorted items by name!".

Tests: `tests/bag/bag_screen_sort_test.gd::test_the_sort_key_asks_how_sorts_the_pocket_and_says_so`,
`tests/bag/bag_screen_sort_test.gd::test_a_sort_cancelled_sorts_nothing_and_says_nothing`,
`tests/bag/bag_screen_sort_test.gd::test_a_sort_by_a_script_shows_at_once`

### BAG-037 Nothing to sort, the sort key offers the search alone; nothing at all, the buzzer

The `bag` config's `actions.sort` names the key; empty, it does nothing; an
action Godot lacks is logged once.

- **Given** an empty bag, **when** the sort key is pressed, **then** the
  `buzzer` alone, nothing asked; with one Potion, Search and Cancel only.

Tests: `tests/bag/bag_screen_sort_test.gd::test_one_item_offers_the_search_only_and_nothing_at_all_the_buzzer`,
`tests/bag/bag_screen_sort_test.gd::test_a_sort_key_left_empty_does_nothing`,
`tests/bag/bag_screen_sort_test.gd::test_a_sort_key_godot_lacks_is_logged_once`

Why: the reference asks with nothing to sort, and says it sorted.

### BAG-038 Favourites first puts the registered items first, says nothing, and is not offered in Favourites

The keys' items first, then the favourites, then the others as they were;
saved. Not offered without `register`.

- **Given** an Antidote on a key and an Elixir as a favourite, **when**
  Medicine is sorted favourites first, **then** Antidote, Elixir, then the
  others as they were, and nothing is said.
- **Given** the Favourites pocket, **when** the sort key is pressed,
  **then** By Name, By Number, Search, Cancel.

Tests: `tests/bag/bag_test.gd::test_favourites_first_puts_the_registered_first_in_the_bag_s_order`,
`tests/bag/bag_screen_sort_test.gd::test_favourites_first_sorts_and_says_nothing_and_is_not_offered_in_the_favourites`,
`tests/bag/bag_screen_sort_test.gd::test_a_bag_that_does_not_register_does_not_offer_favourites_first`

Why: the reference offers it in Favourites, where it does nothing.

### BAG-039 Search lists the items whose names hold the letters typed, as shown, accents and case aside

Letters are matched as they are; a letter that would leave nothing found
stands for any; 25 letters at most; a key held types once, Backspace goes
on. A modifier alone (Shift, Ctrl, Alt, Meta, Caps Lock) neither types
nor cancels.

- **Given** Potion, Super Potion, Élixir, **when** "pot" is typed, **then**
  Potion, Super Potion; "eli", Élixir.
- **Given** "pxt" typed, **when** the list is read, **then** Potion, Super
  Potion.

Tests: `tests/bag/bag_screen_sort_test.gd::test_search_lists_what_the_letters_typed_find`,
`tests/bag/bag_screen_sort_test.gd::test_a_letter_that_finds_nothing_stands_for_any_and_a_key_held_types_once`,
`tests/bag/bag_screen_sort_test.gd::test_a_modifier_alone_neither_types_nor_cancels_shift_types_an_upper_case_letter`,
`tests/bag/bag_test.gd::test_find_reads_the_names_as_shown_accents_and_case_aside`,
`tests/bag/bag_test.gd::test_find_reads_the_names_again_in_another_language`

Why: the reference reads the letters as a pattern: "." matches anything,
"(" finds nothing.

### BAG-040 Enter goes to the item found, in its pocket; cancel leaves the bag as it was

Only the pockets shown are searched, the Favourites aside. Left, right and
the sort key do nothing meanwhile; Enter with nothing found, or on the
Cancel line, leaves it as it was.

- **Given** "o" typed and the cursor on Super Potion, **when** Enter,
  **then** Medicine shows with the cursor on Super Potion.
- **Given** "e" typed, **when** cancel, **then** the bag is back on its
  pocket and line, still open.

Tests: `tests/bag/bag_screen_sort_test.gd::test_enter_goes_to_the_item_in_its_pocket_and_keys_do_nothing_meanwhile`,
`tests/bag/bag_screen_sort_test.gd::test_cancel_or_enter_with_nothing_found_leaves_where_it_was`,
`tests/bag/bag_screen_sort_test.gd::test_in_a_search_the_cancel_line_ends_what_is_found_and_leaves_as_it_was`,
`tests/bag/bag_screen_sort_test.gd::test_search_in_the_hold_mode_finds_in_its_pockets_only`,
`tests/bag/bag_test.gd::test_find_leaves_the_favourites_out_unless_asked`

Why: the reference searches every item held, even those its mode does not
show, is left by Enter only, and stays on its list.

## Registered items

### BAG-041 An item is registered on one of four keys or as a favourite, in one place only

Registered again, it leaves its other place; on a key taken, the item that
held it becomes a favourite. An unknown item or key is refused.

- **Given** the Bicycle on left, **when** the Repel is registered on left,
  **then** the Repel holds left and the Bicycle is a favourite.

Tests: `tests/bag/bag_test.gd::test_an_item_is_registered_on_a_key_or_as_a_favourite_in_one_place`,
`tests/bag/bag_test.gd::test_registering_refuses_an_unknown_item_or_key`,
`tests/bag/bag_test.gd::test_unregistering_frees_a_key_or_a_favourite`

Why: the reference lets an item hold two keys, or a key and a favourite.

### BAG-042 Register asks where; cancelled, it registers nothing; Unregister asks nothing

Offered for an item usable outside battle, with `register`; one registered
by a script still offers Unregister.

- **Given** a usable Potion, **when** Register, **then** "Register Potion
  where?", ↑, ←, ↓, →, Favourite; ← puts it on left.
- **Given** that question, **when** cancel, **then** nothing is registered.

Tests: `tests/bag/bag_screen_actions_test.gd::test_register_asks_where_and_unregister_asks_nothing`,
`tests/bag/bag_screen_actions_test.gd::test_register_cancelled_registers_nothing`,
`tests/bag/bag_screen_actions_test.gd::test_an_item_not_usable_or_a_bag_that_does_not_register_offers_no_register`,
`tests/bag/bag_screen_actions_test.gd::test_an_item_not_usable_offers_no_register`

Why: the reference's cancel registers the item as a favourite.

### BAG-043 The Favourites pocket lists the registered items held, the keys' first

An item used up stays registered and comes back with the next one; it stays
in its own pocket too. Shown in the `menu` mode only; it follows the
registrations at once. Sorted, the keys' items stay first.

- **Given** an Elixir on down and an Antidote as a favourite, **when**
  Favourites shows, **then** Elixir, Antidote; the Antidote unregistered
  leaves it at once.

Tests: `tests/bag/bag_test.gd::test_the_favourites_pocket_lists_the_items_registered_that_are_held`,
`tests/bag/bag_screen_actions_test.gd::test_the_favourites_pocket_lists_the_registered_held_and_follows_them`,
`tests/bag/bag_screen_actions_test.gd::test_the_favourites_pocket_shows_in_the_menu_mode_only`,
`tests/bag/bag_test.gd::test_sorting_the_favourites_keeps_the_keys_items_first`

Why: the reference lists "None" lines for empty keys, which open the item
menu.

### BAG-044 On the map, the shortcuts key shows the four keys' items; a direction uses one

As the bag's Use, through the party for an item for a Pokémon. An empty
key, an item not held, or one without a use gives the `buzzer` alone, the
key without its sound; an item used closes the screen, one refused leaves
it open.

- **Given** a Repel ×3 on up and the Bicycle on right, **when** the
  shortcuts key is pressed, **then** ↑ Repel ×3, ← None, ↓ None, →
  Bicycle.
- **Given** 3 Repels on down, **when** down is pressed, **then** a Repel
  is used, 2 are left, and the screen closes.

Tests: `tests/bag/shortcuts_screen_test.gd::test_the_shortcuts_key_shows_the_four_keys_items_from_the_top`,
`tests/bag/shortcuts_screen_test.gd::test_a_direction_uses_its_key_s_item_and_closes`,
`tests/bag/shortcuts_screen_test.gd::test_an_empty_key_an_item_not_held_or_without_a_use_is_refused_with_the_buzzer_alone`,
`tests/bag/shortcuts_screen_test.gd::test_a_use_refused_leaves_it_open_and_keys_wait_meanwhile`,
`tests/party/item_use_test.gd::test_a_shortcut_s_key_uses_its_item_through_the_party_and_closes_once_used`

### BAG-045 The shortcuts open as the menu does, and not without `register`

Not while the menu is shut, a warp runs, a screen is open or `bag_locked`
is set; an empty action opens nothing and logs nothing. Cancel or the
shortcuts key closes it without opening it again.

- **Given** `bag_locked`, **when** the shortcuts key is pressed, **then**
  nothing opens.

Tests: `tests/bag/shortcuts_screen_test.gd::test_it_does_not_open_while_the_menu_is_shut_a_warp_runs_a_screen_is_open_or_the_bag_locked`,
`tests/bag/shortcuts_screen_test.gd::test_a_bag_that_does_not_register_has_no_shortcuts`,
`tests/bag/shortcuts_screen_test.gd::test_an_empty_shortcuts_action_is_no_key_and_logs_nothing`,
`tests/bag/shortcuts_screen_test.gd::test_cancel_or_the_shortcuts_key_closes_it_without_opening_it_again`

### BAG-063 A click on a key's row uses its item; the wheel is no shortcut; the right button closes

In both looks. The shortcuts have no cursor: the pointer over a row does
nothing, and the wheel's up and down, the pointer's (feature 45), use no
item.

- **Given** the Bicycle on right and a Repel on down, **when** the wheel
  turns and the pointer moves onto down's row, **then** nothing used; a
  click on right's row uses the Bicycle and closes.
- **Given** the shortcuts, **when** the right button is pressed, **then**
  they close.

Tests: `tests/bag/shortcuts_screen_test.gd::test_a_click_on_a_row_uses_its_item_the_wheel_nothing_the_right_button_closes`,
`tests/studio/shortcuts_look_test.gd::test_a_click_on_a_row_uses_its_item_and_on_the_quit_key_closes`

Why: the reference uses a shortcut at a click on it.

## Locked and Studio's scripts

### BAG-046 A locked bag hides the pause menu's Bag entry

See MNU-003.

### BAG-047 In a Studio project, a script's `$bag` changes and counts the bag silently

See STU-077.

### BAG-060 A locked bag reads empty and takes nothing out; an item given is kept, none bought

While the story's `bag_locked` is set, every count reads 0, no item is
held, in a pocket or found, and nothing is taken out, as the reference's.
An item given is kept, shown again once unlocked; a shop sells nothing,
saying the bag takes no more (`wg.shop.full`). The money is not locked.

- **Given** 2 Potions and `bag_locked`, **when** an Antidote is given and
  a Potion taken out, **then** the bag reads empty and nothing is taken;
  unlocked, 2 Potions and the Antidote.
- **Given** `bag_locked` and money for 5 Poké Balls, **when** the shop
  counts how many may be bought, **then** none; unlocked, 5.

Tests: `tests/bag/bag_test.gd::test_a_locked_bag_reads_empty_keeps_what_is_given_and_takes_nothing_out`,
`tests/shops/shops_test.gd::test_nothing_may_be_bought_while_the_bag_is_locked`

Why: Better than the reference: it drops an item given while locked, and
its shop takes the money for nothing. Chosen by Ludovic, 2026-12-15.

## Studio's look

### BAG-048 In a Studio project, the bag is drawn as Studio's, its moves even

See SSC-013, SSC-011, SSC-012, SSC-018, SSC-020 and SSC-115.

## Berry trees

### BAG-049 A tree grows a stage each quarter of its berry's growth, from the stage it was set at

Planted at stage 0; set at any stage (grown by default). The clock going
back takes no stage away. What is not a berry is not planted, and is
logged; a berry with no growth is grown at once.

- **Given** an Oran Berry of 16 hours planted, **when** 240 game minutes
  pass four times, **then** stages 1, 2, 3, 4.
- **Given** a tree set at stage 3, **when** 240 minutes pass, **then** it
  is grown.

Tests: `tests/berries/berries_test.gd::test_a_tree_grows_a_stage_each_quarter_of_its_growth_from_the_stage_it_was_set_at`,
`tests/berries/berries_test.gd::test_what_is_not_a_berry_is_not_planted_and_said`,
`tests/berries/berries_test.gd::test_a_berry_with_no_growth_is_grown_at_once`

Why: the reference's tree set at a stage never grows again: the sample's
Sitrus Berry stays in bloom.

### BAG-050 A tree's time is the game's own minutes, or the player's clock

The `daytime` config's `source`: `game` (paused with the game) or `real`.

- **Given** `source` `game`, **when** the game runs 30 minutes, **then**
  30 minutes are counted; `real`, the clock's minutes.
- **Given** `real` and an Oran Berry (16 hours) planted 4 hours ago by the
  clock, the game shut since, **when** it is loaded, **then** it is at
  its second stage.

Tests: `tests/berries/berries_test.gd::test_minutes_follow_the_game_s_own_time_or_the_player_s_clock`,
`tests/berries/berries_test.gd::test_with_the_player_s_clock_a_tree_grows_while_the_game_is_shut`

Why: the reference counts only the minutes the game runs; the player's
clock goes on while the game is shut, as in the main games.

### BAG-051 Watering keeps a tree damp until its drain time and counts once a stage; the yield stays within its most

A tree is dry when planted; a grown one is not watered. The yield is the
berry's least, plus a quarter of the rest for each stage watered.

- **Given** an Oran Berry (2 to 5, drain 7 hours) watered, **when** 420
  minutes pass, **then** it is dry again; watered twice on one stage, it
  counts once.
- **Given** a tree watered at each of its four stages, **when** grown,
  **then** it gives 5, no more.

Tests: `tests/berries/berries_test.gd::test_watering_makes_it_damp_until_its_drain_time_and_counts_once_a_stage`,
`tests/berries/berries_test.gd::test_watered_every_stage_it_gives_its_most_never_more`,
`tests/berries/berries_test.gd::test_watered_again_on_the_same_stage_it_counts_once_and_a_new_soil_is_dry`

Why: the reference counts every watering, and the yield passes the
berry's most.

### BAG-052 A grown tree's berries go to the bag and the soil is left; a bag too full takes none

Put in the bag silently (`bag.add`, no `given`, no jingle), as the
reference: the script that harvests says it and plays its own jingle
(Studio's tree plays `Obtained a Berry!` itself).

- **Given** a grown Oran Berry never watered, **when** it is taken,
  **then** 2 berries are in the bag, the soil is empty, and `given` is
  not emitted.
- **Given** 9 Oran Berries held of 10, **when** a grown tree is taken,
  **then** -1, none added, and the tree stays grown.

Tests: `tests/berries/berries_test.gd::test_a_grown_tree_s_berries_go_to_the_bag_and_the_soil_is_left`,
`tests/berries/berries_test.gd::test_a_bag_that_cannot_hold_them_all_takes_none_and_the_tree_stays`

Why: the reference adds the berries whatever the bag holds.

### BAG-053 Every tree is saved, by map and place; a new game has none

A broken entry is left out; a harvested soil is kept.

- **Given** a tree watered and another on another map, **when** the trees
  go through JSON and back, **then** both are at their stages, the first
  damp.

Tests: `tests/berries/berries_test.gd::test_every_tree_is_saved_restored_and_a_new_game_has_none`

### BAG-054 A tree on a map shown shows its stage; its soil shows nothing and stays solid

The `berries` config's `planted_sheet` at stage 0, then the berry's sheet,
its row by stage (down, left, right, up). The trees shown are looked at
once a second, all of them, a tree gone with its map passed over; a map
shown shows the trees set meanwhile. A sheet missing is logged once.

- **Given** an Oran Berry planted on an event, **when** it grows, **then**
  the planted sheet, then its sheet facing down, left, right, up.
- **Given** that tree taken, **when** its event is read, **then** nothing
  shows and it is not stepped on.
- **Given** three trees planted together, **when** they reach a stage in the
  same second, **then** the three change their look at once.
- **Given** a tree whose event is gone, **when** the others grow, **then**
  they change their look and nothing fails.

Tests: `tests/berries/berries_test.gd::test_a_tree_on_the_map_shows_its_stage_and_the_soil_its_page`,
`tests/berries/berries_test.gd::test_a_tree_set_before_its_map_is_shown_shows_as_the_map_comes`,
`tests/berries/berries_test.gd::test_the_trees_shown_are_looked_at_once_a_second`,
`tests/berries/berries_test.gd::test_trees_that_grow_in_the_same_second_all_change_their_look`,
`tests/berries/berries_test.gd::test_a_tree_gone_with_its_map_is_passed_over_and_the_others_still_grow`,
`tests/berries/berries_test.gd::test_a_map_shown_shows_its_trees_set_meanwhile_and_a_sheet_missing_is_said_once`

### BAG-055 A watering can used from the bag waters the tree faced, asking first

Never used up. A damp tree says so; facing nothing that grows, "It won't
have any effect.".

- **Given** a dry tree faced, **when** the watering can is used and yes
  answered, **then** "The soil is dry... Would you like to water it?",
  then "You watered the soil, and now it's nice and damp.".
- **Given** a grown tree faced, **when** it is used, **then** "It won't
  have any effect.".

Tests: `tests/berries/berries_test.gd::test_the_watering_can_waters_the_tree_faced_when_dry_asking_first`,
`tests/berries/berries_test.gd::test_the_watering_can_does_nothing_facing_no_tree_that_grows`

Why: the reference never offers watering, and its watering can does
nothing. Chosen by Ludovic, 2026-12-02.

### BAG-056 In a Studio project, Studio's berries, watering cans and tree sheets are the engine's

See STU-060, STU-012, SMP-018 and STU-068.

### BAG-057 In a Studio project, Studio's berry tree words run on the engine's trees

See STU-076.

### BAG-058 In a Studio project, a berry tree's place is solid and faced, planted or not

The importer makes an event that calls a common event tending a tree (its
script names `Berries`) an invisible blocker.

- **Given** an event calling a common event that tends a tree and another
  calling a healer's, **when** they are imported, **then** the first is an
  invisible blocker, the second is not.

Tests: `tests/studio/maps_data_test.gd::test_a_berry_tree_s_place_is_solid_and_faced_planted_or_not`

Why: the reference's place never planted shows nothing and is stepped on
to plant; in the main games the soil is faced.
