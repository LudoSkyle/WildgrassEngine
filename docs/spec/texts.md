# Texts

This page states what the engine does for its texts and languages today:
the engine's words as keys, the language, and the placeholders filled when
a text is shown; and why where it chose. How to use them: the wiki's
[Translate your game](../wiki/Translate-your-game.md). How they are built:
[the texts' design](../design/05-texts.md) and
[the list of keys](../design/05b-text-keys.md).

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

### TXT-002 Every key the engine writes has an English text beside the engine's tests

An import module's keys are its own.

- **Given** every `wg.` key written in the engine's code, **when** they
  are checked, **then** each has its English in the tests' words.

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
