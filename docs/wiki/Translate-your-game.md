This page covers texts and languages: giving the engine's words, translating your own texts, the `language` config, the values texts show (`{player}`, `{key:…}`…), and changing the language.

> **Example:** a game in English and French. The player picks *Français* at first launch: the pause menu says *Sac*, the rival says "Salut, Mia !", and a sign reads "Appuyez sur Entrée".

## Principle

The engine translates through **Godot's translations**: `.po` files listed in *Project Settings → Localization*. Every text it shows (a message, a speaker, a choice, a label) goes through them.

- **The engine writes none of its own words.** Each is a **key** beginning with `wg.` (`wg.menu.bag`, `wg.yes`), and your translations give its text in each language. A key with no text shows as written and is logged once on the `texts` channel: what is missing shows at once.
- **Your texts** are keys of yours (`intro.welcome`) or plain text, translated the same way.
- **Placeholders** in a text are filled as it shows: `{player}`, `{name?yes|no}`, `{key:action}`… (below).
- `Wildgrass.texts` (a `WgTextsService`) holds the language and the values.

## Where things go

| What | Where | Format |
|---|---|---|
| Your translations | `res://locale/` (any path) | a `.po` per language, added in *Project Settings → Localization → Translations* |
| The engine's words | the same files | keys `wg.*`: the [list of keys](https://github.com/LudoSkyle/WildgrassEngine/blob/develop/docs/spec/texts.md#every-key-the-engine-writes); the engine's in English in [`engine_words.en.po`](https://github.com/LudoSkyle/WildgrassEngine/blob/develop/tests/support/engine_words.en.po). Those the Studio module alone writes, mostly its screens' key buttons (`wg.bag.key_quit`, `wg.summary.button_next`…), are only in the list, with their English |
| The languages offered | `res://config/language.json` or `.tres` | `WgLanguageConfig` |
| The language the texts are written in | *Project Settings → Internationalization → Locale → Fallback* | a code (`en`) |

## Steps

1. **Start from the engine's English.** Copy [`engine_words.en.po`](https://github.com/LudoSkyle/WildgrassEngine/blob/develop/tests/support/engine_words.en.po) to `res://locale/en.po`; add your own keys below them. Translate it into `res://locale/fr.po` (same `msgid`, French `msgstr`): `msgid "rival.hello"`, `msgstr "Salut, {player} !"`.
2. **Add them to the project:** *Project Settings → Localization → Translations → Add…*, pick each `.po`. When two files of a language give the same key, the first in the list wins.
3. **List the languages offered.** `res://config/language.json`:

   ```json
   { "default": "", "choosable": ["en", "fr"], "names": ["English", "Français"] }
   ```

   | Field | Default | Meaning |
   |---|---|---|
   | `default` | `""` | the language at start; empty: the system's |
   | `choosable` | `[]` | the languages the player may choose, in order; empty: every language your translations have |
   | `names` | `[]` | each one's name, written in that language; empty: Godot's names |

   The player chooses in the options (the `language` option, kept on the machine), and the title asks at first launch when the `title` config's `choose_language` is on (see [Set up the title screen](Set-up-the-title-screen)).
4. **Use keys in your messages and screens.** `Wildgrass.dialogue.say("rival.hello")` shows "Hi, Mia!". In code, `Wildgrass.texts.label("rival.hello")` gives the text translated and filled.
5. **Give values to your texts.** A value is anything shown as text, or a callable called each time it shows:

   ```gdscript
   Wildgrass.texts.set_value(&"rival", "Blue")
   Wildgrass.texts.set_value(&"badge_count", func() -> int: return Wildgrass.bag.count(&"badge"))
   var said := Wildgrass.texts.format("{rival} has {badge_count} badge{badge_count?s|}.")
   ```

   `set_value(name, null)` removes a value.
6. **Change the language in code**, if a game does it itself:

   ```gdscript
   Wildgrass.options.set_value(&"language", "fr")   # applied and kept for the next launch
   ```

   `Wildgrass.texts.language = "fr"` changes it for this run only. The signal `Wildgrass.texts.language_changed(code)` tells your own screens to write their texts again; a Label whose text is a key typed in the editor follows by itself.

## Placeholders

| In a text | Shows |
|---|---|
| `{name}` | the value `name`: one set with `set_value()`, a story value (`Wildgrass.story.set_value()`), or one a `text_value` hook gives |
| `{player}` | the player's name (see [Set up the introduction](Set-up-the-introduction)) |
| `{name?yes\|no}` | `yes` if the value is true, a number other than 0 or a text not empty; else `no` (a value never set too): plurals, gendered words |
| `{key:action}` | the key bound to an input action (`{key:ui_accept}`: *Enter*), through the `key_name` hook |
| `{flag:name}` | whether a story flag is set: `{flag:met_oak?again\|for the first time}` |
| `{value:name}` | a story value, 0 when unset; `{value:name,words}`: the words when unset |
| `{party:1}` | the name of the party's first Pokémon (its nickname, else its species'); empty without one there |
| `{daycare:2,0}`, `{daycare:variable_46,0}` | the first Pokémon of day care 2, or of the day care the story value holds, as a choice names it: `wg.daycare.pokemon.male`, `.female` or `.none` by its gender, given `{pokemon}` (its species) and `{level}`; empty without one there ([Run a day care](Run-a-day-care)) |
| `{name:argument}` | a placeholder of yours: `add_placeholder(name, callable)` |
| `{money}` | an amount of money (a whole number), its digits grouped as the language writes it: `wg.number.group` in your translations ("," in English, a narrow no-break space in French); none given, digits only |
| `{article:form:name}` | the article the noun of value `name` takes, as its gender says (see [Articles](#articles)): `{article:definite:item}{item}` is "la Cizayoxite"; no gender, no article |

A name with no value shows as written, logged once. What a value puts into a message is escaped: a name never reads as a message tag. Screens give their own values too (`{item}`, `{count}`, `{slot}`…): each page says which.

## Articles

A language with articles gives the words of each form, and each name its gender; a line then says `{article:definite:item}{item}`, and the engine picks the word.

- **The words**: `wg.article.<form>.m`, `.f`, `.elided` (before a vowel) and `.plural`, in each language that has them. The forms are yours to name; Studio's lines use `definite` (le, la, l’, les), `definite_capital`, `indefinite` (un, une, des), `indefinite_capital`, `to_definite` (au, à la, à l’, aux), `to_definite_capital`, `of_definite` (du, de la, de l’, des) and `of_definite_capital`. Give `.elided` only where the language elides. A word that asks no gender is given as `.any`, with `.elided` beside it, instead of the four: Studio's lines use `of` ("L’Attaque **de** Pichu", "**d’**Évoli"), so a game in French gives `wg.article.of.any` ("de ") and `wg.article.of.elided` ("d’"). It is said before every name, nicknames too.
- **A name's gender**: beside its name key, the same key ending `.gender` instead of `.name` (`item.scizorite.gender` beside `item.scizorite.name`), in each language: `m` or `f`, then `p` when the noun is plural (`fp`: "les Méga-Lunettes"), `'` when it elides though it begins with an h (`f'`: "l’Herbe Blanche"), and `*` when it does not though it begins with a vowel (`m*`: "le Yanma"). A name beginning with a vowel elides by itself. Species and trainer classes take theirs the same way: `species.pichu.gender` beside `species.pichu.name`, `trainer_class.youngster.gender` beside `trainer_class.youngster.name`. A nickname has none: it says no article but an `.any` one.
- **Who gives the gender**: `named(values)` adds it beside a value that is a name key, as `<name>_gender` (and `<name>_plural`); a message, the battle screen, the party and box screens and an item used from the bag do so. A name with no gender in a language says no article but an `.any` one: give a gender only where you are sure of it.

## The texts in code

| Call | Does |
|---|---|
| `language` | the language shown (Godot's locale); setting it changes it |
| `languages()`, `language_name(code)` | the languages offered, in order; a language's name |
| `label(text, values = {})` | a text translated, then filled |
| `format(text, escape = false, values = {})` | a text filled, not translated |
| `translate(text)` | a text translated; a `wg.` key with no text is logged once |
| `label_in(code, text, values = {})` | a text in another language than the one shown |
| `is_given_in(code, text)` | true if a text has words of its own in that language |
| `set_value(name, value)`, `value(name)` | a value for `{name}` |
| `money(amount)` | an amount of money as the language writes it ("12,000") |
| `named(values)` | `values` as a text takes them: each text a label, each name key's gender beside it (`item_gender`, `item_plural`) for `{article:form:name}` |
| `add_placeholder(name, callable, given = Callable())` | adds `{name:argument}`: `callable` gets the argument and returns what shows, or null |
| `is_key(text)` | true for a key of the engine's words (`KEY_PREFIX`, `wg.`) |
| `reading_language()` | the language a text is read in now (for a placeholder that picks one) |
| `apply_default()`, `config()` | apply the config's `default`; the `language` config |
| signal `language_changed(code)` | the language changed |

The filter hooks `text_value`, `text_tokens` and `key_name` change values, texts and key names (see [Hook into the engine](Hook-into-the-engine)).

## Check it

Play with the Output panel open: each `wg.` key your translations lack is logged once, `[10:12:00] [WARN] [texts] no text for wg.menu.bag: give it in the game's translations`; a placeholder with no value, `no value for {rival}`. The debug tools' species view shows each species' name and description in every language offered (see [Add a debug option](Add-a-debug-option)).

## See also

- [Show a message](Show-a-message): messages, choices and their tags.
- [Add an option](Add-an-option): the `language` option.
- [Studio: import a project](Studio-Import-a-project): a Studio project's texts are read from its own files.
