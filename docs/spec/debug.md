# Debug

This page states what the engine does for its debug tools and its log
today, and why where it differs from the reference. How to use them: the
wiki's [Add a debug option](../wiki/Add-a-debug-option.md) and
[Read the log](../wiki/Read-the-log.md).

## The Debug entry

### DBG-001 The pause menu has a Debug entry, before Exit, in a debug build

- **Given** the engine started in a debug build, **when** the pause
  menu's entries are read, **then** Debug comes just before Exit.

Tests: `tests/core/wildgrass_test.gd::test_the_autoload_provides_every_service`

### DBG-002 The `debug` config's `enabled` says when it shows: `auto` in a debug build only, `true`, `false`

- **Given** no `debug` config, **when** the game is a release build,
  **then** no Debug entry; in a debug build, one.
- **Given** `enabled` `true`, **when** the game is a release build,
  **then** the entry shows; `false` hides it in a debug build too.

Tests: `tests/debug/debug_test.gd::test_the_entry_shows_as_enabled_says_auto_meaning_a_debug_build`

### DBG-003 A wrong `debug` config is corrected and logged

A wrong `enabled` is `auto`; an hour out of 0 to 24, not a pair, or given
twice is left out; a speed not above 0 or above 4 is left out; a
key Godot does not know is its default (`walk_through_key` `Ctrl`,
`win_key` `F4`, `lose_key` `F5`, `flee_key` `F6`, `catch_key` `F7`); a
`give_level` out of 1
to 100 is 50.

- **Given** `enabled` `sometimes`, the hours dawn 6 and late 25, the
  speeds 2, 0, -1, 4, 8, the key `Ctrlz`, the level 101, **when** the
  config is read, **then** `auto`, dawn 6 alone, 2 and 4, `Ctrl`, 50, and
  each fix is logged.

Tests: `tests/debug/debug_test.gd::test_a_wrong_config_is_corrected`,
`tests/debug/debug_test.gd::test_an_hour_given_twice_is_kept_once`

## Pages and tools

The tools are the `debug` screen and the species view, `species_view`,
each replaceable as any screen (FND-023).

### DBG-004 The first page keeps the engine's tools and the game's apart, the game's hidden while it has none

The first page, titled Debug, has two lines: Engine and Game. With no
game tools, Debug opens the engine's page at once.

- **Given** a game with no tools, **when** the tools open, **then** the
  engine's page, Fill the bag first and Back last.
- **Given** a game's tool added, **when** the tools open, **then**
  Engine, Game, Back, under the title Debug.

Tests: `tests/debug/debug_test.gd::test_the_first_page_keeps_the_engine_and_the_game_apart_the_game_hidden_while_empty`,
`tests/debug/debug_test.gd::test_the_first_page_is_titled_debug_and_a_tool_s_lines_stay_its_own`

### DBG-005 A game's tool goes to the Game page, at its end or before another, and may be hidden

`shown`, a callable: false hides the line.

- **Given** Give the rod and Heal, **when** Skip is added before Heal,
  **then** Give the rod, Skip, Heal; Skip's `shown` false, it is gone.

Tests: `tests/debug/debug_test.gd::test_a_game_s_tools_go_to_its_page_before_another_hidden_or_removed`

### DBG-006 A tool added again under its id replaces it; a tool removed is gone

An engine tool or page may be removed too, not the Engine and Game pages.

- **Given** the rod tool, **when** a tool of the same id is added,
  **then** one line, the new one; Heal removed, it is gone, and removing
  it again answers false.
- **Given** the engine's tools, **when** Speed and the Warp page are
  removed, **then** neither shows on the engine's page; Hour still does.

Tests: `tests/debug/debug_test.gd::test_a_game_s_tools_go_to_its_page_before_another_hidden_or_removed`

### DBG-007 A game may put a tool on the engine's page, but no page of its id

- **Given** a game's tool for the engine's page before Hour, **when** the
  page is shown, **then** it comes just before Hour.
- **Given** a game's page named `engine`, **when** it is added, **then**
  it is refused and an error logged.

Tests: `tests/debug/debug_test.gd::test_a_game_s_tools_go_to_its_page_before_another_hidden_or_removed`,
`tests/debug/debug_test.gd::test_the_first_page_keeps_the_engine_and_the_game_apart_the_game_hidden_while_empty`

### DBG-008 A page's lines may be made by the game when it is shown

A line made with `lines` instead of an action opens a page of them, its
label the title; one with both runs its action.

- **Given** a page Bell quest whose lines give Ring, **when** the page is
  read, **then** Ring.
- **Given** a made line Steps whose lines give Ring, **when** it is
  chosen, **then** a page titled Steps shows Ring and Back; cancel comes
  back.

Tests: `tests/debug/debug_test.gd::test_the_first_page_keeps_the_engine_and_the_game_apart_the_game_hidden_while_empty`,
`tests/debug/debug_test.gd::test_a_line_made_with_lines_opens_a_page_of_them_one_with_an_action_runs_it`

### DBG-009 A page lists its lines then Back; Back and cancel go up a page, then close the tools

- **Given** the Game page, then the Bell quest page opened, **when** Back
  then cancel twice are pressed, **then** the Game page, the first page,
  then the tools close.

Tests: `tests/debug/debug_test.gd::test_pages_open_and_back_and_cancel_go_up_then_close`

### DBG-010 A tool that answers true keeps the page open, its label read again

A setting cycled in place.

- **Given** a tool labelled "Count: 0", **when** it is chosen, **then**
  the page stays and reads "Count: 1".

Tests: `tests/debug/debug_test.gd::test_a_tool_keeping_the_page_has_its_label_read_again_and_one_closing_runs_what_it_asked_after`

### DBG-011 A tool that answers false closes the tools; what it asked with `then()` runs after

- **Given** a tool asking for a call with `then()`, **when** it is chosen,
  **then** the tools close, and the call runs on the next frame, not
  before.

Tests: `tests/debug/debug_test.gd::test_a_tool_keeping_the_page_has_its_label_read_again_and_one_closing_runs_what_it_asked_after`

### DBG-012 From the pause menu, Back returns to it, and a tool that closes closes the menu too

- **Given** Debug opened from the pause menu, **when** cancel is pressed,
  **then** the menu shows again; a closing tool chosen, no screen is left.

Tests: `tests/debug/debug_test.gd::test_from_the_pause_menu_a_tool_closing_closes_the_menu_and_back_returns_to_it`

### DBG-013 A page taller than the screen scrolls with the cursor, which goes round

- **Given** a page of thirty tools, **when** up is pressed on the first,
  **then** the cursor is on Back and the page scrolled down.

Tests: `tests/debug/debug_test.gd::test_a_page_taller_than_the_screen_scrolls_with_the_cursor`

### DBG-055 A tool that answers `BACK` goes up a page, to the line it was opened from

A choice made on a page of choices: the page above shows what was chosen.

- **Given** a page Second line, opened from the second line of its page,
  **when** a tool of it answers `BACK`, **then** the page above shows, the
  cursor on Second line.

Tests: `tests/debug/debug_test.gd::test_a_choice_made_goes_up_a_page_to_the_line_it_was_opened_from`

### DBG-056 Left and right move ten lines, stopping at the first and the last

- **Given** a page of thirty tools, **when** right is pressed on the first,
  **then** the eleventh; right again and again, Back; left from the third,
  the first.

Tests: `tests/debug/debug_test.gd::test_left_and_right_move_ten_lines_stopping_at_the_ends`

### DBG-043 A game's debug screen may draw its lines its own way

`WgDebugScreen.refresh()` reads the page, then calls `_draw_lines()`,
which makes a control per line in `_buttons`: the engine's, a button
each in the list. A screen of a game's may override it with controls of
its own; the cursor, the labels and the tools work the same, `labels()`
reading each button's or label's text.

- **Given** Studio's debug screen, whose lines are labels, **when** it
  opens, **then** `labels()` lists the engine's lines then Back, and
  confirm on Game opens the Game page.

Tests: `tests/studio/debug_look_test.gd::test_a_band_with_the_title_the_lines_in_the_player_s_frame_the_keys_at_the_bottom`,
`tests/studio/debug_look_test.gd::test_ten_lines_at_a_time_the_window_following_the_cursor_round`

### DBG-014 The tools open once at a time

- **Given** the tools open, **when** they are opened again, **then**
  nothing opens; closed, they open again.

Tests: `tests/debug/debug_test.gd::test_the_tools_open_once_at_a_time`

### DBG-015 The tools' own words are keys the game translates

See TXT-001.

## The engine's tools

### DBG-016 The engine's page lists its tools in a set order; Quests and Species only when there are some

Fill the bag, Quests, Hour, Weather, Species, Fill the Pokédex, Speed,
Empty the bag, Empty the Pokédex, Warp, Reload the map, Through walls,
Encounters, Followers, Save here, Flags and values, Test a battle, Heal
the party, Give a Pokémon, Edit a Pokémon (with a Pokémon only, DBG-057),
Give items (with items only), Money, Badges (with badges only).

- **Given** a map shown and no quest nor species, **when** the page is
  read, **then** the list without Quests, Species, Give a Pokémon, Edit a
  Pokémon and Give items; a quest and a species registered, they come in their
  places.

Tests: `tests/debug/engine_tools_test.gd::test_the_engine_page_lists_mirage_s_tools_then_the_others`

### DBG-017 Fill the bag gives every item but key items, more of each in turn, up to the bag's most

3 of the first, 4 of the next, and so on; then it says so.

- **Given** the bag's `max_count` 4 and a Potion, a bike (a key item),
  an Antidote and a Repel, **when** the bag is filled, **then** 3, 0, 4
  and 4, and "Test items were added to the bag.".

Tests: `tests/debug/engine_tools_test.gd::test_fill_the_bag_gives_every_item_but_key_ones_more_each_time_up_to_the_limit`

### DBG-018 Empty the bag takes everything out

- **Given** a filled bag, **when** it is emptied, **then** it holds no
  Potion nor Antidote.

Tests: `tests/debug/engine_tools_test.gd::test_fill_the_bag_gives_every_item_but_key_ones_more_each_time_up_to_the_limit`

### DBG-019 The Hour cycles the config's hours, then the real hour again, the page kept open

The label names the moment forced; an hour of none of them reads real.

- **Given** the default hours, **when** Hour is chosen five times,
  **then** dawn 6.5, day 12, dusk 19, night 23, then real.

Tests: `tests/debug/engine_tools_test.gd::test_the_hour_cycles_the_config_s_then_the_real_one_and_stays_open`

### DBG-020 The Weather cycles the weathers, the page kept open, and names a map's own

- **Given** Clear and a Rain known, **when** Weather is chosen twice,
  **then** the page stays, reading "Weather: Rain" then "Weather: Clear".
- **Given** a map whose own weather is rain, **when** the tool's line is
  read with no weather forced, **then** "Weather: Clear (this map:
  Rain)".

Tests: `tests/debug/engine_tools_test.gd::test_the_weather_cycles_and_stays_open`

### DBG-021 Fill the Pokédex catches one species in three of the dex shown, sees the next, leaves the next; Empty the Pokédex forgets them

- **Given** four species, **when** the Pokédex is filled, **then** the
  first caught, the second seen, the third not seen, the fourth caught,
  and "The Pokédex was filled."; emptied, none is seen.
- **Given** a regional dex of Ivysaur then Charmander shown, **when** it
  is filled, **then** Ivysaur caught, Charmander seen, Bulbasaur unseen.

Tests: `tests/debug/engine_tools_test.gd::test_fill_the_pokedex_catches_one_in_three_sees_the_next_and_empty_forgets_them`

### DBG-022 The Speed cycles the config's speeds for the player's steps only, the page kept open

Running too, its followers keeping up; not another walker's steps, nor
the game's time. A speed off the list goes back to the first.

- **Given** Speed x2, **when** the player steps, walking or running,
  **then** twice as fast; another walker as before, the game's time
  scale 1.
- **Given** Speed x2 and a follower, **when** the player steps, **then**
  the follower's step is as fast as the player's.

Tests: `tests/debug/engine_tools_test.gd::test_the_speed_cycles_the_config_s_speeds_for_the_player_s_steps_only`,
`tests/debug/engine_tools_test.gd::test_with_speed_the_player_s_followers_keep_up`

### DBG-023 Quests lists a line per quest: Start over, Next objective, Finish, each said, then the map reloaded

Next objective completes the next objective not done, a hidden one too;
Finish completes the quest. Next objective closes the tools.

- **Given** the Bell quest of three objectives, **when** Next objective
  is chosen, **then** the first is done, the second not, "Bell quest:
  one objective more." is said and the map reloads.
- **Given** it finished, **when** Finish is chosen again, **then** "Bell
  quest is already done.".

Tests: `tests/debug/engine_tools_test.gd::test_a_quest_moves_on_finishes_and_starts_over_each_said_then_the_map_reloaded`

### DBG-024 Start over forgets the quest; one not started says so

- **Given** the Bell quest finished, **when** Start over is chosen,
  **then** it is no longer finished, "Bell quest: started over." is said
  and the map reloads; chosen again, "Bell quest has not started.".

Tests: `tests/debug/engine_tools_test.gd::test_a_quest_moves_on_finishes_and_starts_over_each_said_then_the_map_reloaded`

### DBG-025 Warp lists the maps of the maps folder and warps to the map's first spawn point

A file that is no map is not listed.

- **Given** the maps `cave` and `town` and a text file, **when** Warp is
  opened, **then** cave and town; cave chosen, the player stands on its
  spawn point.

Tests: `tests/debug/engine_tools_test.gd::test_warp_lists_the_maps_and_goes_to_the_first_spawn_point`

### DBG-070 Warp's first line, To a cell, lists the map shown then every map, and asks a column and a row

- **Given** the town shown, **when** To a cell is opened, **then** This
  map, cave, town; with no map shown, cave, town.

Tests: `tests/debug/engine_tools_test.gd::test_warp_offers_a_cell_first_of_the_map_shown_then_of_each`

### DBG-071 A cell is asked within the map's size, from its middle, and reached once the tools close, whatever stands there

Up to 999 on a map of no size.

- **Given** a cave of 8 by 8 cells, **when** its column is asked, **then**
  from 4, ten more goes round to 6; the row 5 chosen, the player stands on
  (6, 5) of the cave.

Tests: `tests/debug/engine_tools_test.gd::test_a_cell_of_another_map_is_asked_within_its_size_then_reached`,
`tests/debug/engine_tools_test.gd::test_a_map_of_no_size_asks_up_to_999`

### DBG-072 On the map shown, the cell asked starts from the player's; cancelled, the page stays

Counted from that map's corner, though it stands beside another.

- **Given** the player on (5, 7), **when** This map is chosen, **then**
  the column from 5, the row from 7; either cancelled, the tools stay
  open and the player does not move.

Tests: `tests/debug/engine_tools_test.gd::test_a_cell_of_the_map_shown_starts_from_the_player_a_cancel_stays`,
`tests/debug/engine_tools_test.gd::test_the_map_shown_away_from_the_origin_counts_its_own_cells`

### DBG-026 Reload the map and Save here show on a map only; Reload builds the map again, the player where it stood

- **Given** no map, **when** the page is read, **then** neither line; on
  the town, both, and Reload the map builds it again with the player on
  its cell.

Tests: `tests/debug/engine_tools_test.gd::test_reload_and_save_here_show_on_a_map_only`

### DBG-027 Through walls, the player alone walks through tiles and characters

Past a game's own rule on steps too; another walker is still blocked.

- **Given** a wall right of the player, **when** Through walls is on,
  **then** the player may step there, and onto a character; off, not.

Tests: `tests/debug/engine_tools_test.gd::test_through_walls_the_traveller_alone_walks_anywhere`

### DBG-028 Through walls, doors, triggers and wild steps still work

- **Given** Through walls on, **when** the player walks into a door,
  **then** it warps to the cave.
- **Given** Through walls on and a trigger on a wall's cell, **when** the
  player steps there, **then** the trigger runs and the step counts for
  the wild Pokémon (a Repel's steps go down).

Tests: `tests/debug/engine_tools_test.gd::test_through_walls_doors_triggers_and_wild_steps_still_work`

Why: the reference's walk through walls counts no step for the wild
Pokémon. Here the Encounters tool (never) silences them on its own: the
two tools stay apart.

### DBG-029 Encounters cycle chance, always, never; Followers turn on and off; the page kept open

- **Given** Encounters on chance, **when** chosen three times, **then**
  always, never, chance; Followers chosen, they are off.

Tests: `tests/debug/engine_tools_test.gd::test_encounters_and_followers_cycle_in_place`

### DBG-030 Save here writes the game even where saving is off, and nothing a tool forces is saved

The hour, the speed, the walls, the encounters forced stay out of the
saved game; they last until changed or the game quits, a new game or a
game loaded too. What a tool changes in the game (the followers off, the
weather on, TIM-049) is the game's, saved with it.

- **Given** saving off and every setting forced, **when** Save here is
  chosen, **then** "The game was saved.", the slot written, and none of
  them in its file; a new game, then the game loaded, each still forced.
- **Given** the followers turned off and a weather on, the game saved,
  **when** they are turned on, the next weather chosen, and the game
  loaded, **then** they are off, and the saved weather is on.

Tests: `tests/debug/engine_tools_test.gd::test_save_here_writes_even_where_saving_is_off_and_nothing_forced_is_saved`

### DBG-044 Flags and values lists the story's flags, on or off, then its values; a flag chosen turns over

The page stays open. A flag turned off stays listed, off, until the game
quits.

- **Given** the flag `met_rival` on and the values `badges` 2 and `name`
  "Alix", **when** the page is read, **then** "met_rival: on",
  "badges: 2", "name: Alix"; the flag chosen, it is off and listed "off";
  chosen again, on; the name chosen, it stays "Alix".

Tests: `tests/debug/play_tools_test.gd::test_the_story_page_turns_flags_on_and_off_and_keeps_one_turned_off`

### DBG-045 A whole value chosen is asked once the tools close, from 0 to 99999; cancelled, it stays

A value already below 0 or above 99999 may be kept: the range reaches it.

- **Given** `badges` 2, **when** it is chosen, **then** the tools close,
  "badges?" is asked from 2, one up gives 3; asked again and cancelled, 3.
- **Given** `debt` -5, **when** it is asked and confirmed, **then** -5.

Tests: `tests/debug/play_tools_test.gd::test_a_whole_value_is_asked_once_the_tools_close_cancelled_it_stays`,
`tests/debug/play_tools_test.gd::test_a_value_below_zero_may_be_kept`

### DBG-046 Test a battle lists a wild battle on the player's ground, then each trainer; each starts once the tools close

The wild Pokémon is drawn as Sweet Scent draws it; none there, it is said.

- **Given** no species and the trainer `youngster_joey`, **when** the page
  is read, **then** "A wild Pokémon here", "youngster_joey".
- **Given** a ground table of Pichu, **when** the wild battle is chosen,
  **then** after the tools close a Pichu comes out; with no table, "No
  wild Pokémon here.".
- **Given** a trainer unknown, **when** chosen, **then** after the tools
  close the battle is refused and logged.

Tests: `tests/debug/play_tools_test.gd::test_the_battle_page_lists_a_wild_battle_then_each_trainer`,
`tests/debug/play_tools_test.gd::test_a_wild_battle_brings_out_a_pokemon_of_the_player_s_ground`,
`tests/debug/play_tools_test.gd::test_a_wild_battle_where_none_lives_is_said`,
`tests/debug/play_tools_test.gd::test_a_trainer_battle_starts_once_the_tools_close`

### DBG-080 In a battle, a key each wins it, loses it, flees or catches the foe

The config's `win_key`, `lose_key`, `flee_key`, `catch_key`: F4 to F7 by
default, physical keys. What each does: BTL-270 to BTL-273.

- **Given** a wild battle, **when** F4 is pressed on the menu, **then** it
  is won; `win_key` `P`, F4 does nothing and P wins it.
- **Given** a key held or released, **then** nothing.

Tests: `tests/debug/battle_tools_test.gd::test_a_key_wins_with_no_experience`,
`tests/debug/battle_tools_test.gd::test_the_keys_are_the_config_s`,
`tests/debug/battle_tools_test.gd::test_a_key_released_or_held_ends_nothing`

### DBG-081 With the tools off, as in a release build, no key ends a battle

- **Given** the tools off, **when** F4 is pressed on the menu, **then**
  the battle goes on.

Tests: `tests/debug/battle_tools_test.gd::test_with_the_tools_off_or_another_key_the_battle_goes_on`

### DBG-082 Test a battle's first line, Choose the foes, lists one or two foes, each its species and level, then Start

The first foe is the first species, by number, until chosen, the second none; the
level the config's `give_level`, up to the level limit. They are kept
until the game quits.

- **Given** nothing chosen, **when** the page is read, **then** the first
  species at 50, "Foe 2: none", "Start the battle"; a second foe chosen,
  its level shows.
- **Given** the level limit 60, **when** a level is asked from 50, **then**
  twenty more goes round to 10.

Tests: `tests/debug/battle_tools_test.gd::test_the_foes_chosen_are_listed_with_their_level`,
`tests/debug/battle_tools_test.gd::test_a_foe_s_level_is_asked_up_to_the_limit`

### DBG-083 The battle chosen starts once the tools close, a double with two foes; lost, the player is not sent back

What it does to the party stays, as any wild battle's.

- **Given** a Flamon of level 12, **when** Start is chosen, **then** a
  wild battle against it; a second foe, both at once.

Tests: `tests/debug/battle_tools_test.gd::test_the_battle_chosen_starts_once_the_tools_close_a_double_with_two_foes`

### DBG-084 With no Pokémon able to fight, the battle chosen does not start, and it is said

- **Given** an empty party, one fainted or an egg alone, **when** Start is
  chosen, **then** "No Pokémon of the party can fight.".

Tests: `tests/debug/battle_tools_test.gd::test_with_none_able_to_fight_it_is_said`

### DBG-047 Heal the party heals every Pokémon and says so

- **Given** a Pichu at 1 HP, **when** Heal the party is chosen, **then**
  it is at its most and "The party was healed." is said.

Tests: `tests/debug/play_tools_test.gd::test_heal_the_party_heals_and_says_it`

### DBG-048 Give a Pokémon lists each species and gives one at the config's `give_level`

By national number; shown only with species. Given as a Pokémon received:
to the party, else to the PC.

- **Given** no species, **when** the page's lines are read, **then** none;
  **given** Pichu and `give_level` 12, **when** it is chosen, **then** a
  Pichu of level 12 in the party and "Pichu was given.".

Tests: `tests/debug/play_tools_test.gd::test_give_lists_each_species_and_gives_one_at_the_config_s_level`

### DBG-073 Give items lists the pockets the game has items for, then each item with how many the bag holds

- **Given** a Repel, a Potion, an Antidote and a bike, the bag holding 3
  Potions, **when** the pages are read, **then** Items, Medicine, Key
  Items; in Medicine, "Antidote: 0", "Potion: 3".

Tests: `tests/debug/gift_tools_test.gd::test_items_are_listed_by_pocket_with_how_many_the_bag_holds`

### DBG-074 An item chosen, the number the bag then holds is asked, from 0 to the bag's most

- **Given** 3 Potions and the bag's `max_count` 40, **when** ten more is
  asked, **then** 13; one less, 12; cancelled, 12; 0, none left.

Tests: `tests/debug/gift_tools_test.gd::test_an_item_s_number_is_asked_up_to_the_bag_s_most_and_set`

### DBG-075 An item kept once is asked up to 1; in a bag of no limit, up to 999

- **Given** a bike, neither used up nor stacking, **when** 5 is set,
  **then** 1.

Tests: `tests/debug/gift_tools_test.gd::test_an_item_kept_is_given_once_and_a_bag_of_no_limit_asks_up_to_999`

### DBG-076 Money adds 1,000, 10,000 or 100,000, goes to the most or to none, or asks an amount, its page kept open

Its line reads what the player has.

- **Given** $500 and the bag's `max_money` 50000, **when** +$1,000 is
  chosen, **then** $1,500; The most, $50,000; None, $0.

Tests: `tests/debug/gift_tools_test.gd::test_money_is_added_by_amounts_filled_emptied_or_asked`

### DBG-077 Badges lists the `trainer` config's, on or off; one chosen turns over; hidden with none

- **Given** the badges `stone` and `wave`, the second won, **when** each
  is chosen, **then** "stone: on", "wave: off".

Tests: `tests/debug/gift_tools_test.gd::test_a_badge_is_given_or_taken_in_place`,
`tests/debug/gift_tools_test.gd::test_a_game_of_no_badge_has_no_badges_page`

### DBG-049 The `walk_through_key` held, the player alone walks through tiles and characters

The key is physical, `Ctrl` by default; with the tools off it does
nothing.

- **Given** a wall right of the player, **when** Ctrl is held, **then**
  the player may step there and another walker is still blocked;
  released, not.
- **Given** Shift held, **then** not; **given** the key `Shift`, **then**
  Shift lets it; the tools off, not.

Tests: `tests/debug/play_tools_test.gd::test_the_key_held_lets_the_traveller_alone_walk_anywhere`,
`tests/debug/play_tools_test.gd::test_another_key_or_the_tools_off_walk_through_nothing`

### DBG-050 While the key is held, no wild Pokémon comes out

- **Given** a wild Pokémon about to come out, **when** the key is held,
  **then** the `wild_encounter` hook cancels it; released, it comes.

Tests: `tests/debug/play_tools_test.gd::test_no_wild_pokemon_comes_out_while_the_key_is_held`

Why: the reference counts no step while the key is held. Here the step
counts (a Repel's steps go down, the countdowns too) but no Pokémon comes
out: the same walk, one hook instead of a second path for steps.

### DBG-042 In a Studio project, the same tools, its items and quests listed

- **Given** a Studio project's Potion, **when** Fill the bag is chosen,
  **then** Potions are in the bag.
- **Given** its quest "A ghost's regrets", **when** Quests is opened,
  **then** a line for it.

Tests: `tests/studio/items_test.gd::test_the_debug_tools_fill_the_bag_with_the_project_s_items`,
`tests/studio/quests_test.gd::test_the_debug_tools_list_studio_s_quests`

## The Pokémon editor

One page, for the party and the boxes, in the debug tools: the party's
menu and the PC stay the player's. What it changes is the game's, saved
with it.

### DBG-057 Edit a Pokémon lists the party, then each box holding some; hidden with no Pokémon

- **Given** a Pokémon in the party and one in a box, **when** the page is
  read, **then** a line for the first with its level, a line for the box
  with how many it holds, which opens its Pokémon.

Tests: `tests/debug/pokemon_editor_test.gd::test_the_page_lists_the_party_then_each_box_holding_some`,
`tests/debug/pokemon_editor_test.gd::test_a_box_s_pokemon_changed_is_saved_so`

### DBG-058 A Pokémon lists its species, form, level, IVs, EVs, nature, ability, four moves, item and shininess, each with what it is

The form shows when its species has several; a move's line, up to the
first free one. A fused one has no line for its species and form, which
its fusion made; an egg none for its item.

- **Given** a Pokémon of one move, **when** its lines are read, **then**
  a line for that move and one for the second, none.
- **Given** a fused one, **then** neither species nor form; **given** an
  egg, **then** no item.

Tests: `tests/debug/pokemon_editor_test.gd::test_a_pokemon_lists_what_may_be_changed_with_what_it_is`,
`tests/debug/pokemon_editor_test.gd::test_a_fused_one_keeps_its_species_and_form_an_egg_holds_nothing`

### DBG-059 A choice made goes up a page, and the party and the boxes are told

- **Given** the species page, by national number, **when** one is chosen, **then** the
  Pokémon's page shows it, and the party's `changed` was emitted.

Tests: `tests/debug/pokemon_editor_test.gd::test_a_species_chosen_goes_up_a_page_and_the_party_is_told`

### DBG-060 A new species keeps the level, the HP lost, the moves and the nickname; its ability and gender become ones it has

The ability at the same place, else the first; a species with one gender
gives it, one with none takes it away. Its experience is its level's in
the new growth. It is caught in the Pokédex, unless an egg.

- **Given** a Pokémon 5 HP short, **when** its species changes for one of
  another growth, **then** the same level, 5 HP short, the experience of
  that level, an ability and a gender of the new species.
- **Given** an egg, **when** its species changes, **then** the Pokédex has
  not caught it.

Tests: `tests/debug/pokemon_editor_test.gd::test_a_new_species_keeps_the_level_the_hp_lost_and_fits_ability_and_gender`,
`tests/debug/pokemon_editor_test.gd::test_an_egg_s_new_species_is_not_caught`

### DBG-061 A form is listed by its number and its name

- **Given** a species of two forms, **when** the second is chosen,
  **then** the Pokémon has it.

Tests: `tests/debug/pokemon_editor_test.gd::test_a_form_is_listed_by_number_and_name_and_taken`

### DBG-062 The level is asked over the tools, from 1 to the level limit, cancelled it stays

- **Given** the level limit 60, **when** the level is asked at 1 and down
  is pressed, **then** 60; asked and cancelled, it stays; the tools are
  still open on its page.

Tests: `tests/debug/pokemon_editor_test.gd::test_a_level_is_asked_over_the_tools_up_to_the_limit_the_hp_lost_kept`

### DBG-063 A change never makes a Pokémon faint, nor wakes a fainted one

- **Given** a Pokémon at 1 HP, **when** its level goes down, **then** 1
  HP; **given** a fainted one, **when** its level goes up, **then** 0.

Tests: `tests/debug/pokemon_editor_test.gd::test_the_hp_never_falls_to_0_and_a_fainted_one_stays_so`

### DBG-064 An IV goes from 0 to 31, an EV up to what the `pokemon` config leaves it

`max_ev` in one stat, `max_ev_total` in all.

- **Given** `max_ev` 100 and `max_ev_total` 130, **when** an EV is put at
  its most, then another, **then** 100 then 30.

Tests: `tests/debug/pokemon_editor_test.gd::test_an_iv_goes_to_31_an_ev_to_what_the_config_leaves`

### DBG-065 Natures are listed by number; the form's abilities first, then every other by name

- **Given** a form of two abilities, **when** the second is chosen,
  **then** the Pokémon has it at its place, so that an evolution keeps
  the place; another ability chosen has no place.

Tests: `tests/debug/pokemon_editor_test.gd::test_a_nature_is_taken_by_its_number`,
`tests/debug/pokemon_editor_test.gd::test_its_form_s_abilities_come_first_at_their_place_then_every_other`

### DBG-066 A move is replaced, added after the last, or forgotten unless it is the only one

The moves it knows are not listed.

- **Given** a Pokémon of one move, **when** its page opens, **then** no
  line None; a second added, None forgets it.

Tests: `tests/debug/pokemon_editor_test.gd::test_a_move_is_replaced_added_or_forgotten_but_the_only_one`

### DBG-067 The item held is any a Pokémon can hold, or none; the bag is untouched

- **Given** an item it can hold and a key item, **when** the page is
  read, **then** None and the first; chosen, it is held and the bag still
  empty.

Tests: `tests/debug/pokemon_editor_test.gd::test_an_item_a_pokemon_can_hold_is_given_the_bag_untouched`

### DBG-068 Shiny turns over in place, its page kept open

- **Given** a Pokémon not shiny, **when** Shiny is chosen twice, **then**
  shiny, then not, on the same page.

Tests: `tests/debug/pokemon_editor_test.gd::test_shiny_turns_over_in_place`

## The species view

### DBG-031 Species opens the species view, and the tools stay open behind it

- **Given** the tools, **when** Species is chosen and the view closed,
  **then** the tool answers true: its page stays open.

Tests: `tests/debug/species_view_test.gd::test_the_engine_tool_opens_the_view_and_keeps_the_tools_open`

### DBG-032 Every species by its number, a star by one with something missing, the title counting them

- **Given** twelve species, Ivysaur lacking its English description,
  French name and description, weight, icon and sheet, **when** the view
  opens, **then** "0002 Ivysaur *" and "Species: 12, 1 incomplete".

Tests: `tests/debug/species_view_test.gd::test_what_is_missing_is_found_without_loading_a_picture`,
`tests/debug/species_view_test.gd::test_the_list_stars_the_incomplete_and_follows_the_cursor_by_one_and_ten_round`

### DBG-033 A picture is checked by its path, not loaded; only the species shown are read at once

The others are checked a little each frame, the count marked "…" until
done; a species listed that cannot be read is starred.

- **Given** twenty-one species, **when** the view opens, **then** none
  past the twelve shown is read, and the title reads "Species: 21, 1…
  incomplete" until all are checked.

Tests: `tests/debug/species_view_test.gd::test_what_is_missing_is_found_without_loading_a_picture`,
`tests/debug/species_view_test.gd::test_only_the_species_shown_are_read_at_once_the_others_checked_a_little_each_frame`

### DBG-034 Up and down move one species, left and right ten, round; cancel closes

- **Given** the first species, **when** down then right, **then** the
  second then the twelfth; down from the last, the first.

Tests: `tests/debug/species_view_test.gd::test_the_list_stars_the_incomplete_and_follows_the_cursor_by_one_and_ten_round`

### DBG-035 The card shows the species' data and its name and description in each language offered, what is missing in red

A name given only in another language counts as missing.

- **Given** Ivysaur with no French name and a weight of 0, **when** its
  card shows, **then** its French line reads "no name" in red and its
  weight is red.

Tests: `tests/debug/species_view_test.gd::test_the_card_shows_the_data_every_language_and_what_is_missing_in_red`

### DBG-036 The sheet turns a quarter a second, at one scale for all, from down again on each species

Two screen pixels a picture pixel.

- **Given** a sheet of 32-pixel cells, **when** four seconds pass,
  **then** down, left, up, right, drawn 64 pixels wide; the next species
  starts down.

Tests: `tests/debug/species_view_test.gd::test_the_sheet_turns_a_quarter_a_second_at_one_scale_from_down_again_on_a_new_species`

## The log

### DBG-037 A message below its level is dropped

- **Given** the level `WARN`, **when** a debug, an info, a warning and an
  error are logged, **then** only the warning and the error pass.

Tests: `tests/core/log_test.gd::test_messages_below_the_level_are_dropped`

### DBG-038 A channel's own level overrides the global one, both ways

- **Given** the level `INFO`, `loud` at `DEBUG` and `quiet` at `ERROR`,
  **when** a debug on `loud`, a warning on `quiet` and a debug on another
  channel are logged, **then** only the first passes.

Tests: `tests/core/log_test.gd::test_a_channel_level_overrides_the_global_level_both_ways`

### DBG-039 The `log` config sets the levels, applied as the engine starts

- **Given** `config/log.json` of level `error`, **when** the engine
  starts, **then** its log's level is `ERROR`.
- **Given** a config of level `warn` and `screens` at `debug`, **when** it
  is applied, **then** an info is dropped and a debug on `screens` passes.

Tests: `tests/core/wildgrass_test.gd::test_display_config_and_log_config_are_applied_at_start`,
`tests/core/log_test.gd::test_configure_applies_the_levels_of_log_config`

### DBG-040 An unknown level, global or a channel's, is dropped and reported

- **Given** `screens` at `loud` and `map` at `info`, **when** the config
  is read, **then** one problem, and `map` alone kept.
- **Given** the level `loud`, **when** the config is read, **then** one
  problem, and the level stays `INFO`.

Tests: `tests/core/log_test.gd::test_log_config_drops_an_unknown_level_global_or_a_channel_s`

### DBG-041 Echoed, a warning also reaches the debugger as a warning, an error as an error

With `echo` off, nothing is printed or pushed; the game still hears each
message (`logged`).

- **Given** the log echoed, **when** a warning, an error and an info are
  logged, **then** a warning pushed, an error pushed, nothing for the
  info; echo off, an error pushes nothing and is still heard.

Tests: `tests/core/log_test.gd::test_echoed_a_warning_and_an_error_reach_the_debugger_as_such_not_without_echo`
