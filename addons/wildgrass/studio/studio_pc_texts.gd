## The PC's words in Studio's lines (feature 37): each key of the box
## screen's words and its line, as `texts.md` lists them; the placeholders
## of Studio's codes, and Studio's `%<name>s` the engine names otherwise.
## Remove box, the keys, the views and the ways of choosing are the game's.
extends RefCounted

const LABELS: Dictionary[String, String] = {
	"wg.pc.selected": "9007:1",
	"wg.pc.release": "100033:81",
	"wg.pc.move_where": "9007:9",
	"wg.pc.keep_healthy": "100033:88",
	"wg.pc.release_ask": "9007:11",
	"wg.pc.released": "100033:102",
	"wg.pc.bye": "100033:103",
	"wg.pc.box_options": "9007:0",
	"wg.pc.name": "100033:45",
	"wg.pc.wallpaper": "100033:44",
	"wg.pc.add_box": "9007:3",
	"wg.pc.sort_box": "100033:207",
	"wg.pc.sort_all": "100033:208",
	"wg.pc.name_phrase": "100043:10",
	"wg.pc.wallpaper_ask": "9007:5",
	"wg.pc.remove_ask": "9007:8",
	"wg.pc.selected_count": "9007:2",
	"wg.pc.move_where_count": "9007:10",
	"wg.pc.release_count_ask": "9007:12",
}
## The engine's placeholders that Studio's `[VAR …]` codes say.
const VALUES: Dictionary[String, Dictionary] = {
	"wg.pc.released": {"PKNICK(0000)": "pokemon"},
	"wg.pc.bye": {"PKNICK(0000)": "pokemon"},
}
## Studio's `%<name>s` the engine names otherwise: the PC's Pokémon is its
## `{pokemon}`.
const RENAMES: Dictionary[String, Dictionary] = {
	"wg.pc.selected": {"name": "pokemon"},
	"wg.pc.move_where": {"name": "pokemon"},
	"wg.pc.release_ask": {"name": "pokemon"},
}
