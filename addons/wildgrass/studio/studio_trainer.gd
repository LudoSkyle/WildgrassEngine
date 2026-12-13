## The player as a trainer, as Studio's scripts see it (`$trainer`, feature
## 24): its name, its gender, its badges. The Studio layer's.
extends RefCounted

## Studio's switch on while a girl is played.
const GENDER_SWITCH := &"switch_1"
## The reference's badges: 8 for each of 6 regions, region `r`'s badge `n`
## the engine's `badge_<(r − 1) × 8 + n>`.
const BADGES_A_REGION := 8
const REGIONS := 6

## The name of the one played.
var name: String:
	get:
		var trainer := _trainer()
		return trainer.name if trainer != null else ""
	set(value):
		var trainer := _trainer()
		if trainer != null:
			trainer.name = str(value)

## A girl played (`$trainer.playing_girl`, step 11 of feature 33).
var playing_girl: bool:
	get:
		var trainer := _trainer()
		return trainer != null and trainer.girl

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)


## A girl played (true) or a boy. Written through Studio's gender switch,
## which the trainer holds once Studio is installed, so that what reads the
## switch hears of it.
func define_gender(playing_girl: bool) -> void:
	var events: WgEventsService = _events.get_ref()
	var story: WgStoryService = events.story if events != null else null
	if story != null:
		if playing_girl:
			story.set_flag(GENDER_SWITCH)
		else:
			story.clear_flag(GENDER_SWITCH)
	var trainer := _trainer()
	if trainer != null:
		trainer.girl = playing_girl


func set_gender(playing_girl: bool) -> void:
	define_gender(playing_girl)


## The `trainer` config's badges as the reference counts them: `badge_1` to
## `badge_48`.
static func badge_ids() -> Array[String]:
	var ids: Array[String] = []
	for index in BADGES_A_REGION * REGIONS:
		ids.append("badge_%d" % (index + 1))
	return ids


## Gives region `region`'s badge `number` (1 to 8), or takes it back with
## `value` false. Out of range: logged, nothing changes.
func set_badge(number: int, region := 1, value := true) -> void:
	var trainer := _trainer()
	var id := _badge_id(number, region)
	if trainer == null or id.is_empty():
		return
	if value:
		trainer.give_badge(id)
	else:
		trainer.take_badge(id)


## Whether region `region`'s badge `number` was won; out of range: logged,
## false.
func has_badge(number: int, region := 1) -> bool:
	var trainer := _trainer()
	var id := _badge_id(number, region)
	return trainer != null and not id.is_empty() and trainer.has_badge(id)


func badge_obtained(number: int, region := 1) -> bool:
	return has_badge(number, region)


## The badges won, every region's.
func badge_counter() -> int:
	var trainer := _trainer()
	return trainer.badge_count() if trainer != null else 0


## The engine's id of region `region`'s badge `number`; "" and logged when
## either is out of range.
func _badge_id(number: int, region: int) -> StringName:
	if region >= 1 and region <= REGIONS and number >= 1 and number <= BADGES_A_REGION:
		return StringName("badge_%d" % ((region - 1) * BADGES_A_REGION + number))
	var events: WgEventsService = _events.get_ref()
	if events != null and events.log != null:
		events.log.warn(
			&"studio",
			"no badge %d of region %d: a badge is 1 to 8, a region 1 to 6" % [number, region]
		)
	return &""


func _trainer() -> WgTrainerService:
	var events: WgEventsService = _events.get_ref()
	return events.trainer if events != null else null
