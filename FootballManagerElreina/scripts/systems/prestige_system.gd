class_name PrestigeSystem
extends Node

## Football Manager: Elreina Edition - Prestige System
## Manages Prestige Points (PP), achievements, and prestige shop

# Signals
signal prestige_changed(amount: int, reason: String)
signal achievement_unlocked(achievement: Dictionary)
signal prestige_item_purchased(item_id: String)

# Prestige Data
var prestige_data: Dictionary = {
	"points": 0,
	"lifetime_earned": 0,
	"lifetime_spent": 0,
	"achievements": [],
	"active_boosts": [],
	"level": 1,
	"experience": 0
}

# Achievement Categories
const ACHIEVEMENT_CATEGORIES = {
	"match": "Матчи",
	"season": "Сезон",
	"career": "Карьера",
	"financial": "Финансы",
	"development": "Развитие",
	"special": "Особые"
}

# Achievements Database
const ACHIEVEMENTS_DB = [
	{"id": "first_win", "name": "Первая победа", "category": "match", "description": "Выиграйте первый матч", "requirement": {"type": "wins", "value": 1}, "reward_pp": 10},
	{"id": "win_streak_5", "name": "Победная серия", "category": "match", "description": "5 побед подряд", "requirement": {"type": "win_streak", "value": 5}, "reward_pp": 25},
	{"id": "win_streak_10", "name": "Непобедимые", "category": "match", "description": "10 побед подряд", "requirement": {"type": "win_streak", "value": 10}, "reward_pp": 50},
	{"id": "clean_sheet", "name": "Сухой матч", "category": "match", "description": "Не пропустить гол в матче", "requirement": {"type": "clean_sheet", "value": 1}, "reward_pp": 5},
	{"id": "high_scoring", "name": "Результативный матч", "category": "match", "description": "Забить 5+ голов в матче", "requirement": {"type": "goals_in_match", "value": 5}, "reward_pp": 15},
	
	{"id": "league_champion", "name": "Чемпион лиги", "category": "season", "description": "Выиграть чемпионат", "requirement": {"type": "league_position", "value": 1}, "reward_pp": 100},
	{"id": "top_3_finish", "name": "Призёры", "category": "season", "description": "Финишировать в топ-3", "requirement": {"type": "league_position", "value": 3}, "reward_pp": 50},
	{"id": "cup_winner", "name": "Обладатель кубка", "category": "season", "description": "Выиграть кубок", "requirement": {"type": "cup_win", "value": 1}, "reward_pp": 75},
	{"id": "double", "name": "Дубль", "category": "season", "description": "Выиграть лигу и кубок в одном сезоне", "requirement": {"type": "double", "value": 1}, "reward_pp": 150},
	{"id": "treble", "name": "Трепл", "category": "season", "description": "Выиграть все турниры", "requirement": {"type": "treble", "value": 1}, "reward_pp": 250},
	
	{"id": "manager_100_games", "name": "Опытный менеджер", "category": "career", "description": "Провести 100 матчей", "requirement": {"type": "games_managed", "value": 100}, "reward_pp": 50},
	{"id": "manager_500_games", "name": "Ветеран", "category": "career", "description": "Провести 500 матчей", "requirement": {"type": "games_managed", "value": 500}, "reward_pp": 150},
	{"id": "trophy_collector", "name": "Коллекционер трофеев", "category": "career", "description": "Выиграть 10 трофеев", "requirement": {"type": "trophies", "value": 10}, "reward_pp": 200},
	{"id": "multi_club_manager", "name": "Менеджер нескольких клубов", "category": "career", "description": "Управлять 5 разными клубами", "requirement": {"type": "clubs_managed", "value": 5}, "reward_pp": 75},
	
	{"id": "profit_maker", "name": "Деловой человек", "category": "financial", "description": "Иметь баланс £5M+", "requirement": {"type": "balance", "value": 5000000}, "reward_pp": 50},
	{"id": "transfer_profit", "name": "Трансферный магнат", "category": "financial", "description": "Заработать £10M на трансферах", "requirement": {"type": "transfer_profit", "value": 10000000}, "reward_pp": 75},
	{"id": "wage_efficiency", "name": "Эффективность", "category": "financial", "description": "Выиграть титул с зарплатным бюджетом <£100K", "requirement": {"type": "title_low_wage", "value": 100000}, "reward_pp": 100},
	
	{"id": "youth_graduate", "name": "Выпускник академии", "category": "development", "description": "Выпустить игрока из академии", "requirement": {"type": "youth_graduates", "value": 1}, "reward_pp": 25},
	{"id": "player_developer", "name": "Разработчик талантов", "category": "development", "description": "Развить 10 игроков до 80+ overall", "requirement": {"type": "players_developed", "value": 10}, "reward_pp": 100},
	{"id": "academy_producer", "name": "Производство академии", "category": "development", "description": "Выпустить 20 игроков из академии", "requirement": {"type": "youth_graduates", "value": 20}, "reward_pp": 150},
	
	{"id": "perfect_season", "name": "Идеальный сезон", "category": "special", "description": "Сезон без поражений", "requirement": {"type": "unbeaten_season", "value": 1}, "reward_pp": 300},
	{"id": "promotion_master", "name": "Мастер промоушена", "category": "special", "description": "Повышение 3 сезона подряд", "requirement": {"type": "consecutive_promotions", "value": 3}, "reward_pp": 200},
	{"id": "underdog_victory", "name": "Победа андердога", "category": "special", "description": "Выиграть лигу будучи аутсайдером", "requirement": {"type": "underdog_title", "value": 1}, "reward_pp": 250}
]

# Prestige Shop Items
const PRESTIGE_SHOP = [
	{
		"id": "player_development_boost",
		"name": "Ускорение развития игроков",
		"description": "+25% к опыту игроков после матчей",
		"cost": 50,
		"type": "boost",
		"duration_weeks": 4,
		"effect": {"skill_growth": 0.25}
	},
	{
		"id": "facility_upgrade_minor",
		"name": "Улучшение базы (минорное)",
		"description": "+10 к качеству тренировочной базы",
		"cost": 150,
		"type": "permanent",
		"effect": {"facility_quality": 10}
	},
	{
		"id": "facility_upgrade_major",
		"name": "Улучшение базы (мажорное)",
		"description": "+25 к качеству тренировочной базы",
		"cost": 350,
		"type": "permanent",
		"effect": {"facility_quality": 25}
	},
	{
		"id": "youth_academy_boost",
		"name": "Улучшение академии",
		"description": "+20 к качеству молодёжной академии",
		"cost": 200,
		"type": "permanent",
		"effect": {"youth_academy": 20}
	},
	{
		"id": "political_influence_boost",
		"name": "Политическое влияние",
		"description": "+30 к отношениям с правящей партией",
		"cost": 100,
		"type": "instant",
		"effect": {"relationship": 30}
	},
	{
		"id": "fan_morale_boost",
		"name": "Поддержка фанатов",
		"description": "+40 к морали фанатов",
		"cost": 60,
		"type": "instant",
		"effect": {"fan_morale": 40}
	},
	{
		"id": "media_relations_boost",
		"name": "Связи со СМИ",
		"description": "+25 к репутации в медиа",
		"cost": 80,
		"type": "instant",
		"effect": {"media_reputation": 25}
	},
	{
		"id": "medical_equipment_upgrade",
		"name": "Медицинское оборудование",
		"description": "-30% ко времени восстановления от травм",
		"cost": 120,
		"type": "permanent",
		"effect": {"injury_recovery": -0.3}
	},
	{
		"id": "security_upgrade",
		"name": "Улучшение безопасности",
		"description": "-40% к вероятности инцидентов с фанатами",
		"cost": 90,
		"type": "permanent",
		"effect": {"incident_reduction": 0.4}
	},
	{
		"id": "scouting_network_expansion",
		"name": "Расширение скаутской сети",
		"description": "+30 к точности скаутинга",
		"cost": 110,
		"type": "permanent",
		"effect": {"scouting_accuracy": 30}
	},
	{
		"id": "brand_marketing",
		"name": "Маркетинг бренда",
		"description": "+30 к привлекательности клуба",
		"cost": 180,
		"type": "permanent",
		"effect": {"club_attractiveness": 30}
	},
	{
		"id": "morale_booster",
		"name": "Бустер морали",
		"description": "Мгновенно +20 к морали всех игроков",
		"cost": 40,
		"type": "instant",
		"effect": {"team_morale": 20}
	},
	{
		"id": "fitness_program",
		"name": "Программа фитнеса",
		"description": "Все игроки восстанавливают +15 фитнеса",
		"cost": 35,
		"type": "instant",
		"effect": {"fitness_recovery": 15}
	},
	{
		"id": "tactical_analysis",
		"name": "Тактический анализ",
		"description": "+15% к эффективности тактики на 4 недели",
		"cost": 70,
		"type": "boost",
		"duration_weeks": 4,
		"effect": {"tactical_efficiency": 0.15}
	},
	{
		"id": "transfer_negotiation_boost",
		"name": "Буст переговоров",
		"description": "+20% к успеху трансферных переговоров на 8 недель",
		"cost": 85,
		"type": "boost",
		"duration_weeks": 8,
		"effect": {"transfer_success": 0.2}
	}
]

func _ready() -> void:
	print("[PrestigeSystem] Initialized")

func initialize_prestige() -> void:
	prestige_data = {
		"points": 0,
		"lifetime_earned": 0,
		"lifetime_spent": 0,
		"achievements": [],
		"active_boosts": [],
		"level": 1,
		"experience": 0
	}
	print("[PrestigeSystem] Prestige initialized")

func add_prestige(amount: int, reason: String) -> void:
	prestige_data["points"] += amount
	prestige_data["lifetime_earned"] += amount
	prestige_data["experience"] += amount
	
	# Level up check
	_check_level_up()
	
	prestige_changed.emit(amount, reason)
	print("[PrestigeSystem] Prestige added: +%d (%s) -> Total: %d" % [amount, reason, prestige_data["points"]])

func spend_prestige(amount: int, reason: String) -> bool:
	if prestige_data["points"] >= amount:
		prestige_data["points"] -= amount
		prestige_data["lifetime_spent"] += amount
		
		prestige_changed.emit(-amount, reason)
		return true
	
	push_warning("[PrestigeSystem] Not enough prestige points: have %d, need %d" % [prestige_data["points"], amount])
	return false

func _check_level_up() -> void:
	var xp_needed = prestige_data["level"] * 100
	if prestige_data["experience"] >= xp_needed:
		prestige_data["level"] += 1
		prestige_data["experience"] -= xp_needed
		print("[PrestigeSystem] Level up! New level: %d" % prestige_data["level"])

func unlock_achievement(achievement_id: String) -> bool:
	# Check if already unlocked
	for achievement in prestige_data["achievements"]:
		if achievement["id"] == achievement_id:
			return false
	
	# Find achievement in database
	var achievement_template: Dictionary = {}
	for ach in ACHIEVEMENTS_DB:
		if ach["id"] == achievement_id:
			achievement_template = ach
			break
	
	if achievement_template.is_empty():
		return false
	
	var achievement: Dictionary = {
		"id": achievement_id,
		"name": achievement_template["name"],
		"category": achievement_template["category"],
		"description": achievement_template["description"],
		"reward_pp": achievement_template["reward_pp"],
		"unlocked_date": TimeSystem.get_formatted_date()
	}
	
	prestige_data["achievements"].append(achievement)
	add_prestige(achievement_template["reward_pp"], "Achievement: %s" % achievement_template["name"])
	
	achievement_unlocked.emit(achievement)
	print("[PrestigeSystem] Achievement unlocked: %s (+%d PP)" % [achievement_template["name"], achievement_template["reward_pp"]])
	
	return true

func check_achievements(stats: Dictionary) -> void:
	for achievement in ACHIEVEMENTS_DB:
		if _is_achievement_unlocked(achievement["id"]):
			continue
		
		var req = achievement["requirement"]
		var stat_value = stats.get(req["type"], 0)
		
		if stat_value >= req["value"]:
			unlock_achievement(achievement["id"])

func _is_achievement_unlocked(id: String) -> bool:
	for achievement in prestige_data["achievements"]:
		if achievement["id"] == id:
			return true
	return false

func purchase_item(item_id: String) -> bool:
	var item: Dictionary = {}
	for shop_item in PRESTIGE_SHOP:
		if shop_item["id"] == item_id:
			item = shop_item
			break
	
	if item.is_empty():
		return false
	
	if not spend_prestige(item["cost"], "Purchase: %s" % item["name"]):
		return false
	
	# Apply item effect
	_apply_item_effect(item)
	
	prestige_item_purchased.emit(item_id)
	print("[PrestigeSystem] Purchased prestige item: %s" % item["name"])
	
	return true

func _apply_item_effect(item: Dictionary) -> void:
	match item["type"]:
		"instant":
			_apply_instant_effect(item)
		"permanent":
			_apply_permanent_effect(item)
		"boost":
			_apply_boost_effect(item)

func _apply_instant_effect(item: Dictionary) -> void:
	var effect = item.get("effect", {})
	
	if effect.has("fan_morale"):
		FanSystem.update_morale(effect["fan_morale"], "Prestige item: %s" % item["name"])
	
	if effect.has("media_reputation"):
		MediaSystem.modify_reputation(effect["media_reputation"], "Prestige item: %s" % item["name"])
	
	if effect.has("relationship"):
		var ruling_party = PoliticalSystem.get_ruling_party()
		if not ruling_party.is_empty():
			DiplomacySystem.modify_relationship(ruling_party["id"], effect["relationship"], "Prestige item")
	
	if effect.has("team_morale"):
		# Apply to all players in current club
		pass
	
	if effect.has("fitness_recovery"):
		# Restore fitness to all players
		pass

func _apply_permanent_effect(item: Dictionary) -> void:
	# These effects would modify club attributes permanently
	var effect = item.get("effect", {})
	print("[PrestigeSystem] Permanent effect applied: %s" % item["name"])

func _apply_boost_effect(item: Dictionary) -> void:
	var boost: Dictionary = {
		"id": item["id"],
		"effect": item.get("effect", {}),
		"start_week": TimeSystem.current_week,
		"duration_weeks": item.get("duration_weeks", 4),
		"end_week": TimeSystem.current_week + item.get("duration_weeks", 4)
	}
	
	prestige_data["active_boosts"].append(boost)
	print("[PrestigeSystem] Boost activated: %s for %d weeks" % [item["name"], boost["duration_weeks"]])

func process_weekly_boosts() -> void:
	var expired_boosts: Array[int] = []
	
	for i in range(len(prestige_data["active_boosts"])):
		var boost = prestige_data["active_boosts"][i]
		if TimeSystem.current_week >= boost["end_week"]:
			expired_boosts.append(i)
			print("[PrestigeSystem] Boost expired: %s" % boost["id"])
	
	# Remove expired boosts (in reverse order)
	for i in range(len(expired_boosts) - 1, -1, -1):
		prestige_data["active_boosts"].remove_at(expired_boosts[i])

func get_prestige_data() -> Dictionary:
	return prestige_data.duplicate(true)

func restore_prestige_data(data: Dictionary) -> void:
	prestige_data = data.duplicate(true)

func get_available_items() -> Array[Dictionary]:
	return PRESTIGE_SHOP.duplicate(true)

func get_achievements_by_category(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for achievement in ACHIEVEMENTS_DB:
		if achievement["category"] == category:
			result.append(achievement.duplicate())
	return result

func get_unlocked_achievements() -> Array[Dictionary]:
	return prestige_data["achievements"].duplicate(true)

func get_active_boosts() -> Array[Dictionary]:
	return prestige_data["active_boosts"].duplicate(true)

func get_prestige_summary() -> Dictionary:
	return {
		"points": prestige_data["points"],
		"lifetime_earned": prestige_data["lifetime_earned"],
		"lifetime_spent": prestige_data["lifetime_spent"],
		"level": prestige_data["level"],
		"experience": prestige_data["experience"],
		"achievements_unlocked": len(prestige_data["achievements"]),
		"total_achievements": len(ACHIEVEMENTS_DB),
		"active_boosts": len(prestige_data["active_boosts"])
	}

func get_next_level_progress() -> float:
	var xp_needed = prestige_data["level"] * 100
	return float(prestige_data["experience"]) / xp_needed * 100.0
