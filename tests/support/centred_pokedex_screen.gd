## A Pokédex list placing its view its own way, as a game's may: the
## cursor on the third card, the first cards empty near the top. Counts
## the cards filled.
extends WgPokedexScreen

var filled := 0


func _first_in_view(at: int, _first: int) -> int:
	return -1 if at < 2 else at - 2


func _show_row(card: Control, row: Dictionary) -> void:
	filled += 1
	super._show_row(card, row)
