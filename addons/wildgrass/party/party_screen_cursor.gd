## Where the party screen's cursor goes (feature 25): a column down or up
## with the keys, as the reference; with the pointer (feature 44), to the
## place it moves over, every look's, wired through
## `core/screens/pointer.gd`, and a click there confirms it. Holds nothing.
extends RefCounted

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")


## The place a column down from `at` among `count`: two places on, else
## back to the first row, as the reference.
static func below(at: int, count: int) -> int:
	var next := at + 2
	return next if next < count else at % 2


## The place a column up from `at` among `count`: two places back, else the
## last row the party fills in that column, as the reference.
static func above(at: int, count: int) -> int:
	var next := at - 2
	if next < 0:
		next += 6
		while next >= count:
			next -= 2
	return next


## Wires `place`, the screen's place `at`, to the pointer.
static func listen(screen: WgPartyScreen, place: WgPartyPlace, at: int) -> void:
	_Pointer.listen(place, screen.point_at.bind(at), screen.click_on.bind(at))


## The cursor on place `at`, with the cursor's sound; nothing if it is there
## already or the screen is busy (a question asked, a Pokémon used).
static func point_at(screen: WgPartyScreen, at: int) -> void:
	if at == screen.index or not _pointable(screen, at):
		return
	screen._go(at)
	_play(screen, &"cursor")


## A click on place `at`: the cursor there, confirmed as the confirm key
## would, with its sound, or the buzzer alone for a choice refused.
static func click_on(screen: WgPartyScreen, at: int) -> void:
	if not _pointable(screen, at):
		return
	screen._go(at)
	screen._quiet = false
	screen._confirm()
	if not screen._quiet:
		_play(screen, &"confirm")


static func _pointable(screen: WgPartyScreen, at: int) -> bool:
	return not screen._busy and not screen.is_closed() and at >= 0 and at < screen._places.size()


static func _play(screen: WgPartyScreen, role: StringName) -> void:
	if screen.audio != null:
		screen.audio.play(role)
