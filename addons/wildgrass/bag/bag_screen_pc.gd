## The bag screen's moves with the PC (`Wildgrass.pc`), in its modes `deposit`
## and `withdraw`: how many of the item under the cursor, no more than the
## other side takes, then moved and said.
extends RefCounted

const _Lists := preload("res://addons/wildgrass/pc/pc_lists.gd")

var _screen: WgBagScreen


func _init(screen: WgBagScreen) -> void:
	_screen = screen


## Moves the item `id`; nothing moves if the other side is full, which is
## said, or if the player cancels.
func move(id: StringName, item: WgItem) -> void:
	var pc := _screen.pc
	var storing := _screen.mode == _Lists.DEPOSIT
	var most := pc.most_deposited(id) if storing else pc.most_withdrawn(id)
	if most <= 0:
		await _screen.dialogue.say(
			_screen.pc_full_text if storing else _screen.bag_full_text,
			{"values": {"item": item.name}}
		)
		return
	var count := 1
	if _screen._count(id) > 1:
		var asked: Variant = await _screen.dialogue.ask_number(
			_screen.deposit_count_text if storing else _screen.withdraw_count_text,
			{"min": 1, "max": most, "default": 1, "values": {"item": item.name_for(2)}}
		)
		if asked == null:
			return
		count = int(asked)
	if pc.deposit(id, count) if storing else pc.withdraw(id, count):
		await _screen.dialogue.say(
			_screen.deposited_text if storing else _screen.withdrawn_text,
			{"values": {"item": item.name_for(count), "count": count}}
		)
