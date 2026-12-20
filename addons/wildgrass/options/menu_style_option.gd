## The pause menu's style (`menu_style`): the scene the `menu` screen opens,
## among the `options` config's `menu_styles`. Added only when it lists two
## or more, the first the one a player starts with.
extends RefCounted


static func add(options: WgOptionsService, screens: WgScreensService) -> void:
	var styles := options.config().menu_styles
	if styles.size() < 2:
		return
	options.add_option(
		&"menu_style",
		{
			"name": "wg.options.menu_style",
			"description": "wg.options.menu_style_help",
			"values": styles.map(func(style: Dictionary) -> String: return str(style["scene"])),
			"texts":
			styles.map(func(style: Dictionary) -> String: return str(style.get("name", ""))),
			"default": str(styles[0]["scene"]),
			"apply": _apply.bind(screens),
		}
	)


static func _apply(scene: Variant, screens: WgScreensService) -> void:
	screens.set_scene(&"menu", str(scene))
