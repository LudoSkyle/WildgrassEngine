## Prints the fingerprint of a mystery gift's code, to write as the gift's
## `code`:
##   godot --headless --path <game> \
##     -s res://addons/wildgrass/mystery_gift/make_code.gd -- <giftId> <CODE>
extends SceneTree

const _Codes := preload("res://addons/wildgrass/mystery_gift/gift_codes.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		printerr("Usage: -- <giftId> <CODE>")
		quit(1)
		return
	var problem := _Codes.problem(args[1])
	if not problem.is_empty():
		printerr(problem)
		quit(1)
		return
	print(_Codes.fingerprint(args[0], args[1]))
	quit()
