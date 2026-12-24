## Something that happens in a battle (feature 33), in order: the screen
## plays these, the logic writes them.
class_name WgBattleEvent
extends RefCounted

## `message` (`what` `joined`: shown under the one before, in the same
## box, step 8), `hp`, `faint`, `stat`, `status`, `send_out` (`values` its
## `position`, step 8, and its `hp` as it comes: its bar shows them),
## `recall`;
## `experience` (its experience `from` and `to`), `level` (`from` and `to`,
## `values` its stats `before` and `after`, and its `hp` then: its bar
## shows them), `learn` (`what`, a move of the
## level gained it does not know); `throw` (`what` the ball, `values` its
## `shakes`, and `caught`, `critical`, `blocked`), `caught` (the foe caught,
## step 4); `ability` and `item` (`what` the ability or item: its banner,
## step 6); `trainer` (`what`: `in` as the battle starts, `out` before its
## first Pokémon, `back` at the end: its picture, step 7c; `speak` and
## `spoken`, a battle's script's trainer coming in to say its lines and
## going, step 11); `moved` (a move went through, its user: the bars go,
## step 8). A battle's script's (step 11): a message of `what` `held`
## waits for Confirm; `ambience` (`what` the sound, `values` its `volume`
## and `pitch`; none: it fades out over `values`' `seconds`), `music` (the
## battle's music goes on at `values`' `pitch`), `wait` (`values`'
## `seconds`). `sound` (`what` the audio role an effect plays: the
## player's escape). `swap` (two of a side changed places, `what` `shift`
## or `ally_switch`, `values`' `other` the one at its place before).
## `reach` (`what` `out`: it went out of reach, Fly, Dig, Sky Drop…, and
## is hidden; `back`: it is shown again). `animation` (feature 47: its
## user's move `what` plays its animation, `values` its `targets` and its
## `part`, `charge` on a two-turn move's first turn). `rotate` (a rotation
## battle's three turned, feature 46: the one come to the front, `what` the
## side it came from, `left` or `right`, `values`' `gone` the front before).
## `lure` (feature 53: `what`, `bait` or `mud`, flies at the Pokémon).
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
