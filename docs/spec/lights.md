# Lights

This page states what the engine does for dynamic lights, a dark map with
lights that follow its characters, and why where it differs from the
reference. How to use them: the wiki's
[Light a dark map](../wiki/Light-a-dark-map.md).

## The service

### LGT-001 Started, the map goes dark and lights are added on characters

`Wildgrass.lights.start()` darkens the map; `add()` puts a light on a
character and gives its number, from 0, in the order added. `switch()`
shows or hides one; `light()` gives it.

- **Given** the lights started, **when** three lights are added, **then**
  they are numbers 0, 1 and 2, each with its character, kind, animation,
  ticks and scale; there is no light 3 nor -1.
- **Given** a light, **when** it is switched off, then on, **then** it is
  hidden, then shown; a number that is no light changes nothing.

Tests: `tests/lights/lights_test.gd::test_add_gives_minus_two_until_started_and_minus_one_for_what_is_not_there`,
`tests/lights/lights_test.gd::test_switch_shows_or_hides_a_light`

### LGT-002 A light that cannot be added gives -1, and -2 while the dark does not show

As the reference: `NOT_FOUND` (-1) for a kind, an animation or a
character that does not exist; `NOT_STARTED` (-2) before `start()`, and
while a start waits for its warp.

- **Given** the lights not started, **when** a light is added, **then** it
  gives -2; started, a kind or an animation out of the config's lists, a
  follower or an event that is not there gives -1.

Tests: `tests/lights/lights_test.gd::test_add_gives_minus_two_until_started_and_minus_one_for_what_is_not_there`,
`tests/lights/lights_test.gd::test_start_after_warp_starts_at_the_end_of_a_warp_not_of_a_crossing`

### LGT-003 A light's character is the player, a follower or an event of the map now

0 is the player, -n the n-th follower in line, n the event of id n on the
current map. The number is looked up again as it is drawn, never kept: a
warp frees the events.

- **Given** an event 3 and two followers, **when** the characters are
  asked, **then** 0 is the player, -1 and -2 the followers, 3 the event;
  -3 and 4 are none. A follower taken out of the line moves the next one
  up; an event taken off the map is none; after a warp, an event of the
  map left is none.

Tests: `tests/lights/lights_test.gd::test_a_light_s_character_is_the_player_a_follower_or_an_event_of_the_map`

## A light

### LGT-004 The kinds and animations are the reference's, from the `lights` config

Three kinds: a large light (`circle_320`), a flash light turned the way
its character faces, with a colour picture (`flash_light_mask`,
`flash_light_color`), a small light (`circle_96`), their pictures under
`graphics/particles/dynamic_light/`. Three animations: steady; a flame,
its zoom `0.70 + 0.05 cos(6.28 i / 120)` and its opacity
`240 + int(15 cos(6.28 i / 120))` over 120 ticks; a light breathing, its
zoom `0.95 + 0.05 cos(6.28 i / 120)`. As the reference's, the wave turns by
6.28, not 2π, and the opacity drops its fraction toward 0. A game gives its
own in its `lights` config; a kind without a mode or a mask, or an
animation without its two lists of numbers, gives the defaults back,
said.

- **Given** the defaults, **when** they are read, **then** the flame's
  zoom is 0.75 at 0 and its opacity 226 at 60.
- **Given** a config with a kind of mode `around`, **when** it is read,
  **then** a problem is said and the three kinds are the reference's.

Tests: `tests/lights/lights_test.gd::test_the_default_kinds_and_animations_are_the_reference_s`,
`tests/lights/lights_test.gd::test_a_config_s_wrong_kind_or_animation_gives_back_the_defaults`

### LGT-005 A light ticks 60 times a second, its ticks moving on while it is hidden

Each tick, as the reference's, the zoom and opacity ticks move on, each
looping over its own list, then a light shown takes that tick's zoom (times
its scale) and opacity. Hidden, its ticks still move on; it takes them as
it shows again. The lights wait while the map stands still (a battle, a
screen of its own) and while they wait for a warp; the time waited is not
made up after.

- **Given** a light of zooms 1, 2, 3 at tick 1, **when** it ticks, **then**
  it shows zoom 3; hidden, a tick changes nothing it shows; shown again,
  the next tick shows zoom 2.
- **Given** the map standing still, **when** three ticks' time passes,
  **then** the lights have not moved.

Tests: `tests/lights/lights_test.gd::test_a_light_steps_its_ticks_before_showing_them_and_on_while_hidden`,
`tests/lights/lights_test.gd::test_the_lights_tick_sixty_times_a_second_unless_the_map_stands_still`,
`tests/lights/lights_test.gd::test_the_lights_wait_while_the_map_stands_still_and_read_the_lights_config`

### LGT-006 Every light can grow, and ends on the scale it grows to

`scale_to(scale, ticks)` grows a light in even steps, one each tick it is
shown; below one tick it is at once. Every light can grow, its scale 1 by
default, where the reference grows only a light of a second type: at 1
they are the same.

Why: Better than the reference: it ends on its target, as a load puts it,
where the reference's stops one step short.

- **Given** a light at scale 1.5, **when** it grows to 2.5 in 4 ticks,
  **then** its scale goes 1.75, 2, 2.25, 2.5 and stays; hidden, it does not
  grow; at once, it is there.

Tests: `tests/lights/lights_test.gd::test_a_light_grows_to_its_target_in_even_steps_while_shown`

### LGT-007 A light is drawn above its character's foot, a flash light turned its way

Its place is the bottom middle of its character's cell, lifted with it (a
jump, a bob, a scene's `look_offset`), on the screen in whole pixels, then
raised 8 pixels, a flash light 12. A centred light is drawn from its
centre; a flash light from its bottom middle, turned the way its character
faces: up 0°, down 180°, left a quarter turn back, right a quarter turn on.

- **Given** a centred light and a flash light on the player facing left,
  **when** they are drawn, **then** the first is 8 pixels above the foot,
  the second 12, turned back a quarter, at the flame's zoom and opacity.

Tests: `tests/lights/lights_test.gd::test_each_light_is_drawn_above_its_character_s_foot_and_turned_its_way`

### LGT-008 The dark is the lights' own screen laid on the map with the reference's blend

The lights are drawn on a black screen of their own, each with its
opacity, then laid on the map as the reference's blend: the map times
twice the lights' colour less one, kept above 0. White leaves the map as
it is; mid-grey and darker is black. It is drawn over the screen's tone,
under the pictures, and is in a photo of the map; it shows only while the
lights are shown.

- **Given** the lights started, **when** they are drawn, **then** the dark
  shows the lights' screen through that blend on canvas layer 15, in the
  map's picture; stopped, it is gone.

Tests: `tests/lights/lights_test.gd::test_the_dark_is_the_lights_screen_laid_with_the_reference_s_blend`

### LGT-009 A light's colour picture is drawn in the map, under or over its character

As the reference's, at full opacity, with its light's zoom and turn: a
flash light's is over everything on the map but its turn up, where it is
just under its character. A centred light's is drawn 8 pixels lower, under
its character.

- **Given** a flash light on the player facing left, **when** it is drawn,
  **then** its colour is over the walkers; facing up, it is under the
  player.

Tests: `tests/lights/lights_test.gd::test_a_flash_light_s_colour_is_drawn_in_the_map_under_or_over_its_character`,
`tests/lights/lights_test.gd::test_a_centred_light_s_colour_is_drawn_lower_under_its_character`,
`tests/lights/lights_test.gd::test_the_view_makes_its_sprites_again_as_lights_are_added_or_cleared`

### LGT-010 A light whose character is gone is hidden until it is back

A light off is hidden. A light whose character is not on the map now (an
event of a map left, a follower not shown) is hidden too, its number kept,
and shows again as its character is back.

Why: Better than the reference: the reference keeps drawing it at the old
event's place on the new map.

- **Given** a light on event 4, **when** the event leaves the map, **then**
  the light and its colour are hidden; back, they show.

Tests: `tests/lights/lights_test.gd::test_a_light_off_or_whose_character_is_gone_is_hidden_and_held_while_still`

### LGT-011 A light's pictures are read once, a missing one said once

Its pictures are under the graphics folder (`wildgrass/paths/graphics`).

- **Given** a kind whose picture is missing, **when** it is read twice,
  **then** it is said once; a kind with no colour reads none, saying
  nothing.

Tests: `tests/lights/lights_test.gd::test_a_light_s_picture_is_read_once_and_a_missing_one_said_once`

## Warps and the save

### LGT-012 A start or a stop may wait for the end of the next warp

`start_after_warp(then)` starts the lights at the end of the next warp or
reload, not of a crossing, then calls `then`, which adds them;
`stop_after_warp()` holds the lights still where they are, then stops them
there. Meanwhile the lights already shown hold still. At each warp's end
the lights take a tick, as the reference's. `start()` clears what was
running; `stop()` clears the lights and the dark, and a start waiting.
The function is let go once called or stopped.

- **Given** a start waiting, **when** the player crosses to a neighbour
  map, **then** nothing starts; **when** a warp ends, **then** the lights
  start and `then` adds its light.
- **Given** the lights stopping after a warp, **when** the warp ends,
  **then** they are stopped, none left.

Tests: `tests/lights/lights_test.gd::test_start_after_warp_starts_at_the_end_of_a_warp_not_of_a_crossing`,
`tests/lights/lights_test.gd::test_stop_after_warp_holds_the_lights_then_stops_them_at_the_warp_s_end`,
`tests/lights/lights_test.gd::test_stop_clears_the_lights_and_the_dark_and_start_clears_what_ran`,
`tests/lights/lights_test.gd::test_a_start_after_a_warp_lets_go_of_its_function_once_called_or_stopped`

### LGT-013 The lights are saved as they were added

The save part `lights` keeps each light as it was added (its character,
kind, animation and first ticks), shown or not, and the scale it grows to.
Loaded, the lights saved are started again, each at its number, its
character there or not; a light of a kind or an animation the config lacks
is left. Nothing saved, the map is not dark. A new game, and going back to
the title, clear them.

- **Given** two lights, one off, one growing to 3, **when** the game is
  saved and loaded, **then** both are back, the first off at its first
  ticks, the second at scale 3.

Tests: `tests/lights/lights_test.gd::test_the_save_part_starts_again_the_lights_as_they_were_added`,
`tests/lights/lights_test.gd::test_the_lights_are_a_part_of_the_save_after_the_map_and_cleared_at_the_title`

## Studio

### LGT-014 Studio's scripts call the lights by Studio's words

`dynamic_light`, for both `dynamic_light` and `<module>::DynamicLight`:
`start()`, or `start(func(dl))` waiting for the end of the next warp then
calling the function with these words; `stop()`, `stop_delay()`,
`started()`; `add(character, kind, animation, zoom_tick, opacity_tick,
scale)`, Studio's `type:` of a growing light left out; `switch_on(n)`,
`switch_off(n)`; `light_sprite(n)`, a light with `on`, `update()` and
`scale_to(scale, ticks)`, or null; `saved(n)`, light `n` as the save keeps
it, or null. Without the lights, `dynamic_light` is null.

- **Given** a script `dynamic_light.start(func(dl): dl.add(0, 2, 2, 0, 0,
  0.45))`, **when** the next warp ends, **then** a light on the player
  grows to 0.45.
- **Given** light 0 shown, **when** a script says
  `dynamic_light.switch_off(0)`, **then** `light_sprite(0).on` is false.

Tests: `tests/studio/script_context_lights_test.gd::test_start_adds_lights_on_the_player_and_events_and_says_it_started`,
`tests/studio/script_context_lights_test.gd::test_start_with_a_callable_adds_its_lights_at_the_end_of_the_next_warp`,
`tests/studio/script_context_lights_test.gd::test_switch_on_and_off_show_a_light_and_light_sprite_tells_and_steps_it`,
`tests/studio/script_context_lights_test.gd::test_scale_to_grows_a_light_over_its_ticks_or_at_once`,
`tests/studio/script_context_lights_test.gd::test_saved_gives_a_light_as_the_game_keeps_it_or_null`,
`tests/studio/script_context_lights_test.gd::test_stop_clears_the_lights_and_stop_delay_waits_for_the_warp`,
`tests/studio/script_context_lights_test.gd::test_without_lights_the_word_is_null`

### LGT-015 The import copies every picture of the lights

The look's import copies Studio's `graphics/particles/dynamic_light/`
whole into the game's `graphics/particles/dynamic_light/`, as no particle
names these pictures: the default kinds' and a game's own.

- **Given** a Studio project with `circle_320`, `flash_light_mask` and
  `wall_light_48` in that folder, **when** the look is imported, **then**
  the three are in the game's.

Tests: `tests/studio/script_context_lights_test.gd::test_the_look_s_import_copies_every_dynamic_light_picture`

### LGT-016 Flash's flag grows the player's lights until the player leaves the map

The `lights` config's `flash_flag` (empty: none): as it turns on, each
light of the player's (character 0) grows `flash_scale` times (2) in
`flash_ticks` even steps (30), the zoom multiplied, as `scale_to()` takes
its steps; a light of the player's added while it holds is grown at once,
another character's never. As it turns off, back at once. A warp onto
another map clears it; a crossing into a neighbour (which it lights then),
a transfer onto the same map, a reload and a load keep it, a load giving
the growth back at once though the map comes back before the lights. A wrong `flash_scale` (0 or less) or `flash_ticks` (below 0)
gives back 2 and 30, said in the log.

- **Given** the flag `flash` and lights on the player and on event 7,
  **when** the flag turns on, **then** the player's grows 1.5 in two
  ticks, 2 in four; event 7's stays 1; a light of the player's added then
  is 2 at once; the flag cleared, 1 at once.
- **Given** the flag on in the cave, **when** the player crosses into a
  neighbour, is transferred onto the cave again or the cave reloads,
  **then** it holds; **when** a warp onto another map ends, **then** it is
  cleared.
- **Given** a game saved in the lit cave, **when** it is loaded from
  another map, **then** the flag holds and the player's light is grown;
  leaving the cave then clears it.

Tests: `tests/lights/flash_test.gd::test_a_light_s_flash_grows_in_even_steps_its_zoom_multiplied`,
`tests/lights/flash_test.gd::test_the_flag_grows_the_player_s_lights_only_in_the_config_s_ticks`,
`tests/lights/flash_test.gd::test_a_warp_onto_another_map_clears_the_flag_the_same_map_or_a_crossing_keeps_it`,
`tests/lights/flash_test.gd::test_a_game_loaded_in_a_lit_cave_keeps_flash_though_the_map_comes_back_first`,
`tests/lights/flash_test.gd::test_a_load_gives_the_flash_back_at_once_and_no_flag_grows_nothing`,
`tests/lights/flash_test.gd::test_a_wrong_flash_scale_or_ticks_gives_back_two_and_thirty`

Why: the reference's Flash (common event 27) sets switch 55 with a screen
flash and nothing reads it; the main games light the cave until the
player leaves it. The owner chose the player's light grown, until the map
is left (design 42).

### LGT-017 Studio's switch 55 is Flash's flag, written by the import

The Studio layer gives the `lights` config's `flash_flag` `switch_55`, as
its common event 27 sets it; the import writes it into `lights.json`, its
other fields kept: an imported game runs without the layer.

- **Given** the layer installed, **then** the `lights` config's
  `flash_flag` is `switch_55`.
- **Given** a game's `lights.json` with its `flash_scale`, **when** the
  import writes it, **then** its `flash_scale` stays and its
  `flash_flag` is `switch_55`.

Tests: `tests/studio/surfing_test.gd::test_studio_s_surfing_events_are_the_ride_config_s`,
`tests/studio/maps_configs_test.gd::test_flash_s_switch_goes_into_the_lights_config_its_other_fields_kept`
