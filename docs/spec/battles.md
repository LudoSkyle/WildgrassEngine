# Battles

This page states what the engine does in a battle today, one against one
or two against two (a double), and why where it differs from the
reference: starting it, the turn, the moves and statuses, running away,
the screen, the experience, the doubles and the end.
How to use them: the wiki's
[Start a wild battle](../wiki/Start-a-wild-battle.md),
[Drive a battle in code](../wiki/Drive-a-battle-in-code.md) and
[Tune battles](../wiki/Tune-battles.md). Trainers have
[their own page](trainers.md).

## Starting

### BTL-001 A wild encounter starts a battle

A step in the grass, a tool or an event's wild battle all go through the
battles service's `start_wild`, which gives the result once it is over.

- **Given** the engine built, **when** a wild Pokémon is found, **then**
  `start_wild` plays its battle and answers `won`, `fled`, `lost` or
  `caught`.

Tests: `tests/core/services_test.gd::test_a_wild_encounter_starts_a_battle`,
`tests/battle/battle_start_end_test.gd::test_a_step_in_the_grass_starts_a_wild_battle_with_the_event_s_rules_and_rate`

### BTL-002 The encounter's rules come with it: whether the player may run, may lose, and its shiny rate

- **Given** an encounter with `can_flee` false, `can_lose` true and a
  shiny rate of 1, **when** its battle starts, **then** the foe is shiny
  and Run says "You can't escape!".

Tests: `tests/battle/battle_start_end_test.gd::test_a_step_in_the_grass_starts_a_wild_battle_with_the_event_s_rules_and_rate`

### BTL-003 The no-escape flag keeps the player from running, and the battle clears it

The `battle` config's `no_escape_flag` (Studio's switch 41).

- **Given** the flag on, **when** the player chooses Run, **then** "You
  can't escape!", and once the battle is over the flag is off.

Tests: `tests/battle/battle_start_end_test.gd::test_the_no_escape_flag_keeps_the_player_from_running_and_is_cleared`

Why: the reference reads this switch and leaves out the event's own "can
escape"; the engine keeps both.

### BTL-004 A battle opens with the start sound, then the event's music, else `wild_battle`

The map's music is kept and comes back after the battle.

- **Given** a wild battle, **when** it starts, **then** `battle_start`
  plays, the map's music is kept, then `wild_battle`.
- **Given** an event that changed the battle music to `gym`, **when** a
  battle starts, **then** `gym` plays instead.

- **Given** an event's list that starts a wild battle, **when** it plays,
  **then** `battle_start` is the first sound.

Tests: `tests/battle/battle_screen_test.gd::test_a_battle_won_from_the_transition_to_the_map`,
`tests/battle/battle_start_end_test.gd::test_the_music_an_event_chose_plays_instead`,
`tests/battle/battle_start_end_test.gd::test_a_list_s_battle_that_may_be_lost_lets_it_go_on`

### BTL-005 The engine's transition flashes three times white and black, then fades to black

Two seconds in all; a game gives its own screen instead.

- **Given** the transition, **when** it runs, **then** white, black,
  white, black, white, black, then black, done after two seconds.

Tests: `tests/battle/battle_screen_test.gd::test_the_transition_flashes_then_fades_to_black_in_two_seconds`

### BTL-097 The transition into a battle is chosen by its id

The `battle_transition` screen opens with its battle. Its id is the
battle's (`setup.transition`, 0 by default), or the story value the
`battle` config's `transition_variable` names; it says whether the
battle is a trainer's. A look draws the id's transition of its kind,
its kind's default for an id it does not know; the engine's has one,
the same for each (BTL-005).

- **Given** `transition_variable` `variable_31` at 5, **when** a wild
  battle plays, **then** its transition opens with it, its id 5, a wild
  one's, two seconds long.
- **Given** no story value, **then** the id the battle's own.
- **Given** a trainer's battle, **then** its transition says so; one
  opened without a battle is a wild one's, its id 0, clear until it
  runs.

Tests: `tests/battle/transition_test.gd::test_a_wild_battle_s_transition_is_the_config_s_story_value_s`,
`tests/battle/transition_test.gd::test_without_its_story_value_the_id_stays_the_battle_s`,
`tests/battle/transition_test.gd::test_a_trainer_s_battle_says_so_and_none_is_a_wild_one_s_default`

### BTL-098 The battle screen comes from black, the player's picture leaving as its first Pokémon is thrown

The screen opens black and clears in 15 frames, 8 for a trainer's on the
VS (BTL-100). The battle starts as the screen runs, its words played once
the black is gone: its Pokémon are out from the start for whatever
watches it. The player's picture from behind (BTL-099) stands with its
feet at (78, 188), (58, 188) in a double, its first frame. In a wild
battle the foes slide in from 360 to the left, black, while the
player's picture slides in from as far to the right, in 0.8 s; then the
foes show and cry. In a trainer's on the VS, the player's picture is
there from the start; in one as the first games', it slides in with the
trainers' (BTL-103). As the player's first Pokémon go out, their words are said
meanwhile: the picture leaves to the left in 1 s, its first frame, then
the next each 0.1 s from 0.2 s, its last kept, and is gone; the
Pokémon are thrown 0.3 s in; all done, 0.2 s still. A trainer's first
go out as its words are said too.

A Pokémon goes out of its ball: the player's thrown from the hand, 40
above its feet and 8 left of the screen, with `send_out`, in 0.5 s to 8
above its feet in an arc 64 high; a foe's lies there 0.2 s. Then
`ball_open`, the ball opens in 0.1 s and is gone, the Pokémon grows out
of it in 0.1 s, cries, its bar shows (at once later, BTL-102), and all
stays 0.3 s. The screen's
`player_sprite` and `fade` nodes are the picture and the black; a
screen without them waits as long.

- **Given** a wild battle, the player's picture of two frames, **when**
  the screen opens, **then** black, 0.6 at 0.1 s, gone at 0.25 s; the
  player's picture 360 right of its place; half way 0.4 s later, both at
  their places 0.8 s in, the foe shown, its cry, "A wild Flamon
  appeared!".
- **Given** "Go! Plainmon!" said, **then** the picture's first frame
  0.15 s later, its second 0.25 s, at x 23 0.5 s; `send_out` 0.3 s in,
  `ball_open` 0.8 s, the cry 1 s, the picture gone.
- **Given** no picture, **then** none shown, the same timings.
- **Given** a wild battle, **when** the screen runs, **then** still
  black, the player's Pokémon and the foe are out.
- **Given** the player's Pokémon sent out mid-battle, **then** the ball
  at the hand, 64 above the middle of its way 0.25 s in, `ball_open`
  0.5 s in, the cry 0.7 s, done 1 s; a foe's ball at its place,
  `ball_open` 0.2 s in, the cry 0.4 s, done 0.7 s.
- **Given** a trainer's battle, **then** 0.25 from black 0.1 s in, gone
  0.15 s; the picture at its place; "Youngster Joey sent out Flamon!"
  said, `ball_open` 1.55 s later (once its trainer left, BTL-100), the
  cry 1.75 s, the picture still there; the player's words as soon as the trainer's end, no stillness
  after.
- **Given** the screen freed as the Pokémon go out, **then** their
  going out ends.

Tests: `tests/battle/intro_screen_test.gd::test_a_wild_battle_comes_from_black_the_foe_and_the_player_sliding_in`,
`tests/battle/intro_screen_test.gd::test_the_battle_starts_as_the_screen_runs_its_pokemon_out_under_the_black`,
`tests/battle/intro_screen_test.gd::test_the_player_s_picture_leaves_as_its_pokemon_is_thrown_its_words_said_meanwhile`,
`tests/battle/intro_screen_test.gd::test_without_a_picture_none_shows_its_timings_the_same`,
`tests/battle/intro_screen_test.gd::test_out_of_its_ball_the_player_s_thrown_a_foe_s_at_its_place`,
`tests/battle/intro_screen_test.gd::test_a_frame_of_the_throw_each_tenth_of_a_second_from_the_second`,
`tests/battle/intro_screen_test.gd::test_in_a_double_the_player_s_picture_stands_beside_its_two`,
`tests/battle/intro_screen_test.gd::test_sent_out_with_the_words_sending_it_at_the_start_or_later`,
`tests/battle/intro_screen_test.gd::test_the_pokemon_going_out_together_end_once_the_screen_is_freed`,
`tests/battle/intro_screen_test.gd::test_a_trainer_s_comes_from_black_in_8_frames_its_first_sent_as_its_words_are_said`,
`tests/battle/double_screen_test.gd::test_both_wild_foes_slide_in_together_each_place_the_reference_s`

Why: Step 4 opened the screen at once, with no picture of the player,
the foe sliding 320, the player's ball thrown its own way and the
Pokémon out of it as it landed, each line said before the next Pokémon
went out. Both looks now take the reference's opening and timings, as
the main games do: from black, the player seen from behind throwing its
first Pokémon as its words are said, the ball opening before the
Pokémon grows out of it.

### BTL-101 A Pokémon called back goes into its ball as its words are said

As the reference's, for both looks: its bar goes at once; still 0.2 s,
then `recall` sounds and its own ball, at its place (8 above its feet),
opens in 0.1 s and goes; the Pokémon shrinks into it in 0.1 s and is
gone. The words calling it back ("come back", a trainer's "withdrew")
are said meanwhile; called back with no words (dragged out), the same.

- **Given** "Plainmon, come back!" then Plainmon called back, **when**
  they play, **then** the words and the bar gone at once; `recall` and its ball shown,
  opening, 0.2 s in; the ball gone and Plainmon whole 0.3 s in, half
  0.35 s, gone 0.4 s, the words still in the box; called back once.
- **Given** words that do not call it back, or none, **when** it is
  called back, **then** it goes back alone, the same way.

Tests: `tests/battle/recall_screen_test.gd::test_called_back_as_its_words_are_said_its_ball_opening_at_its_place`,
`tests/battle/recall_screen_test.gd::test_only_the_words_calling_it_back_go_with_it`,
`tests/battle/recall_screen_test.gd::test_called_back_with_no_words_the_same_way`

Why: Step 4 shrank it after its words, with no ball, its bar gone last;
the main games call it back into its ball as its trainer speaks.

### BTL-102 A Pokémon sent out mid-battle comes out of its ball as its words are said

As the reference's, for both looks: after the battle's start, a Pokémon
sent out (a switch, a fallen one replaced, one dragged out) goes out of
its ball (BTL-098) as the words sending it are said ("Go!", a
trainer's "sent out", "dragged out"), the player's thrown at once; its
bar shows at once, at the HP it came with (the `send_out` event's).
Other words after it (a trap set on its side) wait until it is out.

- **Given** the first turn played, **when** Plainmon is sent with "Go!
  Plainmon!", **then** the words, its bar and `send_out` at once,
  `ball_open` 0.5 s, the cry 0.7 s; the player's picture stays gone.
- **Given** Joey's Flamon sent with its words, **when** it plays,
  **then** the words and its bar at once, `ball_open` 0.2 s, the cry
  0.4 s.
- **Given** words that do not send it, **when** it is sent, **then**
  `ball_open` 0.2 s, the cry 0.4 s, the words 0.7 s.
- **Given** Plainmon switched in at full HP and hit by the foe the same
  turn, **when** the turn plays, **then** its bar comes full, and the
  blow takes it down from there.

Tests: `tests/battle/sent_screen_test.gd::test_the_player_s_thrown_as_its_words_are_said_its_bar_at_once`,
`tests/battle/sent_screen_test.gd::test_a_trainer_s_out_of_its_ball_as_its_words_are_said`,
`tests/battle/sent_screen_test.gd::test_other_words_after_it_once_it_is_out`,
`tests/battle/sent_screen_test.gd::test_one_switched_in_then_hit_comes_at_its_hp_the_blow_from_there`,
`tests/battle/intro_screen_test.gd::test_sent_out_with_the_words_sending_it_at_the_start_or_later`

Why: Until now the words came once it was out, its bar after its cry;
the reference and the main games send it as its trainer speaks. The
screen plays a turn once the logic is done with it: the Pokémon's HP is
then its HP at the turn's end, so the bar shows the HP the event gives.

### BTL-099 The player's picture in battle is the battle's, else the config's, through a hook

Read as the battle plays (`WgBattles.player_picture`), so a hero whose
look changed shows its new one: the battle's own
(`WgBattleSetup.player_picture`) if given; else the `battle` config's
`player_picture`, a texture's path or a picture's file
(`Wildgrass.paths.texture`, FND-054), passed through
the `battle_player_picture` hook (the picture, the battle), whose
handler may give another. None: no picture.

- **Given** none set, **then** none; **given** the config's file of 32
  × 64, **then** it; **given** a handler, **then** the handler's, asked
  with the battle.
- **Given** a battle with its own picture, **when** it plays, **then**
  its own; without, **then** the handler's.

Tests: `tests/battle/intro_screen_test.gd::test_the_player_s_picture_is_the_battle_s_else_the_config_s_through_the_hook`

### BTL-107 A status tints its Pokémon's picture, going and coming back every 4 seconds

Poison, toxic, freeze, paralysis and burn, each its colour (the screen's
`tints`). The engine's look multiplies the picture by it, its alpha
kept; Studio's look blends the reference's colours over it, each as far
as its alpha (`tint_blend`), the freeze steady (`tint_lows`). A Pokémon
without a status, hidden or black, is not tinted.

- **Given** a burnt foe, **when** the loop starts, **then** its picture
  is as it is; halfway, the burn's tint; its status healed, as it is
  again.
- **Given** Studio's look, **when** the foe is burnt, **then** the
  reference's burn blended from nothing to 0.8 and back; frozen, its
  blue at 0.6 all along.

Tests: `tests/battle/battle_screen_test.gd::test_a_status_tints_the_pokemon_s_picture_going_and_coming_back`,
`tests/studio/battle_motion_look_test.gd::test_a_status_s_tint_is_the_reference_s_blended_over_the_picture_the_freeze_steady`

Why: Studio's look takes the reference's tints, blended rather than
multiplied, so a Studio game's Pokémon look as they did there.

### BTL-100 A trainer's battle opens on the sixth generation's VS, its artwork leaving as it sends out

As the reference's trainer transition 0 (BTL-097), for both looks; its
other ids open as the first games' (BTL-103). The VS
(the screen's `vs`, a `WgBattleVs`) is over the field from the screen's
opening, under the box and the trainers' artworks; its band grows from
its row 90: 0.1 high and 0.1 seen, then after 0.1 s to 1.25 high in 0.4
s, seen in 0.2 s, then to its height in 0.1 s. Each trainer's small
artwork (`artwork_small`, else its big one) stands a quarter of its
width left of the screen; its big one (`artwork_big`, else its
`picture`) at its place, unseen: the middle of the screen, the two
trainers' at its thirds (106 and 212), their feet at the screen's foot,
a `picture` in their place its middle on the band (95), its feet on the
box (188) at the lowest, and there once the VS is gone. Once the screen is clear,
the small ones slide to their places in 0.6 s, stay 0.3 s, and fade in
0.4 s as the big ones show; the challenge is said. As the trainers send
their first out, their words said meanwhile, the big ones go 40 left in
0.6 s, stay till 0.8 s, then go to x 480 in 0.4 s, fading; the VS fades
in 8 frames; then their Pokémon come out of their balls. At the end,
after 0.3 s, they come from where they went straight to their places in
0.4 s, showing (the reference's go 40 past them and back). The engine's VS is a
plain backdrop and band; Studio's, the reference's pictures (SSC-103).

- **Given** Joey's artworks of 200 × 100 and 120 × 60, **when** the
  screen opens, **then** the VS, the small one at x −30, the big one at
  (160, 240) unseen; from black, the small one at 65 0.45 s in, 160 0.75
  s in; half faded 1.25 s in; the challenge said 1.45 s in.
- **Given** "Youngster Joey sent out Flamon!" said, **then** the big one
  at 140 0.3 s later, 120 0.8 s, 300 and half seen 1 s, at 480 unseen
  1.2 s; the VS gone 1.35 s; `ball_open` 1.55 s.
- **Given** the end, **then** still 0.3 s, at 320 half seen 0.5 s, 160
  0.7 s.
- **Given** a trainer with no picture, **then** the VS, nothing on it,
  the same timings; **given** a wild battle, **then** no VS.
- **Given** the VS held again, **then** the small artworks held before
  let go; **given** a screen of its own with no VS, **then** the same
  timings, the big artwork shown then gone.
- **Given** the screen freed as they come, leave or come back, **then**
  their move ends.

Tests: `tests/battle/vs_screen_test.gd::test_its_artworks_slide_in_over_the_vs_then_its_big_one_shows_for_its_challenge`,
`tests/battle/vs_screen_test.gd::test_its_big_one_leaves_as_it_sends_its_first_out_the_vs_fading_then_its_ball`,
`tests/battle/vs_screen_test.gd::test_it_comes_back_at_the_end_from_where_it_went`,
`tests/battle/vs_screen_test.gd::test_two_trainers_at_the_screen_s_thirds_a_picture_for_an_artwork_on_the_band`,
`tests/battle/vs_screen_test.gd::test_no_vs_in_a_wild_battle_and_nothing_drawn_for_a_trainer_with_no_picture`,
`tests/battle/vs_screen_test.gd::test_the_band_grows_past_its_height_as_it_shows_then_settles`,
`tests/battle/vs_screen_test.gd::test_holding_again_lets_go_of_the_ones_held_before`,
`tests/battle/vs_screen_test.gd::test_a_screen_without_a_vs_keeps_its_timings`,
`tests/battle/vs_screen_test.gd::test_coming_in_ends_once_the_screen_is_freed`,
`tests/battle/vs_screen_test.gd::test_leaving_ends_once_the_screen_is_freed`,
`tests/battle/vs_screen_test.gd::test_coming_back_ends_once_the_screen_is_freed`

Why: Step 7c slid the trainer's picture in from the left, black, out to
the right before its first came, and back from the right. Both looks now
take the reference's sixth generation VS and timings, as the main games
from the sixth on: the trainer shown big for its challenge, leaving as
its first is sent out. A trainer without artworks shows its picture, in
the middle of the band, rather than nothing, as the reference would; a
small picture standing on the box was under the band.

### BTL-380 The `battle` config's `trainer_return` is where a beaten trainer's picture comes back

Its feet's middle on the 320×240 screen; two trainers' stand at (−40, −5)
and (20, 5) from it, three's at (−82, −5) and each 60 right and 10 down of
the one before. It comes with the timings of BTL-100, or of BTL-103 as the
first games'; where it challenges is unchanged. (0, 0), the default: where
it challenged.

- **Given** `[250, 100]` and two trainers on the VS, **when** the battle
  ends, **then** they come from x 480 to (210, 95) and (270, 105); they
  challenged at the screen's thirds.
- **Given** `[200, 90]` and a battle as the first games', **then** its
  trainer comes from (360, 90) to (200, 90).

Tests: `tests/battle/vs_screen_test.gd::test_the_config_s_trainer_return_is_where_it_comes_back_not_where_it_challenges`,
`tests/battle/first_games_trainer_screen_test.gd::test_the_config_s_trainer_return_is_where_it_comes_back`

### BTL-103 A trainer's battle of another transition opens as the first games'

As the reference's trainer transitions other than 0 (BTL-097), the ones
it does not know with them, for both looks: no VS; the screen clears in
15 frames. Each trainer's `picture`, whole, stands with its feet at
(242, 108), two trainers' at (202, 103) and (262, 113); it starts 360
to the left while the player's picture starts as far to the right, and
both slide to their places in 0.8 s; the challenge is said. As the
trainers send their first out, their words said meanwhile, their
pictures go right in 0.8 s, each its width off the screen; then their
Pokémon come out of their balls (BTL-098). At the end they come back
from 160 right of their places in 0.5 s, a pixel at a time.

- **Given** transition 0, **then** the VS; 2, 11 or 99, or a wild
  battle, **then** not.
- **Given** Joey's picture of 64 × 80, transition 2, **when** the screen
  opens, **then** no VS, the picture at (−118, 108), the player's 360
  right of its place; from black, 0.4 seen 0.15 s in; both half way
  0.65 s in, at their places 1.05 s in, the challenge said.
- **Given** "Youngster Joey sent out Flamon!" said, **then** the picture
  at x 313 0.4 s later, 384 0.8 s, `ball_open` 1 s.
- **Given** the end, **then** from x 402, a whole x 0.033 s in, at 242
  0.5 s.
- **Given** two trainers, **then** at (−158, 103) and (−98, 113).
- **Given** a trainer with no picture, or a screen of its own with no
  trainer picture nor VS, **then** none shown, the battle the same;
  **given** a screen whose VS shows and whose pictures are centred and
  unseen, **then** the VS hidden, the pictures from their feet, seen.

Tests: `tests/battle/first_games_trainer_screen_test.gd::test_only_a_trainer_s_battle_of_id_0_opens_on_the_vs`,
`tests/battle/first_games_trainer_screen_test.gd::test_its_picture_slides_in_from_the_left_as_the_player_s_from_the_right`,
`tests/battle/first_games_trainer_screen_test.gd::test_it_goes_right_as_it_sends_its_first_out_then_its_ball`,
`tests/battle/first_games_trainer_screen_test.gd::test_it_comes_back_from_the_right_at_the_end_a_pixel_at_a_time`,
`tests/battle/first_games_trainer_screen_test.gd::test_two_trainers_side_by_side`,
`tests/battle/first_games_trainer_screen_test.gd::test_a_trainer_with_no_picture_shows_none_and_the_battle_opens_the_same`,
`tests/battle/first_games_trainer_screen_test.gd::test_a_screen_of_its_own_with_no_trainer_picture_nor_vs_opens_the_same`,
`tests/battle/first_games_trainer_screen_test.gd::test_a_screen_whose_vs_shows_and_pictures_differ_is_set_the_same`

Why: The reference opens the battle screen as its transition's
generation: only the sixth's has the VS; its others, and the ones it
does not know, the first games' slide. A game that picks an older
generation's transition gets that era's screen.

### BTL-006 The foe comes first, then the player's first Pokémon able to fight

- **Given** a party whose first Pokémon fainted, **when** the battle
  starts, **then** "A wild Flamon appeared!", then the second Pokémon is
  sent out with "Go! Plainmon!", and the player chooses for it.

Tests: `tests/battle/battle_test.gd::test_a_battle_starts_with_the_foe_then_the_player_s_first_able_pokemon`,
`tests/battle/battle_screen_test.gd::test_a_battle_won_from_the_transition_to_the_map`

### BTL-007 The words sending a Pokémon out go by the foe's HP left

"Go!" at 70 % and more, then "You're in charge", "Go for it", "Just a
little more", and under 10 % "Your opponent's weak!".

- **Given** a foe at 39 % of its HP, **when** the player's Pokémon is
  sent out, **then** the "Go for it" line.

Tests: `tests/battle/battle_test.gd::test_go_s_words_by_the_foe_s_hp_share`,
`tests/battle/battle_screen_test.gd::test_u_turn_waits_for_the_party_screen_then_the_turn_goes_on`

Why: the reference picks the line by the HP modulo 2, so two of them are
never said; the engine picks it by the foe's HP, as the main games.

### BTL-008 The words calling a Pokémon back go by the foe's HP it took since it came out

None "switch out!", then "come back!", "that's enough!", "OK!", and "Good
job!" past 70 %.

- **Given** a foe of 100 HP that lost 50 since the player's Pokémon came
  out, **when** it is called back, **then** the "OK!" line.

Tests: `tests/battle/battle_test.gd::test_come_back_s_words_by_the_foe_s_hp_taken_since_it_came_out`

Why: the reference picks the line by the HP modulo 5; the engine by the
share of the foe's HP taken, as the main games.

## Choosing

### BTL-009 FIGHT shows the moves; Cancel goes back to the menu

- **Given** the menu, **when** the player opens FIGHT then cancels,
  **then** the menu is back and nothing is played.

Tests: `tests/battle/battle_screen_test.gd::test_fight_s_moves_cancel_back_to_the_menu_and_a_move_without_pp_says_so`

### BTL-010 A move with no PP left is refused, said, and the moves stay shown

- **Given** Growl with no PP, **when** the player picks it, **then** "But
  there was no PP left for the move!", and the player picks again.

Tests: `tests/battle/turn_test.gd::test_a_move_spends_a_pp_and_one_without_is_refused`,
`tests/battle/battle_screen_test.gd::test_fight_s_moves_cancel_back_to_the_menu_and_a_move_without_pp_says_so`

Why: the reference only buzzes; its line for it is never shown.

### BTL-011 With no PP left on any move, the Pokémon struggles and is hurt by a quarter of its HP

- **Given** a Pokémon whose only move has no PP, **when** it attacks,
  **then** it uses Struggle and loses a quarter of its max HP.

Tests: `tests/battle/turn_test.gd::test_with_no_pp_left_it_struggles_and_is_hurt_by_a_quarter`

### BTL-012 POKÉMON switches through the party screen, which refuses the one out, a fainted one and an egg

The party screen's `battle` mode: no cancel among its keys, never
reordered.

- **Given** the party screen in a battle, **when** the player picks the
  Pokémon out, **then** "Pichu is already in battle!" and the screen stays.
- **Given** the second Pokémon picked, **when** Switch is chosen, **then**
  "Plainmon, switch out! Come back!", "Go! Aquamon!".

Tests: `tests/party/party_screen_test.gd::test_the_battle_mode_sends_one_refusing_an_egg_one_fainted_and_the_one_out`,
`tests/battle/battle_screen_test.gd::test_pokemon_switches_through_the_party_screen_refusing_the_one_out`,
`tests/battle/turn_test.gd::test_a_switch_to_one_fainted_or_on_the_field_is_refused`

### BTL-013 The player's fainted Pokémon is replaced through the party screen, which cannot be left

Nothing else is played meanwhile.

- **Given** the player's Pokémon fainted with another able, **when** the
  party screen opens, **then** Cancel buzzes, and the one picked is sent
  out.

Tests: `tests/battle/battle_screen_test.gd::test_a_fainted_pokemon_is_replaced_cancel_refused`,
`tests/battle/battle_test.gd::test_the_party_keeps_its_hp_status_and_pp_and_a_fainted_one_none`

## The turn

### BTL-014 A switch comes before any move; the one called back loses its stages and effects

- **Given** the player switching and a foe using Quick Attack at +6
  speed, **when** the turn is played, **then** the player's Pokémon is
  called back first, and the foe's move hits the one sent out.

Tests: `tests/battle/turn_test.gd::test_a_switch_comes_before_any_move`,
`tests/battle/turn_test.gd::test_a_switch_resets_the_stages_and_effects_of_the_one_called_back`

### BTL-015 Moves go by priority, then by speed with its stages

- **Given** Quick Attack against a foe at +6 speed, **when** the turn is
  played, **then** Quick Attack comes first.

Tests: `tests/battle/turn_test.gd::test_the_faster_acts_first_its_stages_counted`,
`tests/battle/turn_test.gd::test_a_higher_priority_acts_first_whatever_the_speed`

### BTL-016 A speed tie is drawn

- **Given** two Pokémon of the same speed, **when** thirty battles are
  seeded apart, **then** each acts first in some of them.

Tests: `tests/battle/turn_test.gd::test_a_speed_tie_is_drawn`

Why: the reference leaves a tie to its sort, which has no defined order;
the engine draws it, as the main games.

### BTL-017 Paralysis slows its holder to a quarter of its speed

- **Given** a paralysed Pokémon of speed 180 with its stage, **when** the
  order is made, **then** its speed is 45 and the foe acts first.

Tests: `tests/battle/turn_test.gd::test_paralysis_slows_down_but_with_quick_feet`

Why: the reference's numbers, all in the `battle` config, so a game may
take the main games' (half the speed). Chosen by Ludovic, 2026-12-04.

### BTL-018 A wild Pokémon never picks a move with no PP left

- **Given** a wild foe whose second move has no PP, **when** it chooses
  five times, **then** it always uses the first.

Tests: `tests/battle/turn_test.gd::test_a_wild_foe_picks_among_its_moves_with_pp`

### BTL-019 A foe's fainted Pokémon is replaced by its next at the end of the turn

- **Given** a wild foe with a second Pokémon, **when** its first faints,
  **then** the second is sent out at the end of the turn, "A wild {name}
  appeared!" (BTL-132), and the battle goes on.

Tests: `tests/battle/battle_test.gd::test_a_fainted_foe_is_replaced_by_its_next_at_the_end_of_turn`

### BTL-141 A Pokémon knocked out as it comes in gives its experience; a trainer's next comes at once

As the main games: knocked out as it comes in (Spikes), a foe gives its
experience then and there, and its trainer's next comes in its place;
the player is asked for another; the last one ends the battle.

- **Given** spikes on the foe's side and its three next at 1 HP, **when**
  its first faints, **then** each next comes and faints, each giving its
  experience before the next comes, and the fourth stays.
- **Given** the player's next at 1 HP, **when** it comes in, **then** the
  player is asked again; the last, the battle `lost`; the foe's last,
  `won`.

Tests: `tests/battle/spikes_test.gd::test_a_trainer_s_one_knocked_out_coming_in_gives_its_experience_and_the_next_comes`,
`tests/battle/spikes_test.gd::test_the_player_s_one_knocked_out_coming_in_is_replaced_again`,
`tests/battle/spikes_test.gd::test_the_last_knocked_out_coming_in_ends_the_battle`

### BTL-020 The same seed plays the same battle

Its draws come from seeded generators.

- **Given** the same two parties and seed, **when** the battle is played
  twice, **then** the same events, in the same order.

Tests: `tests/battle/battle_test.gd::test_the_same_seed_plays_the_same_battle`

### BTL-123 A place's effects are felt by whoever stands there, and stay through a switch

`battle.place_effects_at(side, position)`: the effects of a place, as
the reference's. Each effect of the battlers asked about, in order:
their own, their statuses, their places', their sides', the field's,
their abilities, their items. A Pokémon off the field feels none. At
the turn's end they count down after the sides' effects, before the
battlers'.

- **Given** an effect doubling the attack on the player's first place
  in a double, **then** its Pokémon's attack is doubled, its partner's
  and the foes' not.
- **Given** that Pokémon switched, **then** the one sent out feels it,
  the one called back not.
- **Given** effects of one turn on the field, a side, a place and a
  battler, **when** the turn ends, **then** they end in that order.

Tests: `tests/battle/place_effects_test.gd::test_a_place_s_effect_is_felt_by_whoever_stands_there_only`,
`tests/battle/place_effects_test.gd::test_it_stays_when_its_pokemon_is_switched_the_one_gone_feels_none`,
`tests/battle/place_effects_test.gd::test_it_counts_down_after_the_sides_effects_before_the_battlers`,
`tests/battle/procedure_turns_test.gd::test_a_foreseen_attack_falls_two_turns_later`

## A move

### BTL-021 Each message about a Pokémon has the player's, a wild one's and a trainer's words

- **Given** a trainer's Pokémon, **when** it is knocked out, **then** "The
  opposing … fainted!"; a wild one, "The wild … fainted!".
- **Given** Studio's lines, **when** the battle's words are read, **then**
  the player's, the wild one's and the trainer's are Studio's three
  lines.
- **Given** Pay Day's coins, scattered or picked up, **when** Studio's
  lines are read, **then** each is one line, about no Pokémon: no wild
  one's, no trainer's.

Tests: `tests/battle/battle_test.gd::test_a_trainer_s_pokemon_has_its_own_words`,
`tests/battle/battle_test.gd::test_won_once_the_foe_faints_what_the_battle_did_kept`,
`tests/studio/layer_test.gd::test_the_battles_words_are_studio_s_lines_the_player_s_a_wild_one_s_and_a_trainer_s`,
`tests/battle/pay_day_test.gd::test_studio_s_pay_day_lines_are_one_each_about_no_pokemon`

### BTL-022 A move that cannot touch its target has no effect, and says so

- **Given** Tackle on a Ghost, **when** it is used, **then** "It doesn't
  affect…" and the target keeps its HP.

Tests: `tests/battle/battle_test.gd::test_a_move_that_cannot_touch_its_target_has_no_effect`

### BTL-023 A move that misses is avoided

- **Given** a move of 1 % accuracy, **when** it misses, **then** "The wild
  … avoided the attack!".

Tests: `tests/battle/battle_test.gd::test_a_missed_move_is_avoided`

### BTL-024 A hit says its critical blow and its effectiveness, and sounds by its kind

- **Given** Water Gun on a Fire Pokémon, critical, **when** it hits,
  **then** "A critical hit!", "It's super effective on the wild Flamon!",
  and the very effective sound.

Tests: `tests/battle/battle_test.gd::test_the_words_of_a_hit`,
`tests/battle/battle_screen_test.gd::test_a_battle_won_from_the_transition_to_the_map`

### BTL-025 Damage is the reference's, with its rounding at each type

The random factor drawn from 85 to 100 %, the same type's bonus × 1.5,
each of the target's types one after the other; at most the target's HP.

- **Given** a Fire move on a Water and Grass Pokémon, **when** it hits,
  **then** 19 × 0.5 = 9, then × 2 = 18, not 19.

Tests: `tests/battle/damage_test.gd::test_a_plain_hit_follows_the_formula_and_the_random_factor`,
`tests/battle/damage_test.gd::test_damage_is_at_most_the_target_s_hp`,
`tests/battle/damage_test.gd::test_the_random_factor_is_drawn_from_85_to_100`,
`tests/battle/damage_test.gd::test_same_type_hits_half_again_and_types_multiply_one_at_a_time`

### BTL-026 A critical hit deals half again, and ignores its user's lowered attack and the target's raised defense

- **Given** a user at attack −1, **when** it lands a critical hit, **then**
  the damage of a critical hit with no stages; its own raised attack
  still counts.

Tests: `tests/battle/damage_test.gd::test_a_critical_hit_is_half_again_and_ignores_the_stages_against_its_user`

### BTL-027 Critical hits by stage: never, 1 in 24, 1 in 8, 1 in 2, then always

- **Given** Tackle and Slash, **when** each is tried 16,000 times, **then**
  about 667 and 2,000 critical hits.
- **Given** a game's config with no `critical_rates`, **when** it is read,
  **then** it is reported and the main games' rates are used.

Tests: `tests/battle/damage_test.gd::test_critical_hits_by_stage`,
`tests/battle/damage_test.gd::test_the_config_s_defaults_are_the_main_games_where_the_wikis_agree`,
`tests/battle/damage_test.gd::test_no_critical_rates_is_reported_and_the_main_games_used`

Why: Better than the reference: 1 in 16 at the first stage, the main
games' before Generation VII. The numbers are in the `battle` config, so a
game may take the reference's. The main games' where at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki say so and none says otherwise: Ludovic,
2026-12-15.

### BTL-028 A burn halves physical damage

Not a special move's, nor Facade's, nor with Guts.

- **Given** a burnt Pokémon, **when** it uses Tackle, **then** half the
  damage; with Thunder Shock or Facade, the whole; with Guts, the whole.

Tests: `tests/battle/damage_test.gd::test_a_burn_halves_physical_damage_but_with_guts_or_facade`

### BTL-029 Stages go from −6 to +6: a quarter to four times a stat, a third to three times the accuracy

- **Given** a stat at −6, **when** it is counted, **then** × 0.25; at +6,
  × 4.

Tests: `tests/battle/damage_test.gd::test_the_stages_as_the_reference_counts_them`

### BTL-030 Accuracy and evasion make one stage, bounded; a move of no accuracy never misses

Nor does a move on its own user.

- **Given** accuracy +6 against evasion −6, **when** a 30 % move is used,
  **then** it hits 90 % of the time.

Tests: `tests/battle/damage_test.gd::test_accuracy_and_evasion_are_one_stage_bounded`

Why: the reference multiplies the two stages apart (+1 and +2 give 0.8,
here 0.75): the engine counts one stage, bounded, as the main games.

### BTL-031 A stat move says the stat's change: fell, rose, rose sharply, or won't go further

- **Given** Swords Dance at attack +6, **when** it is used, **then**
  "won't go any higher".

Tests: `tests/battle/battle_test.gd::test_stat_moves_on_the_target_or_the_user_with_their_words`,
`tests/studio/battle_moves_test.gd::test_studio_s_statuses_and_stages_work_in_a_battle`

### BTL-032 A move whose procedure the engine lacks hits as a plain blow with power, else fails; logged once

- **Given** a move with no procedure and no power, **when** it is used,
  **then** "But it failed!", and the log names its procedure once.
- **Given** one with power, **when** it is used, **then** it hits.

Tests: `tests/battle/battle_test.gd::test_a_procedure_the_engine_has_not_yet_hits_or_fails_logged_once`,
`tests/studio/battle_moves_test.gd::test_a_studio_procedure_the_engine_lacks_still_hits`

Why: the reference does nothing, silently.

### BTL-033 A game's procedure wins over the engine's

- **Given** a game registering its own procedure for Splash, **when**
  Splash is used, **then** the game's plays.

Tests: `tests/battle/battle_test.gd::test_a_game_s_procedure_wins_over_the_engine_s`

### BTL-034 In a Studio project, a move's procedure is its Studio name without its prefix

- **Given** Studio's `s_self_stat`, **when** Power-Up Punch's procedure is
  asked, **then** `self_stat`.

Tests: `tests/battle/battle_test.gd::test_the_studio_names_of_the_procedures_lose_their_prefix`,
`tests/studio/battle_moves_test.gd::test_studio_s_flags_work_in_a_battle`

### BTL-180 A move with no PP left as it acts fails, unused

As the reference: once chosen, a move may have lost its last PP before it
acts (Spite). It is then not used: "no PP left" is said, it fails, and
its user's history marks it failed. A move another calls or forces (slot
none: Metronome, a rampage going on) is not stopped.

- **Given** a move chosen with PP, left with none before its turn,
  **when** it acts, **then** "no PP left", no "used", the foe untouched,
  its PP still none.
- **Given** a move with one PP left, **when** it acts, **then** it is used
  and its PP falls to none.

Tests: `tests/battle/battle_end_test.gd::test_a_move_with_no_pp_left_as_it_acts_fails_unused`,
`tests/battle/battle_end_test.gd::test_a_move_with_pp_left_as_it_acts_is_used`

## Statuses

### BTL-035 Poison and burn take an eighth of the HP at the end of each turn

After every move; the faster first.

- **Given** a burnt Pokémon and a poisoned foe, **when** the turn ends,
  **then** each loses an eighth of its max HP, the faster first.

Tests: `tests/battle/status_test.gd::test_poison_and_burn_take_an_eighth_at_the_end_of_each_turn`

Why: the reference's numbers, in the `battle` config (the main games
take a sixteenth for a burn). Chosen by Ludovic, 2026-12-04.

### BTL-036 Toxic takes a sixteenth more each turn, and starts again once its holder is called back

- **Given** a badly poisoned Pokémon, **when** three turns end, **then** it
  loses 1, 2, then 3 sixteenths; called back and sent again, 1 sixteenth.

Tests: `tests/battle/status_test.gd::test_toxic_takes_one_more_sixteenth_each_turn_and_starts_again_once_called_back`

### BTL-037 A status can make its holder faint, and end the battle

- **Given** a poisoned foe with 3 HP, **when** the turn ends, **then** it
  faints and the battle is won.

Tests: `tests/battle/status_test.gd::test_a_status_can_make_its_holder_faint_and_ends_the_battle`

### BTL-038 A paralysed Pokémon is fully paralysed one time in four

- **Given** a paralysed Pokémon, **when** it is fully paralysed, **then**
  "is paralyzed! It can't move!" and it does not act.

Tests: `tests/battle/status_test.gd::test_a_fully_paralysed_pokemon_does_not_act`

### BTL-039 Sleep lasts 1 to 3 tries to act, counted down at each; Snore works asleep

- **Given** a Pokémon asleep for three tries, **when** it tries to act,
  **then** "fast asleep" twice, then it wakes up and acts.

Tests: `tests/battle/status_test.gd::test_sleep_counts_down_at_each_try_and_snore_is_still_used`,
`tests/battle/status_test.gd::test_sleep_lasts_one_to_three_tries`,
`tests/battle/damage_test.gd::test_the_config_s_defaults_are_the_main_games_where_the_wikis_agree`

Why: Better than the reference: 1 to 4, the main games' before Generation
V. The numbers are in the `battle` config, so a game may take the
reference's. The main games' where at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki say so and none says otherwise: Ludovic, 2026-12-15.

### BTL-040 A frozen Pokémon thaws one time in five, or by using a thawing move

- **Given** a frozen Pokémon knowing Flame Wheel, **when** it uses it,
  **then** it melts the ice and acts.

Tests: `tests/battle/status_test.gd::test_freeze_stops_until_it_thaws_or_a_thawing_move_is_used`,
`tests/studio/battle_moves_test.gd::test_studio_s_flags_work_in_a_battle`

### BTL-124 A frozen Pokémon hit by a Fire move, or a thawing one, thaws

A blow of a Fire move (its type as played), or of a move that thaws
(Scald), on a frozen Pokémon: "… thawed out!", then the move's added
effects (a burn may follow). A status move does not thaw it.

- **Given** a frozen foe, **when** Ember hits it, or a Water move that
  thaws, **then** it thaws, said; a Thunder Shock leaves it frozen.
- **Given** the blow on another Pokémon, **then** the frozen one stays
  frozen.

Tests: `tests/battle/status_test.gd::test_a_fire_blow_or_a_thawing_one_thaws_its_frozen_target`

Why: Better than the reference: as the main games; the reference keeps
a Pokémon hit by a Fire move frozen.

### BTL-041 Types keep statuses out: Electric paralysis, Fire burn, Poison and Steel poison, Ice freeze

A powder move doesn't affect a Grass Pokémon at all (MOV-339).

- **Given** a Fire Pokémon, **when** Will-O-Wisp is used on it, **then**
  "… cannot be burned" and no status.
- **Given** an Ice Pokémon, **when** a status move would freeze it,
  **then** it is never frozen.

Tests: `tests/battle/status_test.gd::test_who_cannot_have_a_status_and_the_words_of_a_status_move`,
`tests/battle/status_test.gd::test_a_damaging_move_s_status_kept_out_says_nothing_but_for_sleep`,
`tests/studio/battle_moves_test.gd::test_studio_s_flags_work_in_a_battle`

Why: the reference can freeze an Ice type with a move not of Ice type
(Tri Attack); the engine never does, as the main games.

### BTL-042 One status at a time

- **Given** a burnt foe, **when** Will-O-Wisp is used again, **then** "already
  has a burn"; Thunder Wave, "cannot be paralyzed".

Tests: `tests/battle/status_test.gd::test_one_status_at_a_time`

### BTL-043 A damaging move's added status kept out is unsaid, but for sleep

- **Given** a burnt foe, **when** Ember's burn is kept out, **then**
  nothing is said; a sleep kept out says "stays awake".

Tests: `tests/battle/status_test.gd::test_a_damaging_move_s_status_kept_out_says_nothing_but_for_sleep`

### BTL-044 A confused Pokémon hurts itself one time in three, by a 40-power typeless physical blow

2 to 5 turns, then it snaps out and acts.

- **Given** a Pokémon confused for three turns, **when** it hurts itself,
  **then** "It hurt itself in its confusion!" and it loses 19 HP, as a
  40-power blow with the formula's `+ 2`.

Tests: `tests/battle/status_test.gd::test_confusion_hurts_its_holder_then_ends`,
`tests/battle/damage_test.gd::test_the_config_s_defaults_are_the_main_games_where_the_wikis_agree`

Why: the reference's self-hit has no `+ 2` and no random factor; the
engine gives it any move's formula.
Why: Better than the reference: one time in two, the main games' before
Generation VII. The chance is in the `battle` config, so a game may take
the reference's. The main games' where at least two of Bulbapedia, Poképédia and the Pokémon fandom wiki say so and none says otherwise: Ludovic, 2026-12-15.

### BTL-045 Confusion is given once, and not tried while its holder sleeps

- **Given** a confused foe, **when** Confuse Ray is used again, **then**
  "is already confused!".

Tests: `tests/battle/status_test.gd::test_confusion_once_and_not_while_asleep`

### BTL-046 A flinch stops only a Pokémon that has not acted yet this turn

- **Given** Bite landing first, **when** the foe would act, **then** it
  flinches; next turn it acts.

Tests: `tests/battle/status_test.gd::test_a_flinch_stops_only_one_who_has_not_acted`

### BTL-047 A move's added effect happens by its chance; of several statuses, one is drawn by theirs

- **Given** Ember's 10 %, **when** it is tried 3,000 times, **then** about
  300 burns.
- **Given** Tri Attack, **when** its status is drawn, **then** burn,
  freeze and paralysis a third each.

Tests: `tests/battle/status_test.gd::test_an_added_effect_happens_by_its_chance`,
`tests/battle/status_test.gd::test_one_status_among_several_picked_by_their_chances`

### BTL-384 A game's own status, registered, is given, protected and cured as the engine's

`register_effect(&"status", id, script)`, the script a `WgBattleEffect`.

- **Given** `fear` registered and a move whose `statuses` name it, **when**
  the move is used, **then** the target has it, its words are said, and its
  effect acts at the turn's end.
- **Given** its holder saved, **when** its next battle starts, **then** its
  effect acts again; no longer registered, it does nothing.
- **Given** Safeguard, or a target with a status already, **when** the move
  is used, **then** it is kept off.
- **Given** Sheer Force, **when** a damaging move that gives it is used,
  **then** it is not given and the move is stronger.

Tests: `tests/battle/own_status_test.gd::test_a_move_s_data_gives_it_with_its_words_and_its_effect_acts`,
`tests/battle/own_status_test.gd::test_its_pokemon_saved_has_its_effect_back_at_the_next_battle`,
`tests/battle/own_status_test.gd::test_one_saved_the_game_no_longer_registers_does_nothing`,
`tests/battle/own_status_test.gd::test_safeguard_keeps_it_off`,
`tests/battle/own_status_test.gd::test_one_status_at_a_time_its_own_words_saying_no`,
`tests/battle/own_status_test.gd::test_sheer_force_takes_it_off_a_damaging_move`

### BTL-385 A game's own status stays with its Pokémon

- **Given** a holder of `fear`, **when** it changes form, **then** it keeps
  it; by Psycho Shift, the target has it and suffers it; by Baton Pass, it
  stays on the one going, and acts once that one is back.

Tests: `tests/battle/own_status_test.gd::test_a_change_of_form_keeps_it_and_its_holder`,
`tests/battle/own_status_test.gd::test_psycho_shift_moves_it_its_holder_the_target`,
`tests/battle/own_status_test.gd::test_baton_pass_leaves_it_on_the_one_going`

### BTL-386 A game's own status has words of its own

`wg.battle.status.<id>`, `wg.battle.cannot.<id>`, `wg.battle.cured.<id>`,
`wg.use.cured.<id>`; its short name `wg.status.<id>`.

- **Given** an item whose `statuses` name `fear`, **when** it is used in
  battle or out of it, **then** `fear` is cured, in its own words.
- **Given** no word for `wg.status.fear`, **when** its short name is shown,
  **then** it is "fear", the missing word logged once.

Tests: `tests/battle/own_status_test.gd::test_an_item_cures_it_in_battle_with_its_own_words`,
`tests/battle/own_status_test.gd::test_its_short_name_is_its_key_s_else_the_one_given_else_as_written`,
`tests/party/item_use_test.gd::test_heal_restores_hp_and_cures_its_statuses_and_says_so`

### BTL-387 A game's script for one of the engine's statuses takes its place

- **Given** a script registered for `burn`, **when** a Pokémon is burnt,
  **then** the script alone acts: no burn damage, its attack not halved;
  the words of a burn are said. One for `sleep` acts after Rest too.

Tests: `tests/battle/own_status_test.gd::test_a_game_s_burn_takes_the_place_of_the_engine_s_its_words_kept`,
`tests/battle/own_status_test.gd::test_rest_gives_a_game_s_sleep`

### BTL-388 `catch_status_rates` takes a game's own status, 1 by default

- **Given** a foe with `fear`, **when** a ball is thrown, **then** its rate
  is unchanged; with `fear` at 2 in the config, doubled.

Tests: `tests/battle/own_status_test.gd::test_the_config_gives_it_a_catch_rate`

## A game's own weather

### BTL-389 A game's own weather, registered, is started by the move of its name, for the turns of any weather

`register_effect(&"weather", id, script)`, the script a `WgBattleEffect`.

- **Given** `ash` registered and a move `ash` of the `weather` procedure,
  **when** it is used, **then** `wg.battle.ash` is said and its effect acts
  at the turn's end; on its fifth turn, `wg.battle.ash.ended` is said, and
  its effect does no more. The same move while it is on fails.
- **Given** its user holding a rock, or nothing, **when** it starts,
  **then** it lasts no longer.
- **Given** it on already, **when** the AI weighs the move, **then** low.

Tests: `tests/battle/own_weather_test.gd::test_a_move_of_its_name_starts_it_for_five_turns_its_effect_acting_but_on_the_last`,
`tests/battle/own_weather_test.gd::test_no_rock_lengthens_it_nor_an_empty_hand`,
`tests/battle/own_weather_test.gd::test_the_ai_weighs_its_move_low_once_it_is_on`

### BTL-390 A map weather's `category` may be a game's own weather, on for the whole battle

- **Given** a map whose weather is of category `ash`, **when** a battle
  starts, **then** `ash` is on, unsaid, and never ends; a category no one
  knows gives none.

Tests: `tests/battle/own_weather_test.gd::test_a_map_weather_s_category_may_be_its_name`,
`tests/battle/own_weather_test.gd::test_the_map_s_lasts_the_whole_battle_unsaid`

### BTL-391 A game's own weather is not felt under Air Lock, its turns going on

- **Given** Air Lock on the field, **when** the turns end, **then** its
  effect does nothing, and it ends in its time.

Tests: `tests/battle/own_weather_test.gd::test_its_factor_counts_but_not_under_air_lock_its_turns_going_on`

### BTL-392 `battle.start_weather()` starts a weather by the rules of a move

- **Given** no weather, **when** it is called for `ash`, **then** it starts;
  again, false; for `rain`, rain takes its place.
- **Given** a primal weather, **when** it is called, **then** its words of
  refusal are said and nothing starts.
- **Given** a name no one knows, **when** it is called, **then** it is
  logged: false.

Tests: `tests/battle/own_weather_test.gd::test_start_weather_follows_the_rules_of_a_move`,
`tests/battle/own_weather_test.gd::test_start_weather_logs_one_no_one_knows`

### BTL-393 A game's script for one of the engine's weathers takes its place

- **Given** a script registered for `sandstorm`, **when** the turn ends,
  **then** the script alone acts; for `rain`, Water moves are not
  strengthened, and Swift Swim still doubles the Speed.

Tests: `tests/battle/own_weather_test.gd::test_a_game_s_sandstorm_takes_the_place_of_the_engine_s_its_readers_going_on`

## Running away

### BTL-048 The faster always gets away; its stages do not count

- **Given** the player's Pokémon faster than the foe, its speed at −6,
  **when** it runs, **then** "You got away safely!" and the battle is
  over.

Tests: `tests/battle/flee_test.gd::test_the_faster_always_gets_away_and_its_stages_do_not_count`

### BTL-049 The slower gets away by a chance that grows with each try

One in two at the same speed, then more; at last always.

- **Given** two Pokémon of the same speed, **when** the player runs,
  **then** about half get away, and more of the rest at the second try.

Tests: `tests/battle/flee_test.gd::test_at_the_same_speed_one_in_two_then_more_each_try`,
`tests/battle/flee_test.gd::test_after_enough_tries_the_slower_always_gets_away`

### BTL-050 A Ghost always gets away

- **Given** a slow Ghost, **when** it runs, **then** it gets away.

Tests: `tests/battle/flee_test.gd::test_a_ghost_always_gets_away`

### BTL-051 A failed escape gives the turn to the foe

- **Given** a slow Pokémon, **when** its escape fails, **then** "You
  couldn't get away!", and the foe acts alone.

Tests: `tests/battle/flee_test.gd::test_a_failed_escape_leaves_the_turn_to_the_foe`

### BTL-052 The tries count from zero again once the player attacks

- **Given** two failed escapes, **when** the player uses a move, **then**
  the next escape is a first try.

Tests: `tests/battle/flee_test.gd::test_the_tries_count_again_once_the_player_attacks`

### BTL-053 A battle that may not be fled refuses Run, and the player chooses again

From a trainer, see [TRN-004](trainers.md).

- **Given** a battle with `can_flee` false, **when** the player chooses
  Run, **then** "You can't escape!" and nothing is played.

Tests: `tests/battle/flee_test.gd::test_no_running_from_a_trainer_nor_when_not_allowed`

### BTL-054 Got away, the escape sound plays and the map is back at once

The battle's logic asks for the sound: a `sound` event, its `what` the
audio role, which the screen plays.

- **Given** a wild battle, **when** the player gets away, **then** "You
  got away safely!", the `escape` sound, and no victory music.
- **Given** a wild battle, **when** the player gets away by speed or by a
  Poké Doll, **then** a `sound` event of `escape` comes before the words.

Tests: `tests/battle/battle_screen_test.gd::test_run_away_back_at_once`,
`tests/battle/flee_test.gd::test_the_faster_always_gets_away_and_its_stages_do_not_count`,
`tests/battle/battle_items_test.gd::test_a_poke_doll_runs_away_at_once_never_from_a_trainer`

### BTL-125 A wild foe that runs away flees at its turn, the battle ending `foe_fled`

A wild battle's `foe_flees` (the encounter's `foe_flees`): its foe runs
as soon as nothing holds it in (Mean Look, Wrap), its action after the
moves of priority above −7, by speed against those of −7; held by then,
it does nothing; nothing else stops it. Else "The wild … fled from
battle!" and the battle ends `foe_fled`, at once, with no victory music.
Held, it fights, thinking as a trainer's AI of level 3. A trainer's
Pokémon, or a wild battle without `foe_flees`, never runs. In a Studio
project, switch 34 is the result's flag, and `game_temp.battle_proc`
gets 3, which none of If Win, If Escape and If Lose reads.

- **Given** a faster foe that runs away, **when** the player uses
  Tackle, **then** Tackle hits, then it flees and the battle is over,
  `foe_fled`.
- **Given** a move of priority −7, **when** the foe is faster, **then**
  it flees first; slower, the move comes first.
- **Given** the foe held, **when** it chooses, **then** a move, at level
  3; held as its turn comes, nothing is said and the battle goes on.
- **Given** a trainer's battle, or a wild one without `foe_flees`, **when**
  its foe chooses, **then** a move; the player's Pokémon never runs so.
- **Given** a foe that runs away on the screen, **when** the player uses
  Tackle, **then** "The wild Flamon fled from battle!", the battle is
  `foe_fled`, with neither the victory music nor the escape's sound.
- **Given** Studio's battle words, **when** a battle ends, **then** its
  number is 0 won, 1 fled or blown away, 2 lost, -1 caught, 3 `foe_fled`.

Tests: `tests/battle/foe_flees_test.gd::test_a_foe_that_runs_away_flees_after_the_player_s_move_the_battle_over`,
`tests/battle/foe_flees_test.gd::test_against_a_move_of_priority_minus_7_the_faster_goes_first`,
`tests/battle/foe_flees_test.gd::test_held_it_fights_thinking_at_level_3_and_does_not_run_once_held`,
`tests/battle/foe_flees_test.gd::test_only_a_wild_foe_runs_and_only_when_its_battle_says_so`,
`tests/battle/battle_screen_test.gd::test_a_foe_that_runs_away_ends_the_battle_at_once_with_no_victory`,
`tests/studio/battle_words_test.gd::test_a_battle_s_end_is_given_to_battle_proc_as_the_reference_s_number`,
`tests/studio/maps_configs_test.gd::test_the_battles_switches_and_return_point_go_into_the_battle_config_its_other_fields_kept`

Why: the reference's roaming Pokémon, its Flee action, its words
(19:767) and its switch 34 (`BT_Wild_Flee`); roaming itself is its own
feature, which sets `foe_flees`.

Why: Better than the reference: no victory music when the foe ran away,
as the main games; the reference plays its wild victory's for a result
of 3. Chosen by Ludovic, 2026-12-14.

## The screen

### BTL-055 The HP gauge goes down a point a frame, in 12 to 60 frames, the target blinking

- **Given** a blow of 100 HP, **when** it plays, **then** the target
  blinks three times in 0.6 s and the gauge takes 60 frames; a blow of 5,
  12.

Tests: `tests/battle/battle_screen_test.gd::test_the_gauge_goes_1_hp_a_frame_in_12_to_60_frames_the_target_blinking`

### BTL-056 The gauge is green from half the HP, yellow from a sixth, red below, and never empty while alive

- **Given** 1 HP of 175, **when** the gauge is drawn, **then** 1 pixel,
  red.

Tests: `tests/battle/battle_screen_test.gd::test_the_gauge_s_colours_and_width`

### BTL-057 Holding the fast key plays the screen four times faster

The `battle` config's `fast_action` and `fast_factor`.

- **Given** the fast key held, **when** half a second passes, **then** the
  screen plays two seconds.

Tests: `tests/battle/battle_screen_test.gd::test_the_fast_key_plays_it_four_times_faster`

### BTL-058 A message goes on by itself after two seconds, or at Confirm

- **Given** a message written, **when** 1.9 s pass, **then** it stays;
  past 2 s, it goes on.

Tests: `tests/battle/battle_screen_test.gd::test_a_message_goes_on_by_itself_after_two_seconds_or_at_confirm`

### BTL-059 A message's pause holds its writing, and its tag is never shown

- **Given** "Go 1.[pause=0.5]2.", **when** it is written, **then** "Go
  1.2." is shown, held half a second after "Go 1.".

Tests: `tests/battle/battle_screen_test.gd::test_a_message_s_pause_holds_its_writing_and_is_never_shown`

### BTL-131 A message of three lines writes its third at Confirm, the box sliding up a line

The box shows two lines. A message of more, as the reference's: its first
two written, the prompt shown, it waits for Confirm alone; then the box's
text slides up a line at the dialogue's `scroll_speed` (60 pixels a
second), its top line leaving at the top of the text, the window staying
whole; the next line is written under the one before; and so on. For
both looks.

- **Given** three trainers' sent-out lines, **when** they are said,
  **then** the first two written, the prompt shown; at Confirm, the three
  lines, the third unwritten, slide up 6 pixels a tick of 0.1 s, cut at
  the text's top; then the second line above the third, written from its
  start, the box back in its place.
- **Given** Studio's box, **when** a third line comes up, **then** the
  text and its shadow are cut, its window is not; after, nothing is cut.
- **Given** a pause in a line gone up, **when** the next line is written,
  **then** it is not held again.

Tests: `tests/battle/triple_trainers_screen_test.gd::test_a_third_line_comes_up_at_confirm_the_box_sliding_a_line`,
`tests/battle/battle_screen_test.gd::test_a_pause_of_a_line_gone_up_holds_the_writing_no_more`,
`tests/studio/battle_triple_look_test.gd::test_a_third_line_slides_its_window_kept_its_shadow_cut_with_its_text`

Why: the reference's message window: its two lines, its next one waiting
for the key, its text going up a line at 60 pixels a second.

### BTL-060 A Pokémon whose form changes in battle shows its new form's picture

- **Given** a foe that changes form, **when** the change plays, **then**
  its picture is the form's.

Tests: `tests/battle/battle_screen_test.gd::test_a_form_changed_shows_its_picture_on_the_field`

### BTL-061 In a Studio project, the battle's sounds and switches are Studio's

Its sound design for the battle's sounds and musics, the project's `Down`
for a faint, switches 40, 41, 42, 45 and 50 for the battle's flags; the
importer writes them, with the return point, into the game's `battle`
config, its other fields kept.

- **Given** Studio's `sendingBall` and `baseWildBattle`, **when** the
  project is read, **then** they are `send_out` and `wild_battle`, and
  `faint` is the project's `Down`.

Tests: `tests/studio/layer_test.gd::test_the_battles_sounds_switches_and_variables_are_the_reference_s`,
`tests/studio/maps_configs_test.gd::test_the_battles_switches_and_return_point_go_into_the_battle_config_its_other_fields_kept`

### BTL-093 A battle screen freed while the player chooses lets its battle go

The game quitting mid-battle frees the screen as the player chooses: on
the menu, the moves, a double's targets, the party or the bag, or the
party asked for a fainted Pokémon or for the switch a trainer offers.
Each of its waits then ends and the battle plays no further, nor does
the battles' service after it (nothing restored, counted or evolved), so
nothing keeps it: Godot ends cleanly. A party screen closed with no
Pokémon chosen gives the battle screen back a tick later, so one closed
as the game quits opens nothing more.

- **Given** a wild battle at the menu, **when** the screen is freed,
  **then** the battle is gone, nothing heard nor chosen, no node left
  over; the same on the moves, a
  double's targets, the party screen, the bag, the party for a
  potion over it, the party for a fainted Pokémon and the party for a
  trainer's switch offered.

Tests: `tests/battle/freed_screen_test.gd::test_a_screen_freed_on_the_menu_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_on_the_moves_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_on_a_double_s_targets_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_on_the_party_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_on_the_bag_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_on_the_party_for_a_potion_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_as_the_battles_play_it_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_on_a_forced_party_lets_its_battle_go`,
`tests/battle/trainer_screen_test.gd::test_a_screen_freed_on_the_party_offered_lets_its_battle_go`

Why: a wait left as the screen goes kept the battle and its Pokémon to
the game's end, where Godot crashed freeing them.

### BTL-094 On the moves, X shows the chosen move's description over the player's bars

On the moves, the `battle` config's `description_action` (the
reference's X) shows the chosen move's description on the screen's
`description` panel, over the rest: its name, type, category, power,
accuracy, PP and description, "---" for a power or an accuracy of none.
The engine's look draws it as a plain panel at the reference's place
(y 61 to 180). The box hides and the player's bars show, as the
reference's. X or Cancel takes it away; the key is the description's
alone, even one the moves read. It fades in and out in 0.1 s, unseen as
the battle begins, and the keys wait for the fade. A screen without the
panel, or a move the game does not know, gives the buzzer; an empty
`description_action`, or one the Input Map lacks, is no key.

Why: As the reference's; the main games show a move's details in battle
too, so the engine's look has it, with the type and the PP they show.

- **Given** Tackle on the moves, **when** X is pressed, **then** the
  confirm sound, the panel over the box, the box hidden, the player's
  bar shown, "Tackle", "Type Normal", "Category
  Physical", "Power 40", "Accuracy 100", "PP 9/10", its description;
  Cancel, Down and Confirm during the fade do nothing; Cancel then
  brings the moves back with the cancel sound; Confirm and X during the
  fade out do nothing; X shows it again and X takes it away.
- **Given** a status move of no power nor accuracy nor type, named by a
  key of the engine's words, **then** its word, no type's name, "Category
  Status", "Power ---", "Accuracy ---", nothing logged.
- **Given** Cancel as the description's key, **when** it is pressed on
  the moves, **then** the description, the moves not cancelled.
- **Given** a key the Input Map lacks, **then** nothing, no error.
- **Given** a screen without the panel, or a move the game does not
  know, **when** X is pressed, **then** the buzzer, the moves stay; with
  no `description_action`, nothing.

Tests: `tests/battle/battle_screen_test.gd::test_the_description_key_on_the_moves_shows_the_move_s_over_the_player_s_bars`,
`tests/battle/battle_screen_test.gd::test_a_move_without_power_nor_accuracy_shows_none_its_category_s_word`,
`tests/battle/battle_screen_test.gd::test_without_a_description_panel_or_its_key_the_moves_stay`,
`tests/battle/battle_screen_test.gd::test_the_description_s_key_none_it_does_nothing`,
`tests/battle/battle_screen_test.gd::test_a_move_the_game_does_not_know_has_no_description`,
`tests/battle/battle_screen_test.gd::test_the_description_s_key_is_its_own_even_one_the_moves_read`,
`tests/battle/battle_screen_test.gd::test_a_description_key_the_input_map_lacks_does_nothing_quietly`

### BTL-104 On the menu, X shows the last item used and uses it again

The bag keeps the last item the player used in a battle (BAG-009): a
ball or a fleeing item as it is chosen, another as its turn uses it; one
taken back or refused, none; a trainer's or the ally's, none. On the
menu, the `battle` config's `description_action` (the reference's X)
shows it on the screen's `last_item` panel, over the rest: its icon,
name, how many the bag holds and its description; the engine's look
draws it as a plain panel at the description's place. The box hides and
the player's bars show, as the reference's. Confirm or X uses it as the
bag would (on the Pokémon choosing, or the party screen's); Cancel takes
it away. It fades in and out in 0.1 s, and the keys wait for the fade.
None kept, none left in the bag or a screen without the panel gives the
buzzer; the player's bars shown, X does nothing.

Why: As the reference's; the main games keep the last ball used in
battle too, so the engine's look has it.

- **Given** 4 X Attacks, the last used, **when** X is pressed on the
  menu, **then** the confirm sound, the panel over the box, the box
  hidden, the player's bar shown, its icon, "X Attack", "4" and its
  description; Cancel and Confirm during the fade do nothing; Cancel
  brings the menu back with the cancel sound; Confirm and X during the
  fade out do nothing.
- **Given** 2 X Attacks, **when** Confirm, then X again, use them,
  **then** the Attack up 2, none left; X then gives the buzzer; in a
  double, on the second as it chooses.
- **Given** none kept, or a screen without the panel, **then** the
  buzzer; the player's bars shown, or no `description_action`, nothing.
- **Given** a Potion used, a Poké Ball and a Poké Doll chosen, **then**
  each the last in turn; one taken back or refused, none; a trainer's
  X Attack, none.

Tests: `tests/battle/battle_screen_last_item_test.gd::test_its_key_on_the_menu_shows_the_last_item_over_the_player_s_bars`,
`tests/battle/battle_screen_last_item_test.gd::test_confirm_or_its_key_again_uses_it_on_the_pokemon_choosing`,
`tests/battle/battle_screen_last_item_test.gd::test_none_kept_no_panel_or_the_bars_shown_its_key_does_nothing`,
`tests/battle/battle_screen_last_item_test.gd::test_in_a_double_it_goes_on_the_pokemon_choosing`,
`tests/battle/battle_items_test.gd::test_the_player_s_last_item_used_a_ball_or_a_doll_as_chosen_another_as_used`,
`tests/battle/battle_ai_test.gd::test_from_level_4_a_boost_from_its_trainer_s_bag_used_on_it_its_words_said`

### BTL-105 An event's battle background is shown over the map's until a warp

`WgEventBattleBackground` sets `Wildgrass.battles.background`; the
battles open on it, else on the map's `battle_background`. A warp or a
reload forgets it, unless the `battle` config's
`background_kept_condition` holds. It is not saved.

- **Given** a map's background, **when** an event chooses another,
  **then** the next battle opens on the event's; chosen none, on the
  map's again.
- **Given** a background chosen, **when** the player warps, **then** it
  is forgotten; with `background_kept_condition` `switch_49`, kept while
  the switch is on.

Tests: `tests/battle/event_background_test.gd::test_an_event_s_background_over_the_map_s_none_the_map_s_again`,
`tests/battle/event_background_test.gd::test_a_warp_forgets_it_unless_the_config_keeps_it`

Why: As the reference's (RPG Maker's Change Map Settings), which keeps
it for the battles until the next warp.

### BTL-274 A transition freed while it plays lets its battle go

- **Given** a wild battle as its transition flashes, **when** the screen
  is freed (the game quitting), **then** the battle is gone, nothing more
  heard and no battle screen opened.

Tests: `tests/battle/freed_screen_test.gd::test_a_transition_freed_as_it_plays_lets_its_battle_go`

### BTL-095 A battle screen freed while it plays lets its battle go

The game quitting mid-battle can also free the screen as it plays: a
message written, the player running away, a ball flying or shaking, a
caught Pokémon's Pokédex entry, nickname asked or naming screen, the
level-up screen over it, or a trainer's switch offered. Its clock's
waits end, it says, plays, hears and opens nothing more, and nothing is
kept, named or switched. A screen over it closed as the game quits gives the battle
screen back a tick later, so it opens nothing more in a tree torn down.

- **Given** a wild battle as "A wild Flamon appeared!" is written,
  **when** the screen is freed, **then** no Pokémon sent out after it,
  no node left over; freed as "Go! Plainmon!" is written, no cry heard.
- **Given** a wild battle as the player runs away, **when** the screen
  is freed, **then** the battle is gone, nothing more heard nor said,
  the party and the boxes unchanged, no node left over; the same as a
  ball flies, as a Pokémon is caught, under its Pokédex entry, as its
  nickname is asked, under its naming screen, under the level-up screen,
  and as a trainer's switch is offered.

Tests: `tests/battle/freed_screen_test.gd::test_a_screen_freed_as_a_message_is_written_plays_nothing_more`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_as_a_pokemon_is_sent_out_hears_no_cry`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_as_the_player_runs_away_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_as_a_ball_flies_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_as_a_pokemon_is_caught_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_under_a_caught_pokemon_s_entry_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_as_a_caught_pokemon_s_nickname_is_asked_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_under_a_caught_pokemon_s_naming_lets_its_battle_go`,
`tests/battle/freed_screen_test.gd::test_a_screen_freed_under_the_level_up_screen_lets_its_battle_go`,
`tests/battle/trainer_screen_test.gd::test_a_screen_freed_as_a_switch_is_offered_lets_its_battle_go`

Why: as for BTL-093. A move to learn is not covered: its question
belongs to the party's service, which asks again as its box closes.

### BTL-096 A ball thrown at the foe goes the reference's way at its timings

The ball (a `WgBattleBall`, moved by its middle) leaves the player's
hand, 40 above its first Pokémon's feet and 8 left of the screen, with
the `send_out` sound; it flies 0.4 s to 40 above the foe's feet in an
arc 64 high. Blocked, it goes back where it came from in 0.3 s in an arc
48 high, with the `ball_deflect` sound, and is gone. Otherwise it opens
0.2 s; the foe shrinks into it in 0.2 s; `ball_open` is heard; it closes
0.5 s, then falls 1 s to 8 above the foe's feet, bouncing lower each
time (its height |cos(2.5πt)·e^(−2t)|), a `ball_bounce` at 0.2, 0.6 and
1 s. Still 0.5 s, it shakes, at most three times, each 0.5 s with
`ball_shake`, then still 0.5 s. Caught: `ball_caught`, 0.5 s held, the
foe's bar gone, the ball left where it is. Else: `ball_break`, 0.5 s
breaking, then the foe grows back in 0.2 s and the ball is gone. The
engine's ball rocks as it shakes, sparkles then dims once it caught, and
fades as it breaks. A critical capture adds its sound as it is thrown
(SND-056).

- **Given** a ball that catches after three shakes, **when** thrown,
  **then** `send_out` at once, `ball_open` 0.8 s in, the bounces 1.5, 1.9 and 2.3 s in, the
  shakes 2.8, 3.8 and 4.8 s in, `ball_caught` 5.8 s in; the ball 64
  above the middle of its way 0.2 s in, on the ground at each bounce,
  higher between them, the second bounce lower than the first.
- **Given** a ball broken free after one shake, **then** `ball_break`
  3.8 s in, the foe seen again 4.3 s in, whole and the ball gone 4.5 s
  in.
- **Given** a blocked ball, **then** `ball_deflect` 0.4 s in, 48 above
  the middle of its way back 0.15 s later, gone 0.7 s in.
- **Given** four shakes drawn, **then** three seen.

Tests: `tests/battle/ball_screen_test.gd::test_a_ball_caught_its_way_and_timings_are_the_reference_s`,
`tests/battle/ball_screen_test.gd::test_a_ball_broken_free_breaks_then_the_foe_grows_back`,
`tests/battle/ball_screen_test.gd::test_at_most_three_shakes`,
`tests/battle/ball_screen_test.gd::test_a_ball_blocked_goes_back_where_it_came_from`,
`tests/battle/ball_screen_test.gd::test_the_engine_s_ball_rocks_sparkles_dims_and_fades`,
`tests/battle/ball_screen_test.gd::test_its_fall_starts_where_it_closed_and_ends_on_the_ground`,
`tests/battle/double_screen_test.gd::test_a_ball_at_the_foe_left_in_the_second_place_goes_there`

Why: Step 4 gave the engine's look its own throw, without the ball
opening, closing or breaking, its sound before the foe went in and a
fall of its own. Both looks now take the reference's way and timings,
as the main games do (open, the Pokémon in, closed, falling and
bouncing, broken then the Pokémon back); the engine's look keeps its
plain ball, its rocking and its sparkle.

### BTL-142 A Pokémon out of reach is hidden till it comes back

As the reference: a Pokémon gone out of reach (Fly, Bounce, Dig, Dive,
Phantom Force, Shadow Force; Sky Drop's carrier and the one it carries)
is unseen once its words are said, its bar kept, and seen again as it
comes back: before its blow, its charge lost, brought down by Smack
Down, or dropped (Sky Drop's target before "kept going and crashed!").
Fainting or dragged out hidden, it is not shown back; the next one sent
out is seen.

- **Given** the player's Pokémon using Fly, Bounce, Dig or Dive, **when**
  its first turn plays, **then** it is hidden after its words; **when**
  the second plays, **then** it is shown after "used", before its blow.
- **Given** Skull Bash, **then** nothing is hidden.
- **Given** a Pokémon hidden that falls asleep, **when** its turn comes,
  **then** it is shown, before the foe's blow.
- **Given** a foe flying hit by Smack Down, **then** it is shown after the
  blow, before "fell straight down".
- **Given** Sky Drop, **then** its user and its target are hidden after its
  words; the next turn, its user then its target are shown, before
  "was freed" and the blow; its user fainting, its target is shown before
  "kept going and crashed!", and so are both when its user falls asleep,
  by the turn's end or before its second turn.
- **Given** a Pokémon underground knocked out by Earthquake, **then** it is
  not shown back.
- **Given** a foe flying blown away by Whirlwind, **then** it is not shown
  back, and the one dragged out is seen.
- **Given** the screen, **when** a Pokémon goes out of reach, **then** its
  picture is unseen and its bar stays; **when** it is back, it is seen;
  fainting hidden, it stays unseen as it sinks.

Tests: `tests/battle/out_of_reach_test.gd::test_each_move_out_of_reach_hides_its_user_after_its_words_and_shows_it_before_its_blow`,
`tests/battle/out_of_reach_test.gd::test_a_charge_in_plain_sight_hides_nothing`,
`tests/battle/out_of_reach_test.gd::test_kept_from_its_blow_it_comes_back`,
`tests/battle/out_of_reach_test.gd::test_brought_down_by_smack_down_it_comes_back_before_it_crashes`,
`tests/battle/out_of_reach_test.gd::test_sky_drop_hides_both_and_shows_each_before_its_part_of_the_blow`,
`tests/battle/out_of_reach_test.gd::test_its_carrier_fainting_the_one_carried_comes_back_before_it_crashes`,
`tests/battle/out_of_reach_test.gd::test_fainting_hidden_it_is_not_shown_back`,
`tests/battle/out_of_reach_test.gd::test_its_carrier_kept_from_its_blow_both_come_back`,
`tests/battle/out_of_reach_test.gd::test_dragged_out_hidden_it_is_not_shown_back_and_the_next_one_is_seen`,
`tests/battle/out_of_reach_screen_test.gd::test_out_of_reach_its_picture_is_unseen_till_it_is_back_its_bar_kept`,
`tests/battle/out_of_reach_screen_test.gd::test_one_not_shown_changes_no_picture`,
`tests/battle/out_of_reach_screen_test.gd::test_fainting_hidden_it_stays_unseen`,
`tests/battle/sky_drop_test.gd::test_asleep_or_frozen_by_the_turn_s_end_its_carrier_drops_its_target`

## Experience

### BTL-062 A foe knocked out gives its experience to the whole able party: whole shares to who fought, halves to the others

Who fought this turn share theirs. Given once each: after each action,
for the foes it knocked out together; at the end of the turn, once all
its effects are done and before the foes are replaced, for those they
knocked out together.

- **Given** a wild foe giving 1,000 and a party of two, **when** it is
  knocked out, **then** 142 to the one that fought, 71 to the other.
- **Given** a double, **when** one move knocks out both foes, **then**
  their gains one after the other, nothing between; **when** poison
  knocks out both at the end of the turn, **then** their gains after the
  turn's last effect, together.
- **Given** a trainer's foe knocked out at the end of the turn, **then**
  its gains before the trainer sends the next.

Tests: `tests/battle/experience_test.gd::test_a_wild_foe_gives_base_times_level_over_7_to_who_fought_over_14_to_the_others`,
`tests/battle/experience_test.gd::test_those_that_fought_this_turn_share_their_part`,
`tests/battle/experience_test.gd::test_a_foe_gives_once_while_the_battle_goes_on`,
`tests/battle/experience_test.gd::test_a_foe_knocked_out_at_the_end_of_the_turn_gives_before_its_trainer_sends_the_next`,
`tests/battle/double_battle_test.gd::test_foes_knocked_out_by_one_move_give_in_one_run`,
`tests/battle/double_battle_test.gd::test_foes_knocked_out_at_the_end_of_the_turn_give_together_after_its_effects`

Why: the reference's rule (the whole party gains each time), kept by
default; the hard rule below is the other way. The end of the turn gave
each foe's as it fell, between the turn's effects; the reference gives
them together after its last effect, which Studio's experience screen
(SSC-104) shows as one.

### BTL-063 A Lucky Egg, a Pokémon not caught by the player, a fond one and one past its evolving level gain more

× 1.5, × 1.5, × 1.2 and × 1.2, multiplied; the first two say "a boosted"
amount.

- **Given** a traded Pokémon, **when** it gains, **then** half again, said
  boosted.

Tests: `tests/battle/experience_test.gd::test_each_multiplier_the_lucky_egg_and_not_caught_boosted`,
`tests/battle/experience_test.gd::test_the_multipliers_add_up`

### BTL-064 The Exp. Share held halves the others' shares; in the bag, it gives whole to who fought and half to the others

In the bag, one line for those that did not fight.

- **Given** the Exp. Share in the bag, **when** a foe is knocked out,
  **then** the one that fought says its gain, and "The rest of your team
  gained Exp. Points thanks to the Exp. Share!".

Tests: `tests/battle/experience_test.gd::test_without_the_exp_share_in_the_bag_its_holders_halve_the_others_shares`,
`tests/battle/experience_test.gd::test_with_the_exp_share_in_the_bag_whole_to_who_fought_half_to_the_others`,
`tests/battle/experience_test.gd::test_with_the_exp_share_in_the_bag_one_shared_line_for_those_that_did_not_fight`

### BTL-065 Three flags change it: no experience, scaled by the levels, or only those that met the foe

The `battle` config's `no_experience_flag`, `scaled_experience_flag` and
`hard_experience_flag` (Studio's switches 42, 50 and 40). The hard rule
still gives to an Exp. Share's holder, and to all with it in the bag.

- **Given** the hard flag on, **when** a foe is knocked out, **then** only
  those that met it, and the Exp. Share's holder, gain.

Tests: `tests/battle/battle_start_end_test.gd::test_the_experience_rules_from_the_flags_the_bag_and_the_pokemon_config`,
`tests/battle/experience_test.gd::test_nothing_gained_without_experience`,
`tests/battle/experience_test.gd::test_scaled_by_the_levels_over_5_and_10`,
`tests/battle/experience_test.gd::test_hard_only_those_that_met_the_foe_or_hold_the_exp_share`

### BTL-066 Nothing to a fainted Pokémon, an egg, or one at the level limit

One at the level limit still gets its EVs.

- **Given** a level 100 Pokémon in the party, **when** a foe is knocked
  out, **then** no experience, but its EVs.

Tests: `tests/battle/experience_test.gd::test_none_to_the_fainted_eggs_and_those_at_the_level_limit`

### BTL-067 A line for each Pokémon that gained, then each level it reached and its moves

"1 Exp. Point" for one. The experience past a level is kept. The
Pokémon on the field grows with its battler: its new level and stats,
its stages, effects and moves kept.

- **Given** two Pokémon gaining, the first reaching level 6 where it
  learns Growl, **when** the foe is knocked out, **then** its gain, its
  level, Growl learnt, then the second's gain.
- **Given** a Pokémon 3 HP down gaining several levels at once, **then**
  each level event holds its HP at that level, the 3 still lost.

Tests: `tests/battle/experience_test.gd::test_one_line_each_its_experience_then_each_level_reached_its_moves_to_learn`,
`tests/battle/experience_test.gd::test_one_point_said_as_one`,
`tests/battle/experience_test.gd::test_the_level_events_hold_the_stats_before_and_after`,
`tests/battle/experience_test.gd::test_each_level_event_holds_its_hp_at_that_level`

Why: a line each, as the main games before their sixth generation; the
newer one line for the rest only comes with the Exp. Share in the bag.
Chosen by Ludovic, 2026-12-04.

### BTL-068 The EXP gauge fills a point a frame, a whole level in two seconds at most

The foe's bar has none.

- **Given** 72 points to gain at a level of 72, **when** the gauge fills,
  **then** 72 frames; 60 of 6,120 at level 50, 60 frames.

Tests: `tests/battle/battle_screen_test.gd::test_the_experience_gauge_goes_1_point_a_frame_a_whole_gauge_in_2_seconds_at_most`

### BTL-069 A level gained shows its screen over the battle; a fifth move to learn asks which to forget

- **Given** a Pokémon reaching level 6, **when** the level plays, **then**
  "Plainmon grew to Lv. 6!", the level-up screen, then "Plainmon learned
  Growl!".
- **Given** four moves known, **when** a fifth is offered and given up,
  **then** "Plainmon did not learn Bite." and its moves are unchanged.

Tests: `tests/battle/battle_screen_test.gd::test_won_its_experience_said_the_level_shown_its_move_learnt_over_the_battle`,
`tests/battle/battle_screen_test.gd::test_a_move_to_learn_with_four_known_given_up_over_the_battle`

### BTL-350 A generation shares a foe's experience its own way

The `rules` config's `experience_sharing` (FND-060). Up to the fifth, those
that met the foe split it, half of it going to the Exp. Share's holders, one
at the level limit still taking its part. In the sixth and seventh, each that
met it gains it whole, and the others half with the Exp. Share in the bag.
From the eighth, the others always do. The EVs go to those that gain. The
strict sharing's flag (BTL-065), on, wins over it.

- **Given** generation 5, a Pokémon that fought and one holding the Exp.
  Share, **when** the foe is knocked out, **then** half each.
- **Given** generation 8 and no Exp. Share, **when** it is, **then** whole to
  the one that fought, half to the others, said in one line that names no
  Exp. Share.

Tests: `tests/battle/generation_experience_test.gd::test_split_among_those_that_met_the_foe_half_to_the_exp_share_s_holders`,
`tests/battle/generation_experience_test.gd::test_split_one_at_the_level_limit_takes_its_part`,
`tests/battle/generation_experience_test.gd::test_whole_to_each_that_met_it_half_to_the_others_with_the_exp_share_in_the_bag`,
`tests/battle/generation_experience_test.gd::test_half_to_the_others_with_no_item_told_in_one_line`,
`tests/battle/generation_experience_test.gd::test_the_evs_go_to_those_that_gain`,
`tests/battle/generation_experience_test.gd::test_the_strict_sharing_s_flag_wins_over_the_generation`

### BTL-351 A generation sets the experience's formula and what multiplies it

Scaled by the levels in the fifth and from the seventh, and under the scaled
flag (BTL-065) in any. A trainer's Pokémon gives half more up to the sixth; a
fond one and one past its evolving level gain more from the sixth.

- **Given** generation 7, **when** a trainer's Pokémon is knocked out,
  **then** as much as a wild one gives.

Tests: `tests/battle/generation_experience_test.gd::test_the_scaled_formula_by_generation_the_flag_turning_it_on_too`,
`tests/battle/generation_experience_test.gd::test_scaled_each_sharing_divides_by_5`,
`tests/battle/generation_experience_test.gd::test_a_trainer_s_foe_gives_half_more_up_to_the_sixth`,
`tests/battle/generation_experience_test.gd::test_a_fond_one_and_one_late_to_evolve_gain_more_from_the_sixth`

### BTL-352 A Pokémon caught gives its experience and EVs from the sixth generation

- **Given** generation 5, **when** a Pokémon is caught, **then** nothing is
  gained; with none said, or from the sixth, it gives as one knocked out.

Tests: `tests/battle/generation_experience_test.gd::test_one_caught_gives_from_the_sixth_only`

### BTL-383 A game changes who gains what with the `battle_experience` hook

A filter hook on the shares of each foe knocked out or caught:
`[receiver, amount, boosted]` each, then the battle and the foe. The words,
the levels and the moves learnt follow what it returns; the EVs stay the
engine's. Not run when the battle gives no experience (BTL-065).

- **Given** a handler giving 50 to the first alone, **when** a foe is
  knocked out, by a move or by its poison at the end of the turn, or
  caught, **then** the first gains 50, told in one line, and the others
  nothing.

Tests: `tests/battle/experience_test.gd::test_the_battle_experience_hook_changes_who_gains_what_and_its_words`,
`tests/battle/experience_test.gd::test_the_battle_experience_hook_is_asked_for_one_knocked_out_by_its_poison`,
`tests/battle/experience_test.gd::test_the_battle_experience_hook_is_not_asked_without_experience`,
`tests/battle/generation_experience_test.gd::test_the_battle_experience_hook_is_asked_for_one_caught`

Why: a game had to turn the engine's experience off and write its levels,
its words and its moves learnt again, and nothing told it of a capture.
Chosen 2026-12-29.

### BTL-070 EVs: the foe's, doubled by a Macho Brace and Pokérus, plus a power item's bonus

Capped at 252 a stat and 510 in all, stat after stat.

- **Given** a Pokémon at 509 EVs, **when** a foe giving 2 attack and 1
  speed is knocked out, **then** 1 attack and no speed.

Tests: `tests/battle/experience_test.gd::test_evs_doubled_by_the_macho_brace_and_the_pokerus_a_power_item_s_bonus_added`,
`tests/battle/experience_test.gd::test_evs_capped_each_stat_and_the_total_stat_after_stat`

### BTL-071 Friendship: 5, 4 or 3 a level, more in a Luxury Ball or with a Soothe Bell; 1 lost on fainting, 5 or 10 against a foe 30 levels higher

The held item's factor first (`friendship_items`: the Soothe Bell's 1.5),
rounded down; then, if any is gained, the ball's bonus
(`friendship_balls`: the Luxury Ball's +1). A foe that faints loses none.

Why: the Luxury Ball adds 1 (Bulbapedia, Poképédia); the reference
doubles. The bell before the ball is the third generation's order.

- **Given** a Pokémon at 150 friendship in a Luxury Ball with a Soothe
  Bell, **when** it gains a level, **then** 157 (4 × 1.5, then 1); at 50
  in a Luxury Ball, 56; nothing gained, the ball adds nothing.
- **Given** a level 5 Pokémon at 100, **when** a level 35 foe knocks it
  out, **then** 95.

Tests: `tests/battle/experience_test.gd::test_friendship_per_level_5_4_3_one_more_in_a_luxury_ball_half_more_with_a_soothe_bell`,
`tests/battle/experience_test.gd::test_fainting_takes_1_friendship_5_or_10_against_a_foe_30_levels_higher`,
`tests/battle/experience_test.gd::test_a_foe_fainting_loses_no_friendship`

## Doubles

### BTL-081 A wild encounter that brings another starts a double: both foes slide in together, then the player's first two able

One line for each pair: "A wild Rattata and Pidgey appeared!", "Go!
Pikachu and Eevee!". With only one able, it fights both alone, its other
place empty. A group of three starts a triple (BTL-132).

- **Given** an encounter of Flamon with Birdmon, **when** its battle
  starts, **then** both foes slide in at once, then Plainmon and Aquamon
  come out, each where the reference puts it.
- **Given** a party with one Pokémon able, **when** a double starts,
  **then** it comes alone.

Tests: `tests/battle/double_screen_test.gd::test_a_wild_double_from_an_encounter_with_others_its_first_two_both_seen`,
`tests/battle/double_screen_test.gd::test_both_wild_foes_slide_in_together_each_place_the_reference_s`,
`tests/battle/double_battle_test.gd::test_a_wild_double_starts_with_both_foes_then_both_of_the_player_s_in_one_line_each`,
`tests/battle/double_battle_test.gd::test_with_one_able_the_player_fights_both_alone_its_other_place_empty`

### BTL-082 Each of the player's Pokémon chooses in turn; Cancel on the menu takes back the one before's

The turn waits for both. While one chooses, "What will {pokemon} do?"
is said beside the menu, with its name. An item taken back goes back
to the bag.

- **Given** a double, **when** Plainmon chose and Aquamon's menu is
  cancelled, **then** Plainmon chooses again, then Aquamon, then the turn,
  "What will Plainmon do?" and "What will Aquamon do?" said by turns.
- **Given** a Potion chosen by the first, **when** it is taken back,
  **then** the bag has it again.
- **Given** an X Attack from the bag for each, **when** the turn plays,
  **then** each one's attack rose, the second's menu shown after the
  first's item.

Tests: `tests/battle/double_screen_test.gd::test_each_chooses_in_turn_cancel_takes_back_the_one_before_s`,
`tests/battle/double_screen_test.gd::test_an_item_from_the_bag_is_the_choosing_one_s_then_the_other_s_menu`,
`tests/battle/double_battle_test.gd::test_each_of_the_player_s_chooses_in_turn_and_the_turn_waits_for_both`,
`tests/battle/double_battle_test.gd::test_the_last_choice_is_taken_back_an_item_back_in_the_bag`

### BTL-144 Each of the player's Pokémon finds the cursor on the move it chose last

As the reference's: the cursor of the moves is each Pokémon's own, on
the move it chose last, the first at its first choice.

- **Given** a double where Plainmon chose its second move, **when**
  Aquamon's moves show, **then** the cursor is on Aquamon's first; the
  next turn, on Plainmon's second, then on Aquamon's first.

Tests: `tests/battle/double_screen_test.gd::test_each_pokemon_s_moves_show_the_cursor_on_the_move_it_chose_last`

### BTL-230 The Pokémon choosing bounces, its bar the other way, while its menu, its moves or its target show

As the reference's, in both looks (`battle_screen_bounce.gd`): its
picture stands 0, 1, 2, 3, 4, 5, 5, 4, 3, 2, 1, 0 pixels down, a step
each tenth of a second, round and round on the screen's clock; its bar
as far up. It goes on from the menu through the moves, starts again from
its first step for a target asked and on the menu again; leaving for the
bag, the party screen, a run or once its move is chosen, both are back
at their place; a picture something else moves meanwhile (the screen
playing) is let go, left where it is put. Studio's bar bounces only once in: its slide moves it
alone, as the reference's, whose bar's own move comes after.

- **Given** the menu, **when** 0.05 s then 0.1 s a tick go by, **then**
  the picture stands 0, 1, … 5, 5, … 1, 0, then 0 again, down, the bar
  as far up.
- **Given** FIGHT, **then** it goes on through the moves; Cancel: both at
  their place, then from the first step again.
- **Given** POKÉMON, **then** both at their place while the party screen
  shows.
- **Given** the picture moved to (10, 10) on the menu, **then** it stays
  there, bouncing or stopped.
- **Given** a double, **when** Plainmon's Pound asks its target, **then**
  it bounces from its first step again; Cancel, the moves again from the
  first step; the target chosen, it is at its place as Aquamon chooses.
- **Given** Studio's look, **when** 0.55 s went by on the menu, **then**
  the picture is 5 pixels below its place, its bar 5 above; its bar shown
  again with Y, its slide moves it alone until it is in.

Tests: `tests/battle/choosing_screen_test.gd::test_the_step_is_one_a_tenth_of_a_second_the_last_held_round_and_round`,
`tests/battle/choosing_screen_test.gd::test_the_pokemon_choosing_bounces_down_its_bar_up_through_its_menu_and_moves`,
`tests/battle/choosing_screen_test.gd::test_in_a_double_it_starts_again_for_the_target_and_stops_once_it_is_chosen`,
`tests/battle/choosing_screen_test.gd::test_a_picture_something_else_moves_is_let_go_left_where_it_is_put`,
`tests/battle/choosing_screen_test.gd::test_studio_s_picture_bounces_down_its_bar_up`,
`tests/studio/battle_motion_look_test.gd::test_y_the_player_s_bar_slides_up_from_the_bottom_and_back_from_where_it_is`

### BTL-231 A move the game's data lacks asks no target, the choice taken

A Pokémon may know a move the game's moves do not have (data changed
under a save). Chosen, no target is asked (the foe in front); the logic
takes the choice and the turn plays, that move doing nothing.

- **Given** Plainmon's first move `mystery`, unknown, **when** FIGHT
  then it is chosen, **then** "The wild Flamon used Splash!", "But
  nothing happened!", and the menu again.

Tests: `tests/battle/choosing_screen_test.gd::test_a_move_the_data_lacks_asks_no_target_and_the_choice_goes_on`

### BTL-083 A move that may hit more than one asks its target in the box; those out of its reach are dimmed

The foes on top, the player's side below, each as it stands; the cursor
starts on the first it may hit, and a place out of reach gives the
buzzer; a place where none stands is empty. A move that reaches one only,
or several at once, asks nothing.

Why: Chosen by Ludovic, 2026-12-10.

- **Given** Pound (any Pokémon next to its user), **when** Plainmon
  chooses it, **then** both foes and its partner may be chosen, Plainmon
  itself dimmed.
- **Given** each kind of target, **when** asked who it may aim at,
  **then** the foes for a move on a foe, the partner for a move on an
  ally, the user or its partner for one on either, none for a move on
  several.

Tests: `tests/battle/double_screen_test.gd::test_the_targets_in_the_box_those_out_of_reach_dimmed_the_buzzer`,
`tests/battle/double_screen_test.gd::test_a_fainted_foe_leaves_its_place_empty_in_the_targets`,
`tests/battle/double_battle_test.gd::test_who_may_be_aimed_at_by_each_kind_of_move`,
`tests/battle/double_battle_test.gd::test_each_kind_reaches_its_targets`,
`tests/battle/double_battle_test.gd::test_a_random_foe_is_drawn_between_the_two`

### BTL-146 The pointer chooses and clicks the menu, the moves and the targets; the wheel and right button are keys

Every look the same (CTL-029, CTL-030). The pointer moving over a place
puts the cursor there with its sound; a click confirms it, as the confirm
key. Only the places of the phase shown, the box shown; a move the
Pokémon does not know, a place past the grid or one out of reach takes
nothing, a click on a target out of reach the buzzer. The right button is
cancel, the wheel up and down.

- **Given** a double, **when** the pointer goes over BAG, the wheel down
  and up, a click on FIGHT, on Pound, over Plainmon itself and a click on
  it, the right button, Pound again and a click on Birdmon, **then** three
  cursor sounds, the buzzer, the moves again and Birdmon aimed at.
- **Given** the menu, **when** the pointer goes over a move, the place
  shown or past the end, **then** nothing; over POKéMON, the cursor there.

Tests: `tests/battle/double_screen_test.gd::test_the_pointer_chooses_and_clicks_the_menu_the_moves_and_the_targets`,
`tests/battle/battle_pointer_test.gd::test_the_menu_takes_the_pointer_only_shown_in_its_phase`,
`tests/battle/battle_pointer_test.gd::test_the_moves_and_the_targets_take_the_pointer_their_cursors_shown`,
`tests/battle/battle_pointer_test.gd::test_a_triple_s_targets_are_wired_in_the_grid_s_order`

### BTL-084 A foe aimed at that fell leaves the move to the other foe; a partner that fell leaves it with none

- **Given** a move on the first foe, **when** it fainted before the move,
  **then** the second is hit.
- **Given** a move on the partner, **when** the partner fainted, **then**
  the move does nothing.

Tests: `tests/battle/double_battle_test.gd::test_a_move_on_one_hits_the_foe_aimed_at_and_another_of_its_side_once_it_fell`,
`tests/battle/double_battle_test.gd::test_an_ally_aimed_at_and_fallen_leaves_the_move_with_no_target`

### BTL-145 A move on every Pokémon reaches its user too, last

As the reference's targets: a move on every Pokémon (`all_pokemon`:
Perish Song, Haze, Wonder Room, the weathers and terrains…) reaches the
foes, then the allies, then its user; a move on any other one never its
user. Its user is spared what keeps the move off another: its ability
(Soundproof), a protection, Crafty Shield, Magic Coat; the move never
misses it. The moves on the field whatever their targets (the weathers,
the terrains, Gravity, Trick Room, Fairy Lock…) and Haze, which takes
every Pokémon on the field itself, are the same either way.

- **Given** a double, **when** a move on every Pokémon is used, **then**
  it reaches both foes, the ally, then its user; a move on any other one
  aimed at a foe, that foe.
- **Given** a triple, **when** a move on every Pokémon is used from an
  end, **then** the three foes, both allies, then its user.
- **Given** Perish Song in a double, **when** used, **then** its user,
  its ally and both foes hear it, a Soundproof user too.
- **Given** Wonder Room, **when** used, **then** its user's Defense and
  Sp. Def are swapped with the others'.

Tests: `tests/battle/double_battle_test.gd::test_each_kind_reaches_its_targets`,
`tests/battle/triple_battle_test.gd::test_a_move_on_several_reaches_those_next_to_its_user_or_all`,
`tests/battle/perish_song_test.gd::test_in_a_double_its_user_its_ally_and_both_foes_hear_it`,
`tests/battle/perish_song_test.gd::test_a_soundproof_foe_is_spared_a_soundproof_user_not`,
`tests/battle/field_rooms_test.gd::test_wonder_room_swaps_the_defences_of_those_on_the_field`

### BTL-085 A move that hits several deals three quarters to each

The share is the `battle` config's `spread_factor`.

- **Given** Surf against two foes, **when** it hits, **then** each takes
  three quarters of what it would alone; against one left, the whole.

Tests: `tests/battle/double_battle_test.gd::test_a_move_on_several_deals_three_quarters_to_each_whole_on_one`

Why: the reference cuts the damage when the target's side has more than
one standing, even if the move hits only one; here when it hits more than
one.

### BTL-086 A switch to the one the other already chose, or to one on the field, is refused

"Eevee has already been selected."; the party screen refuses each of
the player's on the field.

- **Given** the first chose to switch to Aquamon, **when** the second
  chooses Aquamon, **then** refused, said.
- **Given** Aquamon on the field, **when** the first chooses it on the
  party screen, **then** "Aquamon is already in battle!".

Tests: `tests/battle/double_battle_test.gd::test_a_switch_to_the_one_the_other_chose_is_refused`,
`tests/battle/double_screen_test.gd::test_the_party_refuses_each_one_on_the_field`

### BTL-087 A Pokémon that fainted is replaced in its own place at the end of the turn; with none left, the place stays empty

A trainer's next comes where its fallen one stood. No switch is offered
before a trainer sends its next. A Revive on one whose place stayed empty
puts it back there, as the reference's: it comes out, and chooses from
the next turn.

- **Given** the player's second fainted, **when** the turn ends, **then**
  the party screen asks for its place; with no other able, it stays
  empty and the battle goes on.

Tests: `tests/battle/double_battle_test.gd::test_a_fainted_one_is_replaced_in_its_place_none_left_the_place_stays_empty`,
`tests/battle/double_battle_test.gd::test_a_trainer_s_next_comes_in_the_place_of_the_one_that_fell`,
`tests/battle/move_mechanics_test.gd::test_a_revive_puts_a_fainted_one_back_on_its_empty_place`

Why: The reference's kept for a Revive: Bulbapedia's and Poképédia's
Revive say nothing of a place left empty.

### BTL-088 Running away in a double is tried at once, by speed against the foe in front; failed, the Pokémon not chosen yet do nothing

- **Given** the first chose a move and the second fails to run, **when**
  the turn plays, **then** the first's move is used and the second does
  nothing.
- **Given** the player's second, slow, before a fast foe, and a slow foe
  before the first, **when** the second runs, **then** it fails.

Tests: `tests/battle/double_battle_test.gd::test_a_failed_escape_keeps_the_first_s_choice_the_second_does_nothing`,
`tests/battle/double_battle_test.gd::test_running_away_weighs_the_foe_in_front`

### BTL-089 A wild foe aims at either of the player's Pokémon

- **Given** a wild double played with twenty seeds, **when** its foes
  choose, **then** each of the player's two is aimed at.

Tests: `tests/battle/double_battle_test.gd::test_a_wild_foe_aims_at_either_of_the_player_s`

### BTL-090 In a double, each of the player's Pokémon on the field gains from each foe that fell

- **Given** Surf knocking out both foes, **when** the turn ends, **then**
  each of the player's two gains twice, once for each foe.

Tests: `tests/battle/double_battle_test.gd::test_both_of_the_player_s_gain_from_each_foe_that_fell`

### BTL-091 In a double, the bars stand where the reference's do; the player's lie under the box, seen between messages and at Y

The foes' bars side by side at the top, the player's side by side at the
bottom, where the box stands; each place's banner where the reference
puts it. The box goes once a message is said and comes back for the next
one or for the player's choice. On the menu, the `battle` config's
`bars_action` (the reference's Y) hides the box to show the player's
bars; Y, Confirm or Cancel brings it back. A single battle keeps its box
between messages.

Why: Chosen by Ludovic, 2026-12-10.

- **Given** a double, **when** "Go! Plainmon and Aquamon!" is said,
  **then** the box went after the words before, both of the player's bars
  seen within its place; while a message is written, its box shows.
- **Given** Tackle with no PP left, **when** it is chosen at a foe,
  **then** the refusal is said and the moves come back in their box.
- **Given** the menu, **when** Y, another key, Cancel, Y, Y, Y, Confirm
  are pressed, **then** the box is hidden, hidden, shown, hidden, shown,
  hidden, shown, and nothing is chosen.
- **Given** a single battle, **when** it is played, **then** its box
  shows at every message.

Tests: `tests/battle/double_screen_test.gd::test_the_player_s_bars_lie_under_the_box_seen_between_messages_and_at_y`,
`tests/battle/double_screen_test.gd::test_a_single_battle_keeps_its_box_between_messages`,
`tests/battle/double_screen_test.gd::test_a_move_refused_between_two_shows_the_moves_again_in_their_box`

### BTL-092 The bars show as the reference's: the foes' while choosing, none during a move's animation nor after the move, one back with its HP

In a single battle and a double. While the player chooses, the foes' bars
show and the player's hide; on the menu, the `battle` config's
`bars_action` (Y) hides the box and shows the player's, and back. Once a
move went through (it reached a target), every bar goes; a bar comes back
when its Pokémon's HP changes or when it comes in. Its experience growing
shows it too, as the engine fills the gauge on the bar (the reference
shows it on a screen of its own).

Why: As the reference shows it. A move's animation takes every bar away
while it plays and brings back those of its user and targets (BTL-224).
The screen plays a turn once the logic is done with it: a bar reads the
HP its event gives, not the Pokémon's HP at the turn's end.

- **Given** a wild battle, **when** the player chooses, **then** the
  foe's bar shows, the player's not; Y shows the player's and hides the
  box, Y again the other way.
- **Given** the foe's Splash gone through, **when** Plainmon's move
  starts, **then** no bar; its Water Gun hitting, **then** the foe's bar.
- **Given** the foe fallen, **when** the experience grows, **then** the
  player's bar shows; a level gained, at its HP then (the `level`
  event's), even if hit later in the turn.
- **Given** Tackle missing, **when** it ends, **then** the bars stay;
  Swords Dance gone through takes them away.

Tests: `tests/battle/battle_bars_test.gd::test_the_foe_s_bar_while_choosing_all_gone_after_a_move_one_back_with_its_hp`,
`tests/battle/battle_bars_test.gd::test_a_level_gained_shows_its_hp_then_not_as_it_is_once_the_turn_is_over`,
`tests/battle/battle_test.gd::test_a_fainted_foe_is_replaced_by_its_next_at_the_end_of_turn`,
`tests/battle/battle_test.gd::test_a_missed_move_is_avoided`

## Move animations

### BTL-220 A move's animation comes after its accuracy and before its damage; a move that reached none has none

The move's procedure writes an `animation` event, its user, its move and
its targets, after the accuracy and what follows it (feature 47), as the
reference's. The logic is the same with or without a screen.

- **Given** Tackle on a wild Flamon, **when** it goes through, **then**
  its animation comes after "used Tackle!" and before the Flamon's HP.
- **Given** Tackle on a Ghost, **when** used, **then** no animation.

Tests: `tests/battle/move_animation_event_test.gd::test_a_move_s_animation_comes_after_its_words_and_before_its_damage`,
`tests/battle/move_animation_event_test.gd::test_a_move_that_reaches_none_has_no_animation`

### BTL-221 A move striking several times plays its animation again before each blow after the first

Multi-hit and two-hit moves, Triple Kick and Beat Up, as the reference's.

- **Given** Double Slap striking three times, **when** used, **then**
  three animations, each before its blow.
- **Given** Triple Kick, and Beat Up with three standing, **when** used,
  **then** three animations each.

Tests: `tests/battle/move_animation_event_test.gd::test_each_blow_after_the_first_plays_it_again`,
`tests/battle/move_animation_event_test.gd::test_triple_kick_and_beat_up_play_it_before_each_blow`

### BTL-222 A status move with nothing left to apply plays no animation; a move on the field plays it once it works

As the reference's: a status move with statuses or stages plays it only
if one of them could apply to one of its targets; one with neither (a
protection, Splash) always does. The moves on the field and on a side
play it once nothing makes them fail; a calling move (Metronome) plays its
own before the one it calls.

- **Given** Growl, **when** used on a foe whose Attack can fall, **then**
  its animation; at −6, none.
- **Given** Splash, **when** used, **then** its animation.
- **Given** Rain Dance, **when** used, **then** its animation; again with
  the rain on, none.
- **Given** Thunder Wave on a burnt foe, **when** used, **then** none; on
  a foe with no status, its animation.
- **Given** Protect, **when** used, **then** its animation on its user.
- **Given** Trick Room, **when** brought, then taken away, **then** its
  animation each time; Fairy Lock too.
- **Given** Metronome, **when** used, **then** its own animation first.

Tests: `tests/battle/move_animation_event_test.gd::test_a_status_move_with_nothing_left_to_apply_has_none`,
`tests/battle/move_animation_event_test.gd::test_a_status_move_with_neither_status_nor_stage_plays_it`,
`tests/battle/move_animation_event_test.gd::test_a_weather_move_plays_it_unless_its_weather_is_on`,
`tests/battle/move_animation_event_test.gd::test_a_side_s_guard_plays_it_only_once_it_works`,
`tests/battle/move_animation_event_test.gd::test_a_status_given_plays_it_unless_the_target_has_one`,
`tests/battle/move_animation_event_test.gd::test_a_room_brought_or_taken_away_plays_it_and_a_lock_too`,
`tests/battle/move_animation_event_test.gd::test_a_calling_move_plays_its_own_then_the_called_one_s`

### BTL-223 A two-turn move's first turn writes its `charge` animation, Sky Drop's lifting too

The reference plays none on the first turn; the engine writes the part
`charge`, which plays only if the table names a `charge` for the move.

- **Given** Skull Bash, **when** its first turn, **then** a `charge`
  animation; its second turn, its animation.
- **Given** Sky Drop, **when** it lifts the foe, **then** a `charge`
  animation on the one lifted.

Tests: `tests/battle/move_animation_event_test.gd::test_a_two_turn_move_charges_then_strikes`,
`tests/battle/move_animation_event_test.gd::test_sky_drop_lifting_plays_its_charge_on_the_one_lifted`

### BTL-381 A move whose blow comes later plays its animation with its blow

Bide's two turns storing, and Future Sight or Doom Desire as foreseen,
write the part `charge`; their animation comes as the energy is unleashed,
and as the attack falls, before its damage.

- **Given** Bide used while hit by Tackle, **then** `charge` on its first
  two turns, its animation on the third.
- **Given** Future Sight, **when** used, **then** `charge`; used again,
  "But it failed!" and none; **when** it falls, **then** its animation
  before the foe's HP.

Tests: `tests/battle/move_animation_event_test.gd::test_bide_plays_it_only_as_it_is_unleashed`,
`tests/battle/move_animation_event_test.gd::test_a_foreseen_attack_plays_it_as_it_falls`

### BTL-382 A move that does nothing but fail plays no animation

- **Given** Octolock, **when** used on a foe, **then** its animation;
  again on that foe, "But it failed!" and no animation.

Tests: `tests/battle/move_animation_event_test.gd::test_a_move_that_only_fails_has_none`

### BTL-224 The screen plays the file the `battle_animations` table names for the move, the bars gone; nothing named, nothing and no wait

The table names, by move, a file of the `graphics` folder's
`animations/`: a sheet (`.png`), a `WgBattleAnimation` (`.tres`) or a
scene (`.tscn`). The user's part plays on the user, then the target's on
each target at once, on the screen's clock; its `sound` plays as it
starts. Every bar goes during it; the bars of its user and targets come
back after it. A missing file plays nothing and is reported once. There
is no option to turn the animations off.

- **Given** a sheet of four cells named as Tackle's target, **when** the
  player's Tackle goes through, **then** its cells play centred on the
  foe's picture, no bar showing, its sound before the hit's.
- **Given** a sheet named as Tackle's user and another as its target,
  **when** it goes through, **then** the first on Plainmon, then the
  second on the foe; Plainmon's bar back once it ended.
- **Given** a spread move in a double, **when** it goes through, **then**
  its user's part once, then its target's on both foes at once; its
  screen cells, sounds and screen flashes once.
- **Given** a table naming only Ember and no default (BTL-240), **when**
  Tackle goes through, **then** nothing plays, and the battle takes as
  long as with no table.
- **Given** Tackle's file missing, **when** it goes through, **then**
  nothing plays and its path is reported.

Tests: `tests/battle/move_animation_screen_test.gd::test_a_sheet_named_for_a_move_plays_on_its_target_the_bars_gone`,
`tests/battle/move_animation_screen_test.gd::test_a_sheet_named_for_the_user_plays_on_the_user_first`,
`tests/battle/move_animation_screen_test.gd::test_the_user_s_bar_comes_back_once_its_animation_ends`,
`tests/battle/move_animation_screen_test.gd::test_a_spread_move_plays_its_user_s_part_once_and_its_target_s_on_each_foe`,
`tests/battle/move_animation_screen_test.gd::test_a_spread_move_draws_its_screen_cells_sounds_and_flashes_once`,
`tests/battle/move_animation_screen_test.gd::test_a_move_the_table_does_not_name_plays_nothing_and_waits_for_nothing`,
`tests/battle/move_animation_screen_test.gd::test_a_missing_file_plays_nothing_and_is_reported`

### BTL-240 A move the table does not name plays the default of its type and category, else of its category; none set, nothing

The `battle_animations` config's `defaults` holds rows as `moves` does
(`user`, `target`, `charge`, `sound`), by `<type>_<category>`
(`fire_special`), else by `<category>` alone (`physical`, `special`,
`status`): the move's own, as its data gives them. The first row found is
read whole. A move `moves` names never plays a default, its row read
whole too: an empty row (`{}`) keeps it silent. No default set: nothing,
as before (BTL-224).

Why: the reference has a table by category and type and registers nothing
in it; it plays one hit for every move its table leaves out, a status one
too. Here a status move plays only a default made for `status`, never a
hit. Chosen 2026-12-22.

- **Given** defaults for `fire_special`, `special` and `physical`, **when**
  a move with no row plays, **then** a special Fire one plays the first, a
  special Water one the second, a physical Fire one the third, a status
  Fire one nothing.
- **Given** a move whose row names only its user's part, or an empty row,
  **then** no default fills its target's.
- **Given** a default for `physical` with a sound, **when** Growl, then
  Tackle, neither named, go through, **then** Growl plays nothing, Tackle
  the default on the foe, its sound once.
- **Given** a default that is not an object, an unknown key, a name ending
  with no category, **when** the table loads, **then** each is reported,
  the first left out.

Tests: `tests/battle/battle_animation_test.gd::test_a_move_with_no_row_plays_its_type_and_category_s_default_else_its_category_s`,
`tests/battle/battle_animation_test.gd::test_the_defaults_report_a_row_not_an_object_an_unknown_key_and_no_category`,
`tests/battle/move_animation_screen_test.gd::test_a_move_with_no_row_plays_its_category_s_default_a_status_one_none`

### BTL-225 A full form moves the pictures and puts them back, turns its hue, plays its timings; a scene plays too

As the reference's RPG Maker animations: a cell standing for the user's
or the target's picture moves, zooms and fades it; a screen cell stands
at (160, 136), turned through (160, 110) for a foe's move; a screen
cell moving a picture on a single target, not turned, puts its foot at
(160, 160) and its offset; turned, or on several targets, it moves each picture from where
it stands as that point moves from its first; the sheet's colours turn
by its hue; a timing plays a sound or flashes at its frame.
A scene's `AnimationPlayer` plays on the same clock and moves the
pictures through its own fields.

Why: the reference's point on a single foe gives its generic hit's move
of 14 pixels and its shake of 8. Turned, the reference puts the picture
at 320 − x, 220 − y, a formula made for its old 640 × 480 screen: the
player's Pokémon, at rest at (78, 184), jumps to (92, 96), 88 pixels up.
On several targets, it brings them all to the same point, one over the
other. A screen cell turned, the reference lifts it by 24 again after
turning it (220 − y): a foe's move on the player's Pokémon plays 48
pixels over its picture. All three are visible faults of the reference,
not kept.

- **Given** a full form whose cells move the target's picture by 10 and
  zoom it, **when** it plays, **then** the picture moved and zoomed, and
  back after it; its screen cell on its point, its two sounds in order.
- **Given** a scene moving the target's picture by 5 and sounding,
  **when** it plays, **then** the picture moved, then back, its sound
  played.
- **Given** a screen cell at (10, 4), **when** a foe's move plays it,
  **then** it stands at (150, 80).
- **Given** a foe's Quick Attack whose cells turn (`TURN_CELLS`), **when**
  it plays, **then** each offset and cell turned, on the top of the
  player's picture, its own picture moved the other way; mirrored
  (`MIRROR`), mirrored; never turned (`NEVER`), as drawn.
- **Given** a screen cell putting the target's picture at (70, −36)
  then (78, −35), **when** the player's Tackle plays it, **then** the
  foe's foot at (230, 124) then (238, 125), back after it; a foe's Quick
  Attack, the player's where it stands then 8 and 1 the other way; a
  spread move, each foe where it stands then shaken by 8 and 1.
- **Given** timings flashing the screen and the target's picture and
  hiding the user's, and cells added and subtracted, **when** it plays,
  **then** each shows, and all are gone at its end.

Tests: `tests/battle/move_animation_screen_test.gd::test_a_full_form_moves_the_target_s_picture_then_puts_it_back`,
`tests/battle/move_animation_screen_test.gd::test_a_scene_plays_moving_the_target_s_picture_and_sounding`,
`tests/battle/move_animation_screen_test.gd::test_a_screen_cell_turns_through_its_point_for_a_foe`,
`tests/battle/move_animation_screen_test.gd::test_a_foe_s_animation_is_turned_on_its_target_with_its_cells`,
`tests/battle/move_animation_screen_test.gd::test_a_mirrored_animation_mirrors_its_cells_for_a_foe`,
`tests/battle/move_animation_screen_test.gd::test_an_animation_never_turned_plays_as_drawn_for_a_foe`,
`tests/battle/move_animation_screen_test.gd::test_its_timings_flash_the_screen_and_the_picture_hide_it_and_its_cells_blend`,
`tests/battle/move_animation_screen_test.gd::test_a_screen_picture_cell_puts_a_lone_target_s_foot_at_its_point`,
`tests/battle/move_animation_screen_test.gd::test_a_screen_picture_cell_turned_moves_the_picture_from_where_it_stands`,
`tests/battle/move_animation_screen_test.gd::test_a_screen_picture_cell_on_several_targets_moves_each_from_where_it_stands`

### BTL-226 A sheet plays each of its cells up to its last one drawn; the table reports what it does not know

A sheet's cells are drawn at half their size, as the reference draws its
animations' cells at their usual zoom: a sheet dropped in plays as the
same sheet imported.

- **Given** a sheet of ten cells, seven drawn, **when** read, **then**
  seven frames at 20 a second, each at zoom 0.5; an empty cell between two drawn ones is
  kept; an empty sheet plays its first cell.
- **Given** a sheet 7 cells wide set to 5 across, **then** its sixth cell
  is the first of its second row.
- **Given** a row that is not an object and a row with an unknown key,
  **when** the table loads, **then** both are reported and the first left
  out.

Tests: `tests/battle/battle_animation_test.gd::test_a_sheet_plays_each_cell_up_to_its_last_one_drawn`,
`tests/battle/battle_animation_test.gd::test_a_sheet_keeps_an_empty_cell_before_a_drawn_one`,
`tests/battle/battle_animation_test.gd::test_an_empty_sheet_plays_its_first_cell_and_none_without_a_sheet`,
`tests/battle/battle_animation_test.gd::test_a_cell_s_region_goes_left_to_right_then_down`,
`tests/battle/battle_animation_test.gd::test_a_sheet_of_set_columns_goes_down_after_them_whatever_its_width`,
`tests/battle/battle_animation_test.gd::test_the_table_reports_a_row_not_an_object_and_an_unknown_key`

### BTL-232 A status plays its animation as it is given and as it is felt each turn

An `animation` event naming the `statuses` table and the status, on its
Pokémon, as the reference's: once given (Rest's sleep, confusion and
love too), before its words; poison, bad poison and a burn between their
words and their damage at the turn's end; paralysis only when it stops
its holder, sleep and freeze while they last, confusion each turn but its
last, before their words. None behind a doll (Substitute), none for a
Pokémon out of reach.

- **Given** Thunder Wave on a foe, **when** it works, **then** the
  animation after the `status` event, before its words; on a burnt foe,
  none.
- **Given** confusion lasting two turns, **when** given, **then** the
  animation before "became confused"; the next turn, before "is
  confused"; the last, none.
- **Given** poison, bad poison and a burn, **when** the turn ends,
  **then** the animation right after their words, the damage after it.
- **Given** paralysis that does not stop its holder, **then** none; that
  stops it, right before "is paralyzed".
- **Given** sleep and freeze, **when** their holder tries to act,
  **then** the animation before their words; waking or thawing, none.
- **Given** Attract, **when** its target falls in love, **then** the
  animation before its words; Rest, between its `status` event and its
  words.
- **Given** a Pokémon behind a doll, **when** poisoned, **then** none;
  its stat raised, the stat's. Out of reach, neither.

Tests: `tests/battle/table_animation_event_test.gd::test_a_status_given_plays_its_row_after_its_event_and_before_its_words`,
`tests/battle/table_animation_event_test.gd::test_a_status_refused_plays_nothing`,
`tests/battle/table_animation_event_test.gd::test_confusion_plays_as_given_and_each_turn_but_its_last`,
`tests/battle/table_animation_event_test.gd::test_poison_and_burn_play_between_their_words_and_their_damage`,
`tests/battle/table_animation_event_test.gd::test_paralysis_plays_only_once_it_stops_its_holder`,
`tests/battle/table_animation_event_test.gd::test_sleep_plays_while_it_lasts_and_not_once_it_wakes`,
`tests/battle/table_animation_event_test.gd::test_freeze_plays_while_it_lasts_and_not_once_it_thaws`,
`tests/battle/table_animation_event_test.gd::test_attract_plays_as_it_falls_in_love`,
`tests/battle/rest_test.gd::test_its_user_falls_asleep_its_status_replaced_then_all_its_hp_back`,
`tests/battle/table_animation_event_test.gd::test_a_doll_hides_a_status_s_row_but_not_a_stat_s`,
`tests/battle/table_animation_event_test.gd::test_a_pokemon_out_of_reach_plays_none`

### BTL-233 A stat changed plays `rise` or `fall` once, whatever its stages

An `animation` event of the `stats` table on its Pokémon, right after
the `stat` event (its sound), before its words; none for a stat out of
reach. A stage set rather than changed (Psych Up, Topsy-Turvy, the swaps)
plays none.

- **Given** Swords Dance, then the foe's Growl, **when** played, **then**
  `rise` once (two stages), then `fall`, each right after its `stat`
  event.
- **Given** Attack at +6, **when** raised, **then** none.

Tests: `tests/battle/table_animation_event_test.gd::test_a_stat_changed_plays_once_whatever_its_stages_after_its_event`,
`tests/battle/table_animation_event_test.gd::test_a_stat_out_of_reach_plays_nothing`

### BTL-234 A weather plays as it starts and each turn's end, a terrain as it starts and ends, a flinch before its words

The `weathers` table's row of the weather, on no Pokémon: as it starts,
before its words, and at each turn's end while it lasts (not on its last),
before its raging words, even when Cloud Nine keeps it from being felt,
as the reference's. The strong winds play the `effects` table's
`strong_winds` on the first Pokémon fighting instead. A terrain plays the
`terrains` table's as it starts, and its `none` after its ending words
(not when another takes its place); a flinch the `effects` table's
`flinch` before "flinched".

- **Given** rain starting, **then** its row before "It started to
  rain!"; at the turn's end, again; on its last, none.
- **Given** a sandstorm, **when** the turn ends, **then** its row before
  its raging words; not felt, its row, no words.
- **Given** Delta Stream, **when** the turn ends, **then** `strong_winds`
  on the first fighting.
- **Given** Grassy Terrain starting, **then** its row before its words.
- **Given** Misty Terrain in place of Grassy, **then** its row alone; on
  its last turn, `none` after its ending words.
- **Given** Fake Out, **when** its foe flinches, **then** `flinch` right
  before "flinched".

Tests: `tests/battle/table_animation_event_test.gd::test_a_weather_plays_as_it_starts_and_at_each_end_of_turn`,
`tests/battle/table_animation_event_test.gd::test_a_weather_s_last_turn_plays_nothing`,
`tests/battle/table_animation_event_test.gd::test_a_raging_weather_plays_before_its_words_even_when_not_felt`,
`tests/battle/table_animation_event_test.gd::test_strong_winds_play_their_effect_on_the_first_pokemon_fighting`,
`tests/battle/table_animation_event_test.gd::test_a_terrain_plays_as_it_starts`,
`tests/battle/table_animation_event_test.gd::test_a_terrain_ending_plays_none_but_in_place_of_another`,
`tests/battle/table_animation_event_test.gd::test_a_flinch_plays_before_its_words`

### BTL-235 The screen plays a table's row as drawn on its Pokémon, its `_back` file on the player's side, a weather's at the screen's point

The `battle_animations` table names, beside `moves`, a file by status
(`statuses`), `rise` and `fall` (`stats`), weather (`weathers`), terrain
(`terrains`) and effect (`effects`). A row plays on its Pokémon, never
turned for a foe's (as the reference, which has a sheet for each side)
but an effect's, an RPG Maker animation turned as its form says;
on the player's side, `<name>_back` first when named. On no Pokémon, a
sheet stands at the screen's point. The bars stay as they are; nothing
named plays nothing and takes no time. A value that is not a file is
reported and left out.

- **Given** `fall` and `fall_back`, **when** the foe's Growl lowers
  Plainmon's Attack, **then** `fall_back` on Plainmon, the bars as they
  were; with `fall` alone, `fall`.
- **Given** a full form turning its cells named for paralysis, **when**
  the foe is paralysed, **then** its cell on the foe as drawn.
- **Given** a full form turning its cells named for `flinch`, **when**
  the foe flinches, **then** its cell on the foe turned.
- **Given** `rain`, **when** the foe's Rain Dance starts it, **then** its
  cells at the screen's point.
- **Given** only `rise`, **when** the foe's Growl lowers Plainmon's
  Attack, **then** nothing, and the battle as long as with no table.
- **Given** `stats.fall` a number and `effects.flinch` an object, **when**
  the table loads, **then** both reported and left out.

Tests: `tests/battle/move_animation_screen_test.gd::test_a_stat_s_row_plays_its_back_file_on_the_player_s_pokemon_the_bars_kept`,
`tests/battle/move_animation_screen_test.gd::test_a_row_with_no_back_file_plays_its_own_on_the_player_s_side`,
`tests/battle/move_animation_screen_test.gd::test_a_row_plays_as_drawn_on_a_foe_never_turned`,
`tests/battle/table_animation_screen_test.gd::test_an_effect_s_row_is_turned_for_a_foe_s_pokemon`,
`tests/battle/move_animation_screen_test.gd::test_a_weather_s_row_plays_at_the_screen_s_point`,
`tests/battle/move_animation_screen_test.gd::test_a_row_the_table_does_not_name_plays_nothing_and_waits_for_nothing`,
`tests/battle/battle_animation_test.gd::test_the_other_tables_name_a_file_and_the_player_s_side_its_back_one`,
`tests/battle/battle_animation_test.gd::test_the_other_tables_report_a_name_not_a_file`

### BTL-236 A status or stat sheet stands on its Pokémon's foot; a terrain's picture veils the background, the battle not waiting

A form anchored at `FOOT` stands each `USER` or `TARGET` cell's bottom
on its picture's bottom, its offset from there, whatever the cell's zoom
(a screen cell where it is), as the reference's status and stat sheets.
A terrain's row naming a picture (`.png`) is its veil: from the screen's
top left, over the background and under the Pokémon, fading in over 0.3
seconds on the screen's clock while the battle goes on; it stays, then
fades out over 0.3 seconds at its `none`; another terrain's veil takes
its place at once, from nothing, as the reference's.

- **Given** a form at `FOOT` with a cell of 192 and one of 96 turned
  over, **when** it plays on the foe, **then** their bottoms on the foe's
  picture's, a screen cell at the screen's point.
- **Given** Electric Terrain's picture, **when** it starts, **then** its
  veil under both pictures, from the top left, rising over 0.3 seconds,
  staying; the battle as long as with no table.
- **Given** a terrain of 1 turn, **when** it ends, **then** its veil
  fades out over 0.3 seconds and hides.
- **Given** Electric Surge's terrain, **when** Grassy Terrain takes its
  place, **then** its veil shown at once from nothing, rising.

Tests: `tests/battle/table_animation_screen_test.gd::test_a_foot_anchored_cell_stands_on_its_picture_s_bottom`,
`tests/battle/table_animation_screen_test.gd::test_a_terrain_s_veil_fades_in_under_the_pictures_and_stays`,
`tests/battle/table_animation_screen_test.gd::test_the_battle_does_not_wait_for_a_terrain_s_veil`,
`tests/battle/table_animation_screen_test.gd::test_a_terrain_s_veil_fades_out_as_it_ends`,
`tests/battle/table_animation_screen_test.gd::test_another_terrain_s_veil_pops_from_nothing_in_place_of_the_one_shown`

### BTL-241 A shiny Pokémon sparkles as it comes into battle, at the reference's times

Wild, a trainer's, the player's, at the start as at any later switch: the
`shiny` sound (SND-055) and the `battle_animations` table's
`effects.shiny` (BTL-235) on it. One that slides or glides in sparkles
with its cry; one out of its ball once still, 0.3 s after its cry. The
Pokémon it shows counts (an illusion's), as its cry and its bar's star.

- **Given** a wild shiny Flamon, **when** it has slid in, **then** its cry
  and its sparkles at once.
- **Given** a shiny Plainmon thrown and a trainer's shiny Flamon, **when**
  out of their balls, **then** each sparkles 0.3 s after its cry.
- **Given** a shiny foe without a ball, **when** it has glided in,
  **then** it sparkles with its cry.
- **Given** one not shiny, **then** neither.
- **Given** no `effects.shiny`, **then** the sound alone.
- **Given** a Pokémon under the illusion of a shiny one, **then** it
  sparkles; a shiny one under that of a plain one does not.

Tests: `tests/battle/shiny_screen_test.gd::test_a_shiny_wild_foe_sparkles_as_it_cries_once_it_slid_in`,
`tests/battle/shiny_screen_test.gd::test_out_of_its_ball_a_shiny_sparkles_once_still_on_both_sides`,
`tests/battle/shiny_screen_test.gd::test_a_foe_without_a_ball_sparkles_as_it_cries`,
`tests/battle/shiny_screen_test.gd::test_one_not_shiny_neither_sparkles_nor_sounds`,
`tests/battle/shiny_screen_test.gd::test_nothing_named_the_sound_alone`,
`tests/battle/shiny_screen_test.gd::test_an_illusion_sparkles_if_the_pokemon_it_shows_is_shiny`

### BTL-242 The sparkles play beside the battle, which does not wait, and leave the pictures alone

Each in its own layer over the pictures and under the bars, several at
once, gone at its end; they never move, flash or hide the Pokémon's picture,
nor put it back. They end as their Pokémon leaves the field. The file is asked
of the loader with the events sending a shiny out.

- **Given** sparkles of 1.5 s, **when** a shiny comes in, **then** the
  battle goes on at once, the sparkles shown 1.5 s.
- **Given** a cell anchored at `FOOT`, one moving the picture, timings
  flashing and hiding it, **when**
  they play on each side, **then** the first on the foot, not turned; the
  picture where it was, and as it became meanwhile once they are over.
- **Given** two shinies out together, **then** both sparkle.
- **Given** its Pokémon gone, **when** the screen ticks, **then** no
  sparkles left, a scene's too.

Tests: `tests/battle/shiny_screen_test.gd::test_a_shiny_wild_foe_sparkles_as_it_cries_once_it_slid_in`,
`tests/battle/shiny_screen_test.gd::test_the_sparkles_stand_on_the_pokemon_s_foot_its_picture_left_alone`,
`tests/battle/shiny_screen_test.gd::test_two_shinies_sparkle_together_each_over_the_pictures`,
`tests/battle/shiny_screen_test.gd::test_the_sparkles_end_as_their_pokemon_leaves`,
`tests/battle/shiny_screen_test.gd::test_a_scene_sparkles_too_and_ends_as_its_pokemon_leaves`,
`tests/battle/shiny_screen_test.gd::test_the_sparkles_file_is_read_with_the_events_sending_a_shiny_out`,
`tests/battle/shiny_screen_test.gd::test_a_screen_closed_while_it_sparkles_lets_go`

Why: the reference lets them end where they are once the Pokémon has
gone; over an empty place, or another Pokémon, they would lie. Chosen
2026-12-22.

## Rotation battles

A rotation battle, as the main games' fifth generation: one Pokémon of
each side fights at the front, two more stand at its back, and rotating
brings one of them to the front. The reference has no such format; the
wikis' rules are the source. A trainer's battle starts one (TRN-130); a
battle made in code sets `WgBattleSetup.rotation`.

### BTL-147 A rotation battle puts one of each side at the front, its next two standing at its back

As the battle starts, the first three able of each side come out
together, said as a triple's: "Ace Amy sent out Flamon, Aquamon, and
Icemon!", "Go! Plainmon, Leafmon, and Birdmon!", each foe seen in the
Pokédex. The first stands at the front, on the field (`places()` 1); the
second at its left, the third at its right, out but off the field
(`WgBattler.ring` `left`, `right`; `on_field()` and `in_ball()` false),
so nothing on the field reaches them. `WgBattle.ring(side)` gives the
three, `[front, left, right]`, null where none stands: with fewer than
three able, the places from the right stay empty.

- **Given** Plainmon, Leafmon, Birdmon and Crowmon against Amy's Flamon,
  Aquamon and Icemon, **when** the battle starts, **then** one line each
  side names the three, only Plainmon and Flamon are sent out, Leafmon
  stands at the left and Birdmon at the right, Crowmon in its ball.
- **Given** a party whose second has fainted, **when** the battle starts,
  **then** Plainmon at the front, Birdmon at its left, its right empty.

Tests: `tests/battle/rotation_battle_test.gd::test_the_first_three_come_out_together_the_first_at_the_front_two_at_its_back`,
`tests/battle/rotation_battle_test.gd::test_with_fewer_than_three_able_the_places_from_the_right_stay_empty`

### BTL-148 The front may rotate one at its back in, before any move; the one coming uses the move chosen

`WgBattleChoice.rotate` (`left`, `right`) asks it with a move, which is
then the move of the one coming (`WgBattle.can_rotate()`: a rotation
battle, the front, one standing alive that way). The rotation goes with
the switches, before items, Mega Evolutions and moves of any priority;
two rotations, or a rotation and a switch, by speed. The three turn as a
wheel: from front, left, right, the left one in gives left, right,
front; the right one in, right, front, left. "{trainer}'s Pokémon rotated
to the right!" when the left one comes, "…to the left!" when the right
one does (the word names where the front goes): the player's name for
the player's side, the trainer's for a foe's; a `rotate` event. A move
aimed at the front hits whoever stands there when it is used. Refused (no
one that way, one fainted, a move without PP of the one coming), the
player chooses again, nothing said; a Mega Evolution asked with a
rotation is left out. Nothing holds the front in: Mean Look, a trap,
Shadow Tag never stop a rotation.

- **Given** Plainmon at the front, **when** it rotates Leafmon in with
  Tackle, **then** "Red's Pokémon rotated to the right!", Leafmon uses
  Tackle, the three now Leafmon, Birdmon, Plainmon; Plainmon back with
  the right, "…to the left!".
- **Given** a foe's Quick Attack, **when** the player rotates Birdmon in,
  **then** the rotation first, and Quick Attack hits Birdmon.
- **Given** a front held by Mean Look, **when** it rotates, **then** it
  may.
- **Given** Studio's lines, **when** a rotation is said, **then** 18:39 and
  18:41 (the second of each pair has the same words).

Tests: `tests/battle/rotation_battle_test.gd::test_rotating_brings_the_back_one_in_which_uses_its_move_the_same_turn`,
`tests/battle/rotation_battle_test.gd::test_a_rotation_goes_with_the_switches_before_any_move_two_by_speed`,
`tests/battle/rotation_battle_test.gd::test_only_a_front_with_one_standing_that_way_may_rotate_nothing_holds_it_in`,
`tests/battle/rotation_battle_test.gd::test_a_move_chosen_with_a_rotation_is_the_one_coming_s`,
`tests/studio/rotation_words_test.gd::test_a_rotation_s_words_are_studio_s_lines_39_and_41`

Why: the main games' rotation is free and comes before the moves
(Bulbapedia, the fandom wiki); which word goes with which turn, no source
says: the French and German lines name where the front goes.

### BTL-149 Rotating loses nothing, and at the back nothing counts down and no status hurts

A rotation is not a switch: the one leaving keeps its stages, its status
and its count, its effects; no entry and no recall. At the back, its
effects' turns wait (`count_down()` skips it) and no end of turn's
effect reaches it, poison's neither.

- **Given** a front at +2 Attack, badly poisoned, held, **when** it
  rotates out, **then** all of it stays.
- **Given** one at the back poisoned, an effect of 3 turns on it, **when**
  a turn ends, **then** its HP and its effect's 3 turns stay.

Tests: `tests/battle/rotation_battle_test.gd::test_rotating_keeps_the_stages_the_status_and_the_effects`,
`tests/battle/rotation_battle_test.gd::test_at_the_back_nothing_counts_down_and_no_status_hurts`

### BTL-150 The back is not the bench: a switch brings one from its ball, and no switch is offered

POKÉMON switches the front with one in its ball, as a single battle's;
one at the back is refused, the party screen saying it is already in
battle. The player is never asked to switch when the trainer's Pokémon
faints: a rotation battle's style is always Set.

- **Given** Crowmon in its ball, **when** the player switches to Leafmon
  at the back, **then** it is refused; to Crowmon, Crowmon comes to the
  front, Plainmon to its ball, the back as it was.

Tests: `tests/battle/rotation_battle_test.gd::test_the_back_is_not_the_bench_a_switch_takes_one_in_its_ball`

### BTL-151 A fainted front is replaced from the bench; with none, the one at the back on the left rotates in

At the turn's end, a fainted front is replaced from its trainer's bench,
as a single battle's: the player chooses (`needs()`' `replace`), a
trainer's AI weighs; those at the back stay there. With the bench empty,
the one at the back on the left, else the one on the right, rotates in
by itself, its words said, the fallen one leaving the ring: no turn
starts with no Pokémon at the front. The battle is lost only once those
at the back fell too.

- **Given** the player's front fainted, Crowmon in its ball, **when**
  asked, **then** Leafmon at the back is refused, Crowmon is sent out.
- **Given** the player's front fainted, none in its ball, **when** the
  turn ends, **then** "Red's Pokémon rotated to the right!", Leafmon at
  the front, Birdmon at its left; with Leafmon fainted too, Birdmon comes,
  "…to the left!".
- **Given** a foe's front fainted, **when** the turn ends, **then** its
  bench's one is sent out; with none, Aquamon at its back rotates in.

Tests: `tests/battle/rotation_battle_test.gd::test_a_fainted_front_is_replaced_from_the_bench_the_back_staying_there`,
`tests/battle/rotation_battle_test.gd::test_with_no_bench_the_one_at_the_left_rotates_in_at_the_turn_s_end`,
`tests/battle/rotation_battle_test.gd::test_a_foe_s_fainted_front_is_replaced_from_its_bench_else_from_its_back`

Why: no wiki says what follows a front fainting; two sources that are not
wikis (a PokéBase answer on *Black and White*, NamuWiki's battle rules)
bring the replacement from the party to the fallen one's place, and the
owner chose it. The rotation by itself with the bench empty is the
engine's: the simplest that never leaves the front empty.

### BTL-152 One rotated in fought this turn; those at the back share as the bench

Experience follows BTL-062: a Pokémon that stood at the front this turn
fought, the one rotated in as the one rotated out; those at the back
take the bench's share.

- **Given** Leafmon rotated in knocking Flamon out, **when** experience
  is given, **then** Leafmon and Plainmon gain a fighter's share, Birdmon
  at the back the bench's.

Tests: `tests/battle/rotation_battle_test.gd::test_the_one_rotated_in_fought_this_turn_the_back_shares_as_the_bench`

### BTL-153 One rotated in has its first turn out on the turn it comes

Fake Out, First Impression and Mat Block work on a Pokémon's first turn
out (`WgBattler.first_turn_out()`): the turn after it came out, or the
turn it rotated to the front (`rotated_in`), each time it does; standing
at the back does not count. Those at the back come out with the front
(`came_out` 0). One rotated in by itself at a turn's end (BTL-151) has
its first turn out the next turn, as one sent out then.

- **Given** Leafmon at the back since the start, **when** it rotates in
  on the second turn with Fake Out, **then** it works; the next turn, it
  fails.
- **Given** Leafmon rotating in with Mat Block, **when** the foe jabs,
  **then** the side is protected.
- **Given** the front fainted with none in its ball, **when** Leafmon
  rotates in at the turn's end, **then** its Fake Out works the next turn.

Tests: `tests/battle/rotation_effects_test.gd::test_fake_out_works_on_the_turn_rotated_in_not_the_next_nor_from_the_back`,
`tests/battle/rotation_effects_test.gd::test_mat_block_works_on_the_turn_rotated_in`,
`tests/battle/rotation_effects_test.gd::test_one_rotated_in_by_itself_at_a_turn_s_end_has_its_first_turn_next`,
`tests/battle/rotation_effects_test.gd::test_those_at_the_back_come_out_with_the_front`

Why: Bulbapedia's Fake Out says it works on the first turn a Pokémon is
rotated in, out at the back not counting; read as each time, as a switch
gives it back. First Impression and Mat Block follow by the engine's
deduction.

### BTL-154 Pursuit never pursues a rotation; one rotating in to pursue a switch rotates first

A Pursuit aimed at a front that only rotates out is a plain move, after
the rotation, on the one rotated in. One rotating in to use Pursuit on a
front about to switch out: its rotation first, then Pursuit, both before
that switch.

- **Given** the foe's Pursuit at Plainmon, **when** Plainmon rotates
  Leafmon in, **then** the rotation first, Pursuit hits Leafmon, Plainmon
  unhurt.
- **Given** the foe rotating Aquamon in with Pursuit, **when** the player
  switches Plainmon for Crowmon, **then** the rotation, Pursuit on
  Plainmon, then the switch, Crowmon unhurt.

Tests: `tests/battle/rotation_effects_test.gd::test_pursuit_never_pursues_a_rotation_and_hits_the_one_rotated_in`,
`tests/battle/rotation_effects_test.gd::test_one_rotating_in_to_pursue_a_switch_rotates_first_then_strikes`

Why: Bulbapedia and the fandom wiki: Pursuit does not hit a Pokémon
rotating out; Bulbapedia's *Priority*: one rotating in to pursue rotates
first.

### BTL-155 A target of Sky Drop rotated out is let go, unhurt, and the one rotated in acts

Carried up, the front may still rotate (nothing holds it in): the one
leaving is let go, unhurt and unsaid, out of reach no more; the carrier's
second turn finds no one it carries and its charge ends; the one rotated
in uses its move, never carried.

- **Given** Plainmon carried up by the foe's Sky Drop, **when** it
  rotates Leafmon in with Tackle, **then** Plainmon is free and unhurt,
  Leafmon unhurt and not carried, the foe hurt, its charge over.

Tests: `tests/battle/rotation_effects_test.gd::test_a_target_of_sky_drop_rotated_out_is_let_go_unhurt_the_one_in_acting`

Why: Bulbapedia's Sky Drop alone says it; its user, forced to its second
turn, never chooses a rotation.

### BTL-156 Abilities on coming in act only for one sent out at the front, and a rotation brings none

The front's ability on coming in acts as the battle starts, or when it
is sent out (a switch, a replacement); those at the back come in
nothing, and a rotation is no coming in: no Intimidate, no primal
weather. The abilities of a switch out do not act on a rotation: Natural
Cure cures nothing, Regenerator heals nothing. A primal weather ends, or
passes on, once its holder rotates out, as when it switches out.

- **Given** Intimidate at the front, **when** the battle starts, **then**
  the foe's Attack falls; at the back, **when** it starts and when one
  rotates in, **then** nothing.
- **Given** Desolate Land at the front, Primordial Sea at its left,
  **when** the left one rotates in, **then** the harsh sunlight ends and
  no rain comes.
- **Given** Natural Cure paralysed and Regenerator at half HP, **when**
  each rotates out, **then** the paralysis and the HP stay.

Tests: `tests/battle/rotation_effects_test.gd::test_abilities_on_coming_in_act_only_for_one_sent_out_at_the_front`,
`tests/battle/rotation_effects_test.gd::test_the_front_s_ability_on_coming_in_acts_at_the_start`,
`tests/battle/rotation_effects_test.gd::test_a_primal_weather_ends_as_its_holder_rotates_out_none_coming_in`,
`tests/battle/rotation_effects_test.gd::test_natural_cure_and_regenerator_do_not_act_on_a_rotation`

Why: Bulbapedia and the fandom wiki: a rotation triggers no switch's
ability (Natural Cure); Bulbapedia: the primal weathers and Primal
Reversion only for one sent out at the front, their weather ending as
their user rotates out. The other abilities on coming in follow them, the
owner's choice (design 46, Q3).

### BTL-157 Only the front plays: no ally, nothing at the back, the party still the party

No ally stands on the field: a move on an ally fails, Ally Switch fails.
Nothing of the field reaches one at the back: Leech Seed drains nothing,
Perish Song's count waits there, a Future Sight strikes the front of its
turn. A move on the party (Heal Bell) cures those at the back too.

- **Given** Helping Hand, then Ally Switch, **when** used, **then** each
  fails, the front staying.
- **Given** Plainmon seeded, **when** it rotates out and a turn ends,
  **then** its HP stays.
- **Given** Plainmon's Perish Song count, **when** it stands at the back a
  turn, **then** its count stays.
- **Given** the foe's Future Sight at Plainmon, **when** Leafmon has
  rotated in, **then** it strikes Leafmon.
- **Given** Leafmon paralysed at the back, **when** Plainmon uses Heal
  Bell, **then** Leafmon is cured.

Tests: `tests/battle/rotation_effects_test.gd::test_a_move_on_an_ally_and_ally_switch_fail`,
`tests/battle/rotation_effects_test.gd::test_leech_seed_drains_nothing_at_the_back`,
`tests/battle/rotation_effects_test.gd::test_perish_song_s_count_stays_at_the_back`,
`tests/battle/rotation_effects_test.gd::test_future_sight_strikes_the_one_at_the_front_that_turn`,
`tests/battle/rotation_effects_test.gd::test_heal_bell_cures_those_at_the_back`

Why: Bulbapedia and the fandom wiki: only the front plays a part;
Bulbapedia: Ally Switch fails, Perish Song's count waits at the back.

### BTL-158 Nothing holds a rotation in, a forced move takes no rotation, the bench is not the back

Mean Look and Shadow Tag never stop a rotation. A front whose move an
effect forces (recharging after Hyper Beam) does not choose, so does not
rotate. Roar brings one from the bench, never from the back; with the
bench empty it fails, and U-turn asks no switch. With no PP left to the
one coming, the rotation still happens and it uses Struggle.

- **Given** Mean Look or Shadow Tag on the front, **when** it rotates,
  **then** it may.
- **Given** Plainmon recharging, **when** a rotation is asked, **then**
  Plainmon stays at the front.
- **Given** the foe's Roar, Crowmon in its ball, **when** it hits,
  **then** Crowmon comes out, Leafmon still at the left; with no one in
  its ball, it fails.
- **Given** Leafmon with no PP, **when** it rotates in, **then** it
  struggles.

Tests: `tests/battle/rotation_effects_test.gd::test_mean_look_holds_no_rotation`,
`tests/battle/rotation_effects_test.gd::test_shadow_tag_holds_no_rotation`,
`tests/battle/rotation_effects_test.gd::test_a_pokemon_recharging_does_not_rotate`,
`tests/battle/rotation_effects_test.gd::test_roar_brings_one_from_the_bench_never_from_the_back`,
`tests/battle/rotation_effects_test.gd::test_roar_with_the_bench_empty_fails_the_back_staying`,
`tests/battle/rotation_effects_test.gd::test_u_turn_with_the_bench_empty_asks_no_switch`,
`tests/battle/rotation_effects_test.gd::test_struggle_with_a_rotation_when_the_one_coming_has_no_pp`

Why: Bulbapedia (the abilities) and the fandom wiki (every effect that
prevents recalling): nothing stops a rotation; Bulbapedia: a Pokémon
recharging loses its turn, and with Struggle the player may still
rotate.

### BTL-159 On the screen, each side's three stand at the triple's places, those at the back darker

The engine's look draws a rotation battle's three a side at the triple's
places (`triple_anchors`): the front in the middle, the left one and the
right one at the ends as their trainer sees them (the player's left on
the screen's left, the foe's on its right). Those at the back stand
beside the front as the battle starts, drawn darker by the screen's
`rotation_back_tint` (grey 60 %), their pictures and bars alike; the bars
are the triple's compact ones at `triple_bars`, and the box goes between
messages as a triple's, the player's bars under it.

- **Given** a rotation battle, **when** the menu shows, **then** Plainmon
  stands at the player's middle, Leafmon at its left, Birdmon at its
  right; Flamon at the foe's middle, Aquamon at its right, Icemon at its
  left; the four at the back and their bars darker.

Tests: `tests/battle/rotation_screen_test.gd::test_each_side_s_three_stand_at_the_triple_s_places_the_back_darker`

### BTL-160 A rotation slides the three along the ring

A `rotate` event, after its words: the side's three slide to their new
places in 0.3 s, their bars with them, the one coming to the front
lightening, the one leaving darkening; no ball, no cry. Each then stands
at its place, at the HP its bar showed.

- **Given** Leafmon rotating in, **when** the event plays, **then**
  halfway Leafmon stands between the left and the middle; at the end
  Leafmon is at the middle, lit, its bar there, Birdmon at the left,
  Plainmon at the right, darker.

Tests: `tests/battle/rotation_screen_test.gd::test_a_rotation_slides_the_three_along_the_ring`

### BTL-161 The names of the three show above the moves; a move chosen from another's is a rotation

In a rotation battle the moves show, above them, the names of the three
in a row: the left one, the front, the right one, the one whose moves
are shown lit, the others dimmed as a target out of reach. Left from the
moves' left column, right from their right column (or past the last
move), go to the next one in the row, round, past one that cannot come
(a look whose moves are laid out otherwise says when a key leaves them:
`_leaves_the_moves()`);
a click on a name shows its moves. Confirming a move of another chooses
a rotation with that move (`WgBattleChoice.rotate`); the Mega button
shows only over the front's moves. Cancel goes back to the menu, the
front's moves shown next time. With no PP left to one, confirming any
of its moves uses Struggle. How a rotation is chosen is one helper,
`battle_screen_rotation_choice.gd`. Out of a rotation battle, no names
show and left and right stay in the moves.

- **Given** the moves of Plainmon, **when** the player presses left,
  **then** Leafmon's moves show, its name lit; confirmed, Leafmon rotates
  in and uses it.
- **Given** the front's one move, **when** the player presses right
  twice, **then** Birdmon's, then Leafmon's moves show.
- **Given** a click on Birdmon's name, **when** the player cancels and
  chooses FIGHT again, **then** Plainmon's moves show.
- **Given** a single battle, **when** the moves show, **then** no names.

Tests: `tests/battle/rotation_screen_test.gd::test_the_names_of_the_three_show_above_the_moves_the_front_s_lit`,
`tests/battle/rotation_screen_test.gd::test_left_past_the_moves_shows_the_left_one_s_and_its_move_is_a_rotation`,
`tests/battle/rotation_screen_test.gd::test_right_past_the_last_move_goes_round_to_the_right_one_then_the_left_one`,
`tests/battle/rotation_screen_test.gd::test_four_moves_left_and_right_leave_the_grid_only_past_its_columns`,
`tests/battle/rotation_screen_test.gd::test_a_click_on_a_name_shows_its_moves_and_cancel_brings_the_front_s_back`,
`tests/battle/rotation_screen_test.gd::test_out_of_a_rotation_battle_no_names_show_above_the_moves`

Why: the main games choose a rotation on the moves, on their touch
screen (Bulbapedia's Struggle note); the names above the moves are the
owner's choice (design 46, Q2).

### BTL-162 A move on several, Metronome's Acupressure and Flower Gift reach only the front

A move on every Pokémon around its user hurts the opponent's front only,
never one at the back, its own or the opponent's. Metronome calling
Acupressure raises its user. Flower Gift at the back raises no one and
keeps its form in the sun; rotated in, Flower Gift and Forecast take the
form the weather gives, their banner then the form, as when the weather
changes: a state, not an effect of coming in, so a rotation brings it.

- **Given** Plainmon's move on every one around, **when** used, **then**
  the foe's front is hurt, the five others unhurt.
- **Given** Metronome drawing Acupressure, **when** used, **then** one of
  Plainmon's stages rose by 2, none of those at the back.
- **Given** Cherrymon with Flower Gift at the back, **when** the sun
  comes, **then** the front's Attack stays and Cherrymon keeps form 0.
- **Given** Cherrymon with Flower Gift at the back in the sun, **when** it
  rotates in, **then** its banner then form 1 come after the rotation, its
  Attack × 1.5.

Tests: `tests/battle/rotation_rows_test.gd::test_a_move_on_every_one_around_reaches_only_the_foe_s_front`,
`tests/battle/rotation_rows_test.gd::test_metronome_calling_acupressure_raises_its_user_never_one_at_the_back`,
`tests/battle/rotation_rows_test.gd::test_flower_gift_at_the_back_raises_no_one_nor_takes_its_form`,
`tests/battle/rotation_rows_test.gd::test_flower_gift_rotated_in_in_the_sun_takes_its_form_and_raises_itself`

Why: Bulbapedia and the fandom wiki: only the front plays a part, a move
on several reaches the opponent's front only; Bulbapedia (*Metronome*):
Acupressure targets its user; Bulbapedia (*Flower Gift*): no ally. The
wikis are silent on the form rotated in: the form follows the weather
felt at the front, a state the main games check whenever it may change,
not an effect of coming in (Q3), so a rotation brings it.

### BTL-163 A rotation keeps Slow Start's count, an ability's weather, a Choice item's lock and an Encore

Rotating is not switching. Slow Start counts from the Pokémon's coming
out, the turns at the back too, and a rotation does not start it again.
The rain of Drizzle stays when its user rotates out. A Choice item's
lock and an Encore stay on one at the back, their turns paused: the move
they refuse is refused as the rotation bringing it in is chosen.

- **Given** Leafmon with Slow Start at the back four turns, **when** it
  rotates in, **then** its Attack is no longer halved.
- **Given** Plainmon with Slow Start rotated out then back, **when** its
  fifth turn passes, **then** its Attack is no longer halved, not before.
- **Given** Plainmon's Drizzle's rain, **when** it rotates out, **then**
  the rain stays.
- **Given** Leafmon locked into Tackle by its Choice Band, at the back,
  **when** a rotation bringing it in with Scratch is chosen, **then** it
  is refused, "cannot use" said.
- **Given** Plainmon's Encore, **when** it stands at the back a turn,
  **then** its turns stay and another move is refused.

Tests: `tests/battle/rotation_rows_test.gd::test_slow_start_counts_the_turns_at_the_back_and_a_rotation_does_not_restart_it`,
`tests/battle/rotation_rows_test.gd::test_slow_start_rotated_out_and_back_goes_on_counting`,
`tests/battle/rotation_rows_test.gd::test_an_ability_s_weather_stays_as_its_user_rotates_out`,
`tests/battle/rotation_rows_test.gd::test_a_choice_item_s_lock_is_kept_through_a_rotation`,
`tests/battle/rotation_rows_test.gd::test_encore_is_kept_through_a_rotation_its_turns_paused_at_the_back`

Why: Bulbapedia and the fandom wiki: rotating is not switching, Slow
Start's counter kept; the wikis are silent on the rest, kept as rotating
keeps every effect (design 46).

### BTL-164 An item from the bag heals one at the back

The player's item from the bag may go to any of the party, one at the
back too, the front staying.

- **Given** Leafmon hurt at the back, **when** the player gives it a
  Potion, **then** it gets 20 HP back and Plainmon stays at the front.

Tests: `tests/battle/rotation_rows_test.gd::test_an_item_from_the_bag_heals_one_at_the_back`

Why: as in a triple battle, the bag reaches the whole party.

### BTL-165 Attract and Leech Seed tied to one rotated out

Attract's love is over, unsaid, once the one loved leaves the field, and
stays over when that one comes back, by a rotation or from its ball.
Leech Seed's drain goes to the one at its seeder's place: rotated out,
the seeder gets nothing, the one rotated in gets the HP.

- **Given** the foe in love with Plainmon, **when** Plainmon rotates out
  then back in, **then** the love is over and stays over.
- **Given** the foe seeded by Plainmon, **when** Plainmon rotates out and
  the turn ends, **then** Leafmon, rotated in, gets the HP, Plainmon none.

Tests: `tests/battle/rotation_rows_test.gd::test_attract_ends_as_the_one_loved_rotates_out_and_stays_ended`,
`tests/battle/rotation_rows_test.gd::test_leech_seed_drains_to_the_one_rotated_in_at_its_seeder_s_place`

Why: Bulbapedia (*Attract*): it ends once the one loved leaves the
field; Bulbapedia (*Leech Seed*): the HP go to the Pokémon at the
seeder's place.

### BTL-166 On Studio's look, the three show on the triple's target bars

Studio's look draws the three above the moves on the triple's target
bars, `battle/target_bar_player_3v3`, a row from (3, 48), 105 apart,
between the foes' bars and the moves: the left one, the front, the right
one, each with its icon at (6, 0), its name at (8, 34) and its gender's
mark, no efficiency; a place with none, no bar. The one whose moves show has its icon lit, the
others' at 128 of 255, as a target out of reach. Its moves are a column
that up and down go through: left and right always go to the next one in
the row, from any move (the look's `_leaves_the_moves()`). A click on a
bar and the rotation played are the engine's (BTL-160, BTL-161).

- **Given** Studio's look, **when** the moves show, **then** three bars
  at (3, 48), (108, 48) and (213, 48) on the player's `_3v3` target bar,
  Leafmon, Plainmon, Birdmon, Plainmon's icon alone lit; none in the
  menu.
- **Given** left pressed, **then** Leafmon's icon lit and its moves
  shown; confirmed, Leafmon rotates in and stands in the middle bar next
  time, lit.
- **Given** Plainmon's four moves, **when** left or right is pressed on
  any of them, **then** Leafmon's or Birdmon's moves show; down goes to
  the next move.
- **Given** a click on Birdmon's bar, **then** Birdmon's moves show, its
  icon lit.
- **Given** only two able, **when** the moves show, **then** no bar at the
  right.

Tests: `tests/studio/rotation_look_test.gd::test_the_three_show_above_the_moves_on_the_triple_s_target_bars`,
`tests/studio/rotation_look_test.gd::test_left_lights_the_left_one_its_moves_shown_and_the_rotation_played`,
`tests/studio/rotation_look_test.gd::test_a_click_on_a_bar_shows_that_one_s_moves`,
`tests/studio/rotation_look_test.gd::test_a_place_of_the_ring_with_none_shows_no_bar`,
`tests/studio/rotation_look_test.gd::test_left_and_right_turn_the_row_from_every_move_of_the_column`

Why: neither the reference nor Studio draws a rotation battle; the
owner's choice (design 46, Q5) reuses the triple's target bars, already
in every Studio project, the shown one lit, the others as a target out
of reach. Their row's place, between the foes' bars and the moves, is
the engine's: the triple's own rows (y 32 and 136) would lie under the
foes' bars and the moves.
The engine's grid rule (left from the left column only) left one way
dead on every move of the column: the owner found left doing nothing.

## Mega Evolution

### BTL-110 A Pokémon holding its stone may Mega Evolve once its trainer holds an item allowing it

Its form's evolutions name its Mega form: one whose `mega` condition is
the item it holds. Its trainer's bag (the player's, an ally's, a foe
trainer's) holds an item whose data says `allows_mega` (a Mega Bracelet,
Mega Glasses…). A wild Pokémon never Mega Evolves.

- **Given** a Megamon holding its Megastone, **when** the player's bag
  holds a Potion only, **then** it may not; with a Mega Bracelet, it may;
  holding a Potion or fainted, it may not.
- **Given** a wild Megamon holding its stone, **when** it attacks, **then**
  it never Mega Evolves.

Tests: `tests/battle/mega_test.gd::test_a_pokemon_holding_its_stone_may_mega_evolve_once_its_trainer_holds_an_item_allowing_it`,
`tests/battle/mega_test.gd::test_a_wild_pokemon_never_mega_evolves`

### BTL-111 It Mega Evolves after the switches and the items, before the moves, into its Mega form's types, stats and ability

Asked with its move (`WgBattleChoice.mega`), it Mega Evolves the fastest
first, after every switch and item of the turn and before every move:
"Megamon's Megastone is reacting to Red's Mega Bracelet!" (19:1165), its
form, types, stats (not its HP) and ability become its Mega form's (a
`form` event, `what` `mega`), "Megamon has Mega Evolved into Mega
Megamon!" (19:1168), then its new ability comes in as on entering
(Intimidate scares the foe). Its Pokémon keeps its own form after the
battle.

- **Given** the player's Megamon asked to Mega Evolve and a faster foe,
  **when** the turn is played, **then** the reacting words, its form, the
  evolved words, then the foe's move; Fire, its attack its Mega form's,
  Intimidate lowering the foe's attack.

- **Given** a double, a slow Pokémon switching and a fast one asked to
  Mega Evolve, **when** the turn is played, **then** the switch first.

Tests: `tests/battle/mega_test.gd::test_it_mega_evolves_after_switches_and_items_before_moves_into_its_mega_form`,
`tests/battle/mega_test.gd::test_in_a_double_a_switch_comes_before_a_faster_mega_evolution`

Why: Better than the reference: it draws its Mega ability among its
form's; the engine takes the first, which Studio's Mega forms give
thrice. The reference says "Mega" before the Pokémon's nickname; the
engine names its species.

### BTL-112 Its Mega form's speed counts from the next turn

- **Given** a Megamon Mega Evolving into a speed of 200, slower than the
  foe before, **when** the turn is played, **then** the foe moves first;
  the next turn, the Megamon does.

Tests: `tests/battle/mega_test.gd::test_its_new_speed_counts_from_the_next_turn`

Why: the order of a turn is made before it, as the reference's and the
sixth generation's.

### BTL-113 Each trainer Mega Evolves once a battle; the Pokémon stays Mega when called back

A Mega Evolution asked that can no longer happen is left out.

- **Given** the player's Megamon Mega Evolved, **when** a second Megamon
  is sent out and asked to, **then** it does not; the first, sent back
  out, is still Mega, its Mega ability (not one taken in battle) and
  types too.
- **Given** a Megamon asked to with no Mega Bracelet, **when** the turn
  is played, **then** nothing.
- **Given** two foes of one trainer able to, **when** the turn is played,
  **then** one Mega Evolves.
- **Given** the player's Megamon asked to and an ally's beside it, the
  ally holding Mega Glasses, **when** the turn is played, **then** both
  Mega Evolve, each naming its trainer.

Tests: `tests/battle/mega_test.gd::test_once_a_battle_for_each_trainer_and_it_stays_mega_called_back`,
`tests/battle/mega_test.gd::test_a_mega_evolution_asked_that_cannot_happen_is_left_out`,
`tests/battle/mega_test.gd::test_two_foes_of_one_trainer_mega_evolve_once`,
`tests/battle/mega_test.gd::test_an_ally_mega_evolves_with_its_own_bag_its_name_said_once_for_it`

Why: Better than the reference: it marks a trainer's bag once its
Pokémon Mega Evolves, but its AI may choose two in a double before, and
both happen; the engine checks again as each one comes, so the second
does not.

### BTL-114 A move the `battle` config names Mega Evolves its species with no stone

`mega_moves`: a species, the move it must know and its Mega form
(`rayquaza`: Dragon Ascent, form 30). Its words: "Red's fervent wish has
reached Megamon!" (19:1247).

- **Given** a Megamon knowing Slash, holding nothing, **when**
  `mega_moves` names Slash for it, **then** it may, and Mega Evolves with
  the wish's words; naming Ember, it may not.

Tests: `tests/battle/mega_test.gd::test_a_move_of_mega_moves_mega_evolves_with_no_stone_its_trainer_s_wish`,
`tests/battle/mega_test.gd::test_rayquaza_mega_evolves_knowing_dragon_ascent_by_default`

Why: the reference names Rayquaza and its move in its code; a game's
config names them here.

### BTL-115 In a double, the player asks one Pokémon to Mega Evolve; the choice taken back, the other may

- **Given** two Megamon, the first asked to, **when** the second chooses,
  **then** it may not; the first's choice taken back and made again
  without, the second may, and only it Mega Evolves.
- **Given** the first, which may not, asking to, **when** the second
  chooses, **then** it may.

Tests: `tests/battle/mega_test.gd::test_in_a_double_the_player_mega_evolves_one_taken_back_the_other_may`,
`tests/battle/mega_test.gd::test_a_pokemon_that_may_not_asking_leaves_its_partner_free_to`

### BTL-116 A trainer's AI from level 4 Mega Evolves whenever it can, unless it switches

`mega` in the `battle` config's `ai_levels`. Its words name its trainer
and its item.

- **Given** a trainer of AI 4 holding Mega Glasses, **when** its Megamon
  attacks, **then** it Mega Evolves, "Marie's Mega Glasses"; of AI 3, or
  without the glasses, it never does; switching, it does not.

Tests: `tests/battle/mega_test.gd::test_a_trainer_s_ai_from_level_4_mega_evolves_whenever_it_can_with_its_own_item`,
`tests/battle/mega_test.gd::test_a_trainer_s_ai_switching_does_not_mega_evolve`,
`tests/battle/mega_test.gd::test_a_trainer_s_mega_evolution_names_the_trainer_and_its_item`

Why: Better than the reference: it names the Pokémon's original trainer,
the player's name for a foe's; the engine names the trainer it fights
for.

### BTL-117 On the moves, the Mega key asks the chosen Pokémon to Mega Evolve, and back

The `battle` config's `mega_action` (Y). The screen's `mega_button`
shows `mega_text` when the Pokémon may, dimmed until asked; the key
sounds `confirm`, or `buzzer` when it may not. The moves open again
unasked. The move chosen carries it.

- **Given** the moves of a Megamon that may, **when** Y is pressed twice,
  **then** the button lights then dims, `confirm` each time.
- **Given** it asked, **when** a move is chosen, **then** it Mega Evolves;
  **given** the moves left and opened again, **then** unasked.
- **Given** no Mega Bracelet, **then** no button, and Y buzzes.
- **Given** the key none or unknown, **then** Y does nothing.

Tests: `tests/battle/mega_screen_test.gd::test_the_button_shows_dimmed_when_it_may_its_key_lights_it_and_back`,
`tests/battle/mega_screen_test.gd::test_asked_the_move_chosen_carries_it_and_it_mega_evolves`,
`tests/battle/mega_screen_test.gd::test_not_asked_it_does_not_and_the_moves_open_again_unasked`,
`tests/battle/mega_screen_test.gd::test_without_the_bracelet_the_button_is_hidden_its_key_buzzes`,
`tests/battle/mega_screen_test.gd::test_its_key_none_or_unknown_does_nothing`

Why: Better than the reference: it labels its button in English for
every language; the engine's is a key.

### BTL-118 A Mega Evolution sounds `mega_evolve`, shows its new picture, then cries

Even with the battle's animations off, as the reference's.

- **Given** a `form` event of `what` `mega`, **when** it plays, **then**
  `mega_evolve`, the Mega form's picture, the Mega form's cry.

Tests: `tests/battle/mega_screen_test.gd::test_a_mega_evolution_sounds_shows_its_new_picture_then_cries`

## Battle scripts

A game gives a battle its own script (`WgBattleScript`, the setup's and
`start_trainer`'s `battle_script`): a trainer who talks while
it fights, the crowd cheering the player. Its moments are the logic's:
what it shows, it adds as events, which the screen plays in their turn.

### BTL-119 A battle's script is called at the battle's moments, in order

`prepare` as the battle starts, before anything is said (its effects
added); `before_sending` once the trainer has challenged the player,
before the first Pokémon come out; `on_begin` once every first Pokémon is
out, before the first choice; `after_attack` after each Pokémon's move,
used or failed, its user fainted or not, before the battle ends, the
move's blows in `battle.blows` (`{target, critical, effectiveness}`
each); `before_others_choose` each turn once the player chose, before
the foes' and allies' minds choose, `battle.turn` the turn's number;
`after_actions` once the turn's actions are played, before its end's
effects; `on_turn_end` at each turn's end, after its effects and
counters, before the foe's fainted Pokémon are replaced; never once the
battle is over.

- **Given** a trainer's battle with a script, **when** it starts and a
  turn is played, **then** `prepare`, the challenge, `before_sending`,
  the first sent out, `on_begin`; `before_others_choose` on turn 1, the
  player's move, `after_attack` with its user and move, the foe's,
  `after_attack`, `after_actions`; then `on_turn_end`; the next turn's
  `before_others_choose` on turn 2.
- **Given** a critical, super effective blow, **then** `battle.blows`
  holds it, critical, its effectiveness 2.
- **Given** the foe's last Pokémon knocked out, **then** `after_attack`
  is called, `on_turn_end` is not.
- **Given** a wild battle, **then** `before_sending` comes before "A wild
  … appeared!".
- **Given** the player with no Pokémon able to fight, **when** the battle
  starts, **then** it is over and `on_begin` is not called.
- **Given** `start_trainer`'s `battle_script`, **then** its battle calls
  it.

Tests: `tests/battle/battle_script_test.gd::test_its_hooks_are_called_at_the_battle_s_moments_in_order`,
`tests/battle/battle_script_test.gd::test_after_an_attack_the_move_s_blows_are_kept`,
`tests/battle/battle_script_test.gd::test_once_the_battle_is_over_the_turn_s_end_is_not_called`,
`tests/battle/battle_script_test.gd::test_in_a_wild_battle_before_sending_comes_first`,
`tests/battle/battle_script_test.gd::test_a_battle_over_as_it_starts_does_not_begin`,
`tests/battle/battle_script_screen_test.gd::test_start_trainer_gives_the_battle_its_script`

### BTL-133 A battle's script may choose what a foe or an ally does

`choice_of(battle, battler)`, asked each turn for each foe and ally on the
field after `before_others_choose`, gives what it does instead of what its
mind would choose; null, its mind chooses. One that goes on with a move
(Outrage) is not asked. `bench(battle, battler)` gives those of its
trainer that could come in its place; `can_be_replaced(battle, battler)`
is false while an effect holds it in (Wrap, Mean Look), a Ghost never.

- **Given** a script switching the foe's Pokémon to the last of its bench,
  **when** a turn is played, **then** Plainmon goes, Flamon comes and
  takes the player's move, no foe's move used; the next turn, Flamon goes
  for Leafmon.
- **Given** the foe alone, the script giving nothing, **then** its mind
  uses its move.
- **Given** the foe's Pokémon, **when** the player's Mean Look hits it,
  **then** it can no longer be replaced.

Tests: `tests/battle/battle_script_test.gd::test_a_script_chooses_for_the_foe_instead_of_its_mind`,
`tests/battle/battle_script_test.gd::test_a_script_reads_whether_a_foe_can_be_replaced`

Why: the reference's battle events let a battle's script give an AI its
actions for the turn (`AI_force_action`), as the sample's demo trainer
switching each turn.

### BTL-120 A script's trainer comes in to say its lines, which wait for Confirm

`speak(battle, keys)`: the foe's first trainer's picture slides in from
the right to 290 in 0.4 seconds, the bars going; each line is said and
waits for Confirm; then the picture slides back out. `say_held(battle,
keys)` says lines that wait, no picture moving (the trainer still on the
field before the first Pokémon come out).

- **Given** a script speaking two lines, **when** they play, **then** a
  `trainer` event `speak`, the two lines (`what` `held`), a `trainer`
  event `spoken`.
- **Given** a held line on the screen, **when** the message time has
  passed, **then** it is still shown; Confirm ends it.
- **Given** a `speak` event, **when** it plays, **then** the trainer's
  picture stands at 290, the bars gone; after `spoken`, off the screen.

Tests: `tests/battle/battle_script_test.gd::test_a_trainer_speaks_its_lines_held_between_its_coming_and_going`,
`tests/battle/battle_script_screen_test.gd::test_a_held_line_waits_for_confirm`,
`tests/battle/battle_script_screen_test.gd::test_the_trainer_comes_in_to_speak_and_goes`

Why: Better than the reference: its battle message waits for the player
whatever it says; the engine's battle words go on by themselves, a
script's wait.

### BTL-121 A script plays an ambience and fades it, waits, and changes the music's pitch from where it is

`play_ambience(battle, name, volume, pitch)`, `fade_ambience(battle,
seconds)`, `wait(battle, seconds)` and `music_pitch(battle, pitch)`: an
`ambience`, `wait` or `music` event each.

- **Given** these events, **when** they play, **then** the ambience
  plays, then fades over its seconds; the screen waits; the battle's
  music plays on at its new pitch, not started again.

Tests: `tests/battle/battle_script_test.gd::test_its_sounds_and_waits_are_events`,
`tests/battle/battle_script_screen_test.gd::test_its_ambience_its_wait_and_its_music_s_pitch_play`

### BTL-122 A line's speaker is named over the box while it is said

A battle's line naming its speaker (`[speaker=Name]`, a dialogue's
property, `[speaker_color=#rrggbb]` its colour) shows the name, through
the game's translations, in the screen's `speaker` window, its left edge
the box's, standing on it; Studio's look draws it as the reference's name
window, its `message` skin at (0, 152), the name in font 0 and its
shadow. The properties leave the words said; the window goes once the
line has, and fits each name.

- **Given** a held line `[speaker=Palbolsky][speaker_color=#ff8000]Listen!`,
  **when** it shows, **then** the window shows "Palbolsky" in that
  colour, standing on the box at its left, the box saying "Listen!";
  Confirm hides it.
- **Given** the next line without a speaker, **when** it shows, **then**
  no window; a shorter name after a longer one, **then** a narrower
  window.
- **Given** the player's language naming the speaker otherwise, **then**
  its translation is shown.
- **Given** Studio's look, **then** the window stands at (0, 152) in the
  `StudioName` skin, the name in font 0, its shadow following it.

Tests: `tests/battle/battle_script_screen_test.gd::test_a_line_s_speaker_is_named_over_the_box_while_it_shows`,
`tests/battle/battle_script_screen_test.gd::test_a_speaker_s_name_is_said_in_the_player_s_language`,
`tests/studio/battle_speaker_look_test.gd::test_a_speaker_s_name_window_is_the_reference_s_above_the_message_window`

## The end

### BTL-072 Won once the foe has no Pokémon able to fight, lost once the player has none

As the reference: at the end of a turn, every effect acts first, then the
battle is judged once; the player's last Pokémon and the foe's both
fainted, it is lost, whichever fainted first.

- **Given** a foe knocked out with no other, **when** the turn ends,
  **then** `won`, and no turn is played after.
- **Given** both last Pokémon at a perish count of 1, the foe's faster,
  **when** the turn ends, **then** the foe's faints first, then the
  player's, and the battle is lost.
- **Given** the player's last Pokémon and a trainer's first at a perish
  count of 1, **when** the turn ends, **then** both faint, the battle is
  lost, and the trainer sends no next.

Tests: `tests/battle/battle_test.gd::test_won_once_the_foe_faints_what_the_battle_did_kept`,
`tests/battle/battle_test.gd::test_lost_once_none_can_fight`,
`tests/battle/perish_song_test.gd::test_last_against_last_the_foe_s_faints_first_and_the_player_still_loses`,
`tests/battle/perish_song_test.gd::test_last_against_a_trainer_s_both_fainted_it_sends_no_next`

### BTL-073 The party's HP, status and PP change at the battle's end only

- **Given** a Pokémon burnt and hurt in battle, **when** the battle ends,
  **then** its party Pokémon is burnt and hurt; until then, unchanged.

Tests: `tests/battle/battle_test.gd::test_the_party_keeps_its_hp_status_and_pp_and_a_fainted_one_none`

### BTL-074 Won by the player, the wild victory music plays and the map comes back

- **Given** a wild battle won, **when** its last message is said, **then**
  `wild_victory`, then the map's music again, no screen left open.

Tests: `tests/battle/battle_screen_test.gd::test_a_battle_won_from_the_transition_to_the_map`

### BTL-181 Burmy takes the cloak of where the battle was fought

As the reference: as a battle ends, whatever its result, each Burmy of the
player's own party, fought or not, takes the cloak of the battle's place:
Plant (form 0) in grass, or outside on regular ground; Trash (form 2)
inside on regular ground; Sandy (form 1) anywhere else. `play()` reads
whether the map is `outside`. The ally's and the foe's keep theirs.

- **Given** each place, outside or not, and each result, **when** the
  battle ends, **then** the Burmy that fought and the one on the bench
  take its cloak.
- **Given** the ally's Burmy, the foe's and another species, **then**
  each keeps its form.
- **Given** a map outside, then inside, **when** a battle is set up from
  it, **then** `outside` follows it.

Tests: `tests/battle/battle_end_test.gd::test_burmy_takes_the_cloak_of_where_it_fought_whatever_the_result`,
`tests/battle/battle_end_test.gd::test_burmy_s_cloak_leaves_the_ally_s_the_foe_s_and_other_species`,
`tests/battle/battle_end_test.gd::test_play_reads_whether_the_map_is_outside`

Why: the reference reads the tile under the player, the engine the
battle's place, one tool for both (Secret Power, Pickup). A tile tagged
without a place (stairs, a slope) is regular ground here, Plant or Trash,
where the reference gives Sandy; a headbutt tree's tile, never stood on,
is grass here.

### BTL-143 The victory music waits for the turn to be all played

The turn's events are all known before they play. Won, the music starts
once every event the turn shows is played, as the reference's: after the
last foe faints, after what comes after it (a drain, a heal, a recoil, a
Pokémon of the player's fainting), after the experience; it starts as
the trainer's picture comes back, before the coins picked up after a
wild battle, else after the last event. A Pokémon caught plays it at
once; lost, the defeat's music plays as the player's last faints.

- **Given** a double where both foes faint the same turn, **when** the
  turn plays, **then** `wild_victory` plays once, after the second faint.
- **Given** the foe's last Pokémon knocked out by Double-Edge, its
  recoil knocking out the player's, who has another, **when** the turn
  plays, **then** `wild_victory` plays after the player's faints.
- **Given** the last foe knocked out by Giga Drain, **when** the turn
  plays, **then** the music starts after "…had its energy drained!" and
  the experience gained; a trainer's, before "You defeated…"; a wild
  one with Pay Day's coins, before "…picked up $50!".
- **Given** Double-Edge knocking out the foe's last and, by its recoil,
  the player's last, **when** the turn plays, **then** the battle is
  lost and no victory music plays.

Tests: `tests/battle/double_screen_test.gd::test_the_victory_music_waits_for_the_last_foe_to_faint`,
`tests/battle/battle_screen_test.gd::test_the_victory_music_waits_for_the_player_s_pokemon_fainting_after_the_last_foe`,
`tests/battle/victory_music_screen_test.gd::test_wild_the_victory_music_waits_for_the_drain_after_the_last_foe_faints`,
`tests/battle/victory_music_screen_test.gd::test_wild_the_victory_music_starts_before_the_coins_picked_up`,
`tests/battle/victory_music_screen_test.gd::test_a_trainer_s_victory_music_after_the_drain_as_its_picture_comes_back`,
`tests/battle/victory_music_screen_test.gd::test_lost_with_the_last_foe_fainting_too_no_victory_music`,
`tests/studio/victory_music_look_test.gd::test_the_victory_music_after_the_drain_and_the_experience`

Why: the owner saw it start before a heal of the turn had played. The
reference starts it once the battle's end is handled, after the turn and
its experience.

### BTL-075 After a battle won or fled, a Pokémon that gained a level evolves; never after one lost

Over the battle screen, which closes after the last: from the battle to
each evolution in turn, then to the map.

- **Given** a Pokémon that reached its evolving level, **when** the
  battle is fled, **then** it evolves; lost, it does not.
- **Given** two Pokémon evolving after a battle won, **when** each
  evolves, **then** the battle screen is still open; it closes after.

Tests: `tests/battle/battle_start_end_test.gd::test_after_a_battle_won_or_fled_who_gained_a_level_evolves_not_after_one_lost`,
`tests/battle/battle_start_end_test.gd::test_its_evolutions_come_over_the_battle_screen_which_closes_after_the_last`

Why: the reference keeps the battle from fading back between two
evolutions; it goes from the battle to each, then to the map.

### BTL-182 A Pokémon whose evolution counts critical hits counts them, all in one battle

As the reference's: each critical hit it lands counts; as the battle
ends under the number, its count goes back to 0. Only the player's own
count (BTL-182 to BTL-184): a foe's or an ally's count stays, as the
reference's, whose foe caught keeps none.

- **Given** Farfetch'd's evolution by 3 critical hits, **when** it lands
  2 and the battle ends, **then** its count is 0; 3, it stays 3.
- **Given** a blow not critical, **when** it lands, **then** nothing is
  counted.

Tests: `tests/battle/battle_growth_test.gd::test_critical_hits_count_and_go_back_to_0_under_the_number_as_the_battle_ends`,
`tests/battle/battle_growth_test.gd::test_a_blow_not_critical_counts_no_critical_hit`,
`tests/battle/battle_growth_test.gd::test_a_foe_s_critical_hits_count_not`

### BTL-183 A move's blows, or the foes of a species holding an item knocked out, count for the evolution that asks

- **Given** Primeape's evolution by Rage Fist, **when** it uses Rage Fist
  then another move, **then** one is counted.
- **Given** Bisharp's evolution by Bisharp holding a Leader's Crest,
  **when** it knocks out one without the item, one holding it and a
  Pokémon of another species holding it, **then** one is counted.

Tests: `tests/battle/battle_growth_test.gd::test_the_blows_of_the_condition_s_move_count_not_another_s`,
`tests/battle/battle_growth_test.gd::test_a_foe_of_its_species_holding_its_item_knocked_out_counts`,
`tests/battle/battle_growth_test.gd::test_one_of_the_player_s_knocked_out_by_a_foe_counts_not_for_the_foe`

### BTL-184 HP lost to recoil count while it stands, back to 0 as it faints

As the reference's for Basculin: the HP its recoil took, once it stands;
fainted, by recoil or by a foe, its count goes back to 0.

- **Given** Basculin's evolution by recoil, **when** Double-Edge costs it
  HP, **then** they count; when its recoil knocks it out, the count is 0.

Tests: `tests/battle/battle_growth_test.gd::test_hp_lost_to_recoil_count_while_it_stands_and_go_back_to_0_as_it_faints`,
`tests/battle/battle_growth_test.gd::test_a_recoil_count_goes_back_to_0_as_a_foe_knocks_it_out`,
`tests/battle/battle_growth_test.gd::test_a_foe_s_recoil_counts_not_nor_does_its_faint_take_its_count`

Why: the reference counts the recoil asked, before rounding and Rock
Head's or Magic Guard's; the engine counts the HP lost, as the main games.

### BTL-185 After any battle, each of the player's own whose evolution counts may evolve, without a level

Whatever the result (a defeat leaves none able: none evolves), once:
added to those that gained a level (BTL-075).

- **Given** a Pokémon whose count reached its number, **when** the battle
  is won, **then** it evolves without having gained a level.
- **Given** a battle lost, **when** it ends, **then** the counting
  Pokémon is asked once, a Pokémon that counts nothing not.

Tests: `tests/battle/battle_start_end_test.gd::test_after_a_battle_whose_count_reached_its_number_evolves_and_the_pokerus_spreads`,
`tests/battle/battle_growth_test.gd::test_each_of_the_player_s_own_that_counts_may_evolve_once_whatever_the_result`

Why: the reference asks for Farfetch'd, Primeape and Bisharp, never for
Basculin, which so never evolves after a battle; the engine asks for all
four.

### BTL-186 After any battle, the infected pass the Pokérus on to their neighbours, and who fought may catch it

As the reference's ([the Pokérus](pokemon.md#the-pokérus)): first each of
the party infected as the battle ended infects its two neighbours, the
party a ring, those cured or infected left; then each of the player's own
that was on the field during a turn catches it 3 times in 65,536. Each
strain drawn by the battle's draws.

- **Given** an infected Pokémon third in a party of three, **when** a
  battle ends, **then** the second and the first are infected.
- **Given** a Pokémon that fought, **when** its draw is below 3 in
  65,536, **then** it is infected; cured, never.

Tests: `tests/battle/battle_growth_test.gd::test_after_a_battle_who_fought_draws_the_pokerus_and_the_infected_pass_it_on`,
`tests/party/pokerus_test.gd::test_the_infected_pass_it_on_to_their_two_neighbours_the_party_a_ring`,
`tests/party/pokerus_test.gd::test_one_infected_after_the_battle_passes_it_on_not_one_infected_by_it`,
`tests/party/pokerus_test.gd::test_who_fought_catches_it_3_times_in_65536`,
`tests/battle/battle_start_end_test.gd::test_after_a_battle_whose_count_reached_its_number_evolves_and_the_pokerus_spreads`

### BTL-076 A foe knocked out counts as defeated in the Pokédex, and as beaten for the quests

The Pokédex keeps a count per species, saved; an older save counts none.

- **Given** a wild Flamon knocked out, **when** the battle ends, **then**
  the Pokédex counts one Flamon defeated, and the quests a Flamon seen and
  beaten.

Tests: `tests/battle/battle_start_end_test.gd::test_a_foe_knocked_out_counts_as_seen_defeated_and_beaten`,
`tests/pokedex/pokedex_test.gd::test_saved_and_restored_whole_a_new_game_seeing_nothing`

### BTL-077 Lost, the player has no more Pokémon, drops money, and blacks out

The money: the `battle` config's payout for the badges, × the highest
level in the party, at most what is held. The badges are the trainer's
(see PKM-086).

- **Given** a party whose highest level is 12, no badges and 1,000
  money, **when** the battle is lost, **then** 96 are dropped.

Tests: `tests/battle/battle_start_end_test.gd::test_lost_its_words_then_the_party_healed_where_it_stands`,
`tests/battle/battle_start_end_test.gd::test_lost_money_by_the_badges_payout_and_the_highest_level_at_most_what_is_held`

Why: the reference takes the level of the Pokémon last on the field; the
engine the highest, as the main games. Chosen by Ludovic, 2026-12-04.

### BTL-078 Lost, the player is sent to the return point facing up, the list that started the battle stops, and the defeat's common event runs

The return point is three story values of the `battle` config; the
common event heals, the engine does not. A parallel list stops too.

- **Given** a return point in town and an event's wild battle lost,
  **when** the battle ends, **then** the player stands there facing up,
  the event's next command never runs, and the common event runs.

Tests: `tests/battle/battle_start_end_test.gd::test_a_defeat_sends_the_player_to_the_return_point_list_stopped_common_event_wanted`,
`tests/battle/battle_start_end_test.gd::test_a_list_s_battle_lost_ends_the_list_then_the_common_event_runs_at_the_return_point`,
`tests/battle/battle_start_end_test.gd::test_a_parallel_list_s_battle_lost_ends_that_list_too`

Why: the reference lets the list go on, its event forgotten, on the map
the player was sent to.

### BTL-079 Without a return point, the party is healed where the player stands

A map number with no map is reported in the log.

- **Given** no return point, **when** the battle is lost, **then** the
  three lines, and the party at full HP where it stood.

Tests: `tests/battle/battle_start_end_test.gd::test_lost_its_words_then_the_party_healed_where_it_stands`,
`tests/battle/battle_start_end_test.gd::test_no_return_point_without_a_map_numbered`

Why: a game with no centre is never stuck. Chosen by Ludovic, 2026-12-04.

### BTL-080 A battle that may be lost ends with no words, the party as it is, and the list goes on

- **Given** an event's battle with `can_lose`, **when** it is lost,
  **then** no "blacked out", the party fainted, and the event's next
  command runs.

Tests: `tests/battle/battle_start_end_test.gd::test_a_battle_that_may_be_lost_leaves_the_party_as_it_is`,
`tests/battle/battle_start_end_test.gd::test_a_list_s_battle_that_may_be_lost_lets_it_go_on`

### BTL-106 Blacking out runs the `blacked_out` hook, before the player is sent back

The engine's one moment of a defeat for the rest of the game to act on:
the run hook `blacked_out`, given the battle, once the screen is done,
on the map the player lost on, with or without a return point. A battle
that may be lost runs none. Poison blacking the player out on the map
runs it given null (PKM-162).

- **Given** a wild battle lost with no return point, **then** the hook
  runs once, with the battle.
- **Given** a return point in town, **when** the battle on the field is
  lost, **then** the hook ran with the field shown, before the transfer.
- **Given** a battle with `can_lose`, **when** it is lost, **then** none.

Tests: `tests/battle/battle_start_end_test.gd::test_lost_its_words_then_the_party_healed_where_it_stands`,
`tests/battle/battle_start_end_test.gd::test_a_defeat_sends_the_player_to_the_return_point_list_stopped_common_event_wanted`,
`tests/battle/battle_start_end_test.gd::test_a_battle_that_may_be_lost_leaves_the_party_as_it_is`

Why: the ride, and a game's own systems, end what the player was doing
without the battles knowing them.

### BTL-126 A trainer a variable names fights beside the player in the wild

The `battle` config's `wild_ally_variable`: a story value, its value `n`
naming the trainer `wild_ally_format % n`, 0 none. While it names one,
every wild encounter brings two Pokémon (a single table's draws a pair as
a double's, none twice), and the trainer fights beside the player, two at
a time, as in a trainer's battle (step 8): its Pokémon after the party's,
its AI, a copy of its bag. One wild Pokémon is fought alone. An unknown
trainer, or one with no Pokémon, is logged and the battle fought without
it. In a Studio project the value is variable 36, `trainer_%d`.

Its `wild_second_ally_variable` names a second trainer the same way (in
a Studio project, variable 38): while it names one, the first named or
not, every wild encounter brings three Pokémon, fought three at a time,
the trainers named beside the player (TRN-085). Beside two Pokémon, one
place is left beside the player: the first named comes alone.

- **Given** variable 36 at 5 and `trainer_5` with an Aquamon, **when**
  two wild Pokémon come out, **then** Lou fights beside the player: "Red
  sent out Plainmon! Ace Lou sent out Aquamon!", and the battle is won,
  the party unchanged.
- **Given** the value 0, one wild Pokémon, or an unknown `trainer_7`,
  **when** the battle is played, **then** no ally; the unknown one
  logged.
- **Given** a trainer named, **when** a single table is drawn from,
  **then** two Pokémon of it; none named, one; a table of three, three.
- **Given** variables 36 at 5 and 38 at 6, **when** three wild Pokémon
  come out, **then** Lou and Kim fight beside the player: "Red sent out
  Plainmon!", "Ace Lou sent out Aquamon!" and "Kid Kim sent out
  Leafmon!" in one box, a triple won.
- **Given** 38 alone named, **when** three come out, **then** Kim beside
  the player; **given** both named and two wild Pokémon, **then** Lou
  alone.
- **Given** a second trainer named, the first or not, **when** a single
  table is drawn from, **then** three Pokémon of it.
- **Given** the engine built, **when** its services are linked, **then**
  the encounters ask the battles' `wild_allies`.
- **Given** a Studio project, **when** its maps are imported, **then**
  `battle.json` names variables 36 and 38 and `trainer_%d`.

Tests: `tests/battle/double_trainers_screen_test.gd::test_beside_an_ally_in_the_wild_its_trainer_named_by_a_variable`,
`tests/battle/double_trainers_screen_test.gd::test_no_ally_in_the_wild_for_0_one_foe_or_an_unknown_trainer`,
`tests/wild/tables_test.gd::test_a_trainer_beside_the_player_makes_a_single_table_a_double`,
`tests/battle/triple_allies_screen_test.gd::test_in_the_wild_two_allies_named_fight_three_beside_the_player`,
`tests/battle/triple_allies_screen_test.gd::test_in_the_wild_the_second_ally_alone_or_two_foes_the_first_beside`,
`tests/wild/tables_test.gd::test_a_second_trainer_beside_the_player_makes_a_single_table_a_triple`,
`tests/core/services_test.gd::test_a_wild_encounter_starts_a_battle`,
`tests/studio/maps_configs_test.gd::test_the_battles_switches_and_return_point_go_into_the_battle_config_its_other_fields_kept`

Why: the reference's wild battles read variable 36 (`Allied_Trainer_ID`)
to draw two Pokémon and add the ally's party; with one Pokémon its battle
is a single one, the ally never sent. Variable 38
(`Second_Allied_Trainer_ID`) draws three and adds its party too.

Why: Better than the reference: beside two wild Pokémon with both
trainers named, the reference puts three parties on the player's side
for two places; the engine keeps the second place for the first named.

### BTL-127 The Nuzlocke mode buries the knocked out, locks a zone after its first wild battle, and makes a defeat a blackout

While the `nuzlocke` config's `on_flag` is on, each battle played:
- may not be lost (`can_lose` false) unless `defeat_allowed_flag` is on;
- refuses a revive on a fainted Pokémon, and a ball in a locked zone
  (`wg.bag.catch_locked`, the ball kept);
- at its end, takes each knocked out Pokémon of the party (not an egg) to
  the graveyard, after those buried before, in the party's order, its
  held item back in the bag;
- after a wild battle, locks the zone for every Pokémon met beside the
  player or against it, unless the zone is locked already. With
  `duplicates_free`, a species caught before does not lock it, unless
  this battle caught one.

The zone is the last one entered that shows its banner: a house without
one keeps its town's. The locks, that zone and the graveyard are saved;
a new game has none. Off, nothing changes. In a Studio project the flags
are switch 16 and switch 46, and the map import writes them into
`nuzlocke.json`.

- **Given** the mode on and a party of a knocked out Flamon holding a
  Potion, a Plainmon at 1 HP, an egg at 0 HP and a knocked out Aquamon,
  **when** a battle ends, **then** the party is the Plainmon and the
  egg, the graveyard the Flamon then the Aquamon, and the Potion is in
  the bag; a knocked out Plainmon of a later battle comes after them.
- **Given** the mode off, **when** a battle that may be lost ends with a
  knocked out Pokémon, **then** nothing is buried or locked, and the
  battle may be lost.
- **Given** a trainer battle, then a wild one on the route, **when** each
  ends, **then** only the wild one locks the route; a ball there is
  refused. In a house with no banner it stays refused; in the cave, not.
- **Given** the duplicates clause and an Aquamon caught before, **when**
  one is fought, **then** the zone is not locked; when one is caught,
  it is. Without the clause, it is locked at once.
- **Given** a battle that may be lost, **when** prepared, **then** it may
  not, unless switch 46 is on. A Revive on a fainted one is refused, and
  allowed with the mode off.
- **Given** a wild battle lost by the only Pokémon, **when** played,
  **then** the party is empty, the Pokémon is in the graveyard and the
  zone is locked.
- **Given** a zone locked and a Pokémon buried, **when** saved, reset and
  restored, **then** the reset game has none, and the restored one has
  both back.
- **Given** a Studio project, **when** installed or its maps imported,
  **then** the mode reads switch 16 and switch 46; `nuzlocke.json` keeps
  its other fields.

Tests: `tests/battle/nuzlocke_test.gd::test_the_knocked_out_leave_the_party_for_the_graveyard_after_those_before_items_in_the_bag`,
`tests/battle/nuzlocke_test.gd::test_off_the_mode_buries_none_locks_nothing_changes_no_battle`,
`tests/battle/nuzlocke_test.gd::test_the_first_wild_battle_locks_its_zone_a_trainer_s_does_not`,
`tests/battle/nuzlocke_test.gd::test_with_the_duplicates_clause_a_species_caught_before_locks_only_when_caught_again`,
`tests/battle/nuzlocke_test.gd::test_a_defeat_is_a_blackout_unless_its_flag_allows_it_no_fainted_one_revived`,
`tests/battle/nuzlocke_test.gd::test_a_wild_battle_lost_buries_the_party_and_locks_the_zone`,
`tests/battle/nuzlocke_test.gd::test_its_locks_zone_and_graveyard_are_saved_a_new_game_has_none`,
`tests/studio/nuzlocke_switches_test.gd::test_studio_s_nuzlocke_reads_switches_16_and_46`,
`tests/studio/maps_configs_test.gd::test_the_nuzlocke_switches_go_into_its_config_its_other_fields_kept`

Why: the reference's Nuzlocke, read from its switch 16 and 46, its
zone the last one with a panel. Its rules chosen by Ludovic, 2026-12-14.

Why: Better than the reference: a ball refused in a locked zone is said
in the bag, which stays open, as the other refusals of a ball, rather
than closing the bag and giving the ball back.

### BTL-134 The graveyard parades the buried, the first buried first, then closes by itself

As the reference's Hall of Fame shows them: on a black background, each
buried Pokémon's front picture in grey (each colour's luma) at y 100,
under its window at y 80 saying "In memory of: {name}" (its nickname,
else its species), the words white, centred, with no shadow.
- The first slides from the right (picture x 422, window x 320) to the
  middle (112, 10) in 1 second, then stays 2.
- Each next one slides in while the one in the middle slides out to the
  left (-198, -300), in 1 second, then stays 2.
- The last slides out, 1 second passes, and the screen closes: 3 × n + 2
  seconds for n buried. Keys wait meanwhile.
- The moves are linear; the window's x is a whole number, cut toward 0.

With the mode off or nobody buried, it closes at once. A script's
`show_graveyard()` opens it and waits until it closes. Studio's look
draws the Hall of Fame's black background and text window.

- **Given** a Flamon called Blaze buried, then an Aquamon, **when** the
  graveyard opens, **then** "In memory of: Blaze" then "In memory of:
  Aquamon", both pictures grey; half a second in, Blaze's picture is at
  x 267 and its window at 165; at 3.75 seconds, its picture at -120.5,
  its window at -222, and the Aquamon's picture at 189.5; it closes at
  8 seconds.
- **Given** an Aquamon whose species' name is the key
  `species.aquamon.name`, "Aquamèche" in French, buried, **when** the
  graveyard opens in French, **then** its words name "Aquamèche".
- **Given** the mode off, or nobody buried, **when** it opens, **then** it
  closes at once.
- **Given** a script `await show_graveyard()`, **when** it runs, **then**
  the graveyard shows and the script goes on once it closes.

Tests: `tests/battle/graveyard_screen_test.gd::test_the_graveyard_parades_the_first_buried_first_in_grey_under_its_words`,
`tests/battle/graveyard_screen_test.gd::test_a_buried_one_s_species_is_named_in_the_language_read`,
`tests/battle/graveyard_screen_test.gd::test_each_slides_in_one_second_stays_two_and_the_last_leaves_one_second_before_the_end`,
`tests/battle/graveyard_screen_test.gd::test_with_the_mode_off_or_nobody_buried_it_closes_at_once`,
`tests/battle/graveyard_screen_test.gd::test_show_graveyard_shows_it_and_the_list_waits_until_it_closes`,
`tests/studio/graveyard_look_test.gd::test_studio_s_graveyard_draws_the_hall_of_fame_s_background_and_windows`

Why: the reference shows the graveyard only inside its Hall of Fame; the
engine's Hall of Fame opens this screen between its team and its champion
(HOF-016), and a script shows it alone too, so a game opens it where it
wants.

### BTL-135 Under Heal Block, a battle's heals give nothing, some saying so; the bag's items and Regenerator heal all the same

Every heal of a battle asks one gate, as the reference's: none at full
HP, none under Heal Block unless the bag's or Regenerator's.
- Said, full HP or not, "{pokemon} was prevented from healing due to
  Heal Block!": a heal move's target (Heal Pulse's); Rain Dish and Ice
  Body after their banner, each turn of their weather; Water Absorb,
  Volt Absorb and Dry Skin hit by their type, after their banner, the
  move taken all the same (RCT-004).
- Unsaid, as nothing happened: Leftovers, Grassy Terrain, Dry Skin in
  the rain (no banner), a drain.
- Never refused: the bag's items, Regenerator.

- **Given** Rain Dish under Heal Block in the rain, **when** the turn
  ends, **then** its banner and "…was prevented from healing due to Heal
  Block!", no HP.
- **Given** Leftovers under Heal Block, **when** the turn ends, **then**
  nothing said, no HP.
- **Given** the player's Pokémon under Heal Block, **when** a Potion is
  used on it, **then** it gets its HP back.

Tests: `tests/battle/heal_block_test.gd::test_a_heal_move_s_target_under_heal_block_heals_nothing_full_or_not`,
`tests/battle/heal_block_test.gd::test_rain_dish_and_ice_body_under_heal_block_show_their_banner_and_heal_nothing`,
`tests/battle/heal_block_test.gd::test_water_absorb_volt_absorb_dry_skin_under_heal_block_take_the_move_heal_nothing`,
`tests/battle/heal_block_test.gd::test_a_drain_under_heal_block_heals_nothing_unsaid`,
`tests/battle/heal_block_test.gd::test_leftovers_under_heal_block_give_nothing_unsaid`,
`tests/battle/heal_block_test.gd::test_grassy_terrain_under_heal_block_gives_nothing_unsaid`,
`tests/battle/heal_block_test.gd::test_dry_skin_in_the_rain_under_heal_block_does_nothing_unsaid`,
`tests/battle/heal_block_test.gd::test_regenerator_heals_its_holder_under_heal_block`,
`tests/battle/heal_block_test.gd::test_a_bag_s_potion_heals_under_heal_block`

### BTL-136 A doll takes the blows of another's moves without the `bypasses_substitute` flag

The doll's test: its holder is the target, the user is another, and the
move lacks the flag (Studio's `isAuthentic`, sound moves among them). A
user with Infiltrator goes through it with any move (ABL-070). The blow's damage, at most the
doll's HP, goes to the doll, with no critical hit's nor effectiveness'
words: "The substitute took damage for {pokemon}!"; emptied, the doll
fades, the Pokémon's picture back, "{pokemon}'s substitute faded!". A
one-hit KO move empties it. A multi-hit move's next blows, once it
faded, hit the Pokémon. The blow is kept in the action's blows, as the
doll's. A holder fainting shows its own picture first.

- **Given** the player's Pokémon behind a doll of 1 HP, **when** the foe's
  Tackle hits it, **then** "…'s substitute faded!" and no HP lost.
- **Given** a foe with Infiltrator, **when** its Tackle hits a doll's
  holder, **then** the holder loses HP, the doll none.

Tests: `tests/battle/procedure_substitute_test.gd::test_the_doll_takes_the_others_blows_with_no_effectiveness_words`,
`tests/battle/procedure_substitute_test.gd::test_an_emptied_doll_fades_its_damage_at_most_its_hp_the_pokemon_shown`,
`tests/battle/procedure_substitute_test.gd::test_a_move_with_the_flag_or_an_infiltrator_hits_through_the_doll`,
`tests/battle/procedure_substitute_test.gd::test_the_doll_s_test_meets_another_s_move_without_the_flag`,
`tests/battle/procedure_substitute_test.gd::test_a_one_hit_ko_on_the_doll_empties_it_only`,
`tests/battle/procedure_substitute_test.gd::test_a_multi_hit_move_s_next_blows_hit_the_pokemon_once_its_doll_faded`,
`tests/battle/procedure_substitute_test.gd::test_a_doll_s_holder_fainting_shows_its_own_picture_first`

### BTL-137 Behind a doll, nothing else of the blow follows, and another's statuses and stat changes are kept off

After a blow the doll took, as the reference's but for the drain:
- the move's chain stops there: no added effect, no change to its
  user's stages (Close Combat), no switch (U-turn), no drag (Dragon
  Tail), no grounding (Smack Down); a multi-hit move and a drain go on,
  their statuses meeting the doll;
- nothing after a blow asks (Rattled, Cursed Body, Rocky Helmet, the
  contact abilities);
- no recoil, Struggle's neither (`RECOIL_FROM_A_DOLL` of the formulas);
- a drain gives back its share of the doll's damage (`DRAIN_FROM_A_DOLL`).

Why: Better than the reference: the main games drain HP from a doll since
the third generation; the reference's drains nothing.

Intimidate, no move, still lowers the Attack of a Pokémon behind a doll.

Such a move's status, confusion too, says "But it failed to affect
{pokemon}!"; its stat
changes are refused, unsaid. A status move only changing stages says
"But it failed!". The holder's own moves change its stages.

Why: Better than the reference: after "X used Leer!" on a doll, nothing
is said.

- **Given** a foe behind a doll, **when** Double-Edge hits it, **then**
  its user loses nothing.
- **Given** the player's Pokémon behind a doll, **when** the foe uses
  Thunder Wave, **then** "But it failed to affect…", no paralysis.

Tests: `tests/battle/procedure_substitute_test.gd::test_the_doll_keeps_off_another_s_status_saying_so`,
`tests/battle/procedure_substitute_test.gd::test_the_doll_keeps_off_another_s_stat_changes_its_holder_s_own_kept`,
`tests/battle/procedure_substitute_test.gd::test_a_blow_the_doll_took_carries_neither_its_added_effect_nor_its_user_s_drop`,
`tests/battle/procedure_substitute_test.gd::test_dragon_tail_drags_and_smack_down_grounds_no_one_behind_a_doll`,
`tests/battle/procedure_substitute_test.gd::test_u_turn_switches_no_one_after_a_blow_the_doll_took`,
`tests/battle/procedure_substitute_test.gd::test_a_multi_hit_move_s_added_effect_still_meets_the_doll_as_the_reference`,
`tests/battle/procedure_substitute_test.gd::test_the_doll_keeps_off_another_s_confusion`,
`tests/battle/procedure_substitute_test.gd::test_no_recoil_after_a_blow_the_doll_took_as_the_reference`,
`tests/battle/procedure_substitute_test.gd::test_a_drain_after_a_blow_the_doll_took_heals_from_its_damage_as_the_main_games`,
`tests/battle/procedure_substitute_test.gd::test_intimidate_lowers_a_foe_behind_a_doll_as_the_reference`,
`tests/battle/procedure_substitute_test.gd::test_the_damage_a_recoil_or_a_drain_reads_after_a_doll`

### BTL-138 A doll shows the battle config's doll picture in its Pokémon's place, the Pokémon's own when none

The `battle` config's `substitute_front` (a foe's) and `substitute_back`
(the player's side's): a texture's path or a picture's file, read as the
battle is played unless the battle has its own (`WgBattleSetup`). Its
holder's own move shows the Pokémon, then the doll again. Empty: the
Pokémon's picture stays, the words said all the same. Studio's are its
project's `graphics/pokedex/pokefront/substitute.png` and
`pokeback/substitute.png`; the data import copies them into the game and
names them in its `battle.json`, a name the game set kept.

- **Given** a config naming both pictures, **when** the player's Pokémon
  puts in a doll, **then** the back one shows in its place.

Tests: `tests/battle/substitute_picture_test.gd::test_a_doll_shows_the_battle_s_doll_picture_its_own_when_none`,
`tests/battle/substitute_picture_test.gd::test_play_reads_the_doll_s_pictures_from_the_battle_config`,
`tests/battle/substitute_picture_test.gd::test_studio_s_doll_is_its_project_s_pokemon_pictures_substitute`,
`tests/studio/data_import_test.gd::test_the_doll_s_pictures_copied_into_the_game_named_in_its_battle_config`,
`tests/battle/procedure_substitute_test.gd::test_the_holder_s_own_move_shows_it_then_the_doll_and_leaving_ends_the_doll`

### BTL-139 Heal Pulse does not affect another behind a doll, its flag or not

"It doesn't affect…", as an immune target. Recover heals a doll's holder
all the same.

- **Given** a foe behind a doll, **when** Heal Pulse is used on it,
  **then** no HP back.

Tests: `tests/battle/procedure_substitute_test.gd::test_heal_pulse_does_not_affect_another_behind_a_doll_recover_its_holder`

### BTL-140 No other takes, swaps or eats an item from behind a doll

Thief, Pluck, Trick and their kind, whatever their flag; the holder's own
moves may.

- **Given** a foe holding Leftovers behind a doll, **when** the player's
  Pokémon would take it, **then** the item stays.

Tests: `tests/battle/procedure_substitute_test.gd::test_no_other_takes_or_moves_an_item_from_behind_a_doll`

### BTL-132 A wild encounter of three starts a triple; a horde fights three at a time, a fallen one's place taken by the next

As the reference's: a group of three, or a script's wild battle of
three, fights three at a time; a group of more (a horde of five) puts
them all on the foe's side, its first three on the field, the others
waiting. At the end of a turn, a wild Pokémon that fell is replaced by
one waiting, chosen as the wild's mind weighs it (TRN-040), with "A wild
{name} appeared!"; the battle is won once all have fallen. Trainers
beside the player take the places the three leave. Pokémon ready each
keep what the battle did to them (BTL-109).

- **Given** a horde of Flamon, Birdmon, Icemon, Aquamon and Mudmon,
  **when** its battle starts, **then** "A wild Flamon, Birdmon and Icemon
  appeared!", a triple; once those three fall, "A wild Aquamon
  appeared!" and "A wild Mudmon appeared!", and the battle is won when
  they fall too.
- **Given** three Pokémon ready, **when** the battle is won, **then** each
  has fainted.

Tests: `tests/battle/triple_trainers_screen_test.gd::test_a_horde_of_five_fights_three_at_a_time_a_fallen_one_s_place_taken`,
`tests/battle/triple_trainers_screen_test.gd::test_three_pokemon_ready_each_keeps_what_the_battle_did_to_it`

Why: Better than the reference: a wild Pokémon coming in place of one of
its horde says "{trainer} sent out {pokemon}!" there, with no trainer to
name; here, "A wild {name} appeared!".

### BTL-128 A triple puts three of each side on the field, a move on one next to it reaching the places next to its user

The setup's `triple`: three of each side, places 0 to 2 (`places()` 3).
Two places are next to each other one apart at most, on either side: the
middle reaches every place, an end not the far end. As the reference's
targets:
- a move on one or all next to it (`adjacent_foe`, `adjacent_pokemon`,
  their `adjacent_all_` kinds, `user_or_adjacent_ally`) reaches the
  places next to its user; one on every foe, a random foe, any other, or
  every Pokémon reaches all of them (every Pokémon, its user too,
  BTL-145); `adjacent_ally`, every ally;
- a target that fell leaves the move to the one next to its place on its
  side (the lower place first), else any of that side it may reach; none
  there, the move has none;
- Follow Me draws only the moves of the foes next to its user, and fails
  only when an ally next to it used it this turn; Helping Hand works;
- Reflect and Light Screen cut the damage by the double battle's
  `double_wall_factor`, Aurora Veil by the single battle's `wall_factor`;
- the AI aims a move on one at a place it reaches.

Three come out in one line each side: "A wild {name}, {other} and {third}
appeared!", "Go! {pokemon}, {other}, and {third}!"; a trainer's three,
"{title} {name} sent out {pokemon}, {other}, and {third}!". Beside an ally
or against two trainers, the places are dealt to each trainer's Pokémon
in turn: the player's at the ends, the ally's in the middle; each foe
trainer says its own in one line.

- **Given** a wild triple, **when** it starts, **then** the three foes,
  "A wild Flamon, Aquamon and Icemon appeared!", the player's three, "Go!
  Plainmon, Leafmon, and Birdmon!"; the third at place 2.
- **Given** each kind of move on one, **when** the player at each place
  chooses it, **then** the places next to it are offered (the far end
  never for an end), every ally for `adjacent_ally`.
- **Given** Surf from an end, **when** used, **then** it reaches the two
  foes and the ally next to it; a move on every foe, all three.
- **Given** the middle foe fallen, **when** a move aimed at it is used
  from the middle, **then** the foe at place 0 is hit; from an end with
  the two next to it fallen, none.
- **Given** a foe at the far end as the center of attention, **when** the
  player's end aims at the foe before it, **then** it is not drawn.
- **Given** a trainer of three, **when** the battle starts, **then** "Triplets
  Mia sent out Flamon, Aquamon, and Icemon!"; won, the money of three
  places.
- **Given** an ally beside the player, **when** a triple starts, **then**
  the player's first two at the ends, the ally's first in the middle.

Tests: `tests/battle/triple_battle_test.gd::test_three_of_each_side_come_each_side_in_one_line`,
`tests/battle/triple_battle_test.gd::test_a_move_on_one_next_to_it_is_offered_the_places_next_to_its_user`,
`tests/battle/triple_battle_test.gd::test_a_move_on_several_reaches_those_next_to_its_user_or_all`,
`tests/battle/triple_battle_test.gd::test_a_fallen_target_gives_way_to_the_one_next_to_its_place_then_any_in_reach`,
`tests/battle/triple_battle_test.gd::test_the_center_of_attention_draws_only_the_moves_of_those_next_to_it`,
`tests/battle/triple_battle_test.gd::test_follow_me_and_helping_hand_work_in_a_triple_follow_me_once_beside`,
`tests/battle/triple_battle_test.gd::test_reflect_in_a_triple_by_the_double_s_factor_aurora_veil_by_the_single_s`,
`tests/battle/triple_battle_test.gd::test_a_foe_at_an_end_aims_only_at_the_places_next_to_it`,
`tests/battle/triple_battle_test.gd::test_a_trainer_sends_three_in_one_line_and_wins_three_places_money`,
`tests/battle/triple_battle_test.gd::test_beside_an_ally_the_places_are_dealt_in_turn_its_own_in_the_middle`,
`tests/studio/triple_words_test.gd::test_a_triple_s_words_are_studio_s_lines`

Why: the reference's triple: its places next to each other one apart,
its targets, its fallback to the place next to the one aimed at, its
places dealt to each trainer in turn, its lines for three.

Why: Better than the reference: its walls cut a triple's damage as a
single battle's; the main games' Reflect and Light Screen, as a double
battle's (Bulbapedia and Poképédia saying so, the fandom wiki silent).
Aurora Veil, which no main game has in a triple, keeps the reference's.

### BTL-129 A triple's end may shift to the middle, and one left on each side, two places apart, both do

In a triple, the player's Pokémon at an end may shift to the middle as its
action (`WgBattleChoice.shift()`, `WgBattle.can_shift()`): never from the
middle, nor while an effect holds it in (Wrap, Mean Look), asking says
nothing; refused, it chooses again. A shift goes after the switches, the
items and the Mega Evolutions, before any move whatever its priority; two
shifts by speed. "{pokemon} moved to the center!" (a foe's, a wild one's
too, "The opposing {pokemon} moved to the center!"): it takes the middle
and the middle's Pokémon, fainted or not, its place; fainted first,
nothing. Both have just shifted until the turn's end: a move of the one
that shifted aimed at its own new place has no target. At a triple's
turn's end, with one Pokémon on the field on each side, two places apart,
both shift to the middle, the player's first, its words said; while the
player has one to send in, once it is in.

Ally Switch: its user and the one ally next to it change places, "{pokemon}
and {other} switched places!"; with no ally next to it, or two (a
triple's middle), "But it failed!"; in a row, drawn as Protect (MOV-128).
Neither has shifted. The screen
shows both moves (a `swap` event, BTL-130).

- **Given** a triple, **when** the player's first shifts, **then**
  "Plainmon moved to the center!", Leafmon at place 0, Plainmon in the
  middle; the far end's then takes the middle back the other way.
- **Given** the middle, a held end, a fainted one or a double, **when** a
  shift is asked, **then** it may not; nothing is said asking.
- **Given** a shift, a switch and a faster move of priority 5, **when** the
  turn is ordered, **then** the switch, the shift, then the move; two
  shifts by speed.
- **Given** a foe's shift, **when** done, **then** "The opposing Flamon moved
  to the center!".
- **Given** one that just shifted, **when** it aims at its own new place,
  **then** its move has no target; elsewhere, its target as ever.
- **Given** one Pokémon on each side at places 0 and 2, **when** the turn
  ends, **then** both shift to the middle, the player's first; one place
  apart, two on a side, a double: none moves; the player's last one on the
  field fallen, once the next one is sent in.
- **Given** Ally Switch in a double, **when** used, **then** both change
  places, "Plainmon and Leafmon switched places!", and the screen shows
  each at the other's place, its bar at once; from a triple's middle or
  alone, "But it failed!"; from a triple's end, with the middle.

Tests: `tests/battle/triple_shift_test.gd::test_an_end_shifts_to_the_middle_and_the_middle_to_that_end`,
`tests/battle/triple_shift_test.gd::test_both_have_just_shifted_until_the_turn_s_end`,
`tests/battle/triple_shift_test.gd::test_a_foe_s_shift_and_a_wild_one_s_is_the_opposing_one_s`,
`tests/battle/triple_shift_test.gd::test_only_an_end_of_a_triple_not_held_may_shift`,
`tests/battle/triple_shift_test.gd::test_a_shift_goes_after_a_switch_before_any_move_two_by_speed`,
`tests/battle/triple_shift_test.gd::test_a_fainted_one_does_not_shift_with_the_middle_fainted_it_does`,
`tests/battle/triple_shift_test.gd::test_one_just_shifted_aims_at_no_one_at_its_own_new_place`,
`tests/battle/triple_shift_test.gd::test_one_left_on_each_side_two_places_apart_both_shift_to_the_middle`,
`tests/battle/triple_shift_test.gd::test_one_place_apart_or_more_than_one_on_a_side_none_moves`,
`tests/battle/triple_shift_test.gd::test_while_the_player_has_one_to_send_in_none_shifts_at_the_turn_s_end`,
`tests/battle/triple_shift_test.gd::test_the_player_s_next_one_sent_in_then_both_shift_to_the_middle`,
`tests/battle/triple_shift_test.gd::test_two_of_the_player_s_to_send_in_none_shifts_before_both_are`,
`tests/battle/triple_shift_test.gd::test_ally_switch_swaps_its_user_and_the_one_ally_beside_it`,
`tests/battle/triple_shift_test.gd::test_ally_switch_fails_from_a_triple_s_middle_or_alone`,
`tests/battle/double_screen_test.gd::test_ally_switch_blurs_each_picture_into_the_other_s_its_bar_at_once`,
`tests/studio/triple_words_test.gd::test_a_shift_s_and_ally_switch_s_words_are_studio_s_lines`

Why: the reference's Shift, its order, its words, its "just shifted"
target, its centering at a turn's end; its Ally Switch with one ally next
to it.
Why: Better than the reference: an ally trainer's Pokémon beside the
player shifts with the player's words; the reference calls it "the
opposing" one.
Why: the reference leaves a Shift's order against a switch, an item or a
Mega Evolution to its sort (each says the other goes first); the engine
plays the Shift after them, as the Shift's own comparison says.
Why: before any move, as the reference's comparison with a move (a Shift
ranks as priority 7 there; its priority of 0 only groups the actions for
the priority items). Of the wikis, Bulbapedia alone gives an order
(shifting at priority 0, after the faster moves); fandom and Poképédia say
only that it takes the turn. With one wiki of three, the engine keeps the
reference's order.

### BTL-130 A triple's screen: six places where the reference puts them, the targets three a row, the X key's Shift

In a triple each of the six places has its picture, its bar and its
banners where the reference puts them (`triple_anchors`, `triple_bars`,
`triple_banners`, by slot `side + 2 × place`): the player's Pokémon at
(45, 160), (110, 180) and (175, 200), the foes' at (130, 110), (195, 130)
and (260, 150); the player's bars at (2, 193), (108, 196) and (214, 199),
the foes' at (2, 5), (108, 8) and (214, 11); the player's banners at
(2, 59), (2, 94) and (2, 129), the foes' at (177, 80), (177, 115) and
(177, 150). The player's picture as the battle starts stands as a
double's. In the engine's look, each bar is compact (`compact()`): 104
wide, its gauges and its name 30 narrower, no HP in figures. No camera
moves.

The targets: three a row, the foes on top, the player's below, each left
to right as they stand, those the move cannot reach dimmed. Left and
right go one place on, from a row's end to the other row; up and down go
to the other row.

The `battle` config's `description_action` (X) is a triple's Shift, not
the last item: the one choosing, at an end, the decision sound, then it
shifts (`WgBattleChoice.shift()`); at the middle, nothing; one that may
not shift, the sound and nothing more.

A Shift, after its words: the one moving called back, then the middle's
if it stands; the one moving sent out at the middle, then the other at
its old place if it stands. Ally Switch, before its words: the picture
at the user's old place blurs in blocks, from 1 pixel to 10 in 0.25 s,
becomes its ally's, and back in 0.25 s; then the one at the ally's old
place becomes the user's. Each bar shows its place's Pokémon at once.

- **Given** a wild triple, **when** all six are out, **then** each
  picture and bar at its place, each bar 104 wide without HP in figures;
  Pound from the left: the six targets, Flamon, Birdmon and Icemon above,
  the far foe, the user and the far ally dimmed.
- **Given** a triple, **when** its screen opens, **then** the player's
  picture where a double's stands.
- **Given** the menu, **then** the player's three bars hidden, the foes'
  shown; the bars' key shows the player's three.
- **Given** an ability's banner for each place, **then** each at its
  place; a ball at the foe at the far end, thrown from the player's
  first place's height, at that foe.
- **Given** the targets, **when** right, left, up or down is pressed from
  each, **then** right from the top row's end the bottom row's start,
  left from the first the last; up and down the other row.
- **Given** Plainmon at the left choosing, **when** X is pressed, **then**
  the decision sound and Aquamon chooses; at the middle, X does nothing;
  the turn played, "Plainmon moved to the center!", its picture and bar
  at the middle.
- **Given** a Shift, **when** shown, **then** two calls back, then two
  sendings out, each with its cry, each at its new place; the middle
  fainted, one of each, its old place empty; a foe's, out of its ball
  at its place, with no throw; each bar at the HP it showed, even if
  hit later in the turn.
- **Given** Ally Switch, **when** shown, **then** the picture at the
  user's old place blurs first, then the other, 1 second in all, each
  the other's at the end, with no ball; each bar its place's Pokémon,
  at the HP shown so far; with the ally not shown, at once.

Tests: `tests/battle/triple_screen_test.gd::test_each_of_the_six_at_the_reference_s_place_its_bar_compact`,
`tests/battle/triple_screen_test.gd::test_the_player_s_picture_stands_as_a_double_s`,
`tests/battle/triple_screen_test.gd::test_the_cursor_goes_round_the_six_as_the_reference_s`,
`tests/battle/triple_screen_test.gd::test_the_x_key_shifts_an_end_s_pokemon_never_the_middle_s`,
`tests/battle/triple_screen_test.gd::test_a_held_end_s_x_key_sounds_and_nothing_more`,
`tests/battle/triple_screen_test.gd::test_a_shift_calls_both_back_then_sends_them_out_at_their_new_places`,
`tests/battle/triple_screen_test.gd::test_a_shift_to_a_fainted_middle_sends_out_only_the_one_moving`,
`tests/battle/triple_screen_test.gd::test_ally_switch_blurs_each_picture_in_blocks_the_ally_s_first`,
`tests/battle/triple_screen_test.gd::test_a_foe_s_shift_comes_out_of_its_balls_with_no_throw`,
`tests/battle/triple_screen_test.gd::test_the_player_s_three_bars_hidden_while_choosing_shown_on_the_bars_key`,
`tests/battle/triple_screen_test.gd::test_each_place_s_banner_at_the_reference_s_place`,
`tests/battle/triple_screen_test.gd::test_a_ball_at_the_foe_at_the_far_end_goes_there`,
`tests/studio/triple_words_test.gd::test_the_shift_button_s_word_is_studio_s_line`,
`tests/battle/double_screen_test.gd::test_ally_switch_blurs_each_picture_into_the_other_s_its_bar_at_once`,
`tests/battle/double_screen_test.gd::test_ally_switch_with_an_ally_not_shown_moves_its_bar_at_the_hp_shown`

Why: the reference's triple: its places, its targets' grid and how its
cursor goes round, its X key's Shift, its Shift's calls back and
sendings out, its Ally Switch's mosaic.
Why: the engine's own look, Ludovic's choice of 2026-12-15: compact bars
without figures, the banners as the reference's, no camera.
Why: Better than the reference: after Ally Switch, its bars keep the
Pokémon each showed until their next change; here each shows its
place's Pokémon at once.

### BTL-108 A battle's result turns its story flag on and the others off

The `battle` config's `result_flags`: a flag for each result (`won`,
`lost`, `fled`, `caught`, `blown_away`, `foe_fled`), two results may
share one. Once a
battle is played, the flag of its result is on and every other listed is
off, before the player is sent back. A battle not played changes none; no
flags listed, nothing changes. The battles service's `ended` is then
emitted with the result (TRN-075).

- **Given** the four flags on, **when** a battle is won, fled or lost
  (one that may be lost), **then** only the won, fled or lost flag is on.
- **Given** the won flag on, **when** the foe is caught, **then** only
  the caught flag is on.
- **Given** no flags listed and one on, **when** a battle is won,
  **then** it stays on.
- **Given** the won flag on, **when** a battle's screen never shows,
  **then** it stays on and `ended` is not emitted.

Tests: `tests/battle/battle_start_end_test.gd::test_a_battle_s_result_turns_its_flag_on_and_the_others_off`,
`tests/battle/battle_start_end_test.gd::test_no_result_flags_leave_the_story_as_it_is`,
`tests/battle/battle_start_end_test.gd::test_a_battle_its_screen_never_showed_turns_no_flag_and_ends_nothing`,
`tests/battle/battle_screen_test.gd::test_a_ball_from_the_bag_catches_the_pokemon_its_entry_its_nickname_then_the_party`

Why: a list branches on how its battle ended, as the reference's events
do on its switches. In the reference a catch leaves the result unset, so
only its catch switch is on; the engine gives it its own result.

### BTL-109 A wild battle against a Pokémon ready fights it, which keeps what the battle did to it

`start_wild`'s `pokemon`: a Pokémon a script made or kept, fought instead
of one made from the species; its HP, status and PP after the battle are
its own.

- **Given** a level 5 Flamon ready, **when** the player wins against it,
  **then** that Flamon has 0 HP.

Tests: `tests/battle/battle_start_end_test.gd::test_a_wild_battle_against_a_pokemon_ready_fights_that_pokemon_itself`

Why: the reference's scripts start a wild battle against a Pokémon they
keep (a quest's, healed or not between tries), and its battle fights that
Pokémon itself.

## Ended at once

What the debug tools' keys ask of the battle screen (DBG-080).

### BTL-270 A battle ended at once ends from the player's choice; asked while a turn plays, at the next one

- **Given** the menu, the moves or the targets shown, **when** the end is
  asked, **then** at once.
- **Given** the battle's first words playing, **when** a flight then a
  defeat are asked, **then** the words end, then the player flees: the
  first asked.

Tests: `tests/debug/battle_tools_test.gd::test_a_key_flees_from_the_target_where_running_away_is_refused`,
`tests/debug/battle_tools_test.gd::test_a_key_loses_and_blacks_the_player_out`,
`tests/debug/battle_tools_test.gd::test_a_key_pressed_while_the_turn_plays_waits_for_the_next_choice`

### BTL-271 Won at once, no experience is gained; a trainer says its words and gives its money

- **Given** a trainer of two Pokémon of level 50 and of money 10, **when**
  its battle is won at once, **then** its words, $500.

Tests: `tests/debug/battle_tools_test.gd::test_a_key_wins_with_no_experience`,
`tests/debug/battle_tools_test.gd::test_a_key_wins_a_trainer_s_battle_with_its_words_and_its_money`

Why: no foe was knocked out; the reference gives none either.

### BTL-272 Lost at once, the player blacks out as in any defeat; fled at once, it gets away even where it could not run

- **Given** a battle one cannot run from, **when** it is fled at once,
  **then** "You got away safely!".

Tests: `tests/debug/battle_tools_test.gd::test_a_key_loses_and_blacks_the_player_out`,
`tests/debug/battle_tools_test.gd::test_a_key_flees_from_the_target_where_running_away_is_refused`

### BTL-273 Caught at once, the first foe standing is caught in a Poké Ball the bag does not lose; the buzzer in a battle no ball may catch in

A trainer's battle, balls forbidden, a species no ball catches, no room in
the party nor in the boxes: the battle goes on. What only stops a ball for
now does not: two foes standing (the first is caught, the battle ends),
one out of sight, a zone the Nuzlocke mode locked.

- **Given** a foe of full HP, **when** it is caught at once, **then** it
  joins the party, in a `poke_ball`.
- **Given** two foes standing in a locked zone, **when** one is caught at
  once, **then** the first joins the party and the battle is over.

Tests: `tests/debug/battle_tools_test.gd::test_a_key_catches_a_foe_of_full_hp_the_bag_untouched`,
`tests/debug/battle_tools_test.gd::test_of_two_foes_standing_the_first_is_caught_a_locked_zone_too`,
`tests/debug/battle_tools_test.gd::test_where_no_ball_catches_the_buzzer_then_the_battle_goes_on`,
`tests/debug/battle_tools_test.gd::test_a_species_no_ball_catches_the_buzzer_too`,
`tests/debug/battle_tools_test.gd::test_with_no_room_for_it_the_buzzer_too`

### BTL-290 One made to leave as the battle starts is replaced before the first turn

An item or an ability of the first ones out may make one leave (Eject
Pack on an Intimidate): once the battle has started, the foe's trainer
sends another, the player is asked who comes in; the first turn follows.

- **Given** the player's first holding Eject Pack and a foe with
  Intimidate, **when** the battle starts, **then** a replacement is asked,
  the turn still 0; once given, the first choice is asked.

Tests: `tests/battle/later_items_test.gd::test_eject_pack_answers_an_intimidate_as_the_battle_starts`

## Choosing whom to revive

### BTL-310 The turn waits while the player chooses whom to revive

`needs()` is `{kind: revive, battler}`, `battler` the one that used
Revival Blessing (MOV-445); `replace()` answers with a fainted one's index,
then the turn goes on. The battle screen opens the party screen in its
`battle_item` mode, which can't be left, each place noted able or not; with
no party screen, the first fainted is revived.

- **Given** the move used, **when** the player presses cancel or picks one
  standing, **then** the screen stays; a fainted one picked, it is revived
  and the foe acts.

Tests: `tests/battle/lasting_moves_test.gd::test_revival_blessing_waits_for_the_player_to_choose_a_fainted_one`,
`tests/battle/revive_screen_test.gd::test_the_player_chooses_a_fainted_one_on_the_party_screen`,
`tests/battle/revive_screen_test.gd::test_the_party_screen_notes_who_can_be`,
`tests/battle/revive_screen_test.gd::test_with_no_party_screen_the_first_fainted_is_revived`,
`tests/battle/revive_screen_test.gd::test_a_screen_freed_as_it_asks_lets_its_battle_go`

## A generation's types, items, weather and abilities

What the `rules` config's `generation` (FND-060) changes in a battle, each
rule a field of its own; "the engine's" is what a game without a generation
has.

### BTL-353 An Electric type is paralysed up to the fifth generation

`electric_paralysis_immunity`. Thunder Wave still does nothing to a Ground type.

- **Given** generation 5, **when** a Spark hits an Electric type, **then** it
  may be paralysed; from the sixth, never.

Tests: `tests/battle/generation_rules_test.gd::test_an_electric_type_is_paralysed_up_to_the_fifth`

### BTL-354 A powder reaches a Grass type up to the fifth generation

`grass_powder_immunity`: the powder moves, Effect Spore, and Rage Powder, which
draws a Grass type's move.

- **Given** generation 5, **when** Sleep Powder is used on a Grass type,
  **then** it sleeps; from the sixth, no effect.

Tests: `tests/battle/generation_rules_test.gd::test_a_powder_reaches_a_grass_type_up_to_the_fifth`,
`tests/battle/generation_rules_test.gd::test_effect_spore_and_rage_powder_follow_the_powders`

### BTL-355 A Ghost type is held in, and may fail to run away, up to the fifth generation

`ghosts_escape`: by Mean Look and its kind, No Retreat, a binding move or an
ability; its running away goes by its Speed, as another's. The AI knows it.

- **Given** generation 5 and Mean Look on a Ghost type, **when** it is switched,
  **then** it can't escape; from the sixth, it leaves.

Tests: `tests/battle/generation_rules_test.gd::test_a_ghost_is_held_in_up_to_the_fifth`,
`tests/battle/generation_rules_test.gd::test_a_ghost_runs_away_by_its_speed_up_to_the_fifth`,
`tests/battle/generation_rules_test.gd::test_no_retreat_holds_a_ghost_up_to_the_fifth`

### BTL-356 An ability's weather has no end up to the fifth generation

`ability_weather_ends`; a move's still ends, and another weather replaces it.

- **Given** generation 5, **when** a Pokémon with Drizzle comes in, **then** it
  rains until another weather comes; from the sixth, 5 turns, 8 with a Damp Rock.

Tests: `tests/battle/generation_rules_test.gd::test_an_ability_s_weather_has_no_end_up_to_the_fifth`,
`tests/battle/generation_rules_test.gd::test_orichalcum_pulse_and_sand_spit_s_weather_follow_the_rule`

### BTL-357 A gem strengthens its move by half in the fifth generation

`gem_factor`.

- **Given** generation 5, **when** a Normal Gem's holder uses Tackle, **then**
  ×1.5; from the sixth, ×1.3.

Tests: `tests/battle/generation_rules_test.gd::test_a_gem_is_stronger_in_the_fifth`

### BTL-358 Soul Dew raises the special stats of Latios and Latias by half up to the sixth generation

`soul_dew_stats`; their moves then keep their power. From the seventh, the
engine's (HLD-080).

- **Given** generation 6, **when** a Latias holds it, **then** its Special
  Attack and Special Defense ×1.5.

Tests: `tests/battle/generation_rules_test.gd::test_soul_dew_raises_both_special_stats_of_the_two_up_to_the_sixth`

### BTL-359 Figy Berry and its kind give an eighth at half the HP, then a half, then a third at a quarter

`flavor_berry_part` and `flavor_berry_at`. Gluttony has them eaten at half the
HP in any.

- **Given** generation 6, **when** its holder falls to half its HP, **then** an
  eighth back; in the seventh, at a quarter, a half; from the eighth, a third.

Tests: `tests/battle/generation_rules_test.gd::test_figy_berry_gives_and_is_eaten_by_generation`

### BTL-360 Snow Warning brings snow in the ninth generation

`snow_warning_snow`; hail before.

- **Given** generation 9, **when** its holder comes in, **then** snow.

Tests: `tests/battle/generation_abilities_test.gd::test_snow_warning_brings_snow_in_the_ninth`

### BTL-361 Protean and Libero act once each time their holder comes in, in the ninth generation

`protean_once`; before, at each move. A move of its type alone already is not
counted.

- **Given** generation 9, **when** its holder uses Water Gun then Ember, **then**
  it stays Water; back after it left, it changes again.

Tests: `tests/battle/generation_abilities_test.gd::test_protean_and_libero_act_once_each_time_they_come_in_in_the_ninth`

### BTL-362 Battle Bond raises three stats once a battle in the ninth generation

`battle_bond_stats`: its banner, then Attack, Special Attack and Speed +1, no
form, whatever the species; before, the form (ABL-062).

- **Given** generation 9, **when** its holder knocks a foe out, the battle
  going on, **then** the three rise; at the next, nothing.

Tests: `tests/battle/generation_abilities_test.gd::test_battle_bond_raises_three_stats_once_a_battle_in_the_ninth`,
`tests/battle/generation_abilities_test.gd::test_battle_bond_in_the_ninth_needs_its_own_knock_out_and_a_battle_going_on`

### BTL-363 Intrepid Sword and Dauntless Shield act each time their holder comes in, in the eighth generation

`entry_stage_each_time`; once a battle in the ninth (ABL-205). Supersweet Syrup
stays once a battle.

- **Given** generation 8, **when** its holder leaves and comes back, **then**
  its Attack rises again.

Tests: `tests/battle/generation_abilities_test.gd::test_the_sword_and_the_shield_act_each_time_in_the_eighth`

### BTL-364 Transistor strengthens Electric moves by half in the eighth generation

`transistor_factor`; ×1.3 in the ninth (ABL-191).

- **Given** generation 8, **when** its holder uses Thunder Shock, **then** ×1.5.

Tests: `tests/battle/generation_abilities_test.gd::test_transistor_is_stronger_in_the_eighth`

### BTL-365 A Disguise broken costs no HP in the seventh generation

`disguise_hurts`; an eighth of the max HP from the eighth (ABL-121).

- **Given** generation 7, **when** a blow breaks it, **then** its holder keeps
  its HP and changes its form.

Tests: `tests/battle/generation_abilities_test.gd::test_disguise_costs_nothing_in_the_seventh`

### BTL-366 Moody draws accuracy and evasion up to the seventh generation

`moody_accuracy`; from the eighth, the five other stats only.

- **Given** generation 8, **when** the turns end, **then** neither ever moves.

Tests: `tests/battle/generation_abilities_test.gd::test_moody_leaves_accuracy_and_evasion_out_from_the_eighth`

### BTL-367 Intimidate frightens Inner Focus, Oblivious, Own Tempo and Scrappy, and leaves Rattled still, up to the seventh generation

`intimidate_kept_out` and `rattled_by_intimidate`. From the eighth, the four
keep their Attack (ABL-013) and Rattled gains Speed. Guard Dog is the same in any.

- **Given** generation 7, **when** Intimidate comes in on Own Tempo, **then**
  its Attack falls; on Rattled, its Attack falls and its Speed stays.

Tests: `tests/battle/generation_abilities_test.gd::test_intimidate_frightens_four_abilities_up_to_the_seventh`,
`tests/battle/generation_abilities_test.gd::test_rattled_gains_speed_from_intimidate_from_the_eighth`

### BTL-368 Gale Wings acts at any HP in the sixth generation

`gale_wings_full_hp`; at full HP only from the seventh (ABL-049).

- **Given** generation 6 and its holder at 1 HP, **when** it uses Wing Attack,
  **then** priority +1.

Tests: `tests/battle/generation_abilities_test.gd::test_gale_wings_acts_at_any_hp_in_the_sixth`

### BTL-369 Prankster's status moves reach a Dark type up to the sixth generation

`prankster_dark_immunity`; not from the seventh (ABL-050).

- **Given** generation 6, **when** its holder uses Growl on a Dark type,
  **then** its Attack falls.

Tests: `tests/battle/generation_abilities_test.gd::test_prankster_reaches_a_dark_type_up_to_the_sixth`

### BTL-370 Parental Bond's second blow hits half as hard in the sixth generation

`parental_bond_factor`; a quarter from the seventh (ABL-172).

- **Given** generation 6, **when** its holder uses Tackle, **then** the second
  blow does half of the first.

Tests: `tests/battle/generation_abilities_test.gd::test_parental_bond_s_second_blow_is_half_as_hard_in_the_sixth`

## The Safari

A wild battle with `WgBattleSetup.safari` on (feature 53): the wild
Pokémon is not fought, but baited, muddied and caught. A visit
(`Wildgrass.safari`, from BTL-331) makes every wild battle one.

### BTL-320 A Safari battle has the wild Pokémon alone on the field, the party out of it

"A wild {name} appeared!", then the player chooses; nothing of theirs is
sent out: no ability, no weather, no experience, no HP or PP changed.

- **Given** a Safari battle, **when** it starts, **then** the Flamon comes
  out, the player's side empty; one whose party has fainted is played all
  the same.
- **Given** a party's Pokémon poisoned at 7 HP, **when** the battle is
  over, **then** it is as it was.

Tests: `tests/battle/safari_battle_test.gd::test_the_wild_pokemon_appears_alone_and_the_party_stays_out`,
`tests/battle/safari_battle_test.gd::test_any_other_battle_has_no_safari_stages`,
`tests/battle/safari_battle_test.gd::test_a_party_with_none_able_to_fight_plays_it_all_the_same`,
`tests/battle/safari_screen_test.gd::test_run_ends_it_and_the_party_leaves_as_it_entered`

### BTL-321 Bait makes the Pokémon easier to catch, and nine times in ten readier to flee

`WgBattleChoice.bait()`: the catch stage up by 1, and by the `safari`
config's `side_effect_chance` (0.9) the flee stage up by 1; else "The wild
{pokemon} is busy eating!".

- **Given** the other effect, **when** bait is thrown, **then** "You throw
  a bait at the wild Flamon!", both stages at 1; without it, the flee stage
  at 0 and the Pokémon eats.

Tests: `tests/battle/safari_battle_test.gd::test_the_bait_makes_it_easier_to_catch_and_readier_to_flee_most_times`,
`tests/battle/safari_battle_test.gd::test_the_bait_without_its_other_effect_the_pokemon_eats`,
`tests/battle/safari_battle_test.gd::test_the_other_effect_comes_nine_times_in_ten`

### BTL-322 Mud makes the Pokémon less ready to flee, and nine times in ten harder to catch

`WgBattleChoice.mud()`: the flee stage down by 1, and by the same chance the
catch stage down by 1; else "The wild {pokemon} is beside itself with
anger!".

- **Given** the other effect, **when** mud is thrown, **then** "You throw
  mud at the wild Flamon!", both stages at −1; without it, the catch stage
  at 0 and the Pokémon is angry.

Tests: `tests/battle/safari_battle_test.gd::test_the_mud_makes_it_less_ready_to_flee_and_harder_to_catch_most_times`,
`tests/battle/safari_battle_test.gd::test_the_mud_without_its_other_effect_the_pokemon_is_angry`

### BTL-323 The two stages stop at −6 and +6

A stage multiplies its rate by `(2 + s) / 2`, or `2 / (2 − s)` below 0.

- **Given** eight baits, **when** thrown, **then** both stages at 6; mud
  fourteen times after, at −6.

Tests: `tests/battle/safari_battle_test.gd::test_the_stages_stop_at_six_either_way`,
`tests/battle/safari_battle_test.gd::test_a_stage_multiplies_by_halves_up_and_divides_down`

Why: Better than the reference, whose limit is thrown away. Chosen by
Ludovic, 2026-12-24.

### BTL-324 After each throw that does not catch, the Pokémon flees or watches

Its flee rate is `(255 − catch rate + base Speed) / 2`, rounded down,
between 1 and 255, times its stage, between them again; it flees when a
draw from 0 to 254 is at most that: "The wild {pokemon} flees!", the battle
over, `foe_fled`. Else "The wild {pokemon} watches you carefully…" and the
player chooses again.

- **Given** a catch rate of 45 and a Speed of 100, **when** asked, **then**
  155; 77.5 at stage −2, 255 at stage 6.

Tests: `tests/battle/safari_battle_test.gd::test_it_flees_by_its_catch_rate_and_its_speed_at_the_flee_stage`,
`tests/battle/safari_battle_test.gd::test_after_a_throw_it_flees_and_the_battle_ends`,
`tests/battle/safari_battle_test.gd::test_or_watches_and_the_player_chooses_again`,
`tests/battle/safari_battle_test.gd::test_nothing_more_is_thrown_before_the_pokemon_answers`

### BTL-325 The `safari` config's ball is thrown from the bag, no other item; none left, the Pokémon flees

`ball` (`safari_ball`), thrown and refused as in any battle (CAT-012 and
on). With none left, "You have no Safari Balls left!", then the Pokémon
flees.

- **Given** five balls, **when** one is thrown and broken out of, **then**
  four left and the Pokémon answers; caught, the battle is over.
- **Given** none, **when** thrown, **then** said, and `foe_fled`.
- **Given** a Poké Ball or a move chosen, **then** nothing is used.

Tests: `tests/battle/safari_battle_test.gd::test_a_ball_leaves_the_bag_and_the_pokemon_answers_if_it_breaks_free`,
`tests/battle/safari_battle_test.gd::test_a_ball_that_holds_ends_the_battle`,
`tests/battle/safari_battle_test.gd::test_with_no_ball_left_it_is_said_and_the_pokemon_flees`,
`tests/battle/safari_battle_test.gd::test_no_other_item_nor_a_move_is_used`,
`tests/battle/safari_battle_test.gd::test_a_ball_refused_as_anywhere_stays_and_the_player_chooses_again`,
`tests/battle/safari_battle_test.gd::test_the_game_s_config_names_another_ball`,
`tests/battle/safari_screen_test.gd::test_the_ball_catches_and_the_pokemon_joins_the_party`

### BTL-326 Running away from a Safari battle always works

- **Given** the `no_escape_flag` on, or `can_flee` off, **when** the player
  runs, **then** "You got away safely!", `fled`.

Tests: `tests/battle/safari_battle_test.gd::test_running_away_always_works`,
`tests/battle/safari_screen_test.gd::test_run_works_in_a_place_nobody_flees_from`

### BTL-327 The menu offers BALL, BAIT, MUD and RUN, "What will {player} do?" beside it

The battle screen's `safari_menu_texts`; the player's picture stays.

- **Given** a Safari battle of Red, **when** they choose, **then** the four
  words, "What will Red do?", no bar of the player's. Cancel does nothing.

Tests: `tests/battle/safari_screen_test.gd::test_the_menu_offers_ball_bait_mud_and_run_to_the_player`,
`tests/battle/safari_screen_test.gd::test_cancel_on_the_menu_changes_nothing`

### BTL-328 The last item's key and the bars' key say how many Safari Balls are left

- **Given** five balls, **when** either key is pressed on the menu, **then**
  "You have 5 Safari Balls left!" and the menu again; none, "You have no
  Safari Balls left!".

Tests: `tests/battle/safari_screen_test.gd::test_the_last_item_s_key_and_the_bars_key_say_how_many_balls_are_left`

Why: The reference says it on the bars' key only, the other buzzing.

### BTL-329 The bait and the mud fly in an arc from the player's hand

In 0.5 s, 64 high, the picture's frames (one under the other, each as wide
as high) in turn, then still 0.4 s; the player's picture plays its throw, a
frame each 0.1 s, then stands again. The pictures are the setup's
`bait_picture` and `mud_picture`, else the `safari` config's; none, a plain
round shape.

- **Given** a bait's picture of seven frames, **when** thrown, **then** it
  ends on the Pokémon at its seventh, higher on its way, and is gone.

Tests: `tests/battle/safari_screen_test.gd::test_the_bait_flies_in_an_arc_from_the_player_to_the_pokemon`,
`tests/battle/safari_screen_test.gd::test_the_mud_without_a_picture_is_a_plain_round_shape`,
`tests/battle/safari_screen_test.gd::test_the_player_s_picture_plays_its_throw_then_stands_again`,
`tests/battle/safari_screen_test.gd::test_the_pictures_thrown_are_the_config_s_unless_the_battle_gives_its_own`

### BTL-330 `start_wild()` plays a Safari battle for a Pokémon found with `safari`

One against one: its `others` and the player's allies stay out of it.

- **Given** `{species: flamon, safari: true}` with another beside it,
  **when** started, **then** a Safari battle against the Flamon alone;
  without `safari`, a wild battle as ever.

Tests: `tests/battle/safari_screen_test.gd::test_a_wild_battle_is_a_safari_one_only_if_asked_and_one_against_one`

### BTL-331 `Wildgrass.safari.enter()` begins a visit: its Safari Balls in the bag, its steps to walk

30 balls and 500 steps (the `safari` config's `balls` and `steps`) unless
told; 0 steps, no limit. Refused, logged, during a visit or if the bag
cannot take the balls. `WgEventSafari` enters or leaves from an event's
list, which goes on at once.

- **Given** no visit, **when** `enter(12, 40)`, **then** 12 balls in the
  bag, 12 balls and 40 steps left, `entered` told; `enter()`, 30 and 500.
- **Given** a bag holding 20 of an item at most, **when** 21 are to be
  given, **then** no visit and none given.

Tests: `tests/safari/safari_test.gd::test_entering_gives_the_balls_and_steps_asked_or_the_config_s`,
`tests/safari/safari_test.gd::test_a_second_visit_or_balls_the_bag_cannot_take_are_refused`,
`tests/safari/safari_test.gd::test_the_command_enters_with_what_it_says_then_leaves`

Why: The reference leaves the visit to each game's events. 30 balls are
every main game's; 500 steps most of theirs (600 in FireRed and
LeafGreen). Chosen by Ludovic, 2026-12-24.

### BTL-332 A visit's end takes back the balls left of those it gave

By `leave()`, at once, unsaid, the player where they stand; or by its own
end (BTL-334, BTL-335). Then `ended` tells why: `left`, `steps` or
`balls`.

- **Given** 3 balls of the player's and 10 given, **when** 4 are thrown
  and the player leaves, **then** 3 in the bag; 2 found in the zone, kept
  too.

Tests: `tests/safari/safari_test.gd::test_leaving_takes_back_the_balls_left_of_those_given_only`

### BTL-333 Every wild battle of a visit is a Safari one

- **Given** a visit, **when** `start_wild()`, **then** a Safari battle,
  unless found with `safari` false; the visit over, a wild battle as ever.

Tests: `tests/safari/safari_test.gd::test_a_wild_battle_of_a_visit_is_a_safari_one`

### BTL-334 A visit ends at its last step

The steps counted are the player's own walk's (`traveller_stepped`): not a
jump, a slide, nor one while a script runs. At the last, after what else
the step plays (the Repel, poison, a hatching), no wild battle starts: the
config's `end_text` is said, then the player goes through a fade to its
`exit_map` and `exit_cell`, facing down. No exit, or one with no map
(logged): they stay.

- **Given** a visit of one step and an exit, **when** the player walks it,
  **then** the balls taken back, "Your Safari Game is over!", the exit,
  `ended` told `steps`.
- **Given** the message up, **when** the game quits, **then** no transfer
  starts.

Tests: `tests/safari/safari_test.gd::test_the_message_closed_as_the_game_quits_sends_the_player_nowhere_at_once`,
`tests/safari/safari_test.gd::test_only_counted_steps_of_a_visit_with_a_limit_count`,
`tests/safari/safari_test.gd::test_the_last_step_s_end_is_said_the_balls_back_the_player_at_the_exit`,
`tests/safari/safari_test.gd::test_no_wild_battle_starts_on_the_last_step`,
`tests/safari/safari_test.gd::test_an_exit_with_no_map_is_said_the_player_staying`

### BTL-335 A visit ends once the battle of its last ball is over

The same end, `ended` told `balls`. Sent to the exit, the player leaves the
event list under way, which stops, as after a defeat.

- **Given** one ball left of those given, **when** it catches, **then** the
  end as the battle is over; the player ran away instead, the visit goes on.

Tests: `tests/safari/safari_test.gd::test_the_battle_of_the_last_ball_over_the_visit_ends`,
`tests/safari/safari_test.gd::test_the_end_stops_the_event_list_the_player_sent_away`

Why: As the main games; the reference lets the player go on and only says
so at the next throw. Chosen by Ludovic, 2026-12-24.

### BTL-336 Blacking out ends the visit, unsaid

On the `blacked_out` hook (BTL-106): the balls taken back, `ended` told
`left`, the player going where a defeat sends them.

- **Given** a visit, **when** the player blacks out, **then** no visit, no
  ball given left, nothing said.

Tests: `tests/safari/safari_test.gd::test_a_black_out_ends_the_visit_unsaid`

### BTL-337 A visit is saved with the game

- **Given** a visit with 1 step left, **when** saved and loaded, **then**
  the same steps and balls; its end still to play if it was; a new game or
  an older file, none.

Tests: `tests/safari/safari_test.gd::test_the_save_keeps_the_visit_and_a_new_game_has_none`

### BTL-338 The `safari` config's `mode_variable` at `mode_number` makes every wild battle a Safari one

A story value the game may set itself; no visit then: no ball given, no
step counted, no end. A visit holds it at `mode_number`, and its end puts it
back to 0. Without a `mode_variable`, nothing is read nor written.
`in_zone()` tells either.

- **Given** the variable at 5 and no visit, **when** a wild battle starts,
  **then** a Safari one; 600 steps later, nothing ended; the variable at 1,
  a wild battle as ever.
- **Given** a visit, **when** it begins, then ends, **then** 5, then 0.

Tests: `tests/safari/safari_test.gd::test_a_mode_set_by_the_game_has_safari_battles_no_step_counted_no_end`,
`tests/safari/safari_test.gd::test_a_visit_holds_the_mode_then_puts_it_back_to_0`
