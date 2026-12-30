## A mystery gift, read and checked: what it holds, not yet the player's.
class_name WgMysteryGift
extends RefCounted

var id: StringName
## Its title: a text, or one for each language, `{"en": "…", "fr": "…"}`.
var title: Variant = ""
## The fingerprint of the code that opens it; empty: no code does.
var code := ""
## Its items, in order: item id -> count.
var items: Dictionary[StringName, int] = {}
## Its Pokémon, then its eggs, each `{species, level, egg, options}`, the
## options those of the Pokémon maker (`make()` of `WgPokemonService`).
var pokemon: Array[Dictionary] = []


## The text of a gift's title in the language shown; not in it: in English,
## else in the first language given.
static func title_in(given: Variant, locale := TranslationServer.get_locale()) -> String:
	if not given is Dictionary:
		return str(given)
	var by_language: Dictionary = given
	for language: String in [locale, locale.get_slice("_", 0), "en"]:
		if by_language.has(language):
			return str(by_language[language])
	return str(by_language.values()[0]) if not by_language.is_empty() else ""


## The title in the language shown.
func title_text() -> String:
	return title_in(title)
