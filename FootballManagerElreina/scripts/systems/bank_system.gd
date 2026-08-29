class_name BankSystem
extends Node

## Football Manager: Elreina Edition - Bank System
## Manages banking operations, loans, deposits, and credit ratings

# Signals
signal loan_approved(loan: Dictionary)
signal loan_rejected(reason: String)
signal deposit_created(deposit: Dictionary)
signal credit_rating_changed(old_rating: String, new_rating: String)
signal bankruptcy_warning(level: int)

# Bank Data
var bank_data: Dictionary = {
	"accounts": {
		"main": 0,
		"reserve": 0,
		"escrow": 0
	},
	"loans": [],
	"deposits": [],
	"credit_rating": "C",
	"credit_history": [],
	"bank_relationships": {},
	"financial_health": 50
}

# Bank Products
const LOAN_PRODUCTS = {
	"short_term": {
		"id": "short_term",
		"name": "Краткосрочный кредит",
		"min_amount": 10000,
		"max_amount": 500000,
		"interest_rate": 0.05,
		"duration_weeks": 13,
		"requirements": {"credit_rating": "CCC"},
		"processing_fee": 0.02
	},
	"medium_term": {
		"id": "medium_term",
		"name": "Среднесрочный кредит",
		"min_amount": 50000,
		"max_amount": 2000000,
		"interest_rate": 0.07,
		"duration_weeks": 26,
		"requirements": {"credit_rating": "B"},
		"processing_fee": 0.025
	},
	"long_term": {
		"id": "long_term",
		"name": "Долгосрочный кредит",
		"min_amount": 100000,
		"max_amount": 5000000,
		"interest_rate": 0.10,
		"duration_weeks": 52,
		"requirements": {"credit_rating": "BB"},
		"processing_fee": 0.03
	},
	"investment": {
		"id": "investment",
		"name": "Инвестиционный кредит",
		"min_amount": 500000,
		"max_amount": 10000000,
		"interest_rate": 0.12,
		"duration_weeks": 104,
		"requirements": {"credit_rating": "BBB"},
		"processing_fee": 0.035
	}
}

const DEPOSIT_PRODUCTS = {
	"savings": {
		"id": "savings",
		"name": "Накопительный счёт",
		"min_amount": 10000,
		"interest_rate": 0.02,
		"duration_weeks": 13,
		"withdraw_penalty": 0.01
	},
	"fixed_3m": {
		"id": "fixed_3m",
		"name": "Депозит 3 месяца",
		"min_amount": 50000,
		"interest_rate": 0.035,
		"duration_weeks": 13,
		"withdraw_penalty": 0.02
	},
	"fixed_6m": {
		"id": "fixed_6m",
		"name": "Депозит 6 месяцев",
		"min_amount": 100000,
		"interest_rate": 0.05,
		"duration_weeks": 26,
		"withdraw_penalty": 0.03
	},
	"fixed_1y": {
		"id": "fixed_1y",
		"name": "Депозит 1 год",
		"min_amount": 250000,
		"interest_rate": 0.07,
		"duration_weeks": 52,
		"withdraw_penalty": 0.05
	}
}

# Credit Rating Scale
const CREDIT_RATINGS = ["D", "C", "CCC", "CC", "C", "B", "BB", "BBB", "A", "AA", "AAA"]

func _ready() -> void:
	print("[BankSystem] Initialized")

func initialize_bank(club: Dictionary) -> void:
	var finances = club.get("finances", {})
	
	bank_data = {
		"accounts": {
			"main": finances.get("balance", 1000000),
			"reserve": 0,
			"escrow": 0
		},
		"loans": [],
		"deposits": [],
		"credit_rating": "C",
		"credit_history": [],
		"bank_relationships": {},
		"financial_health": 50
	}
	
	_update_credit_rating()
	print("[BankSystem] Bank initialized for %s" % club.get("name", "Unknown"))

func apply_for_loan(product_id: String, amount: int) -> Dictionary:
	if not LOAN_PRODUCTS.has(product_id):
		return {"approved": false, "reason": "Invalid loan product"}
	
	var product = LOAN_PRODUCTS[product_id]
	
	# Check amount limits
	if amount < product["min_amount"] or amount > product["max_amount"]:
		return {"approved": false, "reason": "Amount outside limits"}
	
	# Check credit rating requirement
	var required_rating = _get_rating_index(product["requirements"]["credit_rating"])
	var current_rating = _get_rating_index(bank_data["credit_rating"])
	
	if current_rating < required_rating:
		return {
			"approved": false, 
			"reason": "Credit rating too low (need %s)" % product["requirements"]["credit_rating"]
		}
	
	# Calculate terms
	var processing_fee = amount * product["processing_fee"]
	var total_repayment = amount * (1 + product["interest_rate"])
	var weekly_payment = total_repayment / product["duration_weeks"]
	
	# Approval chance based on financial health
	var approval_chance = 0.5 + (bank_data["financial_health"] / 100.0) * 0.4
	var approved = randf() < approval_chance
	
	if approved:
		var loan: Dictionary = {
			"id": Time.get_ticks_usec(),
			"product_id": product_id,
			"product_name": product["name"],
			"principal": amount,
			"processing_fee": processing_fee,
			"total_repayment": total_repayment,
			"interest_rate": product["interest_rate"],
			"duration_weeks": product["duration_weeks"],
			"weeks_remaining": product["duration_weeks"],
			"weekly_payment": weekly_payment,
			"start_date": TimeSystem.get_formatted_date(),
			"status": "active",
			"payments_made": 0
		}
		
		# Disburse loan
		bank_data["accounts"]["main"] += amount
		bank_data["accounts"]["main"] -= processing_fee
		
		bank_data["loans"].append(loan)
		
		loan_approved.emit(loan)
		_update_credit_rating()
		
		print("[BankSystem] Loan approved: %s, Amount=%d" % [product["name"], amount])
		return {"approved": true, "loan": loan}
	else:
		loan_rejected.emit("Application declined")
		print("[BankSystem] Loan rejected: %s" % product["name"])
		return {"approved": false, "reason": "Application declined"}

func create_deposit(product_id: String, amount: int) -> bool:
	if not DEPOSIT_PRODUCTS.has(product_id):
		return false
	
	var product = DEPOSIT_PRODUCTS[product_id]
	
	if amount < product["min_amount"]:
		return false
	
	if bank_data["accounts"]["main"] < amount:
		return false
	
	# Withdraw from main account
	bank_data["accounts"]["main"] -= amount
	
	var deposit: Dictionary = {
		"id": Time.get_ticks_usec(),
		"product_id": product_id,
		"product_name": product["name"],
		"principal": amount,
		"interest_rate": product["interest_rate"],
		"duration_weeks": product["duration_weeks"],
		"weeks_remaining": product["duration_weeks"],
		"start_date": TimeSystem.get_formatted_date(),
		"maturity_value": amount * (1 + product["interest_rate"]),
		"status": "active"
	}
	
	bank_data["deposits"].append(deposit)
	deposit_created.emit(deposit)
	
	print("[BankSystem] Deposit created: %s, Amount=%d" % [product["name"], amount])
	return true

func process_weekly_banking() -> void:
	# Process loan payments
	for loan in bank_data["loans"]:
		if loan["status"] == "active":
			loan["weeks_remaining"] -= 1
			loan["payments_made"] += 1
			
			# Deduct payment
			bank_data["accounts"]["main"] -= loan["weekly_payment"]
			
			# Check if paid off
			if loan["weeks_remaining"] <= 0:
				loan["status"] = "completed"
				print("[BankSystem] Loan completed: ID %d" % loan["id"])
	
	# Process deposit interest
	for deposit in bank_data["deposits"]:
		if deposit["status"] == "active":
			deposit["weeks_remaining"] -= 1
			
			# Accrue weekly interest
			var weekly_interest = deposit["principal"] * (deposit["interest_rate"] / deposit["duration_weeks"])
			bank_data["accounts"]["main"] += weekly_interest
			
			# Check if matured
			if deposit["weeks_remaining"] <= 0:
				deposit["status"] = "matured"
				bank_data["accounts"]["main"] += deposit["principal"]
				print("[BankSystem] Deposit matured: ID %d" % deposit["id"])
	
	# Update financial health
	_update_financial_health()
	_update_credit_rating()

func _update_financial_health() -> void:
	var balance = bank_data["accounts"]["main"]
	var total_debt = 0
	for loan in bank_data["loans"]:
		if loan["status"] == "active":
			total_debt += loan["weekly_payment"] * loan["weeks_remaining"]
	
	var debt_ratio = total_debt / max(1, balance + total_debt)
	
	# Health score 0-100
	bank_data["financial_health"] = clampi(
		int(100 - (debt_ratio * 100)),
		0, 100
	)

func _update_credit_rating() -> void:
	var balance = bank_data["accounts"]["main"]
	var total_deposits = 0
	for deposit in bank_data["deposits"]:
		if deposit["status"] == "active":
			total_deposits += deposit["principal"]
	
	var net_worth = balance + total_deposits
	var active_loans = len(bank_data["loans"].filter(func(l): return l["status"] == "active"))
	
	# Calculate rating based on net worth and debt management
	var rating_index = 0
	
	if net_worth >= 10000000 and active_loans <= 2:
		rating_index = 10  # AAA
	elif net_worth >= 5000000 and active_loans <= 3:
		rating_index = 9  # AA
	elif net_worth >= 2000000 and active_loans <= 4:
		rating_index = 8  # A
	elif net_worth >= 1000000:
		rating_index = 7  # BBB
	elif net_worth >= 500000:
		rating_index = 6  # BB
	elif net_worth >= 100000:
		rating_index = 5  # B
	elif net_worth >= 0:
		rating_index = 4  # C
	elif net_worth >= -500000:
		rating_index = 3  # CC
	elif net_worth >= -1000000:
		rating_index = 2  # CCC
	elif net_worth >= -2000000:
		rating_index = 1  # C
	else:
		rating_index = 0  # D
	
	var old_rating = bank_data["credit_rating"]
	var new_rating = CREDIT_RATINGS[rating_index]
	
	if old_rating != new_rating:
		bank_data["credit_rating"] = new_rating
		bank_data["credit_history"].append({
			"rating": new_rating,
			"date": TimeSystem.get_formatted_date(),
			"net_worth": net_worth
		})
		credit_rating_changed.emit(old_rating, new_rating)
		print("[BankSystem] Credit rating changed: %s -> %s" % [old_rating, new_rating])

func _get_rating_index(rating: String) -> int:
	for i in range(len(CREDIT_RATINGS)):
		if CREDIT_RATINGS[i] == rating:
			return i
	return 0

func get_available_loans() -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	var current_rating = _get_rating_index(bank_data["credit_rating"])
	
	for product_id in LOAN_PRODUCTS:
		var product = LOAN_PRODUCTS[product_id]
		var required_rating = _get_rating_index(product["requirements"]["credit_rating"])
		
		if current_rating >= required_rating:
			available.append({
				"id": product_id,
				"name": product["name"],
				"min_amount": product["min_amount"],
				"max_amount": product["max_amount"],
				"interest_rate": product["interest_rate"],
				"duration_weeks": product["duration_weeks"],
				"processing_fee": product["processing_fee"]
			})
	
	return available

func get_available_deposits() -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	
	for product_id in DEPOSIT_PRODUCTS:
		var product = DEPOSIT_PRODUCTS[product_id]
		available.append({
			"id": product_id,
			"name": product["name"],
			"min_amount": product["min_amount"],
			"interest_rate": product["interest_rate"],
			"duration_weeks": product["duration_weeks"]
		})
	
	return available

func get_account_summary() -> Dictionary:
	var total_assets = bank_data["accounts"]["main"] + bank_data["accounts"]["reserve"]
	var total_deposits = 0
	for deposit in bank_data["deposits"]:
		if deposit["status"] == "active":
			total_deposits += deposit["principal"]
	
	var total_liabilities = 0
	for loan in bank_data["loans"]:
		if loan["status"] == "active":
			total_liabilities += loan["weekly_payment"] * loan["weeks_remaining"]
	
	return {
		"main_account": bank_data["accounts"]["main"],
		"reserve_account": bank_data["accounts"]["reserve"],
		"escrow_account": bank_data["accounts"]["escrow"],
		"total_assets": total_assets + total_deposits,
		"total_deposits": total_deposits,
		"total_liabilities": total_liabilities,
		"net_worth": total_assets + total_deposits - total_liabilities,
		"active_loans": len(bank_data["loans"].filter(func(l): return l["status"] == "active")),
		"active_deposits": len(bank_data["deposits"].filter(func(d): return d["status"] == "active")),
		"credit_rating": bank_data["credit_rating"],
		"financial_health": bank_data["financial_health"]
	}

func get_bank_data() -> Dictionary:
	return bank_data.duplicate(true)

func restore_bank_data(data: Dictionary) -> void:
	bank_data = data.duplicate(true)

func get_credit_rating() -> String:
	return bank_data["credit_rating"]

func can_afford(amount: int) -> bool:
	return bank_data["accounts"]["main"] >= amount

func transfer_to_reserve(amount: int) -> bool:
	if bank_data["accounts"]["main"] >= amount:
		bank_data["accounts"]["main"] -= amount
		bank_data["accounts"]["reserve"] += amount
		return true
	return false

func transfer_from_reserve(amount: int) -> bool:
	if bank_data["accounts"]["reserve"] >= amount:
		bank_data["accounts"]["reserve"] -= amount
		bank_data["accounts"]["main"] += amount
		return true
	return false

def get_loan_by_id(id: int) -> Dictionary:
	for loan in bank_data["loans"]:
		if loan["id"] == id:
			return loan.duplicate(true)
	return {}

func get_deposit_by_id(id: int) -> Dictionary:
	for deposit in bank_data["deposits"]:
		if deposit["id"] == id:
			return deposit.duplicate(true)
	return {}
