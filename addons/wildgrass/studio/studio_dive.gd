## Diving and Headbutt in a Studio project, as the reference's player: the
## action key, no event answering, runs common event 29 (`DIVE`) on a cell
## of terrain tag 6 whose system tag is the sea or under water, or surfing
## over under water, off a bridge; else common event 20 (`HEADBUTT`, feature
## 42) facing a cell of system tag HeadButt (a tree to shake). The reference
## checks its common events in the order dive, headbutt, surf, so this
## filter runs before the ride's surf. A project without common event 29
## never dives; without 20, never shakes a tree.
extends RefCounted

const _StudioTileData := preload("res://addons/wildgrass/studio/studio_tile_data.gd")

## The reference's common event for diving.
const DIVE := 29
## The terrain tag where the sea or under water lets one dive.
const DEEP := 6
const DIVE_TAGS: Array[int] = [405, 406]
const UNDER_WATER := 406
## The reference's common event for Headbutt, and the system tag faced.
const HEADBUTT := 20
const HEADBUTT_TAG := 388
const HOOK := &"wildgrass_studio_dive"


## Adds the `interact` filter to `services`' hooks, before the ride's.
static func install(services: WgServices) -> void:
	services.hooks.add(&"interact", HOOK, on_interact.bind(weakref(services.events)), -1)


## The `interact` filter: the action key with nothing answering, on a cell
## to dive from, starts common event 29; else, facing a headbutt tree, 20.
static func on_interact(
	handled: bool, _cell: Vector2i, walker: WgWalker, events_ref: WeakRef
) -> bool:
	var events: WgEventsService = events_ref.get_ref()
	if handled or events == null or walker != events.maps.traveller:
		return handled
	if events.commons.common_event(DIVE) != null and dives_from(events, walker):
		events.start_common(DIVE)
		return true
	var faced := walker.cell + walker.facing
	if (
		events.commons.common_event(HEADBUTT) != null
		and _StudioTileData.system_tag_at(events.tiles, faced) == HEADBUTT_TAG
	):
		events.start_common(HEADBUTT)
		return true
	return handled


## True if `walker`, the player, may dive where it stands.
static func dives_from(events: WgEventsService, walker: WgWalker) -> bool:
	var tag := _StudioTileData.system_tag_at(events.tiles, walker.cell)
	if _StudioTileData.terrain_tag_at(events.tiles, walker.cell) == DEEP and tag in DIVE_TAGS:
		return true
	var surfing := events.ride != null and events.ride.surfing()
	return surfing and walker.level == 0 and tag == UNDER_WATER
