## A status's short name, as the bars, the party and the summary show it.
extends RefCounted

const _Texts := preload("res://addons/wildgrass/texts/texts.gd")


## `status`'s short name in `texts`: the one `given` for it, else the
## game's `wg.status.<status>`; without words, the status as it is written
## in the code.
static func short(texts: _Texts, status: StringName, given: Dictionary) -> String:
	if texts == null:
		return str(given.get(status, status))
	if given.has(status):
		return texts.label(str(given[status]))
	var key := "wg.status." + status
	var shown := texts.label(key)
	return shown if shown != key else texts.label(String(status))
