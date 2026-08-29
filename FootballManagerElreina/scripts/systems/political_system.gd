class_name PoliticalSystem
extends Node

## Football Manager: Elreina Edition - Political System
## Manages political parties, elections, scandals, and club-state relations

# Signals
signal election_scheduled(election_type: String, date: String)
signal election_result(party_id: String, votes: float)
signal political_scandal(scandal: Dictionary)
signal policy_changed(policy: Dictionary)
signal relationship_changed(region_id: int, change: int)

# Political Data
var political_data: Dictionary = {
	"parties": [],
	"current_president": "",
	"current_government": [],
	"elections": {
		"presidential": {"next_date": "", "candidates": []},
		"parliamentary": {"next_date": "", "results": {}}
	},
	"policies": [],
	"scandals": [],
	"club_state_relations": {}
}

# Election Cycle
const PRESIDENTIAL_TERM_WEEKS = 156  # 3 years
const PARLIAMENTARY_TERM_WEEKS = 78  # 1.5 years

func _ready() -> void:
	print("[PoliticalSystem] Initialized")

func initialize_politics(world_data: Dictionary) -> void:
	political_data["parties"] = world_data.get("political_parties", [])
	
	# Set initial government
	if len(political_data["parties"]) > 0:
		political_data["current_president"] = political_data["parties"][0]["id"]
		political_data["current_government"] = [political_data["parties"][0]["id"]]
	
	# Schedule first elections
	schedule_election("presidential")
	schedule_election("parliamentary")
	
	print("[PoliticalSystem] Politics initialized with %d parties" % len(political_data["parties"]))

func schedule_election(election_type: String) -> void:
	var weeks_until = 0
	
	if election_type == "presidential":
		weeks_until = PRESIDENTIAL_TERM_WEEKS
	elif election_type == "parliamentary":
		weeks_until = PARLIAMENTARY_TERM_WEEKS
	
	var election_date = TimeSystem.get_formatted_date()
	election_scheduled.emit(election_type, election_date)
	
	political_data["elections"][election_type]["next_date"] = election_date
	political_data["elections"][election_type]["candidates"] = _generate_candidates(election_type)
	
	print("[PoliticalSystem] %s election scheduled for %s" % [election_type, election_date])

func _generate_candidates(election_type: String) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	
	for party in political_data["parties"]:
		candidates.append({
			"id": party["id"],
			"party_id": party["id"],
			"party_name": party["name_full"],
			"candidate_name": _generate_candidate_name(party["ideology"]),
			"platform": _generate_platform(party["ideology"]),
			"polling": randf_range(0.1, 0.35),
			"funds": randi_range(100000, 1000000),
			"scandals": 0
		})
	
	return candidates

func _generate_candidate_name(ideology: String) -> String:
	var names_by_ideology = {
		"nationalist": ["Виктор Орлов", "Дмитрий Соколов", "Александр Волков"],
		"liberal": ["Андрей Петров", "Михаил Новиков", "Павел Лебедев"],
		"socialist": ["Иван Рабочий", "Сергей Трудов", "Николай Народов"],
		"environmentalist": ["Елена Зеленова", "Ольга Природина", "Анна Эколог"],
		"conservative": ["Владимир Консерваторов", "Борис Традицион", "Григорий Устоев"],
		"regionalist": ["Регион Областов", "Край Местнов", "Область Градов"],
		"mercantilist": ["Торг Коммерсов", "Бизнес Предпринимов", "Рынок Торговцев"]
	}
	
	var names = names_by_ideology.get(ideology, names_by_ideology["liberal"])
	return names[randi() % len(names)]

func _generate_platform(ideology: String) -> Dictionary:
	var platforms = {
		"nationalist": {
			"football_focus": "Национальные игроки",
			"tax_policy": "Снижение налогов для местных",
			"stadium_policy": "Строительство национальных арен"
		},
		"liberal": {
			"football_focus": "Свобода трансферов",
			"tax_policy": "Равные налоги для всех",
			"stadium_policy": "Частные инвестиции"
		},
		"socialist": {
			"football_focus": "Поддержка рабочих клубов",
			"tax_policy": "Налог на богатых игроков",
			"stadium_policy": "Общественные стадионы"
		},
		"environmentalist": {
			"football_focus": "Эко-футбол",
			"tax_policy": "Зелёные налоги",
			"stadium_policy": "Эко-стадионы"
		},
		"conservative": {
			"football_focus": "Традиционные ценности",
			"tax_policy": "Сохранение текущих налогов",
			"stadium_policy": "Исторические арены"
		},
		"regionalist": {
			"football_focus": "Развитие регионов",
			"tax_policy": "Региональные льготы",
			"stadium_policy": "Стадионы в каждом городе"
		},
		"mercantilist": {
			"football_focus": "Футбол как бизнес",
			"tax_policy": "Налоговые каникулы для клубов",
			"stadium_policy": "Коммерческие арены"
		}
	}
	
	return platforms.get(ideology, platforms["liberal"])

func conduct_election(election_type: String) -> Dictionary:
	if not political_data["elections"].has(election_type):
		return {}
	
	var candidates = political_data["elections"][election_type]["candidates"]
	var total_votes = 0.0
	var results: Dictionary = {}
	
	# Calculate votes based on polling, scandals, and random factors
	for candidate in candidates:
		var vote_share = candidate["polling"]
		
		# Scandal penalty
		vote_share -= candidate["scandals"] * 0.05
		
		# Random factor
		vote_share += randf_range(-0.05, 0.05)
		
		# Incumbency bonus
		if candidate["party_id"] == political_data["current_president"]:
			vote_share += 0.03
		
		results[candidate["party_id"]] = clampf(vote_share, 0.0, 1.0)
		total_votes += results[candidate["party_id"]]
	
	# Normalize to 100%
	for party_id in results:
		results[party_id] = results[party_id] / total_votes
	
	# Determine winner
	var winner = ""
	var max_votes = 0.0
	for party_id in results:
		if results[party_id] > max_votes:
			max_votes = results[party_id]
			winner = party_id
	
	# Update government
	if election_type == "presidential":
		political_data["current_president"] = winner
	else:
		political_data["current_government"] = [winner]
	
	election_result.emit(winner, max_votes)
	
	# Schedule next election
	schedule_election(election_type)
	
	print("[PoliticalSystem] %s election result: %s won with %.1f%% votes" % [
		election_type, winner, max_votes * 100
	])
	
	return {
		"type": election_type,
		"winner": winner,
		"results": results,
		"date": TimeSystem.get_formatted_date()
	}

func create_scandal(party_id: String, severity: int) -> Dictionary:
	var scandal_types = [
		"Коррупционный скандал",
		"Финансовые махинации",
		"Допинг в футболе",
		"Незаконное финансирование",
		"Сговор с клубами",
		"Налоговые нарушения",
		"Подкуп судей",
		"Отмывание денег"
	]
	
	var scandal: Dictionary = {
		"id": Time.get_ticks_usec(),
		"party_id": party_id,
		"type": scandal_types[randi() % len(scandal_types)],
		"severity": severity,  # 1-10
		"date": TimeSystem.get_formatted_date(),
		"resolved": false,
		"impact": severity * 0.02  # Impact on polling
	}
	
	political_data["scandals"].append(scandal)
	
	# Find candidate and apply scandal
	for candidate in political_data["elections"]["presidential"]["candidates"]:
		if candidate["party_id"] == party_id:
			candidate["scandals"] += 1
			candidate["polling"] -= scandal["impact"]
	
	political_scandal.emit(scandal)
	
	print("[PoliticalSystem] Scandal created for %s: %s (severity %d)" % [
		party_id, scandal["type"], severity
	])
	
	return scandal

func get_party_relationship(party_id: String) -> int:
	# Returns relationship 0-100
	return randi_range(30, 80)  # Placeholder

func modify_relationship(party_id: String, change: int) -> void:
	if not political_data["club_state_relations"].has(party_id):
		political_data["club_state_relations"][party_id] = 50
	
	political_data["club_state_relations"][party_id] = clamp(
		political_data["club_state_relations"][party_id] + change, 0, 100
	)
	
	relationship_changed.emit(0, change)

func get_active_policies() -> Array[Dictionary]:
	return political_data["policies"].filter(func(p): return p.get("active", false))

func implement_policy(policy: Dictionary) -> bool:
	policy["active"] = true
	policy["start_date"] = TimeSystem.get_formatted_date()
	political_data["policies"].append(policy)
	
	policy_changed.emit(policy)
	return true

func get_ruling_party() -> Dictionary:
	for party in political_data["parties"]:
		if party["id"] == political_data["current_president"]:
			return party.duplicate(true)
	return {}

func get_all_parties() -> Array[Dictionary]:
	return political_data["parties"].duplicate(true)

func get_political_data() -> Dictionary:
	return political_data.duplicate(true)

func restore_political_data(data: Dictionary) -> void:
	political_data = data.duplicate(true)

func check_election_due() -> String:
	# Check if enough weeks have passed for an election
	var current_week = TimeSystem.current_week
	var season = TimeSystem.current_season
	
	# Simplified check - would need proper date tracking
	if current_week % 78 == 0:
		return "parliamentary"
	if current_week % 156 == 0:
		return "presidential"
	
	return ""

func get_party_by_id(id: String) -> Dictionary:
	for party in political_data["parties"]:
		if party["id"] == id:
			return party.duplicate(true)
	return {}

func get_parties_by_ideology(ideology: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for party in political_data["parties"]:
		if party.get("ideology") == ideology:
			result.append(party.duplicate(true))
	return result

func calculate_football_impact() -> Dictionary:
	var ruling_party = get_ruling_party()
	var impact: Dictionary = {
		"transfer_rules": "normal",
		"wage_cap": null,
		"foreign_player_limit": null,
		"youth_requirements": 0,
		"tax_rate": 0.0
	}
	
	match ruling_party.get("ideology", "liberal"):
		"nationalist":
			impact["foreign_player_limit"] = 5
			impact["youth_requirements"] = 8
		"socialist":
			impact["wage_cap"] = 500000
			impact["tax_rate"] = 0.45
		"liberal":
			impact["tax_rate"] = 0.20
		"environmentalist":
			impact["stadium_requirements"] = "eco_certified"
		"conservative":
			impact["youth_requirements"] = 6
		"regionalist":
			impact["regional_player_bonus"] = 0.1
		"mercantilist":
			impact["transfer_rules"] = "free_market"
			impact["tax_rate"] = 0.15
	
	return impact
