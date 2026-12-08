## Finds the import modules (`WgImportModule`): a `wildgrass_module.gd` in a
## folder of `res://addons/wildgrass/` or of `res://addons/`. The engine
## names none of them; a module is there, or not.
extends RefCounted

## The file a module declares itself with.
const MODULE_FILE := "wildgrass_module.gd"
## The file of its editor's side, next to it (`WgModuleEditor`).
const EDITOR_FILE := "wildgrass_editor.gd"
## Where modules are looked for, one folder deep.
const ROOTS: Array[String] = ["res://addons/wildgrass/", "res://addons/"]


## The folders holding a module, in order, each ending with "/".
static func folders(roots: Array[String] = ROOTS) -> Array[String]:
	var found: Array[String] = []
	for root in roots:
		if not DirAccess.dir_exists_absolute(root):
			continue
		var subs := Array(DirAccess.get_directories_at(root))
		subs.sort()
		for sub: String in subs:
			var folder := root + sub + "/"
			if not folder in found and ResourceLoader.exists(folder + MODULE_FILE):
				found.append(folder)
	return found


## A module of each folder of `folders()`, its paths' defaults given to the
## engine's paths. One that does not extend WgImportModule is left out,
## with an error.
static func find(roots: Array[String] = ROOTS) -> Array[WgImportModule]:
	var modules: Array[WgImportModule] = []
	for folder in folders(roots):
		var script := load(folder + MODULE_FILE) as GDScript
		var made: Variant = script.new() if script != null and script.can_instantiate() else null
		if not made is WgImportModule:
			if made is Object and not made is RefCounted:
				(made as Object).free()
			push_error("Wildgrass: %s does not extend WgImportModule" % (folder + MODULE_FILE))
			continue
		var module: WgImportModule = made
		var defaults := module.path_defaults()
		for kind: StringName in defaults:
			WgPathsService.add_default(kind, defaults[kind])
		modules.append(module)
	return modules
