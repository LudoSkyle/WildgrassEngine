## Something that happens in a battle (feature 33), in order: the screen
## plays these, the logic writes them.
class_name WgBattleEvent
extends RefCounted

## `message` (`what` `joined`: shown under the one before, in the same
## box, step 8), `hp`, `faint`, `stat`, `status`, `send_out` (`values` its
## `position`, step 8), `recall`;
## `experience` (its experience `from` and `to`), `level` (`from` and `to`,
## `values` its stats `before` and `after`), `learn` (`what`, a move of the
## level gained it does not know); `throw` (`what` the ball, `values` its
## `shakes`, and `caught`, `critical`, `blocked`), `caught` (the foe caught,
## step 4); `ability` and `item` (`what` the ability or item: its banner,
## step 6); `trainer` (`what`: `in` as the battle starts, `out` before its
## first Pokémon, `back` at the end: its picture, step 7c); `moved` (a move
## went through, its user: the bars go, step 8).
var kind: StringName = &"message"
## The battler concerned; null for a message about none.
var battler: WgBattler
## A message's key and its values (`pokemon`, `move`… as labels).
var key := ""
var values: Dictionary = {}
## `hp`: the HP before and after, and a move's hit (`effective`,
## `very_effective`, `not_very_effective`; "" for any other damage).
## `stat`: the stat and the stages given. `status`: the status given, or ""
## once cured.
var from := 0
var to := 0
var what: StringName = &""


static func message(
	text_key: String, text_values := {}, concerned: WgBattler = null
) -> WgBattleEvent:
	var event := WgBattleEvent.new()
	event.key = text_key
	event.values = text_values
	event.battler = concerned
	return event


static func of(event_kind: StringName, concerned: WgBattler) -> WgBattleEvent:
	var event := WgBattleEvent.new()
	event.kind = event_kind
	event.battler = concerned
	return event


func _to_string() -> String:
	if kind == &"message":
		return "%s %s" % [key, values]
	return "%s %s %s %d→%d" % [kind, battler, what, from, to]
