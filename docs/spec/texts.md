# Texts

This page states what the engine does for its texts and languages today:
the engine's words as keys, the language, and the placeholders filled when
a text is shown; and why where it chose. How to use them: the wiki's
[Translate your game](../wiki/Translate-your-game.md).

## The engine's words

### TXT-001 The engine writes none of its words: with no words given, its screens show keys

- **Given** no translation at all, **when** the menu, the options, the
  save slots, the bag, the Pokédex, the debug tools and the title screen
  open, **then** none shows an English word, only keys.

Tests: `tests/texts/engine_words_test.gd::test_with_no_words_given_the_engine_s_screens_show_keys_and_no_english`

Why: the engine holds nothing shown to the player (no text, as no picture,
sound or font); each word is a `wg.` key the game gives in its own
translations, in each of its languages. Chosen by Ludovic; the engine's
words are keys since 2026-11-23.

### TXT-002 Every key the engine writes has an English text beside the engine's tests, and its row in the list below

An import module's keys are its own.

- **Given** every `wg.` key written in the engine's code, **when** they
  are checked, **then** each has its English in the tests' words and its
  row in [the list](#every-key-the-engine-writes).

Tests: `tests/texts/engine_words_test.gd::test_every_key_the_engine_writes_has_its_english_and_its_line_in_the_list`

### TXT-003 A `wg.` key with no text stays as written, logged once; a game's own label is not checked

- **Given** no translation, **when** `wg.menu.bag` is asked twice and
  "Shall we go?" once, **then** `wg.menu.bag` shows and is logged once;
  "Shall we go?" shows, not logged.

Tests: `tests/texts/engine_words_test.gd::test_a_key_with_no_text_stays_as_written_and_is_logged_once_a_game_s_label_is_not`

### TXT-004 A message and its choices given as keys say the keys' texts

- **Given** the English words, **when** `wg.save.question` is asked with
  Yes and No, **then** "Would you like to save the game?" shows with
  "Yes" and "No".

Tests: `tests/texts/engine_words_test.gd::test_a_message_and_its_choices_say_a_key_s_text`

### TXT-005 A label is translated, then its placeholders filled

- **Given** "File {slot}" given as "Partie {slot}" in French, **when** it
  is asked in French with slot 2, **then** "Partie 2".

Tests: `tests/texts/placeholder_test.gd::test_a_label_is_translated_then_filled`

### TXT-020 A screen's words are exports holding keys: a game puts another key or its own text there

- **Given** the save screen's card set to the game's key `game.card`,
  given as "Card {slot}", **when** slot 2's card shows, **then** "Card
  2"; set to "Slot {slot}, the game's own", it shows as written, nothing
  logged.

Tests: `tests/save/save_slots_screen_test.gd::test_a_card_s_words_are_another_key_or_the_game_s_own_text`

## The language

### TXT-006 Setting the language sets Godot's locale and announces it once

- **Given** the language set to `de` twice, **when** it is read, **then**
  Godot's locale is `de` and `language_changed` came once.

Tests: `tests/texts/language_test.gd::test_setting_the_language_sets_godot_locale_and_announces_it_once`

### TXT-007 At start, the config's default language applies only when set

Without one, the language is Godot's choice.

- **Given** no default and Godot in Italian, **when** the game starts,
  **then** it is Italian; with `default` "es", Spanish.

Tests: `tests/texts/language_test.gd::test_the_default_language_applies_only_when_set`

### TXT-008 The choosable languages are the config's, in its order; else every language Godot has words for

- **Given** `choosable` ["fr", "en"], **when** the languages are asked,
  **then** ["fr", "en"].

Tests: `tests/texts/language_test.gd::test_the_choosable_languages_keep_their_order_else_godot_gives_its_own`

### TXT-009 A language is named by the config, else by Godot

A config with more languages than names is logged.

- **Given** names ["Français", ""] for fr, en and de, **when** each is
  named, **then** "Français", "English", "German", and the counts are
  logged.

Tests: `tests/texts/language_test.gd::test_a_language_is_named_in_its_own_language_else_by_godot`

### TXT-010 A label read in another language changes nothing shown

While it reads, a placeholder asking the language read is told that one,
nested readings included; then the one shown again.

- **Given** the game in English, **when** "Hello {name}" is read in
  French, **then** "Bonjour Alix", the language still English and nothing
  announced.

Tests: `tests/texts/language_test.gd::test_a_label_reads_in_another_language_and_nothing_is_told`,
`tests/texts/language_test.gd::test_the_language_read_follows_label_in_nested_and_an_override_set_elsewhere`

### TXT-011 A text is given in a language when one of its translations there has its own words

A language with no words at all is taken as written; a placeholder a
plugin adds may say whether its own text is given.

- **Given** "Bag" given in French and "Abra" in the data's French,
  **when** each is asked, **then** both are given, "Box" is not.

Tests: `tests/texts/language_test.gd::test_a_text_is_given_in_a_language_when_it_has_its_own_words_there`

## Placeholders

### TXT-012 A value fills its placeholder; a callable is called each time; a value set to null is removed

- **Given** player "Ludo" and steps a counter, **when** "{player} walked
  {steps} steps." is filled twice, **then** the steps are 1, then 2;
  player removed, "{player}" stays.

Tests: `tests/texts/placeholder_test.gd::test_a_value_fills_its_placeholder_and_a_callable_is_called_each_time`

### TXT-013 `{name?yes|no}` takes its first form when the value is true, a number not 0 or a text not empty

- **Given** `player_girl` true, **when** "Ready{player_girl?e|}?" is
  filled, **then** "Readye?"; with 0 or "", the second form.

Tests: `tests/texts/placeholder_test.gd::test_a_choice_follows_the_truth_of_its_value`

### TXT-014 The `text_value` hook gives values the game computes

- **Given** a hook answering 8 for `badges`, **when** "{badges} badges"
  is filled, **then** "8 badges".

Tests: `tests/texts/placeholder_test.gd::test_the_text_value_hook_gives_computed_values`

### TXT-015 `{key:action}` names the key bound to an action, else its first input, through the `key_name` hook

- **Given** an action on Space, **when** "Press {key:wg_talk}." is
  filled, **then** "Press Space."; a hook may give a glyph instead.

Tests: `tests/texts/placeholder_test.gd::test_key_names_the_key_bound_to_an_action_else_its_first_input`

### TXT-016 A placeholder with no value stays as written, logged once; a branch on it takes its second form quietly

- **Given** no value `nobody`, **when** "{nobody} {nobody} {it?a|b}" is
  filled twice, **then** "{nobody} {nobody} b", `nobody` logged once.

Tests: `tests/texts/placeholder_test.gd::test_what_is_missing_stays_as_written_and_is_logged_once`

### TXT-017 Only what values put into a message is escaped

- **Given** player "[page]Bob", **when** "{player} [b]x[/b]" is filled
  for a message, **then** the name is escaped, the text's own tags kept.

Tests: `tests/texts/placeholder_test.gd::test_escaping_applies_to_what_values_put_in_only`

### TXT-018 A plugin adds placeholders, and may rewrite a text before its placeholders are read

- **Given** a placeholder `shout` and a `text_tokens` hook turning
  `<<loud>>` into `{shout:loud}`, **when** "<<loud>>" is filled, **then**
  "LOUD".

Tests: `tests/texts/placeholder_test.gd::test_a_plugin_adds_placeholders_and_rewrites_texts_first`

### TXT-019 Money is written as the language writes it: its digits grouped by the game's `wg.number.group`

`Wildgrass.texts.money(amount)`, and a value `{money}` that is a whole
number. With no `wg.number.group` given, digits only. A Studio project's
groups come from its money's code (`100011:9`): a comma in English, a
narrow no-break space in French; code `0000` (Korean, Japanese), the
fallback language's.

- **Given** `wg.number.group` "," in English and a narrow no-break space
  in French, **when** 12000 is written as money, **then** "12,000" and
  "12 000"; -1234567, "-1,234,567"; 999, "999"; a `{count}` of 12000 or a
  `{money}` given as text stays as it is.
- **Given** no translation at all, **when** 12000 is written as money,
  **then** "12000".
- **Given** a Studio project, **when** the money beside the box shows
  12000, **then** "$12,000" in English, "12 000 $" in French, and in
  Korean (code `0000`) the fallback English's "12,000".

Tests: `tests/texts/placeholder_test.gd::test_money_is_grouped_as_the_language_writes_it_and_digits_only_with_no_group`,
`tests/studio/layer_test.gd::test_the_money_beside_the_box_says_studio_s_words_each_language_its_own`

Why: the reference writes the digits alone ("$12000"), though Studio's
texts carry the separator of each language. Chosen by Ludovic,
2026-12-10. Code `0000` names no separator; Korean and Japanese group
thousands by a comma, the fallback's. Chosen 2026-12-10.

### TXT-021 `{article:form:name}` says the article value `name` asks, as its gender says, elided before a vowel unless marked `*`

The article of the noun a value names, in the language shown: `form` is
one of the game's articles, its words the game's `wg.article.<form>.m`,
`.f`, `.elided` and `.plural`. The value's gender is the value
`<name>_gender`: `m` or `f`, then `p` when the noun is plural, `'` when
it elides though it begins with an h (`f'`: "l’Herbe Blanche"), and `*`
when it does not though it begins with a vowel (`m*`: "le Yanma"). A
plural takes `.plural`; else a name beginning with a vowel, accented or
not, unless marked `*`, or marked `'`, takes `.elided` when the game gives
it; else `.m` or `.f`. With no gender, no article: a language without
them says none, as does a name nobody gave a gender. A form the game gives
`.any` asks no gender (French's "de"): `.elided` before a vowel, as above,
else `.any`, a plural's too, a nickname's too.

`texts.named(values)` gives a text's values as labels, each name's gender
beside it: for a value that is a key ending `.name`
(`item.scizorite.name`) whose `.gender` beside it (`item.scizorite.gender`)
the language gives, `<name>_gender`, and `<name>_plural` true when plural.
A gender is looked for quietly: most names have none.

- **Given** French words "le ", "la ", "l’", "les " for `definite`, and
  genders `f` for the Scizorite, `fp` for the Mega Glasses, `f'` for the
  White Herb, `m` for the Elixir and the Mega Bracelet, none for the
  Potion, **when** `{article:definite:item}{item}` is filled with each,
  named, **then** "la Cizayoxite", "les Méga-Lunettes", "l’Herbe Blanche",
  "l’Élixir", "le Méga-Bracelet" and "Potion"; the glasses' `item_plural`
  is true, nothing logged; `item.potion`, a key that does not end `.name`,
  has no gender beside it.
- **Given** a potion named by its key, `f`, **when** the player uses it
  in a battle, **then** the battle screen says "Red utilise la Potion !".
- **Given** "Le ", "L’" for `definite_capital`, and genders `m` for Évoli
  and Yveltal, `m*` for Yanma and Ouisticram, **when**
  `{article:definite_capital:name}{name}` is filled with each, named,
  **then** "L’Évoli", "Le Yanma", "Le Ouisticram" and "L’Yveltal".

Tests: `tests/texts/placeholder_test.gd::test_an_article_follows_its_name_s_gender_elided_before_a_vowel`,
`tests/battle/battle_screen_test.gd::test_the_battle_s_words_take_the_gender_of_an_item_named_by_its_key`,
`tests/texts/placeholder_test.gd::test_a_vowel_said_as_a_consonant_marked_star_does_not_elide`

Why: a vowel said as a consonant ("Yanma", "Ouisticram", as "le
ouistiti") does not elide; the reference keeps no gender, so no name of
it is marked.

### TXT-022 A species and a trainer class take the gender beside their name; a nickname takes none

A species' name (`species.<id>.name`) and a trainer class's
(`trainer_class.<id>.name`) are name keys: `texts.named(values)` gives the
gender the language gives beside them (`species.pichu.gender`,
`trainer_class.youngster.gender`), as an item's (TXT-021). A Pokémon's
nickname, which the player writes, is no key: it has no gender, and says
no article.

- **Given** French genders `m` for Pichu and Hoothoot, `m'` for
  Hélédelle, none for Cerfrousse, `m` for the Gamin and the Expert, `f`
  for the Topdresseuse, none for the Staff, **when**
  `{article:definite_capital:name}{name}` is filled with each, named,
  **then** "Le Pichu", "L’Hélédelle", "Le Hoothoot", "Cerfrousse", "Le
  Gamin", "La Topdresseuse", "L’Expert" and "Staff", nothing logged;
  filled with the nickname "Razor", "Razor".
- **Given** French `m` for Flamon, **when** the battle screen says a
  level gained or a caught Flamon sent to a box with
  `{article:definite:pokemon}{pokemon}`, **then** "le Flamon".
- **Given** Studio's French line of a foe's Shift, its article's code
  before the Pokémon’s name, **when** a foe’s Pikachu shifts, **then**
  "Pikachu ennemi s’est déplacé au milieu !", no article.

Tests: `tests/texts/placeholder_test.gd::test_a_species_and_a_trainer_class_take_the_gender_beside_their_name`,
`tests/battle/battle_screen_test.gd::test_the_box_s_line_takes_the_article_of_the_caught_one_s_species`,
`tests/battle/battle_screen_test.gd::test_the_level_s_line_takes_the_article_of_the_pokemon_s_species`,
`tests/studio/triple_words_test.gd::test_a_shift_s_and_ally_switch_s_words_are_studio_s_lines`

Why: Studio's French lines write the article before a Pokémon's name by
hand, masculine and never elided ("Le [VAR PKNICK(0000)] sauvage", "du …
ennemi", a nickname's too), and none before a trainer's; the engine says
them as written, as the reference ("Le Évoli sauvage"). Chosen by
Ludovic, 2026-12-14: these lines stay as Studio writes them; the genders
are there for a game's own lines.
Why: other French lines of Studio's, 2488 of them (100059 and 100066's
among them), write an article's code before a Pokémon's name; the
engine gives that name no gender, so it says no article, as the
reference ("Pikachu ennemi s’est déplacé au milieu !"). Chosen by
Ludovic, 2026-12-15.

## Every key the engine writes

Each word is a key; the game gives its text in each language, in its
translations (`.po` or `.csv`). Below, every key, with the English the
engine's tests use (TXT-002 checks each key written is here) and, in a
Studio project, the line of `Data/Text/Dialogs/` that gives it. A key with
no Studio line is the game's to give, in a Studio project too.

A text may hold placeholders, filled when shown: `{item}`, `{count}`,
`{slot}`, `{place}`, `{time}`, `{name}`, `{dex}`, `{seen}`, `{caught}`,
`{height}`, `{weight}`, `{feet}`, `{inches}`, `{pounds}`, `{key:action}`, `{player}` (the trainer's name),
`{id}`, `{money}`, `{badges}`, `{day}`, `{month}`, `{year}` (the trainer
card);
the debug tools add `{quest}`, `{moment}`, `{speed}`, `{count}`,
`{missing}`.

**Choices**

| Key | English | Studio line |
|---|---|---|
| `wg.yes` | Yes | `100011:27` |
| `wg.no` | No | `100011:28` |
| `wg.cancel` | Cancel | `100022:7` |
| `wg.back` | Back | — |

**The message box**

| Key | English | Studio line |
|---|---|---|
| `wg.money.title` | Money (the money beside the box, `money`) | `100011:6` |
| `wg.money.amount` | ${money} (Studio's `[VAR NUM7(0000,…)]` read as `{money}`) | `100011:9` |
| `wg.number.group` | , (between groups of three digits of money; none: digits only) | `100011:9`'s code: `002C` ",", `E07F` a narrow no-break space |

**The trainer**

| Key | English | Studio line |
|---|---|---|
| `wg.trainer.boy` | the boy's name at a new game | `9000:2` |
| `wg.trainer.girl` | the girl's name at a new game | `9000:3` |
| `wg.naming.phrase` | How would you name {name}? (the naming screen; Studio's `%<name>s` read as `{name}`) | `9000:163` |
| `wg.naming.hint` | Use your keyboard and press ENTER | `9000:162` |
| `wg.naming.player` | What is your name? (the naming screen's phrase for the player) | `100043:0` |

**Pause menu**

| Key | English | Studio line |
|---|---|---|
| `wg.menu.pokedex` | Pokédex | `100014:1` |
| `wg.menu.bag` | Bag | `100014:2` |
| `wg.menu.save` | Save | `100014:4` |
| `wg.menu.options` | Options | `100014:5` |
| `wg.menu.debug` | Debug | — |
| `wg.menu.exit` | Exit | `9000:26` |
| `wg.menu.pokemon` | Pokémon | `100014:0` |
| `wg.menu.trainer_card` | {player} (the trainer card's entry) | — (Studio's menu writes the name) |

**Trainer card**

| Key | English | Studio line |
|---|---|---|
| `wg.card.id` | ID No. {id} (`{id}`: five digits) | — |
| `wg.card.money` | Money: {money} | — |
| `wg.card.badges` | Badges: {badges} | — |
| `wg.card.time` | Time: {time} (`{time}`: `h:mm`) | — |
| `wg.card.started` | Started on {day}/{month}/{year} | — |
| `wg.card.started_word` | Adventure started on: (Studio's card) | `100034:14` |
| `wg.card.id_word` | ID No.: (Studio's card) | `100034:2` |
| `wg.card.time_separator` | : (between the hours and the minutes of Studio's card) | `100025:6` |
| `wg.card.key_quit` | : quit (Studio's card) | `9000:115` |

**Hall of Fame**

| Key | English | Studio line |
|---|---|---|
| `wg.hall_of_fame.welcome` | Hall of Fame (each Pokémon's window, its team's phase) | `100032:109` |
| `wg.hall_of_fame.champion` | Congratulations on becoming Pokémon League Champion! (its champion's phase) | `100032:111` |
| `wg.hall_of_fame.champion_girl` | Congratulations on becoming Pokémon League Champion! (its champion's phase, the girl played) | `100032:112` |

**Party screen**

| Key | English | Studio line |
|---|---|---|
| `wg.party.selected` | Do what with {pokemon}? | `100023:30` (`[VAR PKNICK(0000)]` read as `{pokemon}`) |
| `wg.party.summary` | Summary | `100023:4` |
| `wg.party.switch` | Switch | `100020:25` |
| `wg.party.in_battle` | {pokemon} is already in battle! | `100020:32` |
| `wg.party.no_energy` | {pokemon} has no energy left to battle! | `100020:33` |
| `wg.party.egg_cannot_battle` | An Egg can't battle! | `100020:34` |
| `wg.party.trapped` | {pokemon} can't be switched out! | `100020:36` |
| `wg.party.move` | Move | `100023:8` |
| `wg.party.give` | Give | `100023:146` |
| `wg.party.take` | Take | `100023:147` |
| `wg.party.move_which` | Move which Pokémon? | `100023:19` |
| `wg.party.move_where` | Move to where? | `100023:21` |
| `wg.party.move_item_which` | Move which item? | `100023:20` |
| `wg.party.move_item_where` | Move to where? | `100023:22` |
| `wg.party.given` | {pokemon} is now holding the {item}. | `100022:90` (`[VAR ITEM2(0000)]` read as `{item}`) |
| `wg.party.swapped_item` | Took the Pokémon's {item} and gave it the {item2}. | `100022:91` (`ITEM2(0000)`, `ITEM2(0001)`) |
| `wg.party.taken` | Received the {item} from {pokemon}. | `100023:78` (`PKNICK(0000)`, `ITEM2(0001)`) |
| `wg.party.egg_holds_nothing` | An Egg cannot hold an item. | `100033:99` |
| `wg.party.keys` | Confirm: choose  Cancel: back | — |
| `wg.party.keys_forced` | Confirm: choose | — |
| `wg.party.level` | Lv. {level} | — |
| `wg.party.hp` | {hp}/{max} | — |
| `wg.party.male` | ♂ | — |
| `wg.party.female` | ♀ | — |
| `wg.status.poison` | PSN | — |
| `wg.status.toxic` | PSN | — |
| `wg.status.paralysis` | PAR | — |
| `wg.status.burn` | BRN | — |
| `wg.status.sleep` | SLP | — |
| `wg.status.freeze` | FRZ | — |
| `wg.party.choose` | Choose a Pokémon. | `100023:17` |
| `wg.party.key_info` | : infos | `9000:14` |
| `wg.party.key_move` | : sw. Pkmn | `9000:15` |
| `wg.party.key_move_item` | : sw. item | `9000:16` |
| `wg.party.key_cancel` | : cancel | `9000:17` |
| `wg.party.key_confirm` | : confirm | `9000:25` |
| `wg.bag.no_effect` | It won't have any effect. | `100022:108` |
| `wg.bag.used` | {player} used the {item}. | `100022:46` |
| `wg.bag.not_now` | {player}! This isn't the time for that! | `100022:43` |
| `wg.bag.no_pokemon` | There's no Pokémon. | `100022:119` |
| `wg.party.use_on` | Use on which Pokémon? | `100023:24` |
| `wg.party.able` | ABLE! | `100022:140` |
| `wg.party.unable` | UNABLE! | `100022:141` |
| `wg.party.apt` | ABLE! (a TM, a stone) | `100022:143` |
| `wg.party.not_apt` | UNABLE! (a TM, a stone) | `100022:144` |
| `wg.party.learned` | LEARNED (a TM's move known) | `100022:142` |
| `wg.party.use` | Use | `100023:209` |
| `wg.party.which_move_pp` | Restore PP to which move? | `100023:34` |
| `wg.party.which_move_pp_up` | Boost the PP of which move? | `100023:35` |
| `wg.use.hp` | {pokemon} recovered {count} HP. | `100022:109` |
| `wg.use.cured_poison` | {pokemon} was cured of poisoning. | `100022:110` |
| `wg.use.cured_paralysis` | {pokemon} was cured of paralysis. | `100022:111` |
| `wg.use.cured_burn` | {pokemon}'s burn was healed. | `100022:112` |
| `wg.use.cured_freeze` | {pokemon} was thawed out. | `100022:113` |
| `wg.use.woke_up` | {pokemon} woke up! | `100022:120` |
| `wg.use.pp` | PP was restored. | `100022:114` |
| `wg.use.pp_up` | {move}'s PP increased. | `100022:117` |
| `wg.use.how_many` | How many {item} would you like to use? | `100022:198` |
| `wg.use.ev_up` | {pokemon}'s base {stat} rose! | `100022:118` |
| `wg.use.ev_down` | {pokemon}'s base {stat} fell! | `100022:136` |
| `wg.use.nature` | {pokemon}'s stats may have changed due to the effects of the {item}! | `100053:168` |
| `wg.use.ability` | {pokemon} acquired {ability}! | `100019:405` |
| `wg.use.revived` | {pokemon} recovered from fainting! | `100022:115` |
| `wg.party.give_to` | Give to which Pokémon? | `100023:23` |
| `wg.party.select` | Select | `100023:0` |
| `wg.party.enter` | Enter | `100023:140` |
| `wg.party.withdraw` | Withdraw | `100023:141` |
| `wg.party.validate` | Confirm | `9000:25` |
| `wg.party.not_entered` | Not entered | `100023:153` |
| `wg.party.banned` | Banned | `100023:154` |
| `wg.party.rank_first` | First | `100023:155` (its colors left out) |
| `wg.party.rank_second` | Second | `100023:156` (its colors left out) |
| `wg.party.rank_third` | Third | `100023:157` (its colors left out) |
| `wg.party.rank_fourth` | Fourth | `100023:158` (its colors left out) |
| `wg.party.rank_fifth` | Fifth | `100023:159` (its colors left out) |
| `wg.party.rank_sixth` | Sixth | `100023:160` (its colors left out) |
| `wg.party.needs_one` | Choose a Pokémon. | `100023:110` |
| `wg.party.needs_two` | Two Pokémon are needed. | `100023:111` |
| `wg.party.needs_three` | Three Pokémon are needed. | `100023:112` |
| `wg.party.needs_four` | Four Pokémon are needed. | `100023:113` |
| `wg.party.needs_five` | Five Pokémon are needed. | `100023:114` |
| `wg.party.needs_six` | Six Pokémon are needed. | `100023:115` |
| `wg.party.no_more_one` | No more than one Pokémon may enter. | `100023:116` |
| `wg.party.no_more_two` | No more than two Pokémon may enter. | `100023:117` |
| `wg.party.no_more_three` | No more than three Pokémon may enter. | `100023:118` |
| `wg.party.no_more_four` | No more than four Pokémon may enter. | `100023:119` |
| `wg.party.no_more_five` | No more than five Pokémon may enter. | `100023:120` |
| `wg.party.no_effect` | But it had no effect! | `100018:70` |
| `wg.party.fuse_which` | Fuse with which Pokémon? | `100022:155` |
| `wg.party.cannot_fuse` | It cannot be fused with that Pokémon. | `100022:151` |
| `wg.party.cannot_fuse_fainted` | It cannot be fused with that fainted Pokémon. | `100022:152` |
| `wg.party.cannot_fuse_egg` | It cannot be fused with an Egg. | `100022:153` |
| `wg.party.no_room_to_separate` | You have no room to separate the Pokémon. | `100022:154` |
| `wg.party.changed_form` | {pokemon} changed Forme! | `100022:157` (`PKNAME(0000)`) |

**The PC**

| Key | English | Studio line |
|---|---|---|
| `wg.pc.selected` | What to do with {pokemon}? | `9007:1` (`%<name>s` read as `{pokemon}`) |
| `wg.pc.release` | Release | `100033:81` |
| `wg.pc.move_where` | Choose where to move {pokemon}. | `9007:9` (`%<name>s` read as `{pokemon}`) |
| `wg.pc.keep_healthy` | You need to keep a healthy Pokémon! | `100033:88` |
| `wg.pc.release_ask` | Do you want to release {pokemon}? | `9007:11` (`%<name>s` read as `{pokemon}`) |
| `wg.pc.released` | {pokemon} was released. | `100033:102` (`[VAR PKNICK(0000)]` read as `{pokemon}`) |
| `wg.pc.bye` | Bye-bye, {pokemon}! | `100033:103` (`[VAR PKNICK(0000)]` read as `{pokemon}`) |
| `wg.pc.release_fused` | You cannot release the fused {pokemon}. | `100033:108` (names Kyurem itself) |
| `wg.pc.box_options` | What to do with {box}? | `9007:0` (`%<box>s` read as `{box}`) |
| `wg.pc.name` | Name | `100033:45` |
| `wg.pc.wallpaper` | Wallpaper | `100033:44` |
| `wg.pc.add_box` | Add box | `9007:3` |
| `wg.pc.sort_box` | Sort this box | `100033:207` |
| `wg.pc.sort_all` | Sort all boxes | `100033:208` |
| `wg.pc.remove_box` | Remove box | — (Studio's entry says its line for withdrawing, `100033:38`) |
| `wg.pc.name_phrase` | What would you like to name this Box? | `100043:10` |
| `wg.pc.wallpaper_ask` | Choose the theme for {box}. | `9007:5` (`%<box>s` read as `{box}`) |
| `wg.pc.remove_ask` | Remove {box}? | `9007:8` (`%<box>s` read as `{box}`) |
| `wg.pc.keys` | Confirm: select  Cancel: quit | — |
| `wg.pc.keys_moving` | Confirm: place  Cancel: stop | — |
| `wg.pc.keys_marking` | Confirm: mark  Cancel: clear | — |
| `wg.pc.keys_battle` | Confirm: select  Battle box: previous, next  Cancel: quit | — |
| `wg.pc.selected_count` | What to do with {count} Pokémon? | `9007:2` (`%<count>d` read as `{count}`) |
| `wg.pc.move_where_count` | Choose where to move {count} Pokémon. | `9007:10` (`%<count>d` read as `{count}`) |
| `wg.pc.release_count_ask` | Do you want to release {count} Pokémon? | `9007:12` (`%<count>d` read as `{count}`) |
| `wg.pc.view_pokemon` | Pokémon | — (Studio's views are pictures) |
| `wg.pc.view_items` | Items | — |
| `wg.pc.view_battle` | Battle boxes | — |
| `wg.pc.mode_one` | One at a time | — (Studio's ways of choosing are pictures) |
| `wg.pc.mode_quick` | Quick | — |
| `wg.pc.mode_grouped` | Grouped | — |
| `wg.pc.key_select` | : Select (Studio's PC) | `9007:14` |
| `wg.pc.key_quit` | : Quit (Studio's PC) | `9007:15` |
| `wg.pc.key_details` | : Details (Studio's PC) | `9007:16` |
| `wg.pc.key_swap` | : Swap (Studio's PC) | `9007:17` |
| `wg.pc.key_previous` | : Previous (Studio's PC) | `9007:18` |
| `wg.pc.key_next` | : Next (Studio's PC) | `9007:19` |
| `wg.pc.key_clear` | : Clear (Studio's PC) | `9007:20` |
| `wg.pc.key_options` | : Options (Studio's PC) | `9007:21` |
| `wg.pc.key_cancel` | : Cancel (Studio's PC) | `9007:22` |
| `wg.pc.key_move` | : Move (Studio's PC) | `9007:23` |
| `wg.pc.what` | What would you like to open? | — |
| `wg.pc.boxes` | Pokémon Boxes | — |
| `wg.pc.items` | Items | — |
| `wg.pc.log_off` | Log off | — |
| `wg.pc.items_what` | What would you like to do with your items? | — |
| `wg.pc.deposit` | Store | — |
| `wg.pc.withdraw` | Take out | — |
| `wg.pc.nothing_to_deposit` | You have nothing to store. | — |
| `wg.pc.nothing_stored` | No item is stored. | — |
| `wg.pc.nothing_to_toss` | No item stored can be tossed. | — |
| `wg.pc.deposit_count` | Store how many {item}? | — |
| `wg.pc.withdraw_count` | Take out how many {item}? | — |
| `wg.pc.deposited` | Stored {count} {item}. | — |
| `wg.pc.withdrawn` | Took out {count} {item}. | — |
| `wg.pc.full` | The PC has no room for more of it. | — |
| `wg.pc.bag_full` | The bag has no room for more of it. | — |

**Mystery gifts**

`{gift}` is the gift's title.

| Key | English | Studio line |
|---|---|---|
| `wg.gift.title` | Mystery Gift | — (Studio's title is a picture) |
| `wg.gift.code` | Get with a code | `100055:64` |
| `wg.gift.internet` | Get via the Internet | `100055:63` |
| `wg.gift.received` | See your gifts | `100055:65` |
| `wg.gift.enter_code` | Enter the gift's code | `9010:5` |
| `wg.gift.searching` | Looking for gifts… | `100055:9` |
| `wg.gift.receiving` | Receiving your gift… | `9010:11` |
| `wg.gift.found` | Gifts found | `9010:2` |
| `wg.gift.choose` | Choose the gift you want. | `100055:13` |
| `wg.gift.give_up` | Do you want to stop here? | `100055:14` |
| `wg.gift.again` | Do you want to enter a code again? | `100055:8` |
| `wg.gift.none` | No gift was found. | `100055:11` |
| `wg.gift.invalid_code` | This code opens nothing. Check it and try again. | `9010:1` |
| `wg.gift.already` | You have received this gift already. | `100055:15` |
| `wg.gift.no_bag_room` | Your bag has not enough room for this gift. Make some room, then try again. | — |
| `wg.gift.no_answer` | No answer. Check your Internet connection and try again. | `9010:10` |
| `wg.gift.failed` | The gift could not be received. Try again later. | `9010:9` |
| `wg.gift.saving` | Saving… | `100055:22` |
| `wg.gift.got` | You received the gift {gift}! | `9010:6` (`[GIFT]` read as `{gift}`) |
| `wg.gift.key_select` | Select (Studio's look) | `9006:0` |
| `wg.gift.key_quit` | : Quit (Studio's look) | `9000:115` |
| `wg.gift.key_cancel` | Cancel (Studio's look) | `9006:4` |

**Title**

| Key | English | Studio line |
|---|---|---|
| `wg.title.play` | Play | `100032:77` |
| `wg.title.options` | Options | `100014:5` |
| `wg.title.credits` | Credits | none |
| `wg.title.quit` | Quit | `9000:26` |
| `wg.title.prompt` | Press {key:ui_accept} | `100032:113` |

**Options**

| Key | English | Studio line |
|---|---|---|
| `wg.options.text_speed` | Text speed | `100042:3` |
| `wg.options.text_speed_help` | Choose how fast messages are written. | `100042:7` |
| `wg.options.slow` | Slow | `100042:4` |
| `wg.options.normal` | Normal | `100042:5` |
| `wg.options.fast` | Fast | `100042:6` |
| `wg.options.message_frame` | Message frame | `9000:165` |
| `wg.options.message_frame_help` | Choose the frame of the message box. | `9000:166` |
| `wg.options.frame_sample` | This is how messages look. | — |
| `wg.options.volume` | Volume | `9000:29` |
| `wg.options.volume_help` | Set the volume of the music and sound effects. | `9000:30` |
| `wg.options.music` | Music | — |
| `wg.options.music_help` | Set the volume of the music and the jingles. | — |
| `wg.options.effects` | Sound effects | — |
| `wg.options.effects_help` | Set the volume of the sound effects and the ambience. | — |
| `wg.options.cries` | Cries | — |
| `wg.options.cries_help` | Set the volume of the Pokémon's cries. | — |
| `wg.options.language` | Language | `9000:167` |
| `wg.options.language_help` | Choose the language of the game. | `9000:168` |
| `wg.options.key_quit` | : quit | `9000:115` |
| `wg.options.auto_run` | Auto Run | `100042:66` |
| `wg.options.auto_run_help` | You can activate the automatic run without having to press the Back key. | `100042:67` |
| `wg.options.autosave` | Autosave (the game's `save.autosave` on) | — |
| `wg.options.autosave_help` | The game is saved at each change of map, once you have saved it. | — |
| `wg.options.controls` | Controls | — |
| `wg.options.controls_help` | Change the keys and the buttons. | — |
| `wg.controls.confirm` | Confirm | `8998:4` |
| `wg.controls.confirm_help` | Confirms, talks, acts. | `8998:13` |
| `wg.controls.cancel` | Cancel | `8998:5` |
| `wg.controls.cancel_help` | Cancels, goes back. | `8998:14` |
| `wg.controls.up` | Up | `8998:8` |
| `wg.controls.up_help` | Moves up. | `8998:17` |
| `wg.controls.down` | Down | `8998:9` |
| `wg.controls.down_help` | Moves down. | `8998:18` |
| `wg.controls.left` | Left | `8998:11` |
| `wg.controls.left_help` | Moves left. | `8998:20` |
| `wg.controls.right` | Right | `8998:10` |
| `wg.controls.right_help` | Moves right. | `8998:19` |
| `wg.controls.run` | Run | — |
| `wg.controls.run_help` | Held on the map: runs. | — |
| `wg.controls.menu` | Menu | — |
| `wg.controls.menu_help` | Opens the menu on the map. | — |
| `wg.controls.x` | X | `8998:6` |
| `wg.controls.x_help` | A screen's own key: a description, an item used again. | `8998:15` |
| `wg.controls.y` | Y | `8998:7` |
| `wg.controls.y_help` | The registered items on the map; a screen's own key. | `8998:16` |
| `wg.controls.l` | L | — |
| `wg.controls.l_help` | The PC: the battle box before. | — |
| `wg.controls.r` | R | — |
| `wg.controls.r_help` | The PC: the battle box after. | — |
| `wg.controls.l2` | L2 | — |
| `wg.controls.l2_help` | The PC: the next way of choosing. | — |
| `wg.controls.r2` | R2 | — |
| `wg.controls.r2_help` | The PC: the next view. | — |
| `wg.controls.reset` | Reset | — |
| `wg.controls.reset_help` | Puts back the default controls. | — |
| `wg.controls.reset_ask` | Put back the default controls? | — |
| `wg.controls.press` | Press a key | `8998:29` |
| `wg.controls.no_pad` | No joypad connected. | `8998:28` |
| `wg.controls.escape_ask` | Do you want to cancel or use this key? | `8998:31` |
| `wg.controls.escape_cancel` | Cancel | `8998:32` |
| `wg.controls.escape_use` | Use key | `8998:33` |
| `wg.controls.taken` | This key is already assigned to '{action}'. Use it anyway? | — |
| `wg.controls.needed` | {action} needs at least one key. | — |
| `wg.controls.column_key` | Key | — |
| `wg.controls.column_description` | Description | `8998:1` |
| `wg.controls.column_binding` | Binding | `8998:2` |
| `wg.controls.key_change` | : Chg. key | `8998:26` |
| `wg.controls.key_select` | : Sel. key | `8998:22` |
| `wg.controls.key_reset` | : Reset | `8998:24` |
| `wg.controls.key_quit` | : Quit | `8998:25` |
| `wg.controls.key_cancel` | : cancel | `9000:13` |
| `wg.controls.invalid` | Invalid key | `8998:30` |
| `wg.options.on` | ON | `100042:9` |
| `wg.options.off` | OFF | `100042:10` |
| `wg.options.battle_style` | BATTLE STYLE | `100042:12` |
| `wg.options.switch` | SWITCH | `100042:13` |
| `wg.options.set` | SET | `100042:14` |
| `wg.options.menu_style` | MENU STYLE | — |
| `wg.options.menu_style_help` | Choose the look of the pause menu. | — |
| `wg.options.battle_style_help` | You can choose whether to be asked about switching Pokémon when an opposing Pokémon faints. | `100042:15` |

**Saving**

| Key | English | Studio line |
|---|---|---|
| `wg.save.question` | Would you like to save the game? | `100026:15` |
| `wg.save.overwrite` | There is already a saved file. Is it OK to overwrite it? | — |
| `wg.save.saved` | The game was saved. | — |
| `wg.save.failed` | The game could not be saved. | `100026:19` |
| `wg.save.which_file` | Save in which file? | — |
| `wg.save.file_choice` | File {slot}: {place}, {time} | — |
| `wg.save.new_file_choice` | File {slot}: new | — |
| `wg.save.key_save` | SAVE | `100014:4` |
| `wg.save.line_question` | Would you like to save the game? | — (Studio's save screen, on its bottom line) |
| `wg.save.line_overwrite` | Write over this save? | — (Studio's save screen, on its bottom line) |

**Quests**

The words before a quest's name on the banner over the map; in its window style, the window's first row.

| Key | English | Studio line |
|---|---|---|
| `wg.quests.started` | New | `9000:147` |
| `wg.quests.finished` | Completed | `9000:148` |
| `wg.quests.failed` | Failed | `9000:149` |
| `wg.quests.window_started` | New quest | — (the window style, its first row) |
| `wg.quests.window_finished` | Quest completed | — (the window style, its first row) |
| `wg.quests.window_failed` | Quest failed | — (the window style, its first row) |

The quest book: its categories, its keys' hints, its parts, an earning's and a goal's words. A goal of a kind not listed reads `wg.quests.goal.<kind>`.

| Key | English | Studio line |
|---|---|---|
| `wg.quests.primary` | Main Quests (the category of the main quests) | `9006:5` |
| `wg.quests.secondary` | Side Quests | `9006:6` |
| `wg.quests.finished_list` | Completed (the quests finished) | `9006:7` |
| `wg.quests.failed_list` | Failed Quests | `9006:9` |
| `wg.quests.select` | Select (the confirm key's hint) | `9006:0` |
| `wg.quests.quit` | Quit (the cancel key's hint, folded) | `9000:115` |
| `wg.quests.back` | Back (the cancel key's hint, unfolded) | `9006:4` |
| `wg.quests.description` | Description (a part unfolded, on the view key) | `9006:1` |
| `wg.quests.earnings` | Earnings | `9006:2` |
| `wg.quests.goals` | Goals | `9006:3` |
| `wg.quests.money` | Money (an earning of money) | — |
| `wg.quests.any_pokemon` | Pokémon (a Pokémon to catch of no species) | — |
| `wg.quests.goal.speak_to` | Speak to {name} | `9000:53` |
| `wg.quests.goal.obtain_item` | Find {amount} {name} ({found}) | `9000:52` |
| `wg.quests.goal.see_pokemon` | See a {name} | `9000:54` |
| `wg.quests.goal.beat_pokemon` | Defeat {amount} {name} ({found}) | `9000:55` |
| `wg.quests.goal.catch_pokemon` | Catch {amount} {name} ({found}) | `9000:56` |
| `wg.quests.goal.beat_npc` | Beat {name} | `9000:58` |
| `wg.quests.goal.beat_npc_many` | Beat {name} {amount} times ({found}) | `9000:57` |
| `wg.quests.goal.obtain_egg` | Find an egg | `9000:60` |
| `wg.quests.goal.obtain_egg_many` | Find {amount} eggs ({found}) | `9000:59` |
| `wg.quests.goal.hatch_egg` | Hatch an egg | `9000:62` |
| `wg.quests.goal.hatch_egg_many` | Hatch {amount} eggs ({found}) | `9000:61` |
| `wg.quests.goal.type` | " of type {type}" (after the Pokémon to catch) | `9000:63` |
| `wg.quests.goal.nature` | " with the nature {nature}" | `9000:64` |
| `wg.quests.goal.level` | " at level {level}" | `9000:65` |
| `wg.quests.goal.min_level` | " of level {level} at least" | `9000:66` |
| `wg.quests.goal.to_max_level` | " up to level {level}" (after the least level) | `9000:67` |
| `wg.quests.goal.max_level` | " of level {level} at most" | `9000:68` |

**Choosing a game**

| Key | English | Studio line |
|---|---|---|
| `wg.slots.card` | File {slot}<br>{place}   {time} | — |
| `wg.slots.empty_card` | File {slot}<br>New game | — |
| `wg.slots.damaged_card` | File {slot}<br>This file is damaged. | — |
| `wg.slots.options` | Options | `100014:5` |
| `wg.slots.continue` | Continue | `100025:0` |
| `wg.slots.new_game` | New game | `9000:0` |
| `wg.slots.erase` | Erase | `9000:22` |
| `wg.slots.erase_question` | Erase file {slot}? | — |
| `wg.slots.load_failed` | This file could not be loaded. | — |
| `wg.slots.card_title` | Save {slot} | — (Studio's load screen writes "Save %d" in every language) |
| `wg.slots.damaged_title` | Corrupted Save File | — (written in English in every language) |
| `wg.slots.badges` | Badges: | `100025:1` |
| `wg.slots.pokedex` | Pokédex: | `100025:3` |
| `wg.slots.time` | Time: | `100025:5` |
| `wg.slots.key_quit` | : quit | `9000:115` |

**Bag**

| Key | English | Studio line |
|---|---|---|
| `wg.bag.selected` | {item} is selected. | — |
| `wg.bag.use` | Use | `100022:0` |
| `wg.bag.give` | Give | `100022:3` |
| `wg.bag.toss` | Toss | `100022:1` |
| `wg.bag.toss_count` | Toss how many {item}? | — |
| `wg.bag.toss_confirm` | Throw away {count} {item}? | — |
| `wg.bag.sort` | How do you want to sort your items? | `100022:79` |
| `wg.bag.by_name` | By Name | `100022:81` |
| `wg.bag.by_number` | By Number | `100022:84` |
| `wg.bag.sorted_by_name` | Sorted items by name! | `100022:69` |
| `wg.bag.sorted_by_number` | Sorted items by number! | `100022:86` |
| `wg.bag.register` | Register | `100022:2` |
| `wg.bag.unregister` | Deselect | `100022:14` |
| `wg.bag.register_where` | Register {item} where? | — |
| `wg.bag.on_up` | ↑ | — |
| `wg.bag.on_left` | ← | — |
| `wg.bag.on_down` | ↓ | — |
| `wg.bag.on_right` | → | — |
| `wg.bag.favourite` | Favourite | `9000:151` |
| `wg.bag.favourites_first` | Favourites first | `9000:151` |
| `wg.bag.no_item` | None | `100012:0` |
| `wg.bag.search` | Search | `100033:130` |
| `wg.bag.searching` | Searching... | `9000:160` |
| `wg.bag.key_action` | : action | `9000:152` |
| `wg.bag.key_give` | : give | `9000:157` |
| `wg.bag.key_use` | : use (in a battle) | `9000:159` |
| `wg.bag.key_plant` | : plant | `9000:156` |
| `wg.bag.key_sell` | : sell | `9000:155` |
| `wg.bag.key_deposit` | : store | — |
| `wg.bag.key_withdraw` | : take out | — |
| `wg.bag.key_toss` | : toss | — |
| `wg.bag.key_info` | : info | `9000:153` |
| `wg.bag.key_sort` | : sort | `9000:154` |
| `wg.bag.key_quit` | : quit | `9000:115` |
| `wg.bag.key_cancel` | : cancel | `9000:17` |

**Growing**

| Key | English | Studio |
|---|---|---|
| `wg.party.grew` | {pokemon} grew to Lv. {level}! | `100022:128` |
| `wg.party.grew_by_experience` | {pokemon} grew to Lv. {level}! | `100018:62` |
| `wg.party.traded` | {given} is being traded with {received}! | — |
| `wg.level_up.hp` | MAX HP | `100022:121` |
| `wg.level_up.attack` | ATTACK | `100022:122` |
| `wg.level_up.defense` | DEFENSE | `100022:123` |
| `wg.level_up.special_attack` | SP. ATK | `100022:124` |
| `wg.level_up.special_defense` | SP. DEF | `100022:125` |
| `wg.level_up.speed` | SPEED | `100022:126` |
| `wg.teach.learned` | {pokemon} learned {move}! | `100022:106` |
| `wg.teach.wants` | {pokemon} wants to learn the move {move}. However, {pokemon} already knows four moves. Should a move be deleted and replaced with {move}? | `100022:99` |
| `wg.teach.which` | Which move should be forgotten? | `100022:100` |
| `wg.reminder.which` | Which move should {pokemon} learn? | — |
| `wg.teach.forget` | You're good with having it forget {move}? | `100011:313` |
| `wg.teach.forgot` | 1, 2, and... ... ... Ta-da! {pokemon} forgot how to use {old}. And... {pokemon} learned {move}! | `100022:101` |
| `wg.teach.give_up` | Give up on learning the move {move}? | `100022:102` |
| `wg.teach.did_not` | {pokemon} did not learn {move}. | `100022:103` |
| `wg.teach.new` | New Move! | `9004:1` |
| `wg.evolution.evolving` | What? {pokemon} is evolving! | `100031:0` |
| `wg.evolution.stopped` | Huh? {pokemon} stopped evolving! | `100031:1` |
| `wg.evolution.evolved` | Congratulations! Your {pokemon} evolved into {species}! | `100031:2` |
| `wg.daycare.pokemon.male` | {pokemon}♂ Lv. {level} | `100036:34` |
| `wg.daycare.pokemon.female` | {pokemon}♀ Lv. {level} | `100036:35` |
| `wg.daycare.pokemon.none` | {pokemon} Lv. {level} | `100036:36` |
| `wg.hatching.oh` | Oh? | `100036:37` |
| `wg.hatching.hatched` | {pokemon} hatched from the Egg! | `100036:38` |
| `wg.hatching.nickname` | Would you like to give a nickname to the newly hatched {pokemon}? | `100036:39` |
| `wg.poison.cured` | {pokemon} was cured of poisoning. | `100022:110` |
| `wg.poison.fainted` | {pokemon} fainted! | `100019:0` (22:185, the reference's, is empty) |

**Berry trees**

| Key | English | Studio |
|---|---|---|
| `wg.berries.damp` | The soil is damp. You don't have to water it. | `100038:7` |
| `wg.berries.dry` | The soil is dry... Would you like to water it? | `100038:8` |
| `wg.berries.watered` | You watered the soil, and now it's nice and damp. | `100038:9` |

**Shops**

| Key | English | Studio line |
|---|---|---|
| `wg.shop.held` | In bag: {count} (how many the bag holds) | `100011:17`, the count after it |
| `wg.shop.in_stock` | Left: {count} (how many a limited shop has left) | `9003:0`, the count after it |
| `wg.shop.no_money` | Not enough money. | `100011:24` |
| `wg.shop.full` | The bag takes no more of it. | `100011:31` |
| `wg.shop.one` | {count} {item} for ${money}? (an item bought one at a time) | `100011:94` |
| `wg.shop.tm` | TM{number} {move} for ${money}? (a TM, bought one at a time) | `100011:35` |
| `wg.shop.how_many` | How many {item}? (`{vowel}` true if its name begins with a vowel) | `100011:23` |
| `wg.shop.confirm` | {count} {item} for ${money}? | `100011:25` |
| `wg.shop.thanks` | Thank you. | `100011:29` |
| `wg.shop.bonus` | And {count} {item} as a gift. | `100011:32` |
| `wg.shop.sell_how_many` | How many {item} will you sell? (`{vowel}` as for buying) | `100022:170` |
| `wg.shop.sell_confirm` | I can pay ${money}. Would that be OK? | `100022:171` |
| `wg.shop.sold` | Turned over the {item} and received ${money}. | `100022:172` |
| `wg.shop.cannot_sell` | {item}? Oh no, I can't buy that. | `100022:174` |
| `wg.shop.no_room` | There's no room for another Pokémon. | `100055:16` |

**Pockets**

| Key | English | Studio line |
|---|---|---|
| `wg.pocket.items` | Items | `100015:4` |
| `wg.pocket.medicine` | Medicine | `100015:0` |
| `wg.pocket.balls` | Poké Balls | `100015:1` |
| `wg.pocket.tms` | TMs | `100015:5` |
| `wg.pocket.berries` | Berries | `100015:3` |
| `wg.pocket.key_items` | Key Items | `100015:8` |
| `wg.pocket.favourites` | Favourites | `9000:151` |

**Items on the map**

| Key | English | Studio line |
|---|---|---|
| `wg.item.found` | Found {item}! | — |
| `wg.item.no_room` | No room for {item}. | — |

**Pokédex**

| Key | English | Studio line |
|---|---|---|
| `wg.pokedex.national` | National Pokédex | `100063:0` |
| `wg.pokedex.header` | {dex}   Seen {seen}   Caught {caught} | — |
| `wg.pokedex.weight` | Weight: {weight} kg | `9000:70` |
| `wg.pokedex.height` | Height: {height} m | `9000:71` |
| `wg.decimal_point` | . (between a number's units and its decimals; `,` in French) | — |
| `wg.pokedex.button_infos` | : infos (Studio's list: the entry) | `9000:6` |
| `wg.pokedex.button_list` | : alt. list (Studio's list: the other half) | `9000:8` |
| `wg.pokedex.button_quit` | : cancel (Studio's list) | `9000:9` |
| `wg.pokedex.button_habitat` | : habitat (Studio's entry, greyed until Studio's world map look) | `9000:10` |
| `wg.pokedex.button_forms` | : forms (Studio's entry) | `9000:11` |
| `wg.pokedex.button_cry` | : cry (Studio's entry) | `9000:12` |
| `wg.pokedex.button_back` | : cancel (Studio's entry) | `9000:13` |
| `wg.pokedex.number` | No. {number} (Studio's entry, before the form's name) | `100050:6` |
| `wg.pokedex.seen` | SEEN: (Studio's list) | `9000:20` |
| `wg.pokedex.caught` | OBTAINED: (Studio's list) | `9000:21` |

**The world map**

| Key | English | Studio line |
|---|---|---|
| `wg.world_map.unknown_zone` | Unknown Zone (a species living on no cell of the map shown) | `9000:31` |
| `wg.world_map.next_map` | Next map (its key's hint) | `9000:32` |
| `wg.world_map.zoom` | Zoom +/- (its key's hint) | `9000:33` |

**The honey trees**

Studio's `honey_tree_event(id)` (feature 42): the reference's own words,
with no line in Studio's texts.

| Key | English | Studio line |
|---|---|---|
| `wg.honey_tree.sweet_scent` | There is a sweet scent in the air... (no Pokémon in the tree) | — |
| `wg.honey_tree.slathered` | The bark is slathered with Honey... (a Pokémon in the tree) | — |
| `wg.honey_tree.slather` | Do you want to slather this tree with honey? | — |

**The mining game**

The wall's or the rock's words (the rock's when the event's name holds
`miningrock`), the ping, the Explorer Kit's words on the first game, the
end, and the tools' names on the engine's own look.

| Key | English | Studio line |
|---|---|---|
| `wg.mining.ask_wall` | The wall is bulging slightly. Try digging into it? | `9005:0` |
| `wg.mining.wall` | The wall is bulging slightly. (without the Explorer Kit) | `9005:1` |
| `wg.mining.ask_rock` | It seems the rock could be mined. Try mining into it? | `9005:2` |
| `wg.mining.rock` | It seems the rock could be mined. | `9005:3` |
| `wg.mining.ping` | Something pinged in the wall! {count} confirmed! | `9005:4` |
| `wg.mining.kit` | Oh? There is a message hidden in the Explorer Kit. | `9005:6` |
| `wg.mining.kit_motto` | "To exhume treasures!" | `9005:7` |
| `wg.mining.kit_tools` | I placed a pickaxe and a mace in your Explorer Kit! | `9005:8` |
| `wg.mining.kit_dynamite` | I placed a pickaxe, a mace and some dynamites in your Explorer Kit! (the dynamite unlocked) | `9005:9` |
| `wg.mining.kit_use` | Using those, you can touch the walls to dig up various items! | `9005:10` |
| `wg.mining.kit_hurry` | Try to dig up everything before the wall collapses! | `9005:11` |
| `wg.mining.kit_luck` | You can do it! Good luck youth! | `9005:12` |
| `wg.mining.fallen` | The wall has collapsed! | `9005:13` |
| `wg.mining.dug_out` | Everything has been dug up! | `9005:14` |
| `wg.mining.obtained` | You obtain the item {item}. | `9005:15` |
| `wg.mining.pickaxe` | Pickaxe | — |
| `wg.mining.mace` | Mace | — |
| `wg.mining.dynamite` | Dynamite | — |

**The slot machine**

The quit button's words on the engine's own look and on Studio's.

| Key | English | Studio line |
|---|---|---|
| `wg.slot_machine.quit` | Quit | `9000:115` |

**Voltorb Flip**

Its title, its questions and its messages; Studio's `%d` is the value named.

| Key | English | Studio line |
|---|---|---|
| `wg.voltorb.title` | Voltorb Flip | `9000:123` |
| `wg.voltorb.welcome` | Welcome to Voltorb Flip! | `9000:124` |
| `wg.voltorb.invite` | Play Voltorb Flip at level {level}? | `9000:125` |
| `wg.voltorb.play` | Play | `9000:126` |
| `wg.voltorb.info` | Info | `9000:127` |
| `wg.voltorb.leave` | Leave | `9000:128` |
| `wg.voltorb.info_question` | What do you want to know? | `9000:129` |
| `wg.voltorb.rules` | Rules | `9000:130` |
| `wg.voltorb.clues` | Clues | `9000:131` |
| `wg.voltorb.memo` | The memo | `9000:132` |
| `wg.voltorb.back` | Back | `9000:133` |
| `wg.voltorb.rules_said` | Turn the cards up: each multiplies the round's coins by its points. A Voltorb loses them all. Turn up every card worth 2 or 3 to win the round. | `9000:134` |
| `wg.voltorb.clues_said` | Each column and each row tells the points of its cards and how many Voltorbs hide in it. | `9000:135` |
| `wg.voltorb.memo_said` | Choose one of the memo's marks, then a card face down to mark it or take its mark off. The memo's last row puts it away. | `9000:136` |
| `wg.voltorb.quit_question` | Quitting now pockets {coins} coins. Quit now? | `9000:137` |
| `wg.voltorb.yes` | Yes | `9000:95` |
| `wg.voltorb.no` | No | `9000:96` |
| `wg.voltorb.pocketed` | You pocketed {coins} coins! | `9000:138` |
| `wg.voltorb.level_down` | The game went down to level {level}. | `9000:139` |
| `wg.voltorb.won` | You won! | `9000:140` |
| `wg.voltorb.all_found` | Every card worth 2 or 3 points is turned up... | `9000:141` |
| `wg.voltorb.won_coins` | You won {coins} coins! | `9000:142` |
| `wg.voltorb.level_up` | The game went up to level {level}: the coins are higher. | `9000:143` |
| `wg.voltorb.lost` | You lost every coin of the round... | `9000:144` |
| `wg.voltorb.level_label` | L{level} | `9000:145` |

**Wild Pokémon**

| Key | English | Studio line |
|---|---|---|
| `wg.wild.appeared` | A wild {name} appeared! (alone, or in place of one of its horde) | `100018:1` |
| `wg.wild.appeared.two` | A wild {name} and {other} appeared! (a double) | `100073:2` |
| `wg.wild.appeared.three` | A wild {name}, {other} and {third} appeared! (a triple) | `100073:3` |
| `wg.field_moves.nothing_here` | There doesn't seem to be anything here... (Sweet Scent, no wild Pokémon) | `100039:7` |
| `wg.field_moves.scent_faded` | The sweet scent faded for some reason... (Sweet Scent, under a weather) | `100039:8` |
| `wg.radar.charging` | Battery: {steps}. Walk to charge it! (the Poké Radar, `{steps}` walked since its last use) | `100039:6` |
| `wg.radar.nothing` | There doesn't seem to be anything here... (the Poké Radar, nothing rustling) | `100039:7` |
| `wg.radar.chain` | Chain: {count} (the Poké Radar's chain on the map, if the game shows it) | — |
| `wg.repel.linger` | Since a repellent's effects still linger, you can't use this now. | `100022:47` |
| `wg.repel.off` | The repellent's effect wore off! | `100039:0` |
| `wg.repel.again` | The repellent's effect wore off! Use another? | `100039:1` |

**Battles**

A message about a Pokémon of the foe's side ends in `.wild` (a wild one's)
or `.foe` (a trainer's): Studio's next two lines. A stat's change is
`wg.battle.stat.<stat>.<change>` (`attack`, `defense`, `special_attack`,
`special_defense`, `speed`, `accuracy`, `evasion`; `rose`, `rose_sharply`,
`rose_drastically`, `fell`, `fell_harshly`, `fell_severely`, `max`, `min`):
`100019:27` and after (`studio_battle_texts.gd`). Placeholders: `{pokemon}`,
`{move}`.

| Key | English | Studio line |
|---|---|---|
| `wg.battle.go` | Go! {pokemon}! | `100018:12` |
| `wg.battle.go.two` | Go! {pokemon} and {other}! (a double) | `100018:13` |
| `wg.battle.go.three` | Go! {pokemon}, {other}, and {third}! (a triple) | `100018:14` |
| `wg.battle.shift` | {pokemon} moved to the center! (a triple's Shift) | `100059:316` |
| `wg.battle.shift.foe` | The opposing {pokemon} moved to the center! (a wild one's too) | `100059:318` |
| `wg.battle.rotate.left` | {trainer}'s Pokémon rotated to the left! (a rotation battle's right one in; 18:40 the same words) | `100018:39` |
| `wg.battle.rotate.right` | {trainer}'s Pokémon rotated to the right! (a rotation battle's left one in; 18:42 the same words) | `100018:41` |
| `wg.battle.go.in_charge` | You're in charge, {pokemon}! | `100018:22` |
| `wg.battle.go.for_it` | Go for it, {pokemon}! | `100018:23` |
| `wg.battle.go.little_more` | Just a little more! Hang in there, {pokemon}! | `100018:24` |
| `wg.battle.go.weak` | Your opponent's weak! Get 'em, {pokemon}! | `100018:25` |
| `wg.battle.come_back.switch` | {pokemon}, switch out! Come back! | `100018:26` |
| `wg.battle.come_back` | {pokemon}, come back! | `100018:27` |
| `wg.battle.come_back.enough` | {pokemon}, that's enough! Come back! | `100018:28` |
| `wg.battle.come_back.ok` | OK, {pokemon}! Come back! | `100018:29` |
| `wg.battle.come_back.good_job` | Good job, {pokemon}! Come back! | `100018:30` |
| `wg.battle.what_will` | What will {pokemon} do? | `100018:71` |
| `wg.battle.already_chosen` | {pokemon} has already been selected. (a double's switch) | `100020:83` |
| `wg.battle.menu.fight` | FIGHT | `100032:0` |
| `wg.battle.menu.bag` | BAG | `100032:1` |
| `wg.battle.menu.pokemon` | POKÉMON | `100032:2` |
| `wg.battle.menu.run` | RUN | `100032:3` |
| `wg.battle.safari.bait` | You throw a bait at the wild {pokemon}! | `100071:1` |
| `wg.battle.safari.mud` | You throw mud at the wild {pokemon}! | `100071:4` |
| `wg.battle.safari.eating` | The wild {pokemon} is busy eating! | `100071:7` |
| `wg.battle.safari.angry` | The wild {pokemon} is beside itself with anger! | `100071:10` |
| `wg.battle.safari.flees` | The wild {pokemon} flees! | `100071:13` |
| `wg.battle.safari.watches` | The wild {pokemon} watches you carefully… | `100071:16` |
| `wg.battle.safari.no_balls` | You have no Safari Balls left! | `100071:18` |
| `wg.battle.safari.balls_left` | You have {count} Safari Balls left! | `100071:19` |
| `wg.battle.safari.menu.ball` | BALL (a Safari battle's menu) | — |
| `wg.battle.safari.menu.bait` | BAIT (a Safari battle's menu) | — |
| `wg.battle.safari.menu.mud` | MUD (a Safari battle's menu) | — |
| `wg.safari.over` | Your Safari Game is over! (a visit's end) | — |
| `wg.battle.pp` | PP {pp}/{max} | — |
| `wg.battle.target.super_effective` | Super effective (a target's line, by the move's efficiency on it) | `8999:23` |
| `wg.battle.target.no_effect` | No effect (a target's line, by the move's efficiency on it) | `8999:24` |
| `wg.battle.target.not_very_effective` | Not very effective (a target's line, by the move's efficiency on it) | `8999:25` |
| `wg.battle.target.effective` | Effective (a target's line, by the move's efficiency on it) | `8999:22` |
| `wg.battle.button.information` | Information (Studio's Y button on the menu: the player's bars) | — |
| `wg.battle.button.description` | Description (Studio's X button on the moves: the move's description) | — |
| `wg.battle.shift.button` | SHIFT (Studio's X button on a triple's menu) | `100032:4` |
| `wg.battle.mega.button` | Mega Evolution (the Mega button on the moves) | — |
| `wg.battle.lost.no_more` | {player} has no more Pokémon that can fight! | `100018:56` |
| `wg.battle.lost.dropped` | {player} panicked and dropped ${money}... | `100018:57` |
| `wg.battle.lost.blacked_out` | {player} blacked out! | `100018:59` |
| `wg.battle.trainer.challenge` | You are challenged by {title} {name}! | `100018:8` |
| `wg.battle.trainer.challenge.two` | You are challenged by {title} {name} and {other_title} {other_name}! (two trainers) | `100018:10` |
| `wg.battle.trainer.challenge.three` | You are challenged by {title} {name}, {other_title} {other_name} and {third_title} {third_name}! (three trainers) | `100073:0` |
| `wg.battle.trainer.sent_out` | {title} {name} sent out {pokemon}! | `100018:15` |
| `wg.battle.trainer.sent_out.two` | {title} {name} sent out {pokemon} and {other}! (a double) | `100018:16` |
| `wg.battle.trainer.sent_out.three` | {title} {name} sent out {pokemon}, {other}, and {third}! (a triple) | `100018:17` |
| `wg.battle.player.sent_out` | {player} sent out {pokemon}! (beside an ally) | `100018:18` |
| `wg.battle.trainer.withdrew` | {title} {name} withdrew {pokemon}! | `100018:31` |
| `wg.battle.trainer.switch_offer` | {title} {name} is about to send in {pokemon}. Will you switch your Pokémon? | `100018:21` |
| `wg.battle.trainer.defeated` | You defeated {title} {name}! | `100018:46` |
| `wg.battle.trainer.defeated.two` | You beat {title} {name} and {other_title} {other_name}! (two trainers) | `100018:47` |
| `wg.battle.trainer.prize` | {player} received ${money} for winning! | `100018:60` |
| `wg.battle.trainer.paid` | {player} gave ${money} to the winner... | `100018:58` |
| `wg.battle.gained` | {pokemon} gained {exp} Exp. Points! | `100018:43` |
| `wg.battle.gained.boosted` | {pokemon} gained a boosted {exp} Exp. Points! | `100018:44` |
| `wg.battle.gained.shared` | The rest of your team gained Exp. Points thanks to the Exp. Share! | `100018:45` |
| `wg.battle.gained.team` | The rest of your team gained Exp. Points! (with no Exp. Share, from the eighth generation) | — |
| `wg.battle.failed` | But it failed! | `100018:74` |
| `wg.battle.substitute.weak` | But it does not have enough HP left to make a substitute! | `100018:129` |
| `wg.battle.got_away` | You got away safely! | `100018:75` |
| `wg.battle.no_escape` | You couldn't get away! | `100018:76` |
| `wg.battle.cannot_escape` | You can't escape! | `100018:77` |
| `wg.battle.no_running` | No! There's no running from a Trainer battle! | `100018:79` |
| `wg.battle.hurt_itself` | It hurt itself in its confusion! | `100018:83` |
| `wg.battle.critical` | A critical hit! | `100018:84` |
| `wg.battle.critical_on` | A critical hit on {pokemon}! (a move striking several) | `100019:384` |
| `wg.battle.no_pp` | But there was no PP left for the move! | `100018:85` |
| `wg.battle.hit_times` | Hit {count} times! | `100018:33` |
| `wg.battle.changed_form` | {pokemon} changed Forme! (Relic Song) | `100022:157` |
| `wg.battle.magnitude.4` | Magnitude 4! | `100018:108` |
| `wg.battle.magnitude.5` | Magnitude 5! | `100018:109` |
| `wg.battle.magnitude.6` | Magnitude 6! | `100018:110` |
| `wg.battle.magnitude.7` | Magnitude 7! | `100018:111` |
| `wg.battle.magnitude.8` | Magnitude 8! | `100018:112` |
| `wg.battle.magnitude.9` | Magnitude 9! | `100018:113` |
| `wg.battle.magnitude.10` | Magnitude 10! | `100018:114` |
| `wg.battle.metronome` | Waggling a finger let it use {move}! | `100018:126` |
| `wg.battle.nature_power` | Nature Power turned into {move}! | `100018:127` |
| `wg.battle.nothing` | But nothing happened! | `100018:106` |
| `wg.battle.struggle` | Struggle (the move's name when the game has none) | `100006:165` |
| `wg.battle.one_hit_ko` | It's a one-hit KO! | `100018:100` |
| `wg.battle.no_effect_at_all` | But it had no effect! | `100018:70` |
| `wg.battle.reflect` | Reflect raised your team's Defense! | `100018:130` |
| `wg.battle.reflect.foe` | Reflect raised the opposing team's Defense! | `100018:131` |
| `wg.battle.reflect.ended` | Your team's Reflect wore off! | `100018:132` |
| `wg.battle.reflect.ended.foe` | The opposing team's Reflect wore off! | `100018:133` |
| `wg.battle.rainbow` | A rainbow appeared in the sky on your team's side! | `100018:170` |
| `wg.battle.rainbow.foe` | A rainbow appeared in the sky on the opposing team's side! | `100018:171` |
| `wg.battle.rainbow.ended` | The rainbow on your team's side disappeared! | `100018:172` |
| `wg.battle.rainbow.ended.foe` | The rainbow on the opposing team's side disappeared! | `100018:173` |
| `wg.battle.sea_of_fire` | A sea of fire enveloped your team! | `100018:174` |
| `wg.battle.sea_of_fire.foe` | A sea of fire enveloped the opposing team! | `100018:175` |
| `wg.battle.sea_of_fire.ended` | The sea of fire around your team disappeared! | `100018:176` |
| `wg.battle.sea_of_fire.ended.foe` | The sea of fire around the opposing team disappeared! | `100018:177` |
| `wg.battle.swamp` | A swamp enveloped your team! | `100018:178` |
| `wg.battle.swamp.foe` | A swamp enveloped the opposing team! | `100018:179` |
| `wg.battle.swamp.ended` | The swamp around your team disappeared! | `100018:180` |
| `wg.battle.swamp.ended.foe` | The swamp around the opposing team disappeared! | `100018:181` |
| `wg.battle.pledge.joined` | The two moves have become one! It's a combined move! | `100018:193` |
| `wg.battle.pledge.waiting` | {pokemon} is waiting for {other}'s move... | `100019:1152` |
| `wg.battle.pledge.waiting.wild` | The wild {pokemon} is waiting for the wild {other}'s move... | `100019:1156` |
| `wg.battle.pledge.waiting.foe` | The opposing {pokemon} is waiting for the opposing {other}'s move... | `100019:1158` |
| `wg.battle.light_screen` | Light Screen raised your team's Special Defense! | `100018:134` |
| `wg.battle.light_screen.foe` | Light Screen raised the opposing team's Special Defense! | `100018:135` |
| `wg.battle.light_screen.ended` | Your team's Light Screen wore off! | `100018:136` |
| `wg.battle.light_screen.ended.foe` | The opposing team's Light Screen wore off! | `100018:137` |
| `wg.battle.aurora_veil` | Aurora Veil made your team stronger against physical and special moves! | — |
| `wg.battle.aurora_veil.foe` | Aurora Veil made the opposing team stronger against physical and special moves! | — |
| `wg.battle.aurora_veil.ended` | Your team's Aurora Veil wore off! | — |
| `wg.battle.aurora_veil.ended.foe` | The opposing team's Aurora Veil wore off! | — |
| `wg.battle.water_sport` | Fire's power was weakened! | `100018:118` |
| `wg.battle.water_sport.ended` | The effects of Water Sport have faded. | `100018:119` |
| `wg.battle.mud_sport` | Electricity's power was weakened! | `100018:120` |
| `wg.battle.mud_sport.ended` | The effects of Mud Sport have faded. | `100018:121` |
| `wg.battle.magic_room` | It created a bizarre area in which Pokémon’s held items lose their effects! (Magic Room) | `100018:186` |
| `wg.battle.magic_room.ended` | Magic Room wore off, and held items’ effects returned to normal! | `100018:187` |
| `wg.battle.trick_room.ended` | The twisted dimensions returned to normal! | `100018:122` |
| `wg.battle.gravity` | Gravity intensified! | `100018:123` |
| `wg.battle.gravity.ended` | Gravity returned to normal! | `100018:124` |
| `wg.battle.pain_split` | The battlers shared their pain! | `100018:117` |
| `wg.battle.powder.exploded` | When the flame touched the powder on the Pokémon, it exploded! | `100018:259` |
| `wg.battle.wonder_room` | It created a bizarre area in which Defense and Sp. Def stats are swapped! | `100018:184` |
| `wg.battle.wonder_room.ended` | Wonder Room wore off, and Defense and Sp. Def stats returned to normal! | `100018:185` |
| `wg.battle.happy_hour` | Everyone is caught up in the happy atmosphere! | `100018:255` |
| `wg.battle.ion_deluge` | A deluge of ions showers the battlefield! | `100018:257` |
| `wg.battle.fairy_lock` | No one will be able to run away during the next turn! | `100018:258` |
| `wg.battle.celebrate` | Congratulations, {player}! | `100018:267` |
| `wg.battle.rain` | It started to rain! | `100018:88` |
| `wg.battle.rain.ended` | The rain stopped. | `100018:93` |
| `wg.battle.sunny` | The sunlight turned harsh! | `100018:87` |
| `wg.battle.sunny.ended` | The sunlight faded. | `100018:92` |
| `wg.battle.sandstorm` | A sandstorm kicked up! | `100018:89` |
| `wg.battle.sandstorm.raging` | The sandstorm is raging. | `100018:98` |
| `wg.battle.sandstorm.ended` | The sandstorm subsided. | `100018:94` |
| `wg.battle.hail` | It started to hail! | `100018:90` |
| `wg.battle.hail.raging` | The hail is crashing down. | `100018:99` |
| `wg.battle.hail.ended` | The hail stopped. | `100018:95` |
| `wg.battle.snow` | It started to snow! | — |
| `wg.battle.snow.ended` | The snow stopped. | — |
| `wg.battle.fog` | Fog crept up as thick as soup! (said only when a game starts it: the map's is on unsaid) | `100018:91` |
| `wg.battle.fog.ended` | The fog lifted. (Defog) | `100018:96` |
| `wg.battle.hardsun` | The sunlight turned extremely harsh! | `100018:271` |
| `wg.battle.hardsun.ended` | The harsh sunlight faded. | `100018:272` |
| `wg.battle.hardsun.refused` | The extremely harsh sunlight was not lessened at all! (a weather move under it) | `100018:278` |
| `wg.battle.hardsun.evaporated` | The Water-type attack evaporated in the harsh sunlight! | `100018:276` |
| `wg.battle.hardrain` | A heavy rain began to fall! | `100018:269` |
| `wg.battle.hardrain.ended` | The heavy rain has lifted! | `100018:270` |
| `wg.battle.hardrain.refused` | There is no relief from this heavy rain! (a weather move under it) | `100018:277` |
| `wg.battle.hardrain.fizzled` | The Fire-type attack fizzled out in the heavy rain! | `100018:275` |
| `wg.battle.strong_winds` | A mysterious air current is protecting Flying-type Pokémon! | `100018:273` |
| `wg.battle.strong_winds.ended` | The mysterious air current has dissipated! | `100018:274` |
| `wg.battle.strong_winds.refused` | The mysterious air current blows on regardless! (a weather move under it) | `100018:280` |
| `wg.battle.strong_winds.weakened` | The mysterious air current weakened the attack! (a move super effective on a Flying type) | `100018:279` |
| `wg.battle.perish_song` | All Pokémon that hear the song will faint in three turns! | `100018:125` |
| `wg.battle.sandstorm.buffeted` | {pokemon} is buffeted by the sandstorm! | `100019:396` |
| `wg.battle.hail.buffeted` | {pokemon} is buffeted by the hail! | `100019:399` |
| `wg.battle.electric_terrain.protected` | {pokemon} surrounds itself with electrified terrain! | `100019:1207` |
| `wg.battle.psychic_terrain.protected` | {pokemon} is protected by the Psychic Terrain! | `100059:1872` |
| `wg.battle.weather_gone` | The effects of the weather disappeared. (Air Lock, Cloud Nine) | `100018:97` |
| `wg.battle.mold_breaker` | {pokemon} breaks the mold! | `100019:442` |
| `wg.battle.teravolt` | {pokemon} is radiating a bursting aura! | `100019:502` |
| `wg.battle.turboblaze` | {pokemon} is radiating a blazing aura! | `100019:505` |
| `wg.battle.shuddered` | {pokemon} shuddered! (Anticipation) | `100019:436` |
| `wg.battle.forewarn` | It was alerted to {pokemon}’s {move}! (Forewarn) | `100019:433` |
| `wg.battle.pressure` | {pokemon} is exerting its pressure! (Pressure) | `100019:487` |
| `wg.battle.frisked` | {pokemon} frisked {target} and found its {item}! | `100019:439` |
| `wg.battle.two_abilities` | {pokemon} has two Abilities! | `100059:2062` |
| `wg.battle.unnerve` | The opposing team is too nervous to eat Berries! | `100018:183` |
| `wg.battle.unnerve.foe` | Your team is too nervous to eat Berries! | `100018:182` |
| `wg.battle.stats_not_lowered` | {pokemon}'s stats were not lowered! (Clear Body) | `100019:198` |
| `wg.battle.cannot_be_confused` | {pokemon} doesn't become confused! (Own Tempo) | `100019:357` |
| `wg.battle.sweet_veil` | {pokemon} surrounded itself with a veil of sweetness! | `100019:1186` |
| `wg.battle.flower_veil` | {pokemon} surrounded itself with a veil of petals! (Flower Veil) | `100019:1180` |
| `wg.battle.accuracy_not_lowered` | {pokemon}'s accuracy was not lowered! (Keen Eye) | `100019:207` |
| `wg.battle.attack_not_lowered` | {pokemon}'s Attack was not lowered! (Hyper Cutter) | `100019:201` |
| `wg.battle.defense_not_lowered` | {pokemon}'s Defense was not lowered! (Big Pecks) | `100019:204` |
| `wg.battle.poison_touch` | It poisoned {pokemon}! (Poison Touch) | `100019:472` |
| `wg.battle.synchronized` | It is completely synchronized with {pokemon}! (Synchronize) | `100019:1159` |
| `wg.battle.flash_fire` | The power of {pokemon}'s Fire-type moves rose! (Flash Fire) | `100019:427` |
| `wg.battle.pickpocketed` | It stole {pokemon}'s {item}! (Pickpocket, the user named) | `100019:460` |
| `wg.battle.traced` | It traced {pokemon}'s {ability}! (Trace, the foe named) | `100019:381` |
| `wg.battle.shadow_tag` | {pokemon}'s {ability} prevents switching! (Shadow Tag, its holder named) | `100019:881` |
| `wg.battle.illusion_off` | {pokemon}'s illusion wore off! (Illusion) | `100019:478` |
| `wg.battle.loafing` | {pokemon} is loafing around! (Truant) | `100019:445` |
| `wg.battle.acquired` | {pokemon} acquired {ability}! (Entrainment, Simple Beam, Worry Seed, Role Play) | `100019:405` |
| `wg.battle.swapped_abilities` | {pokemon} swapped Abilities with its target! (Skill Swap) | `100019:508` |
| `wg.battle.mummy` | {pokemon}'s Ability became Mummy! (Mummy) | `100019:463` |
| `wg.battle.lingering_aroma` | A lingering aroma clings to {pokemon}! (Lingering Aroma) | `100066:1610` |
| `wg.battle.tablets_of_ruin` | {pokemon}'s Tablets of Ruin weakened the Attack of all surrounding Pokémon! (Tablets of Ruin) | `100066:1658` |
| `wg.battle.sword_of_ruin` | {pokemon}'s Sword of Ruin weakened the Defense of all surrounding Pokémon! (Sword of Ruin) | `100066:1654` |
| `wg.battle.vessel_of_ruin` | {pokemon}'s Vessel of Ruin weakened the Sp. Atk of all surrounding Pokémon! (Vessel of Ruin) | `100066:1650` |
| `wg.battle.beads_of_ruin` | {pokemon}'s Beads of Ruin weakened the Sp. Def of all surrounding Pokémon! (Beads of Ruin) | `100066:1662` |
| `wg.battle.supersweet_syrup` | A supersweet aroma is wafting from the syrup covering {pokemon}! (Supersweet Syrup) | `100066:1750` |
| `wg.battle.supreme_overlord` | {pokemon} gained strength from the fallen! (Supreme Overlord) | `100066:1666` |
| `wg.battle.orichalcum_pulse` | {pokemon} turned the sunlight harsh, sending its ancient pulse into a frenzy! (Orichalcum Pulse, the sun it brings) | `100066:1686` |
| `wg.battle.orichalcum_pulse.already` | {pokemon} basked in the sunlight, sending its ancient pulse into a frenzy! (Orichalcum Pulse, in the sun already) | `100066:1690` |
| `wg.battle.hadron_engine` | {pokemon} turned the ground into Electric Terrain, energizing its futuristic engine! (Hadron Engine, the terrain it brings) | `100066:1694` |
| `wg.battle.hadron_engine.already` | {pokemon} used the Electric Terrain to energize its futuristic engine! (Hadron Engine, on Electric Terrain already) | `100066:1698` |
| `wg.battle.charged_up` | Being hit by {move} charged {pokemon} with power! (Electromorphosis, Wind Power) | `100066:1614` |
| `wg.battle.mimicry` | {pokemon}'s type changed to {type}! () | `100059:1212` |
| `wg.battle.mimicry.ended` | {pokemon} returned to its original type! () | `100059:2002` |
| `wg.battle.zero_to_hero` | {pokemon} underwent a heroic transformation! () | `100066:1618` |
| `wg.battle.protosynthesis` | The harsh sunlight activated {pokemon}'s Protosynthesis! (Protosynthesis, in the sun) | `100066:1630` |
| `wg.battle.protosynthesis.booster` | {pokemon} used its Booster Energy to activate Protosynthesis! (by its Booster Energy) | `100066:1626` |
| `wg.battle.protosynthesis.ended` | The effects of {pokemon}'s Protosynthesis wore off! (the sun over) | `100066:1634` |
| `wg.battle.quark_drive` | The Electric Terrain activated {pokemon}'s Quark Drive! (Quark Drive, on Electric Terrain) | `100066:1642` |
| `wg.battle.quark_drive.booster` | {pokemon} used its Booster Energy to activate its Quark Drive! (by its Booster Energy) | `100066:1638` |
| `wg.battle.quark_drive.ended` | The effects of {pokemon}'s Quark Drive wore off! (the terrain over) | `100066:1646` |
| `wg.battle.heightened.attack` | {pokemon}'s Attack was heightened! (Protosynthesis, Quark Drive: the stat raised) | `100066:1702` |
| `wg.battle.heightened.defense` | {pokemon}'s Defense was heightened! (Protosynthesis, Quark Drive: the stat raised) | `100066:1706` |
| `wg.battle.heightened.special_attack` | {pokemon}'s Sp. Atk was heightened! (Protosynthesis, Quark Drive: the stat raised) | `100066:1710` |
| `wg.battle.heightened.special_defense` | {pokemon}'s Sp. Def was heightened! (Protosynthesis, Quark Drive: the stat raised) | `100066:1714` |
| `wg.battle.heightened.speed` | {pokemon}'s Speed was heightened! (Protosynthesis, Quark Drive: the stat raised) | `100066:1718` |
| `wg.battle.commander` | {pokemon} was swallowed by {target} and became {target}'s commander! (Commander) | `100066:1622` |
| `wg.battle.taken_over` | {pokemon}’s {ability} was taken over! (Power of Alchemy, Receiver: the holder named, the fainted ally's ability said) | `100059:1902` |
| `wg.battle.protean` | {pokemon} transformed into the {type} type! (Protean) | `100019:899` |
| `wg.battle.type_changed` | {pokemon} transformed into the {type} type! (Soak, Camouflage, Conversion, Conversion 2) | `100019:899` |
| `wg.battle.burned_out` | {pokemon} burned itself out! (Burn Up) | `100059:1856` |
| `wg.battle.fell_for_feint` | {pokemon} fell for the feint! (Feint, Hyperspace Hole) | `100019:526` |
| `wg.battle.throat_chop` | The effects of Throat Chop prevent {pokemon} from using certain moves! (Throat Chop) | `100059:1860` |
| `wg.battle.stole_boosts` | {pokemon} stole the target’s boosted stats! (Spectral Thief) | `100059:1934` |
| `wg.battle.burned_up` | {pokemon}’s {item} was burned up! (Incinerate) | `100019:1114` |
| `wg.battle.hurt_by_item` | {pokemon} is hurt by its {item}! (Life Orb) | `100019:1044` |
| `wg.battle.rocky_helmet` | {pokemon} was hurt by the Rocky Helmet! | `100019:424` |
| `wg.battle.rough_skin` | {pokemon} was hurt! (Rough Skin's, Iron Barbs's contact) | `100019:430` |
| `wg.battle.spikes.hurt` | {pokemon} is hurt by the spikes! | `100019:854` |
| `wg.battle.stealth_rock.hurt` | Pointed stones dug into {pokemon}! | `100019:857` |
| `wg.battle.sticky_web.caught` | {pokemon} was caught in a sticky web! | `100019:1222` |
| `wg.battle.court_change` | {pokemon} swapped the battle effects affecting each side of the field! | `100059:1970` |
| `wg.battle.ability_suppressed` | {pokemon}’s Ability was suppressed! (Gastro Acid) | `100019:565` |
| `wg.battle.embargo` | {pokemon} can’t use items anymore! (Embargo; an item of the bag refused on it) | `100019:727` |
| `wg.battle.embargo.ended` | {pokemon} can use items again! | `100019:730` |
| `wg.battle.cannot_use` | {pokemon} cannot use {move}! (Choice items) | `100019:911` |
| `wg.battle.disabled` | {pokemon}’s {move} was disabled! (Cursed Body, Disable) | `100019:592` |
| `wg.battle.is_disabled` | {pokemon}’s {move} is disabled! | `100019:595` |
| `wg.battle.disable_ended` | {pokemon}’s move is no longer disabled! | `100019:598` |
| `wg.battle.heal_blocked` | {pokemon} was prevented from healing! | `100019:884` |
| `wg.battle.aroma_veil.protected` | {pokemon} is protected by Aroma Veil! | `100019:1183` |
| `wg.battle.heal_block_ended` | {pokemon}’s Heal Block wore off! | `100019:887` |
| `wg.battle.heal_prevented` | {pokemon} was prevented from healing due to Heal Block! | `100019:890` |
| `wg.battle.heal_move_blocked` | {pokemon} can’t use {move} because of Heal Block! | `100019:893` |
| `wg.battle.substitute.put_in` | {pokemon} put in a substitute! | `100019:785` |
| `wg.battle.substitute.already` | {pokemon} already has a substitute! | `100019:788` |
| `wg.battle.substitute.took` | The substitute took damage for {pokemon}! | `100019:791` |
| `wg.battle.substitute.faded` | {pokemon}’s substitute faded! | `100019:794` |
| `wg.battle.leech_seed.seeded` | {pokemon} was seeded! | `100019:607` |
| `wg.battle.leech_seed.sapped` | {pokemon}’s health is sapped by Leech Seed! | `100019:610` |
| `wg.battle.pay_day.scattered` | Coins were scattered everywhere! (Pay Day) | `100018:128` |
| `wg.battle.attract.fell` | {pokemon} fell in love! (Attract) | `100019:327` |
| `wg.battle.attract.in_love` | {pokemon} is in love with {loved}! | `100019:333` |
| `wg.battle.attract.immobilized` | {pokemon} is immobilized by love! | `100019:336` |
| `wg.battle.attract.over` | {pokemon} got over its infatuation. | `100019:339` |
| `wg.battle.taunt.fell` | {pokemon} fell for the taunt! (Taunt) | `100019:568` |
| `wg.battle.taunt.refused` | {pokemon} can’t use {move} after the taunt! | `100019:571` |
| `wg.battle.taunt.ended` | {pokemon}’s taunt wore off! | `100019:574` |
| `wg.battle.rest.stays_awake` | {pokemon} stays awake! (Rest) | `100019:451` |
| `wg.battle.rest.healthy` | {pokemon} slept and became healthy! | `100019:638` |
| `wg.battle.uproar.caused` | {pokemon} caused an uproar! (Uproar's first turn) | `100019:703` |
| `wg.battle.uproar.woke` | The uproar woke {pokemon}! (a Pokémon asleep woken by Uproar) | `100019:706` |
| `wg.battle.uproar.kept_awake` | But the uproar kept {pokemon} awake! (sleep refused during an uproar) | `100019:709` |
| `wg.battle.uproar.making` | {pokemon} is making an uproar! (each end of turn of an uproar) | `100019:715` |
| `wg.battle.uproar.calmed` | {pokemon} calmed down. (an uproar's end) | `100019:718` |
| `wg.battle.bide.storing` | {pokemon} is storing energy! (Bide's first two turns) | `100019:745` |
| `wg.battle.bide.unleashed` | {pokemon} unleashed its energy! (Bide's third turn) | `100019:748` |
| `wg.battle.after_you` | {pokemon} took the kind offer! (After You's target moving next) | `100019:1140` |
| `wg.battle.quash` | {pokemon}’s move was postponed! (Quash's target moving last) | `100019:1137` |
| `wg.battle.dark_aura` | {pokemon} is radiating a dark aura! (as its holder comes in) | `100019:1201` |
| `wg.battle.fairy_aura` | {pokemon} is radiating a fairy aura! (as its holder comes in) | `100019:1204` |
| `wg.battle.aura_break` | {pokemon} reversed all other Pokémon’s auras! (as its holder comes in) | `100019:1231` |
| `wg.battle.focus_punch.focusing` | {pokemon} is tightening its focus! (Focus Punch's start of turn) | `100019:616` |
| `wg.battle.beak_blast.heating` | {pokemon} started heating up its beak! (Beak Blast's start of turn) | `100059:1880` |
| `wg.battle.shell_trap.set` | {pokemon} set a shell trap! (Shell Trap's start of turn) | `100059:1884` |
| `wg.battle.shell_trap.failed` | {pokemon}’s shell trap didn’t work! (Shell Trap not set off) | `100059:1888` |
| `wg.battle.destiny_bond` | {pokemon} is hoping to take its attacker down with it! (Destiny Bond used) | `100019:626` |
| `wg.battle.destiny_bond.taken` | {pokemon} took its attacker down with it! (Destiny Bond's holder knocked out) | `100019:629` |
| `wg.battle.mimic` | {pokemon} learned {move}! (Mimic) | `100019:688` |
| `wg.battle.sketch` | {pokemon} sketched {move}! (Sketch) | `100019:691` |
| `wg.battle.spite` | It reduced the PP of {pokemon}’s {move} by {count}! (Spite) | `100019:641` |
| `wg.battle.grudge` | {pokemon} wants its target to bear a grudge! (Grudge used) | `100019:632` |
| `wg.battle.grudge.taken` | {pokemon}’s {move} lost all of its PP due to the grudge! (Grudge's holder knocked out) | `100019:635` |
| `wg.battle.encore` | {pokemon} received an encore! (Encore used) | `100019:559` |
| `wg.battle.encore.ended` | {pokemon}’s encore ended! (Encore over) | `100019:562` |
| `wg.battle.torment` | {pokemon} was subjected to torment! (Torment used) | `100019:577` |
| `wg.battle.torment.refused` | {pokemon} can’t use the same move twice in a row due to the torment! (a tormented Pokémon's last move chosen) | `100019:580` |
| `wg.battle.imprison` | {pokemon} sealed any moves its target shares with it! (Imprison used) | `100019:586` |
| `wg.battle.imprison.refused` | {pokemon} can’t use its sealed {move}! (a move sealed by a foe's Imprison) | `100019:589` |
| `wg.battle.snatch` | {pokemon} waits for a target to make a move! (Snatch used) | `100019:751` |
| `wg.battle.magic_coat` | {pokemon} shrouded itself with Magic Coat! (Magic Coat used) | `100019:761` |
| `wg.battle.snatched` | {pokemon} snatched {target}’s move! (Snatch: the player's Pokémon stealing its ally's move) | `100019:754` |
| `wg.battle.snatched.at_wild` | {pokemon} snatched the wild {target}’s move! (from a wild one) | `100019:755` |
| `wg.battle.snatched.at_foe` | {pokemon} snatched the opposing {target}’s move! (from a trainer's) | `100019:756` |
| `wg.battle.snatched.wild` | The wild {pokemon} snatched {target}’s move! (a wild one from the player's) | `100019:757` |
| `wg.battle.snatched.at_wild.wild` | The wild {pokemon} snatched the wild {target}’s move! (a wild one from a wild one) | `100019:758` |
| `wg.battle.snatched.foe` | The opposing {pokemon} snatched {target}’s move! (a trainer's from the player's) | `100019:759` |
| `wg.battle.snatched.at_foe.foe` | The opposing {pokemon} snatched the opposing {target}’s move! (a trainer's from a trainer's) | `100019:760` |
| `wg.battle.reflect_type` | {pokemon}’s type became the same as {target}’s type! (Reflect Type: the player's Pokémon copying its ally's types) | `100019:1095` |
| `wg.battle.reflect_type.at_wild` | {pokemon}’s type became the same as the wild {target}’s type! (from a wild one) | `100019:1096` |
| `wg.battle.reflect_type.at_foe` | {pokemon}’s type became the same as the opposing {target}’s type! (from a trainer's) | `100019:1097` |
| `wg.battle.reflect_type.wild` | The wild {pokemon}’s type became the same as {target}’s type! (a wild one from the player's) | `100019:1098` |
| `wg.battle.reflect_type.at_wild.wild` | The wild {pokemon}’s type became the same as the wild {target}’s type! (a wild one from a wild one) | `100019:1099` |
| `wg.battle.reflect_type.foe` | The opposing {pokemon}’s type became the same as {target}’s type! (a trainer's from the player's) | `100019:1100` |
| `wg.battle.reflect_type.at_foe.foe` | The opposing {pokemon}’s type became the same as the opposing {target}’s type! (a trainer's from a trainer's) | `100019:1101` |
| `wg.battle.yawn.drowsy` | {pokemon} grew drowsy! | `100019:667` |
| `wg.battle.yawn.failed_to_affect` | But it failed to affect {pokemon}! (Yawn) | `100059:2048` |
| `wg.battle.pay_day.picked_up` | {player} picked up ${money}! (Pay Day's coins, a wild battle) | `100018:61` |
| `wg.battle.quick_claw` | {pokemon}’s {item} let it move first! (Quick Claw) | `100019:1031` |
| `wg.battle.white_herb` | {pokemon} returned its status to normal using its {item}! (White Herb) | `100019:1016` |
| `wg.battle.throat_spray` | The {item} raised {pokemon}’s Special Attack! (Throat Spray) | `100019:950` |
| `wg.battle.mirror_herb` | {pokemon} used its Mirror Herb to mirror its opponent’s stat changes! | `100019:1253` |
| `wg.battle.fled` | {pokemon} fled from battle! (Run Away; a wild foe running away) | `100019:767` |
| `wg.battle.schooling` | {pokemon} formed a school! (Schooling) | `100059:1864` |
| `wg.battle.schooling.ended` | {pokemon} stopped schooling! | `100059:1868` |
| `wg.battle.power_construct` | {pokemon} transformed into its Complete Forme! (Power Construct) | `100059:1922` |
| `wg.battle.zen_mode` | Zen Mode triggered! (Zen Mode, naming no Pokémon) | `100018:191` |
| `wg.battle.zen_mode.ended` | Zen Mode ended! | `100018:192` |
| `wg.battle.harvested` | {pokemon} harvested one {item}! (Harvest) | `100019:475` |
| `wg.battle.poltergeist` | {pokemon} is about to be attacked by its {item}! (Poltergeist) | `100066:1470` |
| `wg.battle.fickle_beam` | {pokemon} is going all out for this attack! (Fickle Beam at twice its power) | `100066:1758` |
| `wg.battle.symbiosis` | {pokemon} shared its {item} with {ally}! (Symbiosis) | `100019:1219` |
| `wg.battle.disguise` | Its disguise served it as a decoy! (Disguise) | `100060:364` |
| `wg.battle.teatime` | It’s teatime! Everyone dug in to their Berries! (Teatime) | `100060:404` |
| `wg.battle.cannot_use_it` | You can’t use this move! (Stuff Cheeks chosen with no berry held) | `100060:508` |
| `wg.battle.disguise.busted` | {pokemon}’s disguise was busted! | `100059:1910` |
| `wg.battle.stance_change.blade` | Changed to Blade Forme! (Stance Change) | `100018:252` |
| `wg.battle.stance_change.shield` | Changed to Shield Forme! | `100018:253` |
| `wg.battle.electric_terrain` | An electric current ran across the battlefield! | `100060:226` |
| `wg.battle.electric_terrain.ended` | The electricity disappeared from the battlefield. | `100060:227` |
| `wg.battle.neutralizing_gas` | Neutralizing gas filled the area! | `100060:407` |
| `wg.battle.neutralizing_gas.ended` | The effects of the neutralizing gas wore off! | `100060:408` |
| `wg.battle.grassy_terrain` | Grass grew to cover the battlefield! | `100060:222` |
| `wg.battle.grassy_terrain.ended` | The grass disappeared from the battlefield. | `100060:223` |
| `wg.battle.misty_terrain` | Mist swirled around the battlefield! | `100060:224` |
| `wg.battle.misty_terrain.ended` | The mist disappeared from the battlefield. | `100060:225` |
| `wg.battle.psychic_terrain` | The battlefield got weird! | `100060:346` |
| `wg.battle.psychic_terrain.ended` | The weirdness disappeared from the battlefield! | `100060:347` |
| `wg.battle.used` | {pokemon} used {move}! | `8999:12` |
| `wg.battle.mega.reacting` | {pokemon}'s {item} is reacting to {trainer}'s {tool}! | `100019:1165` |
| `wg.battle.mega.wish` | {trainer}'s fervent wish has reached {pokemon}! | `100019:1247` |
| `wg.battle.mega.evolved` | {pokemon} has Mega Evolved into Mega {species}! | `100019:1168` |
| `wg.battle.fainted` | {pokemon} fainted! | `100019:0` |
| `wg.battle.super_effective` | It's super effective on {pokemon}! | `100019:6` |
| `wg.battle.not_very_effective` | It's not very effective on {pokemon}. | `100019:15` |
| `wg.battle.no_effect` | It doesn't affect {pokemon}... | `100019:210` |
| `wg.battle.avoided` | {pokemon} avoided the attack! | `100019:213` |
| `wg.battle.unaffected` | {pokemon} is unaffected! | `100019:216` |
| `wg.battle.failed_to_affect` | But it failed to affect {pokemon}! | `100019:24` |
| `wg.battle.status.poison` | {pokemon} was poisoned! | `100019:234` |
| `wg.battle.status.toxic` | {pokemon} was badly poisoned! | `100019:237` |
| `wg.battle.hurt_by_poison` | {pokemon} was hurt by poison! | `100019:243` |
| `wg.battle.already.poison` | {pokemon} is already poisoned. | `100019:249` |
| `wg.battle.cannot.poison` | {pokemon} cannot be poisoned! | `100019:252` |
| `wg.battle.status.burn` | {pokemon} was burned! | `100019:255` |
| `wg.battle.hurt_by_burn` | {pokemon} was hurt by its burn! | `100019:261` |
| `wg.battle.already.burn` | {pokemon} already has a burn. | `100019:267` |
| `wg.battle.cannot.burn` | {pokemon} cannot be burned! | `100019:270` |
| `wg.battle.status.paralysis` | {pokemon} is paralyzed! It may be unable to move! | `100019:273` |
| `wg.battle.fully_paralyzed` | {pokemon} is paralyzed! It can't move! | `100019:276` |
| `wg.battle.already.paralysis` | {pokemon} is already paralyzed! | `100019:282` |
| `wg.battle.cannot.paralysis` | {pokemon} cannot be paralyzed! | `100019:285` |
| `wg.battle.status.freeze` | {pokemon} was frozen solid! | `100019:288` |
| `wg.battle.frozen` | {pokemon} was frozen solid! | `100019:288` |
| `wg.battle.thawed` | {pokemon} thawed out! | `100019:294` |
| `wg.battle.already.freeze` | {pokemon} is already frozen solid! | `100019:297` |
| `wg.battle.cannot.freeze` | {pokemon} cannot be frozen solid! | `100019:300` |
| `wg.battle.melted` | {pokemon}'s {move} melted the ice! | `100019:303` |
| `wg.battle.status.sleep` | {pokemon} fell asleep! | `100019:306` |
| `wg.battle.fast_asleep` | {pokemon} is fast asleep. | `100019:309` |
| `wg.battle.woke_up` | {pokemon} woke up! | `100019:312` |
| `wg.battle.already.sleep` | {pokemon} is already asleep! | `100019:315` |
| `wg.battle.stays_awake` | {pokemon} stays awake! | `100019:318` |
| `wg.battle.confused` | {pokemon} became confused! | `100019:345` |
| `wg.battle.is_confused` | {pokemon} is confused! | `100019:348` |
| `wg.battle.snapped_out` | {pokemon} snapped out of its confusion. | `100019:351` |
| `wg.battle.already.confusion` | {pokemon} is already confused! | `100019:354` |
| `wg.battle.flinched` | {pokemon} flinched and couldn't move! | `100019:363` |
| `wg.battle.recoil` | {pokemon} is damaged by the recoil! | `100019:378` |
| `wg.battle.hp_restored` | {pokemon}'s HP was restored. | `100019:387` |
| `wg.battle.drained` | {pokemon} had its energy drained! | `100019:905` |
| `wg.battle.liquid_ooze` | {pokemon} sucked up the liquid ooze! (Liquid Ooze's drainer) | `100019:457` |
| `wg.battle.crashed` | {pokemon} kept going and crashed! | `100019:908` |
| `wg.battle.charge.fly` | {pokemon} flew up high! | `100019:529` |
| `wg.battle.charge.bounce` | {pokemon} sprang up! | `100019:544` |
| `wg.battle.charge.dig` | {pokemon} burrowed its way under the ground! | `100019:538` |
| `wg.battle.charge.dive` | {pokemon} hid underwater! | `100019:535` |
| `wg.battle.charge.phantom_force` | {pokemon} vanished instantly! | `100019:541` |
| `wg.battle.charge.shadow_force` | {pokemon} vanished instantly! | `100019:541` |
| `wg.battle.charge.razor_wind` | {pokemon} whipped up a whirlwind! | `100019:547` |
| `wg.battle.charge.sky_attack` | {pokemon} became cloaked in a harsh light! | `100019:550` |
| `wg.battle.charge.skull_bash` | {pokemon} tucked in its head! | `100019:556` |
| `wg.battle.charge.solar_beam` | {pokemon} absorbed light! | `100019:553` |
| `wg.battle.charge.solar_blade` | {pokemon} absorbed light! | `100019:553` |
| `wg.battle.charge.geomancy` | {pokemon} is absorbing power! | `100019:1213` |
| `wg.battle.charge.ice_burn` | {pokemon} became cloaked in freezing air! | `100019:869` |
| `wg.battle.charge.freeze_shock` | {pokemon} became cloaked in a freezing light! | `100019:866` |
| `wg.battle.must_recharge` | {pokemon} must recharge! | `100019:851` |
| `wg.battle.foresaw` | {pokemon} foresaw an attack! | `100019:1080` |
| `wg.battle.took_attack` | {pokemon} took the {move} attack! | `100019:1086` |
| `wg.battle.protect` | {pokemon} protected itself! (set) | `100019:517` |
| `wg.battle.protected` | {pokemon} protected itself! (a move kept off) | `100019:523` |
| `wg.battle.braced` | {pokemon} braced itself! | `100019:511` |
| `wg.battle.endured` | {pokemon} endured the hit! | `100019:514` |
| `wg.battle.center_of_attention` | {pokemon} became the center of attention! | `100019:670` |
| `wg.battle.helping_hand` | {pokemon} is ready to help {other}! | `100019:1050` |
| `wg.battle.ally_switch` | {pokemon} and {other} switched places! | `100019:1143` |
| `wg.battle.telepathy` | {pokemon} avoids attacks by its ally Pokémon! | `100019:469` |
| `wg.battle.sea_of_fire.hurt` | {pokemon} is hurt by the sea of fire! | `100019:1162` |
| `wg.battle.quick_guard` | Quick Guard protected {pokemon}! | `100019:800` |
| `wg.battle.wide_guard` | Wide Guard protected {pokemon}! | `100019:797` |
| `wg.battle.hurt_by` | {pokemon} is hurt by {move}! | `100019:372` |
| `wg.battle.freed` | {pokemon} was freed from {move}! | `100019:375` |
| `wg.battle.cant_escape_now` | {pokemon} can no longer escape! | `100019:875` |
| `wg.battle.cant_escape` | {pokemon} can't escape! | `100019:878` |
| `wg.battle.octolock` | {pokemon} can no longer escape because of Octolock! (at each end of turn) | `100059:1978` |
| `wg.battle.salt_cure` | {pokemon} is being salt cured! (Salt Cure) | `100066:1594` |
| `wg.battle.syrup_bomb` | {pokemon} got covered in sticky candy syrup! (Syrup Bomb) | `100066:1746` |
| `wg.battle.revived` | {pokemon} was revived and is ready to fight again! (Revival Blessing) | `100066:1590` |
| `wg.battle.fell_down` | {pokemon} fell straight down! | `100019:1134` |
| `wg.battle.identified` | {pokemon} was identified! | `100019:369` |
| `wg.battle.bind.<move>` | {pokemon} was squeezed by {user}! (Bind and its kind; `.by_foe`: the player's Pokémon bound by a trainer's) | `100019:806`… |
| `wg.battle.cured.poison` | {pokemon} was cured of its poisoning. | `100019:246` |
| `wg.battle.cured.burn` | {pokemon}'s burn was healed. | `100019:264` |
| `wg.battle.cured.paralysis` | {pokemon} was cured of paralysis. | `100019:279` |
| `wg.battle.pumped` | {pokemon} used the {item} to get pumped! | `100019:1007` |
| `wg.battle.mist.protected` | {pokemon} is protected by the mist! | `100019:845` |
| `wg.battle.safeguard.protected` | {pokemon} is protected by Safeguard! | `100019:842` |
| `wg.battle.aqua_ring` | {pokemon} surrounded itself with a veil of water! | `100019:601` |
| `wg.battle.aqua_ring.restored` | Aqua Ring restored {pokemon}'s HP! | `100019:604` |
| `wg.battle.perish_song.count` | {pokemon}'s perish count fell to {count}! | `100019:863` |
| `wg.battle.laser_focus` | {pokemon} is getting pumped! (Laser Focus) | `100019:1047` |
| `wg.battle.rage` | {pokemon}'s rage is building! (Rage, hit) | `100019:532` |
| `wg.battle.afflicted` | {pokemon} is afflicted by the curse! (Curse, each end of turn) | `100019:1077` |
| `wg.battle.magnet_rise` | {pokemon} levitated with electromagnetism! (Magnet Rise) | `100019:658` |
| `wg.battle.magnet_rise.ended` | {pokemon}’s electromagnetism wore off! (Magnet Rise ended) | `100019:661` |
| `wg.battle.freed_from_sky_drop` | {pokemon} was freed from the Sky Drop! (Sky Drop's second turn) | `100019:1131` |
| `wg.battle.hp_full` | {pokemon}'s HP is full! | `100019:896` |
| `wg.battle.dragged_out` | {pokemon} was dragged out! | `100019:848` |
| `wg.battle.stole` | {pokemon} stole the wild {target}'s {item}! (Thief: the player's Pokémon from a wild one) | `100019:1064` |
| `wg.battle.stole.from_foe` | {pokemon} stole the opposing {target}'s {item}! (from a trainer's) | `100019:1065` |
| `wg.battle.stole.wild` | The wild {pokemon} stole {target}'s {item}! (a wild one from the player's) | `100019:1066` |
| `wg.battle.stole.foe` | The opposing {pokemon} stole {target}'s {item}! (a trainer's from the player's) | `100019:1068` |
| `wg.battle.lock_on` | {pokemon} took aim at {target}! (Lock-On: the player's Pokémon at its ally) | `100019:651` |
| `wg.battle.lock_on.at_wild` | {pokemon} took aim at the wild {target}! (at a wild one) | `100019:652` |
| `wg.battle.lock_on.at_foe` | {pokemon} took aim at the opposing {target}! (at a trainer's) | `100019:653` |
| `wg.battle.lock_on.wild` | The wild {pokemon} took aim at {target}! (a wild one at the player's) | `100019:654` |
| `wg.battle.lock_on.at_wild.wild` | The wild {pokemon} took aim at the wild {target}! (at its ally) | `100019:655` |
| `wg.battle.lock_on.foe` | The opposing {pokemon} took aim at {target}! (a trainer's at the player's) | `100019:656` |
| `wg.battle.lock_on.at_foe.foe` | The opposing {pokemon} took aim at the opposing {target}! (at its ally) | `100019:657` |
| `wg.battle.curse` | {pokemon} cut its own HP and put a curse on {target}! (Curse: the player's Pokémon on its ally) | `100019:1070` |
| `wg.battle.curse.at_wild` | {pokemon} cut its own HP and put a curse on the wild {target}! (on a wild one) | `100019:1071` |
| `wg.battle.curse.at_foe` | {pokemon} cut its own HP and put a curse on the opposing {target}! (on a trainer's) | `100019:1072` |
| `wg.battle.curse.wild` | The wild {pokemon} cut its own HP and put a curse on {target}! (a wild one on the player's) | `100019:1073` |
| `wg.battle.curse.at_wild.wild` | The wild {pokemon} cut its own HP and put a curse on the wild {target}! (on its ally) | `100019:1074` |
| `wg.battle.curse.foe` | The opposing {pokemon} cut its own HP and put a curse on {target}! (a trainer's on the player's) | `100019:1075` |
| `wg.battle.curse.at_foe.foe` | The opposing {pokemon} cut its own HP and put a curse on the opposing {target}! (on its ally) | `100019:1076` |
| `wg.battle.sky_drop` | {pokemon} took {target} into the sky! (Sky Drop: the player's Pokémon on its ally) | `100019:1124` |
| `wg.battle.sky_drop.at_wild` | {pokemon} took the wild {target} into the sky! (on a wild one) | `100019:1125` |
| `wg.battle.sky_drop.at_foe` | {pokemon} took the opposing {target} into the sky! (on a trainer's) | `100019:1126` |
| `wg.battle.sky_drop.wild` | The wild {pokemon} took {target} into the sky! (a wild one on the player's) | `100019:1127` |
| `wg.battle.sky_drop.at_wild.wild` | The wild {pokemon} took the wild {target} into the sky! (on its ally) | `100019:1128` |
| `wg.battle.sky_drop.foe` | The opposing {pokemon} took {target} into the sky! (a trainer's on the player's) | `100019:1129` |
| `wg.battle.sky_drop.at_foe.foe` | The opposing {pokemon} took the opposing {target} into the sky! (on its ally) | `100019:1130` |
| `wg.battle.transformed` | {pokemon} transformed into {target}! (Transform, Imposter: the player's Pokémon into its ally) | `100019:644` |
| `wg.battle.transformed.at_wild` | {pokemon} transformed into the wild {target}! (into a wild one) | `100019:645` |
| `wg.battle.transformed.at_foe` | {pokemon} transformed into the opposing {target}! (into a trainer's) | `100019:646` |
| `wg.battle.transformed.wild` | The wild {pokemon} transformed into {target}! (a wild one into the player's) | `100019:647` |
| `wg.battle.transformed.at_wild.wild` | The wild {pokemon} transformed into the wild {target}! (into its ally) | `100019:648` |
| `wg.battle.transformed.foe` | The opposing {pokemon} transformed into {target}! (a trainer's into the player's) | `100019:649` |
| `wg.battle.transformed.at_foe.foe` | The opposing {pokemon} transformed into the opposing {target}! (into its ally) | `100019:650` |
| `wg.battle.bestowed` | {pokemon} received {item} from {target}! (Bestow: the player's Pokémon from its ally) | `100019:1117` |
| `wg.battle.bestowed.at_wild` | {pokemon} received {item} from the wild {target}! (from a wild one) | `100019:1118` |
| `wg.battle.bestowed.at_foe` | {pokemon} received {item} from the opposing {target}! (from a trainer's) | `100019:1119` |
| `wg.battle.bestowed.wild` | The wild {pokemon} received {item} from {target}! (a wild one from the player's) | `100019:1120` |
| `wg.battle.bestowed.at_wild.wild` | The wild {pokemon} received {item} from the wild {target}! (from its ally) | `100019:1121` |
| `wg.battle.bestowed.foe` | The opposing {pokemon} received {item} from {target}! (a trainer's from the player's) | `100019:1122` |
| `wg.battle.bestowed.at_foe.foe` | The opposing {pokemon} received {item} from the opposing {target}! (from its ally) | `100019:1123` |
| `wg.battle.knocked_off` | {pokemon} knocked off {target}’s {item}! (Knock Off: the player's Pokémon its ally's) | `100019:1056` |
| `wg.battle.knocked_off.at_wild` | {pokemon} knocked off the wild {target}’s {item}! (a wild one's) | `100019:1057` |
| `wg.battle.knocked_off.at_foe` | {pokemon} knocked off the opposing {target}’s {item}! (a trainer's) | `100019:1058` |
| `wg.battle.knocked_off.wild` | The wild {pokemon} knocked off {target}’s {item}! (a wild one the player's) | `100019:1059` |
| `wg.battle.knocked_off.at_wild.wild` | The wild {pokemon} knocked off the wild {target}’s {item}! (its ally's) | `100019:1060` |
| `wg.battle.knocked_off.foe` | The opposing {pokemon} knocked off {target}’s {item}! (a trainer's the player's) | `100019:1061` |
| `wg.battle.knocked_off.at_foe.foe` | The opposing {pokemon} knocked off the opposing {target}’s {item}! (its ally's) | `100019:1062` |
| `wg.battle.corroded` | {pokemon} corroded {target}’s {item}! (Corrosive Gas: the player's Pokémon its ally's) | `100059:2022` |
| `wg.battle.corroded.at_wild` | {pokemon} corroded the wild {target}’s {item}! (a wild one's) | `100059:2023` |
| `wg.battle.corroded.at_foe` | {pokemon} corroded the opposing {target}’s {item}! (a trainer's) | `100059:2024` |
| `wg.battle.corroded.wild` | The wild {pokemon} corroded {target}’s {item}! (a wild one the player's) | `100059:2026` |
| `wg.battle.corroded.at_wild.wild` | The wild {pokemon} corroded the wild {target}’s {item}! (its ally's) | `100059:2027` |
| `wg.battle.corroded.foe` | The opposing {pokemon} corroded {target}’s {item}! (a trainer's the player's) | `100059:2028` |
| `wg.battle.corroded.at_foe.foe` | The opposing {pokemon} corroded the opposing {target}’s {item}! (its ally's) | `100059:2029` |
| `wg.battle.switched_items` | {pokemon} switched items with its target! | `100019:682` |
| `wg.battle.obtained` | {pokemon} obtained {item}. | `100019:685` |
| `wg.battle.ate_berry` | {pokemon} stole and ate its target's {item}! | `100019:776` |
| `wg.battle.restored_with_item` | {pokemon} restored its health using its {item}! (Leftovers) | `100019:914` |
| `wg.battle.berry_pp` | {pokemon} restored PP to its {move} move using {item}! (Leppa Berry) | `100019:917` |
| `wg.battle.micle_berry` | {pokemon} boosted the accuracy of its next move using its {item}! (Micle Berry) | `100019:1034` |
| `wg.battle.is_hurt` | {pokemon} is hurt! (Jaboca and Rowap Berry) | `100019:402` |
| `wg.battle.berry_weakened` | The {item} weakened the damage to {pokemon}! (the berries weakening a blow) | `100019:219` |
| `wg.battle.air_balloon` | {pokemon} floats in the air with its Air Balloon! | `100019:408` |
| `wg.battle.air_balloon_popped` | {pokemon}'s Air Balloon popped! | `100019:411` |
| `wg.battle.primal_reversion` | {pokemon}'s Primal Reversion! It reverted to its primal form! | `100019:1241` |
| `wg.battle.flame_orb` | {pokemon} was burned by the {item}! | `100019:258` |
| `wg.battle.toxic_orb` | {pokemon} was badly poisoned by the {item}! | `100019:240` |
| `wg.battle.smoke_ball` | {pokemon} fled using its {item}! | `100019:1010` |
| `wg.battle.power_herb` | {pokemon} became fully charged due to its {item}! | `100019:1028` |
| `wg.battle.stats_reset` | {pokemon}'s stat changes were removed! | `100019:195` |
| `wg.battle.stages_swapped` | {pokemon} switched stat changes with its target! | `100019:673` |
| `wg.battle.power_swapped` | {pokemon} switched all changes to its Attack and Sp. Atk with its target! | `100019:676` |
| `wg.battle.guard_swapped` | {pokemon} switched all changes to its Defense and Sp. Def with its target! | `100019:679` |
| `wg.battle.power_tricked` | {pokemon} switched its Attack and Defense! | `100019:773` |
| `wg.battle.stages_copied` | {pokemon} copied {target}'s stat changes! | `100019:1053` |
| `wg.battle.power_shared` | {pokemon} shared its power with the target! | `100019:1102` |
| `wg.battle.guard_shared` | {pokemon} shared its guard with the target! | `100019:1105` |
| `wg.battle.stages_reversed` | {pokemon}'s stat changes were all reversed! | `100019:1177` |
| `wg.battle.belly_drum` | {pokemon} cut its own HP and maximized its Attack! | `100019:613` |
| `wg.battle.charging` | {pokemon} began charging power! | `100019:664` |
| `wg.battle.focused` | {pokemon} is getting pumped! | `100019:1047` |
| `wg.battle.nimble` | {pokemon} became nimble! | `100019:1108` |
| `wg.battle.trick_room` | {pokemon} twisted the dimensions! | `100019:860` |
| `wg.battle.gravity.refused` | {pokemon} can’t use {move} because of gravity! | `100019:1092` |
| `wg.battle.grounded` | {pokemon} couldn’t stay airborne because of gravity! | `100019:1089` |
| `wg.battle.crafty_shield.protected` | Crafty Shield protected {pokemon}! | `100019:803` |
| `wg.battle.wish` | {pokemon}’s wish came true! | `100019:700` |
| `wg.battle.healing_wish` | The healing wish came true for {pokemon}! | `100019:697` |
| `wg.battle.lunar_dance` | {pokemon} became cloaked in mystical moonlight! | `100019:694` |
| `wg.battle.stockpiled` | {pokemon} stockpiled {count}! | `100019:721` |
| `wg.battle.stockpile.ended` | {pokemon}’s stockpiled effect wore off! | `100019:724` |
| `wg.battle.ingrain` | {pokemon} planted its roots! | `100019:736` |
| `wg.battle.ingrain.restored` | {pokemon} absorbed nutrients with its roots! | `100019:739` |
| `wg.battle.ingrain.anchored` | {pokemon} anchored itself with its roots! | `100019:742` |
| `wg.battle.nightmare` | {pokemon} began having a nightmare! | `100019:321` |
| `wg.battle.nightmare.locked` | {pokemon} is locked in a nightmare! | `100019:324` |
| `wg.battle.telekinesis` | {pokemon} was hurled into the air! | `100019:1146` |
| `wg.battle.telekinesis.ended` | {pokemon} was freed from the telekinesis! | `100019:1149` |
| `wg.battle.electrify` | {pokemon}’s moves have been electrified! | `100019:1195` |
| `wg.battle.powder` | {pokemon} is covered in powder! | `100019:1210` |
| `wg.battle.type_added` | {type} type was added to {pokemon}! | `100019:902` |

**The bag and catching**

| Key | English | Studio line |
|---|---|---|
| `wg.battle.item.used` | {player} used {item}. (French's plural branch read singular) | `100018:34` |
| `wg.battle.item.no_effect` | But it had no effect! | `100018:70` |
| `wg.battle.item.fled` | You used {item}. (a fleeing item; `{player}` is given too, as Korean and Japanese say it) | `100053:110` |
| `wg.battle.mist` | Your team became shrouded in mist! | `100018:142` |
| `wg.battle.mist.foe` | The opposing team became shrouded in mist! | `100018:143` |
| `wg.battle.mist.ended` | Your team is no longer protected by mist! | `100018:144` |
| `wg.battle.mist.ended.foe` | The opposing team is no longer protected by mist! | `100018:145` |
| `wg.battle.tailwind` | The Tailwind blew from behind your team! | `100018:146` |
| `wg.battle.tailwind.foe` | The Tailwind blew from behind the opposing team! | `100018:147` |
| `wg.battle.tailwind.ended` | Your team’s Tailwind petered out! | `100018:148` |
| `wg.battle.tailwind.ended.foe` | The opposing team’s Tailwind petered out! | `100018:149` |
| `wg.battle.lucky_chant` | Lucky Chant shielded your team from critical hits! | `100018:150` |
| `wg.battle.lucky_chant.foe` | Lucky Chant shielded the opposing team from critical hits! | `100018:151` |
| `wg.battle.lucky_chant.ended` | Your team’s Lucky Chant wore off! | `100018:152` |
| `wg.battle.lucky_chant.ended.foe` | The opposing team’s Lucky Chant wore off! | `100018:153` |
| `wg.battle.crafty_shield` | Crafty Shield protected your team! | `100018:211` |
| `wg.battle.crafty_shield.foe` | Crafty Shield protected the opposing team! | `100018:212` |
| `wg.battle.safeguard` | Your team cloaked itself in a mystical veil! | `100018:138` |
| `wg.battle.safeguard.foe` | The opposing team cloaked itself in a mystical veil! | `100018:139` |
| `wg.battle.safeguard.ended` | Your team is no longer protected by Safeguard! | `100018:140` |
| `wg.battle.safeguard.ended.foe` | The opposing team is no longer protected by Safeguard! | `100018:141` |
| `wg.battle.spikes` | Spikes were scattered all around your team’s feet! | `100018:154` |
| `wg.battle.spikes.foe` | Spikes were scattered all around the opposing team’s feet! | `100018:155` |
| `wg.battle.spikes.gone` | The spikes disappeared from around your team’s feet! | `100018:156` |
| `wg.battle.spikes.gone.foe` | The spikes disappeared from around the opposing team’s feet! | `100018:157` |
| `wg.battle.toxic_spikes` | Poison spikes were scattered all around your team’s feet! | `100018:158` |
| `wg.battle.toxic_spikes.foe` | Poison spikes were scattered all around the opposing team’s feet! | `100018:159` |
| `wg.battle.toxic_spikes.gone` | The poison spikes disappeared from around your team’s feet! | `100018:160` |
| `wg.battle.toxic_spikes.gone.foe` | The poison spikes disappeared from around the opposing team’s feet! | `100018:161` |
| `wg.battle.stealth_rock` | Pointed stones float in the air around your team! | `100018:162` |
| `wg.battle.stealth_rock.foe` | Pointed stones float in the air around the opposing team! | `100018:163` |
| `wg.battle.stealth_rock.gone` | The pointed stones disappeared from around your team! | `100018:164` |
| `wg.battle.stealth_rock.gone.foe` | The pointed stones disappeared from around the opposing team! | `100018:165` |
| `wg.battle.sticky_web` | A sticky web spreads out beneath your team’s feet! | `100018:214` |
| `wg.battle.sticky_web.foe` | A sticky web has been laid out beneath the opposing team’s feet! | `100018:215` |
| `wg.battle.sticky_web.gone` | The sticky web has disappeared from beneath your feet! | `100018:216` |
| `wg.battle.sticky_web.gone.foe` | The sticky web has disappeared from beneath the opposing team’s feet! | `100018:217` |
| `wg.battle.ball.shake_0` | Oh no! The Pokémon broke free! | `100018:63` |
| `wg.battle.ball.shake_1` | Aww! It appeared to be caught! | `100018:64` |
| `wg.battle.ball.shake_2` | Aargh! Almost had it! | `100018:65` |
| `wg.battle.ball.shake_3` | Gah! It was so close, too! | `100018:66` |
| `wg.battle.ball.blocked` | The Trainer blocked your Poké Ball! Don't be a thief! | `100018:69` |
| `wg.battle.caught` | Gotcha! {pokemon} was caught! | `100018:67` |
| `wg.battle.dex_added` | {pokemon}'s data was added to the Pokédex. | `100018:68` |
| `wg.battle.experience_screen` | Your Pokémon gained Exp. Points! (Studio's experience screen) | `8999:21` |
| `wg.battle.nickname` | Give a nickname to the {pokemon} you caught? | `100030:0` |
| `wg.naming.nickname` | What is {pokemon}'s nickname? (the naming screen's phrase) | `100043:5` |
| `wg.box.sent` | {pokemon} has been transferred to {box}! | `100030:1` |
| `wg.box.name` | Box {number} (a box without a name; Studio's line's last number, ASCII or fullwidth, read as `{number}`) | `100016:1` |
| `wg.box.battle_name` | #{number} (a battle box, feature 37; the reference writes it, no Studio line) | — |
| `wg.bag.out_of_sight` | It's no good! It's impossible to aim at a Pokémon that's not in sight! | `100020:52` |
| `wg.bag.no_room` | There's no room left for another Pokémon! (a ball, the party and the boxes full) | — |
| `wg.bag.catch_locked` | You can't catch any more Pokémon here! (a ball in a zone the Nuzlocke mode locked) | `8999:20` |
| `wg.graveyard.memory` | In memory of: (before a buried Pokémon's name, its graveyard) | `9004:0` |
| `wg.bag.two_foes` | It's no good! It's impossible to aim unless there is only one Pokémon! (a ball in a double) | `100020:50` |
| `wg.bag.not_focused` | It's impossible to aim without being focused! (a ball after the other chose) | `100020:53` |

**Weather**

| Key | English | Studio line |
|---|---|---|
| `wg.weather.clear` | Clear | — |

**Debug tools**

Shown only in debug builds, as the rest: the game gives them (the sample
project does).

| Key | English | Studio line |
|---|---|---|
| `wg.debug.title` | Debug | — |
| `wg.debug.engine` | Engine | — |
| `wg.debug.game` | Game | — |
| `wg.debug.fill_bag` | Fill the bag | — |
| `wg.debug.bag_filled` | Test items were added to the bag. | — |
| `wg.debug.empty_bag` | Empty the bag | — |
| `wg.debug.bag_emptied` | The bag was emptied. | — |
| `wg.debug.quests` | Quests | — |
| `wg.debug.quest_start_over` | Start over | — |
| `wg.debug.quest_next` | Next objective | — |
| `wg.debug.quest_finish` | Finish | — |
| `wg.debug.quest_started_over` | {quest}: started over. | — |
| `wg.debug.quest_not_started` | {quest} has not started. | — |
| `wg.debug.quest_already_done` | {quest} is already done. | — |
| `wg.debug.quest_finished` | {quest} is finished. | — |
| `wg.debug.quest_advanced` | {quest}: one objective more. | — |
| `wg.debug.hour_real` | Hour: real | — |
| `wg.debug.hour` | Hour: {moment} | — |
| `wg.debug.moment.dawn` | dawn | — |
| `wg.debug.moment.day` | day | — |
| `wg.debug.moment.dusk` | dusk | — |
| `wg.debug.moment.night` | night | — |
| `wg.debug.weather` | Weather: {name} | — |
| `wg.debug.weather_here` | (this map: {name}) | — |
| `wg.debug.species` | Species | — |
| `wg.debug.fill_pokedex` | Fill the Pokédex | — |
| `wg.debug.pokedex_filled` | The Pokédex was filled. | — |
| `wg.debug.empty_pokedex` | Empty the Pokédex | — |
| `wg.debug.pokedex_emptied` | The Pokédex was emptied. | — |
| `wg.debug.speed` | Speed: x{speed} | — |
| `wg.debug.warp` | Warp | — |
| `wg.debug.reload` | Reload the map | — |
| `wg.debug.walls_on` | Through walls: on | — |
| `wg.debug.walls_off` | Through walls: off | — |
| `wg.debug.encounters_always` | Encounters: always | — |
| `wg.debug.encounters_never` | Encounters: never | — |
| `wg.debug.encounters_chance` | Encounters: chance | — |
| `wg.debug.followers_on` | Followers: on | — |
| `wg.debug.followers_off` | Followers: off | — |
| `wg.debug.save_here` | Save here | — |
| `wg.debug.story` | Flags and values | — |
| `wg.debug.flag_on` | {name}: on | — |
| `wg.debug.flag_off` | {name}: off | — |
| `wg.debug.value` | {name}: {value} | — |
| `wg.debug.value_ask` | {name}? | — |
| `wg.debug.battle` | Test a battle | — |
| `wg.debug.wild_here` | A wild Pokémon here | — |
| `wg.debug.no_wild` | No wild Pokémon here. | — |
| `wg.debug.heal` | Heal the party | — |
| `wg.debug.healed` | The party was healed. | — |
| `wg.debug.give` | Give a Pokémon | — |
| `wg.debug.given` | {pokemon} was given. | — |
| `wg.debug.edit` | Edit a Pokémon | — |
| `wg.debug.edit.box` | {box}: {count} | — |
| `wg.debug.edit.pokemon` | {pokemon} Lv. {level} | — |
| `wg.debug.edit.species` | Species: {value} | — |
| `wg.debug.edit.form` | Form: {value} | — |
| `wg.debug.edit.level` | Level: {value} | — |
| `wg.debug.edit.level_ask` | Which level? | — |
| `wg.debug.edit.ivs` | IVs | — |
| `wg.debug.edit.evs` | EVs | — |
| `wg.debug.edit.nature` | Nature: {value} | — |
| `wg.debug.edit.ability` | Ability: {value} | — |
| `wg.debug.edit.move` | Move {number}: {value} | — |
| `wg.debug.edit.item` | Held item: {value} | — |
| `wg.debug.edit.none` | none | — |
| `wg.debug.edit.shiny_on` | Shiny: yes | — |
| `wg.debug.edit.shiny_off` | Shiny: no | — |
| `wg.debug.give_items` | Give items | — |
| `wg.debug.money` | Money: ${money} | — |
| `wg.debug.money.add` | +${money} | — |
| `wg.debug.money.most` | The most | — |
| `wg.debug.money.none` | None | — |
| `wg.debug.money.other` | Another amount | — |
| `wg.debug.badges` | Badges | — |
| `wg.debug.warp_cell` | To a cell | — |
| `wg.debug.warp_here` | This map | — |
| `wg.debug.warp_column` | Which column? | — |
| `wg.debug.warp_row` | Which row? | — |
| `wg.debug.battle.choose` | Choose the foes | — |
| `wg.debug.battle.foe` | Foe {number}: {value} | — |
| `wg.debug.battle.level` | Level of foe {number}: {value} | — |
| `wg.debug.battle.start` | Start the battle | — |
| `wg.debug.battle.none_able` | No Pokémon of the party can fight. | — |
| `wg.debug.species_heading` | Species: {count}, {missing} incomplete | — |
| `wg.debug.no_species` | No species. | — |
| `wg.debug.generation` | Generation | — |
| `wg.debug.no_name` | no name | — |
| `wg.debug.no_description` | no description | — |
| `wg.debug.no_picture` | No picture: | — |

**Summary**

| Key | English | Studio line |
|---|---|---|
| `wg.pokemon.egg` | Egg | `100000:0` |
| `wg.summary.name` | Name | `100027:2` |
| `wg.summary.dex_number` | Dex No. | `100027:0` |
| `wg.summary.level` | Lv. | `100027:29` |
| `wg.summary.type` | Type | `100027:3` |
| `wg.summary.trainer` | OT | `100027:8` |
| `wg.summary.trainer_id` | ID No. | `100027:9` |
| `wg.summary.experience` | Exp. Points | `100027:10` |
| `wg.summary.to_next` | To Next Lv. | `100027:12` |
| `wg.summary.item` | Item | `100023:7` |
| `wg.summary.no_item` | None | `100012:0` |
| `wg.summary.met` | We first met one another on {month}/{day}/{year}, and it was {zone}! At the time, this Pokémon was Lv. {level}. | `100028:25` |
| `wg.summary.hatched_received` | I first met it when it hatched from an Egg. I received the Egg on {egg_month}/{egg_day}/{egg_year} from {egg_zone}. It hatched on {month}/{day}/{year} when I was in {zone}! | `100028:31` |
| `wg.summary.hatched_found` | I first met it when it hatched from an Egg. I found the Egg on {egg_month}/{egg_day}/{egg_year} in {egg_zone}. It hatched on {month}/{day}/{year} when I was in {zone}! | `100028:29` |
| `wg.summary.nature` | This Pokémon is pretty {nature} by nature. | `100028:0` |
| `wg.summary.hp` | HP | `100027:15` |
| `wg.summary.attack` | Attack | `100027:18` |
| `wg.summary.defense` | Defense | `100027:20` |
| `wg.summary.special_attack` | Sp. Atk | `100027:22` |
| `wg.summary.special_defense` | Sp. Def | `100027:24` |
| `wg.summary.speed` | Speed | `100027:26` |
| `wg.summary.evs` | EV: {value} | — |
| `wg.summary.ivs` | IV: {value} | — |
| `wg.summary.ability` | Ability | `100033:142` |
| `wg.summary.pp` | PP | `100027:32` |
| `wg.summary.category` | Category | `100027:36` |
| `wg.summary.power` | Power | `100027:37` |
| `wg.summary.accuracy` | Accuracy | `100027:39` |
| `wg.summary.none` | --- | `100011:12` |
| `wg.summary.physical` | Physical | — |
| `wg.summary.special` | Special | — |
| `wg.summary.status` | Status | — |
| `wg.summary.shiny` | ★ | — |
| `wg.summary.pokerus` | PKRS | — |
| `wg.summary.cured` | PKRS ✓ | — |
| `wg.summary.egg_long` | It looks like this Egg will take a long time yet to hatch. | `100028:87` |
| `wg.summary.egg_far` | What will hatch from this? It doesn't seem close to hatching. | `100028:86` |
| `wg.summary.egg_close` | It appears to move occasionally. It may be close to hatching. | `100028:85` |
| `wg.summary.egg_soon` | Sounds can be heard coming from inside! It will hatch soon! | `100028:84` |
| `wg.summary.egg_received` | A mysterious Pokémon Egg that I was given in {egg_zone} on {egg_month}/{egg_day}/{egg_year}. | `100028:79` |
| `wg.summary.egg_found` | A mysterious Pokémon Egg that I found in {zone}. That was on {month}/{day}/{year}! | `100028:80` |
| `wg.summary.egg_received_long` | A very mysterious Pokémon Egg I received in {egg_zone}. That was on {egg_month}/{egg_day}/{egg_year}! | `100028:81` |
| `wg.summary.egg_found_long` | A very mysterious Pokémon Egg I found in {zone}. That was on {month}/{day}/{year}! | `100028:82` |
| `wg.summary.key_next` | Up/Down: next | — |
| `wg.summary.key_quit` | Cancel: quit | — |
| `wg.summary.key_switch` | Confirm: switch | — |
| `wg.summary.key_cancel` | Cancel: cancel | — |
| `wg.summary.key_select` | Confirm: select | — |
| `wg.summary.page_memo` | Memo | — |
| `wg.summary.page_stats` | Stats | — |
| `wg.summary.page_moves` | Moves | — |
| `wg.summary.page_contest` | Contest | — |
| `wg.summary.page_ribbons` | Ribbons | — |
| `wg.summary.key_title` | Confirm: title | — |
| `wg.summary.cool` | COOL | `100032:129` |
| `wg.summary.beautiful` | BEAUTIFUL | `100032:130` |
| `wg.summary.cute` | CUTE | `100032:131` |
| `wg.summary.clever` | CLEVER | `100032:132` |
| `wg.summary.tough` | TOUGH | `100032:133` |
| `wg.summary.sheen` | Sheen | `100027:66` |
| `wg.summary.condition` | Condition | `100027:65` |
| `wg.summary.appeal` | Appeal | `100027:61` |
| `wg.summary.jam` | Jamming | `100027:62` |
| `wg.summary.no_ribbons` | No ribbons to display. | `100074:52` |
| `wg.summary.title` | Title: | `100074:53` |
| `wg.summary.no_title` | No associated title | `100074:54` |
| `wg.summary.button_next` | : next | `9000:112` |
| `wg.summary.button_moves` | : moves | `9000:113` |
| `wg.summary.button_stats` | : stats | `9000:114` |
| `wg.summary.button_quit` | : quit | `9000:115` |
| `wg.summary.button_memo` | : memo | `9000:116` |
| `wg.summary.button_select` | : select | `9000:117` |
| `wg.summary.button_switch` | : switch | `9000:118` |
| `wg.summary.button_confirm` | : confirm | `9000:119` |
| `wg.summary.button_cancel` | : cancel | `9000:13` |
| `wg.summary.button_contest` | : contest | `9000:169` |
| `wg.summary.button_ribbons` | : ribbons | `9000:170` |
| `wg.summary.button_title` | : title | `9000:171` |
| `wg.reminder.button_previous` | : previous | — |
