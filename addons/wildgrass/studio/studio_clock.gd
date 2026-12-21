## Studio's clock as the reference keeps it, on the engine's `daytime`: its
## switch 7 takes the player's clock, else the game's own; its switch 8
## stops the time; its variables 10 (hour), 11 (minute), 13 (day of the
## week), 14 (week), 15 (month) and 16 (day of the month) are written each
## minute, and a script writing 10 or 11 sets the game's own clock; off the
## player's clock, the day of the month is the moon's day. Each
## minute, and as the player arrives on a map, the timed events of the map
## shown that are due turn their local switch on (`trigger_event_in`). The
## Studio layer's; nothing of the engine depends on it.
extends RefCounted

const _Story := preload("res://addons/wildgrass/story/story.gd")

const REAL_TIME := &"switch_7"
const NO_TIME := &"switch_8"
const HOUR := &"variable_10"
const MINUTE := &"variable_11"
const WEEKDAY := &"variable_13"
const WEEK := &"variable_14"
const MONTH := &"variable_15"
const MONTH_DAY := &"variable_16"
## The story values of an event's timed event: when, in `current_time`'s
## minutes, and the letter of the local switch it turns on.
const TIMED_AT := &"timed_at"
const TIMED_LETTER := &"timed_letter"
## The reference's game calendar: weeks of 7 days counted to 0xFFFF, months
## of 28 days, years of 13 months.
const WEEK_DAYS := 7
const WEEKS := 0xFFFF
const MONTH_DAYS := 28
const MONTHS := 13

var _daytime: WeakRef
var _story: WeakRef
var _maps: WeakRef
var _events: WeakRef
var _save: WeakRef
## Set while the clock writes its variables: the story's changes are its own.
var _writing := false
## The game's clock's minute of the day last written; -1: none.
var _minute := -1


func _init(
	daytime: WgDaytimeService,
	story: WgStoryService,
	maps: WgMapsService,
	events: WgEventsService,
	save: WgSaveService = null
) -> void:
	_daytime = weakref(daytime)
	_story = weakref(story)
	_maps = weakref(maps)
	_events = weakref(events)
	daytime.clock_minute_changed.connect(_on_minute)
	daytime.moon_day_source = _moon_day
	story.changed.connect(_on_story_changed)
	if maps != null:
		maps.map_changed.connect(_on_map_changed)
	if save != null:
		_save = weakref(save)
		save.loaded.connect(_on_game_begun)
		save.new_game_started.connect(_on_game_begun)
	_on_game_started()


## Lets go of the daytime, story, maps and save it listens to; the moon's
## day the engine's reckoning again.
func release() -> void:
	var daytime: WgDaytimeService = _daytime.get_ref()
	if daytime != null:
		daytime.clock_minute_changed.disconnect(_on_minute)
		daytime.moon_day_source = Callable()
	var story: WgStoryService = _story.get_ref()
	if story != null:
		story.changed.disconnect(_on_story_changed)
	var maps: WgMapsService = _maps.get_ref()
	if maps != null and maps.map_changed.is_connected(_on_map_changed):
		maps.map_changed.disconnect(_on_map_changed)
	if _save != null and _save.get_ref() != null:
		var save: WgSaveService = _save.get_ref()
		save.loaded.disconnect(_on_game_begun)
		save.new_game_started.disconnect(_on_game_begun)


## Studio's `current_time` of `story`: minutes of the player's clock in its
## time zone with switch 7, else minute + hour × 60 + ((day of the month −
## 1) mod 7) × 1440 + week × 10080 of the game's calendar, as the
## reference counts.
static func current_time(story: WgStoryService) -> int:
	if story.has(REAL_TIME):
		var bias := int(Time.get_time_zone_from_system().get("bias", 0))
		return int(Time.get_unix_time_from_system() / 60.0) + bias
	return (
		int(story.value(MINUTE))
		+ int(story.value(HOUR)) * 60
		+ posmod(int(story.value(MONTH_DAY)) - 1, WEEK_DAYS) * 1440
		+ int(story.value(WEEK)) * 10080
	)


## Writes the player's clock into `story`'s variables now: its minute,
## hour, day of the week (0 for Sunday), day of the month and month.
static func write_real_time(story: WgStoryService) -> void:
	var now := Time.get_datetime_dict_from_system()
	story.set_value(MINUTE, int(now["minute"]))
	story.set_value(HOUR, int(now["hour"]))
	story.set_value(WEEKDAY, int(now["weekday"]))
	story.set_value(MONTH_DAY, int(now["day"]))
	story.set_value(MONTH, int(now["month"]))


## The tone of the hour shown at once (`TJN.force_update_tone`): with
## switch 7, the player's clock read again into the variables; else the
## game's own clock, which variables 10 and 11 already set.
static func force_update_tone(story: WgStoryService, daytime: WgDaytimeService) -> void:
	if story.has(REAL_TIME):
		write_real_time(story)
	daytime.tone_at_once = true


## Today's `{month, day}` as the reference reads it for Deerling's season
## (`date` of `WgPokemonService`): the player's calendar's with switch 7,
## else the game's calendar's (variables 15 and 16, 13 months of 28 days).
func date() -> Dictionary:
	var story: WgStoryService = _story.get_ref()
	if story == null or story.has(REAL_TIME):
		return Time.get_date_dict_from_system()
	return {"month": int(story.value(MONTH)), "day": int(story.value(MONTH_DAY))}


## The day of the moon's cycle, as the reference's off the player's clock:
## its day of the month (variable 16); with the player's clock, -1, the
## engine's reckoning.
func _moon_day() -> int:
	var story: WgStoryService = _story.get_ref()
	return -1 if story == null or story.has(REAL_TIME) else int(story.value(MONTH_DAY))


## A new game or a game loaded: the clock's source and pause from the
## switches, the game's calendar from day 1, the variables written.
func _on_game_started() -> void:
	var story: WgStoryService = _story.get_ref()
	var daytime: WgDaytimeService = _daytime.get_ref()
	daytime.paused = story.has(NO_TIME)
	if story.has(REAL_TIME):
		daytime.source = "real"
		write_real_time(story)
		return
	daytime.source = "game"
	_writing = true
	for value_name: StringName in [WEEKDAY, MONTH_DAY, MONTH]:
		if int(story.value(value_name)) <= 0:
			story.set_value(value_name, 1)
	_writing = false
	_set_clock()


func _on_game_begun(_slot: int) -> void:
	_on_game_started()


func _on_story_changed(value_name: StringName) -> void:
	if _writing:
		return
	var story: WgStoryService = _story.get_ref()
	var daytime: WgDaytimeService = _daytime.get_ref()
	match value_name:
		REAL_TIME:
			daytime.source = "real" if story.has(REAL_TIME) else "game"
			if story.has(REAL_TIME):
				write_real_time(story)
			else:
				_minute = (_daytime.get_ref() as WgDaytimeService).clock_minute
		NO_TIME:
			daytime.paused = story.has(NO_TIME)
		HOUR, MINUTE:
			if not story.has(REAL_TIME):
				_set_clock()


## The game's own clock set to variables 10 and 11.
func _set_clock() -> void:
	var story: WgStoryService = _story.get_ref()
	var daytime: WgDaytimeService = _daytime.get_ref()
	daytime.set_clock(int(story.value(HOUR)) + int(story.value(MINUTE)) / 60.0)
	_minute = (_daytime.get_ref() as WgDaytimeService).clock_minute


## Another minute: its variables, then the timed events due.
func _on_minute(minute: int) -> void:
	var story: WgStoryService = _story.get_ref()
	if story.has(NO_TIME):
		return
	if story.has(REAL_TIME):
		write_real_time(story)
	else:
		if minute < _minute:
			_next_day()
		_minute = minute
		_writing = true
		story.set_value(MINUTE, minute % 60)
		story.set_value(HOUR, minute / 60)
		_writing = false
	_trigger_due()


## The game's calendar a day on, as the reference's.
func _next_day() -> void:
	var story: WgStoryService = _story.get_ref()
	var weekday := int(story.value(WEEKDAY)) + 1
	var week := int(story.value(WEEK))
	if weekday > WEEK_DAYS:
		weekday = 1
		week = week + 1 if week + 1 < WEEKS else 0
	var month_day := int(story.value(MONTH_DAY)) + 1
	var month := int(story.value(MONTH))
	if month_day > MONTH_DAYS:
		month_day = 1
		month = month + 1 if month < MONTHS else 1
	_writing = true
	story.set_value(WEEKDAY, weekday)
	story.set_value(WEEK, week)
	story.set_value(MONTH_DAY, month_day)
	story.set_value(MONTH, month)
	_writing = false


func _on_map_changed(_map: WgMap) -> void:
	_trigger_due()


## The timed events of the map shown that are due: each one's local switch
## turned on, its time forgotten.
func _trigger_due() -> void:
	var story: WgStoryService = _story.get_ref()
	var maps: WgMapsService = _maps.get_ref()
	var events: WgEventsService = _events.get_ref()
	if maps == null or events == null or maps.current == null:
		return
	var now := current_time(story)
	for event in events.events_of(maps.current):
		var place := event.local_place()
		var at := _Story.local_on(maps.current_id, place, TIMED_AT)
		if place.is_empty() or not story.has_value(at) or int(story.value(at)) > now:
			continue
		var letter_name := _Story.local_on(maps.current_id, place, TIMED_LETTER)
		var letter := str(story.value(letter_name))
		story.set_value(at, null)
		story.set_value(letter_name, null)
		story.set_flag(_Story.local_on(maps.current_id, place, StringName(letter)))
