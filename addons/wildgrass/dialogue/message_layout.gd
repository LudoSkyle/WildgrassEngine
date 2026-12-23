## The message box laid out (feature 4): its frame placed by `place`, the
## portraits, the speaker's window, the marker and the money around it, the
## choices and the number beside it, the inset inside it. Each takes the
## box; it holds nothing.
extends RefCounted


## The frame at the top, middle or bottom, `margin` from the edges; the
## portraits and the speaker's window above it, below when it is at the top;
## the marker in its bottom right corner, the money at the screen's top right.
static func arrange(box: WgMessageBox, place: String) -> void:
	var frame := box._frame
	var margin := box.margin
	var height := box._frame_height
	frame.anchor_left = 0.0
	frame.anchor_right = 1.0
	frame.offset_left = margin
	frame.offset_right = -margin
	match place:
		"top":
			frame.anchor_top = 0.0
			frame.anchor_bottom = 0.0
			frame.offset_top = margin
			frame.offset_bottom = margin + height
		"middle":
			frame.anchor_top = 0.5
			frame.anchor_bottom = 0.5
			frame.offset_top = -height / 2.0
			frame.offset_bottom = height / 2.0
		_:
			frame.anchor_top = 1.0
			frame.anchor_bottom = 1.0
			frame.offset_top = -margin - height
			frame.offset_bottom = -margin
	var area := frame.get_rect()
	var below := place == "top"
	var x := area.position.x + margin
	for shown: TextureRect in box._portraits:
		if not shown.visible:
			continue
		var top := area.end.y if below else area.position.y - shown.size.y
		if shown.has_meta(&"x"):
			shown.position = Vector2(box.portrait_middle(shown) - floorf(shown.size.x / 2.0), top)
		else:
			shown.position = Vector2(x, top)
			x += shown.size.x + margin
	var speaker := box._speaker
	if speaker != null and speaker.visible:
		speaker.reset_size()
		speaker.position = Vector2(x, area.end.y if below else area.position.y - speaker.size.y)
	if box._waiting is Control:
		var marker := box._waiting as Control
		marker.position = area.end - marker.size - Vector2(margin, margin)
	var money := box._money
	if money != null and money.visible:
		money.reset_size()
		money.position = Vector2(box.size.x - margin - money.size.x, margin)


## `node` against the frame's right edge: above it, below when the box is
## at the top, `beside_gap` apart.
static func beside(box: WgMessageBox, node: Control) -> void:
	node.reset_size()
	var area := box._frame.get_rect()
	var below := str(box._options.get("place", "bottom")) == "top"
	node.position = Vector2(
		area.end.x - node.size.x,
		area.end.y + box.beside_gap if below else area.position.y - node.size.y - box.beside_gap
	)


## The containers between the box and its text sorted, outermost first, so
## that lines are counted at the box's real size.
static func sort(box: WgMessageBox) -> void:
	var node: Node = box._text.get_parent()
	var containers: Array[Container] = []
	while node != null and node != box:
		if node is Container:
			containers.push_front(node)
		node = node.get_parent()
	for container in containers:
		container.notification(Container.NOTIFICATION_SORT_CHILDREN)


## The `inset` picture at the text's top left, `inset_gap` from it.
static func place_inset(box: WgMessageBox) -> void:
	var own := box._text.get_theme_stylebox(&"normal")
	var corner := box._text.get_global_rect().position - box.get_global_rect().position
	box._inset.position = (
		corner
		+ Vector2(
			own.get_margin(SIDE_LEFT) - box._inset.size.x - box.inset_gap, own.get_margin(SIDE_TOP)
		)
	)


## `text` cut `accent_room()` higher than its top, drawn where it was: called
## once Godot has drawn it, which cuts it at its own rectangle.
static func uncut_accents(text: RichTextLabel, top: int) -> void:
	var room := accent_room(text, top)
	RenderingServer.canvas_item_set_custom_rect(
		text.get_canvas_item(), true, Rect2(0.0, -room, text.size.x, text.size.y + room)
	)


## How far above `text` its first line shown, `top`, may draw: a capital's
## accent rises over the height many pixel fonts give, by less than a third
## of their size. Nothing once scrolled if the lines overlap: Godot then
## draws the end of the line above too.
static func accent_room(text: RichTextLabel, top: int) -> float:
	if top > 0 and text.get_theme_constant(&"line_separation") < 0:
		return 0.0
	return ceilf(text.get_theme_font_size(&"normal_font_size") / 3.0)
