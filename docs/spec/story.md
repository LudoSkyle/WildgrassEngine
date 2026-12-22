# Story

This page states what the engine does for the story's flags, values and
conditions today, and why where it differs from the reference. How to use
it: the wiki's [Set story flags](../wiki/Set-story-flags.md).

## Flags and values

### STY-001 A flag is set or cleared, each real change told once

Setting a flag already on, or clearing one already off, tells nothing.

- **Given** `bell_told` set twice then cleared twice, **when** the story
  is read, **then** the flag is off and `changed` was told twice.

Tests: `tests/story/story_test.gd::test_flags_are_set_and_cleared_each_change_announced_once`

### STY-002 A value is a number or a text, and reads 0 while unset

A value set again to the same tells nothing; a number and its text are
not the same.

- **Given** no `badges`, **when** it is read, **then** 0; set to `3`
  then to `"3"`, it reads `"3"`.

Tests: `tests/story/story_test.gd::test_values_are_numbers_or_texts_apart_from_flags`

### STY-003 A value of another kind is refused and logged, the old one kept

- **Given** `rival` holding `Gary`, **when** it is set to a `Vector2`,
  **then** an error is logged and `rival` still reads `Gary`.

Tests: `tests/story/story_test.gd::test_values_are_numbers_or_texts_apart_from_flags`

### STY-004 A flag and a value are apart, and may share a name

`null` removes a value.

- **Given** the value `rival` and the flag `rival`, **when** the value is
  set to `null`, **then** the value is gone and the flag still on.

Tests: `tests/story/story_test.gd::test_values_are_numbers_or_texts_apart_from_flags`

### STY-005 A local flag is named after its node's own map and its path in it

A node on a neighbour map is named after that map, not the one shown.

- **Given** a ball on `route` and another on its neighbour `island`,
  **when** their `taken` flags are named, **then**
  `route/Entities/Ball:taken` and `island/Entities/Ball:taken`.

- **Given** `WgStoryService.local_on(&"route", "Entities/Ball", &"taken")`
  set while `route` is not loaded, **when** `route` is shown and
  `local:taken` is checked for its ball, **then** it holds.

Tests: `tests/story/story_test.gd::test_a_local_flag_names_the_node_on_its_own_map_shown_as_a_neighbour_too`,
`tests/story/story_test.gd::test_a_local_flag_of_a_map_not_loaded_is_the_one_its_node_reads_there`,
`tests/story/show_if_test.gd::test_a_local_flag_of_the_node_kept_off_on_its_own_map`

## Conditions

### STY-006 A condition holds when every term joined by `,` does; an empty one holds

`!` denies a term.

- **Given** `bell_told` on and `bell_hung` off, **when**
  `bell_told, !bell_hung` and `bell_told, bell_hung` are checked, **then**
  the first holds and the second does not; `""` holds.

Tests: `tests/story/story_test.gd::test_a_condition_holds_when_every_term_does`

### STY-007 A value compares as a number, else as a text by `=` and `!=` only

`=`, `!=`, `<`, `<=`, `>`, `>=`.

- **Given** `badges` 3 and `rival` `Gary`, **when** `badges < 3.5`,
  `rival != Blue` and `rival > 1` are checked, **then** the first two
  hold and the last does not.
- **Given** no `steps`, **when** `steps = 0`, `steps <= 0` and
  `steps != 1` are checked, **then** all hold: an unset value compares
  as 0.

Tests: `tests/story/story_test.gd::test_a_condition_holds_when_every_term_does`

### STY-008 Alternatives joined by `|` hold if one does, each with its own `!`

An empty alternative counts for nothing: `|` alone does not hold.

- **Given** `bike` on and `surfing` off, **when** `cave|!surfing` and
  `!bike|cave` are checked, **then** the first holds and the second does
  not.

Tests: `tests/story/story_test.gd::test_alternatives_hold_if_one_does_each_with_its_own_denial`

### STY-009 `local:` reads the local flag of the node the condition is on

With no node, it does not hold, and it is logged.

- **Given** a ball's `taken` flag on, **when** `local:taken` is checked
  for the ball, **then** it holds; checked for no node, it does not, and
  a warning is logged.

Tests: `tests/story/story_test.gd::test_local_and_game_terms`

### STY-010 A game reads its own terms; a term nobody reads does not hold, logged once

The `story_term` hook; one added before the engine's reads the term first.

- **Given** a game reading `has:…`, **when** `has:potion` and `odd term`
  are checked, **then** the first holds; the second does not, checked
  twice, logged once.
- **Given** a game reading `map:secret` first, **when** it is checked
  away from that map, **then** it holds.

Tests: `tests/story/story_test.gd::test_local_and_game_terms`,
`tests/story/story_test.gd::test_a_map_term_holds_on_that_map_only`

### STY-011 `map:` holds on that map only

- **Given** `route` on screen, **when** `map:route` and `map:cave` are
  checked, **then** the first holds and the second does not; with no map,
  neither does.

Tests: `tests/story/story_test.gd::test_a_map_term_holds_on_that_map_only`

### STY-012 `faces:` reads the tile data of the cell the player faces

`faces:water` when it is set, `faces:encounter=grass` when set to that;
with no player, it does not hold.

- **Given** the player facing water, **when** `faces:water` and
  `!faces:grass` are checked, **then** both hold; turned to the grass,
  `faces:encounter=grass` holds.

Tests: `tests/story/story_test.gd::test_faces_reads_the_tile_data_of_the_cell_the_player_faces`

### STY-037 `on:` reads the tile data of the cell the player stands on

`on:water` when it is set, `on:encounter=grass` when set to that; with no
player, it does not hold. A Studio project's battle reads its cave so.

- **Given** the player standing on water, facing grass, **when**
  `on:water` and `!on:grass` are checked, **then** both hold; moved onto
  the grass, `on:encounter=grass` holds and `on:water` does not.

Tests: `tests/story/story_test.gd::test_on_reads_the_tile_data_of_the_cell_the_player_stands_on`

### STY-013 `time:` reads the moment of the day

- **Given** 23:00, **when** `time:night` and `time:day` are checked,
  **then** the first holds and the second does not.

Tests: `tests/daytime/daytime_test.gd::test_a_story_condition_reads_the_moment`

### STY-014 The bag and the party read their own terms

`has:potion`, `has:potion*3`, `money:500` (at least), `party:any`.

- **Given** two Potions and 300 in the bag, **when**
  `has:potion*2, !has:potion*3` and `money:300, !money:301` are checked,
  **then** both hold.
- **Given** an empty party, **when** `party:any` is checked, **then** it
  does not hold; with a Pokémon, it does.

Tests: `tests/bag/bag_test.gd::test_conditions_read_the_bag`,
`tests/party/party_screen_test.gd::test_the_party_term_says_whether_it_has_a_pokemon_and_an_empty_party_shows_nothing`

## Held flags

### STY-015 A held flag reads and writes what another service keeps

Conditions read it there too; `changed` is told of a real change only.

- **Given** `girl` held by a keeper that is on, **when** it is read,
  **then** on; cleared twice then set twice, the keeper is written twice
  and `changed` told twice.

Tests: `tests/story/story_test.gd::test_a_held_flag_reads_and_writes_what_its_keeper_keeps`

### STY-016 A held flag is neither saved nor restored, and is released off

- **Given** `girl` held, **when** a state holding `girl` is restored,
  **then** the keeper stays off and the state saved never holds `girl`;
  released, the flag reads off.

Tests: `tests/story/story_test.gd::test_a_held_flag_is_neither_saved_nor_restored_and_is_released_off`

### STY-017 In a Studio project, switch 1 is the trainer's gender

One fact in one place: a script that sets the switch sets the gender, and
the other way round; the switch is never saved with the story.

- **Given** a Studio project, **when** a script sets switch 1, **then**
  the trainer is a girl; the trainer made a boy, switch 1 reads off.

Tests: `tests/studio/script_context_test.gd::test_studio_s_gender_switch_is_the_trainer_s_gender`

Why: the reference keeps the switch and the trainer's gender apart, and
reads one or the other by the screen; a script that sets the switch alone
shows a girl with the boy's bag.

## The saved state

### STY-018 The state goes through JSON and back, `restored` told and no change

`reset()` empties it and tells `restored` too.

- **Given** a flag, a number and a text, **when** the state is made JSON,
  the story reset, then restored, **then** all three are back, `restored`
  told twice and the restore told no `changed`.

Tests: `tests/story/story_test.gd::test_the_state_goes_through_json_and_back`

### STY-038 A restored value of another kind is logged and dropped, the rest kept

A damaged save loses that value only.

- **Given** a saved state holding `badges` 3, `rival` `Gary` and `bad` a
  list, **when** it is restored, **then** `badges` and `rival` are back,
  `bad` is not, and an error names it.

Tests: `tests/story/story_test.gd::test_a_restored_value_of_another_kind_is_logged_and_dropped_the_rest_kept`

### STY-019 The story is saved with the game, and a new game empties it

- **Given** `bell_told` on and `player` `Ludo`, **when** the game is
  written, a new game started, then the game loaded, **then** the flag is
  off in the new game and both are back once loaded.

Tests: `tests/save/save_test.gd::test_a_game_written_comes_back_whole`,
`tests/save/save_test.gd::test_a_new_game_resets_every_part_then_tells_the_game`

Why: the reference gives a game's scripts a store of their own beside the
switches and variables; the engine keeps the one story, and saves it.
Chosen by Ludovic, 2026-12-08.

## Who is on a map

### STY-020 What a `WgShowIf` keeps off is freed before it enters the tree

A `WgShowIf` child of anything on a map; its parent is freed when the map
loads if the condition does not hold.

- **Given** `bell_told` and `bell_hung` on, **when** the town loads,
  **then** Odile (`bell_told`) is there, the worker (`!bell_hung`) and
  the crate (`!bell_told`) are not, and only Odile entered the tree.

Tests: `tests/story/show_if_test.gd::test_what_does_not_show_is_freed_before_it_enters_the_tree`

### STY-021 It is decided when the map loads: a flag set meanwhile shows on the next load

- **Given** the town shown without Odile, **when** `bell_told` is set,
  **then** she is still away; the map reloaded, she is there.

Tests: `tests/story/show_if_test.gd::test_it_is_decided_when_the_map_loads_again`

### STY-022 `local:` keeps a node off by a flag of its own

- **Given** a ball kept by `!local:taken`, **when** its `taken` flag is
  set and the map reloaded, **then** the ball is gone.

Tests: `tests/story/show_if_test.gd::test_a_local_flag_of_the_node_kept_off_on_its_own_map`

### STY-023 A neighbour loaded in the background shows only what holds

- **Given** a beach with a swimmer (`summer`) and a surfer (`!summer`),
  **when** it is loaded as a neighbour, **then** the surfer is there and
  the swimmer never entered the tree.

Tests: `tests/story/show_if_test.gd::test_a_neighbour_loaded_in_the_background_shows_only_what_holds`

## What is said

### STY-024 A character says the last of its states that holds, else its text, chosen each time it is spoken to

`states`, `condition => text`, in the order of the story.

- **Given** the states `bell_told`, `badges >= 3`, `bell_hung`, **when**
  the player talks as each comes true, **then** "Welcome.", "Ask Alix.",
  "What badges!", "Closed tonight.".

Tests: `tests/story/story_text_test.gd::test_the_last_state_that_holds_is_said_chosen_each_time`

### STY-025 A state without its arrow is logged and left out

- **Given** the state `bell_told: Ask Alix.`, **when** the text is chosen,
  **then** the character's own text, and a warning names the state.

Tests: `tests/story/story_text_test.gd::test_a_state_without_its_arrow_is_logged_and_skipped`

### STY-026 A sign follows the story too, a local flag of its own among its states

- **Given** a sign with the state `local:read => Route 1, still.`,
  **when** its `read` flag is set and the player reads it, **then**
  "Route 1, still.".

Tests: `tests/story/story_text_test.gd::test_a_sign_follows_the_story_and_a_local_flag_of_its_own`

### STY-027 A question comes before the text; answered No or cancelled, nothing is said

- **Given** a nurse asking "Heal your Pokémon?", **when** the player
  confirms, **then** "Healed!"; when the player answers No or cancels,
  the dialogue closes.

Tests: `tests/story/story_text_test.gd::test_a_question_comes_before_its_text_and_no_or_cancel_says_nothing`

### STY-028 A question for one state is asked in that state only

- **Given** the question `bell_tarnished => Put the bell in?`, **when**
  the player talks before and after `bell_tarnished`, **then** "A
  machine." with no question, then "Put the bell in?".

Tests: `tests/story/story_text_test.gd::test_a_question_for_one_state_is_asked_only_in_it`

### STY-029 A guarded passage says its guard's current text

- **Given** a guard whose state `bell_hung` holds, **when** the player
  walks into its passage, **then** "Still closed, sorry.".

Tests: `tests/story/story_text_test.gd::test_a_guarded_passage_says_its_guard_s_current_text`

## Texts and tags

### STY-030 `[flag=name]` and `[unflag=name]` change the story when writing reaches them

- **Given** "Hi[flag=bell_told] there[unflag=old].", **when** writing
  reaches the first tag only, **then** `bell_told` is on and `old` still on; once
  all is written, `old` is off.

Tests: `tests/story/story_text_test.gd::test_tags_set_and_clear_flags_where_writing_reaches_them`

### STY-031 `[reload]` reloads the map once the dialogue is closed, unless a warp closed it

- **Given** "[reload]The bell is hung." written, **when** the dialogue is
  closed, **then** the map is built again, once.
- **Given** the same tag, **when** a warp closes the dialogue, **then**
  the warp alone changes the map.

Tests: `tests/story/story_text_test.gd::test_reload_comes_once_the_dialogue_is_closed_unless_a_warp_closed_it`

### STY-032 A translation that loses a story tag of its source is logged as an error

The story would change in one language only. A tag given twice and kept
once counts as lost.

- **Given** "Take it.[flag=got_it]" translated as "Prends-le.", **when**
  it is said, **then** an error names the lost `[flag=got_it]`.

Tests: `tests/story/story_text_test.gd::test_a_translation_that_loses_a_game_tag_is_logged`

### STY-033 A value set shows in texts as `{name}`, unless the game set a text value of that name

An unset one stays as written.

- **Given** `badges` 3, **when** "{badges} badges, {steps} steps" is
  shown, **then** "3 badges, {steps} steps"; once the game sets the text
  value `badges` to "eight", "eight".

Tests: `tests/story/story_test.gd::test_a_value_shows_in_texts_unless_a_text_value_has_its_name`

### STY-036 `{value:name}` in a text gives the story's value, 0 when unset; `{value:name,words}`, the words

It reads the story even where the game set a text value of that name.

- **Given** `badges` 3 and a text value `badges` "eight", **when**
  "{value:badges} badges, {value:steps} steps" is shown, **then** "3
  badges, 0 steps".
- **Given** `rival` "Al" and `guide` unset, **when** "{value:rival,Blue},
  {value:guide,Oak, the old}" is shown, **then** "Al, Oak, the old".

Tests: `tests/story/story_test.gd::test_value_in_a_text_gives_the_story_s_value_and_0_when_unset`

### STY-034 `{flag:name?yes|no}` in a text says one or the other by the flag

- **Given** a Studio project's French line with its gender branch
  (`{flag:switch_1?ma fille|fiston}`), **when** switch 1 is set, **then**
  "Voyons ma fille" in place of "Voyons fiston".

Tests: `tests/studio/layer_test.gd::test_an_item_s_words_name_the_player_and_its_gender_as_studio_s`,
`tests/studio/texts_test.gd::test_studio_s_branches_and_pauses_show_in_any_text_as_the_import_converts_them`

## A Studio project

### STY-035 In a Studio project, a script's switches and variables are the story's `switch_N` and `variable_N`

See SCR-042.
