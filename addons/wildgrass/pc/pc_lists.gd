## What the bag screen lists in the PC's modes: `deposit`, the bag's items the
## PC may take; `withdraw`, the PC's; `toss_stored`, those of the PC that may
## be thrown away. It holds nothing.
extends RefCounted

const DEPOSIT := &"deposit"
const WITHDRAW := &"withdraw"
const TOSS := &"toss_stored"
const MODES: Array[StringName] = [DEPOSIT, WITHDRAW, TOSS]


## True if the mode `mode` lists what the PC holds.
static func reads_pc(mode: StringName) -> bool:
	return mode == WITHDRAW or mode == TOSS


## The pockets shown, in the bag's order: to store, those the bag shows but
## one that reveals; else those with an item to take out or toss.
static func pockets(mode: StringName, pc: WgPcService, bag: WgBagService) -> Array[StringName]:
	var found: Array[StringName] = []
	for entry: Dictionary in bag.config().pockets:
		var id := StringName(str(entry["id"]))
		if entry.get("registered", false):
			continue
		if (
			not entry.get("reveal", false)
			if mode == DEPOSIT
			else not items(mode, id, pc, bag).is_empty()
		):
			found.append(id)
	return found


## The items of `pocket` listed.
static func items(
	mode: StringName, pocket: StringName, pc: WgPcService, bag: WgBagService
) -> Array[StringName]:
	match mode:
		DEPOSIT:
			return bag.items(pocket)
		TOSS:
			return pc.items(pocket).filter(pc.can_toss)
		_:
			return pc.items(pocket)


## True if an item is listed in one of `shown`, pockets.
static func any(
	mode: StringName, shown: Array[StringName], pc: WgPcService, bag: WgBagService
) -> bool:
	return shown.any(
		func(pocket: StringName) -> bool: return not items(mode, pocket, pc, bag).is_empty()
	)
