class_name DiplomacySystem
extends Node

## Football Manager: Elreina Edition - Diplomacy System
## Manages club-state relations, negotiations, regulations, and government deals

# Signals
signal relationship_changed(party_id: String, change: int)
signal deal_signed(deal: Dictionary)
signal regulation_changed(regulation: Dictionary)
signal negotiation_completed(success: bool, outcome: Dictionary)

# Diplomacy Data
var diplomacy_data: Dictionary = {
	"club_state_relations": {},
	"active_deals": [],
	"deal_history": [],
	"regulations": [],
	"pending_negotiations": []
}

# Deal Types
const DEAL_TYPES = {
	"subsidy": {
		"id": "subsidy",
		"name": "Государственная субсидия",
		"value": 50000,
		"frequency": "weekly",
		"requirements": {"relationship": 40},
		"description": "Еженедельная финансовая поддержка от государства"
	},
	"investment": {
		"id": "investment",
		"name": "Государственные инвестиции",
		"value": 500000,
		"frequency": "one_time",
		"requirements": {"relationship": 60},
		"description": "Инвестиции в инфраструктуру клуба"
	},
	"sponsorship": {
		"id": "sponsorship",
		"name": "Государственное спонсорство",
		"value": 100000,
		"frequency": "weekly",
		"requirements": {"relationship": 70},
		"description": "Прямое спонсорство от государственных компаний"
	},
	"youth_program": {
		"id": "youth_program",
		"name": "Молодёжная программа",
		"value": 0,
		"frequency": "ongoing",
		"requirements": {"relationship": 50},
		"description": "Совместная программа развития молодёжи"
	},
	"media_deal": {
		"id": "media_deal",
		"name": "Медийная сделка",
		"value": 30000,
		"frequency": "weekly",
		"requirements": {"relationship": 30},
		"description": "Льготные условия медийного освещения"
	}
}

# Regulations
const REGULATION_TYPES = {
	"wage_cap": {
		"id": "wage_cap",
		"name": "Потолок зарплат",
		"effect": "Ограничение максимальных зарплат",
		"impact": "negative",
		"value": 500000
	},
	"foreign_limit": {
		"id": "foreign_limit",
		"name": "Ограничение легионеров",
		"effect": "Максимум легионеров в составе",
		"impact": "negative",
		"value": 5
	},
	"stadium_requirements": {
		"id": "stadium_requirements",
		"name": "Требования к стадионам",
		"effect": "Минимальные требования к стадиону",
		"impact": "negative",
		"value": 20000
	},
	"financial_fair_play": {
		"id": "financial_fair_play",
		"name": "Финансовый фэйр-плей",
		"effect": "Ограничение убытков клуба",
		"impact": "negative",
		"value": 1000000
	},
	"youth_quota": {
		"id": "youth_quota",
		"name": "Квота на молодёжь",
		"effect": "Минимум молодых игроков в заявке",
		"impact": "neutral",
		"value": 8
	},
	"homegrown_bonus": {
		"id": "homegrown_bonus",
		"name": "Бонус за местных",
		"effect": "Налоговые льготы за местных игроков",
		"impact": "positive",
		"value": 10
	}
}

# Negotiation Approaches
const NEGOTIATION_APPROACHES = [
	{"id": "aggressive", "name": "Агрессивный", "success_mod": -0.2, "relationship_mod": -10},
	{"id": "diplomatic", "name": "Дипломатичный", "success_mod": 0.1, "relationship_mod": 5},
	{"id": "compromise", "name": "Компромисс", "success_mod": 0.0, "relationship_mod": 0},
	{"id": "collaborative", "name": "Партнёрский", "success_mod": 0.15, "relationship_mod": 8},
	{"id": "firm", "name": "Твёрдый", "success_mod": -0.1, "relationship_mod": -5}
]

func _ready() -> void:
	print("[DiplomacySystem] Initialized")

func initialize_diplomacy(club: Dictionary, world_data: Dictionary) -> void:
	diplomacy_data = {
		"club_state_relations": {},
		"active_deals": [],
		"deal_history": [],
		"regulations": _get_default_regulations(),
		"pending_negotiations": []
	}
	
	# Initialize relations with all parties
	var parties = world_data.get("political_parties", [])
	for party in parties:
		diplomacy_data["club_state_relations"][party["id"]] = randi_range(30, 70)
	
	print("[DiplomacySystem] Diplomacy initialized for %s" % club.get("name", "Unknown"))

func _get_default_regulations() -> Array[Dictionary]:
	var regulations: Array[Dictionary] = []
	
	# Start with some basic regulations active
	regulations.append({
		"id": "youth_quota",
		"active": true,
		"value": REGULATION_TYPES["youth_quota"]["value"],
		"start_date": TimeSystem.get_formatted_date()
	})
	
	return regulations

func get_relationship(party_id: String) -> int:
	return diplomacy_data["club_state_relations"].get(party_id, 50)

func modify_relationship(party_id: String, change: int, reason: String = "") -> void:
	if not diplomacy_data["club_state_relations"].has(party_id):
		diplomacy_data["club_state_relations"][party_id] = 50
	
	diplomacy_data["club_state_relations"][party_id] = clamp(
		diplomacy_data["club_state_relations"][party_id] + change, 0, 100
	)
	
	relationship_changed.emit(party_id, change)
	print("[DiplomacySystem] Relationship with %s changed: %+d (%s)" % [party_id, change, reason])

func propose_deal(deal_type: String, party_id: String) -> Dictionary:
	if not DEAL_TYPES.has(deal_type):
		return {}
	
	var deal_template = DEAL_TYPES[deal_type]
	var current_relationship = get_relationship(party_id)
	
	# Check requirements
	if current_relationship < deal_template["requirements"]["relationship"]:
		return {
			"success": false,
			"reason": "Недостаточный уровень отношений"
		}
	
	var deal: Dictionary = {
		"id": Time.get_ticks_usec(),
		"type": deal_type,
		"name": deal_template["name"],
		"party_id": party_id,
		"value": deal_template["value"],
		"frequency": deal_template["frequency"],
		"status": "pending",
		"proposal_date": TimeSystem.get_formatted_date(),
		"description": deal_template["description"]
	}
	
	diplomacy_data["pending_negotiations"].append(deal)
	return deal

func negotiate_deal(deal_id: int, approach: String) -> Dictionary:
	var deal: Dictionary = {}
	var deal_index = -1
	
	for i in range(len(diplomacy_data["pending_negotiations"])):
		if diplomacy_data["pending_negotiations"][i]["id"] == deal_id:
			deal = diplomacy_data["pending_negotiations"][i]
			deal_index = i
			break
	
	if deal.is_empty():
		return {"success": false, "reason": "Deal not found"}
	
	# Find approach modifier
	var approach_mod = NEGOTIATION_APPROACHES[0]
	for app in NEGOTIATION_APPROACHES:
		if app["id"] == approach:
			approach_mod = app
			break
	
	# Calculate success chance
	var base_chance = 0.5
	var relationship_bonus = get_relationship(deal["party_id"]) / 100.0 * 0.3
	var success_chance = base_chance + relationship_bonus + approach_mod["success_mod"]
	
	var success = randf() < success_chance
	
	if success:
		deal["status"] = "active"
		deal["approved_date"] = TimeSystem.get_formatted_date()
		
		diplomacy_data["active_deals"].append(deal)
		
		# Apply deal benefits
		_apply_deal_benefits(deal)
		
		modify_relationship(deal["party_id"], 5, "Deal approved: %s" % deal["name"])
	else:
		deal["status"] = "rejected"
		modify_relationship(deal["party_id"], approach_mod["relationship_mod"], "Deal rejected")
	
	# Remove from pending
	if deal_index >= 0:
		diplomacy_data["pending_negotiations"].remove_at(deal_index)
	
	diplomacy_data["deal_history"].append(deal.duplicate())
	
	negotiation_completed.emit(success, deal)
	
	print("[DiplomacySystem] Deal negotiation %s: %s" % ["successful" if success else "failed", deal["name"]])
	
	return {
		"success": success,
		"deal": deal,
		"reason": "" if success else "Переговоры провалились"
	}

func _apply_deal_benefits(deal: Dictionary) -> void:
	match deal["type"]:
		"subsidy":
			EconomySystem.add_income(deal["value"], "government_subsidy")
		"investment":
			EconomySystem.add_income(deal["value"], "government_investment")
		"sponsorship":
			EconomySystem.add_income(deal["value"], "government_sponsorship")
		"youth_program":
			# Boost youth academy
			pass
		"media_deal":
			EconomySystem.add_income(deal["value"], "media_deal")
	
	deal_signed.emit(deal)

func lobby_regulation_change(regulation_id: String, desired_change: String, approach: String) -> Dictionary:
	if not REGULATION_TYPES.has(regulation_id):
		return {"success": false, "reason": "Invalid regulation"}
	
	var ruling_party = PoliticalSystem.get_ruling_party()
	if ruling_party.is_empty():
		return {"success": false, "reason": "No ruling party"}
	
	var relationship = get_relationship(ruling_party["id"])
	var approach_mod = _get_approach_modifier(approach)
	
	var success_chance = (relationship / 100.0) * 0.5 + 0.2 + approach_mod["success_mod"]
	var success = randf() < success_chance
	
	if success:
		_update_regulation(regulation_id, desired_change)
		modify_relationship(ruling_party["id"], 3, "Regulation lobbied successfully")
	else:
		modify_relationship(ruling_party["id"], approach_mod["relationship_mod"], "Regulation lobby failed")
	
	return {
		"success": success,
		"regulation": regulation_id,
		"change": desired_change
	}

func _get_approach_modifier(approach: String) -> Dictionary:
	for app in NEGOTIATION_APPROACHES:
		if app["id"] == approach:
			return app
	return NEGOTIATION_APPROACHES[0]

func _update_regulation(regulation_id: String, change: String) -> void:
	for reg in diplomacy_data["regulations"]:
		if reg["id"] == regulation_id:
			match change:
				"increase":
					reg["value"] = int(reg["value"] * 1.2)
				"decrease":
					reg["value"] = int(reg["value"] * 0.8)
				"remove":
					reg["active"] = false
			regulation_changed.emit(reg)
			break

func get_active_deals() -> Array[Dictionary]:
	return diplomacy_data["active_deals"].duplicate(true)

func get_pending_negotiations() -> Array[Dictionary]:
	return diplomacy_data["pending_negotiations"].duplicate(true)

func get_active_regulations() -> Array[Dictionary]:
	return diplomacy_data["regulations"].filter(func(r): return r.get("active", false))

func get_available_deals() -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	
	for deal_type in DEAL_TYPES:
		var template = DEAL_TYPES[deal_type]
		available.append({
			"id": deal_type,
			"name": template["name"],
			"value": template["value"],
			"frequency": template["frequency"],
			"requirements": template["requirements"],
			"description": template["description"]
		})
	
	return available

func get_diplomacy_data() -> Dictionary:
	return diplomacy_data.duplicate(true)

func restore_diplomacy_data(data: Dictionary) -> void:
	diplomacy_data = data.duplicate(true)

func get_relationship_status(party_id: String) -> String:
	var rel = get_relationship(party_id)
	if rel >= 80:
		return "excellent"
	elif rel >= 60:
		return "good"
	elif rel >= 40:
		return "neutral"
	elif rel >= 20:
		return "poor"
	else:
		return "hostile"

func calculate_club_influence() -> float:
	var total_relationship = 0
	var count = 0
	
	for party_id in diplomacy_data["club_state_relations"]:
		total_relationship += diplomacy_data["club_state_relations"][party_id]
		count += 1
	
	if count == 0:
		return 0.0
	
	var avg_relationship = total_relationship / count
	var deal_bonus = len(diplomacy_data["active_deals"]) * 5
	
	return clampf((avg_relationship + deal_bonus) / 100.0, 0, 1)

def process_weekly_deals() -> void:
	for deal in diplomacy_data["active_deals"]:
		if deal["frequency"] == "weekly":
			_apply_deal_benefits(deal)
