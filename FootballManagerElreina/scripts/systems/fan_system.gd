class_name FanSystem
extends Node

## Football Manager: Elreina Edition - Fan System
## Manages fan groups, morale, attendance, and fan incidents

# Signals
signal fan_morale_changed(morale: int, reason: String)
signal fan_incident(incident: Dictionary)
signal attendance_updated(attendance: int, capacity_percent: float)
signal fan_group_created(group: Dictionary)

# Fan Data
var fan_data: Dictionary = {
	"morale": 70,
	"expectations": "medium",
	"groups": [],
	"incidents": [],
	"season_stats": {
		"average_attendance": 0,
		"highest_attendance": 0,
		"lowest_attendance": 0,
		"total_goals_scored": 0
	},
	"security_level": 2,
	"reputation": 50
}

# Fan Group Types
const FAN_GROUP_TYPES = [
	{
		"id": "ultras",
		"name": "Ультрас",
		"aggression": 80,
		"loyalty": 90,
		"influence": 70,
		"description": "Радикальные фанаты, всегда на трибунах"
	},
	{
		"id": "hooligans",
		"name": "Хулиганы",
		"aggression": 95,
		"loyalty": 60,
		"influence": 30,
		"description": "Агрессивные группы, ищут конфликтов"
	},
	{
		"id": "moderates",
		"name": "Умеренные",
		"aggression": 20,
		"loyalty": 70,
		"influence": 50,
		"description": "Обычные болельщики"
	},
	{
		"id": "subscribers",
		"name": "Абонентщики",
		"aggression": 10,
		"loyalty": 85,
		"influence": 60,
		"description": "Постоянные посетители матчей"
	},
	{
		"id": "youth",
		"name": "Молодёжь",
		"aggression": 40,
		"loyalty": 50,
		"influence": 40,
		"description": "Будущее клуба"
	}
]

# Incident Types
const INCIDENT_TYPES = [
	{"id": "fight", "name": "Драка фанатов", "severity_base": 5, "probability": 0.1},
	{"id": "vandalism", "name": "Вандализм", "severity_base": 3, "probability": 0.08},
	{"id": "pitch_invasion", "name": "Выбежание на поле", "severity_base": 7, "probability": 0.03},
	{"id": "threats", "name": "Угрозы игрокам", "severity_base": 6, "probability": 0.05},
	{"id": "base_intrusion", "name": "Проникновение на базу", "severity_base": 8, "probability": 0.02},
	{"id": "riot", "name": "Массовые беспорядки", "severity_base": 10, "probability": 0.01}
]

func _ready() -> void:
	print("[FanSystem] Initialized")

func initialize_fans(club: Dictionary) -> void:
	fan_data = {
		"morale": randi_range(50, 80),
		"expectations": ["low", "medium", "high"][randi() % 3],
		"groups": [],
		"incidents": [],
		"season_stats": {
			"average_attendance": 0,
			"highest_attendance": 0,
			"lowest_attendance": 0,
			"total_goals_scored": 0
		},
		"security_level": 2,
		"reputation": randi_range(40, 70)
	}
	
	# Create fan groups
	for group_type in FAN_GROUP_TYPES:
		if randf() < 0.7:  # 70% chance each group exists
			var group: Dictionary = {
				"id": group_type["id"],
				"name": group_type["name"],
				"size": randi_range(50, 500),
				"aggression": group_type["aggression"],
				"loyalty": group_type["loyalty"],
				"influence": group_type["influence"],
				"active": true,
				"leader": _generate_leader_name(),
				"founded": randi_range(1980, 1997)
			}
			fan_data["groups"].append(group)
			fan_group_created.emit(group)
	
	print("[FanSystem] Fans initialized for %s" % club.get("name", "Unknown"))

func _generate_leader_name() -> String:
	var names = ["Иван", "Петр", "Сергей", "Алексей", "Дмитрий", "Андрей", "Николай", "Владимир"]
	var surnames = ["Петров", "Иванов", "Сидоров", "Козлов", "Смирнов", "Орлов", "Соколов"]
	return "%s %s" % [names[randi() % len(names)], surnames[randi() % len(surnames)]]

func update_morale(change: int, reason: String) -> void:
	fan_data["morale"] = clamp(fan_data["morale"] + change, 0, 100)
	fan_morale_changed.emit(fan_data["morale"], reason)
	
	print("[FanSystem] Morale updated: %+d (%s) -> %d" % [change, reason, fan_data["morale"]])

func calculate_attendance(stadium_capacity: int, team_form: Array, opponent_reputation: int) -> int:
	var base_attendance = stadium_capacity * 0.6
	
	# Form bonus/penalty
	var form_bonus = 0
	for result in team_form.slice(-5):  # Last 5 matches
		if result == "W":
			form_bonus += 5
		elif result == "D":
			form_bonus += 2
		else:
			form_bonus -= 3
	
	# Morale impact
	var morale_factor = fan_data["morale"] / 100.0
	
	# Opponent impact
	var opponent_factor = 1.0 + (opponent_reputation / 200.0)
	
	# Security impact
	var security_factor = 1.0 - ((5 - fan_data["security_level"]) * 0.05)
	
	var attendance = int(base_attendance * morale_factor * opponent_factor * security_factor + form_bonus * 100)
	attendance = clamp(attendance, 0, stadium_capacity)
	
	# Update stats
	fan_data["season_stats"]["average_attendance"] = (
		fan_data["season_stats"]["average_attendance"] + attendance
	) / 2
	
	if attendance > fan_data["season_stats"]["highest_attendance"]:
		fan_data["season_stats"]["highest_attendance"] = attendance
	
	if fan_data["season_stats"]["lowest_attendance"] == 0 or attendance < fan_data["season_stats"]["lowest_attendance"]:
		fan_data["season_stats"]["lowest_attendance"] = attendance
	
	attendance_updated.emit(attendance, float(attendance) / stadium_capacity * 100)
	
	return attendance

func check_incident(match_importance: float, security_level: int, rival_match: bool) -> Dictionary:
	var incident_chance = 0.0
	
	for group in fan_data["groups"]:
		if group["active"]:
			incident_chance += (group["aggression"] / 100.0) * 0.1
	
	# Match importance increases tension
	incident_chance += match_importance * 0.1
	
	# Rival matches are more volatile
	if rival_match:
		incident_chance *= 2.0
	
	# Security reduces chance
	incident_chance -= (security_level / 5.0) * 0.2
	
	if randf() < incident_chance:
		return create_incident(security_level)
	
	return {}

func create_incident(security_level: int) -> Dictionary:
	var possible_incidents = INCIDENT_TYPES.filter(func(i): return i["probability"] > randf() * 0.1)
	
	if len(possible_incidents) == 0:
		possible_incidents = [INCIDENT_TYPES[0]]
	
	var incident_template = possible_incidents[randi() % len(possible_incidents)]
	var severity = clampi(incident_template["severity_base"] - security_level + randi_range(-2, 2), 1, 10)
	
	var incident: Dictionary = {
		"id": Time.get_ticks_usec(),
		"type": incident_template["id"],
		"name": incident_template["name"],
		"severity": severity,
		"date": TimeSystem.get_formatted_date(),
		"resolved": false,
		"casualties": randi_range(0, severity * 2),
		"arrests": randi_range(0, severity),
		"fine": severity * 10000,
		"media_coverage": severity > 5
	}
	
	fan_data["incidents"].append(incident)
	fan_incident.emit(incident)
	
	# Impact on morale and reputation
	update_morale(-severity * 2, "Incident: %s" % incident["name"])
	fan_data["reputation"] = clamp(fan_data["reputation"] - severity * 3, 0, 100)
	
	print("[FanSystem] Incident occurred: %s (severity %d)" % [incident["name"], severity])
	
	return incident

func set_security_level(level: int) -> void:
	fan_data["security_level"] = clamp(level, 1, 5)
	print("[FanSystem] Security level set to %d" % fan_data["security_level"])

func get_security_level() -> int:
	return fan_data["security_level"]

func resolve_incident(incident_id: int, approach: String) -> void:
	for incident in fan_data["incidents"]:
		if incident["id"] == incident_id and not incident["resolved"]:
			incident["resolved"] = true
			
			match approach:
				"negotiation":
					# Lower cost, may not fully resolve
					incident["fine"] = int(incident["fine"] * 0.7)
					update_morale(5, "Incident resolved through negotiation")
				"crackdown":
					# Higher cost, better resolution
					incident["fine"] = int(incident["fine"] * 1.2)
					update_morale(-10, "Harsh response to incident")
					fan_data["reputation"] += 5
				"ignore":
					# No cost, reputation hit
					fan_data["reputation"] -= 10
					update_morale(-5, "Incident ignored")
			
			break

def get_fan_groups() -> Array[Dictionary]:
	return fan_data["groups"].duplicate(true)

func get_fan_data() -> Dictionary:
	return fan_data.duplicate(true)

func restore_fan_data(data: Dictionary) -> void:
	fan_data = data.duplicate(true)

func get_support_level() -> String:
	if fan_data["morale"] >= 80:
		return "excellent"
	elif fan_data["morale"] >= 60:
		return "good"
	elif fan_data["morale"] >= 40:
		return "neutral"
	elif fan_data["morale"] >= 20:
		return "poor"
	else:
		return "terrible"

func calculate_pressure_on_manager(results: Array) -> float:
	var pressure = 0.0
	
	# Recent results weight heavily
	for i in range(len(results)):
		var weight = float(i + 1) / len(results)
		if results[i] == "L":
			pressure += 20 * weight
		elif results[i] == "D":
			pressure += 5 * weight
	
	# Low morale adds pressure
	if fan_data["morale"] < 40:
		pressure += (40 - fan_data["morale"]) * 0.5
	
	# Incidents add pressure
	for incident in fan_data["incidents"].slice(-5):
		if not incident.get("resolved", true):
			pressure += incident["severity"] * 3
	
	return clampf(pressure, 0, 100)

func organize_protest(reason: String, intensity: int) -> void:
	var protest: Dictionary = {
		"id": Time.get_ticks_usec(),
		"type": "protest",
		"reason": reason,
		"intensity": intensity,
		"date": TimeSystem.get_formatted_date(),
		"participants": len(fan_data["groups"]) * randi_range(50, 200),
		"impact": intensity * 2
	}
	
	update_morale(-intensity, "Protest: %s" % reason)
	fan_data["reputation"] -= intensity
	
	print("[FanSystem] Fan protest organized: %s (intensity %d)" % [reason, intensity])

def boost_morale(method: String) -> void:
	var boost_amounts = {
		"team_event": 10,
		"fan_event": 8,
		"public_statement": 5,
		"player_interview": 7,
		"open_training": 6
	}
	
	var boost = boost_amounts.get(method, 5)
	update_morale(boost, "Morale boost: %s" % method)
