# Mystery gifts

This page states what the engine does for mystery gifts today (what a gift
is, how it is checked, received and kept), and why where it differs from the
reference. How to use them: the wiki's
[Give mystery gifts](../wiki/Give-mystery-gifts.md).

## What a gift is

### GFT-001 A game has no gift until it sets some

The gifts are the `gifts` of the `mystery_gifts` config, none by default:
nothing is given, logged or saved.

- **Given** no `mystery_gifts` config, **when** its gifts are read, **then**
  there is none and nothing is logged.
- **Given** `config/mystery_gifts.json` with one gift, **when** they are
  read, **then** it is there, by its id.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_a_game_has_no_gift_by_default`,
`tests/mystery_gift/gift_reader_test.gd::test_the_gifts_are_read_from_the_config_s_file`

### GFT-002 A gift holds items, Pokémon, eggs, or a mix

`{giftId, title, items, creatures, eggs, code}`, the reference's own format.
An item is `{id, count}`, one by default; two lines of one item add up. A
Pokémon is at level 5 unless it says, an egg at 1. Key by key, a null is as
not given.

- **Given** 3 Potions, an Antidote and a Potion more, an Aquamon, a Flamon at
  level 30 and a Leafmon's egg, **when** the gift is read, **then** 4
  Potions, 1 Antidote, the Aquamon at 5, the Flamon at 30, then the egg at 1.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_a_gift_holds_its_items_its_pokemon_then_its_eggs`

### GFT-003 A gift's Pokémon says what is not drawn, in the reference's keys

`id`, `level`, `shiny`, `no_shiny` (it wins), `form`, `gender` (1 male, 2
female), `nature` (an id or a number), `given_name`, `captured_with`, `item`,
`ability`, `loyalty`, `stats` and `bonus` (its individual and effort values,
six numbers: HP, Attack, Defense, Speed, Special Attack, Special Defense; a
null leaves one), `moves` (null or `__undef__` keeps the level's move,
`__remove__` takes it away), `trainer_name`, `trainer_id`. The rest is drawn,
as any Pokémon's.

- **Given** every key set, **when** the gift is read, **then** each becomes
  the Pokémon maker's option.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_a_pokemon_s_keys_become_the_options_it_is_made_with`

### GFT-004 A gift with one wrong part is left out whole, logged, the others kept

The same checks for the game's files and for what comes from outside: types,
lengths, bounds, whole numbers, and each species, form, item, move, ability
and nature must be the game's. An item's count is 1 to 999, a level 1 to the
`pokemon` config's `max_level`, individual values 0 to 31, effort values
within `max_ev` and `max_ev_total`, a name 1 to 20 letters, a title 1 to 64.
Control characters are dropped from a text.

- **Given** a gift with an unknown species, a level of 5.5, 1,000 Potions,
  five moves, or nothing at all, **when** the gifts are read, **then** it is
  left out with one line in the log, and the next gift is there.
- **Given** an id that is a path to another folder's resource, **when** the
  gift is read, **then** it is left out.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_a_pokemon_with_a_wrong_part_leaves_its_whole_gift_out`,
`tests/mystery_gift/gift_reader_test.gd::test_a_gift_with_a_wrong_part_is_left_out`,
`tests/mystery_gift/gift_reader_test.gd::test_what_is_not_an_object_is_left_out`,
`tests/mystery_gift/gift_reader_test.gd::test_an_id_that_is_a_path_reaches_no_other_folder`,
`tests/mystery_gift/gift_reader_test.gd::test_control_characters_are_dropped_from_a_text`

Why: the reference checks nothing: a species it does not have stops the
game. A part left out alone would give less than announced. Chosen
2026-12-30.

### GFT-005 A key not known is logged and ignored

- **Given** a gift with `expires`, or a Pokémon with `colour`, **when** it is
  read, **then** it is kept and the key is named in the log.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_a_key_not_known_is_logged_and_ignored`

### GFT-024 A gift's title and names hold no tag nor placeholder

Neither `[`, `]`, `{`, `}` nor a backslash: such a gift is left out.

- **Given** a Pokémon named `[give=potion*5]` or `{value:secret}`, or such a
  title in one language, **when** the gift is read, **then** it is left out.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_a_text_that_could_act_as_it_is_shown_is_refused`

Why: the engine shows a Pokémon's name as a label, its placeholders filled: a
text from outside would show the story's values, and a game that says a title
as a message would run its tags. Chosen 2026-12-30.

### GFT-006 A gift's id is 1 to 64 letters, digits, `_`, `-` or `.`, or a whole number

- **Given** the id 42, **when** the gift is read, **then** its id is "42";
  one of 65 letters, or with a space or a bracket, is refused.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_an_id_may_be_a_whole_number_and_64_letters_at_most`,
`tests/mystery_gift/gift_reader_test.gd::test_a_gift_with_a_wrong_part_is_left_out`

Why: an id is read in conditions and names a gift for good. Chosen
2026-12-30.

### GFT-007 A gift holds 30 things at most, a list 200 gifts

- **Given** 29 lines of items and 2 eggs, **when** the gift is read, **then**
  it is left out; with 1 egg, it is kept.
- **Given** 201 gifts, **when** they are read, **then** the first 200 are
  there, and the log says so.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_a_gift_holds_30_things_at_most`,
`tests/mystery_gift/gift_reader_test.gd::test_200_gifts_of_a_list_are_read_at_most`

### GFT-008 Of two gifts with one id in a list, the first is kept

- **Given** two gifts `twin`, **when** they are read, **then** the first is
  there, the second logged and left out.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_of_two_gifts_with_one_id_the_first_is_kept`

### GFT-009 A title is a text, or one for each language

In the language shown, with its country or not; else in English; else in the
first given.

- **Given** a title in German, English and French, **when** the game is in
  Canadian French, **then** the French one; in Spanish, the English one;
  without English, the first.

Tests: `tests/mystery_gift/gift_reader_test.gd::test_a_title_shows_in_the_language_played_else_in_english_else_in_the_first`

Why: the reference has one title for everyone. Chosen 2026-12-30.

## Codes

### GFT-010 A code opens its gift, whatever its capitals and the spaces around it

- **Given** a gift of code `Spring-26`, **when** " sPRING-26 " is given,
  **then** the gift is received; `spring-27` or nothing opens none.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_a_code_opens_its_gift_whatever_its_capitals_and_the_space_around`

### GFT-011 A gift holds its code's fingerprint, never the code

`code` is the SHA-256 of the gift's id, a colon and the code in capitals:
the same code has another fingerprint on another gift. A code in clear leaves
the gift out, and the log does not repeat it.

- **Given** `one`'s fingerprint copied on the gift `two`, **when** the code is
  given, **then** it opens nothing.
- **Given** a gift with `"code": "SPRING"`, **when** it is read, **then** it
  is left out and the log names `make_code.gd`, not the code.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_a_code_s_fingerprint_is_its_gift_s_alone_and_does_not_show_it`,
`tests/mystery_gift/gift_reader_test.gd::test_a_code_in_clear_is_refused_and_not_logged`

Why: the reference's server keeps the codes; here the list is a file anyone
can open. A short code can still be found by trying them all. Chosen
2026-12-30.

### GFT-012 `make_code.gd` prints a code's fingerprint

`godot --headless --path <game> -s
res://addons/wildgrass/mystery_gift/make_code.gd -- <giftId> <CODE>`. A code
is 1 to 15 plain letters, digits and signs.

- **Given** the id `spring` and the code `Hello26`, **when** it runs, **then**
  it prints the fingerprint the game compares.
- **Given** a code of 16 letters, or no code, **when** it runs, **then** it
  prints why and ends with 1.

Tests: `tests/mystery_gift/make_code_test.gd::test_it_prints_the_fingerprint_the_game_compares`,
`tests/mystery_gift/make_code_test.gd::test_a_code_no_player_could_type_prints_none`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_code_has_1_to_15_plain_letters`

## Receiving a gift

### GFT-013 A gift gives all it holds

Items go to the bag, counted for quests, without a jingle each. Pokémon and
eggs go to the party, then the boxes. Their trainer is the player unless the
gift says another.

- **Given** 5 Potions, a shiny Aquamon at 12 and an egg, **when** the gift is
  received, **then** the bag has the Potions and the party both, the egg
  "received".
- **Given** a Pokémon of trainer Oak, 7, **when** it is received, **then** it
  is Oak's, not caught by the player.
- **Given** one place left in the party, **when** two Pokémon are received,
  **then** the second is in a box.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_a_gift_gives_its_items_its_pokemon_and_its_eggs`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_gift_s_trainer_is_the_pokemon_s`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_gift_spans_the_party_s_last_place_and_the_boxes`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_gift_s_items_count_for_quests_and_play_no_jingle`

### GFT-014 A gift is received once a game, wherever it comes from

Its id is written down before anything is given.

- **Given** a gift received by its id, **when** it is asked for again, by its
  id or its code, **then** it is refused as received already.
- **Given** a handler asking for it again as its first item comes, **then**
  it is refused too.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_a_gift_is_received_once`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_handler_of_the_gift_cannot_take_it_again`

### GFT-015 Without room for all of it, nothing is received and the gift stays

The bag is looked at first, item by item, as it will take them (`max_count`,
once for an item not consumed), a locked bag's too; then the places of the
party and the boxes, without limit if they grow.

- **Given** a bag that takes 10 Potions and holds 5, **when** a gift of 6 and
  an egg is asked for, **then** neither comes; one Potion less in the bag,
  6 are received.
- **Given** two places left, **when** a gift of three Pokémon and a Potion is
  asked for, **then** nothing comes; with three, all does.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_the_last_place_of_the_bag_is_enough_one_more_is_refused`,
`tests/mystery_gift/mystery_gifts_test.gd::test_an_item_not_consumed_fits_once`,
`tests/mystery_gift/mystery_gifts_test.gd::test_the_last_places_of_the_party_and_the_boxes_are_enough`,
`tests/mystery_gift/mystery_gifts_test.gd::test_one_place_too_few_for_the_pokemon_gives_nothing`,
`tests/mystery_gift/mystery_gifts_test.gd::test_boxes_that_grow_always_have_room`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_locked_bag_receives_a_gift`

Why: the reference looks at no room: a Pokémon too many is lost, the gift
used up. Chosen 2026-12-30.

### GFT-016 A gift refused as it is given is taken back whole, and may be asked for again

A game's handler may fill the bag or the boxes meanwhile. What was given is
taken back, from a locked bag too, the current box put back, an error logged.
What the Pokédex and the quests counted stays counted.

- **Given** a handler filling the bag as the first item comes, **when** the
  second is refused, **then** the first is gone, no Pokémon came, and the gift
  may be received once there is room.
- **Given** a handler filling the boxes as the first Pokémon comes, **when**
  the next is refused, **then** neither the item nor any Pokémon of the gift
  stays.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_an_item_refused_as_it_is_given_takes_the_others_back`,
`tests/mystery_gift/mystery_gifts_test.gd::test_an_item_refused_takes_the_others_back_from_a_locked_bag`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_pokemon_refused_as_it_is_given_takes_everything_back`

### GFT-017 A script gives a gift of the game's by its id, with a code or not

`Wildgrass.mystery_gifts.receive(id)`: the same checks, once only.

- **Given** an id the game does not have, **when** it is asked for, **then**
  nothing comes and the log names it.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_an_unknown_gift_gives_nothing`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_gift_is_received_once`

### GFT-018 `gift_received` tells a gift before the game is saved

- **Given** a handler that sets a flag, **when** a gift comes and the game is
  loaded, **then** the flag is set.

Tests: `tests/mystery_gift/mystery_gifts_save_test.gd::test_what_a_handler_changes_as_the_gift_comes_is_saved_with_it`

### GFT-019 The condition `mystery_gift:<id>` holds once the gift is received

- **Given** the gift `spring-1.b`, **when** it is received, **then**
  `mystery_gift:spring-1.b` holds; it did not before.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_a_condition_reads_a_gift_received`

### GFT-020 The protagonists share the gifts received

- **Given** a gift received, **when** another protagonist is played, **then**
  it is received for them too.

Tests: `tests/mystery_gift/mystery_gifts_save_test.gd::test_protagonists_share_the_gifts_received`

## A game's own source

### GFT-021 A game may plug a source of gifts; none is set by the engine

`Wildgrass.mystery_gifts.source`, a `WgMysteryGiftSource`: it lists gifts and
finds one by its code, in its own time. What it answers is checked as the
game's gifts are. The game's own gifts are looked at first, the source not
asked.

- **Given** a source knowing `SUMMER`, **when** the player gives it, **then**
  its gift is received, once; a code it does not know opens nothing; no
  answer is said as such.
- **Given** a code of the game's, **when** it is given, **then** the source is
  asked nothing.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_a_code_the_game_does_not_know_is_asked_to_the_source`,
`tests/mystery_gift/mystery_gifts_test.gd::test_the_game_s_own_gift_is_found_without_asking_the_source`

### GFT-022 The source's list leaves out what the player cannot take from it

One received already, one with a code, one wrong, and one whose id is a gift
of the game's: the game's wins.

- **Given** one of each and two others, **when** the list is asked for,
  **then** the two; one taken, the other alone.
- **Given** no source, or one that does not answer, **when** the list is asked
  for, **then** null.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_the_source_s_list_leaves_out_what_cannot_be_taken_from_it`

### GFT-023 A question to the source can be given up; its late answer gives nothing

`cancel()` answers at once whoever waits. A new question gives up the one
before; so do a new game and a game loaded.

- **Given** a code asked, **when** it is given up and the source then
  answers, **then** nothing is received; asked again, it is.
- **Given** a code asked, **when** another game is loaded or started, **then**
  that game receives nothing of it.

Tests: `tests/mystery_gift/mystery_gifts_test.gd::test_a_question_given_up_is_answered_at_once_and_its_late_answer_ignored`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_question_gives_up_the_one_before`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_new_game_never_gets_the_gift_asked_for_before`,
`tests/mystery_gift/mystery_gifts_test.gd::test_a_game_loaded_never_gets_the_gift_asked_for_before`

## A list on the Internet

### GFT-025 A game that sets no address never connects

The address is the `url` of the `mystery_gifts` config, empty by default.
With one, nothing is asked before the player asks for the list, or gives a
code the game's own gifts do not have.

- **Given** no address, **when** the list is asked for and a code given,
  **then** no request is made: null, and an unknown code.
- **Given** an address, **when** the game's gifts are read, or a code of
  theirs is given, **then** no request is made.

Tests: `tests/mystery_gift/online_list_test.gd::test_a_game_without_an_address_never_connects`,
`tests/mystery_gift/online_list_test.gd::test_an_address_alone_asks_nothing_until_the_player_does`,
`tests/mystery_gift/online_list_test.gd::test_a_code_of_the_game_s_files_connects_nowhere`

### GFT-026 The list is a plain JSON file, of the format of the game's own gifts

An array of gifts, or the `{"gifts": […]}` of a config file. It is read each
time it is asked for, checked as the game's gifts are.

- **Given** two gifts at the address, **when** the list is asked for, **then**
  both; one taken, the other alone.

Tests: `tests/mystery_gift/online_list_test.gd::test_the_list_at_the_address_is_read_and_a_gift_taken`,
`tests/mystery_gift/online_list_test.gd::test_a_game_s_config_file_put_online_is_read_too`

Why: the reference needs a server of its own; any web host serves a file.
Chosen 2026-12-30.

### GFT-027 A request says nothing of the player, their system nor the code given

It is a read of the address, with `User-Agent: Wildgrass` and
`Accept: application/json`, nothing else.

- **Given** a player's name and a code, **when** the list is read for either,
  **then** the server gets those two lines and the host's name only.

Tests: `tests/mystery_gift/online_list_test.gd::test_a_request_says_nothing_of_the_player_nor_of_their_system`

Why: the reference sends the player's id and the code to its server. The
name Godot sends by default tells the system. Chosen 2026-12-30.

### GFT-028 A code is looked for in the list, its gift never shown there

- **Given** a gift with a code in the list, **when** the list is asked for,
  **then** it is not there; its code gives it, once.

Tests: `tests/mystery_gift/online_list_test.gd::test_a_code_is_found_in_the_list_and_its_gift_never_listed`

### GFT-029 The address is `https://`, or this computer's

`http://` is for `localhost`, `127.0.0.1` and `[::1]` alone. A name or a
password in it, a space, a backslash or a letter outside plain ones is
refused: logged, and the game stays offline.

- **Given** `http://example.com`, `http://localhost.example.com` or
  `http://localhost@example.com`, **when** the config is read, **then** the
  address is refused, the game's gifts kept.
- **Given** a `timeout` out of 1 to 60 seconds, **when** it is read, **then**
  10 is used, and the log says so.

Tests: `tests/mystery_gift/online_list_test.gd::test_an_address_is_https_or_this_computer_s`,
`tests/mystery_gift/online_list_test.gd::test_a_wrong_address_or_timeout_is_logged_and_the_default_kept`

### GFT-030 An answer that is not the list is no answer

Another status than 200, a redirection, a list past 256 KB, what is not a
JSON list, a server not there or silent past `timeout` seconds: null, or
`NO_ANSWER` for a code, one line in the log. A redirection is not followed.

- **Given** an answer that sends to another address, **when** the list is
  asked for, **then** null, and the other address is asked nothing.
- **Given** a list of 256 KB, **when** it is asked for, **then** it is read;
  one byte more, null.

Tests: `tests/mystery_gift/online_list_test.gd::test_an_answer_that_is_not_a_list_is_no_answer`,
`tests/mystery_gift/online_list_test.gd::test_a_page_not_found_is_no_answer`,
`tests/mystery_gift/online_list_test.gd::test_an_address_that_sends_elsewhere_is_not_followed`,
`tests/mystery_gift/online_list_test.gd::test_a_list_past_256_kilobytes_is_refused`,
`tests/mystery_gift/online_list_test.gd::test_no_server_or_a_silent_one_is_no_answer`

Why: a redirection would lead the player to an address the game did not
choose. Chosen 2026-12-30.

### GFT-031 Given up, the request ends

- **Given** a silent server, **when** the question is given up, **then** null
  at once and the request is closed; asked again, the list comes.

Tests: `tests/mystery_gift/online_list_test.gd::test_given_up_the_request_ends_and_another_may_be_made`

### GFT-032 A game's source takes the address's place

- **Given** a source and an address, **when** the list is asked for, **then**
  the source's, and the address is asked nothing.

Tests: `tests/mystery_gift/online_list_test.gd::test_the_game_s_source_takes_the_address_s_place`

## The screens

Four, each replaceable: `mystery_gift` (the menu and the code),
`mystery_gift_online`, `mystery_gift_received`, `mystery_gift_opening`. Their
look in a Studio project: SLK-045 to SLK-052.

### GFT-033 `open()` opens the menu, and waits until the player leaves it

Nothing in the engine opens it by itself. Open already, nothing.

- **Given** the menu open, **when** a script calls `open()` again, **then**
  no second one opens and the call ends at once.

Tests: `tests/mystery_gift/mystery_gift_screens_test.gd::test_opened_again_meanwhile_the_menu_does_nothing`,
`tests/mystery_gift/mystery_gift_screens_test.gd::test_the_menu_s_cursor_goes_round_and_opens_the_line`

### GFT-034 The menu has an Internet line with an address or a source only

A code, the Internet, the gifts received, in this order; the cursor goes
from the last line to the first. Opening the menu asks the source nothing.

- **Given** neither, **when** the menu opens, **then** two lines, the code
  and the gifts received; with a source, three.

Tests: `tests/mystery_gift/mystery_gift_screens_test.gd::test_without_an_address_the_menu_has_no_internet_line`,
`tests/mystery_gift/mystery_gift_screens_test.gd::test_the_menu_s_cursor_goes_round_and_opens_the_line`,
`tests/mystery_gift/mystery_gift_screens_test.gd::test_the_pointer_moves_the_cursor_and_takes_a_line`

### GFT-035 A code typed is looked for, its gift received, the game saved, the gift opens

The naming screen asks for 15 letters at most; the code shows in capitals
while it is looked for, a second at least; "Saving…" stays a second; the gift
opens; then the menu is back.

- **Given** the code of a gift, **when** `spring` is typed, **then** SPRING
  shows, the gift is the player's and the game is written before it opens.

Tests: `tests/mystery_gift/mystery_gift_screens_test.gd::test_a_code_s_gift_is_received_saved_and_opens_then_the_menu_is_back`

### GFT-036 An empty code goes back to the menu

Spaces alone too: nothing is asked nor said.

- **Given** the naming screen, **when** it is confirmed empty, **then** the
  menu's lines.

Tests: `tests/mystery_gift/mystery_gift_screens_test.gd::test_an_empty_code_goes_back_to_the_menu`

Why: the reference looks for the empty code and says it is wrong. Chosen
2026-12-30.

### GFT-037 A code refused says why, then asks for another

Whatever the reason: it opens nothing, it was used, no room in the bag, no
room for its Pokémon, no answer, a gift that fails. Yes opens the naming
screen on the code typed; no, or cancel, goes back to the menu.

- **Given** a code that opens nothing, **when** the player says yes, **then**
  the naming screen holds it.
- **Given** a full bag, **then** "Your bag has not enough room for this
  gift…", nothing received.

Tests: `tests/mystery_gift/mystery_gift_screens_test.gd::test_a_code_that_opens_nothing_is_said_and_may_be_typed_again`,
`tests/mystery_gift/mystery_gift_screens_test.gd::test_why_a_code_s_gift_cannot_be_received_is_said`,
`tests/mystery_gift/mystery_gift_screens_test.gd::test_no_room_for_its_pokemon_is_said_and_nothing_received`

### GFT-038 A gift the game cannot save is received, opens, then is said not saved

See SAV-093: "Saving…" does not show, and once the gift is open and its
message read, "The game could not be saved."

- **Given** the flag `save_disabled`, **when** a code gives its gift,
  **then** it is the player's, it opens, then the message.

Tests: `tests/mystery_gift/mystery_gift_screens_test.gd::test_a_gift_the_game_cannot_save_is_said_received_then_not_saved`

### GFT-039 The cancel key gives up what is looked for

A code goes back to the menu, the list closes; a screen closed meanwhile
gives up too. The late answer gives nothing (GFT-023). While a gift of the
list is being received, cancel does nothing.

- **Given** a source that has not answered, **when** cancel is pressed,
  **then** the menu, `cancel()` called; its answer come later, nothing is
  received.

Tests: `tests/mystery_gift/mystery_gift_screens_test.gd::test_cancel_gives_up_a_code_looked_for_its_late_answer_gives_nothing`,
`tests/mystery_gift/mystery_gift_screens_test.gd::test_the_menu_closed_as_a_code_is_looked_for_receives_nothing`,
`tests/mystery_gift/mystery_gift_screens_test.gd::test_the_menu_closed_as_the_wait_is_still_being_written_leaves_no_message`,
`tests/mystery_gift/mystery_gift_online_screen_test.gd::test_cancel_gives_up_the_list_looked_for`

Why: the reference waits for its server with no way out; an address may be
slow for up to a minute. Chosen 2026-12-30.

### GFT-048 Closed or freed at any moment, nothing is stuck

While a gift is looked for, a message is written or read, or a gift opens: a
wait's message goes with its screen, any other is read as usual, `open()`
ends, and the menu can be opened again.

- **Given** the menu and the opening freed as the gift opens, **when** the
  message under way is read, **then** no screen is left, the gift is the
  player's, and the menu opens again.

Tests: `tests/mystery_gift/mystery_gift_screens_test.gd::test_closed_or_freed_at_any_moment_nothing_is_stuck_and_the_menu_opens_again`

### GFT-040 The list shows six gifts at a time; one taken is received and the list closes

Its opening shows as a code's does. A gift received is no longer in the list
when it opens again. One refused says why, then the list closes. Up on the
first gift and down on the last do nothing.

- **Given** two gifts, **when** the second is taken, **then** it opens, the
  menu is back, and the list opened again shows the first alone.
- **Given** 8 gifts, **when** down is pressed 6 times, **then** the second to
  the seventh show, the seventh under the cursor.

Tests: `tests/mystery_gift/mystery_gift_online_screen_test.gd::test_a_gift_of_the_list_is_received_then_no_longer_there`,
`tests/mystery_gift/mystery_gift_online_screen_test.gd::test_the_list_shows_six_gifts_and_follows_the_cursor`,
`tests/mystery_gift/mystery_gift_online_screen_test.gd::test_a_gift_of_the_list_refused_says_why_and_the_list_closes`

### GFT-041 No gift to choose from, or no answer, is said; an empty list never shows

- **Given** a source of no gift, **when** the list is opened, **then** "No
  gift was found."; one that does not answer, "No answer…"; read, the menu.

Tests: `tests/mystery_gift/mystery_gift_online_screen_test.gd::test_no_gift_left_or_no_answer_is_said_never_an_empty_list`

### GFT-042 Leaving the list is asked, "No" under the cursor

- **Given** the list, **when** cancel then confirm are pressed, **then** the
  list is still there; yes chosen, the menu.

Tests: `tests/mystery_gift/mystery_gift_online_screen_test.gd::test_leaving_the_list_is_asked_no_under_the_cursor`

### GFT-043 The gifts received show the newest first, without a date

From the one under the cursor, seven at a time. Without any, "No gift was
found."

- **Given** A received then B, **when** the screen opens, **then** B, A;
  down, A alone.

Tests: `tests/mystery_gift/mystery_gift_received_test.gd::test_the_gifts_received_show_the_newest_first`,
`tests/mystery_gift/mystery_gift_received_test.gd::test_with_none_received_it_says_so_and_opens_nothing`

### GFT-044 A gift received opens on its Pokémon, its eggs, then its items, four a page

Confirm opens it, cancel closes it, then the screen. Left and right turn its
pages, from the last to the first. An egg shows as "Egg", not its species.
What the game has no more shows its id, without a picture. A picture is
drawn a pixel for a pixel. With more than one page, the one shown is written
at the bottom right, "2/3"; a name too long stops before it.

- **Given** an Aquamon, a Leafmon's egg, 3 Potions and 2 other items,
  **when** the gift is opened, **then** Aquamon, Egg, x3 Potion and one more; right, the last; right, the
  first page. Its number goes "1/2", "2/2", "1/2".
- **Given** a gift of one thing, **when** it is opened, **then** no number.

Why: the reference turns its pages without saying there are any. Chosen
2026-12-30.

Tests: `tests/mystery_gift/mystery_gift_received_test.gd::test_a_gift_opens_on_its_pokemon_its_eggs_then_its_items_four_a_page`,
`tests/mystery_gift/mystery_gift_received_test.gd::test_the_page_s_number_shows_with_several_pages_only`,
`tests/mystery_gift/mystery_gift_received_test.gd::test_the_longest_name_stops_before_the_page_s_number`,
`tests/mystery_gift/mystery_gift_received_test.gd::test_what_the_game_has_no_more_shows_its_id`

### GFT-045 A gift opening falls, opens in a white flash, then shows what it held

3.9 seconds, no key taken; then the jingle `item`, the title, what it held,
and "You received the gift …!". The message read, left and right turn the
pages, confirm or cancel closes it.

- **Given** a gift, **when** it opens, **then** it is not there before 1 s, on the
  ground at 2 s, all is white at 3.5 s, and cancel does nothing meanwhile.
- **Given** no gift, **when** the screen is opened, **then** it closes.

Tests: `tests/mystery_gift/mystery_gift_received_test.gd::test_a_gift_opens_step_by_step_no_key_taken`,
`tests/mystery_gift/mystery_gift_received_test.gd::test_opened_without_a_gift_it_closes`

### GFT-046 The pointer moves the cursor and takes a line

A left click confirms, a right one cancels. On a gift open, the wheel turns
its pages, and a click or a tap on the page's number the next one; elsewhere
the wheel is up and down.

- **Given** the menu, **when** the pointer goes over the third line, **then**
  the cursor is there; a click on the second opens it.
- **Given** two gifts received, **when** the second is clicked, **then** it
  opens.
- **Given** a gift opening, its message read, **when** the page's number is
  tapped, **then** the next page; elsewhere, it closes.

Tests: `tests/mystery_gift/mystery_gift_received_test.gd::test_a_click_on_the_page_s_number_turns_the_page_on_both_screens`,
`tests/mystery_gift/mystery_gift_screens_test.gd::test_the_pointer_moves_the_cursor_and_takes_a_line`,
`tests/mystery_gift/mystery_gift_screens_test.gd::test_the_right_button_cancels_and_the_wheel_steps`,
`tests/mystery_gift/mystery_gift_received_test.gd::test_the_pointer_opens_a_gift_and_turns_its_pages`

### GFT-047 A title is shown as written, never read as a tag

Even one a changed save brings (a gift's own is refused as it is read,
GFT-024).

- **Given** a gift received titled `[give=potion*5]`, **when** the screens
  show it, **then** those very signs, and no Potion is given.

Tests: `tests/mystery_gift/mystery_gift_screens_test.gd::test_a_title_is_shown_as_written`
