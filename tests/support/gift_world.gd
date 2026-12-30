## A world for the mystery gifts: the battle world's Pokémon and moves, a few
## items, an ability, the game's gifts written by the test, and a source a
## test answers for.
extends "res://tests/support/battle_world.gd"

const Codes := preload("res://addons/wildgrass/mystery_gift/gift_codes.gd")


## A source answering what the test gives it, at once or once told to.
class TestSource:
	extends WgMysteryGiftSource

	signal answered

	var gifts: Variant = []
	## Code -> gift.
	var by_code: Dictionary = {}
	## Waits for `answer()` before answering.
	var is_slow := false
	## What was asked, in order: `list`, a code, `cancel`.
	var asked: Array[String] = []

	func list_gifts() -> Variant:
		asked.append("list")
		if is_slow:
			await answered
		return gifts

	func find_by_code(code: String) -> Variant:
		asked.append(code)
		if is_slow:
			await answered
		return by_code.get(code, {}) if gifts != null else null

	func cancel() -> void:
		asked.append("cancel")

	func answer() -> void:
		answered.emit()


func _init(suite: GdUnitTestSuite) -> void:
	super(suite)
	for id: StringName in [&"potion", &"antidote", &"rare_candy", &"poke_ball", &"master_ball"]:
		item(id)
	item(&"bicycle").consumed = false
	var torrent := WgAbility.new()
	torrent.id = &"torrent"
	abilities.register(torrent)
	var modest := WgNature.new()
	modest.id = &"modest"
	modest.number = 1
	natures.register(modest)
	trainer.name = "Red"
	trainer.id = 1234


func item(id: StringName) -> WgItem:
	var made := WgItem.new()
	made.id = id
	made.pocket = &"medicine"
	items.register(made)
	return made


## The game's gifts are `gifts`, as if its config file held them.
func give(gifts: Array) -> void:
	mystery_gifts.config().gifts = gifts
	mystery_gifts._read_from = null


## A gift `id` of `parts`, over a title and one Potion.
static func gift(id: Variant, parts := {}) -> Dictionary:
	var made := {"giftId": id, "title": "A gift"}
	if not (parts.has("items") or parts.has("creatures") or parts.has("eggs")):
		made["items"] = [{"id": "potion"}]
	made.merge(parts, true)
	return made


## `value` as a JSON file gives it: every number a float.
static func through_json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


## The party filled, then the boxes but for `free` places; they do not grow.
func leave_room(free: int) -> void:
	boxes.config().grows = false
	boxes.config().count = 2
	boxes.config().size = 2
	while party.room() > free:
		party.receive(make(&"plainmon"))


## The warnings logged so far.
func warnings() -> Array:
	return logged.filter(func(line: String) -> bool: return line.begins_with("WARN"))
