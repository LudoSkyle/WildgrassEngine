## The rows of the bag screen's list (feature 8): only those in view, filled
## again as the cursor moves, and the bar of where they stand. Each takes the
## screen; it holds nothing.
extends RefCounted


## The rows stop short of the bar drawn over the list's right edge.
static func clear_bar(tree: Tree, bar: Control) -> void:
	var panel := tree.get_theme_stylebox(&"panel").duplicate() as StyleBox
	panel.content_margin_right = (
		maxf(panel.content_margin_right, 0.0)
		+ maxf(bar.size.x, bar.get_combined_minimum_size().x)
		+ 2
	)
	tree.add_theme_stylebox_override(&"panel", panel)


## Makes the rows in view, for the items listed and the Cancel line, and
## their counts' column as wide as the longest.
static func fit(screen: WgBagScreen, tree: Tree) -> void:
	var root := tree.get_root() if tree.get_root() != null else tree.create_item()
	# Only the rows in view: the reference fills nine buttons.
	var rows := mini(screen._shown.size() + 1, maxi(screen.shown_rows, 1))
	while root.get_child_count() < rows:
		var row := tree.create_item(root)
		if tree.columns > 1:
			row.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
	while root.get_child_count() > rows:
		root.get_child(root.get_child_count() - 1).free()
	if tree.columns > 1:
		tree.set_column_custom_minimum_width(1, ceili(_widest_count(screen, tree)))


## Fills the rows from line `first` of the list; the Cancel line ends it.
static func fill(screen: WgBagScreen, tree: Tree, first: int) -> void:
	for slot in tree.get_root().get_child_count():
		var at := first + slot
		var row := tree.get_root().get_child(slot)
		if at < screen._shown.size():
			row.set_text(0, screen.texts.label(screen.bag.item(screen._shown[at]).name))
			if tree.columns > 1:
				row.set_text(1, screen._count_text(screen._shown[at]))
		else:
			row.set_text(0, screen.texts.label(screen.cancel_line))
			if tree.columns > 1:
				row.set_text(1, "")


## Shows where `rows` rows from line `first` stand among `lines`.
static func show_bar(bar: ScrollBar, lines: int, rows: int, first: int) -> void:
	bar.max_value = lines
	bar.page = rows
	bar.value = first
	bar.visible = lines > rows


## The longest count of the list, each measured once: a pocket holds few
## different ones.
static func _widest_count(screen: WgBagScreen, tree: Tree) -> float:
	var font := tree.get_theme_font(&"font")
	var font_size := tree.get_theme_font_size(&"font_size")
	var widest := float(screen.count_width)
	var measured: Dictionary[String, bool] = {}
	for id in screen._shown:
		var count := screen._count_text(id)
		if measured.has(count):
			continue
		measured[count] = true
		var width := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		widest = maxf(widest, width + 2 * tree.get_theme_constant(&"h_separation"))
	return widest
