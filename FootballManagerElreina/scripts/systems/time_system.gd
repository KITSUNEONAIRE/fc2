class_name TimeSystem
extends Node

## Football Manager: Elreina Edition - Time System
## Manages game time, seasons, weeks, and date progression

# Signals
signal week_started(week: int)
signal week_ended(week: int)
signal season_started(season: int)
signal season_ended(season: int)
signal month_changed(month: int, year: int)
signal day_changed(day: int, month: int, year: int)

# Constants
const WEEKS_IN_SEASON = 38
const DAYS_IN_WEEK = 7
const MONTHS: Array[String] = [
	"Январь", "Февраль", "Март", "Апрель", "Май", "Июнь",
	"Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь"
]
const DAYS_IN_MONTH: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

# Time Variables
var current_date: Dictionary = {
	"day": 1,
	"month": 8,  # August (0-indexed)
	"year": 1997,
	"weekday": 0  # 0 = Monday
}

var current_week: int = 1
var current_season: int = 1
var season_start_year: int = 1997
var is_season_active: bool = false
var time_speed: float = 1.0  # 1.0 = normal, 2.0 = x2, 5.0 = x5
var is_paused: bool = true

# Season Schedule
var season_schedule: Array[Dictionary] = []
var transfer_windows: Array[Dictionary] = []

func _ready() -> void:
	print("[TimeSystem] Initialized")
	_initialize_transfer_windows()

func _initialize_transfer_windows() -> void:
	transfer_windows = [
		{
			"id": "summer",
			"name": "Летнее трансферное окно",
			"start_month": 6,  # July
			"start_day": 1,
			"end_month": 8,  # August
			"end_day": 31,
			"is_open": false
		},
		{
			"id": "winter",
			"name": "Зимнее трансферное окно",
			"start_month": 0,  # January
			"start_day": 1,
			"end_month": 1,  # February
			"end_day": 31,
			"is_open": false
		}
	]

func start_new_season(start_year: int) -> void:
	season_start_year = start_year
	current_date = {
		"day": 1,
		"month": 7,  # August (0-indexed)
		"year": start_year,
		"weekday": 4  # Friday
	}
	current_week = 1
	current_season = 1
	is_season_active = true
	is_paused = true
	
	_generate_season_schedule()
	_update_transfer_windows()
	
	season_started.emit(current_season)
	print("[TimeSystem] New season started: %d" % current_season)

func _generate_season_schedule() -> void:
	season_schedule.clear()
	
	for week in range(1, WEEKS_IN_SEASON + 1):
		var week_start = _get_date_for_week(week)
		var week_end = {
			"day": week_start.day + 6,
			"month": week_start.month,
			"year": week_start.year
		}
		_normalize_date(week_end)
		
		season_schedule.append({
			"week": week,
			"start_date": week_start,
			"end_date": week_end,
			"matches_played": 0,
			"completed": false
		})

func _get_date_for_week(week: int) -> Dictionary:
	var days_from_start = (week - 1) * 7
	var date = {
		"day": current_date.day + days_from_start,
		"month": current_date.month,
		"year": current_date.year
	}
	_normalize_date(date)
	return date

func _normalize_date(date: Dictionary) -> void:
	while date["day"] > DAYS_IN_MONTH[date["month"]]:
		date["day"] -= DAYS_IN_MONTH[date["month"]]
		date["month"] += 1
		
		if date["month"] >= 12:
			date["month"] = 0
			date["year"] += 1
	
	# Handle leap years for February
	if date["month"] == 1 and date["day"] > 28:
		if _is_leap_year(date["year"]) and date["day"] <= 29:
			pass
		else:
			date["day"] -= 28
			date["month"] = 2

func _is_leap_year(year: int) -> bool:
	return (year % 4 == 0 and year % 100 != 0) or (year % 400 == 0)

func advance_week() -> void:
	if not is_season_active:
		return
	
	var old_week = current_week
	
	current_week += 1
	current_date["day"] += 7
	_normalize_date(current_date)
	
	_update_transfer_windows()
	
	if current_week > WEEKS_IN_SEASON:
		end_season()
	else:
		week_ended.emit(old_week)
		week_started.emit(current_week)
	
	print("[TimeSystem] Week advanced to %d (%s)" % [current_week, get_formatted_date()])

func end_season() -> void:
	is_season_active = false
	season_ended.emit(current_season)
	
	print("[TimeSystem] Season %d ended" % current_season)
	
	# Start new season after break
	await get_tree().create_timer(2.0).timeout
	start_new_season(season_start_year + 1)

func skip_weeks(num_weeks: int) -> void:
	for i in range(num_weeks):
		if not is_season_active:
			break
		advance_week()

func set_time_speed(speed: float) -> void:
	time_speed = clampf(speed, 0.0, 5.0)
	print("[TimeSystem] Time speed set to x%s" % str(time_speed))

func toggle_pause() -> void:
	is_paused = !is_paused
	print("[TimeSystem] Game %s" % ("paused" if is_paused else "resumed"))

func _update_transfer_windows() -> void:
	for window in transfer_windows:
		var is_window_open = (
			(current_date["month"] > window["start_month"] or 
			 (current_date["month"] == window["start_month"] and current_date["day"] >= window["start_day"]))
			and
			(current_date["month"] < window["end_month"] or 
			 (current_date["month"] == window["end_month"] and current_date["day"] <= window["end_day"]))
		)
		window["is_open"] = is_window_open

func is_transfer_window_open() -> bool:
	for window in transfer_windows:
		if window["is_open"]:
			return true
	return false

func get_current_transfer_window() -> Dictionary:
	for window in transfer_windows:
		if window["is_open"]:
			return window
	return {}

func get_formatted_date() -> String:
	return "%d %s %d" % [current_date["day"], MONTHS[current_date["month"]], current_date["year"]]

func get_formatted_week() -> String:
	return "Неделя %d/%d" % [current_week, WEEKS_IN_SEASON]

func get_season_info() -> String:
	return "Сезон %d (%d-%d)" % [current_season, season_start_year, season_start_year + 1]

func get_days_until_end_of_season() -> int:
	var total_days = WEEKS_IN_SEASON * DAYS_IN_WEEK
	var elapsed_days = (current_week - 1) * DAYS_IN_WEEK
	return total_days - elapsed_days

func get_percentage_of_season_complete() -> float:
	return (float(current_week - 1) / float(WEEKS_IN_SEASON)) * 100.0

func get_current_weekday() -> String:
	var weekdays = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
	return weekdays[current_date["weekday"]]

func get_current_month_name() -> String:
	return MONTHS[current_date["month"]]

func is_match_day() -> bool:
	return current_date["weekday"] == 5  # Saturday

func is_training_day() -> bool:
	return current_date["weekday"] in [0, 1, 2, 3]  # Mon-Thu

func get_time_data() -> Dictionary:
	return {
		"current_date": current_date.duplicate(),
		"formatted_date": get_formatted_date(),
		"formatted_week": get_formatted_week(),
		"season_info": get_season_info(),
		"current_week": current_week,
		"current_season": current_season,
		"weeks_in_season": WEEKS_IN_SEASON,
		"is_season_active": is_season_active,
		"time_speed": time_speed,
		"is_paused": is_paused,
		"transfer_windows": transfer_windows.duplicate(true)
	}

func restore_time_data(data: Dictionary) -> void:
	if data.has("current_date"):
		current_date = data["current_date"].duplicate()
	if data.has("current_week"):
		current_week = data["current_week"]
	if data.has("current_season"):
		current_season = data["current_season"]
	if data.has("season_start_year"):
		season_start_year = data["season_start_year"]
	if data.has("is_season_active"):
		is_season_active = data["is_season_active"]
	if data.has("time_speed"):
		time_speed = data["time_speed"]
	if data.has("is_paused"):
		is_paused = data["is_paused"]
	
	_generate_season_schedule()
	_update_transfer_windows()

func get_date_difference(date1: Dictionary, date2: Dictionary) -> int:
	# Returns difference in days
	var days1 = date1["year"] * 365 + date1["month"] * 30 + date1["day"]
	var days2 = date2["year"] * 365 + date2["month"] * 30 + date2["day"]
	return abs(days2 - days1)

func add_days(num_days: int) -> void:
	current_date["day"] += num_days
	_normalize_date(current_date)
	_update_transfer_windows()

func get_week_number_for_date(date: Dictionary) -> int:
	var days_from_season_start = get_date_difference(
		{"day": 1, "month": 7, "year": season_start_year},
		date
	)
	return max(1, min(WEEKS_IN_SEASON, (days_from_season_start / DAYS_IN_WEEK) + 1))

func is_date_in_range(check_date: Dictionary, start_date: Dictionary, end_date: Dictionary) -> bool:
	return get_date_difference(check_date, start_date) <= get_date_difference(end_date, start_date)
