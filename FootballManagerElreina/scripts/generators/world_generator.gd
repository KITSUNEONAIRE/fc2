class_name WorldGenerator
extends Node

## Football Manager: Elreina Edition - World Generator
## Procedural generation of Elreina country with 16 regions, 40+ cities

# Signals
signal world_generation_started
signal world_generation_progress(progress: float, message: String)
signal world_generation_completed(world_data: Dictionary)

# Constants
const NUM_REGIONS = 16
const MIN_CITIES_PER_REGION = 2
const MAX_CITIES_PER_REGION = 4
const BASE_POPULATION = 1000000
const MAX_POPULATION = 12000000

# Ethnic Groups Configuration
var ethnic_groups: Array[Dictionary] = [
	{
		"id": "nordic",
		"name": "Нордическая",
		"skin_tones": ["#FFEACD", "#FFDAC8", "#FFCD94"],
		"hair_colors": ["#F5E6CA", "#E8C87A", "#B8A06A", "#8B7355"],
		"eye_colors": ["#4A90E2", "#5BA3D0", "#7CB5E8"],
		"region_bonus": {"pace": 5, "stamina": 3}
	},
	{
		"id": "western_european",
		"name": "Западноевропейская",
		"skin_tones": ["#FFDAC8", "#FFCD94", "#E8BEA0"],
		"hair_colors": ["#8B7355", "#6B5344", "#4A3728", "#2C1810"],
		"eye_colors": ["#4A90E2", "#5BA3D0", "#8B7355", "#2C1810"],
		"region_bonus": {"technique": 4, "passing": 3}
	},
	{
		"id": "central_european",
		"name": "Центральноевропейская",
		"skin_tones": ["#FFCD94", "#E8BEA0", "#D4A574"],
		"hair_colors": ["#6B5344", "#4A3728", "#2C1810", "#1A0F0A"],
		"eye_colors": ["#5BA3D0", "#7CB5E8", "#8B7355", "#2C1810"],
		"region_bonus": {"tactics": 4, "positioning": 3}
	},
	{
		"id": "southern_european",
		"name": "Южноевропейская",
		"skin_tones": ["#E8BEA0", "#D4A574", "#C4915F"],
		"hair_colors": ["#4A3728", "#2C1810", "#1A0F0A", "#000000"],
		"eye_colors": ["#8B7355", "#2C1810", "#3D2817"],
		"region_bonus": {"dribbling": 5, "flair": 4}
	},
	{
		"id": "eastern_european",
		"name": "Восточноевропейская",
		"skin_tones": ["#FFCD94", "#E8BEA0", "#D4A574", "#C4915F"],
		"hair_colors": ["#8B7355", "#6B5344", "#4A3728", "#2C1810", "#1A0F0A"],
		"eye_colors": ["#4A90E2", "#5BA3D0", "#8B7355", "#2C1810", "#3D2817"],
		"region_bonus": {"strength": 5, "aggression": 3}
	}
]

# Climate Types
var climate_types: Array[String] = ["northern", "temperate", "southern", "continental"]

# Football Styles
var football_styles: Array[Dictionary] = [
	{"id": "attacking", "name": "Атакующий", "bonuses": {"attack": 5, "defense": -2}},
	{"id": "defensive", "name": "Оборонительный", "bonuses": {"defense": 5, "attack": -2}},
	{"id": "technical", "name": "Технический", "bonuses": {"technique": 4, "passing": 3}},
	{"id": "physical", "name": "Физический", "bonuses": {"strength": 4, "pace": 3}},
	{"id": "tactical", "name": "Тактический", "bonuses": {"tactics": 5, "positioning": 3}}
]

# Political Parties
var political_parties: Array[Dictionary] = []

# Generated Data
var generated_regions: Array[Dictionary] = []
var generated_cities: Array[Dictionary] = []
var generated_teams: Array[Dictionary] = []

func _ready() -> void:
	_initialize_political_parties()
	print("[WorldGenerator] Initialized")

func _initialize_political_parties() -> void:
	political_parties = [
		{
			"id": "national_front",
			"name_short": "НФ",
			"name_full": "Национальный Фронт",
			"color": "#FF3333",
			"icon": "🦁",
			"ideology": "nationalist",
			"support_regions": []
		},
		{
			"id": "democratic_union",
			"name_short": "ДС",
			"name_full": "Демократический Союз",
			"color": "#1E90FF",
			"icon": "🕊️",
			"ideology": "liberal",
			"support_regions": []
		},
		{
			"id": "labor_party",
			"name_short": "ПТ",
			"name_full": "Партия Труда",
			"color": "#FF0000",
			"icon": "⚒️",
			"ideology": "socialist",
			"support_regions": []
		},
		{
			"id": "green_alliance",
			"name_short": "ЗА",
			"name_full": "Зелёный Альянс",
			"color": "#32CD32",
			"icon": "🌿",
			"ideology": "environmentalist",
			"support_regions": []
		},
		{
			"id": "conservative_party",
			"name_short": "КП",
			"name_full": "Консервативная Партия",
			"color": "#000080",
			"icon": "🏛️",
			"ideology": "conservative",
			"support_regions": []
		},
		{
			"id": "regional_development",
			"name_short": "ПРР",
			"name_full": "Партия Регионального Развития",
			"color": "#FFA500",
			"icon": "📈",
			"ideology": "regionalist",
			"support_regions": []
		},
		{
			"id": "trade_party",
			"name_short": "ТП",
			"name_full": "Торговая Партия",
			"color": "#FFD700",
			"icon": "💰",
			"ideology": "mercantilist",
			"support_regions": []
		}
	]

func generate_world(seed: int = -1) -> Dictionary:
	world_generation_started.emit()
	
	if seed >= 0:
		seed(seed)
	else:
		randomize()
	
	var world_data: Dictionary = {
		"seed": seed if seed >= 0 else Time.get_ticks_msec(),
		"generation_date": Time.get_datetime_string_from_system(),
		"regions": [],
		"cities": [],
		"teams": [],
		"political_parties": political_parties.duplicate(true),
		"ethnic_groups": ethnic_groups.duplicate(true)
	}
	
	# Step 1: Generate Regions
	world_generation_progress.emit(0.1, "Генерация регионов...")
	generated_regions = _generate_regions()
	world_data["regions"] = generated_regions
	
	# Step 2: Generate Cities
	world_generation_progress.emit(0.3, "Генерация городов...")
	generated_cities = _generate_cities(generated_regions)
	world_data["cities"] = generated_cities
	
	# Step 3: Assign Political Parties to Regions
	world_generation_progress.emit(0.5, "Распределение политических партий...")
	_assign_political_parties(generated_regions)
	
	# Step 4: Generate Teams
	world_generation_progress.emit(0.7, "Генерация футбольных клубов...")
	generated_teams = _generate_teams(generated_cities, generated_regions)
	world_data["teams"] = generated_teams
	
	# Step 5: Generate Players for each team
	world_generation_progress.emit(0.85, "Генерация игроков...")
	_generate_players_for_teams(generated_teams, generated_regions)
	
	world_generation_progress.emit(1.0, "Генерация завершена!")
	world_generation_completed.emit(world_data)
	
	print("[WorldGenerator] World generation completed")
	print("[WorldGenerator] Regions: %d, Cities: %d, Teams: %d" % [
		len(generated_regions), len(generated_cities), len(generated_teams)
	])
	
	return world_data

func _generate_regions() -> Array[Dictionary]:
	var regions: Array[Dictionary] = []
	var region_names = _generate_region_names()
	
	for i in range(NUM_REGIONS):
		var ethnic_group = ethnic_groups[randi() % len(ethnic_groups)]
		var climate = climate_types[randi() % len(climate_types)]
		var football_style = football_styles[randi() % len(football_styles)]
		
		var polygon = _generate_region_polygon(i)
		
		var region: Dictionary = {
			"id": i,
			"name": region_names[i],
			"polygon": polygon,
			"climate": climate,
			"ethnic_group": ethnic_group,
			"football_style": football_style,
			"political_party": null,
			"tension": randi_range(0, 100),
			"talent_multiplier": randf_range(0.5, 2.0),
			"reputation": randi_range(0, 100),
			"population": randi_range(BASE_POPULATION, MAX_POPULATION),
			"is_capital": (i == 0)
		}
		
		regions.append(region)
	
	return regions

func _generate_region_polygon(region_index: int) -> PackedVector2Array:
	var polygon = PackedVector2Array()
	var center_x = 100 + (region_index % 4) * 200
	var center_y = 100 + (region_index / 4) * 150
	
	var num_points = randi_range(5, 8)
	var base_radius = 80
	
	for i in range(num_points):
		var angle = (TWO_PI / num_points) * i
		var radius_variation = randf_range(0.7, 1.3)
		var radius = base_radius * radius_variation
		
		var x = center_x + cos(angle) * radius
		var y = center_y + sin(angle) * radius
		
		polygon.append(Vector2(x, y))
	
	return polygon

func _generate_region_names() -> Array[String]:
	var prefixes = ["Север", "Юг", "Вест", "Ост", "Центр", "Норд", "Саут", "Ист", "Вест", "Мид"]
	var suffixes = ["ланд", "град", "бург", "ск", "ово", "ино", "ец", "ия", "ония", "поль"]
	var names: Array[String] = []
	
	for i in range(NUM_REGIONS):
		var prefix = prefixes[randi() % len(prefixes)]
		var suffix = suffixes[randi() % len(suffixes)]
		var name = prefix + suffix + str(i + 1)
		names.append(name)
	
	return names

func _generate_cities(regions: Array[Dictionary]) -> Array[Dictionary]:
	var cities: Array[Dictionary] = []
	var city_counter = 0
	
	for region in regions:
		var num_cities = randi_range(MIN_CITIES_PER_REGION, MAX_CITIES_PER_REGION)
		
		for j in range(num_cities):
			city_counter += 1
			var is_capital = (j == 0 and region["is_capital"])
			
			var city: Dictionary = {
				"id": city_counter,
				"name": _generate_city_name(region["name"]),
				"region_id": region["id"],
				"region_name": region["name"],
				"is_capital": is_capital,
				"is_regional_capital": (j == 0),
				"coordinates": Vector2(
					region["polygon"][0].x + randf_range(-50, 50),
					region["polygon"][0].y + randf_range(-50, 50)
				),
				"population": randi_range(50000, 500000),
				"has_team": false
			}
			
			cities.append(city)
	
	return cities

func _generate_city_name(region_name: String) -> String:
	var prefixes = ["Нью", "Сан", "Сант", "Ла", "Ле", "Великий", "Малый", "Старый", "Новый", "Верхний"]
	var roots = ["град", "ск", "бург", "поль", "тон", "вилль", "дорф", "штадт", "берг", "форт"]
	
	var prefix = prefixes[randi() % len(prefixes)]
	var root = roots[randi() % len(roots)]
	
	return prefix + region_name.substr(0, 3) + root

func _assign_political_parties(regions: Array[Dictionary]) -> void:
	for party in political_parties:
		party["support_regions"] = []
	
	for region in regions:
		var party_index = randi() % len(political_parties)
		var party = political_parties[party_index]
		
		region["political_party"] = party["id"]
		party["support_regions"].append(region["id"])

func _generate_teams(cities: Array[Dictionary], regions: Array[Dictionary]) -> Array[Dictionary]:
	var teams: Array[Dictionary] = []
	var team_counter = 0
	
	for city in cities:
		if randf() < 0.7:  # 70% chance city has a team
			team_counter += 1
			
			var region = regions[city["region_id"]]
			var team: Dictionary = TeamGenerator.generate_team(
				team_counter,
				city,
				region,
				randi_range(1, 5)  # Division level
			)
			
			team["city_id"] = city["id"]
			city["has_team"] = true
			
			teams.append(team)
	
	return teams

func _generate_players_for_teams(teams: Array[Dictionary], regions: Array[Dictionary]) -> void:
	for team in teams:
		var region = regions[0]  # Default to first region
		for r in regions:
			if r["id"] == team.get("region_id", 0):
				region = r
				break
		
		var squad_size = randi_range(25, 30)
		var players: Array[Dictionary] = []
		
		for i in range(squad_size):
			var player = PlayerGenerator.generate_player(region, team)
			players.append(player)
		
		team["squad"] = players

func get_ethnic_group_by_id(id: String) -> Dictionary:
	for group in ethnic_groups:
		if group["id"] == id:
			return group
	return ethnic_groups[0]

func get_political_party_by_id(id: String) -> Dictionary:
	for party in political_parties:
		if party["id"] == id:
			return party
	return political_parties[0]

func get_region_by_id(id: int) -> Dictionary:
	for region in generated_regions:
		if region["id"] == id:
			return region
	return {}

func get_city_by_id(id: int) -> Dictionary:
	for city in generated_cities:
		if city["id"] == id:
			return city
	return {}

func get_team_by_id(id: int) -> Dictionary:
	for team in generated_teams:
		if team["id"] == id:
			return team
	return {}

func get_teams_by_division(division: int) -> Array[Dictionary]:
	var teams: Array[Dictionary] = []
	for team in generated_teams:
		if team.get("division", 0) == division:
			teams.append(team)
	return teams

func get_all_regions() -> Array[Dictionary]:
	return generated_regions.duplicate(true)

func get_all_cities() -> Array[Dictionary]:
	return generated_cities.duplicate(true)

func get_all_teams() -> Array[Dictionary]:
	return generated_teams.duplicate(true)

func get_all_political_parties() -> Array[Dictionary]:
	return political_parties.duplicate(true)

func get_all_ethnic_groups() -> Array[Dictionary]:
	return ethnic_groups.duplicate(true)
