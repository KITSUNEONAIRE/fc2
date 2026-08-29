class_name MedicalSystem
extends Node

## Football Manager: Elreina Edition - Medical System
## Manages player injuries, medical staff, treatment, and rehabilitation

# Signals
signal player_injured(player_id: int, injury: Dictionary)
signal player_recovered(player_id: int)
signal treatment_completed(player_id: int, success: bool)
signal medical_report_generated(report: Dictionary)

# Injury Types
const INJURY_TYPES = {
	"muscle": [
		{"id": "hamstring_strain", "name": "Растяжение подколенного сухожилия", "severity_range": [2, 6], "recovery_weeks": [1, 4]},
		{"id": "calf_strain", "name": "Растяжение икроножной мышцы", "severity_range": [2, 5], "recovery_weeks": [1, 3]},
		{"id": "quadriceps_strain", "name": "Растяжение квадрицепса", "severity_range": [3, 7], "recovery_weeks": [2, 5]},
		{"id": "groin_pull", "name": "Растяжение паха", "severity_range": [2, 6], "recovery_weeks": [1, 4]},
		{"id": "muscle_spasm", "name": "Мышечный спазм", "severity_range": [1, 3], "recovery_weeks": [0, 1]}
	],
	"joint": [
		{"id": "ankle_sprain", "name": "Растяжение связок голеностопа", "severity_range": [3, 8], "recovery_weeks": [2, 6]},
		{"id": "knee_sprain", "name": "Растяжение связок колена", "severity_range": [4, 9], "recovery_weeks": [3, 8]},
		{"id": "acl_injury", "name": "Повреждение крестообразной связки", "severity_range": [8, 10], "recovery_weeks": [20, 40]},
		{"id": "mcl_injury", "name": "Повреждение коллатеральной связки", "severity_range": [4, 7], "recovery_weeks": [3, 6]},
		{"id": "shoulder_dislocation", "name": "Вывих плеча", "severity_range": [5, 8], "recovery_weeks": [4, 8]}
	],
	"bone": [
		{"id": "broken_foot", "name": "Перелом стопы", "severity_range": [6, 9], "recovery_weeks": [6, 12]},
		{"id": "broken_leg", "name": "Перелом ноги", "severity_range": [7, 10], "recovery_weeks": [8, 16]},
		{"id": "broken_arm", "name": "Перелом руки", "severity_range": [5, 8], "recovery_weeks": [4, 8]},
		{"id": "stress_fracture", "name": "Стресс-перелом", "severity_range": [4, 7], "recovery_weeks": [4, 8]},
		{"id": "rib_fracture", "name": "Перелом ребра", "severity_range": [5, 8], "recovery_weeks": [4, 6]}
	],
	"head": [
		{"id": "concussion", "name": "Сотрясение мозга", "severity_range": [4, 8], "recovery_weeks": [2, 6]},
		{"id": "head_cut", "name": "Рассечение головы", "severity_range": [1, 3], "recovery_weeks": [0, 2]},
		{"id": "facial_fracture", "name": "Перелом лица", "severity_range": [5, 8], "recovery_weeks": [4, 8]}
	],
	"chronic": [
		{"id": "tendinitis", "name": "Тендинит", "severity_range": [3, 6], "recovery_weeks": [2, 6]},
		{"id": "bursitis", "name": "Бурсит", "severity_range": [3, 5], "recovery_weeks": [2, 4]},
		{"id": "arthritis", "name": "Артрит", "severity_range": [4, 8], "recovery_weeks": [4, 12]},
		{"id": "chronic_knee", "name": "Хроническая проблема колена", "severity_range": [5, 9], "recovery_weeks": [6, 16]}
	]
}

# Treatment Methods
const TREATMENT_METHODS = {
	"natural": {"name": "Естественное восстановление", "cost": 0, "speed_multiplier": 1.0, "success_rate": 0.85},
	"physiotherapy": {"name": "Физиотерапия", "cost": 500, "speed_multiplier": 1.5, "success_rate": 0.92},
	"surgery": {"name": "Хирургия", "cost": 10000, "speed_multiplier": 0.8, "success_rate": 0.95},
	"rehabilitation": {"name": "Реабилитация", "cost": 2000, "speed_multiplier": 1.3, "success_rate": 0.90},
	"stem_cell": {"name": "Стволовые клетки", "cost": 50000, "speed_multiplier": 1.8, "success_rate": 0.88}
}

# Medical Staff Roles
const MEDICAL_STAFF_ROLES = [
	{"id": "chief_doctor", "name": "Главный врач", "skill_required": 75, "salary_range": [3000, 8000]},
	{"id": "physiotherapist", "name": "Физиотерапевт", "skill_required": 60, "salary_range": [2000, 5000]},
	{"id": "surgeon", "name": "Хирург", "skill_required": 85, "salary_range": [5000, 15000]},
	{"id": "sports_scientist", "name": "Спортивный учёный", "skill_required": 70, "salary_range": [2500, 6000]},
	{"id": "psychologist", "name": "Психолог", "skill_required": 65, "salary_range": [2000, 5000]}
]

# Medical Data
var medical_data: Dictionary = {
	"injuries": [],
	"medical_history": {},
	"staff": [],
	"facility_quality": 70,
	"equipment_quality": 70,
	"weekly_budget": 10000,
	"total_medical_costs": 0
}

func _ready() -> void:
	print("[MedicalSystem] Initialized")

func initialize_medical(club: Dictionary) -> void:
	medical_data = {
		"injuries": [],
		"medical_history": {},
		"staff": _generate_initial_staff(),
		"facility_quality": club.get("training_facilities", 70),
		"equipment_quality": randi_range(60, 90),
		"weekly_budget": 10000,
		"total_medical_costs": 0
	}
	
	print("[MedicalSystem] Medical initialized for %s" % club.get("name", "Unknown"))

func _generate_initial_staff() -> Array[Dictionary]:
	var staff: Array[Dictionary] = []
	
	# Always have a chief doctor
	staff.append({
		"id": Time.get_ticks_usec(),
		"role": "chief_doctor",
		"name": "Д-р " + ["Иванов", "Петров", "Сидоров", "Кузнецов"][randi() % 4],
		"skill": randi_range(70, 90),
		"salary": randi_range(3000, 8000),
		"specialization": ["general", "orthopedics", "sports"][randi() % 3]
	})
	
	# Add some physiotherapists
	for i in range(randi_range(1, 3)):
		staff.append({
			"id": Time.get_ticks_usec(),
			"role": "physiotherapist",
			"name": ["Алексей", "Михаил", "Сергей", "Дмитрий"][randi() % 4] + " " + ["Смирнов", "Орлов", "Соколов"][randi() % 3],
			"skill": randi_range(60, 80),
			"salary": randi_range(2000, 5000),
			"specialization": "recovery"
		})
	
	return staff

func generate_injury(player: Dictionary, intensity: String = "medium") -> Dictionary:
	var severity_modifier = {"light": 0.7, "medium": 1.0, "heavy": 1.3}.get(intensity, 1.0)
	
	# Select injury category based on position
	var position = player.get("position", "MID")
	var categories = ["muscle", "joint", "bone", "head", "chronic"]
	
	# GK more likely to get joint/head injuries
	if position == "GK":
		categories = ["joint", "head", "muscle", "bone"]
	
	var category = categories[randi() % min(2, len(categories))]  # More common injuries first
	var injury_templates = INJURY_TYPES.get(category, INJURY_TYPES["muscle"])
	var template = injury_templates[randi() % len(injury_templates)]
	
	var severity = clampi(
		int((template["severity_range"][0] + randi_range(0, template["severity_range"][1] - template["severity_range"][0])) * severity_modifier),
		1, 10
	)
	
	var recovery_weeks = randi_range(
		template["recovery_weeks"][0],
		template["recovery_weeks"][1]
	)
	
	# Apply facility and staff bonuses
	var staff_bonus = _get_medical_staff_bonus()
	recovery_weeks = max(1, int(recovery_weeks * (1 - staff_bonus)))
	
	var injury: Dictionary = {
		"id": Time.get_ticks_usec(),
		"player_id": player["id"],
		"player_name": "%s %s" % [player.get("first_name", ""), player.get("last_name", "")],
		"type": category,
		"injury_id": template["id"],
		"name": template["name"],
		"severity": severity,
		"weeks_out": recovery_weeks,
		"weeks_remaining": recovery_weeks,
		"date_acquired": TimeSystem.get_formatted_date(),
		"expected_return": "",
		"treatment": "natural",
		"status": "recovering",
		"progress": 0
	}
	
	injury["expected_return"] = _calculate_return_date(recovery_weeks)
	
	medical_data["injuries"].append(injury)
	
	# Update player status
	player["status"] = "injured"
	player["injury"] = injury
	
	if not medical_data["medical_history"].has(player["id"]):
		medical_data["medical_history"][player["id"]] = []
	medical_data["medical_history"][player["id"]].append(injury.duplicate())
	
	player_injured.emit(player["id"], injury)
	
	print("[MedicalSystem] Player injured: %s - %s (%d weeks)" % [
		injury["player_name"], injury["name"], injury["weeks_out"]
	])
	
	return injury

func _calculate_return_date(weeks: int) -> String:
	# Simplified date calculation
	var current = TimeSystem.current_date.duplicate()
	current["day"] += weeks * 7
	
	while current["day"] > 28:
		current["day"] -= 28
		current["month"] += 1
		if current["month"] >= 12:
			current["month"] = 0
			current["year"] += 1
	
	return "%d %s %d" % [current["day"], TimeSystem.MONTHS[current["month"]], current["year"]]

func _get_medical_staff_bonus() -> float:
	var bonus = 0.0
	
	for staff_member in medical_data["staff"]:
		if staff_member["role"] == "chief_doctor":
			bonus += (staff_member["skill"] - 70) / 100.0
		elif staff_member["role"] == "physiotherapist":
			bonus += (staff_member["skill"] - 60) / 150.0
	
	return clampf(bonus, 0, 0.3)

func process_weekly_medical() -> void:
	var weekly_cost = 0
	
	# Process injuries
	for injury in medical_data["injuries"]:
		if injury["status"] == "recovering":
			injury["weeks_remaining"] -= 1
			
			# Apply treatment speed multiplier
			var treatment = TREATMENT_METHODS.get(injury.get("treatment", "natural"), TREATMENT_METHODS["natural"])
			weekly_cost += treatment["cost"]
			
			# Check recovery
			if injury["weeks_remaining"] <= 0:
				injury["status"] = "recovered"
				_player_recover(injury)
	
	# Staff salaries
	for staff_member in medical_data["staff"]:
		weekly_cost += staff_member["salary"]
	
	medical_data["total_medical_costs"] += weekly_cost
	medical_data["weekly_budget"] -= weekly_cost
	
	print("[MedicalSystem] Weekly medical processed, cost: £%d" % weekly_cost)

func _player_recover(injury: Dictionary) -> void:
	# Find player and update status
	var teams = WorldGenerator.get_all_teams()
	for team in teams:
		var squad = team.get("squad", [])
		for player in squad:
			if player["id"] == injury["player_id"]:
				player["status"] = "available"
				player["injury"] = null
				player["fitness"] = clamp(player.get("fitness", 80) - 10, 50, 100)
				break
	
	player_recovered.emit(injury["player_id"])
	print("[MedicalSystem] Player recovered: %s" % injury["player_name"])

func apply_treatment(injury_id: int, treatment_type: String) -> bool:
	var injury = _get_injury_by_id(injury_id)
	if not injury or injury["status"] != "recovering":
		return false
	
	var treatment = TREATMENT_METHODS.get(treatment_type)
	if not treatment:
		return false
	
	injury["treatment"] = treatment_type
	injury["weeks_remaining"] = max(1, int(injury["weeks_remaining"] / treatment["speed_multiplier"]))
	injury["expected_return"] = _calculate_return_date(injury["weeks_remaining"])
	
	treatment_completed.emit(injury["player_id"], true)
	
	print("[MedicalSystem] Treatment applied: %s to %s" % [treatment["name"], injury["player_name"]])
	return true

func _get_injury_by_id(id: int) -> Dictionary:
	for injury in medical_data["injuries"]:
		if injury["id"] == id:
			return injury.duplicate(true)
	return {}

func hire_medical_staff(role: String, name: String, skill: int, salary: int) -> bool:
	var staff_member: Dictionary = {
		"id": Time.get_ticks_usec(),
		"role": role,
		"name": name,
		"skill": skill,
		"salary": salary,
		"specialization": "general"
	}
	
	medical_data["staff"].append(staff_member)
	print("[MedicalSystem] Staff hired: %s as %s" % [name, role])
	return true

def fire_medical_staff(staff_id: int) -> bool:
	for i in range(len(medical_data["staff"])):
		if medical_data["staff"][i]["id"] == staff_id:
			medical_data["staff"].remove_at(i)
			print("[MedicalSystem] Staff fired: ID %d" % staff_id)
			return true
	return false

func get_injury_risk(player: Dictionary, training_intensity: String) -> float:
	var base_risk = 0.05
	
	# Age factor
	if player.get("age", 25) > 30:
		base_risk += 0.02
	
	# Fitness factor
	var fitness = player.get("fitness", 100)
	if fitness < 70:
		base_risk += (70 - fitness) / 100.0
	
	# Intensity factor
	var intensity_multipliers = {"light": 0.5, "medium": 1.0, "heavy": 1.5}
	base_risk *= intensity_multipliers.get(training_intensity, 1.0)
	
	# Previous injury history
	var history = medical_data["medical_history"].get(player["id"], [])
	if len(history) > 0:
		base_risk += len(history) * 0.01
	
	# Facility quality reduces risk
	base_risk *= (100 - medical_data["facility_quality"]) / 100.0
	
	return clampf(base_risk, 0, 0.5)

func get_medical_report() -> Dictionary:
	var active_injuries = medical_data["injuries"].filter(func(i): return i["status"] == "recovering")
	
	return {
		"active_injuries": len(active_injuries),
		"total_injuries_season": len(medical_data["injuries"]),
		"total_costs": medical_data["total_medical_costs"],
		"staff_count": len(medical_data["staff"]),
		"facility_quality": medical_data["facility_quality"],
		"equipment_quality": medical_data["equipment_quality"],
		"weekly_budget": medical_data["weekly_budget"],
		"injuries_list": active_injuries,
		"staff_list": medical_data["staff"]
	}

func get_medical_data() -> Dictionary:
	return medical_data.duplicate(true)

func restore_medical_data(data: Dictionary) -> void:
	medical_data = data.duplicate(true)

func get_available_treatments() -> Array[Dictionary]:
	var treatments: Array[Dictionary] = []
	for key in TREATMENT_METHODS:
		var method = TREATMENT_METHODS[key]
		treatments.append({
			"id": key,
			"name": method["name"],
			"cost": method["cost"],
			"speed_multiplier": method["speed_multiplier"],
			"success_rate": method["success_rate"]
		})
	return treatments

func get_injury_statistics() -> Dictionary:
	var stats = {
		"total_injuries": 0,
		"by_type": {},
		"by_severity": {"minor": 0, "moderate": 0, "severe": 0},
		"average_recovery_time": 0,
		"total_days_lost": 0
	}
	
	for injury in medical_data["injuries"]:
		stats["total_injuries"] += 1
		
		var type_key = injury.get("type", "unknown")
		if not stats["by_type"].has(type_key):
			stats["by_type"][type_key] = 0
		stats["by_type"][type_key] += 1
		
		var severity = injury.get("severity", 5)
		if severity <= 3:
			stats["by_severity"]["minor"] += 1
		elif severity <= 6:
			stats["by_severity"]["moderate"] += 1
		else:
			stats["by_severity"]["severe"] += 1
		
		stats["total_days_lost"] += injury.get("weeks_out", 0) * 7
	
	if stats["total_injuries"] > 0:
		stats["average_recovery_time"] = stats["total_days_lost"] / stats["total_injuries"]
	
	return stats
