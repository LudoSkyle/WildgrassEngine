# Feature 29 — Growing: levels, moves learnt, evolution

Status: implemented.

A Pokémon of the party gains a level, sees its stats grow, learns the moves
of that level, and may evolve; a TM teaches a move, an evolution stone
makes it evolve, a Rare Candy gives it levels. As the reference's: its
steps, screens, words and sounds; better where it is wrong (below).

Not here: experience from battles (with battles: it will call the same
`grow`), trades and their evolutions (with trading), eggs hatching, the
move reminder and tutors, Exp. Candies (`exp_give`), Mega Evolution
(`gemme` conditions are never true, as in the reference outside battle).
Pokémon Mirage has none of this yet: nothing of it changes.

## In steps (one PR each, in this order)

1. **Levels**: `level_up()`, `Wildgrass.party.grow()`, the stats window.
2. **Learning a move**: `Wildgrass.party.teach()` and its screen.
3. **TMs** (`tech`): taught from the bag, a third note on the party screen.
4. **Evolution**, then **stones** (`stone`): its conditions, its scene.
5. **Rare Candy** (`level_increase`): how many, each level grown.

## 1. Levels

- `WgPokemon.level_up() -> Dictionary`: one level more, not past the level
  limit (the `pokemon` config's `max_level`); its experience that level's;
  `{before, after}`, the six stats (max HP first) before and after; the HP
  lost stays lost (a fainted one stays at 0). Empty at the limit.
- `Wildgrass.party.grow(pokemon, levels := 1, options := {})`, a
  coroutine, for each level: `level_up()`; the `level_up` sound (a jingle);
  the message (`grew_text`, `{pokemon}` `{level}`); the `level_up` screen,
  the stats as "new (+gain)", closed by confirm only; the moves of that
  level taught (step 2); then whether it evolves by level (step 4), the
  player may cancel. A level that cannot be gained still checks the
  evolution, as the reference's (a Pokémon at the limit may evolve).
- Friendship per level gained by experience (+5 under 100, +4 under 200, +3
  after; ×2 caught in a Luxury Ball, ×1.5 holding a Soothe Bell): with
  battles. A Rare Candy gives its own (step 5).
- The message waits for the jingle: held as it shows (`page_shown`), until
  the `level_up` sound ends.
- **The `level_up` screen** (replaceable, `WgLevelUpScreen`): `pokemon`,
  `before`, `after`; the Pokémon's icon (its first drawing) and name, the
  six stats' words (`stat_texts`), each "new (+gain)"; confirm closes it,
  cancel does nothing, as the reference's. One step, as the reference's
  (Ludovic's choice). Studio's look (`WgStudioLevelUpScreen`):
  `windowskins/message` cut by the generic builder, 140×180, 2 px from the
  right edge on the bottom (178, 60); inside its margins the icon moving as
  on the party screen, the nickname 34 px right of it, then a row of 16 px
  a stat from below the icon, its words left, "new (+gain)" right in colour
  1. Not checked against a capture of Studio yet.
- Words: `wg.party.grew` (Studio's 22:128, the Rare Candy's; its battles'
  18:62 comes with battles), `wg.stats.*` (22:121-126). Studio's
  `levelUp` music effect: the `level_up` sound.

## 2. Learning a move

- `Wildgrass.party.teach(pokemon, move) -> bool`, a coroutine, true if
  learnt:
  - fewer than four moves: learnt, "{pokemon} learned {move}!" (22:106);
  - four: "wants to learn {move}, already knows four moves… replace?"
    (22:99), Yes or No; Yes: the `move_teaching` screen, "Which move should
    be forgotten?" (22:100); a move chosen turns green, "You're good with
    having it forget {move}?" (11:313); Yes: "1, 2, and… Ta-da! {pokemon}
    forgot how to use {old}. And… learned {move}!" (22:101), the move in its
    place, full PP; No: back to the choice. No, the new move or cancel:
    "Give up on learning {move}?" (22:102); Yes: "{pokemon} did not learn
    {move}." (22:103); No: the screen again.
  - a move it knows already: false, nothing said.
- HMs may be forgotten, as the reference's (Ludovic's choice); the `party`
  config's `kept_moves` (none) lists moves that may not be: chosen, the
  buzzer, back to choosing.
- A message said while a screen is open over the message box shows on
  top: the box comes back above (feature 4); the reference's flow opens
  its screen between two messages.
- The new move's PP full; growing a level teaches that level's moves, in
  order, each by `teach`.
- `moves_at(level)` of a form: its moves learnt by level at that level
  exactly, in its order; `evolution_moves()`: those learnt by evolving.
- **The `move_teaching` screen** (replaceable, `WgMoveTeachingScreen`,
  `choose()` returns the index of a known move, -1 for the new one or
  cancel; `mark(index)`, `refuse()`): the Pokémon (name, gender,
  front picture), the move under the cursor's type, category, power,
  accuracy and description, the new move ("New Move!", its name, type, PP)
  and the four known in a 2×2 grid; up from the grid's top row goes to the
  new move, down from it to the first; left and right in a row, not round;
  cursor sounds. Studio's look (`WgStudioMoveTeachingScreen`):
  `skill_learn/skill_learn` at (3, 8), `move_selector` at each known
  move's corner (28, 156), (174, 156), (28, 188), (174, 188) less 8, green
  when marked, `new_move_selector` at (96, 131), `types_<language>`,
  `skill_categories`, over the blurred screen; PP as "pp / most", the
  words "PP" apart; "New Move!" blinks (the reference left it to do). Not
  checked against a capture of Studio yet.

## 3. TMs (`tech`)

- An item of kind `tech` names its move (`data.move`); its name shown is
  "TM01 Work Up" (its name, then its move's). The Studio layer writes it
  `{text:100012:N} {text:100006:M}`, M the move's Studio number; a label of
  several Studio lines is kept as their words joined by spaces, in each
  language.
- Used on a Pokémon (`Wildgrass.item_effects.tech()`): not an egg, and its
  form learns the move by TM (its list of TMs only: Ludovic's choice; the
  reference takes any move it learns but by breeding); one that knows the
  move already: `can` says null, "learned", in its list or not, as the
  reference's. Taught by `teach()`; used up
  only if learnt and the item is consumed (none of Studio's sample is).
- **The party screen's notes** gain a third state: a use with `notes` (a
  TM, a stone: `wg.party.apt`, `not_apt`, `learned`, Studio's 22:143, 144,
  142) says them, kinds `able`, `unable`, `learned` (Studio's colours 1, 2,
  3); other items Able / Unable (22:140, 141) as before, a `can` saying
  null coloured as learned, as the reference's. The place keeps the kind
  shown (`note_kind`).
- A use with `stays` (a TM) leaves the party screen open after it worked,
  while the bag holds one more (an item not consumed: always); its notes
  are told again. Cancel goes back to the bag; those used are taken.

## 4. Evolution

- `Wildgrass.party.evolution_of(pokemon, reason := &"level", given := &"")`:
  the first evolution of its form's list whose conditions all hold,
  `{species, form, conditions}`; `{}` if none, or for an egg. Which list:
  the `party` config's `evolutions_of`, `own_or_zero` (its own, else form
  0's when it has none: Studio's `isUseForm0WhenNoEvolutionData`, the
  default), `own`, `zero` (Studio's `isAlwaysUseForm0ForEvolution`).
  Reasons `level`, `stone` (`given` the stone), `trade`, `trade_with`
  (`given` the species traded with): an evolution needing a stone (a
  trade…) is for that reason only. Holding the config's `everstone`
  (`everstone`), none, whatever the reason, as Studio's (Ludovic's choice).
- **Conditions**, as the engine names them (`WgSpeciesForm.evolutions`,
  `party/evolution_conditions.gd`): `min_level`, `max_level`,
  `min_friendship`, `max_friendship`, `held_item`, `knows`, `gender`
  (`male`, `female`), `nature` (its number), `weather` (the one shown),
  `moment` (a moment of `Wildgrass.daytime`, or a list), `maps` (map ids,
  or numbers of the map config), `flag` (a story flag), `stone`, `trade`,
  `trade_with`, `check` (a name: a method of the script the `party`
  config's `evolution_checks` names, called with the Pokémon and the
  party), `mega` (never, outside battle). Another type asks the
  `evolution_check` filter hook (`read`, the Pokémon, the condition: true,
  false, or `read` passed on); unanswered, false, logged once.
- **Studio's**, renamed as it reads its species: `minLevel`, `maxLevel`,
  `minLoyalty`, `maxLoyalty`, `itemHold`, `skill1`-`skill4` (`knows`),
  `gender` (1, 2), `weather`, `dayNight` (0 night, 1 dusk, 2 dawn, 3 dawn
  and day), `maps` (numbers: `-1`, never), `switch` (`switch_N`),
  `nature`, `stone`, `trade`, `tradeWith`, `func` (`check`), `gemme`
  (`mega`); `id` and `form`, always true, left out; `env` (a system tag
  under the player) kept for the hook, none answering it yet. Its party
  config names `studio_evolution_checks.gd`: the reference's checks, the
  sample's nine (Tyrogue's three by attack and defense, Wurmple's two by
  its code, Mantyke by a Remoraid in the party, Pancham by a Dark one,
  Inkay by down held, Eevee by a Fairy move), Toxtricity's natures, 99 and
  1 in 100; those counting battles or steps, Gimmighoul's coins and the
  full moon are not yet (false, logged).
- `Wildgrass.party.evolve(pokemon, evolution, forced := false) -> bool`, a
  coroutine, `evolution` what `evolution_of()` gave: the `evolution`
  screen, then, if not cancelled (`WgPokemon.evolve_into()`): species, form
  (form 0 if the species has not that one), ability by its index, the HP
  it had lost still lost (fainted, it stays so); the held item that made
  it evolve given up (a `held_item` condition naming the item it holds);
  seen and caught in the Pokédex; the moves of its level and its
  evolution moves taught (step 2). The `party` config's `left_behind`:
  Ninjask leaves a Shedinja behind, with a place in the party and a Poké
  Ball in the bag (used up), a copy of it but its name, held item, status
  and ribbons, healed, in that ball; no message, as the main games'.
- **The `evolution` screen** (replaceable, `WgEvolutionScreen`;
  `{pokemon, into, into_form, forced, background}`; `run()` plays it and
  says whether it evolved; it stays open while the moves are taught over
  it, then the party closes it): the front pictures, the old and the new,
  centred; "What? {pokemon} is evolving!" (31:0) written and held (a held
  message lets keys through to the screen beneath: cancel reaches it);
  then, in seconds, as the reference's frames: it turns white (1 s, the
  screen brighter), the old and the new alternate, both white (2.5 s), the
  new one's white goes (1 s); the `evolve` music and its cry, then the
  `evolved` music, the new one's cry, "Congratulations! Your {pokemon}
  evolved into {species}!" (31:2). Cancel, unless forced, before the white
  goes: "Huh? {pokemon} stopped evolving!" (31:1). The music before comes
  back as it closes. Nothing changes until it says it evolved. Studio's
  look (`WgStudioEvolutionScreen`): the battle background the reference
  picks out of battle, by the system tag under the player (grass
  `back_tall_grass`, tall grass `back_taller_grass`, cave, mountain, sand,
  pond, sea, under water, snow, ice), else `back_grass` outside and
  `back_building` inside, from `battlebacks/` beside the interface folder
  (copied by the import); the pictures centred on (160, 120). The sample's
  `evolve` music is a MIDI file, which Godot does not play: none.
- **Stones** (`stone`, `Wildgrass.item_effects.stone()`): used on a
  Pokémon when `evolution_of(pokemon, &"stone", item)` gives one (not an
  egg, nor one holding an Everstone); it evolves, forced; one used up once
  it evolved. The party screen says Able / Unable as for a TM (22:143,
  144) and stays open while the bag holds one more.
- When it is checked: after each level grown (step 1, 5), a stone. Battles
  and trades will call it.

## 5. Rare Candy (`level_increase`)

- `Wildgrass.item_effects.level_increase()`, its fields `levels` (1) a
  candy and `friendship` (Studio's `levelCount`, `- loyaltyMalus`).
- Used on a Pokémon: not an egg, and below the level limit or able to
  evolve by level (as the reference's: one at the limit may still evolve).
- "How many {item} would you like to use?" (22:198), from 1 (the first
  shown) to the fewest of those held and those the levels left take (1 at
  the limit: not asked); cancel uses none.
- Friendship changed a candy (Studio's -5 malus: +5), within 0-255.
- Then `grow()` by as many levels, each shown, evolving on the way
  (Charmander at 15 with 30 candies: Charmeleon at 16, Charizard at 36);
  as many used up. The party screen stays open while the bag holds one
  more.

## Where the reference is wrong, and what we do

| The reference | We do |
|---|---|
| The evolving clone evolves as the scene opens: cancelled, its effects stay (Gimmighoul's 999 coins lost). | It evolves only at the end. |
| An evolution counts as a catch for the quests (`catch_pokemon`), even cancelled after a battle. | Seen and caught in the Pokédex (all about it may be read), never counted as a catch for the quests; nothing when cancelled. |
| The held item is given up if any evolution of the old species needs it. | Only the one that made it evolve. |
| The Rare Candy's count starts at 0 (0 uses one and gives it back), cancel does not cancel. | From 1; cancel uses none. |
| The level limit: three, read differently by `level_up` and by items. | One: the `pokemon` config's `max_level`. |
| A move already known is "learned" by a script, the item used up. | Nothing, nothing used. |
| `skill_learnt` checked with the species' id. | The move's. |
| The new move's blinking left to do. | It blinks. |
| A TM, a candy or a stone always closes the party screen back to the bag. | The party screen stays: another may be chosen. |
| Studio's "day" (3) for an evolution leaves the morning out: Espeon, Lucario, Lycanroc unevolved in the morning. | Its day is the morning and the day, as the main games'. |
| Inkay evolves with down held as it is checked. | The same: the main games' console held upside down. |
| A Dark egg in the party counts for Pancham. | An egg is no Dark Pokémon yet. |
| Out of battle, snow shows the ice background and ice the snow one. | Each its own. |
| At the level limit, an evolution cancelled is asked again for each candy left. | Asked once: growing stops at the limit. |

## Tests

Each step: its service on its own (levels, limit, HP kept; teaching with
every answer; every condition and reason, the Everstone, form 0's; the
evolution's effects; how many candies), its screen (keys, words, cancel),
Studio's look against the reference's places, and the sample (play judge:
a Rare Candy grows a Pokémon a level, a TM, a stone).
