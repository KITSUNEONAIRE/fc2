class_name TeamGenerator
extends Node

## Football Manager: Elreina Edition - Team Generator
## Procedural generation of football teams with logos, squads, and configurations

# Signals
signal team_generated(team: Dictionary)

# Logo Configuration
const LOGO_SHAPES = ["shield", "circle", "star", "hexagon", "diamond"]
const LOGO_EMBLEMS = ["ball", "lightning", "crown", "wings", "flame", "none"]
const LOGO_COLORS = [
	{"id": "red", "primary": "#DC143C", "secondary": "#8B0000"},
	{"id": "blue", "primary": "#1E90FF", "secondary": "#00008B"},
	{"id": "green", "primary": "#32CD32", "secondary": "#006400"},
	{"id": "black", "primary": "#1C1C1C", "secondary": "#4A4A4A"},
	{"id": "purple", "primary": "#9370DB", "secondary": "#4B0082"},
	{"id": "orange", "primary": "#FF8C00", "secondary": "#B8860B"},
	{"id": "maroon", "primary": "#800000", "secondary": "#5C0000"},
	{"id": "sky", "primary": "#87CEEB", "secondary": "#4682B4"}
]

# Kit Patterns
const KIT_PATTERNS = ["solid", "stripes", "hoops", "diagonal", "halves"]

# Team Name Components
var team_name_prefixes = [
	"FC", "SC", "AC", "Real", "Sporting", "Dynamo", "United", "City", 
	"Athletic", "Inter", "Victoria", "Olympic", "Rangers", "Rovers"
]

var team_name_roots = [
	"Football", "Sports", "Athletic", "United", "City", "Town", "County",
	"District", "Metropolitan", "Central", "Northern", "Southern", "Eastern", "Western"
]

func _ready() -> void:
	print("[TeamGenerator] Initialized")

func generate_team(team_id: int, city: Dictionary, region: Dictionary, division: int) -> Dictionary:
	var team_name = _generate_team_name(city["name"], region["name"])
	var short_name = _generate_short_name(team_name)
	
	var logo_config = _generate_logo_config()
	var kit_config = _generate_kit_config(logo_config)
	
	var stadium_capacity = randi_range(5000, 80000)
	if division == 1:
		stadium_capacity = randi_range(30000, 80000)
	elif division == 2:
		stadium_capacity = randi_range(15000, 40000)
	else:
		stadium_capacity = randi_range(5000, 20000)
	
	var team: Dictionary = {
		"id": team_id,
		"name": team_name,
		"short_name": short_name,
		"founded": randi_range(1880, 1995),
		"city_id": city["id"],
		"city_name": city["name"],
		"region_id": region["id"],
		"region_name": region["name"],
		"division": division,
		"logo": logo_config,
		"kits": kit_config,
		"stadium": {
			"name": _generate_stadium_name(team_name, city["name"]),
			"capacity": stadium_capacity,
			"built": randi_range(1920, 1997),
			"pitch_quality": randi_range(60, 95),
			"facilities_quality": randi_range(50, 90)
		},
		"finances": {
			"balance": randi_range(100000, 10000000),
			"transfer_budget": randi_range(50000, 5000000),
			"wage_budget": randi_range(10000, 500000),
			"sponsorship_income": randi_range(10000, 500000),
			"match_income": randi_range(5000, 200000),
			"prize_money": 0
		},
		"board_expectations": {
			"min_league_position": max(1, division - randi_range(0, 2)),
			"max_league_position": min(division + randi_range(0, 2), 20),
			"cup_run": ["Early", "Mid", "Late"][randi() % 3],
			"financial": ["Stable", "Growth", "Profit"][randi() % 3],
			"youth_development": ["Low", "Medium", "High"][randi() % 3]
		},
		"reputation": {
			"local": randi_range(40, 80),
			"national": randi_range(20, 70),
			"international": randi_range(10, 50),
			"historical": randi_range(10, 90)
		},
		"philosophy": _generate_philosophy(),
		"training_facilities": randi_range(40, 95),
		"youth_academy": randi_range(30, 90),
		"squad": [],
		"staff": _generate_staff(),
		"history": {
			"league_titles": randi_range(0, 20),
			"cup_titles": randi_range(0, 15),
			"european_titles": randi_range(0, 5),
			"best_league_finish": 1,
			"worst_league_finish": 20
		},
		"current_season": {
			"matches_played": 0,
			"wins": 0,
			"draws": 0,
			"losses": 0,
			"goals_for": 0,
			"goals_against": 0,
			"points": 0,
			"position": 0,
			"form": []
		}
	}
	
	team_generated.emit(team)
	return team

func _generate_team_name(city_name: String, region_name: String) -> String:
	var prefix = team_name_prefixes[randi() % len(team_name_prefixes)]
	var root = team_name_roots[randi() % len(team_name_roots)]
	
	var patterns = [
		"%s %s" % [prefix, city_name],
		"%s %s" % [city_name, root],
		"%s %s FC" % [region_name, city_name],
		"FC %s" % city_name,
		"%s United" % city_name,
		"%s City" % region_name,
		"%s Athletic" % city_name
	]
	
	return patterns[randi() % len(patterns)]

func _generate_short_name(team_name: String) -> String:
	var words = team_name.split(" ")
	if len(words) >= 2:
		return words[0].substr(0, 2).to_upper() + words[-1].substr(0, 1).to_upper()
	return team_name.substr(0, 3).to_upper()

func _generate_stadium_name(team_name: String, city_name: String) -> String:
	var patterns = [
		"%s Stadium" % city_name,
		"%s Arena" % city_name,
		"%s Park" % team_name.split(" ")[-1],
		"Old %s" % city_name,
		"New %s Stadium" % city_name,
		"The %s Ground" % team_name.split(" ")[-1]
	]
	return patterns[randi() % len(patterns)]

func _generate_logo_config() -> Dictionary:
	var shape = LOGO_SHAPES[randi() % len(LOGO_SHAPES)]
	var emblem = LOGO_EMBLEMS[randi() % len(LOGO_EMBLEMS)]
	var color_scheme = LOGO_COLORS[randi() % len(LOGO_COLORS)]
	var border_thickness = randi_range(1, 3)
	
	return {
		"shape": shape,
		"emblem": emblem,
		"color_scheme": color_scheme,
		"border_thickness": border_thickness,
		"text": _generate_logo_text(),
		"seed": randi()
	}

func _generate_logo_text() -> String:
	var letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var text_length = randi_range(2, 3)
	var text = ""
	for i in range(text_length):
		text += letters[randi() % len(letters)]
	return text

func _generate_kit_config(logo_config: Dictionary) -> Dictionary:
	var primary_color = logo_config["color_scheme"]["primary"]
	var secondary_color = logo_config["color_scheme"]["secondary"]
	
	return {
		"home": {
			"pattern": KIT_PATTERNS[randi() % len(KIT_PATTERNS)],
			"primary_color": primary_color,
			"secondary_color": secondary_color,
			"accent_color": "#FFFFFF",
			"shorts_color": primary_color,
			"socks_color": primary_color
		},
		"away": {
			"pattern": KIT_PATTERNS[randi() % len(KIT_PATTERNS)],
			"primary_color": secondary_color,
			"secondary_color": primary_color,
			"accent_color": "#000000",
			"shorts_color": secondary_color,
			"socks_color": secondary_color
		},
		"third": {
			"pattern": "solid",
			"primary_color": "#FFFFFF",
			"secondary_color": "#000000",
			"accent_color": primary_color,
			"shorts_color": "#FFFFFF",
			"socks_color": "#FFFFFF"
		}
	}

func _generate_philosophy() -> String:
	var philosophies = [
		"attacking",
		"defensive",
		"balanced",
		"youth_focused",
		"possession_based",
		"counter_attacking",
		"high_press",
		"direct_play"
	]
	return philosophies[randi() % len(philosophies)]

func _generate_staff() -> Dictionary:
	return {
		"manager": {
			"name": "",
			"nationality": "",
			"preferred_formation": "4-4-2",
			"tactics": {}
		},
		"assistant_manager": {
			"name": _generate_staff_name(),
			"skill": randi_range(50, 85)
		},
		"coach_attacking": {
			"name": _generate_staff_name(),
			"skill": randi_range(50, 80)
		},
		"coach_defensive": {
			"name": _generate_staff_name(),
			"skill": randi_range(50, 80)
		},
		"goalkeeping_coach": {
			"name": _generate_staff_name(),
			"skill": randi_range(50, 75)
		},
		"fitness_coach": {
			"name": _generate_staff_name(),
			"skill": randi_range(50, 75)
		},
		"chief_scout": {
			"name": _generate_staff_name(),
			"skill": randi_range(50, 80)
		}
	}

func _generate_staff_name() -> String:
	var first_names = ["John", "Michael", "David", "Robert", "James", "Peter", "Andrew", "Mark"]
	var last_names = ["Smith", "Johnson", "Williams", "Brown", "Taylor", "Davies", "Wilson", "Evans"]
	return "%s %s" % [first_names[randi() % len(first_names)], last_names[randi() % len(last_names)]]

func get_team_by_id(id: int, teams: Array[Dictionary]) -> Dictionary:
	for team in teams:
		if team["id"] == id:
			return team.duplicate(true)
	return {}

func get_teams_by_division(division: int, teams: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for team in teams:
		if team.get("division", 0) == division:
			result.append(team.duplicate(true))
	return result

func get_teams_by_region(region_id: int, teams: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for team in teams:
		if team.get("region_id", -1) == region_id:
			result.append(team.duplicate(true))
	return result

func calculate_team_strength(team: Dictionary) -> int:
	var squad = team.get("squad", [])
	if len(squad) == 0:
		return 50
	
	var total_overall = 0
	for player in squad:
		total_overall += player.get("overall", 50)
	
	return int(total_overall / len(squad))

func calculate_team_value(team: Dictionary) -> int:
	var squad = team.get("squad", [])
	var total_value = 0
	
	for player in squad:
		total_value += player.get("market_value", 0)
	
	return total_value

func get_available_formations() -> Array[String]:
	return ["4-4-2", "4-3-3", "3-5-2", "4-2-3-1", "5-3-2", "3-4-3", "4-1-4-1"]

func get_playing_styles() -> Array[Dictionary]:
	return [
		{"id": "balanced", "name": "Сбалансированный", "attack_focus": 50, "defense_focus": 50},
		{"id": "attacking", "name": "Атакующий", "attack_focus": 75, "defense_focus": 25},
		{"id": "defensive", "name": "Оборонительный", "attack_focus": 25, "defense_focus": 75},
		{"id": "counter", "name": "Контратаки", "attack_focus": 40, "defense_focus": 60},
		{"id": "possession", "name": "Владение", "attack_focus": 60, "defense_focus": 40},
		{"id": "direct", "name": "Прямой футбол", "attack_focus": 70, "defense_focus": 30},
		{"id": "wing_play", "name": "Фланги", "attack_focus": 65, "defense_focus": 35},
		{"id": "through_ball", "name": "Через центр", "attack_focus": 60, "defense_focus": 40}
	]
