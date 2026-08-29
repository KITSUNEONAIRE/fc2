class_name MediaSystem
extends Node

## Football Manager: Elreina Edition - Media System
## Manages newspapers, bloggers, press conferences, and media relations

# Signals
signal news_published(news_item: Dictionary)
signal press_conference_started(conference: Dictionary)
signal reputation_changed(change: int, reason: String)
signal rumor_spread(rumor: Dictionary)

# Media Outlets
var media_outlets: Array[Dictionary] = []

# News Articles
var news_history: Array[Dictionary] = []

# Press Conferences
var active_conference: Dictionary = {}

# Club Reputation
var club_reputation: Dictionary = {
	"overall": 50,
	"with_fans": 50,
	"with_board": 50,
	"with_media": 50,
	"with_players": 50
}

# Rumors
var active_rumors: Array[Dictionary] = []

func _ready() -> void:
	print("[MediaSystem] Initialized")
	_initialize_media_outlets()

func _initialize_media_outlets() -> void:
	media_outlets = [
		{
			"id": "sports_times",
			"name": "The Sports Times",
			"type": "newspaper",
			"credibility": 85,
			"reach": 90,
			"style": "serious",
			"bias": 0,
			"description": "Серьёзное спортивное издание"
		},
		{
			"id": "daily_football",
			"name": "Daily Football",
			"type": "newspaper",
			"credibility": 80,
			"reach": 85,
			"style": "serious",
			"bias": 5,
			"description": "Ежедневная футбольная газета"
		},
		{
			"id": "goal_weekly",
			"name": "Goal Weekly",
			"type": "magazine",
			"credibility": 75,
			"reach": 70,
			"style": "analytical",
			"bias": 0,
			"description": "Аналитический футбольный журнал"
		},
		{
			"id": "elreina_gazzetta",
			"name": "Elreina Gazzetta",
			"type": "newspaper",
			"credibility": 70,
			"reach": 80,
			"style": "pro_home",
			"bias": 15,
			"description": "Про-домашняя газета"
		},
		{
			"id": "the_tabloid",
			"name": "The Tabloid",
			"type": "tabloid",
			"credibility": 40,
			"reach": 95,
			"style": "sensational",
			"bias": -10,
			"description": "Жёлтая пресса"
		},
		{
			"id": "scandal_news",
			"name": "Scandal News",
			"type": "tabloid",
			"credibility": 30,
			"reach": 85,
			"style": "scandalous",
			"bias": -20,
			"description": "Скандалы и сплетни"
		},
		{
			"id": "football_analytics",
			"name": "Football Analytics",
			"type": "online",
			"credibility": 90,
			"reach": 60,
			"style": "analytical",
			"bias": 0,
			"description": "Продвинутая футбольная аналитика"
		},
		{
			"id": "sport_express",
			"name": "Sport Express",
			"type": "newspaper",
			"credibility": 75,
			"reach": 75,
			"style": "balanced",
			"bias": 0,
			"description": "Сбалансированное спортивное издание"
		}
	]
	
	# Add bloggers/influencers
	var bloggers = [
		{"name": "Футбольный Гуру", "followers": 500000, "type": "analyst"},
		{"name": "Инсайдер Футбола", "followers": 350000, "type": "insider"},
		{"name": "Трибуна Фаната", "followers": 200000, "type": "fan"},
		{"name": "Тактический Разбор", "followers": 150000, "type": "tactical"},
		{"name": "Трансферные Слухи", "followers": 400000, "type": "rumor"},
		{"name": "Молодёжный Футбол", "followers": 100000, "type": "youth"},
		{"name": "Женский Футбол", "followers": 120000, "type": "women"},
		{"name": "Ретро Футбол", "followers": 80000, "type": "retro"},
		{"name": "Статистика Футбола", "followers": 180000, "type": "stats"},
		{"name": "Скаут Сеть", "followers": 90000, "type": "scout"},
		{"name": "Футбольные Деньги", "followers": 110000, "type": "finance"},
		{"name": "Академия Футбола", "followers": 70000, "type": "academy"},
		{"name": "Легенды Футбола", "followers": 250000, "type": "legends"},
		{"name": "Футбол 24/7", "followers": 300000, "type": "news"},
		{"name": "Вокруг Мяча", "followers": 160000, "type": "general"},
		{"name": "Честный Футбол", "followers": 140000, "type": "opinion"}
	]
	
	for blogger in bloggers:
		media_outlets.append({
			"id": "blogger_%s" % blogger["name"].hash(),
			"name": blogger["name"],
			"type": "blogger",
			"credibility": randi_range(50, 90),
			"reach": blogger["followers"] / 5000,
			"style": blogger["type"],
			"bias": randi_range(-10, 10),
			"description": "Блогер с %d подписчиками" % blogger["followers"]
		})

func initialize_media() -> void:
	club_reputation = {
		"overall": 50,
		"with_fans": 50,
		"with_board": 50,
		"with_media": 50,
		"with_players": 50
	}
	print("[MediaSystem] Media initialized")

func publish_news(headline: String, content: String, importance: int = 5) -> Dictionary:
	var outlet = media_outlets[randi() % len(media_outlets)]
	
	var news_item: Dictionary = {
		"id": Time.get_ticks_usec(),
		"headline": headline,
		"content": content,
		"outlet_id": outlet["id"],
		"outlet_name": outlet["name"],
		"importance": clamp(importance, 1, 10),
		"credibility": outlet["credibility"],
		"published_date": TimeSystem.get_formatted_date(),
		"category": _categorize_news(headline),
		"sentiment": _analyze_sentiment(content),
		"views": randi_range(1000, 100000) * outlet["reach"] / 100
	}
	
	news_history.append(news_item)
	news_published.emit(news_item)
	
	# Impact on reputation
	var reputation_change = news_item["sentiment"] * news_item["importance"] / 10
	modify_reputation(int(reputation_change), "News: %s" % headline)
	
	print("[MediaSystem] News published: %s" % headline)
	return news_item

func _categorize_news(headline: String) -> String:
	var categories = ["match", "transfer", "club", "player", "manager", "league", "other"]
	return categories[randi() % len(categories)]

func _analyze_sentiment(content: String) -> int:
	# Simplified sentiment analysis (-10 to 10)
	var positive_words = ["победа", "успех", "отлично", "прекрасно", "замечательно", "триумф"]
	var negative_words = ["поражение", "провал", "ужасно", "скандал", "кризис", "катастрофа"]
	
	var sentiment = 0
	var lower_content = content.to_lower()
	
	for word in positive_words:
		if word in lower_content:
			sentiment += 2
	
	for word in negative_words:
		if word in lower_content:
			sentiment -= 2
	
	return clamp(sentiment + randi_range(-2, 2), -10, 10)

func start_press_conference(topic: String, questions_count: int = 5) -> Dictionary:
	active_conference = {
		"id": Time.get_ticks_usec(),
		"topic": topic,
		"date": TimeSystem.get_formatted_date(),
		"questions": [],
		"answers": [],
		"journalists": _select_journalists(questions_count),
		"completed": false
	}
	
	# Generate questions
	for journalist in active_conference["journalists"]:
		var question = _generate_question(journalist, topic)
		active_conference["questions"].append({
			"journalist": journalist,
			"question": question
		})
	
	press_conference_started.emit(active_conference)
	return active_conference

func _select_journalists(count: int) -> Array[Dictionary]:
	var selected: Array[Dictionary] = []
	var available = media_outlets.filter(func(m): return m["type"] in ["newspaper", "magazine", "online"])
	
	for i in range(min(count, len(available))):
		selected.append(available[i])
	
	return selected

func _generate_question(journalist: Dictionary, topic: String) -> String:
	var question_templates = {
		"match": [
			"Как вы оцениваете игру команды?",
			"Почему была выбрана такая тактика?",
			"Что скажете о судействе?",
			"Какие выводы сделаете из матча?"
		],
		"transfer": [
			"Планируются ли ещё трансферы?",
			"Почему решили продать этого игрока?",
			"Кто заменит ушедшего футболиста?",
			"Соответствуют ли запросы клуба бюджету?"
		],
		"club": [
			"Каковы цели на сезон?",
			"Довольны ли вы текущим положением?",
			"Есть ли проблемы в команде?",
			"Как обстоят дела с финансами?"
		],
		"player": [
			"В какой форме сейчас игрок?",
			"Когда он вернётся в строй?",
			"Почему он не играет?",
			"Довольны ли вы его прогрессом?"
		],
		"manager": [
			"Не считаете ли вы, что ваша под угрозой?",
			"Каков ваш план на будущее?",
			"Что отвечаете критикам?",
			"Довольны ли поддержкой совета директоров?"
		],
		"general": [
			"Что можете сказать по этому поводу?",
			"Какие будут дальнейшие шаги?",
			"Как это повлияет на команду?",
			"Есть ли комментарий?"
		]
	}
	
	var templates = question_templates.get(topic, question_templates["general"])
	return templates[randi() % len(templates)]

func answer_question(question_index: int, answer_type: String) -> int:
	if question_index < 0 or question_index >= len(active_conference["questions"]):
		return 0
	
	var answer_effects = {
		"honest": {"reputation_change": 5, "media_reaction": "positive"},
		"diplomatic": {"reputation_change": 3, "media_reaction": "neutral"},
		"evasive": {"reputation_change": -3, "media_reaction": "negative"},
		"aggressive": {"reputation_change": -5, "media_reaction": "controversial"},
		"humorous": {"reputation_change": 2, "media_reaction": "light"},
		"detailed": {"reputation_change": 4, "media_reaction": "informative"}
	}
	
	var effect = answer_effects.get(answer_type, answer_effects["diplomatic"])
	modify_reputation(effect["reputation_change"], "Press conference answer")
	
	active_conference["answers"].append({
		"question_index": question_index,
		"answer_type": answer_type,
		"effect": effect
	})
	
	return effect["reputation_change"]

func complete_press_conference() -> Dictionary:
	active_conference["completed"] = true
	
	# Calculate overall performance
	var total_effect = 0
	for answer in active_conference["answers"]:
		total_effect += answer["effect"]["reputation_change"]
	
	var result: Dictionary = {
		"conference": active_conference.duplicate(true),
		"total_reputation_change": total_effect,
		"media_coverage": _calculate_media_coverage(total_effect)
	}
	
	active_conference = {}
	return result

func _calculate_media_coverage(performance: int) -> String:
	if performance >= 10:
		return "excellent"
	elif performance >= 5:
		return "good"
	elif performance >= 0:
		return "neutral"
	elif performance >= -5:
		return "poor"
	else:
		return "disastrous"

func modify_reputation(change: int, reason: String) -> void:
	club_reputation["overall"] = clamp(club_reputation["overall"] + change, 0, 100)
	reputation_changed.emit(change, reason)
	print("[MediaSystem] Reputation changed: %+d (%s)" % [change, reason])

func spread_rumor(rumor_type: String, target: String) -> Dictionary:
	var rumor: Dictionary = {
		"id": Time.get_ticks_usec(),
		"type": rumor_type,
		"target": target,
		"content": _generate_rumor_content(rumor_type, target),
		"credibility": randi_range(20, 80),
		"spread_rate": randf_range(0.1, 0.5),
		"date_started": TimeSystem.get_formatted_date(),
		"active": true,
		"impact": randi_range(1, 10)
	}
	
	active_rumors.append(rumor)
	rumor_spread.emit(rumor)
	
	print("[MediaSystem] Rumor spread: %s about %s" % [rumor_type, target])
	return rumor

func _generate_rumor_content(rumor_type: String, target: String) -> String:
	var contents = {
		"transfer": "%s может перейти в другой клуб",
		"injury": "%s получил серьёзную травму",
		"conflict": "%s в конфликте с руководством",
		"contract": "%s отказывается продлевать контракт",
		"interest": "К %s есть интерес от топ-клубов"
	}
	return contents.get(rumor_type, "Слух о %s") % target

func resolve_rumor(rumor_id: int, confirmed: bool) -> void:
	for rumor in active_rumors:
		if rumor["id"] == rumor_id:
			rumor["active"] = false
			rumor["resolved"] = true
			rumor["confirmed"] = confirmed
			
			var impact = confirmed rumor["impact"] : -rumor["impact"]
			modify_reputation(impact, "Rumor resolved: %s" % ("confirmed" if confirmed else "denied"))
			break

func get_media_data() -> Dictionary:
	return {
		"outlets": media_outlets.duplicate(true),
		"news_history": news_history.slice(-20),
		"club_reputation": club_reputation.duplicate(),
		"active_rumors": active_rumors.duplicate(true)
	}

func restore_media_data(data: Dictionary) -> void:
	if data.has("club_reputation"):
		club_reputation = data["club_reputation"].duplicate()
	if data.has("active_rumors"):
		active_rumors = data["active_rumors"].duplicate(true)

func get_reputation_summary() -> String:
	var overall = club_reputation["overall"]
	if overall >= 80:
		return "Отличная"
	elif overall >= 60:
		return "Хорошая"
	elif overall >= 40:
		return "Средняя"
	elif overall >= 20:
		return "Плохая"
	else:
		return "Ужасная"

func get_recent_news(count: int = 5) -> Array[Dictionary]:
	return news_history.slice(-count).reverse()

func get_outlet_by_id(id: String) -> Dictionary:
	for outlet in media_outlets:
		if outlet["id"] == id:
			return outlet.duplicate(true)
	return {}
