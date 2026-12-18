## The Pokémon marked together on the PC's box screen (`WgBoxesScreen`):
## laid down at once, their summary, released. The screen marks them; this
## moves them.
extends RefCounted

const _PARTY := WgBoxesScreen.Zone.PARTY

var _screen: WgBoxesScreen


func _init(screen: WgBoxesScreen) -> void:
	_screen = screen


## Lays the Pokémon picked down from the cursor into free places of its
## zone, the places they leave free too, in order of their places (boxes,
## then the party or the battle boxes): in a box or a battle box, from the
## place under the cursor on, wrapping; in the party, after the last.
## Refused, the buzzer, the move going on, if the places lack; said, if the
## party would be left empty or lose its last able Pokémon.
func lay_down() -> void:
	var party := _screen.party
	var moves := _screen._moves
	var picked := _screen._selection.duplicate()
	picked.sort()
	var lifted: Array[WgPokemon] = []
	for place: Vector3i in picked:
		lifted.append(moves.at(place))
	var after := party.all()
	for place: Vector3i in picked:
		if place.x == _PARTY:
			after.erase(moves.at(place))
	var slots: Array[int] = []
	if _screen.zone == _PARTY:
		after.append_array(lifted)
		if after.size() > party.config().size:
			_screen._buzz()
			return
	else:
		slots = _free_slots()
		if slots.size() < lifted.size():
			_screen._buzz()
			return
	if not moves.keeps_healthy(after):
		await _screen.dialogue.say(_screen.keep_healthy_text)
		return
	_screen._reset()
	for taken in picked.size():
		var place: Vector3i = picked[taken]
		if place.x == _PARTY:
			party.remove(party.all().find(lifted[taken]))
		else:
			moves.take(place)
	for laid in lifted.size():
		if _screen.zone == _PARTY:
			party.put(party.size(), lifted[laid])
		else:
			moves.put(_screen._place(_screen.zone, slots[laid]), lifted[laid])
	_screen._fill()


## The summary of the first Pokémon marked, the marked to browse.
func summary() -> void:
	var picked := _screen._selection.duplicate()
	picked.sort()
	var list: Array[WgPokemon] = []
	for place: Vector3i in picked:
		list.append(_screen._moves.at(place))
	var opened := _screen.screens.open(&"summary", {"pokemon": list[0], "list": list})
	if opened != null and not opened.is_closed():
		await opened.closed


## Releases the Pokémon marked, all in boxes or battle boxes, asked first.
func release() -> void:
	var count := _screen._selection.size()
	if not await _screen._agree(_screen.release_count_text, {"count": count}):
		return
	var picked := _screen._selection.duplicate()
	_screen._reset()
	for place: Vector3i in picked:
		_screen._moves.take(place)
	_screen._fill()


## The places of the box or the battle box under the cursor free from it
## on, wrapping: empty, or left by a Pokémon picked.
func _free_slots() -> Array[int]:
	var slots: Array[int] = []
	var zone := _screen.zone
	var count := _screen._slots_in(zone)
	for step_on in count:
		var place := _screen._place(zone, (_screen.index + step_on) % count)
		if _screen._moves.at(place) == null or place in _screen._selection:
			slots.append(place.z)
	return slots
