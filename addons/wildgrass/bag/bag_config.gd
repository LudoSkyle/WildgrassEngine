## The `bag` config: the pockets, in order, and the limits of the bag.
class_name WgBagConfig
extends WgConfig

## The engine's pockets; `reveal`: giving one of its items shows it;
## `registered`: the pocket lists the items registered, the Favourites;
## `numbered`: sorted by number, its items at one position go by their
## number, then by id, as the games keep TMs and berries; elsewhere they
## keep the order received.
const POCKETS: Array[Dictionary] = [
	{"id": "items", "name": "wg.pocket.items"},
	{"id": "medicine", "name": "wg.pocket.medicine"},
	{"id": "balls", "name": "wg.pocket.balls"},
	{"id": "tms", "name": "wg.pocket.tms", "numbered": true},
	{"id": "berries", "name": "wg.pocket.berries", "numbered": true},
	{"id": "key_items", "name": "wg.pocket.key_items", "reveal": true},
	{"id": "favourites", "name": "wg.pocket.favourites", "registered": true},
]
## The bag screen's own keys: `sort`, Studio's Y; `info`, Studio's X.
const DEFAULT_ACTIONS: Dictionary[String, String] = {
	"sort": "ui_focus_prev", "info": "ui_focus_next"
}
const INFOS: Array[String] = ["compact", "wide"]

## Each `{"id", "name", "reveal", "registered", "numbered"}`, in the order shown;
## `name` is a label.
@export var pockets: Array[Dictionary] = POCKETS.duplicate(true)
## The pockets the bag shows in a battle (feature 33), in order; empty:
## all but the registered one.
@export var battle_pockets: Array[String] = []
## The pockets the bag shows to sell in a shop (feature 34), in order;
## empty: all but those that `reveal` (the key items) and the registered
## one.
@export var sell_pockets: Array[String] = []
## The most of one item the bag holds; 0: no limit.
@export var max_count := 99
@export var max_money := 999999
## Seconds an item revealed stays once its message is written.
@export var reveal_seconds := 1.0
## The bag screen opens where it was left in its mode, the pocket and the
## line; false: on the first pocket, at the top.
@export var remember_place := true
## The bag screen offers to register items, the Favourites pocket and the
## sort favourites first; false: none of them.
@export var register := true
## How the bag screen shows the item under the cursor at first: `wide`,
## its description too, or `compact`; its `info` key turns one into the
## other, kept by the bag, saved.
@export var info := "wide"
## Input map action of each of the bag screen's own keys; empty: the key
## does nothing. Unset keys keep theirs.
@export var actions: Dictionary[String, String] = DEFAULT_ACTIONS.duplicate()


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var kept: Array[Dictionary] = []
	for pocket: Dictionary in pockets:
		if str(pocket.get("id", "")).is_empty():
			problems.append("pockets: a pocket needs an id, got %s" % JSON.stringify(pocket))
			continue
		kept.append(pocket)
	pockets = kept
	if max_count < 0:
		problems.append("max_count cannot be negative, got %d; using 99" % max_count)
		max_count = 99
	if max_money < 0:
		problems.append("max_money cannot be negative, got %d; using 999999" % max_money)
		max_money = 999999
	if reveal_seconds < 0.0:
		problems.append("reveal_seconds cannot be negative, got %s; using 1" % reveal_seconds)
		reveal_seconds = 1.0
	if info not in INFOS:
		problems.append("info: compact or wide, got '%s'; using wide" % info)
		info = "wide"
	for key: String in actions.keys():
		if not DEFAULT_ACTIONS.has(key):
			problems.append("actions: unknown key '%s'" % key)
			actions.erase(key)
	for key: String in DEFAULT_ACTIONS:
		if not actions.has(key):
			actions[key] = DEFAULT_ACTIONS[key]
	return problems


func pocket(pocket_id: StringName) -> Dictionary:
	for found: Dictionary in pockets:
		if StringName(str(found["id"])) == pocket_id:
			return found
	return {}
