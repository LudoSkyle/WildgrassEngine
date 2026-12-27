## Root of every map scene.
class_name WgMap
extends Node2D

## Node the traveller is put in. Y-sorted in most maps.
@export var entities: NodePath = ^"Entities"
## Zone id: map-wide data shared by several maps (a place's name, its
## weather…).
@export var zone: StringName = &""
## Width and height in tiles. Required by links; zero: the map has no edges.
@export var size := Vector2i.ZERO
## Maps shown against its sides.
@export var links: Array[WgMapLink] = []
## The music played on it (feature 15); empty: silence, or the music
## playing goes on if `keep_music`.
@export var music: StringName = &""
## With no `music`: the music playing goes on, as it came from the last map.
@export var keep_music := false
## The ambience under the music; empty: none, or the one playing goes on if
## `keep_ambience`.
@export var ambience: StringName = &""
## With no `ambience`: the ambience playing goes on.
@export var keep_ambience := false
## The volume and the pitch its `music` and its `ambience` play at: 1 the
## file's own, 0.5 half as loud, a pitch of 1.5 half again as fast and high.
@export var music_volume := 1.0
@export var music_pitch := 1.0
@export var ambience_volume := 1.0
@export var ambience_pitch := 1.0
## Outside: tinted by the moment of the day (feature 16); without links, the
## camera stays within it. Inside, the camera always follows the player,
## unless `camera_held`.
@export var outside := false
## Inside too, the camera stays within it: a room larger than the screen, or
## one shown centred. It needs a `size` and no `links`.
@export var camera_held := false
## Flying, digging or an Escape Rope may take the player out of it (the
## `map` config's `fly_flag` and `dig_flag`, feature 36).
@export var warp_out := true
## Multiplies the moment's tint outside: a wood in half-light.
@export var shade := Color.WHITE
## Its own weather (feature 17); empty: the one on.
@export var weather: StringName = &""
## A picture repeated under all its tiles, seen through their clear pixels
## (a puddle's water over the sky); none: the clear colour shows there. Drawn
## over its `size`, from its top left corner, moving with it.
@export var panorama: Texture2D
## Its fog (feature 48), RPG Maker's: a picture over it, shown as the player
## arrives (`Wildgrass.overlays.map_fog`); none: no fog, or the one put
## aside on a map outside.
@export var fog: WgOverlay
## The background of its battles (feature 33), 320×240; none: the battle
## screen draws its own.
@export var battle_background: Texture2D


## The node the traveller goes in, or the map itself if missing.
func entities_node() -> Node:
	var node := get_node_or_null(entities)
	return node if node != null else self


## The door or spawn point named `point_name`, or null.
func find_point(point_name: StringName) -> Node2D:
	for node: Node in _descendants(self):
		if node.name == point_name and (node is WgSpawnPoint or node is WgDoor):
			return node as Node2D
	return null


## The first spawn point in tree order, or null.
func first_spawn_point() -> WgSpawnPoint:
	for node: Node in _descendants(self):
		if node is WgSpawnPoint:
			return node
	return null


## The first node of the map that is an instance of `type` (a script or a
## native class name), or null. Map-wide settings are such nodes.
func find_part(type: Variant) -> Node:
	for node: Node in _descendants(self):
		if is_instance_of(node, type):
			return node
	return null


static func _descendants(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child: Node in root.get_children():
		result.append(child)
		result.append_array(_descendants(child))
	return result
