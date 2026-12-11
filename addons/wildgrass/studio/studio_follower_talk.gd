## Talking to the line's Pokémon in a Studio project, as the reference: it
## turns toward the player, then the follower's speech, common event 5,
## runs. A project without that common event leaves the Pokémon silent, as
## the engine's.
extends RefCounted

## The reference's common event for the follower's speech.
const SPEECH := 5

var _followers: WeakRef
var _events: WeakRef


func _init(followers: WgFollowersService, events: WgEventsService) -> void:
	_followers = weakref(followers)
	_events = weakref(events)


## The `interact` filter: the action key facing the line's Pokémon, nothing
## else answering.
func on_interact(handled: bool, cell: Vector2i, walker: WgWalker) -> bool:
	var followers: WgFollowersService = _followers.get_ref()
	var events: WgEventsService = _events.get_ref()
	if handled or followers == null or events == null:
		return handled
	var pokemon := followers.pokemon
	if pokemon == null or not pokemon.visible or pokemon.cell != cell:
		return false
	if events.commons.common_event(SPEECH) == null:
		return false
	pokemon.turn_toward(walker)
	events.start_common(SPEECH)
	return true
