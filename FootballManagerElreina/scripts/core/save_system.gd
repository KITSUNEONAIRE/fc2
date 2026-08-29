class_name SaveSystem
extends Node

## Football Manager: Elreina Edition - Save System
## Manages game saves, loads, and autosaves

# Signals
signal save_started(slot_id: int)
signal save_completed(slot_id: int, success: bool)
signal load_started(slot_id: int)
signal load_completed(slot_id: int, success: bool)
signal autosave_created(slot_id: int)

# Constants
const MAX_SAVE_SLOTS = 5
const AUTOSAVE_SLOT = 5
const SAVE_VERSION = "1.0"

# Save metadata
var save_metadata: Array[Dictionary] = []

func _ready() -> void:
	print("[SaveSystem] Initialized")
	_load_save_metadata()

func _load_save_metadata() -> void:
	save_metadata.clear()
	
	for i in range(MAX_SAVE_SLOTS):
		var meta_path = "user://save_meta_%d.json" % i
		if FileAccess.file_exists(meta_path):
			var file = FileAccess.open(meta_path, FileAccess.READ)
			if file:
				var data = JSON.parse_string(file.get_as_text())
				if data:
					save_metadata.append(data)
				file.close()
		else:
			save_metadata.append({
				"slot": i,
				"exists": false,
				"manager_name": "",
				"club_name": "",
				"date": "",
				"playtime": 0
			})

func save_game(slot_id: int) -> Error:
	if slot_id < 0 or slot_id > MAX_SAVE_SLOTS:
		push_error("[SaveSystem] Invalid slot ID: %d" % slot_id)
		return ERR_INVALID_PARAMETER
	
	save_started.emit(slot_id)
	
	var save_data = _collect_save_data()
	var json_string = JSON.stringify(save_data, "\t", false)
	
	var file_path = "user://save_slot_%d.dat" % slot_id
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if not file:
		push_error("[SaveSystem] Failed to create save file")
		save_completed.emit(slot_id, false)
		return ERR_FILE_CANT_WRITE
	
	file.store_string(json_string)
	file.close()
	
	# Save metadata
	_save_slot_metadata(slot_id, save_data)
	
	print("[SaveSystem] Game saved to slot %d" % slot_id)
	save_completed.emit(slot_id, true)
	
	return OK

func load_game(slot_id: int) -> Error:
	if slot_id < 0 or slot_id > MAX_SAVE_SLOTS:
		push_error("[SaveSystem] Invalid slot ID: %d" % slot_id)
		return ERR_INVALID_PARAMETER
	
	load_started.emit(slot_id)
	
	var file_path = "user://save_slot_%d.dat" % slot_id
	if not FileAccess.file_exists(file_path):
		push_error("[SaveSystem] Save file not found")
		load_completed.emit(slot_id, false)
		return ERR_FILE_NOT_FOUND
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		push_error("[SaveSystem] Failed to open save file")
		load_completed.emit(slot_id, false)
		return ERR_FILE_CANT_OPEN
	
	var json_string = file.get_as_text()
	file.close()
	
	var save_data = JSON.parse_string(json_string)
	if not save_data:
		push_error("[SaveSystem] Failed to parse save data")
		load_completed.emit(slot_id, false)
		return ERR_PARSE_ERROR
	
	# Restore game state
	_restore_save_data(save_data)
	
	print("[SaveSystem] Game loaded from slot %d" % slot_id)
	load_completed.emit(slot_id, true)
	
	return OK

func _collect_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"save_timestamp": Time.get_datetime_string_from_system(),
		"game_manager": GameManager.get_manager_data() if GameManager else {},
		"time_system": TimeSystem.get_time_data() if TimeSystem else {},
		"economy": EconomySystem.get_economy_data() if EconomySystem else {},
		"politics": PoliticalSystem.get_political_data() if PoliticalSystem else {},
		"fans": FanSystem.get_fan_data() if FanSystem else {},
		"medical": MedicalSystem.get_medical_data() if MedicalSystem else {},
		"media": MediaSystem.get_media_data() if MediaSystem else {},
		"diplomacy": DiplomacySystem.get_diplomacy_data() if DiplomacySystem else {},
		"prestige": PrestigeSystem.get_prestige_data() if PrestigeSystem else {},
		"bank": BankSystem.get_bank_data() if BankSystem else {},
		"world": GameManager.get_world_data() if GameManager else {},
		"club": GameManager.get_current_club() if GameManager else {}
	}

func _restore_save_data(data: Dictionary) -> void:
	# Restore all systems
	if data.has("time_system") and TimeSystem:
		TimeSystem.restore_time_data(data["time_system"])
	
	if data.has("economy") and EconomySystem:
		EconomySystem.restore_economy_data(data["economy"])
	
	if data.has("politics") and PoliticalSystem:
		PoliticalSystem.restore_political_data(data["politics"])
	
	if data.has("fans") and FanSystem:
		FanSystem.restore_fan_data(data["fans"])
	
	if data.has("medical") and MedicalSystem:
		MedicalSystem.restore_medical_data(data["medical"])
	
	if data.has("media") and MediaSystem:
		MediaSystem.restore_media_data(data["media"])
	
	if data.has("diplomacy") and DiplomacySystem:
		DiplomacySystem.restore_diplomacy_data(data["diplomacy"])
	
	if data.has("prestige") and PrestigeSystem:
		PrestigeSystem.restore_prestige_data(data["prestige"])
	
	if data.has("bank") and BankSystem:
		BankSystem.restore_bank_data(data["bank"])

func _save_slot_metadata(slot_id: int, save_data: Dictionary) -> void:
	var meta: Dictionary = {
		"slot": slot_id,
		"exists": true,
		"version": save_data.get("version", "unknown"),
		"timestamp": save_data.get("save_timestamp", ""),
		"manager_name": save_data.get("game_manager", {}).get("name", ""),
		"club_name": save_data.get("club", {}).get("name", ""),
		"week": save_data.get("time_system", {}).get("current_week", 0),
		"season": save_data.get("time_system", {}).get("current_season", 0),
		"playtime": _get_playtime(slot_id)
	}
	
	var meta_path = "user://save_meta_%d.json" % slot_id
	var file = FileAccess.open(meta_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(meta, "\t"))
		file.close()
	
	# Update metadata cache
	if slot_id < len(save_metadata):
		save_metadata[slot_id] = meta
	else:
		save_metadata.append(meta)

func _get_playtime(slot_id: int) -> int:
	# Track playtime (simplified)
	return randi_range(1000, 100000)

func autosave() -> Error:
	return save_game(AUTOSAVE_SLOT)

func get_save_slots() -> Array[Dictionary]:
	return save_metadata.duplicate(true)

func delete_save(slot_id: int) -> bool:
	if slot_id < 0 or slot_id >= MAX_SAVE_SLOTS:
		return false
	
	var file_path = "user://save_slot_%d.dat" % slot_id
	var meta_path = "user://save_meta_%d.json" % slot_id
	
	var deleted = false
	
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)
		deleted = true
	
	if FileAccess.file_exists(meta_path):
		DirAccess.remove_absolute(meta_path)
	
	if deleted and slot_id < len(save_metadata):
		save_metadata[slot_id]["exists"] = false
		save_metadata[slot_id]["manager_name"] = ""
		save_metadata[slot_id]["club_name"] = ""
	
	print("[SaveSystem] Save deleted from slot %d" % slot_id)
	return deleted

func has_save(slot_id: int) -> bool:
	if slot_id < 0 or slot_id >= len(save_metadata):
		return false
	return save_metadata[slot_id].get("exists", false)

func get_save_info(slot_id: int) -> Dictionary:
	if slot_id < 0 or slot_id >= len(save_metadata):
		return {}
	return save_metadata[slot_id].duplicate(true)

func export_save(slot_id: int, export_path: String) -> Error:
	if not has_save(slot_id):
		return ERR_FILE_NOT_FOUND
	
	var source_path = "user://save_slot_%d.dat" % slot_id
	var dir = DirAccess.open("user://")
	if dir:
		var error = dir.copy(source_path, export_path)
		if error == OK:
			print("[SaveSystem] Save exported to %s" % export_path)
		return error
	
	return ERR_CANT_CREATE

func import_save(import_path: String, slot_id: int) -> Error:
	var dir = DirAccess.open("user://")
	if dir:
		var target_path = "user://save_slot_%d.dat" % slot_id
		var error = dir.copy(import_path, target_path)
		if error == OK:
			_load_save_metadata()
			print("[SaveSystem] Save imported to slot %d" % slot_id)
		return error
	
	return ERR_CANT_CREATE

func get_total_playtime() -> int:
	var total = 0
	for meta in save_metadata:
		total += meta.get("playtime", 0)
	return total

func cleanup_old_saves(days_old: int = 30) -> int:
	var cleaned = 0
	var current_time = Time.get_unix_time_from_system()
	var threshold = current_time - (days_old * 24 * 60 * 60)
	
	for i in range(len(save_metadata)):
		if save_metadata[i].get("exists", false):
			var timestamp = save_metadata[i].get("timestamp", "")
			if not timestamp.is_empty():
				# Check if save is too old
				# Simplified - would need proper date parsing
				pass
	
	return cleaned
