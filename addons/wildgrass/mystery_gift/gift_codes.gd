## The codes of the mystery gifts. A gift holds its code's fingerprint, not
## the code: reading the game's files does not give it away.
extends RefCounted

## The most letters a code has: those the player can type.
const MAX_LENGTH := 15


## `code` as compared: no space around, its letters a to z in capitals.
static func clean(code: String) -> String:
	var cleaned := ""
	for letter in code.strip_edges():
		cleaned += letter.to_upper() if letter >= "a" and letter <= "z" else letter
	return cleaned


## Why `code` cannot be a gift's; empty if it can.
static func problem(code: String) -> String:
	var cleaned := clean(code)
	if cleaned.is_empty():
		return "a code has at least one letter"
	if cleaned.length() > MAX_LENGTH:
		return "a code has %d letters at most, not %d" % [MAX_LENGTH, cleaned.length()]
	for letter in cleaned:
		if letter < " " or letter > "~":
			return "a code has only plain letters, digits and signs, not '%s'" % letter
	return ""


## The fingerprint of `code` for gift `gift_id`: the same code on another
## gift has another.
static func fingerprint(gift_id: String, code: String) -> String:
	return ("%s:%s" % [gift_id, clean(code)]).sha256_text()


static func is_fingerprint(text: String) -> bool:
	return text.length() == 64 and text.is_valid_hex_number() and text == text.to_lower()
