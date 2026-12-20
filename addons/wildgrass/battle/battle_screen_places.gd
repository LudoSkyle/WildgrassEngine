## The places on the battle screen (feature 33): one, two or three a side
## (`WgBattle.places()`), each slot `side + 2 × position`; where each
## place's Pokémon, bar and banner go, a double's and a triple's as the
## reference's; the targets' grid, the foes on its top row, the player's
## side on its bottom one, each as they stand. A rotation battle's
## (feature 46) three a side are drawn at the triple's places: its front's
## slot `side` at the middle, its left (slot `side + 2`) and right (`side +
## 4`) at the ends, as its trainer sees them. Each takes the screen.
extends RefCounted

## A rotation battle's front, left and right: the triple's position each is
## drawn at, the player's side's then the foe's.
const RING: Array[Array] = [[1, 0, 2], [1, 2, 0]]


## The slot of `side`'s place `position`, kept to the battle's places.
static func slot(screen: WgBattleScreen, side: int, position: int) -> int:
	return side + 2 * clampi(position, 0, screen.battle.places() - 1)


## Where the Pokémon of `slot` stands.
static func anchor(screen: WgBattleScreen, slot_at: int) -> Vector2:
	var placed: Variant = _at(screen, slot_at, screen.double_anchors, screen.triple_anchors)
	return placed if placed != null else WgBattleScreen.ANCHORS[slot_at % 2]


## Where the bar of `slot` goes; null: the scene's.
static func bar(screen: WgBattleScreen, slot_at: int) -> Variant:
	return _at(screen, slot_at, screen.double_bars, screen.triple_bars)


## Where the banners of `slot` go; null: the scene's.
static func banner(screen: WgBattleScreen, slot_at: int) -> Variant:
	return _at(screen, slot_at, screen.double_banners, screen.triple_banners)


## The places drawn a side: a rotation battle's three, else the battle's.
static func drawn(screen: WgBattleScreen) -> int:
	return 3 if screen.battle.setup.rotation else screen.battle.places()


## The targets' grid: each row as long as the places, two at least.
static func row(screen: WgBattleScreen) -> int:
	return maxi(screen.battle.places(), 2)


## The side of the grid's place `at`.
static func grid_side(screen: WgBattleScreen, at: int) -> int:
	return 1 if at < row(screen) else 0


## The position of the grid's place `at`.
static func grid_position(screen: WgBattleScreen, at: int) -> int:
	return at % row(screen)


## The grid's place of `battler`.
static func grid_place(screen: WgBattleScreen, battler: WgBattler) -> int:
	return (row(screen) if battler.side == 0 else 0) + battler.position


## The targets' labels in the grid's order: a double's four; a triple's six,
## the third place's last in `target_labels`.
static func grid_labels(screen: WgBattleScreen) -> Array[NodePath]:
	var labels := screen.target_labels
	if row(screen) < 3 or labels.size() < 6:
		return labels.slice(0, 4)
	return [labels[0], labels[1], labels[4], labels[2], labels[3], labels[5]] as Array[NodePath]


## The grid's place the cursor goes to from `at` on `event`; -1: none. A
## double's: across, or up and down. A triple's, as the reference's: left
## and right one place on, from a row's end to the other row; up and down
## a row, round.
static func grid_step(screen: WgBattleScreen, at: int, event: InputEvent) -> int:
	var dialogue := screen.dialogue
	var across := dialogue.is_action(event, "left") or dialogue.is_action(event, "right")
	var upright := dialogue.is_action(event, "up") or dialogue.is_action(event, "down")
	var size := row(screen)
	if size < 3:
		if across:
			return at ^ 1
		return at ^ 2 if upright else -1
	if dialogue.is_action(event, "left"):
		return posmod(at - 1, size * 2)
	if dialogue.is_action(event, "right"):
		return posmod(at + 1, size * 2)
	return posmod(at + size, size * 2) if upright else -1


## A double's or a triple's place of `slot` in `doubles` or `triples` (a
## rotation battle's, `RING`); null one against one, or past them.
static func _at(
	screen: WgBattleScreen, slot_at: int, doubles: Array[Vector2], triples: Array[Vector2]
) -> Variant:
	if screen.battle == null:
		return null
	var placed := triples if drawn(screen) == 3 else doubles
	if drawn(screen) < 2 or slot_at >= placed.size():
		return null
	if screen.battle.setup.rotation:
		return placed[slot_at % 2 + 2 * int(RING[slot_at % 2][slot_at / 2])]
	return placed[slot_at]
