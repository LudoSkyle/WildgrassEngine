## Saves what Studio's import writes so that writing it again gives the same
## file, byte for byte. Godot names a file's built-in resources and a
## scene's nodes itself, at random or by what this run read before: the
## same import gave other names each time. Here each is named after where it
## sits (`forms/0`, `Event_3:page/commands/12`), a node's id after its path,
## so a name changes only where the content does. The names hold hex digits
## only.
extends RefCounted

## Node ids are positive 31-bit numbers; 0 is "none".
const _ID_MASK := 0x7fffffff


## Saves `resource` to `path`, its built-in resources named after where
## they sit.
static func save(resource: Resource, path: String) -> Error:
	_name_within(resource, "", {}, {})
	return ResourceSaver.save(resource, path)


## The scene of `root` and its owned nodes, packed with its built-in
## resources and its nodes named after where they sit; null if it cannot be
## packed.
static func pack(root: Node) -> PackedScene:
	var seen := {}
	var used := {}
	var paths: Array[String] = []
	_name_nodes(root, root, paths, seen, used)
	var scene := PackedScene.new()
	if scene.pack(root) != OK:
		return null
	# The nodes' ids are not a node's property a script can set: they are
	# written in the packed state, in the order packing visits the nodes.
	var bundled: Dictionary = scene.get(&"_bundled")
	var ids: PackedInt32Array = bundled.get("node_ids", PackedInt32Array())
	if ids.size() == paths.size():
		var taken := {}
		for index in paths.size():
			var id := paths[index].hash() & _ID_MASK
			while id == 0 or taken.has(id):
				id = (id + 1) & _ID_MASK
			taken[id] = true
			ids[index] = id
		bundled["node_ids"] = ids
		scene.set(&"_bundled", bundled)
	return scene


## Names the resources each node owned by `owner` holds, the nodes visited
## as packing visits them; their paths added to `paths` in that order.
static func _name_nodes(
	node: Node, owner: Node, paths: Array[String], seen: Dictionary, used: Dictionary
) -> void:
	if node == owner or node.owner == owner:
		var path := str(owner.get_path_to(node))
		paths.append(path)
		for property in node.get_property_list():
			if _holds_resources(property):
				# Any node's stored values, whatever its class: read by name.
				_name_within(node.get(property["name"]), path + ":" + property["name"], seen, used)
	for child in node.get_children():
		_name_nodes(child, owner, paths, seen, used)


## Names each built-in resource within `value`, found at `trail`, after its
## trail; a resource of a file of its own is left as it is.
static func _name_within(value: Variant, trail: String, seen: Dictionary, used: Dictionary) -> void:
	if value is Resource:
		var resource := value as Resource
		var path := resource.resource_path
		if seen.has(resource) or not (path.is_empty() or path.contains("::")):
			return
		seen[resource] = true
		if not trail.is_empty():
			resource.resource_scene_unique_id = _unused("Resource_", trail, used)
		for property in resource.get_property_list():
			if _holds_resources(property):
				# Any resource's stored values, whatever its class: read by name.
				_name_within(
					resource.get(property["name"]), _joined(trail, property["name"]), seen, used
				)
	elif value is Array:
		var list: Array = value
		for index in list.size():
			_name_within(list[index], _joined(trail, str(index)), seen, used)
	elif value is Dictionary:
		var table: Dictionary = value
		for key: Variant in table:
			_name_within(table[key], _joined(trail, str(key)), seen, used)


## A name of `prefix` and eight hex digits from `trail`, none other in the
## file has.
static func _unused(prefix: String, trail: String, used: Dictionary) -> String:
	var name := prefix + "%08x" % (trail.hash() & 0xffffffff)
	var again := 0
	while used.has(name):
		again += 1
		name = prefix + "%08x" % (("%s#%d" % [trail, again]).hash() & 0xffffffff)
	used[name] = true
	return name


static func _joined(trail: String, step: String) -> String:
	return step if trail.is_empty() else trail + "/" + step


## True if `property` is saved and may hold a resource.
static func _holds_resources(property: Dictionary) -> bool:
	return (
		int(property["usage"]) & PROPERTY_USAGE_STORAGE != 0
		and int(property["type"]) in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]
	)
