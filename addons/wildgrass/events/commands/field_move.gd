## Shows the field move bar (screen `field_move`, feature 36) for a party
## Pokémon: the one at `index`, or, with `index_value` named, at the index
## that story value holds (the party screen's `party_chosen`, set as a move
## is used from it). None there: logged, and the list goes on. The list
## waits until the bar closes.
class_name WgEventFieldMove
extends WgEventCommand

@export var index := 0
## A story value holding the index; empty: `index`.
@export var index_value := ""


func run(running: _Run) -> bool:
	var events := running.events
	var at := index
	if not index_value.is_empty():
		at = int(running.story.value(StringName(index_value)))
	var pokemon := events.party.at(at) if events.party != null else null
	if pokemon == null:
		running.log.warn(&"events", "field move: no Pokémon at %d in the party" % at)
		return true
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		events.report_unsupported("the field move bar (no screens)")
		return true
	var screen := screens.open(&"field_move", {"pokemon": pokemon})
	if screen != null:
		# Held weakly: the screen is freed once closed.
		var shown: WeakRef = weakref(screen)
		running.hold(
			func() -> bool:
				var open := shown.get_ref() as WgScreen
				return open != null and not open.is_closed()
		)
	return true
