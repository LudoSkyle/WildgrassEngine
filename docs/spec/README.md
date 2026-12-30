# The spec

What the engine does today, domain by domain, and why where it chose. The
spec is the truth: each requirement is proven by its tests, and a page
stands on its own, with no link to a design.

- `docs/spec/`: what the engine does today. A feature changes its page in
  the pull request that changes the code.
- `docs/design/`: proposals not built yet. Once the feature is merged and
  its spec page updated, its design goes to `docs/design/archive/`.
- `docs/wiki/`: how to use the engine, for those who make a game.
- `CONTRIBUTING.md`: how we work on the engine.

A page, `docs/spec/<domain>.md`:

```markdown
# Trainers

This page states what the engine does for trainers today, and why where it
differs from the reference. (Links to its wiki pages.)

## A part of the domain

### TRN-014 The money won stops at the bag's most

- **Given** a bag 20 below `max_money`, **when** a trainer giving 50 is
  beaten, **then** the bag holds `max_money`.

Tests: `tests/battle/trainer_screen_test.gd::test_the_money_won_stops_at_the_bag_s_most`

Why: the reference adds the money with no limit; the main games have one.
```

- One requirement: one behaviour a player or a game sees, that could have
  been decided otherwise, in a short sentence. Not the formulas: they stay
  in the code.
- Its ID: the page's prefix and three digits. Never renumbered nor reused:
  a requirement removed leaves its number.
- One scenario or two, "Given … when … then …".
- `Tests:` the tests that prove it, `file::function`.
- `Why:` when the engine differs from the reference, or a choice was made:
  "the reference does X; we do Y, because …", with who chose and when
  ("Chosen by Ludovic, <date>." or "Chosen <date>.").
- A requirement another page owns keeps its ID and heading, its body only
  "See MAP-012." (or several IDs): the subject goes to the page that owns
  its mechanism.
- `## Pending: …`: requirements of a pull request not merged yet, with
  `Tests: none yet.`; they get their tests as it is merged.

`python3 tools/check_spec.py` checks the pages (the CI runs it): their
first lines, the headings and IDs, a scenario and a test for each
requirement, that each test cited exists, that each ID named and each ID a
pointer names is a requirement, that no link leads to a design, and that
each page is listed below.

Domains with a page:

| Page | Prefix | What it states |
|---|---|---|
| [Foundation](foundation.md) | FND | the autoload and its services, configs, data read at start, screens, hooks, the log |
| [Texts](texts.md) | TXT | the engine's words as keys, the language, placeholders |
| [Maps](maps.md) | MAP | maps, doors, linked maps, tiles |
| [Moving](moving.md) | MVE | walkers, the player, characters, talking to them, followers, life on the maps |
| [Messages](messages.md) | MSG | the box, questions and numbers, what the player faces, the events' messages |
| [Story](story.md) | STY | flags, values and conditions |
| [Events](events.md) | EVT | an event's pages, lists of commands, common events, the screen |
| [Event scripts](event-scripts.md) | SCR | scripts, emotions, quests, a Studio project's events and scripts |
| [Bag](bag.md) | BAG | items, the bag and its screen, berry trees |
| [Shops](shops.md) | SHP | buying in shops, limited shops' stocks |
| [Save](save.md) | SAV | slots, files, the save's parts and screens |
| [Menus](menus.md) | MNU | the pause menu, options, title, introduction, naming, crossfades |
| [Controls](controls.md) | CTL | the joypad every game gets, the player's keys, the controls screen |
| [Debug](debug.md) | DBG | the debug tools and the log's levels |
| [Pokémon](pokemon.md) | PKM | species, natures, a Pokémon and the party, growing, zones, eggs |
| [Pokédex](pokedex.md) | DEX | seen and caught, the Pokédexes, the list and the entry |
| [Party screens](party-screens.md) | PTY | the party screen and the summary |
| [Boxes](boxes.md) | BOX | the PC's boxes |
| [The PC](pc.md) | PCS | the PC's box screen, the items kept at the PC |
| [Mystery gifts](mystery-gifts.md) | GFT | gifts of items, Pokémon and eggs received once, by a code or from a source |
| [Mining](mining.md) | MIN | the mining game: the wall, its items and irons, the tools, a game and its record |
| [Hall of Fame](hall-of-fame.md) | HOF | the victories registered and saved, the scene that shows one |
| [Games](games.md) | GAM | the small games: the picture puzzle, the slot machine |
| [Riding](riding.md) | RID | the water, surfing, the bikes |
| [Wild encounters](encounters.md) | ENC | where, how often and who comes out, the Repel, the tools |
| [Battles](battles.md) | BTL | a battle one against one, its turn, screen and end |
| [Moves](moves.md) | MOV | the moves' common procedures |
| [Catching](catching.md) | CAT | the bag in battle, balls, a Pokémon caught |
| [Weather and terrain](weather-and-terrain.md) | WTR | the weather and terrains in battle |
| [Abilities](abilities.md) | ABL | abilities in battle |
| [Abilities that react](ability-reactions.md) | RCT | abilities that keep something off or answer a blow |
| [Held items](held-items.md) | HLD | items held in battle |
| [Trainers](trainers.md) | TRN | trainers, their sight, battle and AI |
| [Sound](sound.md) | SND | sounds, music, volumes |
| [Time and weather](time-and-weather.md) | TIM | the hour, day and night, tones, outside, the weather on the maps |
| [Lights](lights.md) | LGT | a dark map, lights that follow its characters |
| [Studio layer](studio.md) | STU | a Studio project: the layer, its configs, words, texts and data |
| [Studio maps](studio-maps.md) | SMP | a Studio project's maps and their events' commands |
| [Studio look](studio-look.md) | SLK | Studio's fonts, windowskins, message box and place banner |
| [Studio screens](studio-screens.md) | SSC | how Studio's look draws the engine's screens |
