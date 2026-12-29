# Party screens

This page states what the engine does for the party screen and the summary
today, and why where it differs from the reference. How to use them: the
wiki's [Show the party and summary](../wiki/Show-the-party-and-summary.md)
and [Add a ribbon](../wiki/Add-a-ribbon.md); switching protagonists,
[Switch protagonists](../wiki/Switch-protagonists.md). How Studio's look draws them
is on the Studio look's page; what an item does to a Pokémon, and ribbons
as data, on the Pokémon's.

## Opening the party screen

### PTY-001 The pause menu's Pokémon entry shows while the party has a Pokémon

It stands after the Pokédex and before the bag. An empty party opens no
screen.

- **Given** an empty party, **when** the menu opens, **then** it has no
  Pokémon entry; **given** one Pokémon, **when** it opens, **then** the
  entry shows, between the Pokédex and the bag.

Tests: `tests/menu/menu_test.gd::test_the_pokemon_entry_follows_the_pokedex_shows_with_a_party_map_move_runs_common_event`,
`tests/party/party_screen_test.gd::test_the_party_term_says_whether_it_has_a_pokemon_and_an_empty_party_shows_nothing`

## The places

### PTY-002 Each place shows its Pokémon's name, gender, level, HP, status and a held item's mark

Two columns, the right one lower; a fainted Pokémon's place has its own
look.

- **Given** Pichu holding a Potion and burnt, **when** the screen opens,
  **then** its place says "Pichu", "♂", "Lv. 10", its HP, "BRN", and marks
  the item held.

Tests: `tests/party/party_screen_test.gd::test_each_place_shows_its_pokemon_the_right_column_lower`

### PTY-003 An egg's place shows the egg's icon and "Egg", no level, HP nor gender

- **Given** an egg of Ralts, **when** the screen opens, **then** its place
  says "Egg", shows the egg's icon, not Ralts', and no level, HP bar or
  gender.

Tests: `tests/party/party_screen_test.gd::test_each_place_shows_its_pokemon_the_right_column_lower`

### PTY-004 The HP bar has three states; the icon moves faster the more HP is left, still asleep or fainted

Under a third, under two thirds, above; a status slows the icon.

- **Given** Pichu at full HP, **when** its icon plays, **then** it changes
  drawing every 10/60 s; asleep or fainted, it does not move.

Tests: `tests/party/party_screen_test.gd::test_the_bar_s_three_states_and_the_icon_s_pace_as_the_reference`,
`tests/party/party_screen_test.gd::test_the_icon_plays_its_drawings_one_after_the_other`

### PTY-005 Up and down go a column, left and right a place, round the party

- **Given** six Pokémon and the cursor on the first, **when** up is
  pressed, **then** the cursor goes to the fifth.

Tests: `tests/party/party_screen_test.gd::test_the_cursor_goes_a_column_and_a_place_round_the_party_as_the_reference`

### PTY-073 The pointer puts the cursor on a place, a click acts as confirm; the wheel and right button are keys

Every look the same (CTL-029, CTL-030). The pointer moving over a place,
its pictures and texts included, puts the cursor there with its sound; a
click there acts as confirm, in every step: asks what to do, picks the
Pokémon or item to move, moves it, with the confirm sound, or the buzzer
alone for one refused. Nothing past the party, while a question is asked
or a Pokémon used, nor once closed. A Pokémon added while open has its
place on the pointer too. The wheel goes a column, the right button
cancels.

- **Given** three Pokémon, **when** the pointer moves over the third place
  twice, **then** the cursor there with one cursor sound; a click on the
  second asks "Do what with Eevee?" with the confirm sound; meanwhile the
  pointer moves nothing.
- **Given** the move key, **when** the first place is clicked, then the
  third, **then** Ralts, Eevee, Pichu; clicked on itself, the buzzer alone.
- **Given** the move key, **when** the mouse clicks the first place under
  the cursor, then the third, **then** Ralts, Eevee, Pichu, three places
  made again, the pointer on them.
- **Given** three Pokémon, **when** the wheel down, **then** the third; the
  wheel up, the first; the right button, the screen closes.

Tests: `tests/party/party_pointer_test.gd::test_the_pointer_moves_the_cursor_and_a_click_asks_what_to_do_there`,
`tests/party/party_pointer_test.gd::test_a_click_moves_a_pokemon_and_a_click_refused_buzzes_alone`,
`tests/party/party_pointer_test.gd::test_the_mouse_moves_a_pokemon_its_places_made_again_under_the_click`,
`tests/party/party_pointer_test.gd::test_a_pokemon_added_while_open_has_its_place_on_the_pointer_too`,
`tests/party/party_pointer_test.gd::test_the_wheel_goes_a_column_the_right_button_cancels_closed_nothing`

### PTY-006 The screen follows the party while open

A Pokémon added, moved, gone, an item taken: its place shows it at once.

- **Given** the screen open on Pichu and an egg, **when** Pichu leaves the
  party, **then** the first place is the egg's.

Tests: `tests/party/party_screen_test.gd::test_without_a_cancel_choice_the_cancel_key_answers_and_nothing_to_offer_buzzes`,
`tests/party/party_screen_test.gd::test_move_swaps_two_pokemon_cancel_lets_go_and_on_itself_nothing`,
`tests/party/party_screen_test.gd::test_take_puts_the_item_back_in_the_bag`

## From the pause menu

### PTY-007 Confirm offers only the choices that can be taken

"Do what with {pokemon}?": its moves with a map use, Summary (with a
summary screen), Move (two Pokémon or more), Give, Take (holding an item).

- **Given** Pichu alone, knowing Cut and holding a Potion, **when** it is
  confirmed, **then** Cut, Give and Take are offered, not Move.
- **Given** a summary screen, **when** a Pokémon holding nothing is
  confirmed alone, **then** Summary and Give.

Tests: `tests/party/party_screen_test.gd::test_confirm_asks_what_to_do_with_its_map_moves_and_hides_what_can_t_be_done`,
`tests/party/party_screen_test.gd::test_the_summary_is_offered_once_a_summary_screen_is_there`

Why: the reference shows a choice that can't be taken, greyed; the engine
hides it, in every game. Chosen by Ludovic, 2026-12-02.

### PTY-060 A game's choices show where it puts them, on the Pokémon they suit

`party.add_choice()`: shown while its story condition holds and its test
is true of the Pokémon, before the engine's choice it names (`summary`,
`move`, `give`, `take`), else last; taken, its callable gets the Pokémon.

- **Given** a choice before Give for any Pokémon not an egg, **when**
  Pichu is confirmed, **then** Move, it, Give, Take; on an egg, not shown.

Tests: `tests/party/party_screen_test.gd::test_a_game_s_choices_show_where_it_puts_them_on_the_pokemon_they_suit`

### PTY-008 An egg is offered neither its moves, Give nor Take

- **Given** an egg knowing Cut and another Pokémon, **when** the egg is
  confirmed, **then** Move alone is offered.

Tests: `tests/party/party_screen_test.gd::test_confirm_asks_what_to_do_with_its_map_moves_and_hides_what_can_t_be_done`

### PTY-009 The menu's choices have no Cancel; with nothing to offer, the buzzer

The cancel key answers: nothing done, no sound, the screen stays.

- **Given** Pichu's choices shown, **when** cancel is pressed, **then**
  they go, nothing changes and the party screen is still open.
- **Given** an egg alone and no summary screen, **when** it is confirmed,
  **then** the buzzer alone, the key taken quietly, nothing asked.

Tests: `tests/party/party_screen_test.gd::test_without_a_cancel_choice_the_cancel_key_answers_and_nothing_to_offer_buzzes`

Why: as the reference's menu, which has no Cancel there; where it would
ask with no choice at all, the engine sounds the buzzer.

### PTY-010 Summary opens the summary on that Pokémon, with the whole party to go through

- **Given** Pichu and Ralts, **when** Summary is chosen on Ralts, **then**
  the summary shows Ralts, its list the party, its place 1.

Tests: `tests/party/party_screen_test.gd::test_the_summary_shows_the_pokemon_chosen_among_the_whole_party`,
`tests/party/summary_screen_test.gd::test_the_party_screen_opens_it_on_the_pokemon_with_its_party`

### PTY-011 A move with a map use closes the screen and the menu, then runs its common event

The Pokémon's index goes into the party's chosen value first.

- **Given** the first Pokémon knowing Cut, whose map use is common event
  7, **when** Cut is chosen, **then** the menu closes, the chosen value is
  0 and common event 7 runs.

Tests: `tests/party/party_screen_test.gd::test_a_map_move_closes_the_screen_with_its_common_event_and_the_pokemon`,
`tests/menu/menu_test.gd::test_the_pokemon_entry_follows_the_pokedex_shows_with_a_party_map_move_runs_common_event`

### PTY-068 A move of a use of the engine's own is offered whatever its common event, the use winning

The party config's `field_moves` names each move's built-in use
(`share_hp` for Milk Drink and Soft-Boiled, `sweet_scent`, `defog`); a
game's `WgFieldMoves.add()` wins over it; a name the engine does not know
is logged and left out.

- **Given** Pichu knowing Tackle, Milk Drink (common event 15), Sweet
  Scent and Defog (no common event), **when** confirmed, **then** Milk
  Drink, Sweet Scent, Defog, Give.
- **Given** a game's use for Cut, **when** Cut is chosen, **then** the
  screen closes with no common event and the game's use is run; taken
  back, Cut has none.

Tests: `tests/party/field_moves_test.gd::test_a_move_of_the_engine_s_own_use_is_offered_whatever_its_common_event`,
`tests/party/field_moves_test.gd::test_a_game_s_use_wins_and_a_use_the_config_does_not_know_is_left_out`

Why: the reference's moves of its own process (Fly, Milk Drink,
Soft-Boiled, Sweet Scent, Surf) never run their Studio common event, which
for some names another move's (Milk Drink's 15 is Fly's): the use is read
first, as the reference reads it.

### PTY-069 Milk Drink and Soft-Boiled give a fifth of the user's HP to another one hurt

"Choose a Pokémon." is asked on the screen; the user loses what it gives.
On itself, on one fainted or whose HP is full: "It won't have any effect.";
cancelled, nothing. A user that would give its last HP is refused before
any choice.

- **Given** Pichu and Eevee at 1 HP, **when** Pichu's Milk Drink is used on
  Eevee, **then** Eevee gains a fifth of Pichu's HP and Pichu loses it.
- **Given** Pichu at a fifth of its HP, **when** Milk Drink is chosen,
  **then** "It won't have any effect.", nothing asked.

Tests: `tests/party/field_moves_test.gd::test_milk_drink_gives_a_fifth_of_the_user_s_hp_to_another_one_hurt`,
`tests/party/field_moves_test.gd::test_milk_drink_is_refused_to_one_that_would_give_its_last_hp`

Why: the reference lets a user at its last HP give them and faint, its HP
below zero; the main games keep it above a fifth.

### PTY-070 Sweet Scent brings out a wild Pokémon of the ground the player stands on

The screen and the menu close first. Under any weather, "The sweet scent
faded for some reason..."; on ground no table fits, "There doesn't seem to
be anything here...". A roaming Pokémon there comes out first.

- **Given** the player on grass with an Eevee table, **when** Sweet Scent
  is used, **then** a wild Eevee is met; on bare ground, the first line;
  under fog on the grass, the second.

Tests: `tests/party/field_moves_test.gd::test_sweet_scent_closes_the_screen_and_brings_out_a_pokemon_of_the_ground`

### PTY-071 Defog blows the fog away until the player leaves the map

Offered always; refused ("It won't have any effect.") unless the weather
shown is one of `defog_weathers` (fog). Used, the screen and the menu
close, the field move bar shows, "{pokemon} used Defog!", then the
weather shows none.

- **Given** no weather, **when** Defog is chosen, **then** "It won't have
  any effect." and the screen stays.
- **Given** fog, **when** Defog is used, **then** "Pichu used Defog!" and
  no weather shows.

Tests: `tests/party/field_moves_test.gd::test_defog_without_fog_has_no_effect_and_the_screen_stays`,
`tests/party/field_moves_test.gd::test_defog_says_it_is_used_and_clears_the_fog`

Why: the reference has no Defog on the map (Studio's common event 32 is
empty); this is the main games' (Diamond, Pearl, Platinum).

### PTY-072 Fly opens the fly world map out of doors and flies to the zone chosen, facing down

Fly's use (`fly`) is refused ("It won't have any effect.") unless the
`map` config's `fly_flag` is on, where it names one (MAP-059: the maps set
it as a map shows, a script may change it); with none, unless the map
shown is outside and may be warped out of (`warp_out`). Used, the screen
and the menu close and the world map opens in mode `fly` (MVE-134); a
zone chosen, the ride is made ready (`WgRideService.take_off()`: surfing
ends, back on the bike ridden before it or on foot; `held` let go; the
player on level 0; a bike ridden stays), then the field move bar shows and
the player lands on its fly point facing down, or the `fly_event` takes
the flight (MAP-063); cancelled, the player stays.

- **Given** the player in a cave, **then** Fly is refused; in the town,
  allowed; in the town with no warp out, refused.
- **Given** a `fly_flag` named, **then** Fly follows it: on in the town,
  off once a script clears it; off in the cave, on once a script sets it.
- **Given** the route visited, **when** Fly is used and the route chosen,
  **then** the player stands on its point (1, 1) facing down.
- **Given** the player surfing, held, on level 1, the bike ridden before,
  **when** it flies, **then** it is on the bike, not held, on level 0;
  surfing on foot, it lands on foot; on the Acro Bike, it stays on it;
  by a `fly_event`, the ride is ready before the event runs.
- **Given** the fly map cancelled, **then** the player stays.
- **Given** Fly chosen on the party screen with a `fly_event` 15, **when**
  the screens are shut, the call runs and the route is chosen, **then**
  common event 15 runs with the route's number and point in the values.

Tests: `tests/maps/fly_test.gd::test_fly_is_refused_where_one_may_not_fly_out`,
`tests/maps/fly_test.gd::test_the_fly_flag_named_says_where_one_may_fly_a_script_changing_it`,
`tests/maps/fly_test.gd::test_fly_opens_the_map_and_flies_to_the_zone_chosen_facing_down`,
`tests/maps/fly_test.gd::test_flying_ends_the_surf_lets_the_hold_go_and_lands_keeping_the_bike`,
`tests/maps/fly_test.gd::test_fly_cancelled_stays_and_a_fly_event_takes_the_flight_with_its_values`,
`tests/maps/fly_test.gd::test_fly_chosen_on_the_party_screen_runs_the_fly_event_once_the_screens_are_shut`

Why: the reference reads Fly's own process before its map use; Studio's
map use 22 is the Old Rod's event, never run. The reference's process
checks its fly switch, and resets the ride before the flight.

### PTY-012 Move swaps two Pokémon; on itself, nothing; cancel lets go

"Move to where?" once one is picked; the `move` key starts at "Move which
Pokémon?". On itself, the buzzer alone.

- **Given** Pichu picked by Move, **when** Eevee is confirmed, **then**
  Eevee is first and Pichu second.
- **Given** a Pokémon picked, **when** cancel is pressed, **then** it is
  let go and the screen stays; cancel again closes it.

Tests: `tests/party/party_screen_test.gd::test_move_swaps_two_pokemon_cancel_lets_go_and_on_itself_nothing`

Why: Better than the reference: on itself it plays the buzzer, then the
decision sound too.

### PTY-013 The keys that move a Pokémon or an item wait for two Pokémon

- **Given** one Pokémon, **when** the `move` or `move_item` key is
  pressed, **then** nothing is asked.

Tests: `tests/party/party_screen_test.gd::test_the_move_keys_wait_for_two_pokemon`

### PTY-014 The `move_item` key swaps two Pokémon's held items; one holding none can't be picked

Each place shows its item meanwhile; the other may hold none. One holding
none, confirmed, plays the buzzer alone.

- **Given** Pichu holding a Potion and Ralts an Oran Berry, **when** the
  key picks Pichu's then Ralts is confirmed, **then** Pichu holds the Oran
  Berry and Ralts the Potion.

Tests: `tests/party/party_screen_test.gd::test_held_items_move_between_two_pokemon_one_holding_none_not_picked`

### PTY-015 Give opens the bag on the pockets of items held; the one held goes back to the bag

The `party` config's `hold_pockets`, in its order; only an item that can
be held is taken.

- **Given** Pichu holding an Oran Berry, **when** it is given a Potion,
  **then** "Took the Pokémon's Oran Berry and gave it the Potion.", the
  Oran Berry back in the bag.

Tests: `tests/party/party_screen_test.gd::test_give_chooses_in_the_bag_s_hold_pockets_and_the_one_held_comes_back`

### PTY-016 Giving the item it holds, or none, does nothing; an egg holds nothing

- **Given** Pichu holding a Potion, **when** it is given a Potion, **then**
  nothing is said and the bag keeps its Potion.
- **Given** an egg, **when** it is asked to hold an item, **then** "An Egg
  cannot hold an item."

Tests: `tests/party/party_screen_test.gd::test_give_the_same_item_or_none_does_nothing_and_an_egg_holds_nothing`

### PTY-017 Take puts the item back in the bag

- **Given** Pichu holding a Potion, **when** Take is chosen, **then**
  "Received the Potion from Pichu." and the Potion is in the bag.

Tests: `tests/party/party_screen_test.gd::test_take_puts_the_item_back_in_the_bag`

## From the bag

### PTY-018 The bag's Give opens the party to choose who holds the item, then back to the bag

Give is offered for an item that can be held, with a Pokémon not an egg,
when the game has a party screen.

- **Given** a Potion in the bag, **when** Give is chosen and Pichu
  confirmed, **then** "Pichu is now holding the Potion.", and the bag
  shows again.

Tests: `tests/party/party_screen_test.gd::test_the_bag_s_give_opens_the_party_to_choose_who_holds_the_item`,
`tests/party/party_screen_test.gd::test_give_is_offered_for_an_item_held_with_a_pokemon_not_an_egg_in_the_menu_mode_only`

### PTY-019 There, an egg chosen says so and another may be chosen; cancel gives nothing

- **Given** the bag's Give, **when** an egg is chosen, **then** "An Egg
  cannot hold an item." and the party screen stays.

Tests: `tests/party/party_screen_test.gd::test_the_bag_s_give_cancelled_gives_nothing_and_an_egg_lets_another_be_chosen`

Why: the reference says it and closes, the item not given; the player
then has to start again.

### PTY-020 An item used from the bag: each place says Able or Unable; one it can't help is told so, the screen staying

An egg's place says "UNABLE!" too.

- **Given** a Potion, Pichu at full HP, Eevee hurt and an egg, **when**
  the Potion is used, **then** Pichu's place says "UNABLE!", Eevee's
  "ABLE!", the egg's "UNABLE!"; on Pichu, "It won't have any effect." and
  the screen stays; on Eevee, it heals and the screen closes.

Tests: `tests/party/item_use_test.gd::test_the_bag_s_use_opens_the_party_says_who_it_helps_an_egg_unable_and_uses_it_up`

Why: Better than the reference: an egg's place shows no note there. Here
every place answers the question asked, none is left blank. Chosen by
Ludovic, 2026-12-11.

### PTY-021 With no Pokémon, the item is not used and nothing opens; cancelled, nothing is used

- **Given** an empty party, **when** a Potion is used, **then** "There's
  no Pokémon." and no screen.

Tests: `tests/party/item_use_test.gd::test_cancelled_nothing_is_used_and_with_no_pokemon_it_says_so`

### PTY-022 An item the party can't use opens no screen

- **Given** an item without a use on a Pokémon, **when** the party screen
  is opened to use it, **then** it closes at once, logged.

Tests: `tests/party/item_use_test.gd::test_an_item_without_a_use_on_a_pokemon_is_refused_by_the_use_mode`

### PTY-023 A TM's places say Able, Unable or Learned

- **Given** TM01 Work Up, **when** it is used, **then** a Pokémon that can
  learn it says "ABLE!", one that can't "UNABLE!", one that knows it
  "LEARNED".

Tests: `tests/party/item_use_test.gd::test_the_party_says_able_unable_learned_and_stays_open_after_a_tm`

### PTY-024 After a TM, a stone, a Rare Candy or an Exp. Candy worked, the screen stays while the bag holds one more

Its places are told again.

- **Given** two Thunder Stones, **when** one makes Pichu evolve, **then**
  the screen stays, its notes told again; with the last one used, it
  closes.
- **Given** two Rare Candies, **when** one makes Pichu grow, **then** the
  screen stays; with the last one used, it closes.

Tests: `tests/party/item_use_test.gd::test_the_party_says_able_unable_learned_and_stays_open_after_a_tm`,
`tests/party/item_use_test.gd::test_a_consumed_tm_stays_while_one_is_left_and_closes_with_the_last`,
`tests/party/item_use_test.gd::test_the_party_says_who_a_stone_works_on_and_stays_while_one_is_left`,
`tests/party/item_use_test.gd::test_the_party_stays_after_a_rare_candy_while_the_bag_holds_one_more`,
`tests/party/item_use_test.gd::test_exp_candies_ask_how_many_and_give_it_a_level_at_a_time_no_stats_shown`

Why: the reference always closes back to the bag, so a second Pokémon
can't be chosen.

### PTY-025 An item for a move asks the move on the summary; cancelled, back to the party

Without a summary screen, no move can be chosen: nothing is used.

- **Given** an Ether and a summary screen, **when** it is used on Pichu,
  **then** Pichu's summary asks which move; a full one is refused; cancel
  goes back to the party, nothing used.

Tests: `tests/party/item_use_test.gd::test_a_move_is_chosen_on_the_summary_one_it_cannot_help_said_and_cancel_goes_back`,
`tests/party/item_use_test.gd::test_without_a_summary_screen_no_move_is_chosen_and_nothing_used`

## For scripts

### PTY-026 `choose()` gives the index chosen, into the chosen value; -1 cancelled

"Choose a Pokémon."; confirm offers Select and Cancel.

- **Given** two Pokémon, **when** a script chooses and the player selects
  the second, **then** it gets 1 and `party_chosen` is 1; cancelled, -1.

Tests: `tests/party/party_screen_test.gd::test_choose_selects_a_pokemon_into_the_chosen_value_or_cancels_with_none`

### PTY-110 Choosing whom to teach a move, each place says who can learn it

`choose({"move": …})`: Able, Unable or Learned, as a TM's (PTY-023), the
move learnt in any way but from an egg; `anyone` true: every Pokémon but
an egg is able. Any may still be selected: the script says no. In a Studio
project, `call_party_menu`'s fourth argument gives them.

- **Given** one knowing Surf, one whose form learns it by TM and an egg,
  **when** one is chosen for Surf, **then** learned, able, unable; for a
  move learnt from an egg only, all unable, but the two first able with
  `anyone`.
- **Given** no move, **then** no note.
- **Given** `call_party_menu(43, null, &"map", {move = &"cut"})`, **then**
  the party screen has that move.

Tests: `tests/party/teach_test.gd::test_choosing_whom_to_teach_a_move_notes_who_can_learn_it`,
`tests/studio/script_context_party_test.gd::test_call_party_menu_given_a_move_notes_who_can_learn_it`

Why: the reference notes it for a TM only, a tutor's player choosing
blind. Chosen 2026-12-22.

### PTY-027 With `leave` false, cancel does not close the screen

- **Given** `choose({"leave": false})`, **when** cancel is pressed,
  **then** the screen stays, the buzzer alone.

Tests: `tests/party/party_screen_test.gd::test_choose_without_leave_keeps_cancel_from_closing`

### PTY-028 A team is entered in order, banned species refused, validated at its count only

Each place says Not entered, its rank, or Banned.

- **Given** a team of 2, Eevee excluded, **when** the player validates
  with one entered, **then** "Two Pokémon are needed." and the screen
  stays; with two, it closes and `chosen_team()` gives them in the order
  entered.

Tests: `tests/party/party_screen_test.gd::test_a_team_is_entered_in_order_withdrawn_banned_and_validated_at_its_count`

### PTY-029 A full team refuses one more; a team cancelled is none

- **Given** a team of 1 entered, **when** another is entered, **then**
  "No more than one Pokémon may enter."; cancelled, `chosen_team()` is
  empty.

Tests: `tests/party/party_screen_test.gd::test_a_full_team_refuses_one_more_and_a_team_cancelled_is_none`

### PTY-030 A team of a count past 1 to 6 is refused, logged

- **Given** a team of 7 asked, **when** the script chooses, **then** it
  gets -1 and the log says so.

Tests: `tests/party/party_screen_test.gd::test_a_team_of_no_pokemon_or_more_than_six_is_refused`

### PTY-111 `choose()` shows the Pokémon given (`pokemon`) in place of the party's

1 to 6 Pokémon, a box's or a trainer's, for the `choose`, `team`, `use` and
`give` modes. The party is neither shown nor changed, and may be empty; the
index is among those given. The modes that change the party itself (`menu`,
`fuse`, `separate`) take none.

- **Given** an empty party and Eevee then Ralts given, **when** the player
  selects the second, **then** the script gets 1.
- **Given** a team of 1 and three given, one banned, **when** the third is
  entered, **then** `chosen_team()` is that one, the party as it was.
- **Given** a Potion to use or to give, **when** one of those given is
  chosen, **then** it is that one healed, or holding it.
- **Given** none, seven, something else than a Pokémon, or the `menu`,
  `fuse` or `separate` mode, **then** -1, no screen, and the log says why.

Tests: `tests/party/party_screen_given_test.gd::test_choose_shows_the_pokemon_given_and_answers_the_index_among_them`,
`tests/party/party_screen_given_test.gd::test_a_team_is_made_of_the_pokemon_given_the_party_untouched`,
`tests/party/party_screen_given_test.gd::test_an_item_is_given_to_one_of_the_pokemon_given`,
`tests/party/party_screen_given_test.gd::test_an_item_is_used_on_one_of_the_pokemon_given`,
`tests/party/party_screen_given_test.gd::test_no_pokemon_more_than_six_something_else_or_a_mode_of_the_party_s_is_refused`

Why: the reference opens its party screen on any array of Pokémon.

### PTY-031 In a Studio project, `call_party_menu` chooses into its variable, or a team into `temp_team`

The script waits for the screen, then 2 ticks, as the reference. `:select` makes a team of variable 6's
count, species excluded by Studio's numbers; `:absofusion` opens the `fuse`
mode, `extend_data` `[species, [species fused into it]]`, and `:separate`
the `separate` mode, `extend_data` the species, by ids or Studio's numbers,
the variable -1 (PTY-061 to PTY-066); `:item` opens the `use` mode and
`:hold` the `give` mode, `extend_data` the item by id or Studio's number,
the chosen index into the variable; any other mode opens the `menu` mode.
The second argument, an array of 1 to 6 Pokémon, is shown in place of the
party by `:map`, `:select`, `:item` and `:hold` (PTY-111); in any other mode,
or anything else given, the player's party is shown, logged.

- **Given** `call_party_menu(45)`, **when** the second Pokémon is
  selected, **then** variable 45 is 1 and the script goes on.
- **Given** an array of the party's second alone, **when** it is selected,
  **then** the variable is 0.

Tests: `tests/studio/script_context_party_test.gd::test_call_party_menu_chooses_into_its_variable_and_the_list_waits`,
`tests/studio/script_context_party_test.gd::test_call_party_menu_s_select_makes_a_team_of_variable_6_s_count_in_game_temp`,
`tests/studio/script_context_party_test.gd::test_call_party_menu_s_item_and_hold_use_or_give_an_item_by_id_or_number`,
`tests/studio/script_context_party_test.gd::test_call_party_menu_s_other_modes_open_it_as_the_menu`,
`tests/studio/script_context_party_test.gd::test_call_party_menu_shows_another_party_given_to_choose_a_team_use_and_give`,
`tests/studio/script_context_party_test.gd::test_call_party_menu_shows_the_player_s_party_logged_where_it_takes_no_other`,
`tests/studio/script_context_party_test.gd::test_call_party_menu_s_absofusion_and_separate_open_the_fuse_and_separate_modes`

## Fusions

As the reference's absofusion: Kyurem with Zekrom (form 1) or Reshiram
(form 2), Necrozma with Solgaleo (1) or Lunala (2), Calyrex with Glastrier
(1) or Spectrier (2), the `fusion_forms` of `WgPokemonService`.

### PTY-061 A fusion gives the form, keeps the Pokémon fused in and takes it out of the party

`fuse(pokemon, partner)` of the party; its ability follows the form. One
out of the party fuses too, as the reference.

- **Given** Kyurem and Zekrom in the party, **when** they fuse, **then**
  Kyurem is form 1, Teravolt, holds Zekrom as its `fusion`, and Zekrom is
  out of the party; with Reshiram, form 2.
- **Given** a Kyurem fused already, a Pokémon with no fusion, a form taken
  already or one its species has not, **when** it fuses, **then** false,
  nothing changed.

Tests: `tests/party/fusion_test.gd::test_kyurem_takes_zekrom_s_or_reshiram_s_form_and_keeps_it_out_of_the_party`,
`tests/party/fusion_test.gd::test_a_fusion_is_refused_once_fused_with_itself_or_with_no_new_form`,
`tests/party/fusion_test.gd::test_the_fusions_are_the_reference_s`

### PTY-062 Separated, the first is back to form 0 and the other at the party's end

Bound, its icon asked for, not counted by the Pokédex again; refused with
the party full.

- **Given** a fused Kyurem in a party of 2, **when** it is separated,
  **then** Kyurem is form 0, Pressure, and Zekrom is third.
- **Given** a fused Kyurem in a full party, **when** it is separated,
  **then** false, nothing changed.

Tests: `tests/party/fusion_test.gd::test_separated_kyurem_is_back_to_form_0_and_zekrom_at_the_end_not_caught_again`,
`tests/party/fusion_test.gd::test_no_separation_with_the_party_full`

### PTY-067 Kyurem's Scary Face and Glaciate become its partner's moves, and back

Fused with Zekrom, Kyurem's Scary Face becomes Fusion Bolt and its
Glaciate Freeze Shock; with Reshiram, Fusion Flare and Ice Burn (the
`fusion_moves` of `Wildgrass.pokemon`). Each takes its place, its PP full,
and is not learnt; a move the game does not have is not taken. Separated,
each goes back; a Scary Face learnt again while fused is then known once,
at its first place, as the main games since Generation VIII. The sources
disagree on which Scary Face is kept (the first, or the one that was the
fusion move); this keeps the first. Necrozma's and Calyrex's moves do not
change.

Why: Better than the reference: the main games' Kyurem changes those
moves, where the reference's changes none.

- **Given** a Kyurem knowing Tackle, Scary Face and Glaciate, **when** it
  is fused with Zekrom, **then** it knows Tackle, Fusion Bolt and Freeze
  Shock.
- **Given** that Kyurem, Scary Face learnt again in place of Tackle,
  **when** it is separated, **then** it knows Scary Face and Glaciate.

Tests: `tests/party/fusion_test.gd::test_fused_kyurem_s_scary_face_and_glaciate_become_its_partner_s_moves`,
`tests/party/fusion_test.gd::test_separated_kyurem_gets_its_moves_back_one_scary_face_at_its_first_place`,
`tests/party/fusion_test.gd::test_calyrex_s_moves_do_not_change_fused_nor_separated`,
`tests/party/fusion_test.gd::test_the_moves_a_fusion_changes_are_the_main_games_kyurem_s`

### PTY-063 The save keeps the Pokémon fused in

- **Given** a fused Kyurem saved and loaded, **when** it is separated,
  **then** its Zekrom comes back as it was, bound; a save from before
  fusions has none.

Tests: `tests/party/fusion_test.gd::test_the_fused_pokemon_is_kept_through_json_and_bound_once_separated_after_a_load`

### PTY-064 The `fuse` mode: first a Pokémon of `base`, then one of the `partners`

Confirm asks nothing. The first must be of species `base`, not fused,
fainted nor an egg: "But it had no effect!". Then "Fuse with which
Pokémon?", said and on the line; the first again or another species: "It
cannot be fused with that Pokémon."; fainted (checked first): "… that
fainted Pokémon."; an egg: "… with an Egg.". Fused, "{pokemon} changed
Forme!" and the screen closes, -1 chosen; said even if no form changed,
as the reference. Cancel closes, nothing fused.

- **Given** Kyurem, Pichu, a fainted Zekrom, a Reshiram egg and Zekrom,
  **when** Kyurem is picked, then each other, **then** each is refused
  as above until Zekrom: "Kyurem changed Forme!".

Tests: `tests/party/fusion_test.gd::test_the_fuse_mode_s_first_pick_is_a_kyurem_not_fused_fainted_nor_an_egg`,
`tests/party/fusion_test.gd::test_the_fuse_mode_then_refuses_kyurem_itself_others_fainted_ones_and_eggs`,
`tests/party/fusion_test.gd::test_the_first_pick_again_is_refused_even_among_the_partners_and_done_is_said_anyway`,
`tests/party/fusion_test.gd::test_cancel_after_kyurem_is_picked_closes_nothing_fused`

### PTY-065 The `separate` mode separates a fused Pokémon of `base` while the party has room

Another species, one not fused, fainted or an egg: "But it had no
effect!"; the party full: "You have no room to separate the Pokémon.".

- **Given** a fused Kyurem in a party of 5, **when** it is picked,
  **then** "Kyurem changed Forme!", the screen closes, Zekrom is sixth.

Tests: `tests/party/fusion_test.gd::test_the_separate_mode_separates_a_fused_kyurem_while_the_party_has_room`,
`tests/party/fusion_test.gd::test_the_separate_mode_refuses_one_fused_of_another_species`

### PTY-066 `choose()` opens the fusion modes with `base` and `partners`

- **Given** `choose({"mode": &"fuse", "base": &"kyurem", "partners":
  [&"zekrom", &"reshiram"]})`, **when** Reshiram is fused, **then** it
  answers -1 and Kyurem is form 2.

Tests: `tests/party/fusion_test.gd::test_the_party_chooses_through_the_fuse_mode_and_answers_none`

## In a battle

### PTY-032 In a battle, Switch alone; the one out, a fainted one and an egg are refused, each said

The party keeps its order.

- **Given** the first Pokémon out, **when** Switch is chosen on it,
  **then** "Pichu is already in battle!"; on a fainted one "Eevee has no
  energy left to battle!"; on an egg "An Egg can't battle!".

Tests: `tests/party/party_screen_test.gd::test_the_battle_mode_sends_one_refusing_an_egg_one_fainted_and_the_one_out`

### PTY-033 A screen that can't be left names no cancel key

- **Given** a fainted Pokémon to replace, **when** the party screen opens,
  **then** its keys say "Confirm: choose", and cancel does nothing.

Tests: `tests/party/party_screen_test.gd::test_the_battle_mode_sends_one_refusing_an_egg_one_fainted_and_the_one_out`

Why: the reference still shows its cancel key there, which only buzzes.

### PTY-075 While the one switching out is held in, each Pokémon sent is refused first for it, the screen staying

The battle gives the party index of its Pokémon held in (Wrap, Mean Look;
`trapped`), on a switch the player asks, not on a replacement. Before an
egg, a fainted one or the one out, Switch says it.

- **Given** Plainmon held in by Mean Look, **when** the player asks to
  switch, **then** Switch on Plainmon, then on Aquamon, says "Plainmon
  can't be switched out!" each time, the party screen staying; Cancel goes
  back to the menu, Plainmon still out, "Plainmon can't escape!" never
  said.

Tests: `tests/battle/choosing_screen_test.gd::test_a_switch_while_held_in_is_refused_on_the_party_screen_which_stays`

### PTY-076 In a battle, the screen shows the battle's own Pokémon, in its order, not the party's

The battle hands its own (`fighting`): the team it was given (`team`), a
level cap's copies, never an ally's; each index chosen is the battle's.
The same for an item used in a battle.

- **Given** a party of three and a battle given the third then the first,
  an ally's Pokémon beside them, **when** POKÉMON is chosen, or an item of
  the bag, **then** the party screen shows the third, then the first.
- **Given** the first, second there, fainted, **when** Switch is chosen
  on it, **then** "Plainmon has no energy left to battle!" and the screen
  stays, though the party's second is not fainted.

Tests: `tests/battle/battle_team_screen_test.gd::test_a_switch_shows_the_battle_s_team_not_the_whole_party`,
`tests/battle/battle_team_screen_test.gd::test_an_item_shows_the_battle_s_team_not_the_whole_party`,
`tests/battle/battle_team_screen_test.gd::test_one_of_the_team_fainted_is_refused_though_the_party_s_at_its_place_is_not`

### PTY-034 An item in a battle: places noted, a refusal said, the move chosen among the battle's moves

Nothing is used on the screen: the battle uses it.

- **Given** an Ether in a battle, **when** Pichu is chosen, **then** its
  summary shows the battle's moves, the cursor on the one it can help; the
  move chosen is handed back, its PP untouched.

Tests: `tests/party/party_screen_test.gd::test_the_battle_item_mode_notes_who_can_take_it_says_a_refusal_and_asks_the_move`

## The summary

### PTY-035 Its top shows the picture, name, gender, ball, and marks for shiny, Pokérus and status

Pokérus infected or cured.

- **Given** Pichu infected by Pokérus, burnt, **when** its summary opens,
  **then** "Poké Ball  PKRS  BRN"; cured, "PKRS ✓"; shiny, "★".

Tests: `tests/party/summary_screen_test.gd::test_memo_shows_where_it_comes_from_its_level_and_its_memo`,
`tests/party/summary_screen_test.gd::test_the_level_limit_needs_nothing_more_and_a_cured_pokemon_says_so`,
`tests/party/summary_screen_test.gd::test_a_shiny_one_is_marked_and_a_species_naming_its_gender_shows_no_sign`

### PTY-036 A species whose name says its gender shows no gender sign

The `summary` config's `gender_in_name`, by default the two Nidoran, as
the reference's.

- **Given** Pichu named in `gender_in_name`, **when** a male Pichu's
  summary opens, **then** no sign.
- **Given** no `summary` config, **when** a female Nidoran, a male one
  and a male Pichu are shown, **then** no sign, no sign, ♂.

Tests: `tests/party/summary_screen_test.gd::test_a_shiny_one_is_marked_and_a_species_naming_its_gender_shows_no_sign`,
`tests/party/summary_screen_test.gd::test_by_default_the_two_nidoran_show_no_gender_sign`

### PTY-037 Memo says where the Pokémon comes from, its level, experience and item, then its memo

Its number is the one of the Pokédex shown, 000 if it is not in it; the
memo says when, where and at what level it was met.

- **Given** Pichu caught on Route 1 at level 5, **when** its Memo shows,
  **then** "Dex No. 172", its trainer, id, experience, what the next level
  needs, its item, and "We first met one another on …, and it was Route 1!
  At the time, this Pokémon was Lv. 5."

Tests: `tests/party/summary_screen_test.gd::test_memo_shows_where_it_comes_from_its_level_and_its_memo`,
`tests/party/summary_screen_test.gd::test_its_number_is_the_shown_pokedex_s_and_000_when_not_in_it`

### PTY-038 The memo's date is the day on the player's machine

- **Given** a Pokémon caught at 23:30 in Greenwich, **when** its memo
  shows, **then** its date is the machine's day there.

Tests: `tests/party/summary_screen_test.gd::test_the_memo_s_date_is_the_machine_s_day`

### PTY-039 At the level limit, nothing more is needed for the next level

- **Given** a level 100 Pokémon, **when** its Memo shows, **then** To Next
  Lv. is 0, the bar full.

Tests: `tests/party/summary_screen_test.gd::test_the_level_limit_needs_nothing_more_and_a_cured_pokemon_says_so`

### PTY-040 An egg shows its picture, name and ball, says where it was got and how close it is to hatching, and stays on Memo

Its memo is the line of how it was got (PTY-083), a line break, then its
egg watch.

- **Given** an egg received in Dark Cave, 1280 steps from hatching, **when**
  its summary opens, **then** "Egg" and "A mysterious Pokémon Egg that I
  was given in Dark Cave on …", then "Sounds can be heard coming from
  inside! It will hatch soon!", and left or right keep Memo.

Tests: `tests/party/summary_screen_test.gd::test_an_egg_says_how_close_it_is_to_hatching_and_stays_on_memo`

### PTY-083 An egg's memo says it received or found, a very mysterious one if long to hatch

Received (or not known): `egg_received`, from the zone and on the day its
egg was got. Found: `egg_found`, in the zone it was made in. Its form
hatching after 10240 steps or more: the `_long` line of each, a very
mysterious egg. An egg of no known day (`egg_at` 0) says today.

- **Given** a Ralts egg found, its form hatching in 10239 steps, **when**
  its memo shows, **then** "A mysterious Pokémon Egg that I found in Route
  1…"; at 10240, "A very mysterious Pokémon Egg I found…"; received, "…I
  received in Dark Cave…"; of no known day, today's date.

Tests: `tests/party/summary_screen_test.gd::test_an_egg_found_or_long_to_hatch_says_so_one_of_no_known_day_today`

Why: as the reference's memo of an egg (its lines 79 to 82).

### PTY-084 A Pokémon hatched from an egg says when and where its egg was got and where it hatched

Its `egg_how` set: `hatched_received` or `hatched_found` in place of the
met memo, with the egg's day (its catch's if not known) and zone.

- **Given** a Pichu hatched on Route 1 from an egg received in Dark Cave,
  **when** its memo shows, **then** "…I received the Egg on … from Dark
  Cave. It hatched on … when I was in Route 1!"; one found with no egg
  day, the hatching's day twice.

Tests: `tests/party/summary_screen_test.gd::test_a_pokemon_hatched_from_an_egg_says_when_and_where_the_egg_was_got`

Why: better than the reference, which says so only of an egg a script
or the day care gave; any egg hatched here knows where it was got.

### PTY-041 Stats show its nature, the stat it raises and the one it lowers marked, EVs, IVs and its ability

- **Given** a Lonely Pichu, **when** Stats shows, **then** "Attack ▲" in
  the raised colour, "Defense ▼" in the lowered one, each stat's EV and IV,
  "Ability : Static" and its description.

Tests: `tests/party/summary_screen_test.gd::test_stats_mark_the_nature_s_stats_and_show_the_ability`

### PTY-042 Moves show each move's type and PP, and the details of the one under the cursor

Category, power, accuracy (`---` for 0) and description, picking or not.

- **Given** Pichu knowing Cut and Growl, **when** Moves shows, **then**
  Cut's category, power 50, accuracy 95 and description; on Growl, power
  and accuracy "---".

Tests: `tests/party/summary_screen_test.gd::test_moves_show_their_pp_and_the_one_under_the_cursor`

Why: the reference shows the details only while moves are picked.

### PTY-043 Confirm picks moves: one held, then another swaps them; cancel lets go, then stops picking

The Pokémon and the page stay while picking.

- **Given** Cut, Growl and Tackle, **when** Cut is held then Tackle
  confirmed, **then** Tackle, Growl, Cut.

Tests: `tests/party/summary_screen_test.gd::test_moves_are_picked_and_swapped_cancel_letting_go_then_stopping`

### PTY-074 While moves are picked or one chosen, the pointer moves the cursor on a move, a click confirms there

On Moves and Contest, while moves are picked or one is chosen for an
item, the pointer moving over a move puts the cursor on it, with the
`cursor` sound. A left click puts the cursor there and does what confirm
does, with the `confirm` sound: holds the move or swaps it with the one
held; choosing, chooses it or says the item can't help it. A place without
a move, another page, or the summary not picking takes nothing. The wheel
and the right button are keys: up and down (the Pokémon before and after,
or the cursor's rows) and back (feature 45).

- **Given** moves picked, **when** the third move is clicked, then the
  first, **then** they are swapped.
- **Given** a move chosen for an item that can't help the second, **when**
  the second is clicked, **then** that is said and the summary stays.

Tests: `tests/party/summary_screen_test.gd::test_the_pointer_moves_the_cursor_on_a_move_a_click_holds_and_swaps`,
`tests/party/summary_move_choice_test.gd::test_a_click_chooses_the_move_under_the_pointer_or_says_no`

### PTY-044 The move cursor wraps as the reference's

- **Given** three moves, **when** left is pressed on the first, **then**
  the cursor is on the third.

Tests: `tests/party/summary_screen_test.gd::test_the_move_cursor_wraps_as_the_reference_s`

### PTY-045 Up and down show the list's other Pokémon, round; each one's cry plays, never an egg's

An egg shows Memo. Alone in its list, up and down do nothing.

- **Given** Pichu and an egg, **when** down is pressed on Stats, **then**
  the egg on Memo, no cry; down again, Pichu and its cry.

Tests: `tests/party/summary_screen_test.gd::test_up_and_down_show_the_list_s_other_pokemon_an_egg_on_memo`,
`tests/party/summary_screen_test.gd::test_its_cry_plays_on_opening_and_on_each_other_pokemon_never_an_egg_s`

### PTY-046 Left and right turn the pages round; the keys' line names where they lead

- **Given** Memo shown, **when** right is pressed three times, **then**
  Stats, Moves, Memo; on Memo the keys say "< Moves  Stats >".

Tests: `tests/party/summary_screen_test.gd::test_the_pages_turn_round_and_the_keys_name_where_they_lead`

## Contest and ribbons

### PTY-047 The Contest and Ribbons pages show only as the config says, never in a battle

Off by default.

- **Given** both pages on, **when** right is pressed from Memo, **then**
  Stats, Moves, Contest, Ribbons, Memo; opened from a battle, Memo, Stats,
  Moves only.

Tests: `tests/party/summary_contest_test.gd::test_the_config_shows_the_contest_and_ribbons_pages_never_in_a_battle`,
`tests/party/summary_contest_test.gd::test_the_pages_turn_through_contest_and_ribbons_and_a_battle_skips_them`,
`tests/party/summary_contest_test.gd::test_the_party_screen_opens_it_as_in_a_battle_from_its_battle_modes`

### PTY-048 In a Studio project, the pages follow Studio's settings

- **Given** Studio's `showRibbonsSummaryPage` on and
  `showContestSummaryPage` off, **when** the project is read, **then** the
  summary shows Ribbons, not Contest.

Tests: `tests/studio/layer_test.gd::test_studio_s_ribbons_and_summary_pages_are_the_engine_s`,
`tests/studio/data_import_test.gd::test_the_summary_s_config_as_studio_s_settings_unless_the_game_has_its_own`

### PTY-049 Contest shows each move's condition, and the Pokémon's five conditions and sheen

A move of no condition shows none.

- **Given** Pichu Cool 12, Cute 255, **when** Contest shows, **then** Cut
  "COOL", Growl "CUTE", and its conditions and sheen.

Tests: `tests/party/summary_contest_test.gd::test_the_contest_page_shows_the_conditions_and_the_moves_kinds`,
`tests/party/summary_contest_test.gd::test_a_move_of_no_contest_condition_shows_no_word`

### PTY-050 Picking on Contest shows a move's appeal, jamming and contest text, with the Moves page's cursor

- **Given** Contest, **when** Growl is picked, **then** "Appeal 2",
  "Jamming 3" and its contest text; back on Moves, the cursor is on Growl.

Tests: `tests/party/summary_contest_test.gd::test_picking_on_contest_shows_the_move_s_appeal_jamming_and_contest_text`

Why: the reference keeps a cursor a page.

### PTY-051 Ribbons show twelve at a time; confirm picks the first; with none, it says so and confirm buzzes

With no ribbon, the keys name no select.

- **Given** no ribbon, **when** Ribbons shows, **then** "No ribbons to
  display.", and confirm plays the buzzer alone.
- **Given** 13 ribbons, **when** Ribbons shows, **then** twelve; confirm
  picks the first, its name, description and title line shown.

Tests: `tests/party/summary_contest_test.gd::test_no_ribbon_says_so_and_confirm_buzzes_without_the_key_s_sound`,
`tests/party/summary_contest_test.gd::test_the_ribbons_show_twelve_at_a_time_and_confirm_picks_the_first`

Why: the reference names its select key with no ribbon, which only
sounds; keys that do nothing are hidden. Chosen by Ludovic, 2026-12-02.

### PTY-052 The ribbon cursor moves by one and by a row, kept within the ribbons; silent when it can't move

The rows shown follow it a row at a time.

- **Given** 14 ribbons picked on the first, **when** left is pressed,
  **then** it stays, silent; down to the third row, the rows shown go a row
  on.

Tests: `tests/party/summary_contest_test.gd::test_the_ribbon_cursor_moves_by_one_and_by_a_row_kept_within_the_ribbons`,
`tests/party/summary_contest_test.gd::test_a_ribbon_cursor_that_cannot_move_is_silent`,
`tests/party/summary_contest_test.gd::test_the_rows_shown_follow_the_cursor_a_row_at_a_time`

Why: the reference sounds the cursor even when it does not move.

### PTY-053 Confirm on a ribbon makes it the Pokémon's title, and takes it back

A ribbon that gives no title buzzes, its title key hidden.

- **Given** the Champion Ribbon picked, **when** confirm is pressed,
  **then** "Pichu the Champion" is its title; pressed again, none.

Tests: `tests/party/summary_contest_test.gd::test_confirm_gives_the_ribbon_s_title_and_takes_it_back`,
`tests/party/summary_contest_test.gd::test_a_ribbon_without_a_title_says_so_hides_the_key_and_buzzes`

### PTY-054 An unknown ribbon shows its id; cancel stops picking

- **Given** a Pokémon wearing `lost`, unknown, **when** Ribbons shows,
  **then** "lost".

Tests: `tests/party/summary_contest_test.gd::test_cancel_stops_picking_and_an_unknown_ribbon_shows_its_id`

### PTY-059 Cancel sounds once on the Moves and Ribbons pages

- **Given** a move held on Moves, **when** cancel lets it go, then stops
  picking, **then** one cancel sound each; on Ribbons, cancel stops
  picking with one.

Tests: `tests/party/summary_contest_test.gd::test_cancel_sounds_once_on_the_moves_and_the_ribbons_pages`

Why: Better than the reference: it plays the cancel sound twice there,
once for any page and once for the page's own cancel.

## Choosing a move for an item

### PTY-055 The summary shows Moves alone, the Pokémon alone, the question and cancel

Left, right, up and down move the cursor, never a page or a Pokémon.
Confirm closes with the move under the cursor, none swapped; cancel with
none.

- **Given** "Restore PP to which move?", **when** Growl is confirmed,
  **then** the summary closes with move 1, the moves in their order.

Tests: `tests/party/summary_move_choice_test.gd::test_it_shows_moves_alone_the_pokemon_alone_the_question_and_cancel`,
`tests/party/summary_move_choice_test.gd::test_confirm_closes_with_the_move_under_the_cursor_none_swapped`,
`tests/party/summary_move_choice_test.gd::test_cancel_closes_with_no_move`,
`tests/party/summary_move_choice_test.gd::test_any_move_is_taken_unless_said`

### PTY-056 The cursor opens on the first move the item helps

- **Given** an Ether that can help the second move only, **when** the
  summary opens, **then** the cursor is on the second.

Tests: `tests/party/summary_move_choice_test.gd::test_the_cursor_opens_on_the_first_move_the_item_helps`

Why: the reference opens on the first move.

### PTY-057 A move the item can't help is refused, the summary staying

With no move at all, confirm refuses.

- **Given** the cursor on a move whose PP are full, **when** confirm is
  pressed, **then** "It won't have any effect." and the summary stays.

Tests: `tests/party/summary_move_choice_test.gd::test_a_move_the_item_cannot_help_is_said_and_the_summary_stays`,
`tests/party/summary_move_choice_test.gd::test_without_a_move_confirm_refuses`

Why: the moves it can't help can't be hidden on the page, unlike the
party's choices; they are refused, as the reference does.

### PTY-058 Moves given are shown in place of the Pokémon's, which stay untouched

- **Given** a battle's Tackle at 4/35 PP, **when** the summary opens with
  it, **then** it shows "PP 4/35", and the Pokémon still knows Cut.

Tests: `tests/party/summary_move_choice_test.gd::test_the_moves_given_are_shown_the_pokemon_s_own_untouched`

## Switching protagonists

### PTY-100 A protagonist never played starts new in every part

- **Given** the one played with a potion, 300 money, a Pokémon, a badge,
  a look of their own and a species caught, **when** the game switches to
  May, never played, **then** May has an empty bag, no money, no Pokémon,
  a new trainer (default names, a new id, no badge), the player's own
  sheet and an empty Pokédex.

Tests: `tests/party/protagonists_test.gd::test_a_protagonist_never_played_starts_new_in_every_part`

Why: the reference crashes at the first switch to a protagonist never
played: what it takes back for the bag and the party is nothing.

### PTY-101 Switching back takes every part back and forgets what was set aside

- **Given** a switch to May, **when** the game switches back, **then**
  the bag, the money, the
  party, the trainer, the look and the Pokédex are as they were, and
  nothing is set aside under the first protagonist's name any more.

Tests: `tests/party/protagonists_test.gd::test_switching_back_takes_every_part_back_and_forgets_it`

### PTY-102 The PC, the story, the quests and the clock stay shared

- **Given** a Pokémon in a box and a flag set, **when** the game switches
  to May, **then** the box still holds it and the flag is still set.

Tests: `tests/party/protagonists_test.gd::test_the_pc_and_the_story_stay_shared`

Why: the reference switches the bag, the party, the trainer, the
appearance, the money and the Pokédex only; the owner chose the PC
shared (22/12). The play time is the clock's, the game's: the
reference's is the trainer's, which a switch sets back to 0:00.

### PTY-103 Only the parts asked are switched; the bag and the money apart

- **Given** the one played, **when** only the party and the trainer
  switch, **then** the bag, the money and the Pokédex stay.
- **Given** the one played, **when** only the bag switches, **then** the
  money stays; when only the money switches, the items stay.

Tests: `tests/party/protagonists_test.gd::test_only_the_parts_asked_are_switched`,
`tests/party/protagonists_test.gd::test_the_bag_and_the_money_switch_apart`

### PTY-104 Switching to the one played does nothing

- **Given** the one played named "", **when** the game switches to "",
  **then** it returns false, nothing is set aside and no switch is told.

Tests: `tests/party/protagonists_test.gd::test_switching_to_the_one_played_does_nothing`

### PTY-105 The one played is a story value, a switch told once

The value is the service's `current_value`, `protagonist` by default;
unset, the one played is "". A number read back from a save is the whole
number it was.

- **Given** `current_value` variable 51 at 1.0, **when** the game switches
  to "2", **then** the parts are set aside under "1" and variable 51 is
  "2"; with the default value, a condition `protagonist = may` holds
  after a switch to May; `switched` and `parts_changed` are emitted once
  each.

Tests: `tests/party/protagonists_test.gd::test_the_one_played_is_a_story_value_named_by_the_service`,
`tests/party/protagonists_test.gd::test_a_protagonist_never_played_starts_new_in_every_part`,
`tests/party/protagonists_test.gd::test_a_switch_is_told_once_with_both_names`

### PTY-106 A part is set aside and taken back alone; nothing set aside changes nothing

- **Given** a bag with potions and money, **when** the bag is set aside
  under "rival", **then** the items are gone, the money stays; taken
  back, the items are back, a potion picked up meanwhile gone.
- **Given** nothing set aside under "nobody", **when** it is taken back,
  **then** nothing changes.

Tests: `tests/party/protagonists_test.gd::test_a_part_set_aside_alone_and_taken_back_alone`,
`tests/party/protagonists_test.gd::test_taking_back_what_was_never_set_aside_changes_nothing`

Why: the reference crashes taking back a bag or a party never set aside.

### PTY-107 A party taken back sends the one there to the PC, if it can hold it

- **Given** a party set aside, then another Pokémon in the party, **when**
  the first is taken back, **then** the other is in a box.
- **Given** boxes with room for one and a party of two, **when** a party
  is taken back, **then** nothing moves, it stays set aside, logged.

Tests: `tests/party/protagonists_test.gd::test_a_party_taken_back_sends_the_one_there_to_the_pc`,
`tests/party/protagonists_test.gd::test_a_party_the_pc_cannot_hold_keeps_the_other_aside`

Why: the reference sends the party to the PC with no room checked: a
Pokémon the boxes cannot take is lost.

### PTY-108 Pokémon taken away are given back as withdrawn from the PC

They are kept where a party set aside under the same name is, as the
reference's. Given back, each goes to the party, else a box; one with
nowhere to go stays kept, logged.

- **Given** three Pokémon, **when** those at 2, 0, 7 and 0 are taken
  under "stolen", **then** the third and the first leave the party; given
  back, they follow the one left, the Pokédex's counts unchanged, and a
  second giving back gives none.
- **Given** a full party and room for one in the boxes, **when** two are
  given back, **then** one goes to the box, the other stays kept.
- **Given** a Pokémon, **when** it is taken away unkept, **then** nothing
  is set aside.

Tests: `tests/party/protagonists_test.gd::test_pokemon_taken_away_are_kept_then_given_back_not_caught_again`,
`tests/party/protagonists_test.gd::test_pokemon_given_back_to_a_full_party_go_to_a_box_or_stay_aside`,
`tests/party/protagonists_test.gd::test_pokemon_taken_away_unkept_are_gone`,
`tests/party/protagonists_test.gd::test_pokemon_taken_away_are_the_party_set_aside_under_that_name`

Why: the reference counts each Pokémon given back as caught again, and
gives the same Pokémon twice from its unnamed place, which it never
empties.

### PTY-109 A game's own part is switched with the others

- **Given** a game's part added, **when** the game switches to May and
  back, **then** it is reset, then restored. A name taken is refused, a
  part asked but not added is logged and skipped.

Tests: `tests/party/protagonists_test.gd::test_a_game_s_own_part_is_switched_with_the_others`,
`tests/party/protagonists_test.gd::test_a_part_not_added_is_logged_and_skipped`

### PTY-090 Growing or gaining experience may force the evolution

`Wildgrass.party.grow(pokemon, levels, forced)` and
`give_experience(pokemon, amount, forced)` pass `forced` (false by
default) to `evolve()`: an evolution on the way may not be cancelled.

- **Given** Pichu evolving at 11, **when** it grows a level and its
  evolution is cancelled, **then** a Pichu; forced, cancelling does
  nothing and it evolves; the same gaining experience.

Tests: `tests/studio/grow_words_test.gd::test_an_evolution_cancelled_unless_forced`
