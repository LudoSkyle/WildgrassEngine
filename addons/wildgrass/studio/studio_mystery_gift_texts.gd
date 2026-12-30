## The mystery gifts' words in Studio's lines: each key and its line, as
## `texts.md` lists them. The engine's other keys have no line of Studio's.
extends RefCounted

const LABELS: Dictionary[String, String] = {
	"wg.gift.code": "100055:64",
	"wg.gift.internet": "100055:63",
	"wg.gift.received": "100055:65",
	"wg.gift.again": "100055:8",
	"wg.gift.searching": "100055:9",
	"wg.gift.none": "100055:11",
	"wg.gift.choose": "100055:13",
	"wg.gift.give_up": "100055:14",
	"wg.gift.already": "100055:15",
	"wg.gift.saving": "100055:22",
	"wg.gift.invalid_code": "9010:1",
	"wg.gift.found": "9010:2",
	"wg.gift.enter_code": "9010:5",
	"wg.gift.got": "9010:6",
	"wg.gift.failed": "9010:9",
	"wg.gift.no_answer": "9010:10",
	"wg.gift.receiving": "9010:11",
	"wg.gift.key_select": "9006:0",
	"wg.gift.key_quit": "9000:115",
	"wg.gift.key_cancel": "9006:4",
}


## `line`, label `label`'s, with the engine's placeholder of the gift's title;
## some of Studio's lines start or end with a space.
static func said(label: String, line: String) -> String:
	if not LABELS.has(label):
		return line
	return line.replace("[GIFT]", "{gift}").strip_edges()
