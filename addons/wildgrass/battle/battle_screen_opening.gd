## The battle screen opened (`WgBattleScreen._on_open()`): its services,
## its battle, its Pokémon's pictures, its bars, banners and labels; and
## the sky, ground and platforms it draws when no background is given
## (`WgBattleScreen._draw()`). Takes the screen.
extends RefCounted

const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")
const _ScreenBanner := preload("res://addons/wildgrass/battle/battle_screen_banner.gd")
const _ScreenIntro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")
const _ScreenPictures := preload("res://addons/wildgrass/battle/battle_screen_pictures.gd")
const _ScreenPointer := preload("res://addons/wildgrass/battle/battle_screen_pointer.gd")
const _ScreenAnimation := preload("res://addons/wildgrass/battle/battle_screen_animation.gd")


## Opens `screen` on `args` (`battle`, `background`, `player`,
## `lose_money`, `sent_away`); no battle: closed.
static func open(screen: WgBattleScreen, args: Dictionary) -> void:
	var services := screen.services
	screen.texts = services.texts
	screen.dialogue = services.dialogue
	screen.audio = services.audio
	screen.screens = services.screens
	screen.party = services.party
	screen.moves = services.moves
	screen.types = services.types
	screen.abilities = services.abilities
	screen.battle = args.get("battle")
	screen.player = str(args.get("player", ""))
	screen.lose_money = args.get("lose_money", Callable())
	screen.sent_away = bool(args.get("sent_away", false))
	var battle := screen.battle
	if battle == null:
		screen.close()
		return
	var shown := screen.get_node_or_null(screen.background) as TextureRect
	if shown != null:
		shown.texture = args.get("background") as Texture2D
		shown.visible = shown.texture != null
	for side in 2:
		for battler: WgBattler in battle.sides[side]:
			screen._textures[battler] = _ScreenPictures.picture(screen, battler)
	_ScreenBars.setup(screen)
	screen._node(screen.ball).visible = false
	_ScreenTrainer.setup(screen)
	_ScreenBanner.setup(screen)
	_ScreenIntro.setup(screen)
	screen._node(screen.menu).visible = false
	screen._node(screen.moves_panel).visible = false
	screen._node(screen.targets_panel).visible = false
	screen._node(screen.prompt).visible = false
	screen._set_text(screen.message, "")
	var in_safari := screen.battle.setup.safari
	var texts := screen.safari_menu_texts if in_safari else screen.menu_texts
	for at in 4:
		screen._set_text(
			screen.menu_labels[at], screen._label(texts[at]) if at < texts.size() else ""
		)
	_ScreenPointer.wire(screen)
	var table := services.config.get_config(&"battle_animations") as WgBattleAnimationsConfig
	screen._animations = _ScreenAnimation.new(screen, table, services.paths)
	screen.queue_redraw()


## The engine draws a sky, the ground and two platforms when no background
## is given.
static func draw(screen: WgBattleScreen) -> void:
	var shown := screen.get_node_or_null(screen.background) as TextureRect
	if shown == null or not shown.visible:
		screen.draw_rect(Rect2(0, 0, 320, 120), screen.sky)
		screen.draw_rect(Rect2(0, 120, 320, 120), screen.ground)
		for side in 2:
			var anchor := WgBattleScreen.ANCHORS[side]
			_draw_ellipse(screen, anchor + Vector2(0, -6), Vector2(64, 14))


static func _draw_ellipse(screen: WgBattleScreen, centre: Vector2, radius: Vector2) -> void:
	var points := PackedVector2Array()
	for at in 32:
		var angle := TAU * at / 32.0
		points.append(centre + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	screen.draw_colored_polygon(points, screen.platform)
