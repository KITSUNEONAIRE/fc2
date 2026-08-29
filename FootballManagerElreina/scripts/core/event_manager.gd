class_name EventManager
extends Node

## Football Manager: Elreina Edition - Event Manager
## Manages random events, notifications, and game-wide event system

# Signals
signal event_triggered(event: Dictionary)
signal notification_created(notification: Dictionary)
signal decision_required(decision: Dictionary)

# Event Categories
const EVENT_CATEGORIES = {
	"club": "Клубные события",
	"player": "События игроков",
	"league": "Лига и соперники",
	"political": "Политические события",
	"financial": "Финансовые события",
	"media": "Медиа события",
	"fan": "Фанатские события",
	"random": "Случайные события"
}

# Event Database
var event_database: Array[Dictionary] = []

# Active Events
var active_events: Array[Dictionary] = []

# Event History
var event_history: Array[Dictionary] = []

# Notifications Queue
var notifications_queue: Array[Dictionary] = []

func _ready() -> void:
	print("[EventManager] Initialized")
	_initialize_event_database()

func _initialize_event_database() -> void:
	# Club Events
	event_database.append({
		"id": "club_anniversary",
		"category": "club",
		"name": "Юбилей клуба",
		"description": "Клуб отмечает годовщину основания",
		"probability": 0.02,
		"effects": {"fan_morale": 10, "reputation": 5},
		"choices": [
			{"text": "Организовать праздник", "effect": {"fan_morale": 15, "cost": 50000}},
			{"text": "Скромно отметить", "effect": {"fan_morale": 5, "cost": 10000}}
		]
	})
	
	event_database.append({
		"id": "stadium_upgrade",
		"category": "club",
		"name": "Возможность улучшения стадиона",
		"description": "Появилась возможность улучшить стадион",
		"probability": 0.03,
		"effects": {},
		"choices": [
			{"text": "Улучшить трибуны", "effect": {"capacity": 5000, "cost": 500000}},
			{"text": "Улучшить VIP-зоны", "effect": {"income": 10000, "cost": 300000}},
			{"text": "Отложить", "effect": {}}
		]
	})
	
	# Player Events
	event_database.append({
		"id": "player_birthday",
		"category": "player",
		"name": "День рождения игрока",
		"description": "У ключевого игрока день рождения",
		"probability": 0.05,
		"effects": {"morale": 5},
		"choices": [
			{"text": "Подарить подарок", "effect": {"morale": 10, "cost": 5000}},
			{"text": "Поздравить лично", "effect": {"morale": 5, "cost": 0}},
			{"text": "Игнорировать", "effect": {"morale": -5}}
		]
	})
	
	event_database.append({
		"id": "player_contract_demand",
		"category": "player",
		"name": "Требования по контракту",
		"description": "Игрок требует улучшения контракта",
		"probability": 0.04,
		"effects": {},
		"choices": [
			{"text": "Выполнить требования", "effect": {"wage_increase": true, "morale": 10}},
			{"text": "Переговоры", "effect": {"negotiation": true}},
			{"text": "Отказать", "effect": {"morale": -15, "transfer_request": true}}
		]
	})
	
	event_database.append({
		"id": "player_injury_crisis",
		"category": "player",
		"name": "Травматический кризис",
		"description": "Несколько игроков получили травмы",
		"probability": 0.02,
		"effects": {"injuries": 3},
		"choices": [
			{"text": "Усилить медицинский штаб", "effect": {"cost": 100000, "injury_recovery": 0.8}},
			{"text": "Купить игроков", "effect": {"transfer_budget_needed": true}},
			{"text": "Использовать молодёжь", "effect": {"youth_promotion": true}}
		]
	})
	
	# League Events
	event_database.append({
		"id": "league_expansion",
		"category": "league",
		"name": "Расширение лиги",
		"description": "Лига планирует расширение",
		"probability": 0.01,
		"effects": {},
		"choices": [
			{"text": "Поддержать", "effect": {"reputation": 5}},
			{"text": "Против", "effect": {"reputation": -3}}
		]
	})
	
	event_database.append({
		"id": "rival_struggles",
		"category": "league",
		"name": "Проблемы соперника",
		"description": "Главный соперник испытывает трудности",
		"probability": 0.03,
		"effects": {"opponent_weakness": true},
		"choices": [
			{"text": "Использовать преимущество", "effect": {"next_match_bonus": 5}},
			{"text": "Сохранять уважение", "effect": {"reputation": 3}}
		]
	})
	
	# Political Events
	event_database.append({
		"id": "government_grant",
		"category": "political",
		"name": "Государственный грант",
		"description": "Доступен государственный грант для клубов",
		"probability": 0.02,
		"effects": {},
		"choices": [
			{"text": "Подать заявку", "effect": {"grant_chance": 0.7, "grant_amount": 200000}},
			{"text": "Пропустить", "effect": {}}
		]
	})
	
	event_database.append({
		"id": "new_regulation",
		"category": "political",
		"name": "Новое регулирование",
		"description": "Правительство вводит новые правила для футбола",
		"probability": 0.03,
		"effects": {"regulation_change": true},
		"choices": [
			{"text": "Адаптироваться", "effect": {"compliance_cost": 50000}},
			{"text": "Лоббировать против", "effect": {"lobby_cost": 100000, "success_chance": 0.4}}
		]
	})
	
	# Financial Events
	event_database.append({
		"id": "sponsor_interest",
		"category": "financial",
		"name": "Интерес спонсора",
		"description": "Крупный спонсор интересуется клубом",
		"probability": 0.04,
		"effects": {},
		"choices": [
			{"text": "Встретиться", "effect": {"sponsor_deal_chance": 0.6}},
			{"text": "Через агента", "effect": {"sponsor_deal_chance": 0.4, "better_terms": true}},
			{"text": "Отклонить", "effect": {}}
		]
	})
	
	event_database.append({
		"id": "unexpected_expense",
		"category": "financial",
		"name": "Неожиданные расходы",
		"description": "Внезапные финансовые обязательства",
		"probability": 0.03,
		"effects": {"expense": true},
		"choices": [
			{"text": "Оплатить", "effect": {"cost": randi_range(50000, 200000)}},
			{"text": "Рассрочка", "effect": {"cost": randi_range(60000, 240000), "weekly": true}},
			{"text": "Игнорировать", "effect": {"penalty": true, "reputation": -10}}
		]
	})
	
	# Media Events
	event_database.append({
		"id": "media_interview_request",
		"category": "media",
		"name": "Запрос на интервью",
		"description": "Крупное СМИ хочет взять интервью",
		"probability": 0.05,
		"effects": {},
		"choices": [
			{"text": "Согласиться", "effect": {"reputation_chance": 0.7}},
			{"text": "Отказать", "effect": {"reputation": -2}}
		]
	})
	
	event_database.append({
		"id": "leak_scandal",
		"category": "media",
		"name": "Утечка информации",
		"description": "Конфиденциальная информация утекла в прессу",
		"probability": 0.02,
		"effects": {"scandal": true},
		"choices": [
			{"text": "Признать", "effect": {"reputation": -5, "honesty_bonus": 3}},
			{"text": "Отрицать", "effect": {"reputation": -10, "exposure_risk": 0.5}},
			{"text": "Игнорировать", "effect": {"reputation": -15}}
		]
	})
	
	# Fan Events
	event_database.append({
		"id": "fan_celebration",
		"category": "fan",
		"name": "Фанатское празднование",
		"description": "Фанаты организуют празднование",
		"probability": 0.04,
		"effects": {},
		"choices": [
			{"text": "Присоединиться", "effect": {"fan_morale": 15}},
			{"text": "Благодарность", "effect": {"fan_morale": 8}},
			{"text": "Игнорировать", "effect": {"fan_morale": -5}}
		]
	})
	
	event_database.append({
		"id": "fan_protest",
		"category": "fan",
		"name": "Фанатский протест",
		"description": "Фанаты недовольны положением дел",
		"probability": 0.03,
		"effects": {"protest": true},
		"choices": [
			{"text": "Встретиться с лидерами", "effect": {"resolution_chance": 0.7}},
			{"text": "Публичное обращение", "effect": {"reputation": -5, "calm_chance": 0.5}},
			{"text": "Игнорировать", "effect": {"fan_morale": -20}}
		]
	})
	
	# Random Events
	event_database.append({
		"id": "lucky_discovery",
		"category": "random",
		"name": "Удачная находка",
		"description": "Найден талантливый молодой игрок",
		"probability": 0.02,
		"effects": {"scout_find": true},
		"choices": [
			{"text": "Подписать", "effect": {"cost": 10000, "potential_player": true}},
			{"text": "Наблюдать", "effect": {"more_info": true}},
			{"text": "Пропустить", "effect": {}}
		]
	})
	
	event_database.append({
		"id": "weather_damage",
		"category": "random",
		"name": "Погодные повреждения",
		"description": "Шторм повредил инфраструктуру",
		"probability": 0.01,
		"effects": {"damage": true},
		"choices": [
			{"text": "Срочный ремонт", "effect": {"cost": 100000, "quick": true}},
			{"text": "Страховка", "effect": {"cost": 50000, "delay": true}},
			{"text": "Временное решение", "effect": {"cost": 30000, "quality": -20}}
		]
	})

func check_random_events() -> void:
	for event_template in event_database:
		if randf() < event_template["probability"]:
			trigger_event(event_template)

func trigger_event(event_template: Dictionary) -> void:
	var event: Dictionary = {
		"id": event_template["id"],
		"category": event_template["category"],
		"name": event_template["name"],
		"description": event_template["description"],
		"choices": event_template.get("choices", []),
		"triggered_date": TimeSystem.get_formatted_date(),
		"resolved": false
	}
	
	active_events.append(event)
	event_triggered.emit(event)
	
	print("[EventManager] Event triggered: %s" % event["name"])

func resolve_event(event_id: String, choice_index: int) -> Dictionary:
	var event: Dictionary = {}
	var event_index = -1
	
	for i in range(len(active_events)):
		if active_events[i]["id"] == event_id:
			event = active_events[i]
			event_index = i
			break
	
	if event.is_empty() or choice_index < 0 or choice_index >= len(event["choices"]):
		return {"success": false, "reason": "Invalid event or choice"}
	
	var choice = event["choices"][choice_index]
	var result = {
		"event_id": event_id,
		"choice": choice["text"],
		"effects": choice["effect"]
	}
	
	# Apply effects
	_apply_event_effects(choice["effect"])
	
	# Move to history
	event["resolved"] = true
	event["resolution"] = choice["text"]
	event_history.append(event)
	
	if event_index >= 0:
		active_events.remove_at(event_index)
	
	print("[EventManager] Event resolved: %s -> %s" % [event["name"], choice["text"]])
	return result

func _apply_event_effects(effects: Dictionary) -> void:
	if effects.has("fan_morale"):
		FanSystem.update_morale(effects["fan_morale"], "Event effect")
	
	if effects.has("reputation"):
		MediaSystem.modify_reputation(effects["reputation"], "Event effect")
	
	if effects.has("cost"):
		EconomySystem.add_expense(effects["cost"], "Event expense")
	
	# Add more effect handlers as needed

func create_notification(message: String, type: String = "info", priority: int = 1) -> Dictionary:
	var notification: Dictionary = {
		"id": Time.get_ticks_usec(),
		"message": message,
		"type": type,  # info, warning, error, success
		"priority": priority,
		"created": TimeSystem.get_formatted_date(),
		"read": false
	}
	
	notifications_queue.append(notification)
	notification_created.emit(notification)
	
	return notification

func get_unread_notifications() -> Array[Dictionary]:
	return notifications_queue.filter(func(n): return not n["read"])

func mark_notification_read(notification_id: int) -> void:
	for notification in notifications_queue:
		if notification["id"] == notification_id:
			notification["read"] = true
			break

func clear_old_notifications(days: int = 7) -> int:
	var cleared = 0
	# Simplified - would need proper date comparison
	notifications_queue = notifications_queue.slice(-50)  # Keep last 50
	return cleared

func get_active_events() -> Array[Dictionary]:
	return active_events.duplicate(true)

func get_event_history(count: int = 20) -> Array[Dictionary]:
	return event_history.slice(-count).reverse()

func get_events_by_category(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for event in event_database:
		if event["category"] == category:
			result.append(event.duplicate())
	return result

func queue_decision(decision: Dictionary) -> void:
	decision_required.emit(decision)

func process_weekly_events() -> void:
	check_random_events()
	
	# Process any time-based events
	for event in active_events:
		# Check if event has expired
		pass

func get_statistics() -> Dictionary:
	return {
		"total_events_triggered": len(event_history),
		"active_events": len(active_events),
		"unread_notifications": len(notifications_queue.filter(func(n): return not n["read"])),
		"events_by_category": _count_events_by_category()
	}

func _count_events_by_category() -> Dictionary:
	var counts: Dictionary = {}
	for event in event_history:
		var cat = event.get("category", "unknown")
		if not counts.has(cat):
			counts[cat] = 0
		counts[cat] += 1
	return counts
