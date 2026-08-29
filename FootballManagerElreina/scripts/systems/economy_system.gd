class_name EconomySystem
extends Node

## Football Manager: Elreina Edition - Economy System
## Manages club finances, double economy (money + Prestige Points), banking, and sponsorships

# Signals
signal money_changed(amount: int, reason: String)
signal prestige_changed(amount: int, reason: String)
signal financial_report_generated(report: Dictionary)
signal sponsor_deal_signed(deal: Dictionary)
signal loan_taken(loan: Dictionary)
signal bankruptcy_warning(level: int)

# Club Economy Data
var club_economy: Dictionary = {
	"balance": 0,
	"prestige_points": 0,
	"income": {
		"match_day": 0,
		"sponsorship": 0,
		"merchandise": 0,
		"broadcasting": 0,
		"prize_money": 0,
		"player_sales": 0,
		"other": 0
	},
	"expenses": {
		"wages": 0,
		"transfer_fees": 0,
		"facility_maintenance": 0,
		"youth_development": 0,
		"staff_salaries": 0,
		"travel": 0,
		"medical": 0,
		"other": 0
	},
	"budgets": {
		"transfer": 0,
		"wage": 0,
		"weekly": 0
	},
	"loans": [],
	"deposits": [],
	"credit_rating": "C",
	"sponsors": []
}

# Sponsor Tiers
const SPONSOR_TIERS = {
	"bronze": {"min_reputation": 20, "max_value": 50000},
	"silver": {"min_reputation": 40, "max_value": 150000},
	"gold": {"min_reputation": 60, "max_value": 500000},
	"platinum": {"min_reputation": 80, "max_value": 2000000}
}

# Loan Types
const LOAN_TYPES = {
	"short_term": {"max_amount": 500000, "interest_rate": 0.05, "duration_weeks": 13},
	"medium_term": {"max_amount": 2000000, "interest_rate": 0.07, "duration_weeks": 26},
	"long_term": {"max_amount": 5000000, "interest_rate": 0.10, "duration_weeks": 52},
	"investment": {"max_amount": 10000000, "interest_rate": 0.12, "duration_weeks": 104}
}

# Credit Rating Thresholds
const CREDIT_RATING_THRESHOLDS = {
	"AAA": 10000000,
	"AA": 5000000,
	"A": 2000000,
	"BBB": 1000000,
	"BB": 500000,
	"B": 100000,
	"CCC": 0,
	"CC": -500000,
	"C": -1000000,
	"D": -2000000
}

func _ready() -> void:
	print("[EconomySystem] Initialized")

func initialize_club_economy(club: Dictionary) -> void:
	var finances = club.get("finances", {})
	
	club_economy = {
		"balance": finances.get("balance", 1000000),
		"prestige_points": 0,
		"income": {
			"match_day": 0,
			"sponsorship": finances.get("sponsorship_income", 50000),
			"merchandise": 0,
			"broadcasting": 0,
			"prize_money": 0,
			"player_sales": 0,
			"other": 0
		},
		"expenses": {
			"wages": 0,
			"transfer_fees": 0,
			"facility_maintenance": 0,
			"youth_development": 0,
			"staff_salaries": 0,
			"travel": 0,
			"medical": 0,
			"other": 0
		},
		"budgets": {
			"transfer": finances.get("transfer_budget", 500000),
			"wage": finances.get("wage_budget", 100000),
			"weekly": 0
		},
		"loans": [],
		"deposits": [],
		"credit_rating": "C",
		"sponsors": []
	}
	
	_update_credit_rating()
	print("[EconomySystem] Club economy initialized for %s" % club.get("name", "Unknown"))

func add_income(amount: int, category: String) -> void:
	if club_economy["income"].has(category):
		club_economy["income"][category] += amount
	else:
		club_economy["income"]["other"] += amount
	
	club_economy["balance"] += amount
	money_changed.emit(amount, "Income: %s" % category)
	_update_credit_rating()

func add_expense(amount: int, category: String) -> void:
	if club_economy["expenses"].has(category):
		club_economy["expenses"][category] += amount
	else:
		club_economy["expenses"]["other"] += amount
	
	club_economy["balance"] -= amount
	money_changed.emit(-amount, "Expense: %s" % category)
	_update_credit_rating()
	
	if club_economy["balance"] < -1000000:
		bankruptcy_warning.emit(1)
	elif club_economy["balance"] < -5000000:
		bankruptcy_warning.emit(2)

func add_prestige(amount: int, reason: String) -> void:
	club_economy["prestige_points"] += amount
	prestige_changed.emit(amount, reason)
	print("[EconomySystem] Prestige changed: %+d (%s)" % [amount, reason])

func spend_prestige(amount: int, reason: String) -> bool:
	if club_economy["prestige_points"] >= amount:
		club_economy["prestige_points"] -= amount
		prestige_changed.emit(-amount, reason)
		return true
	return false

func process_weekly_finances(club: Dictionary) -> void:
	var weekly_income = 0
	var weekly_expenses = 0
	
	# Income
	weekly_income += club_economy["income"]["sponsorship"]
	weekly_income += club_economy["income"]["broadcasting"] / 38  # Weekly share
	weekly_income += randi_range(5000, 50000)  # Match day average
	weekly_income += randi_range(2000, 20000)  # Merchandise
	
	# Expenses
	var squad = club.get("squad", [])
	var total_wages = 0
	for player in squad:
		total_wages += player.get("contract", {}).get("weekly_wage", 0)
	
	weekly_expenses += total_wages
	weekly_expenses += randi_range(10000, 50000)  # Facility maintenance
	weekly_expenses += randi_range(5000, 20000)  # Staff salaries
	weekly_expenses += randi_range(2000, 10000)  # Travel
	weekly_expenses += randi_range(1000, 5000)  # Medical
	
	# Process
	add_income(weekly_income, "weekly_total")
	add_expense(weekly_expenses, "weekly_total")
	
	club_economy["budgets"]["weekly"] = weekly_income - weekly_expenses
	
	# Process loans
	_process_loan_payments()
	_process_deposits()
	
	print("[EconomySystem] Weekly finances processed: Income=%d, Expenses=%d" % [weekly_income, weekly_expenses])

func _process_loan_payments() -> void:
	var loans_to_remove: Array[int] = []
	
	for i in range(len(club_economy["loans"])):
		var loan = club_economy["loans"][i]
		loan["weeks_remaining"] -= 1
		
		var weekly_payment = loan["weekly_payment"]
		add_expense(int(weekly_payment), "loan_payment")
		
		if loan["weeks_remaining"] <= 0:
			loans_to_remove.append(i)
	
	# Remove completed loans (in reverse order to avoid index issues)
	for i in range(len(loans_to_remove) - 1, -1, -1):
		club_economy["loans"].remove_at(loans_to_remove[i])

func _process_deposits() -> void:
	for deposit in club_economy["deposits"]:
		var interest = deposit["amount"] * (deposit["interest_rate"] / 52)  # Weekly interest
		add_income(int(interest), "deposit_interest")

func take_loan(loan_type: String) -> Dictionary:
	if not LOAN_TYPES.has(loan_type):
		push_error("[EconomySystem] Invalid loan type: %s" % loan_type)
		return {}
	
	var config = LOAN_TYPES[loan_type]
	var max_affordable = int(club_economy["balance"] * 0.5 + config["max_amount"] * 0.5)
	var amount = min(config["max_amount"], max_affordable)
	
	var total_repayment = amount * (1 + config["interest_rate"])
	var weekly_payment = total_repayment / config["duration_weeks"]
	
	var loan: Dictionary = {
		"id": Time.get_ticks_usec(),
		"type": loan_type,
		"amount": amount,
		"interest_rate": config["interest_rate"],
		"total_repayment": total_repayment,
		"weekly_payment": weekly_payment,
		"duration_weeks": config["duration_weeks"],
		"weeks_remaining": config["duration_weeks"],
		"start_date": TimeSystem.get_formatted_date(),
		"end_date": ""
	}
	
	club_economy["balance"] += amount
	club_economy["loans"].append(loan)
	
	loan_taken.emit(loan)
	_update_credit_rating()
	
	print("[EconomySystem] Loan taken: %s, Amount=%d, Weekly=%d" % [loan_type, amount, int(weekly_payment)])
	return loan

func make_deposit(amount: int, duration_weeks: int, interest_rate: float) -> bool:
	if club_economy["balance"] < amount:
		return false
	
	club_economy["balance"] -= amount
	
	var deposit: Dictionary = {
		"id": Time.get_ticks_usec(),
		"amount": amount,
		"interest_rate": interest_rate,
		"duration_weeks": duration_weeks,
		"start_date": TimeSystem.get_formatted_date(),
		"weeks_remaining": duration_weeks
	}
	
	club_economy["deposits"].append(deposit)
	
	print("[EconomySystem] Deposit made: Amount=%d, Rate=%.2f%%, Duration=%d weeks" % [
		amount, interest_rate * 100, duration_weeks
	])
	return true

func sign_sponsor_deal(tier: String, value: int, duration_years: int) -> Dictionary:
	if not SPONSOR_TIERS.has(tier):
		return {}
	
	var reputation = club_economy.get("reputation", {}).get("national", 50)
	if reputation < SPONSOR_TIERS[tier]["min_reputation"]:
		return {}
	
	var deal: Dictionary = {
		"id": Time.get_ticks_usec(),
		"tier": tier,
		"value": value,
		"weekly_value": value / 52,
		"duration_years": duration_years,
		"start_date": TimeSystem.get_formatted_date(),
		"end_date": "",
		"active": true
	}
	
	club_economy["sponsors"].append(deal)
	club_economy["income"]["sponsorship"] += deal["weekly_value"]
	
	sponsor_deal_signed.emit(deal)
	
	print("[EconomySystem] Sponsor deal signed: %s, Value=%d/year" % [tier, value])
	return deal

func _update_credit_rating() -> void:
	var balance = club_economy["balance"]
	var new_rating = "D"
	
	for rating in CREDIT_RATING_THRESHOLDS:
		if balance >= CREDIT_RATING_THRESHOLDS[rating]:
			new_rating = rating
			break
	
	if new_rating != club_economy["credit_rating"]:
		print("[EconomySystem] Credit rating updated: %s -> %s" % [club_economy["credit_rating"], new_rating])
		club_economy["credit_rating"] = new_rating

func get_financial_report() -> Dictionary:
	var total_income = 0
	for key in club_economy["income"]:
		total_income += club_economy["income"][key]
	
	var total_expenses = 0
	for key in club_economy["expenses"]:
		total_expenses += club_economy["expenses"][key]
	
	var profit = total_income - total_expenses
	
	return {
		"balance": club_economy["balance"],
		"prestige_points": club_economy["prestige_points"],
		"total_income": total_income,
		"total_expenses": total_expenses,
		"profit": profit,
		"credit_rating": club_economy["credit_rating"],
		"weekly_budget": club_economy["budgets"]["weekly"],
		"transfer_budget": club_economy["budgets"]["transfer"],
		"wage_budget": club_economy["budgets"]["wage"],
		"num_loans": len(club_economy["loans"]),
		"num_sponsors": len(club_economy["sponsors"]),
		"income_breakdown": club_economy["income"].duplicate(),
		"expense_breakdown": club_economy["expenses"].duplicate()
	}

func get_economy_data() -> Dictionary:
	return club_economy.duplicate(true)

func restore_economy_data(data: Dictionary) -> void:
	club_economy = data.duplicate(true)
	_update_credit_rating()

func get_available_loan_types() -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	for type_id in LOAN_TYPES:
		var config = LOAN_TYPES[type_id]
		available.append({
			"id": type_id,
			"name": _get_loan_type_name(type_id),
			"max_amount": config["max_amount"],
			"interest_rate": config["interest_rate"],
			"duration_weeks": config["duration_weeks"]
		})
	return available

func _get_loan_type_name(type_id: String) -> String:
	var names = {
		"short_term": "Краткосрочный (13 недель)",
		"medium_term": "Среднесрочный (26 недель)",
		"long_term": "Долгосрочный (52 недели)",
		"investment": "Инвестиционный (104 недели)"
	}
	return names.get(type_id, type_id)

func can_afford_transfer(transfer_fee: int, weekly_wage: int) -> bool:
	var max_transfer = club_economy["budgets"]["transfer"]
	var max_wage = club_economy["budgets"]["wage"]
	
	return transfer_fee <= max_transfer and weekly_wage <= max_wage

func process_transfer(transfer_fee: int, weekly_wage: int, is_sale: bool) -> void:
	if is_sale:
		club_economy["budgets"]["transfer"] += transfer_fee
		club_economy["balance"] += transfer_fee
		add_income(transfer_fee, "player_sales")
	else:
		club_economy["budgets"]["transfer"] -= transfer_fee
		club_economy["balance"] -= transfer_fee
		add_expense(transfer_fee, "transfer_fees")
	
	# Wage impact is handled separately in squad management

func get_prestige_shop_items() -> Array[Dictionary]:
	return [
		{"id": "player_development", "name": "Развитие игрока", "cost": 50, "effect": "+5% к росту навыков"},
		{"id": "facility_upgrade", "name": "Улучшение базы", "cost": 150, "effect": "+10 к качеству тренировок"},
		{"id": "youth_academy", "name": "Академия молодёжи", "cost": 200, "effect": "+15 к скаутингу"},
		{"id": "political_influence", "name": "Политическое влияние", "cost": 100, "effect": "+20 к отношениям"},
		{"id": "fan_morale", "name": "Мораль фанатов", "cost": 60, "effect": "+25 к поддержке"},
		{"id": "media_relations", "name": "Связи со СМИ", "cost": 80, "effect": "+15 к репутации"},
		{"id": "medical_equipment", "name": "Медоборудование", "cost": 120, "effect": "-20% к времени восстановления"},
		{"id": "security_upgrade", "name": "Безопасность", "cost": 90, "effect": "-30% к инцидентам"},
		{"id": "scouting_network", "name": "Скаутская сеть", "cost": 110, "effect": "+25 к поиску талантов"},
		{"id": "brand_boost", "name": "Бренд клуба", "cost": 180, "effect": "+20 к привлекательности"}
	]

func purchase_prestige_item(item_id: String) -> bool:
	var items = get_prestige_shop_items()
	var item: Dictionary = {}
	
	for i in items:
		if i["id"] == item_id:
			item = i
			break
	
	if item.is_empty():
		return false
	
	if spend_prestige(item["cost"], "Purchase: %s" % item["name"]):
		print("[EconomySystem] Purchased prestige item: %s" % item["name"])
		return true
	
	return false
