class_name PlayerGenerator
extends Node

## Football Manager: Elreina Edition - Player Generator
## Procedural generation of players with pixel portraits, ethnic features, and skills

# Signals
signal player_generated(player: Dictionary)

# Face Components
const FACE_SHAPES = ["oval", "round", "square", "heart", "oblong"]
const HAIR_STYLES = ["short", "medium", "long", "bald", "curly", "mohawk"]
const EYE_COLORS = ["brown", "blue", "green", "hazel", "dark"]
const EYEBROW_SHAPES = ["straight", "arched", "thick", "thin"]
const NOSE_SHAPES = ["small", "medium", "button"]
const MOUTH_SHAPES = ["narrow", "medium", "wide"]

# Positions
const POSITIONS = ["GK", "DEF", "MID", "FWD"]
const POSITION_DETAILS = {
	"GK": ["GK"],
	"DEF": ["LB", "CB", "RB", "LWB", "RWB"],
	"MID": ["CDM", "CM", "CAM", "LM", "RM"],
	"FWD": ["LW", "ST", "RW", "CF"]
}

# Name databases by ethnicity
var name_databases: Dictionary = {
	"nordic": {
		"male": ["Erik", "Lars", "Sven", "Anders", "Bjorn", "Magnus", "Olaf", "Tor", "Henrik", "Nils"],
		"female": ["Astrid", "Ingrid", "Sigrid", "Freya", "Astrid", "Liv", "Saga", "Tyra"],
		"surnames": ["Anderson", "Johansson", "Karlsson", "Nilsson", "Eriksson", "Larsson", "Olsson", "Persson"]
	},
	"western_european": {
		"male": ["James", "John", "Robert", "Michael", "William", "David", "Richard", "Thomas"],
		"female": ["Mary", "Patricia", "Jennifer", "Linda", "Elizabeth", "Barbara", "Susan", "Jessica"],
		"surnames": ["Smith", "Johnson", "Williams", "Brown", "Jones", "Miller", "Davis", "Wilson"]
	},
	"central_european": {
		"male": ["Jan", "Petr", "Martin", "Jakub", "Tomas", "Michal", "David", "Pavel"],
		"female": ["Anna", "Marie", "Eva", "Jana", "Petra", "Pavla", "Lenka", "Katerina"],
		"surnames": ["Novak", "Svoboda", "Dvorak", "Cerny", "Prochazka", "Kucera", "Vesely", "Horak"]
	},
	"southern_european": {
		"male": ["Marco", "Luca", "Alessandro", "Giuseppe", "Antonio", "Francesco", "Andrea", "Matteo"],
		"female": ["Maria", "Giuseppina", "Anna", "Francesca", "Antonia", "Angela", "Lucia", "Giovanna"],
		"surnames": ["Rossi", "Russo", "Ferrari", "Esposito", "Bianchi", "Romano", "Colombo", "Ricci"]
	},
	"eastern_european": {
		"male": ["Alexander", "Dmitry", "Maxim", "Andrey", "Sergey", "Alexey", "Igor", "Vladimir"],
		"female": ["Natasha", "Elena", "Olga", "Tatiana", "Svetlana", "Irina", "Yulia", "Ekaterina"],
		"surnames": ["Ivanov", "Smirnov", "Kuznetsov", "Popov", "Vasiliev", "Petrov", "Sokolov", "Mikhailov"]
	}
}

func _ready() -> void:
	print("[PlayerGenerator] Initialized")

func generate_player(region: Dictionary, team: Dictionary, fixed_seed: int = -1) -> Dictionary:
	if fixed_seed >= 0:
		seed(fixed_seed)
	
	var ethnic_group = region.get("ethnic_group", WorldGenerator.ethnic_groups[0])
	var age = randi_range(17, 36)
	var position = POSITIONS[randi() % len(POSITIONS)]
	var position_detail = _get_position_detail(position)
	
	var player: Dictionary = {
		"id": Time.get_ticks_usec(),
		"first_name": _generate_name(ethnic_group["id"], "male"),
		"last_name": _generate_surname(ethnic_group["id"]),
		"age": age,
		"date_of_birth": _generate_birth_date(age),
		"nationality": ethnic_group["name"],
		"ethnic_group_id": ethnic_group["id"],
		"region_id": region["id"],
		"position": position,
		"position_detail": position_detail,
		"height": _generate_height(position),
		"weight": _generate_weight(position),
		"preferred_foot": ["right", "left"][randi() % 2],
		"skills": _generate_skills(position, region, age),
		"physical": _generate_physical_attributes(),
		"mental": _generate_mental_attributes(),
		"contract": _generate_contract(team, age),
		"portrait_seed": randi(),
		"portrait_data": {},
		"status": "available",
		"injury": null,
		"morale": randi_range(60, 100),
		"form": randi_range(50, 100),
		"fitness": randi_range(80, 100),
		"market_value": 0,
		"history": []
	}
	
	# Generate portrait
	player["portrait_data"] = generate_portrait_data(ethnic_group, player["portrait_seed"])
	
	# Calculate overall and potential
	player["overall"] = _calculate_overall(player["skills"])
	player["potential"] = _calculate_potential(player["overall"], age)
	
	# Calculate market value
	player["market_value"] = _calculate_market_value(player)
	
	player_generated.emit(player)
	return player

func _generate_name(ethnicity: String, gender: String) -> String:
	var names = name_databases.get(ethnicity, name_databases["western_european"])
	var name_list = names.get(gender, names["male"])
	return name_list[randi() % len(name_list)]

func _generate_surname(ethnicity: String) -> String:
	var names = name_databases.get(ethnicity, name_databases["western_european"])
	var surnames = names.get("surnames", [])
	return surnames[randi() % len(surnames)]

func _generate_birth_date(age: int) -> String:
	var birth_year = 1997 - age
	var month = randi_range(1, 12)
	var day = randi_range(1, 28)
	return "%d-%02d-%02d" % [birth_year, month, day]

func _get_position_detail(position: String) -> String:
	var details = POSITION_DETAILS.get(position, [position])
	return details[randi() % len(details)]

func _generate_height(position: String) -> int:
	match position:
		"GK": return randi_range(185, 205)
		"DEF": return randi_range(180, 195)
		"MID": return randi_range(170, 188)
		"FWD": return randi_range(175, 195)
	return 180

func _generate_weight(position: String) -> int:
	match position:
		"GK": return randi_range(75, 95)
		"DEF": return randi_range(70, 90)
		"MID": return randi_range(65, 85)
		"FWD": return randi_range(68, 88)
	return 75

func _generate_skills(position: String, region: Dictionary, age: int) -> Dictionary:
	var base_skill = randi_range(40, 85)
	var style_bonus = region.get("football_style", {}).get("bonuses", {})
	var talent_mult = region.get("talent_multiplier", 1.0)
	
	var skills: Dictionary = {
		"technical": {
			"dribbling": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"ball_control": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"first_touch": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"passing": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"crossing": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"shooting": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"finishing": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"long_shots": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"free_kicks": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"penalties": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"heading": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"tackling": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"marking": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"interceptions": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"sliding_tackle": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"goalkeeping": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"reflexes": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"handling": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"distribution": clampi(int(base_skill + randi_range(-10, 10)), 1, 99),
			"aerial_ability": clampi(int(base_skill + randi_range(-10, 10)), 1, 99)
		},
		"physical": {
			"pace": clampi(int(randi_range(50, 95) * talent_mult), 1, 99),
			"acceleration": clampi(int(randi_range(50, 95) * talent_mult), 1, 99),
			"sprint_speed": clampi(int(randi_range(50, 95) * talent_mult), 1, 99),
			"strength": clampi(int(randi_range(50, 95) * talent_mult), 1, 99),
			"jumping": clampi(int(randi_range(50, 95) * talent_mult), 1, 99),
			"stamina": clampi(int(randi_range(50, 95) * talent_mult), 1, 99),
			"balance": clampi(int(randi_range(50, 95) * talent_mult), 1, 99),
			"agility": clampi(int(randi_range(50, 95) * talent_mult), 1, 99)
		},
		"mental": {
			"vision": clampi(int(randi_range(50, 95)), 1, 99),
			"composure": clampi(int(randi_range(50, 95)), 1, 99),
			"concentration": clampi(int(randi_range(50, 95)), 1, 99),
			"decisions": clampi(int(randi_range(50, 95)), 1, 99),
			"determination": clampi(int(randi_range(50, 95)), 1, 99),
			"flair": clampi(int(randi_range(50, 95)), 1, 99),
			"leadership": clampi(int(randi_range(50, 95)), 1, 99),
			"teamwork": clampi(int(randi_range(50, 95)), 1, 99),
			"work_rate": clampi(int(randi_range(50, 95)), 1, 99),
			"positioning": clampi(int(randi_range(50, 95)), 1, 99),
			"anticipation": clampi(int(randi_range(50, 95)), 1, 99),
			"bravery": clampi(int(randi_range(50, 95)), 1, 99),
			"creativity": clampi(int(randi_range(50, 95)), 1, 99),
			"influence": clampi(int(randi_range(50, 95)), 1, 99)
		}
	}
	
	# Apply position bonuses
	_apply_position_bonuses(skills, position)
	
	# Apply regional football style bonuses
	for stat_category in style_bonus:
		if skills.has(stat_category):
			for stat in skills[stat_category]:
				skills[stat_category][stat] = clampi(
					skills[stat_category][stat] + style_bonus[stat_category], 1, 99
				)
	
	return skills

func _apply_position_bonuses(skills: Dictionary, position: String) -> void:
	match position:
		"GK":
			skills["technical"]["goalkeeping"] += 15
			skills["technical"]["reflexes"] += 15
			skills["technical"]["handling"] += 10
		"DEF":
			skills["technical"]["tackling"] += 10
			skills["technical"]["marking"] += 10
			skills["technical"]["heading"] += 8
		"MID":
			skills["technical"]["passing"] += 10
			skills["technical"]["vision"] += 8
			skills["mental"]["teamwork"] += 8
		"FWD":
			skills["technical"]["finishing"] += 12
			skills["technical"]["shooting"] += 10
			skills["physical"]["pace"] += 8

func _generate_physical_attributes() -> Dictionary:
	return {
		"has_freckles": randf() < 0.2,
		"has_dimples": randf() < 0.15,
		"chin_shape": ["pointed", "round", "square"][randi() % 3],
		"face_texture": randf_range(0.0, 1.0)
	}

func _generate_mental_attributes() -> Dictionary:
	return {
		"personality": ["professional", "ambitious", "relaxed", "perfectionist", "controversial"][randi() % 5],
		"media_handling": randi_range(40, 90),
		"pressure_handling": randi_range(40, 90),
		"adaptability": randi_range(50, 95)
	}

func _generate_contract(team: Dictionary, age: int) -> Dictionary:
	var weekly_wage = randi_range(5000, 100000)
	var contract_length = randi_range(1, 5)
	var release_clause = weekly_wage * 100 * randi_range(5, 20)
	
	return {
		"team_id": team.get("id", 0),
		"team_name": team.get("name", ""),
		"weekly_wage": weekly_wage,
		"contract_until": 1997 + contract_length,
		"release_clause": release_clause,
		"bonus_goals": weekly_wage * 10,
		"bonus_appearances": weekly_wage * 5,
		"bonus_international": weekly_wage * 20
	}

func _calculate_overall(skills: Dictionary) -> int:
	var technical_avg = _average_dict_values(skills["technical"])
	var physical_avg = _average_dict_values(skills["physical"])
	var mental_avg = _average_dict_values(skills["mental"])
	
	return clampi(int((technical_avg + physical_avg + mental_avg) / 3), 1, 99)

func _calculate_potential(overall: int, age: int) -> int:
	var potential_base = overall + randi_range(5, 15)
	var age_factor = max(0, 28 - age) / 11.0  # Peak at 28
	var potential = int(potential_base + (15 * age_factor))
	return clampi(potential, overall, 99)

func _calculate_market_value(player: Dictionary) -> int:
	var base_value = player["overall"] * 10000
	var age_factor = 1.0
	if player["age"] < 25:
		age_factor = 1.5
	elif player["age"] > 30:
		age_factor = 0.7
	
	var potential_factor = player["potential"] / float(player["overall"])
	
	return int(base_value * age_factor * potential_factor * randf_range(0.8, 1.2))

func _average_dict_values(d: Dictionary) -> float:
	var sum = 0
	var count = 0
	for key in d:
		sum += d[key]
		count += 1
	return sum / float(count) if count > 0 else 0

func generate_portrait_data(ethnic_group: Dictionary, seed_val: int) -> Dictionary:
	randomize()
	if seed_val >= 0:
		seed(seed_val)
	
	var skin_tones = ethnic_group.get("skin_tones", ["#FFDAC8"])
	var hair_colors = ethnic_group.get("hair_colors", ["#8B7355"])
	var eye_colors = ethnic_group.get("eye_colors", ["#8B7355"])
	
	return {
		"face_shape": FACE_SHAPES[randi() % len(FACE_SHAPES)],
		"skin_color": skin_tones[randi() % len(skin_tones)],
		"hair_style": HAIR_STYLES[randi() % len(HAIR_STYLES)],
		"hair_color": hair_colors[randi() % len(hair_colors)],
		"eye_color": eye_colors[randi() % len(eye_colors)],
		"eyebrow_shape": EYEBROW_SHAPES[randi() % len(EYEBROW_SHAPES)],
		"nose_shape": NOSE_SHAPES[randi() % len(NOSE_SHAPES)],
		"mouth_shape": MOUTH_SHAPES[randi() % len(MOUTH_SHAPES)],
		"has_facial_hair": randf() < 0.3,
		"freckles_intensity": randf_range(0.0, 0.5) if randf() < 0.2 else 0.0,
		"seed": seed_val
	}

func get_player_by_id(id: int, teams: Array[Dictionary]) -> Dictionary:
	for team in teams:
		var squad = team.get("squad", [])
		for player in squad:
			if player["id"] == id:
				return player.duplicate(true)
	return {}

func get_players_by_position(position: String, teams: Array[Dictionary]) -> Array[Dictionary]:
	var players: Array[Dictionary] = []
	for team in teams:
		var squad = team.get("squad", [])
		for player in squad:
			if player["position"] == position:
				players.append(player.duplicate(true))
	return players

func get_players_by_age_range(min_age: int, max_age: int, teams: Array[Dictionary]) -> Array[Dictionary]:
	var players: Array[Dictionary] = []
	for team in teams:
		var squad = team.get("squad", [])
		for player in squad:
			if player["age"] >= min_age and player["age"] <= max_age:
				players.append(player.duplicate(true))
	return players

func get_players_by_value_range(min_value: int, max_value: int, teams: Array[Dictionary]) -> Array[Dictionary]:
	var players: Array[Dictionary] = []
	for team in teams:
		var squad = team.get("squad", [])
		for player in squad:
			if player["market_value"] >= min_value and player["market_value"] <= max_value:
				players.append(player.duplicate(true))
	return players
