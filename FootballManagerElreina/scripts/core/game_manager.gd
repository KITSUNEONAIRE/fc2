class_name GameManager
extends Node

## Football Manager: Elreina Edition - Core Game Manager
## Manages game state, transitions, and global systems

# Signals
signal game_started
signal game_loaded
signal game_saved
signal scene_changed(old_scene: String, new_scene: String)
signal manager_fired(reason: String)

# Constants
enum GameState { MAIN_MENU, NEW_GAME, LOADED_GAME, IN_GAME, GAME_OVER }
enum ManagerStatus { EMPLOYED, UNEMPLOYED, NEGOTIATING }

# Game State Variables
var current_state: GameState = GameState.MAIN_MENU
var manager_status: ManagerStatus = ManagerStatus.UNEMPLOYED

# Manager Data
var manager_data: Dictionary = {
	"name": "",
	"age": 0,
	"nationality": "",
	"management_style": "",
	"background": "",
	"traits": [],
	"portrait_seed": 0,
	"career_stats": {
		"matches_managed": 0,
		"wins": 0,
		"draws": 0,
		"losses": 0,
		"trophies": 0,
		"clubs_managed": 0,
		"years_active": 0
	}
}

# Current Club Data
var current_club: Dictionary = {}
var current_league: Dictionary = {}

# World Data
var world_data: Dictionary = {
	"regions": [],
	"cities": [],
	"teams": [],
	"players": [],
	"political_parties": [],
	"generated_date": ""
}

# Save Slots
const MAX_SAVE_SLOTS = 5
var save_slots: Array[Dictionary] = []

# Singleton Instance
static var instance: GameManager

func _ready() -> void:
	instance = self
	_initialize_save_slots()
	print("[GameManager] Initialized - Football Manager: Elreina Edition")

func _initialize_save_slots() -> void:
	save_slots.clear()
	for i in range(MAX_SAVE_SLOTS):
		save_slots.append({
			"slot_id": i,
			"exists": false,
			"manager_name": "",
			"club_name": "",
			"date": "",
			"week": 0,
			"season": 0
		})
	_load_save_slots_info()

func _load_save_slots_info() -> void:
	for i in range(MAX_SAVE_SLOTS):
		var file_path = "user://save_slot_%d.json" % i
		if FileAccess.file_exists(file_path):
			save_slots[i]["exists"] = true
			var file = FileAccess.open(file_path, FileAccess.READ)
			if file:
				var data = JSON.parse_string(file.get_as_text())
				if data:
					save_slots[i]["manager_name"] = data.get("manager_data", {}).get("name", "")
					save_slots[i]["club_name"] = data.get("current_club", {}).get("name", "")
					save_slots[i]["date"] = data.get("game_time", {}).get("formatted_date", "")
					save_slots[i]["week"] = data.get("game_time", {}).get("current_week", 0)
					save_slots[i]["season"] = data.get("game_time", {}).get("current_season", 0)

func start_new_game(manager: Dictionary, club: Dictionary, world: Dictionary) -> Error:
	print("[GameManager] Starting new game...")
	
	manager_data = manager
	current_club = club
	world_data = world
	
	current_state = GameState.IN_GAME
	manager_status = ManagerStatus.EMPLOYED
	
	# Initialize all systems
	_initialize_game_systems()
	
	game_started.emit()
	scene_changed.emit("main_menu", "game")
	
	print("[GameManager] New game started successfully")
	print("[GameManager] Manager: %s, Club: %s" % [manager.name, club.name])
	
	return OK

func load_game(slot_id: int) -> Error:
	if slot_id < 0 or slot_id >= MAX_SAVE_SLOTS:
		push_error("[GameManager] Invalid save slot: %d" % slot_id)
		return ERR_INVALID_PARAMETER
	
	var file_path = "user://save_slot_%d.json" % slot_id
	if not FileAccess.file_exists(file_path):
		push_error("[GameManager] Save file does not exist: %s" % file_path)
		return ERR_FILE_NOT_FOUND
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		push_error("[GameManager] Failed to open save file")
		return ERR_FILE_CANT_OPEN
	
	var json_string = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json_string)
	if not data:
		push_error("[GameManager] Failed to parse save data")
		return ERR_PARSE_ERROR
	
	# Restore game state
	manager_data = data.get("manager_data", {})
	current_club = data.get("current_club", {})
	world_data = data.get("world_data", {})
	
	# Restore systems
	_restore_game_systems(data)
	
	current_state = GameState.LOADED_GAME
	manager_status = ManagerStatus.EMPLOYED if current_club else ManagerStatus.UNEMPLOYED
	
	game_loaded.emit()
	
	print("[GameManager] Game loaded from slot %d" % slot_id)
	return OK

func save_game(slot_id: int) -> Error:
	if slot_id < 0 or slot_id >= MAX_SAVE_SLOTS:
		push_error("[GameManager] Invalid save slot: %d" % slot_id)
		return ERR_INVALID_PARAMETER
	
	var save_data = _create_save_data()
	var json_string = JSON.stringify(save_data, "\t")
	
	var file_path = "user://save_slot_%d.json" % slot_id
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		push_error("[GameManager] Failed to create save file")
		return ERR_FILE_CANT_WRITE
	
	file.store_string(json_string)
	file.close()
	
	# Update save slot info
	_load_save_slots_info()
	
	game_saved.emit()
	print("[GameManager] Game saved to slot %d" % slot_id)
	return OK

func _create_save_data() -> Dictionary:
	return {
		"version": "1.0",
		"save_date": Time.get_datetime_string_from_system(),
		"manager_data": manager_data,
		"current_club": current_club,
		"world_data": world_data,
		"game_time": TimeSystem.get_current_time_data(),
		"economy": EconomySystem.get_economy_data(),
		"politics": PoliticalSystem.get_political_data(),
		"fans": FanSystem.get_fan_data(),
		"medical": MedicalSystem.get_medical_data(),
		"media": MediaSystem.get_media_data(),
		"diplomacy": DiplomacySystem.get_diplomacy_data(),
		"prestige": PrestigeSystem.get_prestige_data(),
		"bank": BankSystem.get_bank_data()
	}

func _restore_game_systems(data: Dictionary) -> void:
	TimeSystem.restore_time_data(data.get("game_time", {}))
	EconomySystem.restore_economy_data(data.get("economy", {}))
	PoliticalSystem.restore_political_data(data.get("politics", {}))
	FanSystem.restore_fan_data(data.get("fans", {}))
	MedicalSystem.restore_medical_data(data.get("medical", {}))
	MediaSystem.restore_media_data(data.get("media", {}))
	DiplomacySystem.restore_diplomacy_data(data.get("diplomacy", {}))
	PrestigeSystem.restore_prestige_data(data.get("prestige", {}))
	BankSystem.restore_bank_data(data.get("bank", {}))

func _initialize_game_systems() -> void:
	# Initialize all game systems for new game
	TimeSystem.start_new_season(1997)
	EconomySystem.initialize_club_economy(current_club)
	PoliticalSystem.initialize_politics(world_data)
	FanSystem.initialize_fans(current_club)
	MedicalSystem.initialize_medical(current_club)
	MediaSystem.initialize_media()
	DiplomacySystem.initialize_diplomacy(current_club, world_data)
	PrestigeSystem.initialize_prestige()
	BankSystem.initialize_bank(current_club)

func fire_manager(reason: String) -> void:
	if manager_status == ManagerStatus.UNEMPLOYED:
		return
	
	manager_status = ManagerStatus.UNEMPLOYED
	var old_club = current_club.duplicate()
	current_club = {}
	
	manager_data["career_stats"]["clubs_managed"] += 1
	
	manager_fired.emit(reason)
	
	print("[GameManager] Manager fired from %s. Reason: %s" % [old_club.get("name", ""), reason])

func hire_manager(club: Dictionary) -> void:
	current_club = club
	manager_status = ManagerStatus.EMPLOYED
	EconomySystem.initialize_club_economy(club)
	print("[GameManager] Manager hired by %s" % club.get("name", ""))

func get_manager_data() -> Dictionary:
	return manager_data.duplicate(true)

func get_current_club() -> Dictionary:
	return current_club.duplicate(true)

func get_world_data() -> Dictionary:
	return world_data.duplicate(true)

func is_game_active() -> bool:
	return current_state in [GameState.IN_GAME, GameState.LOADED_GAME]

func return_to_main_menu() -> void:
	current_state = GameState.MAIN_MENU
	manager_data = {}
	current_club = {}
	world_data = {}
	scene_changed.emit("game", "main_menu")
	print("[GameManager] Returned to main menu")

func get_save_slots() -> Array[Dictionary]:
	return save_slots.duplicate(true)
