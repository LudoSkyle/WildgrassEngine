## The cursor's steps on the PC's box screen (`WgBoxesScreen`): in the box
## and past its edges, on its name, in the party or the battle box. Each
## takes the screen; it holds nothing.
extends RefCounted


static func up(screen: WgBoxesScreen) -> void:
	match screen.zone:
		WgBoxesScreen.Zone.BOX:
			if screen.index < screen.columns:
				screen._name_column = screen.index
				screen.zone = WgBoxesScreen.Zone.NAME
			else:
				screen.index -= screen.columns
		WgBoxesScreen.Zone.NAME:
			screen.zone = WgBoxesScreen.Zone.BOX
			screen.index = screen._name_column + (_rows(screen) - 1) * screen.columns
		_:
			screen.index = wrapi(screen.index - 2, 0, screen._side_size())


static func down(screen: WgBoxesScreen) -> void:
	match screen.zone:
		WgBoxesScreen.Zone.BOX:
			var below := screen.index + screen.columns
			screen.index = below if below < screen.boxes.size() else screen.index % screen.columns
		WgBoxesScreen.Zone.NAME:
			screen.zone = WgBoxesScreen.Zone.BOX
			screen.index = screen._name_column
		_:
			screen.index = wrapi(screen.index + 2, 0, screen._side_size())


static func left(screen: WgBoxesScreen) -> void:
	match screen.zone:
		WgBoxesScreen.Zone.BOX:
			if screen.index % screen.columns == 0:
				screen._row_end = screen.index + screen.columns - 1
				screen.zone = screen._side()
				screen.index = mini(
					_party_row(screen, screen.index) * 2 + 1, screen._side_size() - 1
				)
			else:
				screen.index -= 1
		WgBoxesScreen.Zone.NAME:
			screen._show_box(screen.box - 1)
		_:
			if screen.index % 2 == 0:
				screen.zone = WgBoxesScreen.Zone.BOX
				screen.index = screen._row_end
			else:
				screen.index -= 1


static func right(screen: WgBoxesScreen) -> void:
	match screen.zone:
		WgBoxesScreen.Zone.BOX:
			if screen.index % screen.columns == screen.columns - 1:
				screen._row_end = screen.index
				screen.zone = screen._side()
				screen.index = _party_row(screen, screen.index) * 2
			else:
				screen.index += 1
		WgBoxesScreen.Zone.NAME:
			screen._show_box(screen.box + 1)
		_:
			if screen.index % 2 == 1 or screen.index + 1 >= screen._side_size():
				screen.zone = WgBoxesScreen.Zone.BOX
				screen.index = screen._row_end - (screen.columns - 1)
			else:
				screen.index += 1


static func _rows(screen: WgBoxesScreen) -> int:
	return ceili(float(screen.boxes.size()) / screen.columns)


## The party's row facing the box's place `slot`: its row's middle over
## the party's rows, as the reference's; a battle box's the same.
static func _party_row(screen: WgBoxesScreen, slot: int) -> int:
	var party_rows := ceili(screen._side_size() / 2.0)
	return floori((slot / screen.columns + 0.5) * party_rows / _rows(screen))
